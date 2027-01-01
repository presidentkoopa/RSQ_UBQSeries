// RSQ Melee -- the shared core: settings reads, the hands, the other mods asked by name.
//
// RSQ Melee owns fighting with your body: the punch and the boxing gloves (SuperPunchOut's), Slappers Only,
// Guard, Hadouken, Wall Splat, Heavy Hands, the gun-butt shove (BD22 VR Reloaded's) with its slow-mo and the
// F.E.A.R. Effect, and the Headlock. It moved here on 2026-11-01 from RSQ Gun Bonsai VR (the punch, the gloves,
// Slappers Only, the four moves), RSQ Gestures (the shove) and RSQ Distance Grab (the Headlock).
//
// NO MOD IS REQUIRED. Everything here works on plain Doom 2 alone. Each other mod adds something when it is
// loaded, found by NAME at run time (ServiceIterator, Object.FindClass through a String), never linked:
//   RSQ Gun Bonsai VR   RSQ_MeleeUpgradeService: the upgrade levels and their numbers (Guard, Hadouken, Wall
//                       Splat, Heavy Hands are its upgrades when it is loaded), paying a glove's helpers to the glove
//   RSQ Distance Grab   RSQDG_ThrowService: a monster thrown out of the Headlock flies through its throw code;
//                       which mod takes the off-hand grip press ("near.dist")
//   RSQ SlowMo          rsm_pulse after a shove, "slowmo.active" for the F.E.A.R. window
//   RSQ Score           RS_ScoreService: "touch" grab.hold (the Headlock combo), "award" F.E.A.R. Effect
//   BD22 VR Reloaded    the shove stands down for its own butt strike
//   RSQ Grapple, Wheel  the shove is quiet on the rope or with the ring open
//
// SAVES. The classes a save can hold keep the names they had in Gun Bonsai VR (RSQ_Glove, RSQ_GloveOff,
// RSQ_Splat, RSQ_SplatHit, RSQ_SlapperStash, RSQ_NoPickup, RSQ_Buzz, and the two old handlers as empty shells:
// legacy.zs), so a game saved before the move loads. Melee's own handlers are STATIC (never saved), so they are
// there on a save made before Melee existed too.
class RSQML play
{
	// ---- settings ------------------------------------------------------------------------------------------
	static clearscope double SV(Name n, double fb) { let c = RSQML_CvKeep.Find(n); return c ? c.GetFloat() : fb; }
	// A move's row, read by its bare name (0.00 us; SVI's asking by name was the costliest single reader in a fight): Real
	// Melee off reads every move as off, exactly as SVI answers it. SVI stays for a name built at run time.
	static clearscope int MV(int v) { return v != 0 && On() ? v : 0; }
	static clearscope int SVI(Name n, int fb)
	{
		let c = RSQML_CvKeep.Find(n);
		int v = c ? c.GetInt() : fb;
		if (v == 0) return 0;
		// REAL MELEE (rsqml_on, owner 2026-12-15: one switch, "there is only one" set of hands): off, every move's row
		// reads off, so nothing of Melee's acts and a held move ends where its own row would end it
		if (IsMove(n) && !On()) return 0;
		return v;
	}
	static clearscope bool On() {  return (rsqml_on ? 1 : 0) != 0; }
	// the rows Real Melee switches off with it (every move and both glove rows; tuning numbers are left as they are)
	static clearscope bool IsMove(Name n)
	{
		static const Name MOVES[] = {
			"rsqml_barrel_launch", "rsqml_barrel_point", "rsqml_barrel_arm",
			"rsqml_barrel_anyblow", "rsqml_barrel_slowmo", "rsqml_door", "rsqml_shove", "rsqml_headlock",
			"rsqml_wallsplat", "rsqml_heavyhands", "rsqml_dempsey",
			"rsqml_groundpound", "rsqml_clearout", "rsqml_slappers", "rsqml_punch_use",
			"rsqml_palm_switch"
		};
		for (int i = 0; i < MOVES.Size(); i++) if (n == MOVES[i]) return true;
		return false;
	}
	static int Debug() { return SVI("rsqml_debug", 0); }

	static clearscope double UnitsPerMetre()
	{
		if (multiplayer) return 34.0;
		double u = vr_vunits_per_meter;
		return u < 1.0 ? 34.0 : u;
	}
	// THE ENGINE'S FIXED EYE HEIGHT (owner 2026-11-11, design/rigtest_2026-11-10/RESULTS_DOWNSHOT.md). With
	// vr_crouch_use_button on, QuestZDoom 17.3 places the eyes and the hands at viewz + the headset's height - a height it
	// caches ONCE (hw_openxrdevice.cpp:158-170, getDoomPlayerHeightWithoutCrouch: the pawn's ViewHeight at its first
	// frame). RSQ SlowMo's DOWN scales the pawn's ViewHeight to 40% while you are down, so pmo.ViewHeight is not that number
	// then; the pawn class's default (pmo.Default) is, crouched or not. A crouch still reaches the eyes through viewz. Code only, not shown.
	static clearscope double StandEyeHeight(PlayerPawn pmo) { return pmo ? pmo.Default.ViewHeight : 41.0; }

	static clearscope double Stretch() { double ps = level.pixelstretch; return ps > 0.1 ? ps : 1.2; }

	// a map-space vector's real length in metres (the vertical x pixelstretch)
	static clearscope double Metres(Vector3 v)
	{
		double z = v.z * Stretch();
		return sqrt(v.x * v.x + v.y * v.y + z * z) / UnitsPerMetre();
	}

	// ---- the other mods, by name --------------------------------------------------------------------------
	// The first service of that name, found through RSQML_Lookup (lookup.zs: the engine's own iterator, run once per name
	// and remembered; the same first match every time). Every GB() / GBAny() / Touch() goes through here, and the Guard,
	// the Headlock and the punch reader ask GB() each tic: the raw ServiceIterator.Find walked the engine's whole service
	// map on every one of those (about 0.01 ms each, 3 or more a tic) (performance, 2026-11-27).
	static clearscope Service Svc(Name name) { return RSQML_Lookup.Find(name).Next(); }
	static bool Has(String cls) { return Object.FindClass(cls) != null; }

	// RSQ Gun Bonsai VR (needs ToxicFrog's Gun Bonsai): its upgrade service, or null. GB() is null too while its Unlock RSQ
	// Features is off ("loaded" 0, owner 2026-11-22): every move then plays from its Melee row, as without Gun Bonsai VR.
	// GBAny() is the service whatever that says: the helpers that pay a glove its XP ("claim"), Gun Bonsai's stagger and its
	// type inference ("is.melee"), which unlock nothing.
	static Service GBAny() { return Svc("RSQ_MeleeUpgradeService"); }
	// (asked once a second, RSQML_Sim: it has answered 0 since 2026-11-25, and the Guard and the Headlock asked it every tic)
	static Service GB() { let k = RSQML_Sim.Get(); return k ? k.Bonsai() : null; }

	// A MOVE THAT IS A GUN BONSAI UPGRADE (Guard, Hadouken, Wall Splat, Heavy Hands). With Gun Bonsai VR loaded:
	// the level learned (on that glove's record; Guard on the player's), 0 until it is learned -- and 0 while its Melee
	// row is off (owner 11-04 "Row can still turn it off": the upgrade unlocks the row, the row decides; learning
	// switches the row on once, GBOVR's RowsOnLearn). Without it: the Melee menu row, which plays it at level 1.
	// short = the upgrade's class name after RSQ_Upgrade_.
	static int MoveLevel(Actor pawn, Weapon glove, String short, Name cvarName)
	{
		let gb = GB();
		if (gb)
		{
			if (SVI(cvarName, 1) == 0) return 0;
			if (glove) return gb.GetInt("level", short, 0, 0, glove);
			return gb.GetInt("plevel", short, 0, 0, pawn);
		}
		return SVI(cvarName, 0) != 0 ? 1 : 0;
	}

	// THE LEVEL a glove has learned of a Gun Bonsai VR node that has no Melee row of its own (the partners
	// a move reads, like Knockdown): 0 without Gun Bonsai VR, or until learned.
	static int GBLevel(Weapon glove, String short)
	{
		let gb = GB();
		return (gb && glove) ? gb.GetInt("level", short, 0, 0, glove) : 0;
	}

	// THE GRAPPLER'S NODES (GBOVR_TREES.md 4.1 E) are learned by the OFF glove, the hand that grapples: read from that
	// glove wherever it is (in hand or not). 0 without Gun Bonsai VR or until learned.
	static Weapon OffGlove(Actor pawn) { return pawn ? Weapon(pawn.FindInventory("RSQ_GloveOff")) : null; }
	static int GrappleLevel(Actor pawn, String short) { return GBLevel(OffGlove(pawn), short); }

	// A BASE MOVE THAT GUN BONSAI VR TURNS INTO AN UNLOCK (the Uppercut, GBOVR_TREES.md 4.1 A, owner 11-02): without Gun
	// Bonsai VR it is always there (1); with it, that glove's level (0 until learned).
	static int UnlockLevel(Weapon glove, String short)
	{
		let gb = GB();
		if (!gb) return 1;
		// ANY FIST (owner, 11-04): a fist that is not one of the gloves (Doom's Fist, Brutal Doom's, an empty hand) can
		// never learn it from Gun Bonsai VR, so it plays it as without Gun Bonsai VR: always there
		if (!glove || !IsGloveName(glove.GetClassName())) return 1;
		return gb.GetInt("level", short, 0, 0, glove);
	}

	// A PUNCH MOVE FOR THE FIST IN THAT HAND (owner, 11-04: "Punch with any fist"). One of the gloves: MoveLevel, as
	// before. Any other fist (Doom's Fist, Brutal Doom's, an empty hand): Gun Bonsai VR's glove upgrades are offered to
	// the gloves only, so that fist plays the Melee row at level 1, as without Gun Bonsai VR.
	static int FistLevel(Actor pawn, Weapon fist, String short, Name cvarName)
	{
		if (fist && IsGloveName(fist.GetClassName())) return MoveLevel(pawn, fist, short, cvarName);
		return SVI(cvarName, 0) != 0 ? 1 : 0;
	}

	// RSQ SCORE's combo ledger: this player's move `id` touched that monster (RS_ScoreService "touch", by name; nothing
	// without RSQ Score). The ids are the Score hooks of GBOVR_TREES.md 4.1.
	static void Touch(String id, Actor pawn, Actor victim)
	{
		if (!pawn || !pawn.player || !victim) return;
		let s = Svc("RS_ScoreService");
		if (s) s.GetInt("touch", id, pawn.PlayerNumber(), 0, victim);
	}

	// A GLOVE'S BLOW THAT IS NOT A PUNCH (a fall, a shockwave, a shove): its inflictor, a helper Gun Bonsai VR pays to that
	// glove ("claim", the way Wall Splat's slam is paid), so the glove earns it while its punch upgrades -- which read the
	// last punch off the glove itself -- do not count it as that punch again. Without Gun Bonsai VR, or a glove, the
	// player is the inflictor.
	static Actor Blow(PlayerPawn by, Weapon glove, Vector3 at)
	{
		if (!by) return null;
		if (!glove || !glove.owner || !GBAny()) return by;
		let hit = Actor.Spawn("RSQML_GloveBlow", at, NO_REPLACE);
		if (!hit) return by;
		hit.target = by;
		Claim(hit, glove);
		return hit;
	}

	// THE MOVE'S NUMBERS stay with the upgrade (Gun Bonsai VR's RSQ_Upgrade_* classes, "upgrade.num"). Without
	// Gun Bonsai VR, fb: that upgrade's level 1, copied from its formula.
	static double Num(String what, int lv, double param, double fb)
	{
		let gb = GB();
		return gb ? gb.GetDouble("upgrade.num", what, lv, param) : fb;
	}

	// a helper actor (master = the glove) paid to that glove by Gun Bonsai; nothing without it
	static void Claim(Actor a, Weapon w)
	{
		let gb = GBAny();
		if (!gb || !a || !w) return;
		a.master = w;
		gb.GetInt("claim", "", 2, 0, a);   // 2 = Gun Bonsai VR's HINT_MELEE
	}

	// STAGGER: held in its pain frame. Gun Bonsai VR's own (RSQ_Dazed, which its Executioner reads) when it is
	// loaded, else the same thing done here.
	static void Stagger(Actor mo, int tics)
	{
		if (!mo || mo.health <= 0 || tics <= 0 || mo.bBoss) return;
		let gb = GBAny();
		if (gb && gb.GetInt("stagger", "", tics, 0, mo) == 1) return;
		if (!mo.bIsMonster) return;
		State p = mo.FindState("Pain");
		if (p) mo.SetState(p);
		if (mo.tics >= 0 && mo.tics < tics) mo.tics = tics;
	}

	// ---- which weapon is which, by class name ---------------------------------------------------------------
	static clearscope bool IsGloveName(String n) { return n.Left(9) ~== "SPO_Glove" || n.Left(9) ~== "RSQ_Glove"; }
	static clearscope bool IsSaberName(String n) { return n ~== "UBQS_Saber" || n ~== "UBQS_SaberOff"; }
	static clearscope bool IsShieldName(String n) { return n ~== "SSQ_ShieldSaw"; }

	// WHAT SLAPPERS ONLY LETS YOU KEEP (and what counts as an empty hand for Guard), in any base game: the series'
	// own melee (the gloves, the sabers, the ShieldSaw, the Force hand), anything flagged a melee weapon, anything
	// using no ammo at all, and -- with Gun Bonsai VR -- a weapon Gun Bonsai's own type inference calls melee
	// ("is.melee", which also honours a BONSAIRC `type ... : MELEE` line).
	static bool IsSlapperClass(Class<Actor> c, Actor pawn = null)
	{
		if (!c) return false;
		String n = c.GetClassName();
		if (IsGloveName(n) || IsSaberName(n) || IsShieldName(n) || n ~== "UBQS_ForceHand") return true;
		let w = (Class<Weapon>)(c);
		if (!w) return false;
		let d = GetDefaultByType(w);
		if (!d) return false;
		if (d.bMeleeWeapon) return true;
		if (!d.AmmoType1 && !d.AmmoType2) return true;
		if (pawn)
		{
			let gb = GBAny();
			if (gb && gb.GetInt("is.melee", n, 0, 0, pawn) == 1) return true;
		}
		return false;
	}

	static bool IsFoe(Actor pawn, Actor mo)
	{
		if (!mo || mo == pawn || !mo.bShootable || mo.health <= 0) return false;
		if (mo.player) return deathmatch;
		return mo.bIsMonster && !mo.bFriendly;
	}

	// in its attack wind-up (its Missile or Melee sequence)
	static bool InAttack(Actor mo)
	{
		if (!mo || !mo.CurState) return false;
		State s = mo.FindState("Missile");
		if (s && mo.InStateSequence(mo.CurState, s)) return true;
		s = mo.FindState("Melee");
		if (s && mo.InStateSequence(mo.CurState, s)) return true;
		return false;
	}

	// the first moves of its attack: in vanilla Doom an imp's arm going back, a baron's, a revenant's
	static bool WindingUp(Actor mo)
	{
		if (!mo || !mo.CurState) return false;
		for (int k = 0; k < 2; k++)
		{
			State s = k ? mo.FindState("Melee") : mo.FindState("Missile");
			for (int i = 0; s && i < 2; i++, s = s.NextState) if (s == mo.CurState) return true;
		}
		return false;
	}

	// a line that ends the level: only a real press of Use does that (2026-12-24: a punch or a palm near the exit ended it)
	static bool EndsLevel(Line l) { return l && (l.special == 243 || l.special == 244 || l.special == 74 || l.special == 75); }

	static bool HasSound(String n) { Sound s = n; return int(s) > 0; }

	// WHAT THE BODY SAYS OF A HAND IT KNOWS (2026-12-24, the owner: "bake melee into the avatar"): RSQ Avatar, asked by name. A weapon set that draws hands
	// of its own has weapons that are only a hand, and no list of names here can know them, nor when one of them is holding a shell.
	// 0 not one of those; 1 a fist, a weapon of its own; 2 an empty hand; -1 that hand, busy. (Melee needs no Avatar: without it, always 0)
	static int BodyHand(Weapon w)
	{
		if (!w) return 0;
		let s = Svc("RSQAV_RSQ_BareHands");
		return s ? s.GetInt("hand", "", 0, 0, w) : 0;
	}
	// a hand that is nobody's weapon: its blow is the player's own
	static bool NoWeapon(Weapon w) { return !w || w.GetClassName() == 'RSQ_Hands' || BodyHand(w) == 2; }

	static bool Descends(Actor a, Name n)
	{
		for (class<Object> c = a.GetClass(); c; c = c.GetParentClass())
			if (c.GetClassName() == n) return true;
		return false;
	}

	// ---- SWITCHES AND DOORS BY BLOW (owner, BUGS_1.0 item 13, 2026-11-06: "punch, jab, hook, uppercut, whip, pistol
	// whip, gun buttshove... all of this activates switches") ------------------------------------------------------
	// A blow that meets a line with a special works it, as a Use press on that line would. The LINE'S SPECIAL decides,
	// never its texture: a WAD's custom switch texture is a switch because its line has a special, and the engine flips
	// whatever texture it wears (its ANIMDEFS / SWITCHES entry) the same way. The series' one rule (Whip's crack follows
	// it too): Use if the line takes Use, else UseThrough, else Push, else Impact (a shoot-switch hit by the fist).
	// Line.Activate runs the engine's own P_ActivateLine: the key check and its locked message, the switch's flip and
	// sound, a one-shot switch losing its special, all as for a Use press.
	const LINE_MASK = SPAC_Use | SPAC_UseThrough | SPAC_Push | SPAC_Impact;
	static int LineUseType(Line l)
	{
		if (!l || !l.special || EndsLevel(l)) return 0;
		if (l.activation & SPAC_Use) return SPAC_Use;
		if (l.activation & SPAC_UseThrough) return SPAC_UseThrough;
		if (l.activation & SPAC_Push) return SPAC_Push;
		if (l.activation & SPAC_Impact) return SPAC_Impact;
		return 0;
	}
	// the first wall along from -> from + dir * dist: a line with a special there is worked. TRF_ABSPOSITION so the start
	// is the hand itself (gloves.zs ClearPath says why), TRF_THRUACTORS so a body in the way is not the wall.
	// MELEE OPENS SWITCHES (rsqml_punch_use, owner 2026-12-07): the punch and the gun butt shove read the row too, as
	// its name says (until then it switched only BD22 VR's whip, butt strike and VR punch, club.zs LineUse / PunchUse).
	static bool UseLineAlong(PlayerPawn pmo, Vector3 from, Vector3 dir, double dist, String who)
	{
		if (!pmo || dist <= 0 || dir.Length() < 0.0001) return false;
		if (RSQML_Club.UserI(pmo, 'rsqml_punch_use', 1) == 0) return false;
		dir = dir.Unit();
		FLineTraceData t;
		pmo.LineTrace(VectorAngle(dir.x, dir.y), dist, VectorAngle(dir.xy.Length(), -dir.z),
			TRF_ABSPOSITION | TRF_THRUACTORS, from.z, from.x, from.y, t);
		if (t.HitType != TRACE_HitWall || !t.HitLine) return false;
		Line l = t.HitLine;
		int type = LineUseType(l);
		if (!type) return false;
		int sp = l.special;
		bool ok = l.Activate(pmo, t.LineSide, type);
		if (Debug() > 0) Console.Printf("RSQML %s on line %d (special %d, as %s): %s", who, l.Index(), sp,
			type == SPAC_Use ? "Use" : type == SPAC_UseThrough ? "UseThrough" : type == SPAC_Push ? "Push" : "Impact", ok ? "worked" : "refused");
		return ok;
	}
}

// ---- THE HANDS ---------------------------------------------------------------------------------------------
// QuestZDoom writes the controllers into AttackPos / OffhandPos (absolute map positions) for the camera player
// only, once per rendered frame. Each hand is its own controller. A probe may stand in for a controller (RSQML_Sim,
// headless testing only).
class RSQML_Hands play
{
	const ARM_MAX = 96.0;

	static Vector3, bool Pos(PlayerPawn pmo, int h)
	{
		if (!pmo || !pmo.player) return (0, 0, 0), false;
		let sim = RSQML_Sim.Get();
		int i = pmo.PlayerNumber() * 2 + h;
		if (sim && sim.simOn[i]) return sim.simHand[i], true;
		// ONE READING A TIC: eleven askers a tic worked the same hand out afresh. The answer is kept while what it is made
		// of stands: the tic, the pawn, its place and eye height, the engine's hand
		Vector3 raw = h == 0 ? pmo.AttackPos : pmo.OffhandPos;
		if (sim && sim.readTic[i] == level.maptime + 1 && sim.readMo[i] == pmo && sim.readRaw[i] == raw
			&& sim.readAt[i] == pmo.Pos && sim.readEye[i] == pmo.player.viewz) return sim.readHand[i], sim.readOk[i];
		Vector3 p; bool ok;
		[p, ok] = Read(pmo, h);
		if (sim)
		{
			sim.readTic[i] = level.maptime + 1; sim.readMo[i] = pmo; sim.readRaw[i] = raw;
			sim.readAt[i] = pmo.Pos; sim.readEye[i] = pmo.player.viewz;
			sim.readHand[i] = p; sim.readOk[i] = ok;
		}
		return p, ok;
	}
	private static Vector3, bool Read(PlayerPawn pmo, int h)
	{
		// out of VR the engine writes both hands to the pawn's chest (hw_vrmodes.cpp SetUp): never a real pose
		if (!pmo.OverrideAttackPosDir || !pmo.player.PlayInVR) return (0, 0, 0), false;
		if (pmo.AttackPos == pmo.OffhandPos) return (0, 0, 0), false;
		Vector3 p = h == 0 ? pmo.AttackPos : pmo.OffhandPos;
		if (p == (0, 0, 0)) return p, false;
		// 2026-11-03: the frame's hand carried to where the body is this tic (RSQML_HandSync), or a tic with no frame
		// read a still hand as a step-long swing (owner: "strafing left and right causes the melee 'whoosh'")
		p = RSQML_HandSync.Fix(pmo, p, h);
		Vector3 d = p - pmo.Pos;
		if (d.xy.Length() > ARM_MAX || d.z < -ARM_MAX || d.z > pmo.Height + ARM_MAX) return p, false;
		return p, true;
	}

	// the eyes in the map: viewz + the headset's height - the height the engine
	// built the view from
	// THE HANDS RECORD, ONE YAW-STEP RECORD A PLAYER (work order item 2; codereads/Melee.md step 1). The punches
	// (gloves.zs) and the shoves (shove.zs) each kept a record of their own and noted the same pawn's angle into it on
	// the same tics, so the two held the same steps. This is that one record, noted by whoever asks first in a tic.
	// NOT in it, because theirs are not the same record: the clubs' (club.zs adds a frame's turn to its own as two
	// steps), the throw's (its own class) and the gesture reader's (generated, cleared while idle).
	static RSQML_TurnGuard Turn(PlayerPawn pmo)
	{
		let sim = RSQML_Sim.Get();
		if (!sim || !pmo || !pmo.player) return null;
		int n = pmo.PlayerNumber();
		if (n < 0 || n >= MAXPLAYERS) return null;
		if (!sim.hTurn[n]) sim.hTurn[n] = new('RSQML_TurnGuard');
		if (sim.hTurnTic[n] != gametic + 1) { sim.hTurnTic[n] = gametic + 1; sim.hTurn[n].Note(pmo.angle); }
		return sim.hTurn[n];
	}
	static Vector3 EyePos(PlayerPawn pmo)
	{
		double u = RSQML.UnitsPerMetre(), ps = RSQML.Stretch();
		double hmdH = (pmo.HmdPosition.y + (vr_height_adjust)) * u / ps;
		double h = (vr_crouch_use_button) ? RSQML.StandEyeHeight(pmo) : hmdH;
		return (pmo.Pos.x, pmo.Pos.y, pmo.player.viewz + hmdH - h);
	}

}

// A probe's stand-in for the controllers (headless testing; nothing sets it in play).
class RSQML_Sim : StaticEventHandler
{
	bool simOn[MAXPLAYERS * 2];
	Vector3 simHand[MAXPLAYERS * 2];
	static RSQML_Sim Get() { return RSQML_Sim(StaticEventHandler.Find("RSQML_Sim")); }

	// ---- WHAT IS KEPT FOR THE TIC, or longer (2026-12-22) ----
	// each hand's reading (RSQML_Hands.Pos)
	transient int readTic[MAXPLAYERS * 2];
	transient Actor readMo[MAXPLAYERS * 2];
	transient Vector3 readRaw[MAXPLAYERS * 2], readAt[MAXPLAYERS * 2], readHand[MAXPLAYERS * 2];
	transient double readEye[MAXPLAYERS * 2];
	transient bool readOk[MAXPLAYERS * 2];
	RSQML_TurnGuard hTurn[MAXPLAYERS];   // RSQML_Hands.Turn: each player's one yaw-step record
	int hTurnTic[MAXPLAYERS];
	// HAND STATE TOLD BY ITS OWNER (work order item 2; codereads/Melee.md step 2). What RSQ Distance Grab's hands carry was
	// asked of it by name for each hand each tic (barrelaim.zs HeldBarrel, gloves.zs Carrying). A Distance Grab that tells
	// (hold.zs TellHeld -> service.zs "told.hold") is believed from its first word; until then, and again after every
	// map start and every load, it is asked as before. The console player's two hands (all Distance Grab answers for).
	transient Actor toldThing[2];
	transient bool toldKnown[2];
	// THE RING, TOLD (work order item 11, 2026-12-23): RSQ Wheel says when its ring opens and closes, and where it stands
	// once a second (its wr_ring_open.zs tellOpen -> service.zs "told.wheel"). toldWheel: 0 not heard, 1 closed, 2 open;
	// believed while it was heard within WHEEL_HEARD tics (two of its hellos), else the Wheel is asked as before
	// (shove.zs Quiet).
	transient int toldWheel, toldWheelTic;
	// THE GRAPPLE, TOLD (work order item 17, 2026-12-23): RSQ Grapple says what its hook is doing when it changes and once
	// a second (its core.zs TellMelee -> service.zs "told.grapple"). toldGrapple: 0 not heard, else 1 + the bits (1 the
	// hook is working, 2 in the air after a kick-off); for this machine's player, believed as the ring's word is.
	transient int toldGrapple, toldGrappleTic;
	bool GrappleTold() { return toldGrapple != 0 && gametic - toldGrappleTic <= WHEEL_HEARD && gametic >= toldGrappleTic; }
	const WHEEL_HEARD = 70;
	bool WheelTold() { return toldWheel != 0 && gametic - toldWheelTic <= WHEEL_HEARD && gametic >= toldWheelTic; }
	override void WorldLoaded(WorldEvent e) { toldKnown[0] = false; toldKnown[1] = false; toldThing[0] = null; toldThing[1] = null; toldWheel = 0; toldGrapple = 0; }
	override void WorldUnloaded(WorldEvent e) { toldKnown[0] = false; toldKnown[1] = false; toldThing[0] = null; toldThing[1] = null; toldWheel = 0; toldGrapple = 0; }
	// RSQ Gun Bonsai VR, or null (RSQML.GB): asked again after a second
	private transient int gbTic;
	private transient Service gbNow;
	Service Bonsai()
	{
		if (gbTic > 0 && level.maptime < gbTic + TICRATE && level.maptime >= gbTic) return gbNow;
		gbTic = max(level.maptime, 1);
		let s = RSQML.GBAny();
		gbNow = (s && s.GetInt("loaded") == 1) ? s : null;
		return gbNow;
	}
	// which weapon classes are Brutal Doom's fists (RSQML_Gloves.IsBDFistClass): a class never changes its answer
	private Map<Name, bool> fistCls;
	bool BDFist(Class<Actor> c)
	{
		if (!c) return false;
		bool known, yes;
		[yes, known] = fistCls.CheckValue(c.GetClassName());
		if (known) return yes;
		yes = RSQML_Gloves.LooksBDFist(c);
		fistCls.Insert(c.GetClassName(), yes);
		return yes;
	}
	// each player's RSQML_Body (guard.zs Ensure), so his 200-item inventory is not searched for it every tic
	transient Inventory body[MAXPLAYERS];

	// THE MENU'S GUN BONSAI VR GATING (RSQML_Service GetIntUI "menu.locked", service.zs): the console player's levels of
	// the gated rows' upgrades, asked of Gun Bonsai VR once a second here in play (ui code cannot ask it). -1: not asked.
	//   0 WallSplat, 1 GroundPound, 2 ClearOut (the better glove)
	transient int menuLv[3];
	transient int menuTic;
	override void WorldTick()
	{
		if (menuTic > 0 && level.maptime < menuTic + 35 && level.maptime >= menuTic) return;
		menuTic = max(level.maptime, 1);
		let gb = RSQML.GB();
		let mo = players[consoleplayer].mo;
		if (!gb || !mo) { for (int i = 0; i < 3; i++) menuLv[i] = -1; return; }
		let gm = Weapon(mo.FindInventory("RSQ_Glove"));
		let go = Weapon(mo.FindInventory("RSQ_GloveOff"));
		static const String GL[] = { "WallSplat", "GroundPound", "ClearOut" };
		for (int i = 0; i < 3; i++)
			menuLv[i] = max(gm ? gb.GetInt("level", GL[i], 0, 0, gm) : 0, go ? gb.GetInt("level", GL[i], 0, 0, go) : 0);
	}
}

// ---- A RUMBLE on one controller (moved from Gun Bonsai VR with its name: a save may hold one) ---------------
// The series' haptic route, as RSQ_Saber's UBQS_Buzzer does it: A_QuakeEx QF_WAVE, re-issued each tic, X the left
// controller and Y the right. Local to its owner (tremor 8).
class RSQ_Buzz : Actor
{
	Actor feels;
	bool left;
	double amp;
	int total, leftTics;
	Default { +NOINTERACTION +NOBLOCKMAP +NOSECTOR +NOGRAVITY +DONTSPLASH +NOTONAUTOMAP RenderStyle "None"; }

	static void Start(Actor who, int hand, double k, int tics)
	{
		if (!who || !who.player) return;
		bool lefty = false;
		if (!multiplayer) {  lefty = vr_control_scheme >= 10; }
		let q = RSQ_Buzz(Actor.Spawn("RSQ_Buzz", who.pos));
		if (!q) return;
		q.feels = who;
		q.left = (hand == 1) != lefty;
		q.amp = clamp(k, 0.12, 1.0);
		q.total = clamp(tics, 1, 16);
		q.leftTics = q.total;
	}

	override void Tick()
	{
		Super.Tick();
		if (bDestroyed) return;
		if (!feels || leftTics <= 0) { Destroy(); return; }
		SetOrigin(feels.pos, true);
		double a = amp * leftTics / double(total) / 3.2;
		leftTics--;
		A_QuakeEx(left ? a : 0.0, left ? 0.0 : a, 0, 2, 0, 8, "", QF_WAVE, 17.5, 17.5, 1);
	}
	States { Spawn: TNT1 A 20; Stop; }
}

// A glove's blow that is not a punch (RSQML.Blow): nothing but a name Gun Bonsai can pay to the glove.
class RSQML_GloveBlow : Actor
{
	Default { +NOINTERACTION +NOBLOCKMAP +NOSECTOR +NOGRAVITY +DONTSPLASH +NOTONAUTOMAP RenderStyle "None"; }
	States { Spawn: TNT1 A 2; Stop; }
}

// A RUN OF SNAP TURNS IS NO BLOW (2026-12-14 code read; owner 04:50: "snap turn still fires melee attacks when snap-turning
// rapidly"). RSQML_TurnGuard, one per hand reader, the SAME code in RSQ Melee (RSQML_), BD22 VR Reloaded and the weapon sets
// (RSVR_). Offline replay (no engine): /tmp/snaprun/sim.py, 0 false blows for runs of 3-6 snaps 4-10 tics apart, both ways,
// RSQ Wheel's hand-back, split arrivals, moving hands, 90 Hz to 8 Hz; a jab right after the run still lands.
// WHY THE 12-12 RULES STILL FIRED. They counted: every yaw step OWED one hand arrival, a tic the hand moved PAID one, at
// most 3 owed, and the debt ran out TURN_WAIT tics after the step that set it. A snap is not one arrival, and a move is not
// always one: (1) on a headset the hand is never still, so a hand moving for real on a step's tic "paid" for a turn that
// had not arrived, and the turn then came as a 9-24 unit jump the next tic; (2) QuestZDoom's one-frame lag turns the hands
// out and back (two moves for one step), so the second was read; (3) both hands' frames can come a tic apart, and the
// heading a tic before the place; (4) in a run the next snap's step paid the last one's arrival, or the cap (3) was hit,
// or the 2-tic lag window ended between snaps. Any of these left one arrival read as a punch, a shove or a strike.
// THE RULE NOW: no count. Every yaw step of SNAP_DEG or more in a tic (the live yaw, every tic: Note; or both hands' frame
// seen turning with no yaw step at all, the RSQ Wheel hand-back ordered first: Add) is KEPT for KEEP tics (the event lag
// + the slowest frame: 35 tics; MAXN at most, the oldest dropped). While any is kept, a hand move from p to c (its place
// round the body's vertical axis) that a turn by a combination of the kept steps explains -- what is left after the turn
// is no more than FIT_TOL + half the raw move -- is that turn arriving (Fit answers the angle): the reader takes the turn
// out of the move (or starts its history again) and reads what is left. A hand that was still reads ~0, however many
// snaps, however late, in whatever order its frames come; a real swing made in or right after the run is the part the
// turn does not explain, read as before. The levels the hands' frame can hold are the yaw before the run and after each
// step (partial sums); a frame may lag the body's yaw by a level and catch up by any number of levels, so a move may be
// any difference of two such differences (Cands).
class RSQML_TurnGuard play
{
	const KEEP = 35;		// tics a yaw step's turn may still arrive at the hands (2 events + the slowest frame, ~8 Hz)
	const MAXN = 16;		// steps kept at most (a snap every 2 tics for a whole second)
	const SNAP_DEG = 10.0;	// a yaw step this big in a tic is a turn, not a head or a stick sweep
	const FIT_TOL = 1.5;	// map units a turned hand may miss its new place by (quarter-unit packing, a frame's drift)
	const MAXC = 64;		// turns tried at most
	double stepD[MAXN];
	int stepAt[MAXN];
	int n;
	double yawLast;
	bool yawHave;
	int candAt;
	Array<double> cand;	// the turns tried (Cands)
	Array<double> lv;	// the levels the frame can hold
	Array<double> d1;	// the differences of two levels

	// every tic, before the hands are read: the pawn's live yaw
	void Note(double yaw)
	{
		if (yawHave && abs(Actor.DeltaAngle(yawLast, yaw)) >= SNAP_DEG)
			Add(Actor.DeltaAngle(yawLast, yaw));
		yawLast = yaw;
		yawHave = true;
	}

	void Add(double d)
	{
		Prune();
		if (n >= MAXN)
			Drop(1);
		stepD[n] = d;
		stepAt[n] = level.maptime;
		n++;
		candAt = -1;
		memoN = 0;
	}

	void Clear()
	{
		n = 0;
		candAt = -1;
		memoN = 0;
		yawHave = false;
	}

	private void Drop(int k)
	{
		for (int i = k; i < n; i++)
		{
			stepD[i - k] = stepD[i];
			stepAt[i - k] = stepAt[i];
		}
		n -= k;
		candAt = -1;
	}

	private void Prune()
	{
		int now = level.maptime;
		int k = 0;
		while (k < n && (now - stepAt[k] > KEEP || stepAt[k] > now))
			k++;
		if (k > 0)
			Drop(k);
	}

	// a yaw step in the last KEEP tics
	bool Active()
	{
		Prune();
		return n > 0;
	}

	private bool InD1(double x)
	{
		for (int i = 0; i < d1.Size(); i++)
			if (abs(Actor.DeltaAngle(d1[i], x)) < 0.5)
				return true;
		return false;
	}
	private bool InCand(double x)
	{
		for (int i = 0; i < cand.Size(); i++)
			if (abs(Actor.DeltaAngle(cand[i], x)) < 0.5)
				return true;
		return false;
	}

	private void Cands()
	{
		if (candAt == level.maptime)
			return;
		candAt = level.maptime;
		cand.Clear();
		lv.Clear();
		lv.Push(0);
		double s = 0;
		for (int i = 0; i < n; i++)
		{
			s += stepD[i];
			lv.Push(s);
		}
		d1.Clear();
		d1.Push(0);
		for (int i = 0; i < lv.Size(); i++)
			for (int j = 0; j < lv.Size(); j++)
			{
				double x = Actor.Normalize180(lv[j] - lv[i]);
				if (!InD1(x))
					d1.Push(x);
			}
		for (int i = 0; i < d1.Size() && cand.Size() < MAXC; i++)
			for (int j = 0; j < d1.Size() && cand.Size() < MAXC; j++)
			{
				double x = Actor.Normalize180(d1[i] + d1[j]);
				if (abs(x) >= SNAP_DEG * 0.5 && !InCand(x))
					cand.Push(x);
			}
	}

	// the turn (degrees) that explains a hand's move from p to c -- both its place round the body's vertical axis, in any
	// one frame, map units -- or 0: no step kept, or no turn explains it
	// THE HANDS RECORD, ONE TURN CHECK (work order item 2; codereads/Melee.md step 1: "six turn checks become one"). The
	// punches and the shoves ask this of the same record (RSQML_Hands.Turn) with the same two places of the same hand in
	// the same tic: the answer is kept for the tic, by its question. A new yaw step, or Clear, forgets the kept answers.
	private int memoTic, memoN;
	private Vector3 memoP[4], memoC[4];
	private double memoA[4];
	double Fit(Vector3 p, Vector3 c)
	{
		if (!Active())
			return 0;
		if (memoTic != level.maptime + 1) { memoTic = level.maptime + 1; memoN = 0; }
		for (int i = 0; i < memoN; i++) if (memoP[i] == p && memoC[i] == c) return memoA[i];
		double a = FitNow(p, c);
		if (memoN < 4) { memoP[memoN] = p; memoC[memoN] = c; memoA[memoN] = a; memoN++; }
		return a;
	}
	private double FitNow(Vector3 p, Vector3 c)
	{
		Cands();
		double raw = (c - p).Length();
		double best = raw, bestA = 0;
		for (int i = 0; i < cand.Size(); i++)
		{
			double r = (c - TurnBy(p, cand[i])).Length();
			if (r < best)
			{
				best = r;
				bestA = cand[i];
			}
		}
		if (bestA != 0 && best <= FIT_TOL + 0.5 * raw)
			return bestA;
		return 0;
	}

	static clearscope Vector3 TurnBy(Vector3 v, double a)
	{
		double c = cos(a), s = sin(a);
		return (v.x * c - v.y * s, v.x * s + v.y * c, v.z);
	}

	// both hands' places turned round the body together by the same angle in one sample (SNAP_DEG or more, within 3 degrees
	// of each other), their distance from it and their height kept (2 units): the tracking space turning, which no pair of
	// arms does; 0 otherwise. A reader that sees no yaw step at all (RSQ Wheel's hand-back ordered before it) Adds this
	// turn and its undoing.
	static double Rigid(Vector3 p0, Vector3 c0, Vector3 p1, Vector3 c1)
	{
		double a0 = RoundBody(p0, c0), a1 = RoundBody(p1, c1);
		if (abs(a0) < SNAP_DEG || abs(a1 - a0) > 3.0)
			return 0;
		return a0;
	}
	static double RoundBody(Vector3 a, Vector3 b)
	{
		double la = a.xy.Length(), lb = b.xy.Length();
		if (la < 4 || lb < 4 || abs(la - lb) > 2.0 || abs(a.z - b.z) > 2.0)
			return 0;
		return Actor.DeltaAngle(VectorAngle(a.x, a.y), VectorAngle(b.x, b.y));
	}
}
