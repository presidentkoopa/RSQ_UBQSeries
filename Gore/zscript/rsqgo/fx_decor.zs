// ============================================================================
// RSQ FX PHASE 2: what map decorations (and pickups lying on the map) spawn for show (Gore/README.md "RSQ FX"; the
// list: generated/fx_cards_summary.txt, section "Phase 2").
//
// WHAT IT REPLACES. BD's decorations stay BD's actors (they are solid, shootable, run ACS, carry their GLDEFS lights),
// but what they spawn for show is taken over by name (RSQGO_K_<class> : RSQFX_DecorCard, behind rsqgo_fx_decor), and
// exists only where a player could see it:
//   - ONE-SHOTS: a flare, spark, smoke puff or flame a decoration spawns again and again (BDECLightPost's LensFlareAlt
//     every 2 tics, the burning tires' RedFlare3Flat, sparks and smoke pillars, a burning barrel's top fire, the voxel
//     candles' CandleFlame, a pickup's flare). Our card spawns BD's own class in its place (the same position, angle,
//     velocity, pointers and translation) when some player could see the spot, and nothing otherwise.
//   - LOOPS: a still child that loops forever (the tall and short torches' flames, cores and balls, BD's fountain):
//     its card registers one EMITTER and is gone; the manager walks the emitters, a few a tic, and keeps BD's own
//     actor there while some player could see the spot (and FX_SHOW_HOLD tics after), none otherwise.
// SIGHT: some player's eye nearer than rsqgo_fx_decor_dist (a server setting), and either within FX_NEAR or with a
// clear line (one line trace; the answer kept per 64-unit cell for FX_SEEN_TICS). Every player's eye, never this
// machine's camera alone: these are actors, so every machine must make the same ones.
//
// ONLY A DECORATION'S OWN CHILDREN: the same class spawned by anything else (a rocket's smoke, a fight's flare) is
// never culled (phase 3, 2026-12-03): the card's target is its spawner (A_SpawnItemEx / A_SpawnItem set it), and only
// a decoration that spawns that class in its idle states (fx_cards.zs FxDecorBase) counts.
//
// WHY BD'S OWN ACTORS AND NOT VISUALTHINKERS. Nearly everything a decoration spawns sits inside the decoration's own
// sprite or voxel. The rig (2026-12-03, BD vs VisualThinker replays side by side) showed a VisualThinker there drawn
// partly or wholly hidden by it (a lamp's half-transparent sprite is drawn after every VisualThinker; a torch's voxel
// pole and a tire sprite hide half of a flame), where BD's actor shows whole. So the look stays BD's actor, and the
// saving is everything nobody can see: off-screen decorations spawn nothing and their flames do not exist.
// ============================================================================

extend class RSQGO_Manager
{
	const FX_NEAR = 384.0;          // nearer than this to a player's eye a decoration always shows (no sight test)
	const FX_SEEN_TICS = 8;         // a cell's sight answer is kept this long
	const FX_SHOW_HOLD = 35;        // an emitter keeps its actor this long after it was last in sight (no flicker)
	const FX_SEEN_SKIP = 12;        // seen this recently: not looked at again yet (it is shown FX_SHOW_HOLD tics anyway)
	const FX_EMIT_PER_TIC = 48;     // emitters looked at a tic (round robin)

	// ---- the loop emitters (saved with the level: the decorations that made them stay)
	Array<int> emCard;
	Array<double> emX;
	Array<double> emY;
	Array<double> emZ;
	Array<double> emAng;
	Array<Actor> emActor;           // BD's actor while in sight
	Array<int> emSeen;              // the tic it was last in sight
	int emNext;                     // the round robin's next emitter

	// ---- the sight cache (rebuilt after a load; its answers come from every player's eye, the same on every machine)
	transient Map<int, int> fxSeenTic;
	transient Map<int, int> fxSeenVal;
	transient int fxStatDecor, fxStatDecorShown, fxStatTraces;

	// Some player could see p: an eye nearer than rsqgo_fx_decor_dist (0: no limit), and near or in sight.
	bool FxSeenAny(Vector3 p)
	{
		int key = (int(p.x) >> 6) * 73856093 ^ (int(p.y) >> 6) * 19349663 ^ (int(p.z) >> 6) * 83492791;
		bool has;
		int t;
		[t, has] = fxSeenTic.CheckValue(key);
		if (has && level.maptime - t < FX_SEEN_TICS) return fxSeenVal.Get(key) != 0;
		// 2026-12-22 (a trace across doom2 MAP15 costs 15 to 20 us, and 4 to 5 a tic were made for a player standing still):
		// while no player's eye has moved FX_EYE_MOVE units and no floor, door or lift moves, the answer is the same one
		int ser = FxEyes();
		if (has && swSec.Size() == 0 && level.maptime - t < FX_SEEN_STILL && fxSeenSer.GetIfExists(key) == ser) return fxSeenVal.Get(key) != 0;
		fxSeenSer.Insert(key, ser);
		bool seen = FxSight(p);
		fxSeenTic.Insert(key, level.maptime);
		fxSeenVal.Insert(key, seen ? 1 : 0);
		return seen;
	}

	const FX_EYE_MOVE = 4.0;
	const FX_SEEN_STILL = 105;
	transient Map<int, int> fxSeenSer;      // a cell -> where the eyes were at its last look (fxEyeSer)
	transient int fxEyeSer, fxEyeTic;
	transient double fxEyeX[MAXPLAYERS];
	transient double fxEyeY[MAXPLAYERS];
	transient double fxEyeZ[MAXPLAYERS];

	// a number that changes whenever some player's eye has moved (looked at once a tic)
	int FxEyes()
	{
		if (fxEyeTic == level.maptime && fxEyeSer) return fxEyeSer;
		fxEyeTic = level.maptime;
		bool moved = !fxEyeSer;
		for (int i = 0; i < MAXPLAYERS; i++)
		{
			if (!playeringame[i] || !players[i].mo) continue;
			Vector3 e = (players[i].mo.pos.xy, players[i].viewz);
			if (abs(e.x - fxEyeX[i]) + abs(e.y - fxEyeY[i]) + abs(e.z - fxEyeZ[i]) < FX_EYE_MOVE) continue;
			fxEyeX[i] = e.x; fxEyeY[i] = e.y; fxEyeZ[i] = e.z;
			moved = true;
		}
		if (moved) fxEyeSer++;
		return fxEyeSer;
	}

	bool FxSight(Vector3 p)
	{
		int far = rsqgo_fx_decor_dist;
		for (int i = 0; i < MAXPLAYERS; i++)
		{
			if (!playeringame[i] || !players[i].mo) continue;
			let mo = players[i].mo;
			Vector3 eye = (mo.pos.xy, players[i].viewz);
			Vector3 d = level.Vec3Diff(eye, p);
			double dist = d.Length();
			if (far > 0 && dist > far) continue;
			if (dist <= FX_NEAR) return true;
			fxStatTraces++;
			// through actors; a wall, floor or ceiling met short of the spot (within 32: a wall lamp's flare stands at
			// its wall) hides it
			FLineTraceData tr;
			mo.LineTrace(atan2(d.y, d.x), dist, -atan2(d.z, d.xy.Length()), TRF_THRUACTORS | TRF_ABSPOSITION,
				eye.z, eye.x, eye.y, tr);
			if (tr.HitType == TRACE_HitNone || tr.Distance >= dist - 32) return true;
		}
		return false;
	}

	// A decoration card (RSQFX_DecorCard.PostBeginPlay): a loop becomes an emitter; a one-shot becomes BD's own actor
	// if some player could see it. Only what a decoration spawns: the same class from anything else (a rocket's smoke,
	// a fight's flare; phase 3's decision: no sight culling in a fight) is never culled -- a combat card plays its
	// tracks (rsqgo_fx_combat, with room in the budget), anything else is BD's own actor.
	void RunDecor(RSQGO_Card a, int c)
	{
		if (!data.FxFromDecor(c, a.target) || !FxDecorOn())
		{
			fxStatFight++;
			if (FxCombatOn() && (data.FxFlags(c) & RSQGO_Data.FXF_COMBAT) && FxRoom())
			{
				a.cardNo = c;
				RunActor(a);
				fxStatCombat++;
			}
			else FxSpawnBD(a, c);
			return;
		}
		fxStatDecor++;
		if (data.FxDecorKind(c) == 2)
		{
			emCard.Push(c);
			emX.Push(a.pos.x); emY.Push(a.pos.y); emZ.Push(a.pos.z);
			emAng.Push(a.angle);
			emActor.Push(null);
			emSeen.Push(-1000);
			return;
		}
		if (!FxSeenAny(a.pos)) return;
		fxStatDecorShown++;
		FxSpawnBD(a, c);
	}

	// Once a tic: a few emitters are looked at; one in sight gets BD's actor back, one out of sight for FX_SHOW_HOLD
	// tics loses it.
	void FxDecorTick()
	{
		int n = emCard.Size();
		if (!n || !data) return;
		int now = level.maptime;
		bool on = rsqgo_fx_decor;
		// (a cell's answer is kept FX_SEEN_TICS tics: asking each emitter more often than every 4 tics gets the same one)
		for (int k = 0, m = min((n + 3) / 4, FX_EMIT_PER_TIC); k < m; k++)
		{
			if (emNext >= n) emNext = 0;
			int i = emNext++;
			// 2026-12-22: a trace costs 2 to 4 us, and one seen a moment ago stays FX_SHOW_HOLD tics whatever it says
			if (emActor[i] && now - emSeen[i] < FX_SEEN_SKIP) continue;
			Vector3 p = (emX[i], emY[i], emZ[i]);
			if (!on || FxSeenAny(p)) emSeen[i] = now;
			bool want = now - emSeen[i] <= FX_SHOW_HOLD;
			if (want && !emActor[i])
			{
				let b = Actor.Spawn(data.cBDCls[emCard[i]], p, NO_REPLACE);
				if (b)
				{
					b.angle = emAng[i];
					fxStatDecorShown++;
				}
				emActor[i] = b;
			}
			else if (!want && emActor[i])
			{
				emActor[i].Destroy();
				emActor[i] = null;
			}
		}
	}

	String FxDecorDebugText()
	{
		int shown = 0;
		for (int i = 0; i < emActor.Size(); i++) if (emActor[i]) shown++;
		if (!fxStatDecor && !emCard.Size() && !fxStatFight) return "";
		String t = String.Format("\cfRSQ FX decor\c- %d spawns taken | %d BD actors made (in sight) | %d loop emitters, %d with their actor | %d sight traces | %d not from a decoration (never culled)",
			fxStatDecor, fxStatDecorShown, emCard.Size(), shown, fxStatTraces, fxStatFight);
		fxStatDecor = fxStatDecorShown = fxStatTraces = fxStatFight = 0;
		return t;
	}
}

// What a decoration spawns for show (fx_cards.zs RSQGO_K_<class>): BD's own class where some player could see it, or
// an emitter for a still loop. Gone before it ever ticks.
class RSQFX_DecorCard : RSQGO_Card
{
	override void PostBeginPlay()
	{
		let m = RSQGO_Manager.Get();
		if (m && m.Ready())
		{
			String n = GetClassName();
			n = n.Mid(8);           // "RSQGO_K_"
			bool has;
			int c;
			[c, has] = m.data.byName.CheckValue(n);
			if (has) m.RunDecor(self, c);
		}
		Destroy();
	}
}
