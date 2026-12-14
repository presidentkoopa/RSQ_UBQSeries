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
// ANY FIST (owner 2026-12-07, as the punch: "Punch with any fist", 11-04): the gloves, Doom's Fist, Brutal Doom's fists
// (Brutal Doom Fists on) or an empty hand (RSQML_Gloves.FistIn). THE LEVEL is the better of the two hands' (FistLevel:
// a glove is its own Gun Bonsai record, any other fist plays the row at level 1), and a glove's blow is paid to that
// glove (RSQML.Blow). Without RSQ Gun Bonsai VR the rows Ground Pound and Clear Out (on since 2026-12-14, owner: "yes default on") play each at level 1.
//   GROUND POUND  both fists swung down hard together: a shockwave round you; with Knockdown on that glove, what it hits
//                 that is no boss goes down for a count of 2 (Gun Bonsai VR's "knockdown"), else it staggers; Pound
//                 Bounce pops what it hits up off the floor (Pop); Pound Effects Full adds cracks, rocks, a dust wall
//                 (pound.zs)
//   CLEAR OUT     both palms thrust forward together, nothing but fists in either hand: everything in a 90-degree
//                 wedge in front is shoved back hard (and is armed for that glove's Wallflower), hurt, staggered
class RSQML_TwoHand : StaticEventHandler
{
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
	static Weapon, int Best(PlayerPawn pmo, String short, String cvarName)
	{
		Weapon best = null;
		int lv = 0;
		for (int h = 0; h < 2; h++)
		{
			Weapon w; bool fist;
			[w, fist] = RSQML_Gloves.FistIn(pmo, h);
			if (!fist) continue;
			int l = RSQML.FistLevel(pmo, w, short, cvarName);
			if (l > lv || (l > 0 && l == lv && !best)) { lv = l; best = RSQ_Glove(w); }   // a tie goes to a glove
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

	override void WorldTick()
	{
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
		if (!BothFists(pmo)) return;   // both fists (any fist, owner 2026-12-07)
		Weapon g;
		int lv;
		[g, lv] = Best(pmo, "GroundPound", "rsqml_groundpound");
		if (lv <= 0) return;
		double need = RSQML.Num("GroundPound.speed", lv, 0, 3.0);
		bool dbg = RSQML.Debug() > 0;
		if (mps < need) { if (dbg) Console.Printf("RSQML ground pound: both hands down at %.2f m/s, needs %.1f", mps, need); return; }
		double r = RSQML.Num("GroundPound.radius", lv, 0, 2.5) * RSQML.UnitsPerMetre();
		int dmg = int(RSQML.Num("GroundPound.damage", lv, 0, 30));
		let gb = RSQML.GB();
		bool kd = RSQML.GBLevel(g, "Knockdown") > 0;
		bool bounce = RSQML.SVI("rsqml_pound_bounce", 1) != 0;
		Actor inf = RSQML.Blow(pmo, g, pmo.pos);
		int n = 0;
		let it = BlockThingsIterator.Create(pmo, r);
		while (it.Next())
		{
			let o = it.thing;
			if (!RSQML.IsFoe(pmo, o) || pmo.Distance2D(o) > r + o.radius) continue;
			if (o.pos.z > pmo.pos.z + POUND_HEIGHT || o.pos.z + o.height < pmo.pos.z - POUND_HEIGHT) continue;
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
		RSQML_Burst.At("RSQML_Burst5", pmo.pos + (0, 0, 4), 1.5, RSQML_Burst.ByLevel(lv, 3));
		RSQML_Spark.Dust(pmo.pos + (0, 0, 4), 1.5);   // the dust cloud (sparks.zs)
		RSQML_PixelWave.At(pmo.pos, r);   // THE SHOCKWAVE (owner 11-10): the rainbow pixel ring along the floor out to the reach (sparks.zs)
		if (RSQML.SVI("rsqml_pound_fx", 1) > 0) RSQML_Pound.Fire(pmo, (pmo.pos.xy, pmo.floorz), r, lv);   // the cracks, rocks, dust wall and the rest (pound.zs)
		pmo.A_QuakeEx(1, 1, 2, 8, 0, r, "", QF_SCALEDOWN);
		RSQ_Buzz.Start(pmo, 0, 1.0, 10);
		RSQ_Buzz.Start(pmo, 1, 1.0, 10);
		if (dbg) Console.Printf("RSQML ground pound: level %d at %.2f m/s, %.0f units round, %d each, %d hit%s", lv, mps, r, dmg, n, kd ? " (knockdown)" : "");
	}

	void ClearOut(PlayerPawn pmo, double mps)
	{
		// empty hands or fists: nothing but fists in either hand (any fist, owner 2026-12-07)
		if (!BothFists(pmo)) return;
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
