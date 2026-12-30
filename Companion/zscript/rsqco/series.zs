// RSQ Companion -- THE SERIES (owner 2026-12-23 12:39: "in the Series Repo, look at Grapple, Melee, Shieldsaw, Grenade, Saber,
// laser sight, optimization, FXLab, Environment, and ArcadeSysteems. I want our boy informed of these and capable of
// itneracting with them. ideally the entire series, honewstly, he's the co-op player we never had").
//
// WHAT IS LOADED is asked once a map, by one setting of each mod's (RSQCO_Series.Read): nothing links against any of them, a
// mod that is not loaded is simply not there, and no file of theirs is touched. The log says what he found ("RSQCO SERIES").
// WHAT HE DOES ABOUT EACH, today and next, is notes/SERIES.md. Where it is code it is named here:
//   RSQ Grenade      he gets clear of a live grenade of yours (marine.zs GetClear; the handler keeps them as they are thrown)
//   RSQ SlowMo       nothing to write: SlowMo leaves every class named RSQ* in real time (its clock.zs SeriesRule), so in your
//                    slow motion he moves at full speed beside you. WorldSpeed() below is there for what needs to know.
//   RSQ Grapple      Hooked() below: has the player's hook bitten lately (its service, "g2.event.tic")
//   every mod        RSQCO_Service, at the foot: what HE answers any mod that asks by name
class RSQCO_Series play
{
	enum EMod
	{
		M_ARCADE, M_AVATAR, M_BALLISTICS, M_CONTROLS, M_GRAB, M_DROPLETS, M_ENV, M_FNF, M_GADGETS, M_GLOW, M_OPTIM, M_GRAPPLE,
		M_GRENADE, M_BONSAI, M_CARDS, M_LASER, M_MELEE, M_MINIBOSS, M_MONSTERS, M_PLAYLOG, M_SABER, M_SCORE, M_SAW, M_SLOWMO,
		M_RIG, M_TEXLIGHTS, M_WHEEL, M_WHIP, M_FXGUNS, M_FXHITS,
		M_COUNT
	}
	bool has[M_COUNT];
	int count;
	Service grapple, slowmo;

	// a mod's name, and one setting only it declares (each mod's CVARINFO)
	static clearscope String ModName(int i)
	{
		static const String n[] = {
			"Arcade Systems", "Avatar", "Ballistics", "Controls", "Distance Grab", "Droplets", "Environment", "FnF", "Gadgets", "Glow In The Dark",
			"Optimization", "Grapple", "Grenade", "Gun Bonsai VR", "Gun Cards", "LaserSight", "Melee", "Miniboss", "Monsters", "PlayLog", "Saber",
			"Score", "ShieldSaw", "SlowMo", "Tactical Rig", "Texture Lights", "Wheel", "Whip", "FX Lab: Guns", "FX Lab: Hits" };
		return n[clamp(i, 0, M_COUNT - 1)];
	}
	static clearscope String Probe(int i)
	{
		static const String n[] = {
			"rsqas_card", "rsqav_body", "rsqbl_on", "rsqct_layout_asked", "rsqdg_on", "rsdr_on", "rsenv_world", "rsqff_on", "rsqga_start", "ddz_mode",
			"rsqgo_on", "rsqgr_aim_assist", "rsqgn_on", "bonsai_hud_x", "rsqgc_card", "rsqls_on", "rsqml_on", "rsqmb_ldl", "rs_chp_whitespider", "rsqpl_on", "ubqs_on",
			"rs_score_monstermin", "ssq_start", "rsm_depth", "rsqtr_on", "rstl_on", "wr_wheel_mode", "rsqwp_on", "rsqfxgx_on", "rsqhx_on" };
		return n[clamp(i, 0, M_COUNT - 1)];
	}

	static Service Ask(String name)
	{
		let it = ServiceIterator.Find(name);
		// (RSQ Melee and RSQ Distance Grab are part of RS Engine now, as RAM_ and RAB_ with the old name behind it. The mod's own first, if it is loaded)
		Service s, engine = null;
		while (s = it.Next())
		{
			String n = s.GetClassName();
			if (n ~== name) return s;
			if (n.Left(4) ~== "RAM_" || n.Left(4) ~== "RAB_") engine = s;
		}
		return engine;
	}
	// the same mod as a part of the engine, by one setting of it: "" there is no such thing
	static clearscope String InEngine(int i) { return i == M_MELEE ? "rah_melee" : i == M_GRAB ? "rah_grab" : i == M_AVATAR ? "vr_avatar" : ""; }

	static RSQCO_Series Read(bool say)
	{
		let o = new("RSQCO_Series");
		String list = "";
		for (int i = 0; i < M_COUNT; i++)
		{
			o.has[i] = CVar.FindCVar(Probe(i)) != null;
			bool engine = false;
			if (!o.has[i] && InEngine(i) != "" && CVar.FindCVar(InEngine(i)) != null) { o.has[i] = true; engine = true; }
			if (!o.has[i]) continue;
			o.count++;
			list = list .. (list == "" ? "" : ", ") .. ModName(i) .. (engine ? " (the engine's)" : "");
		}
		if (o.has[M_GRAPPLE]) o.grapple = Ask("RSQGR_Service");
		if (o.has[M_SLOWMO]) o.slowmo = Ask("RSQSM_Service");
		if (say) Console.Printf("RSQCO SERIES %d of %d loaded: %s", o.count, M_COUNT, list == "" ? "none" : list);
		return o;
	}

	// the world's speed, 1 at full speed (RSQ SlowMo's service, "scale", in permille: SlowMo/zscript/rsqsm/clock.zs 3111)
	double WorldSpeed()
	{
		if (slowmo == null) return 1.0;
		return clamp(slowmo.GetInt("scale", "", 0, 0, null) / 1000.0, 0.01, 1.0);
	}

	// tics since this player's hook last did anything, -1 never or no Grapple (Grapple/zscript/rsqgr/service.zs: "g2.event.tic")
	int Hooked(Actor pawn)
	{
		if (grapple == null || pawn == null) return -1;
		int t = grapple.GetInt("g2.event.tic", "", 0, 0, pawn);
		return t < 0 ? -1 : level.maptime - t;
	}
}

// WHAT HE FIGHTS WITH BESIDE HIS GUNS (the owner, 2026-12-24 10:40: "shield and grenades i want him to know but nothing else"; 11:06, asked
// about the rest: "the hook, and yeah the saw and may as well learn the saber too"). So: the shield (the block, the shove, the disc
// thrown), the grenades, the hook and its kick, the saber (while yours is out) and batting shots with it. His whip, his uppercut and his
// gadgets are not taken out: they are behind one switch, All His Toys (rsqco_toys), and it is off. His fist, boot and gun butt stay
// for what has reached him.
extend class RSQCO_Marine
{
	transient CVar cvToys;
	bool ToysOn()
	{
		if (lsCue != "") return true;                           // (a lesson shows each of them: lessons.zs)
		if (cvToys == null) cvToys = CVar.FindCVar("rsqco_toys");
		return cvToys != null && cvToys.GetBool();
	}
}

// WHAT THE COMPANION ANSWERS ANY MOD THAT ASKS, by name (the series' way: nothing links, and without this pack there is no such
// service and nothing to read):
//     let it = ServiceIterator.Find("RSQCO_Service"); Service s = it.Next();
//   GetInt "loaded"      1
//   GetInt "here"        1 while he is in the map
//   GetInt "down"        1 while he is DOWN
//   GetInt "staying"     1 told to stay, 0 coming along
//   GetInt "fighting"    1 while he has a monster in his sights
//   GetInt "health"      his health, 0 to 100
//   GetInt "stage", "do", "busy", "fall", "orders", "bumps", "poses", "sent"    for a room that teaches him: stage.zs
//   GetInt "outfit"      the outfit he wears (0 his own; gen_outfits.zs)
//   GetInt "is"          objectArg = an actor: 1 when it is him or a piece of his body (so a mod can leave him alone), 0 not
//   GetInt "offer"       objectArg = a gun's actor, nameArg = its class: held at his chest; 1 he has one like it from now on
//   GetString "gun.class"  intArg = 0, 1, 2: the classes of the guns he carries, one after another; "" no more
//   GetObject "gun.object" the same intArg: what RSQ Gun Bonsai VR keeps that gun's record by, null without it
//   GetString "at"       "x y z", where he stands; "" when he is not in the map
//   GetString "foe"      the class of the monster he is fighting, "" none
// Anything else: -1 (GetInt) or "" (GetString).
class RSQCO_Service : Service
{
	static RSQCO_Marine Him()
	{
		let h = RSQCO_Handler(EventHandler.Find("RSQCO_Handler"));
		return h ? h.marine : null;
	}

	override int GetInt(String request, String stringArg, int intArg, double doubleArg, Object objectArg, Name nameArg)
	{
		if (request == "loaded") return 1;
		let m = Him();
		if (request == "here") return m != null ? 1 : 0;
		if (request == "is")
		{
			if (m == null || objectArg == null) return 0;
			if (objectArg == m) return 1;
			let p = RSQCO_Part(objectArg);
			return (p != null && p.boss == m) ? 1 : 0;
		}
		if (m == null) return -1;
		// (stage.zs: a room that has him on its stage)
		if (request == "stage") { m.stOn = Actor(objectArg); return (m.StageThere()) ? 1 : 0; }
		if (request == "do") return m.StageDo(stringArg, intArg != 0);
		if (request == "busy") return (m.body != null && m.body.shotOn) ? 1 : 0;
		if (request == "fall") { m.StageFall(); return m.isDown ? 1 : 0; }
		if (request == "orders") return m.nOrder;
		if (request == "bumps") return m.nBump;
		if (request == "poses") return m.nPose;
		if (request == "sent") return (m.sent) ? 1 : 0;
		// (lessons.zs: his own rooms of the training hall)
		if (request == "n") return m.LsCount(stringArg);
		if (request == "state") return m.LsState(stringArg);
		if (request == "can") return m.LsCan(stringArg) ? 1 : 0;
		if (request == "cue") { m.LsBegin(stringArg, Actor(objectArg)); return m.lsCue != "" ? 1 : 0; }
		if (request == "cued") return m.lsCue != "" ? 1 : 0;
		if (request == "set") return m.LsSet(stringArg, intArg, objectArg);
		if (request == "offer") return m.Offered(Actor(objectArg), nameArg) ? 1 : 0;
		if (request == "down") return m.isDown ? 1 : 0;
		// (aim.zs: the wheel, of the order stringArg picked with hand intArg by the player objectArg. 1: he waits for that hand's trigger; 0: use it as ever)
		if (request == "aim") { let a = RSQCO_Aim.Get(); return a != null && a.Begin(PlayerPawn(objectArg), stringArg, intArg) ? 1 : 0; }
		if (request == "matching") return m.loMatch ? 1 : 0;     // (loadout.zs: Boom Brothers is on)
		if (request == "stays") { let a = RSQCO_Marine(objectArg); return a != null && a.staying && !a.sent && !a.isDown ? 1 : 0; }      // (any of the squad)
		if (request == "role") { let a = RSQCO_Marine(objectArg); return a != null && !a.isDown ? a.sqRole : 0; }      // (squad.zs SQ_GO 1 to SQ_REAR 9, 0 none)
		if (request == "staying") return m.staying ? 1 : 0;
		if (request == "fighting") return m.foe != null ? 1 : 0;
		if (request == "health") return m.health;
		if (request == "outfit") return m.body != null ? m.body.outfit : 0;
		return -1;
	}

	// GetObject "who"    he himself (a room hangs its words on him)
	override Object GetObject(String request, String stringArg, int intArg, double doubleArg, Object objectArg, Name nameArg) 
	{
		if (request == "who") return Him();
		if (request == "man")                                   // (intArg 0 he himself, 1 and 2 the others of his squad: a room that shows what each is doing)
		{
			let h = RSQCO_Handler(EventHandler.Find("RSQCO_Handler"));
			if (h == null) return null;
			return intArg == 0 ? h.marine : intArg > 0 && intArg <= h.mates.Size() ? h.mates[intArg - 1] : null;
		}
		if (request == "gun.object") { let m = Him(); return m != null && m.LevelsOn() ? m.LevelObject(m.KitNth(intArg)) : null; }
		return null;
	}

	override String GetString(String request, String stringArg, int intArg, double doubleArg, Object objectArg, Name nameArg)
	{
		let m = Him();
		if (m == null) return "";
		if (request == "at") return String.Format("%.1f %.1f %.1f", m.pos.x, m.pos.y, m.pos.z);
		if (request == "gun.class") { let g = m.KitNth(intArg); return g != null ? g.weapon : ""; }
		if (request == "gun") return m.Gun() != null ? m.Gun().title : "";
		if (request == "gun.other") return m.LsOther();
		if (request == "foe") return m.foe != null ? m.foe.GetClassName() .. "" : "";
		return "";
	}
}
