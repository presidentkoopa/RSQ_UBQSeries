// THE WHIP AS A GRAPPLE (2026-12-24; the owner: "rewrite the whip to be the same as the RSQ Castlevania whip in its
// behavior"). RSQ Castlevania's zscript/rcvw/grapple.zs of 2026-12-21 under this mod's names (its vr/GRAPPLE.md has every
// number and what was proven there). On 2026-12-23 he had it left out ("No, leave it out"); his later word is the one above.
// What is different here: the hook points are Doom's own fixtures too (GR_KINDS), the lights go through the Series'
// stand-in, the settings are read directly, the counts for other mods (service.zs), and the view's vignette is switched
// off when a level starts (a level left in mid-swing kept it).
//
// What follows is Castlevania's own account of it.
//
// The owner's pick for Richter's whip (his RS_Dracula notes, section 3BH-2, Q005 = C): "the whip as a grapple. Crack it
// at a hook point (candles, rings, chandeliers) and it catches. Pull to swing across a gap, like Super Castlevania IV",
// and his comfort rules there: "The whip never pulls the player. Even in option C, the swing is the player's choice and
// uses a vignette", "Only on hook points the map places, off in Original mode".
//
//   HOOK POINTS   Simon's Destiny has no hook actors, so the hook points are the light fixtures its maps really place:
//                 candles on their walls, floor candelabra, braziers and torch stands (when they stand above you), ceiling
//                 torches, chandeliers and the dungeon's hanging chains. Found by class name at run time (GR_KINDS), within
//                 reach of the thong and in sight, and only ABOVE THE EYES: nobody hangs from what is under him.
//   THE SIGN      whipping a candle breaks it for hearts, and still does. A catch is a different, deliberate thing: THE
//                 OTHER HAND RAISED to the eyes or higher as the crack lands (rsqwp_grapple_hand; off: every real crack on
//                 a hook point catches). While the sign is shown every hook point in reach glints (a gold ring), and the
//                 thong's own touch spares what glints, so only a real crack decides.
//   THE CATCH     a real crack (real.zs Crack: the tip past the crack speed) landing on a glinting fixture: the tip is pinned
//                 on it and the thong hangs taut between hook and handle. A sound, a kick in the hand, the ring turns white.
//   THE SWING     while caught and the whip hand's trigger is held, THE HAND cannot go further from the hook than the rope is
//                 long. That is all the rope does: it never reels, it never pulls by itself. Step off a ledge and gravity
//                 swings you as a pendulum; pull your hand toward your body and your body comes toward the hook by exactly as
//                 much (the player's choice). Let go of the trigger and you leave with the speed you have.
//   THE HOOK IS SPENT  a fixture the whip can break (a candle) holds for one catch: let go and it breaks and drops what it
//                 always dropped. What cannot be broken (a ceiling torch, a chain, a chandelier) holds every time.
//
// rsqwp_grapple 0 (or rsqwp_real 0): none of this runs; a crack at a candle breaks it as before.
//
// IN STEP: all of it runs in the world's tic from the pawn's place and speed, the hands (the same hands the whip itself
// reads), the whip hand's trigger (player.cmd) and the level. No clock, no frame, no random number; the server's two
// settings. Only the glint's look and the vignette are for the eye.
extend class RSQWP_Whip
{
	// ---- which things are hook points: Simon's Destiny's own fixtures, by name (DEC_DEST, DEC_PROP); their heirs count too
	static const String GR_KINDS[] = {
		"Candle_General", "Candle_General_Hard",                    // the candles on the walls (and all that carry a subweapon)
		"FloorChandelier_General", "FloorChandelier_General_Hard",  // floor candelabra
		"FlamePillar_General", "FlamePillar_General_Hard",          // braziers
		"WoodFire_General", "WoodFire_General_Hard",                // torch stands
		"CVCeilingTorch", "CVChandelier1", "PSXBloodyChain",        // what hangs from a ceiling and cannot be broken
		// DOOM'S OWN, by the same rule (the light fixtures its maps place, and what hangs from a ceiling); whatever a mod
		// replaces one with counts as well (GrIsHook). Which of them break is each thing's own: Brutal Doom's lamps can be shot.
		"TechLamp", "TechLamp2", "Column", "BlueTorch", "GreenTorch", "RedTorch", "ShortBlueTorch", "ShortGreenTorch",
		"ShortRedTorch", "Candlestick", "Candelabra", "HeadCandles", "BurningBarrel",
		"BloodyTwitch", "NonsolidTwitch", "Meat2", "Meat3", "Meat4", "Meat5", "NonsolidMeat2", "NonsolidMeat3",
		"NonsolidMeat4", "NonsolidMeat5", "HangNoGuts", "HangBNoBrain", "HangTLookingDown", "HangTSkull",
		"HangTLookingUp", "HangTNoBrain" };
	// ---- every number here is a GUESS until someone wears it (GRAPPLE.md) --------------------------------------------
	const GR_NC = 4;              // hook points shown at once, the nearest
	const GR_SCAN = 3;            // looked for every this many tics
	const GR_ABOVE = 4.0;         // map units: a hook point at least this far over the eyes
	const GR_ARM = 20.0;          // room units (0.6 m): the arm's part of the reach, from the eyes
	const GR_SIGN_KEEP = 10;      // tics the other hand's sign lasts after it is lowered (0.3 s): the hand may fall as the arm throws
	const GR_SIGN_UNDER = 2.0;    // map units under the eyes the other hand may be and still count as raised
	const GR_GIVE = 12.0;         // room units the rope may be longer than thong and handle (the crack's own reach round the tip)
	const GR_SETTLE = 5;          // tics after the catch in which the rope still pays out to the hand: the arm's recoil pulls nobody
	const GR_SOFT = 8;            // tics over which the rope's hold comes on: no sudden yank
	const GR_PULL = 2.0;          // room units a tic, each tic (twice the game's own gravity): the most the rope ever changes the player's speed by
	const GR_DEAD = 0.5;          // room units: on the ground the rope does nothing for less than this (a trembling hand lifts nobody)
	const GR_SLIP = 34.0;         // room units (1 m): stretched this far past its length, the whip lets go
	const GR_VMAX = 10.0;         // room units a tic (10 m/s): the fastest a swing goes
	const GR_FLOOR = 2.0;         // map units: QuestZDoom's own floor contact (a pawn this near the floor is on it). Not a guess: measured
	const GR_BLIND = 3;           // tics a wall may stand between hand and hook before the whip lets go
	const GR_KICK = 1.6;          // the catch's kick in the hand (a crack's is 1.0 to 1.8)
	// A SWING USES THE THONG'S OWN GRAVITY (whip.zs GRAV: 9.81 m/s^2), not the game's (1 map unit a tic a tic: 44 m/s^2 in
	// the room's metres). The rope is as long as it looks, so it must swing as a 1.8 m rope swings (once in 2.7 s); at the
	// game's gravity it would swing twice as fast. Only while the rope is taut, the feet are off the floor, and the feet
	// are lower than where they last stood: a swing is gentle under the ledge it left and can gain no height by it.

	bool    grOn;                 // rsqwp_grapple and rsqwp_real, read once a tic
	bool    gHeld[NW];            // caught
	Actor   gHook[NW];            // on what
	bool    gBreaks[NW];          // the whip can break it: it holds once
	Vector3 gAt[NW];              // the hook point (map)
	double  gLen[NW];             // the rope: hand to hook, room units
	int     gTic[NW];             // the tic of the catch
	int     gBlind[NW];           // tics in a row a wall stood between hand and hook
	int     gSign[NW];            // the last tic the other hand was raised
	Vector3 gHRel[NW];            // the hand against the body last tic (room): what the hand itself did to the rope
	double  gRef[NW];             // the height the feet last stood at (or were at the catch): the gentle gravity is only below it
	double  gTop[NW];             // the fastest this swing has gone (said at the release)
	bool    gSwung[NW];           // the feet have left the floor on this catch
	int     gLeft[NW];            // the tic of the last release (service.zs "released")
	Actor   gCand[NW * GR_NC];    // the hook points in reach
	RSQWP_GrGlint gGl[NW * GR_NC];
	int     gScan[NW];
	transient Array<class<Actor> > grKindsOf;
	transient bool grKnown;

	bool GrHeld(int i) { return gHeld[i]; }

	// a fixture of the mod's (looked up by name once a session: the mod's classes are DECORATE, this cannot name them)
	bool GrIsHook(Actor v)
	{
		if (!grKnown)
		{
			grKnown = true;
			for (int k = 0; k < GR_KINDS.Size(); k++) {
				Name n = GR_KINDS[k];
				class<Actor> c = n;
				if (!c) continue;
				grKindsOf.Push(c);
				class<Actor> r = Actor.GetReplacement(c);
				if (r && r != c) grKindsOf.Push(r);
			}
		}
		for (int k = 0; k < grKindsOf.Size(); k++) if (v is grKindsOf[k]) return true;
		return false;
	}

	// the whip can break this kind of thing (as it is made: a candle that is already out is no longer shootable)
	static bool GrBreaks(Actor v) { return GetDefaultByType(v.GetClass()).bSHOOTABLE; }

	// where the whip takes hold of it: what hangs, by its lower end; a candle on its wall, by its middle; what stands, by its head
	static Vector3 GrPoint(Actor v)
	{
		if (v.bSPAWNCEILING || v.bCEILINGHUGGER) return v.pos + (0, 0, min(v.height * 0.25, 10.0));
		if (v.bNOGRAVITY) return v.pos + (0, 0, v.height * 0.5);
		return v.pos + (0, 0, max(v.height * 0.5, v.height - 8.0));
	}

	// THE SIGN: the other hand raised to the eyes or higher (a believable pose only), now or a moment ago
	bool GrSign(int i, PlayerPawn pmo, int hand)
	{
		if (!rsqwp_grapple_hand) return rlTrig[i];       // no sign asked: the thong out is enough
		int other = 1 - hand;
		Vector3 oh = BodyHand(pmo, other);
		if (RSQWP_Util.PoseGood(pmo, other) && oh.z >= pmo.pos.z + SteadyEye(pmo) - GR_SIGN_UNDER) gSign[i] = level.maptime;
		return level.maptime - gSign[i] <= GR_SIGN_KEEP;
	}

	void GrReset(int i)
	{
		gHeld[i] = false; gHook[i] = null; gSign[i] = -1000; gBlind[i] = 0; gScan[i] = 0;
		GrNoCand(i);
	}
	void GrNoCand(int i)
	{
		for (int c = 0; c < GR_NC; c++)
		{
			gCand[i * GR_NC + c] = null;
			if (gGl[i * GR_NC + c]) gGl[i * GR_NC + c].Destroy();
			gGl[i * GR_NC + c] = null;
		}
	}

	// the thong's touch spares what glints and what it hangs from (chain.zs Touch; real.zs Crack)
	bool GrSpares(int i, Actor v)
	{
		if (!grOn || !v) return false;
		if (gHeld[i] && gHook[i] == v) return true;
		for (int c = 0; c < GR_NC; c++) if (gCand[i * GR_NC + c] == v) return true;
		return false;
	}

	// ---- 1. THE HOOK POINTS in reach of this whip, the nearest GR_NC of them, each with its glint ----------------------------
	void GrScanFor(int i, PlayerPawn pmo, int hand)
	{
		bool show = wstate[i] == ST_OUT && GrSign(i, pmo, hand);
		if (!show) { if (gCand[i * GR_NC] || gGl[i * GR_NC]) GrNoCand(i); gScan[i] = 0; return; }
		if (gScan[i]-- > 0) { GrGlints(i); return; }
		gScan[i] = GR_SCAN - 1;
		double ps = RSQWP_Util.PS();
		Vector3 eye = pmo.pos + (0, 0, SteadyEye(pmo));
		double reach = wlen[i] + HANDLEN + GR_ARM + CRACK_R * 0.5;
		Actor best[GR_NC]; double bd[GR_NC];
		int n = 0;
		let it = BlockThingsIterator.Create(pmo, reach + 64);
		while (it.Next())
		{
			let v = it.thing;
			if (!v || v == pmo || v.bDestroyed || !GrIsHook(v)) continue;
			if (GrBreaks(v) && (v.Health <= 0 || !v.bSHOOTABLE)) continue;      // a candle already out, a brazier's stump
			Vector3 p = GrPoint(v);
			if (p.z < eye.z + GR_ABOVE) continue;                         // not over the eyes: nothing to hang from
			double d = ToRoom(p - eye).Length();
			if (d > reach) continue;
			if (!pmo.CheckSight(v, SF_IGNOREVISIBILITY | SF_IGNOREWATERBOUNDARY)) continue;
			int at = n < GR_NC ? n++ : GR_NC - 1;
			if (at == GR_NC - 1 && n == GR_NC && best[at] && bd[at] <= d) continue;
			best[at] = v; bd[at] = d;
			for (int k = at; k > 0 && bd[k] < bd[k - 1]; k--)             // kept nearest first
			{
				Actor sv = best[k]; best[k] = best[k - 1]; best[k - 1] = sv;
				double sd = bd[k]; bd[k] = bd[k - 1]; bd[k - 1] = sd;
			}
		}
		bool dbg = (rsqwp_debug != 0);
		for (int c = 0; c < GR_NC; c++)
		{
			Actor v = c < n ? best[c] : null;
			if (dbg && v)
			{
				bool had = false;
				for (int q = 0; q < GR_NC; q++) if (gCand[i * GR_NC + q] == v) had = true;
				if (!had)
				{
					Vector3 p = GrPoint(v);
					Console.Printf("T_WPW %d HOOK t%d: %s glints, %.0f from the eyes (reach %.0f), %.0f over them, at (%.0f %.0f %.0f)%s", i, level.maptime, v.GetClassName(), bd[c], reach, p.z - eye.z, p.x, p.y, p.z, v.bSHOOTABLE ? "" : ", cannot be broken");
				}
			}
		}
		for (int c = 0; c < GR_NC; c++) gCand[i * GR_NC + c] = c < n ? best[c] : null;
		GrGlints(i);
	}

	// the glints follow the list (one small actor each: it draws the ring and carries a little light)
	void GrGlints(int i)
	{
		for (int c = 0; c < GR_NC; c++)
		{
			int q = i * GR_NC + c;
			Actor v = gCand[q];
			if (!v || v.bDestroyed) { gCand[q] = null; if (gGl[q]) { gGl[q].Destroy(); gGl[q] = null; } continue; }
			Vector3 p = GrPoint(v);
			if (!gGl[q]) gGl[q] = RSQWP_GrGlint(Actor.Spawn("RSQWP_GrGlint", p, NO_REPLACE));
			if (!gGl[q]) continue;
			gGl[q].SetOrigin(p, true);
			gGl[q].seen = level.maptime; gGl[q].held = false;
		}
	}

	// ---- 2. THE CATCH (called by real.zs Crack with where the crack is): a glinting fixture the crack would have struck ----
	bool GrTry(int i, PlayerPawn pmo, int hand, Vector3 at, double sp)
	{
		if (!grOn || gHeld[i] || !rlTrig[i]) return false;
		Actor hk = null; double bd = 1e9;
		for (int c = 0; c < GR_NC; c++)
		{
			Actor v = gCand[i * GR_NC + c];
			if (!v || v.bDestroyed || (GrBreaks(v) && (v.Health <= 0 || !v.bSHOOTABLE))) continue;
			// the crack's own reach, as its damage reads it (real.zs Crack)
			if (abs(at.x - v.pos.x) > v.radius + CRACK_R || abs(at.y - v.pos.y) > v.radius + CRACK_R) continue;
			if (at.z < v.pos.z - CRACK_R || at.z > v.pos.z + v.height + CRACK_R) continue;
			double d = (GrPoint(v) - at).Length();
			if (d < bd) { bd = d; hk = v; }
		}
		if (!hk) return false;
		gHeld[i] = true; gHook[i] = hk; gBreaks[i] = GrBreaks(hk); gAt[i] = GrPoint(hk);
		gTic[i] = level.maptime; gBlind[i] = 0; gTop[i] = 0; gSwung[i] = false; gRef[i] = pmo.pos.z;
		gHRel[i] = ToRoom(BodyHand(pmo, hand)) - ToRoom(pmo.pos);
		gLen[i] = min(GrCap(i), (ToRoom(BodyHand(pmo, hand)) - ToRoom(gAt[i])).Length());
		// the other glints go out; what glinted is still spared by this very crack (the list is cleared next tic, GrTick)
		for (int c = 0; c < GR_NC; c++) if (gGl[i * GR_NC + c]) { gGl[i * GR_NC + c].Destroy(); gGl[i * GR_NC + c] = null; }
		gGl[i * GR_NC] = RSQWP_GrGlint(Actor.Spawn("RSQWP_GrGlint", gAt[i], NO_REPLACE));
		if (gGl[i * GR_NC]) { gGl[i * GR_NC].seen = level.maptime; gGl[i * GR_NC].held = true; }
		// HEARD: the thong wrapping (the whip's own unfurl, low) and the original's whip landing; FELT: one kick
		Snd(gAt[i], "rsqwp/whip/unfurl", 0.9, 0.7);
		TouchSound(pmo, gAt[i], 40);
		Buzz(pmo, hand, GR_KICK * Feel(pmo), 7);
		GrLay(i, true);
		Count(pmo, TL_CATCH);
		if ((rsqwp_debug != 0))
			Console.Printf("T_WPW %d CATCH t%d: the crack (tip %.1f) landed %.0f from the %s's hook point; the tip is pinned at (%.0f %.0f %.0f), the rope is %.0f (%.2f m) from the hand%s", i, level.maptime, sp, bd, hk.GetClassName(),
				gAt[i].x, gAt[i].y, gAt[i].z, gLen[i], gLen[i] / M2U(), gBreaks[i] ? "; it will break when the whip lets go" : "; it cannot be broken");
		return true;
	}

	// the longest the rope can be: the thong, the handle, and the crack's own give
	double GrCap(int i) { return wlen[i] + HANDLEN + GR_GIVE; }

	// ---- every tic (whip.zs WorldTick2, after the thong has moved): hold and swing, or look for hook points --------------
	// True while caught: the thong is the rope's then, and makes no crack, touch, hum or shield.
	bool GrTick(int i, PlayerPawn pmo, int hand)
	{
		if (!grOn) { if (gHeld[i]) GrLetGo(i, pmo, hand, "the grapple was switched off"); else if (gCand[i * GR_NC] || gGl[i * GR_NC]) GrNoCand(i); return false; }
		if (!gHeld[i]) { GrScanFor(i, pmo, hand); return false; }
		String why = "";
		if (wstate[i] != ST_OUT) why = "the whip was put away";
		else if (!rlTrig[i]) why = "the trigger was let go";
		else if (!gHook[i] || gHook[i].bDestroyed || (gBreaks[i] && gHook[i].Health <= 0)) why = "what it hung from is gone";
		else
		{
			// A WALL BETWEEN HAND AND HOOK (walked round a corner, swung behind a pillar): after GR_BLIND tics the whip lets go
			Vector3 from = BodyHand(pmo, hand), d = gAt[i] - from;
			double l = d.Length();
			let tr = GetTracer();
			tr.shooter = pmo;
			bool wall = l > 8 && tr.Trace(from, level.PointInSector(from.xy), d / l, l - 6, 0, RSQWP_Tracer.WALLMASK, true, pmo) && tr.Results.HitType != TRACE_HitNone;
			gBlind[i] = wall ? gBlind[i] + 1 : 0;
			if (gBlind[i] >= GR_BLIND) why = "a wall came between the hand and the hook";
		}
		if (why == "" && !GrSwing(i, pmo, hand)) why = "pulled further than the rope stretches";
		if (why != "") { GrLetGo(i, pmo, hand, why); return false; }
		GrLay(i, false);
		for (int c = 0; c < GR_NC; c++) gCand[i * GR_NC + c] = null;
		if (gGl[i * GR_NC]) { gGl[i * GR_NC].seen = level.maptime; gGl[i * GR_NC].held = true; }
		RealQuiet(i, 2);             // real.zs: a held thong makes no crack and no shield
		rlHum[i] = 0;
		return true;
	}

	// ---- 3. THE SWING: the hand may not go further from the hook than the rope is long. Changes the pawn's speed for this
	// tic's move (the world's tic comes before the pawn's own), never its place: walls and floors stop it as they stop any
	// walk or fall. False: stretched past GR_SLIP, the whip must let go.
	bool GrSwing(int i, PlayerPawn pmo, int hand)
	{
		double ps = RSQWP_Util.PS();
		Vector3 a = ToRoom(gAt[i]), h = ToRoom(BodyHand(pmo, hand)), v = ToRoom(pmo.vel);
		Vector3 r = h - a;
		double d = r.Length();
		int age = level.maptime - gTic[i];
		if (age <= GR_SETTLE) gLen[i] = min(GrCap(i), max(gLen[i], d));        // the rope still pays out to the hand
		double len = gLen[i];
		if (d - len > GR_SLIP) return false;
		// ON THE FLOOR as the engine itself judges it: QuestZDoom keeps a pawn within GR_FLOOR units of the floor ON the floor
		// (it is put back down each tic, and with vr_momentum off, the engine's default, its flat speed is thrown away each tic)
		bool air = pmo.pos.z > pmo.floorz + GR_FLOOR && !pmo.bOnMobj;
		double vz0 = v.z;
		Vector3 r1 = r + v;
		double d1 = r1.Length(), over = d1 - len;
		bool taut = over > -0.5;
		// taut, off the floor and BELOW WHERE THE FEET LAST STOOD: the pendulum falls at the thong's own gravity (the engine
		// took its own off the speed as the last tic's move ended; the difference is given back). Above that height the game's
		// own gravity rules, as in any jump, so no swing ends higher than a jump from the same ledge would.
		if (!air) gRef[i] = pmo.pos.z;
		double ge = pmo.GetGravity();
		if (taut && air && pmo.pos.z < gRef[i] && ge * ps > GRAV)
		{
			v.z += ge * ps - GRAV;
			r1 = r + v; d1 = r1.Length(); over = d1 - len;
		}
		double pull = 0;
		Vector3 hRel = h - ToRoom(pmo.pos);
		if (over > (air ? 0.0 : GR_DEAD) && d1 > 0.01)
		{
			Vector3 n = r1 / d1;
			pull = min(over, GR_PULL * clamp(double(age) / GR_SOFT, 0.0, 1.0));
			// a stretched rope that is already closing comes back gently (a quarter of the stretch a tic), so a fall caught by
			// the rope does not bounce the player back up it
			if (d1 < d && d > len) pull = min(pull, max(0.0, over - 0.75 * (d - len)));
			// ON THE FLOOR THE ROPE NEVER DRAGS: it takes off only what the player himself put in this tic, his walk away from
			// the hook and his own hand's pull on the rope. A rope left stretched stays stretched (and lets go at GR_SLIP).
			if (!air) pull = min(pull, max(0.0, v dot n) + max(0.0, (hRel - gHRel[i]) dot n));
			v -= n * pull;
		}
		gHRel[i] = hRel;
		// on the floor a lift of GR_FLOOR or less does nothing but linger in the pawn's speed (the engine puts it back down
		// and keeps the speed): it is not given. A hard pull straight up, a jump or a step off an edge leaves the floor.
		if (!air && v.z > vz0 && v.z / ps <= GR_FLOOR + 0.05) v.z = vz0;
		double sp = v.Length();
		if (taut && air && sp > GR_VMAX) { v *= GR_VMAX / sp; sp = GR_VMAX; }
		Vector3 nv = ToMap(v);
		if (nv != pmo.vel) pmo.vel = nv;
		gTop[i] = max(gTop[i], sp);
		if (air && taut && !gSwung[i]) { gSwung[i] = true; Count(pmo, TL_SWING); }     // service.zs: off the floor on a taut rope
		if ((rsqwp_debug != 0))
			Console.Printf("T_WPW %d HANG t%d: pos (%.1f %.1f %.1f) vel (%.2f %.2f %.2f) speed %.2f | hand %.1f from the hook, rope %.1f, %s, %s, pull %.2f", i, level.maptime, pmo.pos.x, pmo.pos.y, pmo.pos.z, nv.x, nv.y, nv.z, sp,
				d, len, taut ? "taut" : "slack", air ? "in the air" : "on the floor", pull);
		return true;
	}

	// the thong while caught: from the handle's tip to the hook, straight when the rope is taut, hanging in a bow when the
	// hand is nearer than the rope is long. Laid, not simulated (as chain.zs Fly lays a lash); every link keeps the speed
	// of its own move, so the simulation has it back smoothly at the release.
	void GrLay(int i, bool first)
	{
		int o = i * NP;
		Vector3 t0 = wp[o], ch = ToRoom(gAt[i]) - t0;
		double d = ch.Length(), lt = max(d, gLen[i] - HANDLEN);
		double sag = min(0.75 * lt, sqrt(max(0.0, 3.0 * d * (lt - d) / 8.0)));
		cp[i] = 0; cps[i] = 0; cgoal[i] = 0; quiet[i] = 0; stiff[i] = 0; swinging[i] = false; released[i] = false; windTics[i] = 0;
		for (int k = 1; k < NP; k++)
		{
			double u = double(k) / NN;
			Vector3 want = t0 + ch * u - (0, 0, 4.0 * sag * u * (1.0 - u));
			Vector3 mv = want - wp[o + k];
			wp[o + k] = want;
			wq[o + k] = (first || mv.Length() > 12.0) ? want : want - mv / SUB;
			wln[o + k] = null;
		}
		tipSpd[i] = 0; tipEnd[i] = 0; tipMean[i] = 0;
	}

	// THE RELEASE: the whip is free again, the player keeps the speed he has. A fixture the whip can break breaks now and
	// drops what it always dropped (it held for one catch).
	void GrLetGo(int i, PlayerPawn pmo, int hand, String why)
	{
		if (!gHeld[i]) return;
		gHeld[i] = false;
		Actor hk = gHook[i];
		gHook[i] = null;
		GrNoCand(i);
		gLeft[i] = level.maptime;
		if (pmo) Count(pmo, TL_LETGO);
		RealQuiet(i, 12);            // the thong springing back to its own length is no crack
		bool broke = false;
		if (hk && !hk.bDestroyed && gBreaks[i] && hk.Health > 0 && pmo)
		{
			broke = true;
			Note(i, hk, hk.Health);
			RSQWP_Perks.Hurt(hk, pmo, pmo, max(1, hk.Health), DmgType(), DMG_THRUSTLESS);
		}
		if (pmo)
		{
			Snd(gAt[i], "rsqwp/whip/swish", 0.6, 1.1);
			Buzz(pmo, hand, 0.6 * Feel(pmo), 3);
		}
		if ((rsqwp_debug != 0) && pmo)
			Console.Printf("T_WPW %d LET GO t%d (%s): held %d tics; the player leaves at (%.1f %.1f %.1f) with vel (%.2f %.2f %.2f), speed %.2f (%.1f m/s), fastest %.2f%s", i, level.maptime, why, level.maptime - gTic[i],
				pmo.pos.x, pmo.pos.y, pmo.pos.z, pmo.vel.x, pmo.vel.y, pmo.vel.z, ToRoom(pmo.vel).Length(), ToRoom(pmo.vel).Length() * TICRATE / M2U(), gTop[i], broke ? "; the fixture breaks" : hk ? "; the fixture stays" : "");
	}

	// ---- THE VIGNETTE (for the eye only, this machine's own player): the view narrows with the speed of the swing. It is a
	// post-process shader (GLDEFS.txt, models/rsqwp/rsqwp_vignette.fp); an engine or renderer that does not run those shows
	// nothing, and nothing else depends on it.
	ui double grVig;
	ui bool grVigOn, grVigSeen;
	ui void GrLook()
	{
		double want = 0;
		if (!grVigSeen) { grVigSeen = true; PPShader.SetEnabled("rsqwp_vignette", false); }     // (left on by a level left in mid-swing)
		let p = players[consoleplayer];
		if (p && p.mo && grOn)
		{
			let c = RSQWP_CvKeep.Get("rsqwp_grapple_vignette", p);
			double k = c ? clamp(c.GetFloat(), 0.0, 1.0) : 0.0;
			int pn = consoleplayer;
			if (k > 0 && (gHeld[pn * 2] || gHeld[pn * 2 + 1]) && p.mo.pos.z > p.mo.floorz + 0.01)
				want = k * clamp(ToRoom(p.mo.vel).Length() / 6.0, 0.35, 1.0);
		}
		grVig += (want - grVig) * 0.15;
		bool on = grVig > 0.01;
		if (on != grVigOn) { PPShader.SetEnabled("rsqwp_vignette", on); grVigOn = on; }
		if (on) PPShader.SetUniform1f("rsqwp_vignette", "amount", grVig);
	}
}

// A hook point's glint: a ring of sparks round it, gold while the whip could catch it, white and close while it holds.
// Drawn from the tic (no random number); it goes by itself a tic after the whip stops naming it.
class RSQWP_GrGlint : Actor
{
	int seen;
	bool held;
	Default { +NOINTERACTION +NOBLOCKMAP +NOGRAVITY +DONTSPLASH +NOTONAUTOMAP +NOTIMEFREEZE }
	override void Tick()
	{
		if (level.maptime - seen > 1) { Destroy(); return; }
		double r = held ? 6.0 : 11.0, ph = level.maptime * (held ? 23.0 : 11.0);
		Color col = held ? 0xDDEBFF : 0xFFD040;
		for (int k = 0; k < 8; k++)
		{
			double a = ph + k * 45.0;
			A_SpawnParticle(col, SPF_FULLBRIGHT, 2, held ? 3.0 : 4.0, 0, cos(a) * r, sin(a) * r, (k & 1) ? 2.0 : -2.0, 0, 0, 0, 0, 0, 0, 1.0, -1, 0);
		}
		RSQWP_FakeLights.Attach(self, 'glint', DynamicLight.PointLight, col, held ? 40 : 28, 0, DynamicLight.LF_ATTENUATE);
	}
	States { Spawn: TNT1 A -1; Stop; }
}
