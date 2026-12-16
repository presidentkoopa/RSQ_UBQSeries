// GROUND POUND and CLEAR OUT (GBOVR_TREES.md 4.1 A, Power; owner 11-02), the Fists tree's two-hand moves.
//
// (And "both hands apart", rsqml_pair 1: the Guard's Absorb and Release, guard.zs Release.)
// MELEE READS THE HANDS ITSELF (owner 2026-11-04 19:45: every mod's standout works alone): its own two-hand reader
// (gestcopy.zs RSQML_GCopy, tools/gestcopy) sees "both hands down", "both hands apart" and "both palms thrust" on the
// machine that has them and sends them as the network event rsqml_pair (arg0 the kind: 0 down, 1 apart, 3 palms thrust;
// arg1 the speed, hundredths of m/s), so the move happens for that player in every game at once. A player who has one of
// these moves keeps the reader awake by asking it once every ASK_EVERY tics (its "pair.ago" keeps it awake a second).
// (The reader was RSQ Gestures', then RSQ Accessibility's, until Accessibility was removed 2026-11-27.)
// RSQML_GCopyService answers "pair.reader" 1 by name, so RSQ Gun Bonsai VR can offer these moves.
//
// ANY HAND (owner 2026-12-16 09:28: hands free or full; before, ANY FIST, owner 2026-12-07): a gun in the hand counts (Best).
// The fists: the gloves, Doom's Fist, Brutal Doom's fists
// (Brutal Doom Fists on) or an empty hand (RSQML_Gloves.FistIn). THE LEVEL is the better of the two hands' (FistLevel:
// a glove is its own Gun Bonsai record, any other fist plays the row at level 1), and a glove's blow is paid to that
// glove (RSQML.Blow). Without RSQ Gun Bonsai VR the rows Ground Pound and Clear Out (on since 2026-12-14, owner: "yes default on") play each at level 1.
//   GROUND POUND  both fists swung down hard together: a shockwave round you; with Knockdown on that glove, what it hits
//                 that is no boss goes down for a count of 2 (Gun Bonsai VR's "knockdown"), else it staggers; Pound
//                 Bounce pops what it hits up off the floor (Pop); Pound Effects Full adds cracks, rocks, a dust wall
//                 (pound.zs)
//   CLEAR OUT     both palms thrust forward together, nothing but fists in either hand: everything in a 90-degree
//                 wedge in front is shoved back hard (and is armed for that glove's Wallflower), hurt, staggered
//
// NO GROUND POUND AROUND A GRENADE (owner 2026-12-14: "why does throwing grenade trigger ground pound?"). BothFists sees
// only ReadyWeapon and OffhandWeapon, and an empty hand or fists count, so a grenade throw read as "both hands down"
// passed it whenever the grenade was not, that tic, the weapon in a hand: reaching down to RSQ Tactical Rig's grenade
// pouch behind the main hip (0.60 m under the eyes, the pound's own hip line) while the grenade is still only the
// PendingWeapon and the fist or empty hand is still the ReadyWeapon; the last grenade thrown (RSQ Grenade's Empty
// puts the fist back the same tic); a Quick Grenade (RSQ Grenade's key or BD22's Toss Grenade +user1 thrown from the
// fists, the hands never holding a grenade). Now a pound never fires while either hand holds, raises or lowers a
// grenade, nor for NADE_QUIET tics after one was drawn, thrown or quick-thrown. All asked BY NAME (Melee works without
// RSQ Grenade or Brutal Doom): the held grenade weapons RSQGN_Grenade (RSQ Grenade) and HandGrenades (BD22, BD22 VR
// Reloaded's VR grenade) in either hand or pending; BD22's toss on the weapon layer (its GRTH frames, the FiredGrenade
// and TossGrenade tokens); RSQ Grenade's "rsqgn_quick" and RSQ Tactical Rig's "rsqtr_nade" events; a thrown
// RSQGN_Thrown / HandGrenade / HandGrenadeAlt whose thrower is the player.
class RSQML_TwoHand : StaticEventHandler
{
	const NADE_QUIET = 20;        // tics after a grenade was drawn, thrown or quick-thrown with no Ground Pound
	const NADE_QUICK_OUT = 17;    // a Quick Grenade leaves the hand this many tics after the press (RSQ Grenade's and BD22's)
	int nadeUntil[MAXPLAYERS];    // no Ground Pound for that player before this tic
	Array<Actor> nadeNew;         // grenades thrown this tic: their thrower is set after the spawn, read next tic
	transient bool nadeLooked;
	transient Class<Inventory> nadeFired, nadeToss;
	transient int nadeGRTH;

	const ASK_EVERY = 17;
	const POUND_STAGGER = 15;     // without Knockdown, what the shockwave does to what it hits
	const POUND_HEIGHT = 64.0;    // map units above or below your feet that the shockwave still reaches
	const WEDGE = 45.0;           // degrees either side of where you face
	const TAUNT_STAGGER = 10;     // Taunt 3: what stands within TAUNT_NEAR m
	const TAUNT_NEAR = 3.0;
	int tauntUntil[MAXPLAYERS];   // Taunt: the next punch until this tic does double (gloves.zs Deliver)

	static RSQML_TwoHand Get() { return RSQML_TwoHand(StaticEventHandler.Find("RSQML_TwoHand")); }

	// the better fist in hand for a move, and its level (0: neither has it). The weapon is a glove or null: only a
	// glove has a Gun Bonsai record to read a partner from and to pay the blow to (any other fist plays level 1).
	// HANDS FREE OR FULL (owner 2026-12-16 09:28: "we need to be able to ground pound with weapons in hand ... it works if
	// your hands are free or full or whatever ... people won't get to use it at all if we keep it behind weapons being
	// stored"): a hand holding a gun counts too. Its level is the best a glove you carry has learned of the move (the
	// glove is paid for the blow), or, with no glove, the move's own level (Gun Bonsai VR's player level, or 1 by its
	// switch without it). A fist in the hand still counts as before.
	static Weapon, int Best(PlayerPawn pmo, String short, String cvarName)
	{
		Weapon best = null;
		int lv = 0;
		bool carried = false;
		for (int h = 0; h < 2; h++)
		{
			Weapon w; bool fist;
			[w, fist] = RSQML_Gloves.FistIn(pmo, h);
			if (!fist) { carried = true; continue; }
			int l = RSQML.FistLevel(pmo, w, short, cvarName);
			if (l > lv || (l > 0 && l == lv && !best)) { lv = l; best = RSQ_Glove(w); }   // a tie goes to a glove
		}
		if (carried)
		{
			for (let i = pmo.inv; i; i = i.inv)
			{
				let gl = RSQ_Glove(i);
				if (!gl) continue;
				int l = RSQML.FistLevel(pmo, gl, short, cvarName);
				if (l > lv || (l > 0 && l == lv && !best)) { lv = l; best = gl; }
			}
			if (lv <= 0) lv = RSQML.MoveLevel(pmo, null, short, cvarName);
		}
		return best, lv;
	}

	// both hands fists (an empty hand is one)
	static bool BothFists(PlayerPawn pmo)
	{
		Weapon w; bool a, b;
		[w, a] = RSQML_Gloves.FistIn(pmo, 0);
		[w, b] = RSQML_Gloves.FistIn(pmo, 1);
		return a && b;
	}

	override void WorldLoaded(WorldEvent e)
	{
		for (int i = 0; i < MAXPLAYERS; i++) nadeUntil[i] = 0;
		nadeNew.Clear();
		nadeLooked = false;
	}

	// ---- THE GRENADE WATCH (NO GROUND POUND AROUND A GRENADE, above) -------------------------------------------------
	static bool IsNadeWeapon(Weapon w)
	{
		if (!w) return false;
		for (class<Object> c = w.GetClass(); c; c = c.GetParentClass())
		{
			Name n = c.GetClassName();
			if (n == 'RSQGN_Grenade' || n == 'HandGrenades') return true;
		}
		return false;
	}

	static bool IsThrownNade(Actor a)
	{
		Name n = a.GetClassName();
		return n == 'RSQGN_Thrown' || n == 'HandGrenade' || n == 'HandGrenadeAlt';
	}

	// a grenade in either hand now, on its way into one, or BD22's toss playing on the weapon layer
	bool NadeInHands(PlayerPawn pmo)
	{
		let p = pmo.player;
		if (!p) return false;
		if (IsNadeWeapon(p.ReadyWeapon) || IsNadeWeapon(p.OffhandWeapon)) return true;
		if (p.PendingWeapon && p.PendingWeapon != WP_NOCHANGE && IsNadeWeapon(p.PendingWeapon)) return true;
		if (!nadeLooked)
		{
			nadeLooked = true;
			String fn = "FiredGrenade", tn = "TossGrenade";   // BD22's toss tokens (DEFAULTWEAPON.dec TossGrenade), by name
			nadeFired = fn;
			nadeToss = tn;
			nadeGRTH = Actor.GetSpriteIndex('GRTH');           // BD22's toss frames; -1 without Brutal Doom
		}
		if ((nadeFired && pmo.CountInv(nadeFired) > 0) || (nadeToss && pmo.CountInv(nadeToss) > 0)) return true;
		if (nadeGRTH >= 0)
		{
			let ps = p.FindPSprite(PSP_WEAPON);
			if (ps && ps.Sprite == nadeGRTH) return true;
		}
		return false;
	}

	void NadeQuiet(int pn, int tics) { if (pn >= 0 && pn < MAXPLAYERS) nadeUntil[pn] = max(nadeUntil[pn], level.maptime + tics); }

	bool NadeBusy(PlayerPawn pmo)
	{
		int pn = pmo.PlayerNumber();
		return NadeInHands(pmo) || (pn >= 0 && level.maptime < nadeUntil[pn]);
	}

	override void WorldThingSpawned(WorldEvent e)
	{
		let a = e.Thing;
		if (a && a.bMissile && IsThrownNade(a) && nadeNew.Size() < 16) nadeNew.Push(a);
	}

	void NadeTick()
	{
		for (int i = 0; i < nadeNew.Size(); i++)
		{
			let a = nadeNew[i];
			if (a && a.target && a.target.player) NadeQuiet(a.target.PlayerNumber(), NADE_QUIET);
		}
		nadeNew.Clear();
		for (int pn = 0; pn < MAXPLAYERS; pn++)
		{
			if (!playeringame[pn] || !players[pn].mo) continue;
			let p = players[pn];
			if (NadeInHands(p.mo)) NadeQuiet(pn, NADE_QUIET);
			// BD22's Toss Grenade key (+user1): its grenade (or RSQ Grenade's quick one) leaves 17 tics after the press
			if ((p.cmd.buttons & BT_USER1) && !(p.oldbuttons & BT_USER1)) NadeQuiet(pn, NADE_QUICK_OUT + NADE_QUIET);
		}
	}

	override void WorldTick()
	{
		NadeTick();
		DropTick();
		if (level.maptime % ASK_EVERY) return;
		let own = RSQML_GCopy.Get();
		if (!own) return;
		for (int pn = 0; pn < MAXPLAYERS; pn++)
		{
			if (!playeringame[pn] || !players[pn].mo) continue;
			let pmo = players[pn].mo;
			Weapon g;
			int a, b;
			[g, a] = Best(pmo, "GroundPound", "rsqml_groundpound");
			[g, b] = Best(pmo, "ClearOut", "rsqml_clearout");
			int c = max(RSQML_Guard.Node(pmo, "AbsorbRelease"), RSQML_Guard.Node(pmo, "Taunt"));
			if (a <= 0 && b <= 0 && c <= 0) continue;
			// wake the reader (it answers only for the console player)
			own.PairAgoMs(pn, a > 0 ? 0 : b > 0 ? 3 : 1);
		}
	}

	override void NetworkProcess(ConsoleEvent e)
	{
		// a grenade on its way: RSQ Grenade's Quick Grenade key, RSQ Tactical Rig's grenade pouch (by name)
		if (e.Name == "rsqgn_quick") { NadeQuiet(e.Player, NADE_QUICK_OUT + NADE_QUIET); return; }
		if (e.Name == "rsqtr_nade") { NadeQuiet(e.Player, NADE_QUIET); return; }
		if (e.Name != "rsqml_pair") return;
		int pn = e.Player;
		if (pn < 0 || pn >= MAXPLAYERS || !playeringame[pn]) return;
		let pmo = players[pn].mo;
		if (!pmo || pmo.health <= 0) return;
		if (e.Args[0] == 0) Pound(pmo, e.Args[1] / 100.0);
		else if (e.Args[0] == 3) ClearOut(pmo, e.Args[1] / 100.0);
		else if (e.Args[0] == 1)
		{
			// both hands apart: the Guard's charge goes out if there is one (Absorb and Release, guard.zs), else a Taunt
			let gd = RSQML_Guard.Get();
			if (!gd || gd.Release(pmo) == 0) Taunt(pmo);
		}
	}

	// a monster's push away from you, by its weight (a boss barely moves)
	static double Heft(Actor o)
	{
		double k = clamp(100.0 / max(o.mass, 1.0), 0.1, 1.5);
		return o.bBoss ? k * 0.3 : k;
	}

	// POUND BOUNCE (owner 2026-12-14, his pick "monsters bounce up"; rsqml_pound_bounce): what the shockwave hits pops up,
	// hardest at your feet and down to 40% at the edge of the reach (dist: from you, map units; r: the reach), lighter
	// for a heavier monster. None (0) for a boss, a monster of mass 1000 or more, one that flies, or one already off the
	// floor (it is not popped again while it is up there). The damage is unchanged.
	const POP_VZ = 9.0;
	static double Pop(Actor o, double dist, double r)
	{
		if (o.bBoss || o.mass >= 1000 || o.bNoGravity || o.bFloat || o.pos.z > o.floorz + 2.0) return 0;
		double f = 1.0 - 0.6 * clamp(dist / max(r, 1.0), 0.0, 1.0);
		return POP_VZ * f * clamp(sqrt(300.0 / max(o.mass, 1.0)), 0.55, 1.0);
	}

	// TAUNT (Gun Bonsai VR's player node, GBOVR_TREES.md 4.1 H): Melee's hands or an empty hand, both thrown apart: every monster
	// within Taunt.range that can see you turns on you, and your next punch inside Taunt.tics does double; at level 3
	// what stands within TAUNT_NEAR m staggers.
	void Taunt(PlayerPawn pmo)
	{
		int lv = RSQML_Guard.Node(pmo, "Taunt");
		if (lv <= 0) return;
		let p = pmo.player;
		if ((p.ReadyWeapon && !RSQ_Glove(p.ReadyWeapon)) || (p.OffhandWeapon && !RSQ_Glove(p.OffhandWeapon))) return;
		int pn = pmo.PlayerNumber();
		tauntUntil[pn] = level.maptime + int(RSQML.Num("Taunt.tics", lv, 0, 105));
		double upm = RSQML.UnitsPerMetre();
		double r = RSQML.Num("Taunt.range", lv, 0, 10.0) * upm;
		int n = 0;
		let it = BlockThingsIterator.Create(pmo, r);
		while (it.Next())
		{
			let o = it.thing;
			if (!RSQML.IsFoe(pmo, o) || pmo.Distance2D(o) > r || !o.CheckSight(pmo, SF_IGNOREVISIBILITY | SF_IGNOREWATERBOUNDARY)) continue;
			o.target = pmo;
			o.lastheard = pmo;
			if (o.SeeState && (o.CurState == o.SpawnState || o.InStateSequence(o.CurState, o.SpawnState))) o.SetState(o.SeeState);
			if (lv >= 3 && pmo.Distance2D(o) <= TAUNT_NEAR * upm) RSQML.Stagger(o, TAUNT_STAGGER);
			RSQML.Touch("taunt", pmo, o);
			n++;
		}
		pmo.A_StartSound("*pain100", CHAN_VOICE, CHANF_OVERLAP, 1.0);
		if (RSQML.Debug() > 0) Console.Printf("RSQML taunt: level %d, %d turned on you, the next punch inside %d tics doubles", lv, n, tauntUntil[pn] - level.maptime);
	}

	void Pound(PlayerPawn pmo, double mps)
	{
		// (hands free or full, owner 2026-12-16 09:28: no BothFists here any more; Best reads a hand with a gun too)
		bool dbg = RSQML.Debug() > 0;
		if (NadeBusy(pmo))
		{
			// a grenade in a hand, or one drawn or thrown in the last NADE_QUIET tics: a throw, not a pound
			if (dbg) Console.Printf("RSQML ground pound: not with a grenade (in hand, or %d tics since one)", NADE_QUIET);
			return;
		}
		Weapon g;
		int lv;
		[g, lv] = Best(pmo, "GroundPound", "rsqml_groundpound");
		if (lv <= 0) return;
		// both hands down TOGETHER (RSQML_GCopy.TwoHand): each hand's own downward peak of 2 m/s or more, the two peaks
		// within 120 ms of each other, and mps is the SLOWER hand's: both must pass this row's speed
		double need = RSQML.Num("GroundPound.speed", lv, 0, 3.0);
		if (mps < need) { if (dbg) Console.Printf("RSQML ground pound: both hands down at %.2f m/s, needs %.1f", mps, need); return; }
		// IN THE AIR (owner 2026-12-15 15:32: "change it to be a extra strong ground pound ... double the radius and effects
		// when coming down from high"; 16:21: "I SAID GROUND POUND WHILE IN AIR"; 17:11: "GROUND POUND SHOULD CANCEL SLOW MO
		// AND SEND US VERTICALLY DOWN, QUICKLY"): a pound made off the floor ends the slow motion that is running (RSQ
		// SlowMo "stop.any": the Grapple kick's), stops you in the air and sends you straight down at DROP_VZ; the pound
		// lands when you do, at twice the reach, twice the damage and twice the show (DropTick). It counts from the swing
		// ("pound.high").
		int pn = pmo.PlayerNumber();
		double up = pmo.pos.z - pmo.floorz;
		if (up >= HIGH_UNITS && !pmo.player.onground)
		{
			highTic[pn] = level.maptime;
			dropUntil[pn] = level.maptime + DROP_TICS;
			dropMps[pn] = mps;
			let sm = RSQML_Lookup.Find("RSQSM_Service").Next();
			int stopped = sm ? sm.GetInt("stop.any", "", 0, 0, pmo) : -1;
			pmo.vel = (0, 0, -DROP_VZ);
			pmo.A_StartSound("rsqml/fx/thud", CHAN_AUTO, CHANF_OVERLAP, 0.5, ATTN_NORM, 1.6);
			if (dbg) Console.Printf("RSQML ground pound IN THE AIR: %.0f units up at %.2f m/s, straight down at %.0f a tic, slow motion stopped %d", up, mps, DROP_VZ, stopped);
			return;
		}
		Strike(pmo, g, lv, mps, 1.0);
	}

	const HIGH_UNITS = 8.0;      // this far above the floor under you, and not standing on anything: in the air
	const DROP_VZ = 30.0;        // straight down, map units a tic
	const DROP_TICS = 140;       // a drop that has not landed by then is forgotten
	int dropUntil[MAXPLAYERS];
	double dropMps[MAXPLAYERS];
	int highTic[MAXPLAYERS];     // the tic of your last pound in the air, 0 never (service.zs "pound.high")

	void DropTick()
	{
		for (int pn = 0; pn < MAXPLAYERS; pn++)
		{
			if (dropUntil[pn] <= 0) continue;
			if (!playeringame[pn] || !players[pn].mo || players[pn].mo.health <= 0 || level.maptime > dropUntil[pn]) { dropUntil[pn] = 0; continue; }
			let pmo = players[pn].mo;
			if (pmo.pos.z > pmo.floorz + 1.0 && !pmo.player.onground)
			{
				pmo.vel = (0, 0, min(pmo.vel.z, -DROP_VZ));   // straight down: nothing sideways
				continue;
			}
			dropUntil[pn] = 0;
			Weapon g;
			int lv;
			[g, lv] = Best(pmo, "GroundPound", "rsqml_groundpound");
			if (lv <= 0) continue;
			Strike(pmo, g, lv, dropMps[pn], 2.0);
		}
	}

	// the pound itself, where you stand. k: 1 the plain pound, 2 from high (reach, damage and the show all times k)
	void Strike(PlayerPawn pmo, Weapon g, int lv, double mps, double k)
	{
		bool dbg = RSQML.Debug() > 0;
		// where it lands: your feet, or from the air the floor straight under you
		Vector3 at = (pmo.pos.xy, k > 1.0 ? pmo.floorz : pmo.pos.z);
		double r = RSQML.Num("GroundPound.radius", lv, 0, 2.5) * RSQML.UnitsPerMetre() * k;
		int dmg = int(RSQML.Num("GroundPound.damage", lv, 0, 30) * k);
		let gb = RSQML.GB();
		bool kd = RSQML.GBLevel(g, "Knockdown") > 0;
		bool bounce = RSQML.SVI("rsqml_pound_bounce", 1) != 0;
		Actor inf = RSQML.Blow(pmo, g, at);
		int n = 0;
		let it = BlockThingsIterator.Create(pmo, r);
		while (it.Next())
		{
			let o = it.thing;
			if (!RSQML.IsFoe(pmo, o) || pmo.Distance2D(o) > r + o.radius) continue;
			if (o.pos.z > pmo.pos.z + POUND_HEIGHT || o.pos.z + o.height < at.z - POUND_HEIGHT) continue;   // from the floor it lands on up to you
			n++;
			RSQML.Touch("pound", pmo, o);
			o.DamageMobj(inf, pmo, dmg, 'Melee', DMG_THRUSTLESS);
			if (!o || o.health <= 0) continue;
			if (!o.bDontThrust)
			{
				Vector2 d = o.pos.xy - pmo.pos.xy;
				double l = d.Length();
				if (l > 0.5) o.vel.xy += d / l * 4.0 * Heft(o);
				double pop = bounce ? Pop(o, l, r) : 0;
				if (pop > 0) o.vel.z = max(o.vel.z, pop);   // POUND BOUNCE: set, never added, so pops do not stack
				else if (!bounce) o.vel.z += 3.0 * Heft(o);
			}
			if (!(kd && gb && !o.bBoss && gb.GetInt("knockdown", "", 2, 0, o) == 1)) RSQML.Stagger(o, POUND_STAGGER);
		}
		pmo.A_StartSound("rsqml/fx/thud", CHAN_AUTO, CHANF_OVERLAP, 1.0);
		RSQML_Burst.At("RSQML_Burst5", at + (0, 0, 4), 1.5 * k, RSQML_Burst.ByLevel(lv, 3));
		RSQML_Spark.Dust(at + (0, 0, 4), 1.5 * k);   // the dust cloud (sparks.zs)
		if (k > 1.0)
		{
			// from high: a second, deeper thud, the white burst over the first, and the shock ring flat on the floor
			pmo.A_StartSound("rsqml/fx/thud", CHAN_AUTO, CHANF_OVERLAP, 1.0, ATTN_NORM, 0.7);
			RSQML_Burst.At("RSQML_BurstE", at + (0, 0, 8), 1.5 * k, 0);
			RSQML_Ring.At(at + (0, 0, 2), true, r, 0.85, 1);
			RSQML_Ring.At(at + (0, 0, 2), true, r * 0.6, 0.7, 2);
		}
		RSQML_PixelWave.At(at, r);   // THE SHOCKWAVE (owner 11-10): the rainbow pixel ring along the floor out to the reach (sparks.zs)
		if (RSQML.SVI("rsqml_pound_fx", 1) > 0) RSQML_Pound.Fire(pmo, (at.xy, pmo.floorz), r, lv);   // the cracks, rocks, dust wall and the rest (pound.zs)
		int q = k > 1.0 ? 2 : 1;
		pmo.A_QuakeEx(q, q, 2 * q, 8 * q, 0, r, "", QF_SCALEDOWN);
		RSQ_Buzz.Start(pmo, 0, 1.0, 10 * q);
		RSQ_Buzz.Start(pmo, 1, 1.0, 10 * q);
		if (dbg) Console.Printf("RSQML ground pound%s: level %d at %.2f m/s, %.0f units round, %d each, %d hit%s", k > 1.0 ? " IN THE AIR" : "", lv, mps, r, dmg, n, kd ? " (knockdown)" : "");
	}

	void ClearOut(PlayerPawn pmo, double mps)
	{
		// hands free or full (owner 2026-12-16 09:28: "if we do it for one we do it for another"): no BothFists here any more
		Weapon g;
		int lv;
		[g, lv] = Best(pmo, "ClearOut", "rsqml_clearout");
		if (lv <= 0) return;
		double r = RSQML.Num("ClearOut.range", lv, 0, 2.5) * RSQML.UnitsPerMetre();
		int dmg = int(RSQML.Num("ClearOut.damage", lv, 0, 15));
		double push = RSQML.Num("ClearOut.push", lv, 0, 14.0);
		int st = int(RSQML.Num("ClearOut.stagger", lv, 0, 10));
		int wsLv = RSQML.FistLevel(pmo, g, "WallSplat", "rsqml_wallsplat");
		Actor inf = RSQML.Blow(pmo, g, pmo.pos);
		// THE FORCE PUSH RING (owner 11-10: "Clear Out needs to use the Force push art"): two rings rolling out in front,
		// at chest height, as RSQ Saber's Push draws them
		{
			Vector3 fw = (cos(pmo.angle), sin(pmo.angle), 0);
			Vector3 chest = pmo.pos + (0, 0, pmo.height * 0.55);
			RSQML_Ring.At(chest + fw * 36.0, false, r * 0.35, 0.85, 1);
			RSQML_Ring.At(chest + fw * (r * 0.6), false, r * 0.6, 0.6, 1);
		}
		int n = 0;
		let it = BlockThingsIterator.Create(pmo, r);
		while (it.Next())
		{
			let o = it.thing;
			if (!RSQML.IsFoe(pmo, o) || pmo.Distance2D(o) > r + o.radius) continue;
			if (Actor.absangle(pmo.AngleTo(o), pmo.angle) > WEDGE) continue;
			if (o.pos.z > pmo.pos.z + pmo.height || o.pos.z + o.height < pmo.pos.z) continue;
			if (!pmo.CheckSight(o, SF_IGNOREVISIBILITY | SF_IGNOREWATERBOUNDARY)) continue;
			n++;
			RSQML.Touch("clearout", pmo, o);
			o.DamageMobj(inf, pmo, dmg, 'Melee', DMG_THRUSTLESS);
			if (!o || o.health <= 0) continue;
			if (!o.bDontThrust)
			{
				double a = pmo.AngleTo(o);
				o.vel.xy += (cos(a), sin(a)) * push * Heft(o);
				o.vel.z += 4.0 * Heft(o);
				if (wsLv > 0) RSQ_Splat.Arm(o, pmo, g, wsLv);   // shoved into a wall, Wallflower's slam
			}
			RSQML.Stagger(o, st);
		}
		pmo.A_StartSound("rsqml/fx/whoosh", CHAN_AUTO, CHANF_OVERLAP, 1.0);
		RSQML_Burst.At("RSQML_Burst4", RSQML_Hands.EyePos(pmo) + (cos(pmo.angle), sin(pmo.angle), 0) * 40 - (0, 0, 10), 1.5, RSQML_Burst.ByLevel(lv, 3));
		RSQ_Buzz.Start(pmo, 0, 0.8, 8);
		RSQ_Buzz.Start(pmo, 1, 0.8, 8);
		if (RSQML.Debug() > 0) Console.Printf("RSQML clear out: level %d at %.2f m/s, %.0f units, %d each, %d shoved", lv, mps, r, dmg, n);
	}
}
