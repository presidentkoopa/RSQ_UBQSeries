// RSQ Companion -- HIS GRENADES (work order F3; owner 2026-12-23 14:03: "the series has the shieldsaw, grapple,all sorts of
// shit. do deep dives here").
//
// WITH RSQ GRENADE LOADED HE CARRIES ITS GRENADES AND THROWS THEM: on your word, at the place you point; and by himself,
// when what he is fighting stands in a crowd. Never where the blast could reach you, and never at his own feet.
//
// WHAT IS RSQ GRENADE'S (read 2026-12-23: Grenade/zscript/rsqgn/thrown.zs, hand.zs Throw and QuickThrow, weapon.zs; nothing
// of it is changed, and nothing of it is copied into this pack):
//   the grenade     its own thrown grenade, RSQGN_Thrown, made by name. Left as it is made it is a frag with the pack's own
//                   fuse and its whole blast (thrown.zs 97: the fuse; 333-334: a damage share never set counts as 1): 85 over
//                   200 units, then 75 over 255 (352-353). Its look, its bounce, its beep and its blast are all its own.
//   whose blast     RSQ Grenade pays a blast to the grenade's `target` and reads that player's grenade upgrades off him
//                   (thrown.zs Blast). So the target is YOU: his grenade is as good as yours and its kills are yours. The same
//                   blast would hurt you (XF_HURTSOURCE), which is why NADE_SAFE_YOU is kept on every throw.
//   his grenades    its own ammo item, RSQGN_Ammo, real in his inventory: two to start with, and one more each time your
//                   own count goes up, to four
//   how it falls    0.35 of Doom's gravity, RSQ Grenade's own for a thrown thing (throw.zs FALL_GRAVITY)
//   the order       FRAG OUT, a thing you carry as his other orders are; its picture is him with one in his hand (graphics/RQCIFG.png)
//   the sound       rsqgn/toss
// WHAT IS THIS LANE'S: how fast it leaves him (NADE_SPEED: a lob that lands on the place, worked out from the fall), the
// margins, what counts as a crowd, and how often he may throw one unasked.
// HIS THROW IS A FILMED ONE (owner 14:52: "get that throwing move in"): the Carnegie Mellon database's "Catch And Throw"
// (143_20), a throw with the left arm, in his table of moves as "throw" (tools/mocap/clips.txt). His whole body is in it
// and his left arm follows the film while his right keeps the gun (body.zs DoArm). It is played half as fast again as
// filmed, and THE GRENADE LEAVES HIS HAND ON THE TIC THE FILMED HAND WAS FASTEST: tic 31 of the clip's 59 (the tool that
// made the table measured it: 5.4 m/s at 4.15 s). With captured moves off, or no such move in the table, it leaves his
// hand after NADE_WIND tics with no swing, as before.
// Menu: His Grenades.
//
// A PACK'S OWN GRENADES (NOT COMPILED, NOT RUN). A pack whose table says `nade <ammo> <Service>` (guns.zs) has him throw its grenade in place of RSQ Grenade's. All else is
// as above: when, where, how often, how many, his arm. That Service is asked, with the ammo's class as stringArg and him as objectArg:
//   GetDouble "nade.gravity"       the Gravity its grenade flies with (0: NADE_GRAV)
//   GetObject "nade"               it makes one at his naFrom and answers with it; doubleArg is how many tics it will fly, for its fuse. This file gives it its speed.
//                                  Whose it is, and that it hurts neither you nor the squad, is the pack's to see to. null: none, and it costs him none
//
// WHERE IT GOES (NaLob): the whole way through the air is looked along, not only up to its top and down; with a ceiling in the way he throws flatter and harder, and if that
// does not clear it either he does not throw. To where you will be in a second he throws none, nor over you.

class RSQCO_CmdFrag : RSQCO_Command
{
	Default { Tag "Rip: Frag Out"; Inventory.Icon "RQCIFG"; }
	override bool Give(RSQCO_Marine him)
	{
		let pmo = PlayerPawn(owner);
		if (pmo == null || pmo.player == null) return false;
		// the place your gun hand points at (your eyes, without a headset): the line GO WHERE I POINT reads (commands.zs)
		Vector3 from = (pmo.pos.xy, pmo.player.viewz);
		double yaw = pmo.angle, pit = pmo.pitch;
		if (RSQCO_Hands.InVR(pmo))
		{
			from = pmo.AttackPos;
			Vector3 ap = pmo.AttackDir(pmo, pmo.angle, pmo.pitch);
			yaw = ap.x; pit = ap.y;
		}
		FLineTraceData tr;
		if (!pmo.LineTrace(yaw, 1600, pit, TRF_ABSPOSITION, from.z, from.x, from.y, tr) || tr.HitType == TRACE_HitNone) return false;
		Vector3 to = tr.HitLocation, along = tr.HitDir;
		if (tr.HitType == TRACE_HitWall) to -= along * 16.0;                                     // (this side of the wall)
		else if (tr.HitType == TRACE_HitCeiling) to = (to.xy, RSQCO_Marine.FloorAt(to.xy));       // (under it)
		if (tr.HitType == TRACE_HitActor && tr.HitActor != null) to = tr.HitActor.pos;
		him.FragOrder(to);
		return true;
	}
}

extend class RSQCO_Marine
{
	// NADE_START (a setting now: tune.zs) was 2;
	// NADE_MOST (a setting now: tune.zs) was 4;
	const NADE_SAFE_YOU = 320.0;    // from you, where it lands: its blast reaches 255
	const NADE_SAFE_HIM = 290.0;    // from him
	const NADE_FAR = 720.0;         // he does not throw further
	const NADE_SPEED = 16.0;        // units a tic along the floor
	const NADE_GRAV = 0.35;
	// NADE_CROWD (a setting now: tune.zs) was 3;           // this many monsters...
	const NADE_CROWD_R = 160.0;     // ...within this of the one he fights
	// NADE_EVERY (a setting now: tune.zs) was 700;         // tics between two he throws unasked: twenty seconds
	const NADE_WIND = 12;           // tics from deciding to letting go, when there is no filmed throw to time it by
	const NADE_RATE = 1.5;          // the filmed throw is played this many times as fast
	const NADE_LETGO = 31.0;        // the clip's tic on which the hand lets go
	const NADE_LONGEST = 45;        // tics: if the throw has not got there by then, let go anyway
	bool nadeSwing;                 // the filmed throw is playing

	bool nadeGiven;
	int nadeSeen, nadeNext, nadeWind, nNade;
	Vector3 nadeAt;
	transient CVar cvNades;

	bool NadesOn()
	{
		if (hand == null || leader == null || (!NaPack() && (hand.series == null || !hand.series.has[RSQCO_Series.M_GRENADE]))) return false;
		if (cvNades == null) cvNades = CVar.FindCVar("rsqco_nades");
		return cvNades == null || cvNades.GetBool();
	}

	// (by name at run time: without RSQ Grenade there are no such classes)
	class<Actor> NadeClass() { String n = "RSQGN_Thrown"; class<Actor> c = n; return c; }
	class<Inventory> NadeAmmo()
	{
		String n = NaPack() ? hand.guns.naAmmo : "RSQGN_Ammo";
		class<Inventory> c = n;
		return c;
	}

	// ---- a pack's own, and the way through the air
	const NA_LOOK = 35;             // tics till he looks again, when there was no way for it
	const NA_PIN = 350;             // tics till he believes that you have one less (a pin pulled and put back: out of your pockets, and in again)
	transient RSQCO_Guns naOf; transient Service naSvc;      // (found again after a load)
	Vector3 naFrom;                 // where it leaves him: the pack's Service reads it
	double naPace;                  // along the floor, this one
	int naFell;
	bool naAsked;                   // your order, not his own idea
	bool NaPack()
	{
		if (hand == null || hand.guns == null) return false;
		if (naOf != hand.guns)
		{
			naOf = hand.guns; naSvc = null;
			if (naOf.naFires != "")
			{
				class<Inventory> c = naOf.naAmmo;
				let it = ServiceIterator.Find(naOf.naFires);
				if (c != null) naSvc = it.Next();
			}
		}
		return naSvc != null;
	}
	// what it falls by, units a tic, a tic: the engine's own sum
	private double NaFall()
	{
		double gr = NADE_GRAV;
		if (NaPack())
		{
			gr = naSvc.GetDouble("nade.gravity", hand.guns.naAmmo, mate, 0, self);
			if (gr <= 0) gr = NADE_GRAV;
		}
		return gr * level.gravity * CurSector.gravity * 0.00125;
	}
	// is all of this lob in the open, and under the ceiling?
	private bool NaClear(Vector3 from, Vector3 to, double pace)
	{
		Vector3 d = to - from;
		double far = d.xy.Length();
		double t = max(far / pace, 1.0), fall = NaFall();
		double vz = d.z / t + 0.5 * fall * t;
		int n = clamp(int(far / 90.0) + 1, 4, 8);
		Vector3 a = from;
		for (int i = 1; i <= n; i++)
		{
			double u = t * i / n;
			Vector3 b = from + (d.x * i / n, d.y * i / n, vz * u - 0.5 * fall * u * u);
			if (i == n) b = to + (0, 0, 12.0);
			if (!level.IsPointInLevel(b) || !WsRay(a, b, false)) return false;
			Sector s = level.PointInSector(b.xy);
			if (i < n && s.ceilingplane.ZatPoint(b.xy) < b.z + 12.0) return false;
			a = b;
		}
		return true;
	}
	// can he lob one there, and how hard? (sharp.zs KxLob looked along two straight lines, and those run under the bow it flies in)
	bool NaLob(Vector3 to)
	{
		static const double PACES[] = { 16.0, 21.0, 27.0 };     // (NADE_SPEED, and two flatter ones)
		naPace = NADE_SPEED;
		if (!KxOn()) return true;
		Vector3 from = pos + (0, 0, height * 0.75);
		for (int i = 0; i < 3; i++) if (NaClear(from, to, PACES[i])) { naPace = PACES[i]; return true; }
		return false;
	}
	// unasked: you are not on your way there, nor in its way
	private bool NaYours(Vector3 to)
	{
		if (lsCue != "") return false;
		Vector2 by = leader.vel.xy * 35.0;
		if (BrainOn()) by = rvStride * 35.0;                    // (how far you really went this tic: in the headset the engine takes your speed from you. rival.zs RivalTick)
		if (by.Length() > 320.0) by = by.Unit() * 320.0;
		return (to.xy - (leader.pos.xy + by)).Length() <= NADE_SAFE_YOU || ThroughHim(pos, to);
	}
	// a place for one, unasked: he throws, or looks again in a second
	private bool NaTry(Vector3 to, String why)
	{
		if (!NadeGood(to) || NaYours(to) || NadeShut(to)) return false;
		if (!NaLob(to)) { nadeNext = max(nadeNext, level.maptime + NA_LOOK); return false; }
		NadeBegin(to, why);
		return true;
	}

	// is this a place a grenade may land?
	bool NadeGood(Vector3 at)
	{
		if (HallNoNades()) return false;
		double far = (at.xy - pos.xy).Length();
		return far > NADE_SAFE_HIM && far < NADE_FAR && (lsCue != "" || (at.xy - leader.pos.xy).Length() > NADE_SAFE_YOU);
	}

	int NadeCrowd(Actor mid, double far = NADE_CROWD_R)
	{
		int n = 0;
		let it = BlockThingsIterator.Create(mid, far);
		while (it.Next())
		{
			Actor mo = it.thing;
			if (mo != null && Hostile(mo) && mid.Distance2D(mo) <= far) n++;
		}
		return n;
	}

	// is something in the way of his arm? (launch room40: a pinky in his face knocked his grenade back at his feet, and he ran from it, 400 units from you)
	bool NadeShut(Vector3 to)
	{
		FLineTraceData tr;
		LineTrace(atan2(to.y - pos.y, to.x - pos.x), 160.0, -10.0, 0, height * 0.8, 0, 0, tr);
		return tr.HitType == TRACE_HitActor || tr.HitType == TRACE_HitWall;
	}
	void NadeBegin(Vector3 at, String why)
	{
		nadeAt = at; naAsked = false;
		nadeWind = NADE_WIND;
		if (!NaLob(at)) naPace = NADE_SPEED;                    // (the lesson has not asked)
		// the filmed throw, facing where it is going
		Vector2 d = at.xy - pos.xy;
		nadeSwing = body != null && body.DoArm("throw", atan2(d.y, d.x), NADE_RATE);
		if (nadeSwing) nadeWind = NADE_LONGEST;
		nadeNext = level.maptime + NADE_EVERY;
		Say(String.Format("NADE he means to throw: %s, %d off", why, (at.xy - pos.xy).Length()));
	}

	// FRAG OUT (the order): the place you pointed at
	void FragOrder(Vector3 at)
	{
		class<Inventory> am = NadeAmmo();
		ackTics = 30;
		refused = NotYours() || !NadesOn() || am == null || CountInv(am) <= 0 || !NadeGood(at) || nadeWind > 0 || !NaLob(at);
		nOrder++;
		if (refused) { Say("ORDER frag out: no (none left, too near you or him, too far, or no way through the air)"); return; }
		NadeBegin(at, "your order");
		naAsked = true;
	}

	Actor nadeFly;                  // the last he threw, until it is said whose it is
	void NadeThrow()
	{
		class<Actor> gc = NadeClass();
		class<Inventory> am = NadeAmmo();
		bool pack = NaPack();
		if ((gc == null && !pack) || am == null || CountInv(am) <= 0) return;
		if (!NadeGood(nadeAt) || (!naAsked && NaYours(nadeAt))) { Say("NADE held: too near you or him now"); return; }      // you moved while his arm was back
		Vector3 from = pos + (0, 0, height * 0.75);
		if (body != null && body.part[RSQCO_Body.P_HAND_L] != null)
		{
			Vector3 palm = body.part[RSQCO_Body.P_HAND_L].pos;
			if (level.IsPointInLevel(palm) && WsRay(from, palm, false)) from = palm;      // (not out of the far side of a wall he stands against)
		}
		Vector3 d = nadeAt - from;
		double flat = d.xy.Length();
		if (flat < 1.0) return;
		// a lob that comes down on the place: along the floor at the pace that clears the ceiling, and up by as much as the fall takes back in that time
		double pace = naPace > 0 ? naPace : NADE_SPEED;
		double tics = flat / pace;
		Actor g;
		if (pack) { naFrom = from; g = Actor(naSvc.GetObject("nade", hand.guns.naAmmo, mate, tics, self)); }
		else g = Spawn(gc, from, ALLOW_REPLACE);
		if (g == null) return;
		if (!pack) { g.target = TurnedBy(); g.Gravity = NADE_GRAV; }
		double fall = g.GetGravity();                           // (the engine's own sum for a thing's fall, the sector's share in it)
		double vz = d.z / tics + 0.5 * fall * tics;
		g.vel = (d.x / flat * pace, d.y / flat * pace, vz);
		g.angle = atan2(d.y, d.x);
		if (!pack) nadeFly = g;                                 // (a pack's is not RSQ Gun Bonsai VR's: levels.zs would write over whose it is)
		TakeInventory(am, 1);
		if (!pack) A_StartSound("rsqgn/toss", CHAN_WEAPON, CHANF_OVERLAP);
		nNade++;
		Say(String.Format("NADE thrown %d off, up at %.1f, %d left", flat, vz, CountInv(am)));
	}

	// every tic he is on his feet (marine.zs Think)
	void NadeTick()
	{
		// HIS GRENADE PAYS THE GUN IN HIS HANDS, as his fist does (it paid the gun in YOURS: seen 2026-12-24, scene 69). Said two tics
		// after it left his hand, so that his gun's missile upgrades, given as a missile appears, do not make it home or bounce.
		if (nadeFly != null && nadeFly.GetAge() >= 2) { LevelShot(nadeFly, Gun()); nadeFly = null; }
		if (!NadesOn()) return;
		class<Inventory> am = NadeAmmo();
		if (am == null) return;
		int now = level.maptime;
		// his grenades: two to start, and one for each your own count goes up by
		if (!nadeGiven) { nadeGiven = true; GiveInventory(am, NADE_START); nadeSeen = leader.CountInv(am); }
		else if ((now & 15) == 0)
		{
			int yours = leader.CountInv(am);
			if (yours >= nadeSeen || !NaPack()) naFell = 0;
			else
			{
				if (naFell == 0) naFell = now;
				if (now < naFell + NA_PIN) yours = nadeSeen; else naFell = 0;
			}
			int his = CountInv(am);
			int up = yours - nadeSeen;
			if (up > 0) up -= ShareBack(am.GetClassName() .. "", up);       // (one he threw you is not one you found: share.zs)
			if (up > 0 && his < NADE_MOST) GiveInventory(am, min(up, NADE_MOST - his));
			nadeSeen = yours;
		}
		// the order, in your pocket with the others (Command Items)
		if ((now & 31) == 0)
		{
			class<Inventory> oc = "RSQCO_CmdFrag";
			let cvi = CVar.FindCVar("rsqco_items");
			bool want = cvi == null || cvi.GetBool();
			let have = leader.FindInventory(oc);
			if (want && have == null)
			{
				leader.GiveInventory(oc, 1);
			}
			else if (!want && have != null) have.Destroy();
		}
		if (nadeWind > 0)
		{
			nadeWind--;
			wantYaw = atan2(nadeAt.y - pos.y, nadeAt.x - pos.x);                // he faces where it is going (marine.zs stops him)
			angle += clamp(DeltaAngle(angle, wantYaw), -25.0, 25.0);
			bool letGo = nadeWind == 0;
			if (nadeSwing && body != null && body.ArmIn("throw") && body.ShotAt() >= NADE_LETGO) letGo = true;      // the filmed hand is at its fastest
			if (nadeSwing && (body == null || !body.ArmIn("throw"))) { nadeWind = 0; nadeSwing = false; return; }             // the move was cut (a dive): nothing thrown
			if (letGo) { nadeWind = 0; nadeSwing = false; NadeThrow(); }
			return;
		}
		// by himself: what he is fighting stands in a crowd, far enough from you and from him
		if (foe != null && now >= nadeNext && foeSeen == now && !holdFire && OnFloor() && CountInv(am) > 0 && (now & 7) == 0 && body != null && !body.shotOn)
		{
			// (what flies high over the floor: a grenade would only pass through where it is)
			if (BnMay(BNA_NADE, foe) && (!(foe.bNoGravity || foe.bFloat) || foe.pos.z - foe.floorz < 96.0) && NadeCrowd(foe) >= NADE_CROWD)
			{
				Vector3 q = KxNade(foe.pos);                    // (where they will be: sharp.zs)
				if (foe.bNoGravity || foe.bFloat) q = (q.xy, FloorAt(q.xy));
				NaTry(q, "a crowd");
			}
		}
		// ...and after what has just gone behind something (sharp.zs)
		else if (foe != null && now >= nadeNext && foeSeen != now && !holdFire && !NotYours() && OnFloor() && CountInv(am) > 0 && (now & 7) == 0 && body != null && !body.shotOn && BnMay(BNA_NADE, foe) && KxNadeAfter())
		{
			// to where it went, if there is a way round for it; else to where it was last seen: that lies at the corner, and it rolls on
			// (it was asked whether he could lob one to where it was LAST SEEN, and then he threw at where it had gone, into the corner)
			Vector3 q = kxSpot;
			if (!NaLob(q)) q = foeAt;
			NaTry(q, "after what hid");
		}
	}
}
