// SQUAD TACTICS' FLOOR, AFTER THE LESSON (owner 2026-12-25: "the modular floor idea can be taken to the exteme, mazes, symmertircal pattersn, challenge arrangements", "this is meant to be a fun project more
// than a hard one", "it's important to have enough game mods to stress test what they can do"). Once the room's door is up (the seven steps done, or its skip button), five platforms light up. Stand on one a
// moment and the floor becomes that, a new one every time, and a fight begins with all three marines on your side. When it is won the five platforms are back, and the next fight is bigger.
//   MAZE       walls and corridors, never the same, with some ways through and some low walls to shoot over
//   MIRROR     the same from both ends and both sides: the kind of floor a fight between two teams will want
//   SHIFTING   it changes under the fight every PA_SHIFT
//   PUZZLE     plates and gates, done with his orders; MOVES: he shows all he can do (both in arena_show.zs, with the holograms)
// The platforms and how they move are room_rip.zs ArTo and ArTick; this file only draws floors (arPlan, a height a platform) and runs the fights.
// THE SOUTH FOUR ROWS STAY FLAT in every floor here, and so does what is round you: nobody is walled in. The platform you stand on is never moved.
// Every number here is this lane's own.
extend class RSQCT_Classes
{
	const PA_FLAT = 4;              // the rows that stay flat, from the south
	const PA_PADROW = 2;            // the five platforms' row
	const PA_STAY = 52;             // so long on one of them, and it is picked (1.5 s)
	const PA_SHIFT = 700;           // SHIFTING: 20 s
	const PA_LONG = 6300;           // a fight is over after this, whoever is stuck somewhere (3 min, as step 316)
	const PA_MOST = 14;             // no more of them than this at once
	const PA_OFF = 0; const PA_CHOOSE = 1; const PA_RISE = 2; const PA_FIGHT = 3; const PA_PUZZLE = 4; const PA_SHOW = 5; const PA_BACK = 6;
	const PA_KINDS = 5;
	int paState, paKind, paAt, paOn, paFor, paRound, paShiftAt, paKept, paPlans;
	Array<int> arPlan, paReach;
	bool paOff;                     // you have been off all five since they came up: the one you stood on as a fight ended is not picked again by itself

	static String PaName(int kind) { return kind == 0 ? "MAZE" : kind == 1 ? "MIRROR" : kind == 2 ? "SHIFTING" : kind == 3 ? "PUZZLE" : "MOVES"; }
	static int PaPad(int kind) { return PA_PADROW * AR_W + 3 + 3 * kind; }

	void PaStop() { paState = PA_OFF; paOn = -1; paFor = 0; paRound = 0; paKept = -1; pzWon = 0; ShStop(); }

	// the platform this is over, -1 none
	int PaTile(Vector2 at)
	{
		let sw = Spot(100 * R_SQUAD + 8);
		if (!sw) return -1;
		int c = int(floor((at.x - sw.pos.x) / AR_TILE)), r = int(floor((at.y - sw.pos.y) / AR_TILE));
		return c < 0 || r < 0 || c >= AR_W || r >= AR_H ? -1 : r * AR_W + c;
	}

	// once a tic while the room's door is up and you are in it (room_rip.zs RipWing)
	void PaTick(PlayerPawn mo)
	{
		int now = level.maptime;
		if (!ArReady()) return;
		if (paState == PA_OFF) { ShStand(-1, "", mo); RpClear(); RpSet("mate.up"); RpSet("calm"); RpSet("squad", 3); PaChoose(mo); return; }
		if (paState == PA_CHOOSE)
		{
			if (!ArTo(paPlans)) return;
			// (what you stood on as the last fight ended goes flat once you are off it)
			if (paKept >= 0 && !ArOn(paKept)) { arWant[paKept] = 0; arAt[paKept] = now; arSince = now; arMoving = true; paKept = -1; return; }
			int t = PaTile(mo.pos.xy), on = -1;
			if (now % 20 == 0) for (int i = 0; i < PA_KINDS; i++) ShLight(PaPad(i), i == paOn ? C_GOOD : SH_CYAN);
			for (int i = 0; i < PA_KINDS; i++) if (t == PaPad(i) && mo.pos.z <= mo.floorz + 1) on = i;
			if (on != paOn) { paOn = on; paFor = 0; if (on < 0) paOff = true; Say(R_SQUAD, on < 0 ? "STAND ON A LIT PLATFORM" : !paOff ? "STEP OFF, THEN PICK ONE" : PaName(on) .. ": STAY ON IT TO START"); }
			if (on < 0 || !paOff || ++paFor < PA_STAY) return;
			paKind = on; paState = PA_RISE; paAt = now;
			ShMarksOff();
			ShSay(PaName(on), 140);
			GunKit(mo);
			RpSet("calm");
			PaPlan(paKind, mo);
			Say(R_SQUAD, "");
			Log(String.Format("arena: %s, fight %d", PaName(paKind), paRound + 1));
			return;
		}
		if (paState == PA_RISE)
		{
			if (!ArTo(paPlans)) return;
			if (paKind == 3) { paState = PA_PUZZLE; paAt = now; return; }
			if (paKind == 4) { paState = PA_SHOW; paAt = now; svNow = -1; svWait = 0; RpSet("squad", 1); return; }      // (he alone: the others take his monsters, rig e2)
			paState = PA_FIGHT; paAt = now; paShiftAt = now + PA_SHIFT;
			int n = PaWave(mo);
			Say(R_SQUAD, "");
			Log(String.Format("arena: %d of them", n));
			return;
		}
		ArTo(paPlans);
		if (paState == PA_PUZZLE) { PzTick(mo); return; }
		if (paState == PA_BACK) { PzBack(mo); return; }
		if (paState == PA_SHOW) { SvTick(mo); return; }
		if (RpAlive() && now - paAt < PA_LONG)
		{
			if (paKind == 2 && now >= paShiftAt) { paShiftAt = now + PA_SHIFT; PaPlan(2, mo); }
			return;
		}
		paRound++;
		Log(String.Format("arena: fight %d is over after %d tics%s", paRound, now - paAt, RpAlive() ? ", not all of them dead" : ""));
		ShCheer(mo, String.Format("FIGHT %d WON", paRound));
		RpClear();
		RpSet("calm");
		PaChoose(mo);
	}

	// flat, but for the five lit platforms
	void PaChoose(PlayerPawn mo)
	{
		RpSet("squad", 3);
		PaClear();
		for (int i = 0; i < PA_KINDS; i++) arPlan[PaPad(i)] = 8;
		paState = PA_CHOOSE; paOn = -2; paFor = 0; paOff = false;
		PaKeep(mo);
		for (int i = 0; i < PA_KINDS; i++) if (paKept == PaPad(i)) { arPlan[paKept] = 8; paKept = -1; }
		paPlans = max(paPlans, 99) + 1;
		// their names over them
		ShMarksOff();
		for (int i = 0; i < PA_KINDS; i++)
		{
			let m = Actor.Spawn("RSQCT_ArMark", (ArMid(PaPad(i)), arBase + 24), NO_REPLACE);
			if (!m) continue;
			shMark.Push(m);
			if (Svc("RSQVR_Service")) ShHold(m, "", PaName(i), SH_CYAN, 0.8);
		}
		ShSay("STAND ON ONE OF THE LIT PLATFORMS");
	}
	void PaClear() { arPlan.Clear(); for (int i = 0; i < AR_W * AR_H; i++) arPlan.Push(0); }

	// what you stand on stays as it is, and round you it is flat
	void PaKeep(PlayerPawn mo)
	{
		paKept = PaTile(mo.pos.xy);
		if (paKept < 0) return;
		int c = paKept % AR_W, r = paKept / AR_W;
		for (int y = max(r - 1, 0); y <= min(r + 1, AR_H - 1); y++)
			for (int x = max(c - 1, 0); x <= min(c + 1, AR_W - 1); x++)
				if (paState != PA_CHOOSE) arPlan[y * AR_W + x] = 0;
		arPlan[paKept] = arWant[paKept];
		if (arWant[paKept] == 0) paKept = -1;
	}

	// a new floor of this kind, one where every flat platform can be walked to
	void PaPlan(int kind, PlayerPawn mo)
	{
		for (int n = 0; n < 12; n++)
		{
			PaClear();
			if (kind == 0) PaMaze();
			else if (kind == 1) PaMirror();
			else if (kind == 3) PzPlan();
			else if (kind == 4) PaHills();
			else { int w = random[RSQCT_Arena](0, 2); if (w == 0) PaMirror(); else if (w == 1) PaHills(); else PaPosts(); }
			PaKeep(mo);
			if (PaWalk() == 0 || kind == 3) break;             // (a puzzle's gates are shut)
		}
		paPlans = max(paPlans, 99) + 1;             // (a number of its own, over the lesson's shapes: ArTo sees that it is another)
	}

	// which platforms can be walked to from the south, a step of 24 at a time (paReach). How many flat ones cannot
	int PaWalk()
	{
		paReach.Clear();
		for (int i = 0; i < AR_W * AR_H; i++) paReach.Push(0);
		Array<int> todo;
		todo.Push(AR_W / 2); paReach[AR_W / 2] = 1;
		for (int q = 0; q < todo.Size(); q++)
		{
			int i = todo[q], c = i % AR_W, r = i / AR_W;
			for (int d = 0; d < 4; d++)
			{
				int x = c + (d == 0 ? 1 : d == 1 ? -1 : 0), y = r + (d == 2 ? 1 : d == 3 ? -1 : 0);
				if (x < 0 || y < 0 || x >= AR_W || y >= AR_H) continue;
				int j = y * AR_W + x;
				if (paReach[j] != 0 || arPlan[j] > arPlan[i] + 24) continue;
				paReach[j] = 1; todo.Push(j);
			}
		}
		int lost = 0;
		for (int i = 0; i < AR_W * AR_H; i++) if (arPlan[i] == 0 && paReach[i] == 0) lost++;
		return lost;
	}

	// MAZE: 9 by 5 rooms of one platform, a wall between, dug out from one room to the next. Two ways in from the south, one out to the north door
	void PaMaze()
	{
		for (int i = PA_FLAT * AR_W; i < AR_W * AR_H; i++) arPlan[i] = 128;
		Array<int> way;
		int at = 5 * AR_W + 9;
		arPlan[at] = 0; way.Push(at);
		while (way.Size() > 0)
		{
			at = way[way.Size() - 1];
			int c = at % AR_W, r = at / AR_W, first = random[RSQCT_Arena](0, 3);
			bool dug = false;
			for (int k = 0; k < 4 && !dug; k++)
			{
				int d = (first + k) % 4;
				int dx = d == 0 ? 1 : d == 1 ? -1 : 0, dy = d == 2 ? 1 : d == 3 ? -1 : 0;
				int x = c + dx * 2, y = r + dy * 2;
				if (x < 1 || x > AR_W - 2 || y < PA_FLAT + 1 || y > AR_H - 2 || arPlan[y * AR_W + x] == 0) continue;
				arPlan[(r + dy) * AR_W + c + dx] = 0;
				arPlan[y * AR_W + x] = 0;
				way.Push(y * AR_W + x);
				dug = true;
			}
			if (!dug) way.Pop();
		}
		arPlan[PA_FLAT * AR_W + 5] = 0; arPlan[PA_FLAT * AR_W + 13] = 0; arPlan[(AR_H - 1) * AR_W + 9] = 0;
		// more ways round, or nobody could go round anybody: some walls away, some cut down to shoot over
		for (int n = 0, tries = 0; n < 14 && tries < 200; tries++)
		{
			int c = random[RSQCT_Arena](1, AR_W - 2), r = random[RSQCT_Arena](PA_FLAT + 1, AR_H - 2);
			if ((c & 1) == (r & 1) || arPlan[r * AR_W + c] != 128) continue;      // (a corner post stays, a room is flat already)
			arPlan[r * AR_W + c] = (n & 1) ? 40 : 0;
			n++;
		}
	}

	// one height in all four quarters. The middle row is 9, the middle column 9
	void PaFour(int c, int r, int high)
	{
		if (c < 0 || c > 9 || r < PA_FLAT + 1 || r > 9) return;
		int c2 = AR_W - 1 - c, r2 = 18 - r;
		arPlan[r * AR_W + c] = high; arPlan[r * AR_W + c2] = high;
		arPlan[r2 * AR_W + c] = high; arPlan[r2 * AR_W + c2] = high;
	}
	// MIRROR: some pieces in one quarter, and the other three are its reflections
	void PaMirror()
	{
		int n = random[RSQCT_Arena](5, 7);
		for (int i = 0; i < n; i++)
		{
			int c = random[RSQCT_Arena](0, 9), r = random[RSQCT_Arena](PA_FLAT + 1, 9);
			int dx = random[RSQCT_Arena](0, 1), dy = 1 - dx;
			switch (random[RSQCT_Arena](0, 5))
			{
			case 0: for (int k = 0; k < 3; k++) PaFour(c + dx * k, r + dy * k, 128); break;                 // a wall
			case 1: for (int k = 0; k < 3; k++) PaFour(c + dx * k, r + dy * k, 40); break;                  // cover
			case 2: PaFour(c, r, 64); PaFour(c + dx, r + dy, 64); break;                                    // crates
			case 3: PaFour(c, r, 192); break;                                                               // a pillar
			case 4: for (int k = 0; k < 3; k++) PaFour(c + dx * k, r + dy * k, 24 * (k + 1)); break;        // a stair
			case 5: PaFour(c, r, 128); PaFour(c + 1, r, 40); PaFour(c, r + 1, 40); break;                   // a corner
			}
		}
	}
	// steps up to a top in the middle, and to one on each side
	void PaHills()
	{
		int side = random[RSQCT_Arena](2, 4);
		for (int r = PA_FLAT + 1; r <= 9; r++)
			for (int c = 0; c <= 9; c++)
			{
				int far = max(9 - c, 9 - r), near = max(abs(c - side), 9 - r);
				int high = max(far < 3 ? 72 - far * 24 : 0, near < 2 ? 48 - near * 24 : 0);
				if (high > 0) PaFour(c, r, high);
			}
		for (int n = 0; n < 3; n++)
		{
			int c = random[RSQCT_Arena](0, 8), r = random[RSQCT_Arena](PA_FLAT + 1, 6);
			PaFour(c, r, 40);
		}
	}
	// a wood of posts, some of them only cover
	void PaPosts()
	{
		for (int r = PA_FLAT + 1; r <= 9; r += 2)
			for (int c = (r / 2) & 1; c <= 9; c += 2)
			{
				int w = random[RSQCT_Arena](0, 5);
				if (w < 4) PaFour(c, r, w == 0 ? 192 : w == 1 ? 128 : 40);
			}
	}

	// they come in the north half, on flat platforms that can be walked to, not close to you. How many there were
	int PaWave(PlayerPawn mo)
	{
		static const String EASY[] = { "ZombieMan", "DoomImp", "ZombieMan", "ShotgunGuy" };
		static const String HARD[] = { "ShotgunGuy", "DoomImp", "ChaingunGuy", "DoomImp" };
		PaWalk();
		RpClear();
		Array<int> at;
		for (int i = 8 * AR_W; i < AR_W * AR_H; i++)
			if (arPlan[i] == 0 && paReach[i] != 0 && (ArMid(i) - mo.pos.xy).Length() > 300) at.Push(i);
		int want = min(6 + paRound * 2, PA_MOST), n = 0;
		while (n < want && at.Size() > 0)
		{
			int k = random[RSQCT_Arena](0, at.Size() - 1);
			String cn = paRound < 2 ? EASY[n % 4] : HARD[n % 4];
			if (paRound > 0 && n == 0) cn = "HellKnight";                   // (nothing wider: a corridor is 64)
			let a = RpMake(cn, ArMid(at[k]), mo, 1);
			at.Delete(k);
			if (!a) { want--; continue; }
			a.health = a.SpawnHealth(); a.freezetics = 0;
			// the big one comes down in a beam (RSQ Visual Rewards: it hides him so many tics, and he is held still for them)
			let vr = Svc("RSQVR_Service");
			if (vr && paRound > 0 && n == 0) a.freezetics = max(0, vr.GetInt("beam", "v4", 0xFF3030, 1.0, a));
			n++;
		}
		return n;
	}
}
