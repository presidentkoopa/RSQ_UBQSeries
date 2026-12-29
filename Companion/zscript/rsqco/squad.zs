// RSQ Companion: THE SQUAD BRAIN. Run on the rig 2026-12-25, every scene passed (notes/TO_TEST.md, squad5).
//
// THE OWNER, 2026-12-24 19:56: "Can they coordinate? ... who is to say theh own the market on kickass doom engine combat"; 23:51, to the six below: "Yep!!!"
// Switch: Squad Tactics (rsqco_tactics, on; Thinks For Himself must be on too). Off, nothing here does anything. Rip alone does 1, 3, 4 and 6 with YOU as the other man.
//
//   1 GOING ROUND      they are in front of you and hold still enough: one goes round their side while another keeps them busy; with three of
//                      them, one round each side. He nods, his laser shows the way on the floor, he holds his fire till he is there.
//   2 FIRE AND MOVE    no two change their place at once, the one farthest back first; the others fire at their full rate meanwhile. A RETREAT the
//                      same way: the others run past you by turns and turn round, Rip is the last man (signals.zs).
//   3 ONE LOADS        at a time, you among them: half empty, with nobody else loading, he loads. Dry while another loads, he draws his sidearm.
//     ONE BIG ONE      with two or more, the toughest monster in sight is everybody's. A boss you are on: Rip keeps the small ones off you.
//   4 A DOOR           you stand before a shut door or an opening: they take its two sides, guns on it, the third watches behind. All there: a nod.
//                      You go through: each has his own part of the room (place.zs).
//   5 A MAN DOWN       one goes to him and gets him up, his countdown standing still; another stands over him.
//   6 YOU GO ROUND     you leave to one side in a fight: they stay on the front and draw the monsters on themselves.
//
// WHERE IT IS FROM (notes/SELACO_SQUADS.md, notes/PARTNER_REPORT_2.md A2). That a way somebody else has taken costs the next man more: Selaco. Halves in a retreat, farthest back
// first, one never flanked away from your own flank: Days Gone. No line of either is here. EVERY NUMBER HERE IS THIS LANE'S.
//
// SINCE 12-28 they know the level (tacmind.zs), and tacsquad.zs asks it: they fight from cover, go round by another gate, send a man to a room's
// other door, watch the ways out of a room something was lost in. What calls it from here is marked "tacsquad.zs". With no such map (not ready, or not asked for) all is as below.
//
// HOW HE FINDS A WAY. Doom's maps have none for him, so the floor about you is felt out (RSQCO_Field), 24 units a square, 960 each way, FD_ASK squares a tic, once
// there is a fight, a door or a man down, by an unseen thing of his size. A way is then the cheapest over it: near a monster costs, in front of you costs, another man's way costs.
// WHAT IT COSTS is counted in milliseconds and said in the log every ten seconds ("SQUAD cost"): 0.04 ms a tic in a fight of 14, 0.08 with three on MAP13, 1.7 at the most, on the rig's machine.

// ---- what feels the floor: his size, seen by nobody, in nobody's way
class RSQCO_Feeler : Actor
{
	// NOBLOCKMONST, as he has it himself: a line that stops monsters stops anything that is no player, and this is none. Without it the floor ended at every such line
	// (the start of 2026-12-28 12:05: MAP01 was "all known" at 351 squares, one room and a bit. Reckoned from the map: 337 with it stopping there, 1375 without)
	Default { Radius 16; Height 56; +SOLID +NOGRAVITY +NOBLOCKMAP +NOBLOCKMONST +DONTSPLASH +NOTONAUTOMAP +DROPOFF }
	States { Spawn: TNT1 A -1; Stop; }
}

// ---- the floor of a fight, and ways over it
class RSQCO_Field play
{
	const FD_CELL = 24.0;
	const FD_N = 80;
	const FD_ASK = 48;              // squares felt a tic
	const FD_POPS = 1000;           // squares a search goes on from in a tic
	const FD_NONE = 1000000;
	Array<int> ok;                  // 0 not asked, 1 he fits there, 2 not
	Array<double> fz;
	Array<int> todo; int head;
	Vector2 mid;
	bool done;
	int made;
	Array<int> used;                // how many men's ways go by here
	// a search: from one square to every other
	Array<int> heat, cost, dist, back, poolC, poolN;
	int first[16];
	int sNow;
	bool sOn, sShy;
	Vector2 sYou, sTo;              // you, and the middle of them
	double lz;

	static RSQCO_Field Begin(Vector2 at, double z)
	{
		let f = new("RSQCO_Field");
		f.mid = at; f.made = level.maptime;
		int n = FD_N * FD_N;
		f.ok.Resize(n); f.fz.Resize(n); f.used.Resize(n); f.heat.Resize(n); f.cost.Resize(n); f.dist.Resize(n); f.back.Resize(n);
		for (int i = 0; i < n; i++) { f.ok[i] = 0; f.fz[i] = 0; f.used[i] = 0; }
		int c = (FD_N / 2) * FD_N + FD_N / 2;
		f.ok[c] = 1; f.fz[c] = z;
		f.todo.Push(c);
		return f;
	}
	Vector2 At(int c) { return mid + (double(c % FD_N) - FD_N / 2, double(c / FD_N) - FD_N / 2) * FD_CELL; }
	int Cell(Vector2 p)
	{
		int x = int(floor((p.x - mid.x) / FD_CELL + 0.5)) + FD_N / 2, y = int(floor((p.y - mid.y) / FD_CELL + 0.5)) + FD_N / 2;
		return (x < 1 || y < 1 || x >= FD_N - 1 || y >= FD_N - 1) ? -1 : y * FD_N + x;
	}
	int Nbr(int c, int k) { return k == 0 ? c + 1 : k == 1 ? c - 1 : k == 2 ? c + FD_N : c - FD_N; }

	// his box there, from a floor at z: no taller step, room overhead. What walks about is not counted: it will have gone
	private bool Holds(RSQCO_Feeler a, Vector2 p, double z)
	{
		a.SetZ(z);
		FCheckPosition tm;
		if (!a.CheckPosition(p, false, tm))
		{
			Actor b = a.BlockingMobj;
			if (b == null || !(b.bIsMonster || b.player != null || b is "RSQCO_Marine")) return false;
			a.bThruActors = true;
			bool fine = a.CheckPosition(p, false, tm);
			a.bThruActors = false;
			if (!fine) return false;
		}
		lz = tm.floorz;
		return abs(tm.floorz - z) <= a.MaxStepHeight && tm.ceilingz - tm.floorz >= a.height && tm.ceilingz - max(tm.floorz, z) >= a.height && level.IsPointInLevel((p, tm.floorz + 1.0));
	}
	void Feel(RSQCO_Feeler a)
	{
		int asked = 0;
		while (asked < FD_ASK && head < todo.Size())
		{
			int c = todo[head++];
			for (int k = 0; k < 4; k++)
			{
				int n = Nbr(c, k);
				if (ok[n] != 0) continue;
				int x = n % FD_N, y = n / FD_N;
				if (x < 1 || y < 1 || x >= FD_N - 1 || y >= FD_N - 1) { ok[n] = 2; continue; }
				asked++;
				if (!Holds(a, At(n), fz[c])) { ok[n] = 2; continue; }
				ok[n] = 1; fz[n] = lz;
				todo.Push(n);
			}
		}
		if (head >= todo.Size()) done = true;
	}

	bool Fits(Vector2 p) { int c = Cell(p); return c >= 0 && ok[c] == 1; }
	// the nearest square he fits in, from where he stands: -1 none about
	int Near(Vector2 p)
	{
		int c = Cell(p), best = -1;
		if (c < 0) return -1;
		if (ok[c] == 1) return c;
		double least = 100000.0;
		for (int y = -2; y <= 2; y++) for (int x = -2; x <= 2; x++)
		{
			int n = c + y * FD_N + x;
			if (n < 0 || n >= ok.Size() || ok[n] != 1) continue;
			double far = (At(n) - p).Length();
			if (far < least) { least = far; best = n; }
		}
		return best;
	}
	bool Straight(Vector2 a, Vector2 b)
	{
		Vector2 d = b - a;
		int n = int(d.Length() / 10.0) + 1;
		for (int i = 1; i <= n && i < 100; i++) if (!Fits(a + d * (double(i) / n))) return false;
		return true;
	}

	// ---- a search. who: the monsters it keeps off
	bool Ask(Vector2 from, Vector2 you, Vector2 to, bool shy, Array<Actor> who)
	{
		int c = Near(from);
		if (c < 0) return false;
		int n = FD_N * FD_N;
		for (int i = 0; i < n; i++) { heat[i] = 0; cost[i] = 0; dist[i] = FD_NONE; back[i] = -1; }
		for (int i = 0; i < who.Size() && i < 16; i++)
		{
			if (who[i] == null || who[i].health <= 0) continue;
			int m = Cell(who[i].pos.xy);
			if (m < 0) continue;
			for (int y = -6; y <= 6; y++) for (int x = -6; x <= 6; x++)
			{
				int e = m + y * FD_N + x;
				int rr = x * x + y * y;
				if (e < 0 || e >= n || rr > 36) continue;
				heat[e] = min(heat[e] + (rr <= 9 ? 6 : 2), 8);
			}
		}
		poolC.Clear(); poolN.Clear();
		for (int b = 0; b < 16; b++) first[b] = -1;
		sYou = you; sTo = to; sShy = shy; sNow = 0; sOn = true;
		dist[c] = 0;
		Into(c, 0);
		return true;
	}
	private void Into(int c, int d) { int b = d & 15; poolC.Push(c); poolN.Push(first[b]); first[b] = poolC.Size() - 1; }
	private int Price(int c)
	{
		int w = 2 + heat[c] + 3 * min(used[c], 2);
		if (sShy)
		{
			// (before you, as wide as you look at them: he goes round, not across)
			Vector2 u = sTo - sYou, r = At(c) - sYou;
			double len = max(u.Length(), 1.0);
			u /= len;
			double along = r dot u;
			if (along > 40.0 && along < len + 96.0 && abs(r.x * u.y - r.y * u.x) < 72.0 + along * 0.35) w += 5;
		}
		return min(w, 15);
	}
	// some more of it. True: it is through
	bool Work()
	{
		if (!sOn) return true;
		int n = 0, dry = 0, looked = 0;
		while (n < FD_POPS && looked < FD_POPS * 6)
		{
			looked++;
			int b = sNow & 15;
			int i = first[b];
			if (i < 0) { sNow++; dry++; if (dry > 16) { sOn = false; return true; } continue; }
			dry = 0;
			first[b] = poolN[i];
			int c = poolC[i];
			if (dist[c] != sNow) continue;                      // (a cheaper way to it has been found since)
			n++;
			for (int k = 0; k < 4; k++)
			{
				int e = Nbr(c, k);
				if (ok[e] != 1) continue;
				int w = cost[e];
				if (w == 0) { w = Price(e); cost[e] = w; }
				int d = sNow + w;
				if (d < dist[e]) { dist[e] = d; back[e] = c; Into(e, d); }
			}
		}
		return false;
	}
	// the squares to `to`, in order
	bool Way(int to, Array<int> steps)
	{
		steps.Clear();
		if (to < 0 || to >= dist.Size() || dist[to] >= FD_NONE) return false;
		int c = to;
		Array<int> rev;
		for (int i = 0; i < 400 && c >= 0; i++) { rev.Push(c); c = back[c]; }
		for (int i = rev.Size() - 1; i >= 0; i--) steps.Push(rev[i]);
		return true;
	}
	// a man takes this way (by 1), or is done with it (by -1): it and the squares beside it
	void Mark(Array<int> steps, int by)
	{
		for (int i = 0; i < steps.Size(); i++)
		{
			int c = steps[i];
			if (c < FD_N || c >= used.Size() - FD_N) continue;
			used[c] = max(used[c] + by, 0);
			for (int k = 0; k < 4; k++) { int e = Nbr(c, k); used[e] = max(used[e] + by, 0); }
		}
	}
}

// ---- the plan they share
class RSQCO_Squad play
{
	const SQ_ROUND_LO = 224.0;      // the middle of them is this far from you, at least and at most, for one to go round
	const SQ_ROUND_HI = 900.0;
	const SQ_ROUND_FOR = 420;       // tics he may be about it, the way there and back not counted
	const SQ_LEFT = 420.0;          // you have gone this far from where it was planned: it is off
	const SQ_DOOR_AT = 128.0;       // you stand this near a door
	const SQ_DOOR_FOR = 1050;
	const SQ_HELP_AT = 35;          // he has been DOWN this long before another goes: you may be the one
	const SQ_HELP_FAR = 900.0;

	RSQCO_Handler h;
	bool live;
	Array<RSQCO_Marine> men;        // all of them, Rip first
	RSQCO_Field field, coming;
	RSQCO_Feeler feeler;
	int wanted;                     // the floor is wanted until this tic
	double ms, msMost; int msTics, msSaid;

	// ---- how it lies
	Array<Actor> foes;              // the awake ones one of you sees
	Vector2 mid;
	int nFoes; bool tough;
	double away;                    // how far the middle of them is from you
	Actor big;                      // everybody's
	int fightTic;
	Vector2 moved; int movedTic;    // where you were a second ago
	double lately;                  // how far you have come since
	Vector2 wasAt; double pace;     // how far you went this tic. NOT your speed: the engine takes that from you every tic (player.zs, vr_momentum), and steps in your own room are none

	// ---- who has asked for a way
	int job, jobSide, jobAt;        // 0 none; 1 searching; 2 weighing; 3 looking
	RSQCO_Marine jobMan, jobFor; bool jobHelp;      // jobHelp: it is to a man who is DOWN (jobFor is nobody once he has been sent home in the middle of it)
	Array<int> bestC; Array<double> bestW;

	// ---- 1
	int roundNext, roundTic, roundWant;
	bool roundOn;
	Vector2 roundYou, roundMid;
	RSQCO_Marine lastOut;           // the man who went first
	int sideOut;
	int nRound, nArrived, nCalledOff;
	// ---- 2
	RSQCO_Marine mover, waiting; int moverTic, waitTic;
	int nStep, nHeldBack;
	RSQCO_Marine runner; int nLeg;
	// ---- 3
	int nTopUp, nDrawn, nBig;
	// ---- 4
	bool doorOn, doorSaid;
	Vector2 doorP, doorN, doorYou; double doorHalf;
	int doorTic, doorStill, doorPast, nStack;
	// ---- 5
	RSQCO_Marine fallen, helper; int nHelped;
	// ---- 6
	Vector2 anchor; int quiet;
	bool holdOn, holdMade; int holdTic, nYours, holdNext, holdLost; Vector2 holdYou, holdMid;
	int fightSince;                 // this fight has gone on since then
	transient CVar cvTactics;

	bool Asked()
	{
		if (cvTactics == null) cvTactics = CVar.FindCVar("rsqco_tactics");
		return cvTactics == null || cvTactics.GetBool();
	}

	void Say(String what) { if (h != null && h.Debug()) Console.Printf("RSQCO SQUAD %s, tic %d", what, level.maptime); }

	static double Yaw(Vector2 v) { return atan2(v.y, v.x); }
	// seen from the middle of them: how far round are a and b from one another
	double Apart(Vector2 a, Vector2 b) { return abs(Actor.DeltaAngle(Yaw(a - mid), Yaw(b - mid))); }

	// WHO IS OF IT. Asked anew at once when one goes (mates.zs Muster): the level's map goes through this list before the plan does, and one who was no more in it stopped
	// every script (the start of 2026-12-29 03:18, three men and then one)
	void Roll()
	{
		men.Clear();
		if (h.marine != null) men.Push(h.marine);
		for (int i = 0; i < h.mates.Size(); i++) if (h.mates[i] != null) men.Push(h.mates[i]);
	}
	// ==== once a tic (handler.zs WorldTick)
	void Tick(PlayerPawn you)
	{
		double t0 = MSTimeF();
		int now = level.maptime;
		Roll();
		for (int i = 0; i < men.Size(); i++) if (men[i].sqOf != self) { men[i].sqRole = 0; men[i].sqOf = self; men[i].sqWay.Clear(); men[i].sqOn = null; men[i].sqArm = 0; men[i].sqKneel = 0; men[i].TsDrop("a game loaded"); }      // (a game loaded)
		let r = men.Size() > 0 ? men[0] : null;
		live = r != null && r.BrainOn() && Asked() && you.health > 0 && (!r.InHall() || r.HallTactics()) && !(level.MapName.Left(5) ~== "RSQAR") && !r.NotYours();
		if (!live) { Off("nothing to plan"); return; }
		for (int i = 0; i < men.Size(); i++) men[i].SqUpkeep();
		Lies(r, you);
		TsTell(r, you);                                         // (what the engine is told of it: tacsquad.zs)
		FloorNow(you);
		ManDown(r, you);
		if (r.youDown || r.BnBand() >= 3 || r.RetreatOn())
		{
			if (roundOn) RoundOver("you need them");
			if (holdOn) HoldOver("you need them");
		}
		Back(r, you);
		Yours(r, you);
		GoRound(r, you);
		TsOpenUp();                                             // (all of them there: tacsquad.zs)
		Door(r, you);
		TsWatch(r, you);
		TsCover(r, you);
		if (now % 5 == 1) Loads(r, you);
		if (now % 9 == 4) BigOne(r, you);
		Work(r, you);
		double t = MSTimeF() - t0;
		ms += t; msTics++; msMost = max(msMost, t);
		if (now > msSaid + 350)
		{
			if (msTics > 0) Say(String.Format("cost %.3f ms a tic, most %.2f; men %d, foes %d, floor %d squares%s", ms / msTics, msMost, men.Size(), nFoes, field != null ? field.todo.Size() : 0, field != null && field.done ? "" : " so far"));
			ms = 0; msTics = 0; msMost = 0; msSaid = now;
		}
	}

	void Off(String why)
	{
		for (int i = 0; i < men.Size(); i++) if (men[i].sqRole != 0) men[i].SqLeave(why, false);
		roundOn = false; holdOn = false; doorOn = false; job = 0; helper = null; runner = null; mover = null; waiting = null; big = null;
		field = null; coming = null; nFoes = 0; foes.Clear();
		TsOff(why);                                             // (tacsquad.zs)
	}
	void Gone() { if (feeler != null) feeler.Destroy(); }

	// ------------------------------------------------------------------------------------------------ how it lies
	private void Lies(RSQCO_Marine r, PlayerPawn you)
	{
		int now = level.maptime;
		if (now >= movedTic + 35) { lately = (you.pos.xy - moved).Length(); moved = you.pos.xy; movedTic = now; }
		pace = (you.pos.xy - wasAt).Length(); wasAt = you.pos.xy;
		if (pace > 64.0) pace = 0;                              // (put somewhere else)
		if (now % 3 != 0) return;
		foes.Clear();
		Vector2 sum = (0, 0);
		double all = 0;
		tough = false;
		for (int i = 0; i < r.bnWho.Size(); i++)
		{
			Actor mo = r.bnWho[i];
			if (mo == null || !r.Hostile(mo) || mo.Distance2D(you) > 1000.0) continue;
			bool seen = r.bnSeeYou[i] != 0 || r.bnSeeHim[i] != 0;
			for (int k = 1; k < men.Size() && !seen; k++) if (men[k].BnSeesHim(mo)) seen = true;
			if (!seen) continue;
			foes.Push(mo);
			double w = max(r.bnPts[i], 0.5);
			sum += mo.pos.xy * w; all += w;
			if (mo.SpawnHealth() >= 300) tough = true;
		}
		nFoes = foes.Size();
		if (nFoes > 0) { mid = sum / all; if (!Fighting()) fightSince = now; fightTic = now; away = (mid - you.pos.xy).Length(); }
	}
	bool Fighting() { return fightTic > 0 && level.maptime < fightTic + 35; }

	// ------------------------------------------------------------------------------------------------ the floor
	// what feels it (cutoff.zs asks for it too)
	RSQCO_Feeler Feels(PlayerPawn you)
	{
		if (feeler == null)
		{
			// (one of a game that was saved may still be about)
			let it = ThinkerIterator.Create("RSQCO_Feeler");
			Actor o;
			while ((o = Actor(it.Next())) != null) { if (feeler == null) feeler = RSQCO_Feeler(o); }
			if (feeler == null) feeler = RSQCO_Feeler(Actor.Spawn("RSQCO_Feeler", you.pos));
			if (feeler == null) return null;
			// (half a unit wider than he is: a square he fits in to a hair, his side ON a wall's line, let him plan along it and catch on its corner for good, a rounding off. The hall's platforms, 2026-12-25)
			feeler.A_SetSize(you.radius + 0.5, you.height);
			feeler.MaxStepHeight = you.MaxStepHeight;
		}
		return feeler;
	}
	private void FloorNow(PlayerPawn you)
	{
		int now = level.maptime;
		if (Fighting()) wanted = now + 105;
		if (now > wanted) { if (field != null && now > wanted + 700) { field = null; coming = null; } return; }
		if (Feels(you) == null) return;
		bool stale = field == null || (you.pos.xy - field.mid).Length() > 360.0 || now > field.made + 700;
		if (coming == null && stale && (you.pos.z <= you.floorz + 1.0 || you.bOnMobj)) coming = RSQCO_Field.Begin(you.pos.xy, you.pos.z);
		if (coming == null) return;
		coming.Feel(feeler);
		if (coming.done && job == 0) { field = coming; coming = null; }
	}

	// ------------------------------------------------------------------------------------------------ ways, one at a time
	private bool Send(RSQCO_Marine m, int kind, int side, RSQCO_Marine to = null)
	{
		if (job != 0 || field == null || m == null) return false;
		Vector2 you = m.leader.pos.xy;
		if (!field.Ask(m.pos.xy, you, mid, kind == RSQCO_Marine.SQ_GO, foes)) return false;
		job = 1; jobMan = m; jobSide = side; jobFor = to; jobHelp = to != null;
		return true;
	}
	private void Work(RSQCO_Marine r, PlayerPawn you)
	{
		if (job == 0) return;
		if (job >= 4) { TsWork(r, you); return; }               // (another gate: tacsquad.zs)
		if (jobMan == null || !jobMan.SqFree() || field == null || (!jobHelp && TsKeeps(jobMan))) { job = 0; return; }      // (he has come under fire on his cover meanwhile: tacsquad.zs)
		if (jobHelp && jobFor == null) { job = 0; helper = null; return; }      // (it would have gone on as a way round their side)
		if (job == 1)
		{
			if (!field.Work()) return;
			if (jobFor == null) { job = 2; jobAt = 0; bestC.Clear(); bestW.Clear(); return; }
			// to a man who is DOWN
			int c = field.Near(jobFor.pos.xy);
			if (jobFor.isDown && field.Way(c, jobMan.sqWay)) jobMan.SqTake(RSQCO_Marine.SQ_HELP, field, jobFor.pos.xy, 0);
			else { Say("no way to the man who is down"); helper = null; }
			job = 0;
			return;
		}
		if (job == 2) { if (Weigh(you)) job = 3; return; }
		// the best of them that sees the middle one: one looked at a tic
		if (bestC.Size() == 0)
		{
			if (RoundFar(you)) return;
			Say(String.Format("nowhere to go round to%s", jobSide != 0 ? " on that side" : ""));
			job = 0; roundWant = 0;
			if (lastOut == null) { roundOn = false; roundNext = level.maptime + 175; }
			return;
		}
		int b = 0;
		for (int i = 1; i < bestC.Size(); i++) if (bestW[i] > bestW[b]) b = i;
		int c = bestC[b];
		bestC.Delete(b); bestW.Delete(b);
		Actor on = null;
		double least = 100000.0;
		for (int i = 0; i < foes.Size(); i++) if (foes[i] != null) { double f = (foes[i].pos.xy - mid).Length(); if (f < least) { least = f; on = foes[i]; } }
		if (on == null) { job = 0; roundOn = false; roundNext = level.maptime + 70; return; }
		Vector2 p = field.At(c);
		if (!jobMan.WsRay((p, field.fz[c] + 38.0), on.pos + (0, 0, on.height * 0.6), false)) return;
		if (!field.Way(c, jobMan.sqWay)) return;
		jobMan.SqTake(RSQCO_Marine.SQ_GO, field, p, Yaw(mid - p));
		sideOut = Actor.DeltaAngle(Yaw(you.pos.xy - mid), Yaw(p - mid)) > 0 ? 1 : -1;
		nRound++;
		Say(String.Format("marine %d goes round to the %s: %d squares, %.0f degrees round, %d of them", jobMan.mate, sideOut < 0 ? "left" : "right", jobMan.sqWay.Size(), Apart(p, you.pos.xy), nFoes));
		lastOut = jobMan;
		Sign(jobMan, Yaw(field.At(jobMan.sqWay[min(8, jobMan.sqWay.Size() - 1)]) - jobMan.pos.xy));
		job = 0; roundWant--;
	}
	// nothing on the floor by you: by rooms you have both been through, if he knows a way (mapway.zs)
	private bool RoundFar(PlayerPawn you)
	{
		if (h.TacReady()) return TsRoundFar(you);               // (by another gate of theirs, or the engine's own look for a place: tacsquad.zs)
		Actor on = null;
		double least = 100000.0;
		for (int i = 0; i < foes.Size(); i++) if (foes[i] != null) { double f = (foes[i].pos.xy - mid).Length(); if (f < least) { least = f; on = foes[i]; } }
		if (on == null || !jobMan.MwRound(mid, you.pos.xy, jobSide, on, foes)) return false;
		Vector2 p = jobMan.mwTo.xy;
		jobMan.SqTake(RSQCO_Marine.SQ_GO, null, p, Yaw(mid - p));
		sideOut = Actor.DeltaAngle(Yaw(you.pos.xy - mid), Yaw(p - mid)) > 0 ? 1 : -1;
		nRound++;
		Say(String.Format("marine %d looks for a way round to the %s by the map, %.0f degrees round", jobMan.mate, sideOut < 0 ? "left" : "right", Apart(p, you.pos.xy)));
		lastOut = jobMan;
		Sign(jobMan, Yaw(p - jobMan.pos.xy));
		job = 0; roundWant--;
		return true;
	}
	// what each square is worth to a man going round. A third of them a tic
	private bool Weigh(PlayerPawn you)
	{
		int n = field.ok.Size(), upto = min(jobAt + n / 3 + 1, n);
		double ideal = clamp(jobMan.IdealDist(jobMan.Gun()), 176.0, 360.0);
		double hisYaw = Yaw(you.pos.xy - mid);
		for (int c = jobAt; c < upto; c++)
		{
			if (field.dist[c] > 420 || field.heat[c] > 0) continue;
			Vector2 g = field.At(c) - mid;
			double far = g.Length();
			if (far < 144.0 || far > 480.0) continue;
			double turn = Actor.DeltaAngle(hisYaw, Yaw(g));
			if (jobSide != 0 && turn * jobSide < 0) continue;
			double off = abs(turn);
			if (off < 55.0 || off > 130.0) continue;            // (further round, and you would be behind them in his sights)
			double w = 4.0 - abs(off - 90.0) / 25.0 - abs(far - ideal) / 120.0 - field.dist[c] / 90.0 - 1.5 * field.used[c];
			if (bestC.Size() < 6) { bestC.Push(c); bestW.Push(w); continue; }
			// (six of them, none beside another)
			int low = 0; bool near = false;
			for (int i = 0; i < 6; i++)
			{
				if (bestW[i] < bestW[low]) low = i;
				if ((field.At(bestC[i]) - field.At(c)).Length() < 60.0) { near = true; if (w > bestW[i]) { bestC[i] = c; bestW[i] = w; } break; }
			}
			if (!near && w > bestW[low]) { bestC[low] = c; bestW[low] = w; }
		}
		jobAt = upto;
		return jobAt >= n;
	}

	// somebody shows him the way: his head to him and an arm out. Alone, he nods to you himself
	private void Sign(RSQCO_Marine to, double yaw)
	{
		RSQCO_Marine by = null;
		for (int i = 0; i < men.Size(); i++) if (men[i] != to && men[i].SqFit() && men[i].sqRole != RSQCO_Marine.SQ_GO) { by = men[i]; break; }
		if (by != null && by.body != null) { by.SgNotice(to, to.pos + (0, 0, 40)); by.SqPoint(yaw); }
		if (to.body != null) to.SgNod();
	}

	// ------------------------------------------------------------------------------------------------ 1: going round
	private void GoRound(RSQCO_Marine r, PlayerPawn you)
	{
		int now = level.maptime;
		if (roundOn)
		{
			int gone = 0;
			bool all = true;
			for (int i = 0; i < men.Size(); i++)
			{
				int k = men[i].sqRole;
				if (k != RSQCO_Marine.SQ_GO && k != RSQCO_Marine.SQ_SIDE) continue;
				gone++;
				if (k == RSQCO_Marine.SQ_GO) all = false;
			}
			// the second man, by the other side
			if (roundWant > 0 && job == 0 && lastOut != null)
			{
				RSQCO_Marine m = Spare(r, you);
				tsFlankTried = false;
				if (m == null || !(tsByGate ? TsFlankAsk(m, you, true) : Send(m, RSQCO_Marine.SQ_GO, -sideOut))) roundWant = 0;
			}
			if (lastOut == null && job == 0 && gone > 0) { RoundOver("the first of them has been sent home"); return; }      // (the other would have stood there with nobody to call him back)
			if (lastOut == null && job == 0) { roundOn = false; roundNext = now + 70; return; }      // (the one asked can not go after all)
			if (gone == 0 && job == 0 && roundWant <= 0) { RoundOver("they are done"); return; }
			if (!Fighting()) { RoundOver("nothing is left"); return; }
			if ((you.pos.xy - roundYou).Length() > SQ_LEFT) { RoundOver("you have gone on"); return; }
			if ((mid - roundMid).Length() > 320.0) { RoundOver("they have gone somewhere else"); return; }
			if (you.health < 35 && r.BnBand() >= 2) { RoundOver("you are badly hurt"); return; }
			if (all && gone > 0 && now > roundTic + SQ_ROUND_FOR) { RoundOver("long enough"); return; }
			if (!all) roundTic = now;
			return;
		}
		if (now < roundNext || now % 9 != 0 || job != 0 || holdOn || r.sgRet != 0 || r.youDown || field == null) return;
		if (nFoes < 2 && !tough) return;
		if (away < SQ_ROUND_LO || away > SQ_ROUND_HI || lately > 180.0 || r.bnBehind > 0.25 || r.BnCover()) return;
		int fit = 0;
		for (int i = 0; i < men.Size(); i++) if (men[i].SqFree()) fit++;
		bool alone = men.Size() == 1;
		if (fit == 0 || r.BnBand() > (alone ? 1 : 2) || you.health < (alone ? 60 : 35)) return;
		if (!alone && fit < 2) return;                          // (one of them stays with you)
		RSQCO_Marine m = Spare(r, you);
		if (m == null) return;
		roundOn = true; roundTic = now; lastOut = null; sideOut = 0;
		roundYou = you.pos.xy; roundMid = mid;
		roundWant = fit >= 3 && nFoes >= 4 && r.BnBand() <= 1 ? 2 : 1;
		tsFlankTried = false; tsByGate = false; tsOpened = false; tsGate = -1;
		if (TsRoom(you) && TsFlankAsk(m, you, true)) return;      // (they are in one room, and it has another gate: tacsquad.zs)
		// his own side of the fight first
		if (!Send(m, RSQCO_Marine.SQ_GO, 0)) { roundOn = false; roundNext = now + 70; }
	}
	// who goes: never the last man with you; the one farthest off the line from you to them, and not a hurt one
	private RSQCO_Marine Spare(RSQCO_Marine r, PlayerPawn you)
	{
		RSQCO_Marine best = null;
		double top = -100000.0;
		int fit = 0;
		for (int i = 0; i < men.Size(); i++) if (men[i].SqFree()) fit++;
		if (men.Size() > 1 && fit < 2) return null;
		for (int i = 0; i < men.Size(); i++)
		{
			let m = men[i];
			if (!m.SqFree() || TsKeeps(m) || (m.foe != null && m.Distance2D(m.foe) < 160.0)) continue;      // (TsKeeps: he is on his cover and shot at. tacsquad.zs)
			if (m.health < 40) continue;
			double w = Apart(m.pos.xy, you.pos.xy) + m.health * 0.3 - (m.mate == 0 && men.Size() > 1 ? 25.0 : 0.0);      // (Rip rather stays)
			if (w > top) { top = w; best = m; }
		}
		return best;
	}
	private void RoundOver(String why)
	{
		roundOn = false; roundWant = 0;
		if (job != 0 && jobFor == null) job = 0;
		roundNext = level.maptime + (men.Size() == 1 ? 3 : 2) * h.marine.SQ_EVERY / 2;
		for (int i = 0; i < men.Size(); i++) if (men[i].sqRole == RSQCO_Marine.SQ_GO || men[i].sqRole == RSQCO_Marine.SQ_SIDE) men[i].SqLeave(why, true);
		nCalledOff++;
		Say("going round is over: " .. why);
	}

	// ------------------------------------------------------------------------------------------------ 2: one moves, the others shoot
	// (place.zs WsChoose) may he change his place now? far: how far it is
	bool MayStep(RSQCO_Marine m, double far)
	{
		if (!live || men.Size() < 2 || far < 64.0) return true;
		int now = level.maptime;
		if (mover != null && (mover.isDown || mover.wsThere || !mover.wsHas || now > moverTic + 70)) mover = null;
		if (mover == m) return true;
		if (mover == null)
		{
			// another has been waiting, and is farther back: he goes first
			if (waiting != null && waiting != m && now < waitTic + 27 && Fighting() && waiting.Distance2D(m.leader) > m.Distance2D(m.leader) + 16.0) return false;
			mover = m; moverTic = now; nStep++;
			if (waiting == m) waiting = null;
			return true;
		}
		if (waiting == null || now > waitTic + 27) nHeldBack++;
		if (waiting == null || now > waitTic + 27 || waiting == m) { waiting = m; waitTic = now; }
		return false;
	}
	bool Moving(RSQCO_Marine but)
	{
		if (mover != null && mover != but && mover.wsHas && !mover.wsThere && level.maptime < moverTic + 70) return true;
		return runner != null && runner != but;
	}

	// a retreat: Rip called it and is behind you (signals.zs). The others leapfrog: one runs past you, turns and shoots; then the next
	private void Back(RSQCO_Marine r, PlayerPawn you)
	{
		bool on = r.RetreatOn();
		if (!on)
		{
			if (runner != null) runner = null;
			for (int i = 1; i < men.Size(); i++) if (men[i].sqRole == RSQCO_Marine.SQ_RUN || men[i].sqRole == RSQCO_Marine.SQ_REAR) men[i].SqLeave("the retreat is over", false);
			return;
		}
		if (r.sqRole != 0) r.SqLeave("a retreat", false);
		if (men.Size() < 2 || r.sgRet < RSQCO_Marine.SG_HOLD || r.sgLong.Size() < 2) return;
		double yours = r.sgLong[clamp(r.sgPi, 0, r.sgLong.Size() - 1)], whole = r.SgWhole();
		for (int i = 1; i < men.Size(); i++)
		{
			let m = men[i];
			if (m.sqRole == 0 && m.SqFit()) { m.SqTake(RSQCO_Marine.SQ_REAR, null, m.pos.xy, 0); m.sqAlong = 0; }
		}
		if (runner != null && (runner.sqRole != RSQCO_Marine.SQ_RUN || runner.isDown)) runner = null;
		if (runner != null || r.sgRet == RSQCO_Marine.SG_HOLD) return;
		// whose turn: the one nearest to them, if you have come level with him
		RSQCO_Marine m = null;
		for (int i = 1; i < men.Size(); i++)
		{
			if (men[i].sqRole != RSQCO_Marine.SQ_REAR || men[i].sqAlong > yours + 24.0) continue;
			if (m == null || men[i].sqAlong < m.sqAlong) m = men[i];
		}
		if (m == null || whole - m.sqAlong < 64.0) return;
		m.sqAlong = min(yours + 192.0, whole);
		TsBackSpot(m, r);                                       // (from cover to cover: tacsquad.zs)
		m.sqRole = RSQCO_Marine.SQ_RUN; m.sqTic = level.maptime; m.sqStuck = 0;
		runner = m; nLeg++;
		Say(String.Format("marine %d falls back to %.0f of %.0f; you are at %.0f", m.mate, m.sqAlong, whole, yours));
	}

	// ------------------------------------------------------------------------------------------------ 3: one loads at a time, and the big one
	RSQCO_Marine Loading(RSQCO_Marine but)
	{
		for (int i = 0; i < men.Size(); i++) if (men[i] != but && !men[i].isDown && men[i].loadUntil > level.maptime) return men[i];
		return null;
	}
	private void Loads(RSQCO_Marine r, PlayerPawn you)
	{
		if (r.YouReload() || Loading(null) != null) return;
		// a man with an empty gun put away comes before anybody who is only half empty (launch squad2: one of them topped up his two shots of a BFG
		// over and over, and the man with the empty shotgun never had his turn)
		for (int i = 0; i < men.Size(); i++) if (men[i].SqOwed()) { men[i].chooseTic = level.maptime; return; }
		RSQCO_Marine m = null;
		double least = 1.0;
		for (int i = 0; i < men.Size(); i++)
		{
			double left = men[i].SqLow();
			if (left < least) { least = left; m = men[i]; }
		}
		if (m == null) return;
		m.LoadNow(m.Gun());
		nTopUp++;
		Say(String.Format("marine %d loads while nobody else does, %.0f%% left", m.mate, least * 100.0));
	}
	private void BigOne(RSQCO_Marine r, PlayerPawn you)
	{
		if (men.Size() < 2) { big = null; return; }
		if (big != null && r.Hostile(big) && foes.Find(big) != foes.Size()) return;
		Actor was = big;
		big = null;
		double top = 0;
		for (int i = 0; i < foes.Size(); i++)
		{
			let mo = foes[i];
			if (mo == null || mo.SpawnHealth() < 300) continue;
			double w = r.BnFirst(mo) + 20.0 * r.BnClaimOf(mo) + 10.0 * clamp(1.0 - mo.Distance2D(you) / 1000.0, 0.0, 1.0);
			if (w > top) { top = w; big = mo; }
		}
		if (big != null && big != was) { nBig++; Say(String.Format("everybody on the %s", big.GetClassName())); }
	}

	// ------------------------------------------------------------------------------------------------ 4: a door
	private void Door(RSQCO_Marine r, PlayerPawn you)
	{
		int now = level.maptime;
		bool calm = !Fighting() && !r.youDown && r.sgRet == 0;
		if (doorOn)
		{
			wanted = max(wanted, now + 35);
			double side = (you.pos.xy - doorP) dot doorN;
			if (side < -12.0)
			{
				doorPast = now;
				DoorOver("you are through");
				for (int i = 0; i < men.Size(); i++) if (men[i].sqRole == 0) men[i].SqThrough(doorP, Yaw(-doorN));
				return;
			}
			if (!calm) { doorPast = now; DoorOver("a fight"); return; }
			if ((you.pos.xy - doorYou).Length() > 72.0 && side > 56.0) { DoorOver("you went away from it"); return; }
			if (now > doorTic + SQ_DOOR_FOR) { DoorOver("long enough"); return; }
			int there = 0, all = 0;
			for (int i = 0; i < men.Size(); i++) if (men[i].sqRole == RSQCO_Marine.SQ_DOOR || men[i].sqRole == RSQCO_Marine.SQ_GATE) { all++; if (men[i].sqThere) there++; }
			if (all == 0) { DoorOver("they have other things to see to"); return; }
			if (!doorSaid && there == all)
			{
				doorSaid = true; nStack++;
				for (int i = 0; i < men.Size(); i++) if (men[i].sqRole == RSQCO_Marine.SQ_DOOR) { if (men[i].body != null) men[i].SgNod(); break; }
				Say(String.Format("%d at the door, a nod", there));
			}
			return;
		}
		doorStill = calm && pace < 1.0 ? doorStill + 1 : 0;
		if (doorStill < 14 || (doorStill - 14) % 12 != 0 || now < doorTic + 70) return;
		if (!DoorAhead(r, you)) return;
		if (tsWatchOn) TsWatchOver("you want this door");
		doorTic = now; doorSaid = false; doorYou = you.pos.xy;
		// two sides, and the third man behind you
		int put = 0;
		int hisSide = 0;
		Vector2 q = (-doorN.y, doorN.x);
		for (int i = 0; i < men.Size() && i < 3; i++)
		{
			let m = men[i];
			if (!m.SqFree() || m.foe != null || m.Distance2D(you) > 400.0) continue;
			bool ok = false;
			if (put < 2)
			{
				int s = hisSide != 0 ? -hisSide : ((m.pos.xy - doorP) dot q) >= 0 ? 1 : -1;
				ok = DoorSpot(m, you, q * s);
				if (!ok && hisSide == 0) { s = -s; ok = DoorSpot(m, you, q * s); }
				if (ok) hisSide = s;
			}
			if (!ok && men.Size() > 2 && i == 2)
			{
				Vector2 p = you.pos.xy + doorN * 80.0;
				if (m.WsWay(you.pos.xy, you.floorz, p) && m.WsRoom(p) && m.WsWay(m.pos.xy, m.pos.z, p)) { m.SqTake(RSQCO_Marine.SQ_DOOR, null, p, Yaw(doorN)); ok = true; }
			}
			if (ok) put++;
		}
		doorOn = put > 0;
		if (doorOn) Say(String.Format("a door, %.0f wide: %d of them take it", doorHalf * 2.0, put));
		if (doorOn) TsDoorGate(you);                            // (three ways in or more: one of three to another. tacsquad.zs)
	}
	private bool DoorSpot(RSQCO_Marine m, PlayerPawn you, Vector2 q)
	{
		static const double FARS[] = { 34.0, 52.0, 76.0 };
		for (int k = 0; k < 3; k++)
		{
			Vector2 p = doorP + doorN * FARS[k] + q * (doorHalf + (k < 2 ? 30.0 : 8.0));
			if ((p - you.pos.xy).Length() < 40.0 || !m.WsRoom(p) || !m.WsWay(you.pos.xy, you.floorz, p) || !m.WsWay(m.pos.xy, m.pos.z, p) || !m.WsFits(p)) continue;
			m.SqTake(RSQCO_Marine.SQ_DOOR, null, p, Yaw(doorP - doorN * 48.0 - p));
			return true;
		}
		// no room beside it (a corridor's end): at your shoulder
		Vector2 b = you.pos.xy + doorN * 40.0 + q * 30.0;
		if (m.WsRoom(b) && m.WsWay(you.pos.xy, you.floorz, b) && m.WsWay(m.pos.xy, m.pos.z, b) && m.WsFits(b)) { m.SqTake(RSQCO_Marine.SQ_DOOR, null, b, Yaw(doorP - b)); return true; }
		return false;
	}
	// a shut door you look at, or an opening before you, with room this side of it
	private bool DoorAhead(RSQCO_Marine r, PlayerPawn you)
	{
		Vector2 u = (cos(you.angle), sin(you.angle));
		FLineTraceData tr;
		if (you.LineTrace(you.angle, SQ_DOOR_AT, 0, TRF_THRUACTORS, 40.0, 0, 0, tr) && tr.HitType == TRACE_HitWall && tr.HitLine != null)
		{
			Line l = tr.HitLine;
			if (RSQCO_Lines.Family(l) != RSQCO_Lines.FAM_DOOR) return false;
			int lock = RSQCO_Lines.Lock(l);
			if (lock > 0 && !you.CheckKeys(lock, false, true)) return false;
			double len = l.delta.Length();
			if (len < 40.0 || len > 260.0) return false;
			doorP = l.v1.p + l.delta * 0.5; doorHalf = len * 0.5;
			doorN = (l.delta.y, -l.delta.x) / len;
			if (((you.pos.xy - doorP) dot doorN) < 0) doorN = -doorN;
			return true;
		}
		// an opening: narrow there, wide here
		double here = r.WsOpen(you.pos.xy, you.floorz, you.angle + 90.0, 128.0) + r.WsOpen(you.pos.xy, you.floorz, you.angle - 90.0, 128.0);
		if (here < 176.0) return false;
		for (double far = 40.0; far <= 104.0; far += 16.0)
		{
			Vector2 p = you.pos.xy + u * far;
			if (!r.WsWay(you.pos.xy, you.floorz, p)) return false;
			double z = RSQCO_Marine.FloorAt(p);
			double a = r.WsOpen(p, z, you.angle + 90.0, 96.0), b = r.WsOpen(p, z, you.angle - 90.0, 96.0);
			if (a + b > 128.0 || a + b < 40.0) continue;
			doorP = p + (-u.y, u.x) * ((a - b) * 0.5); doorHalf = (a + b) * 0.5 + 4.0; doorN = -u;
			return true;
		}
		return false;
	}
	private void DoorOver(String why)
	{
		doorOn = false; doorStill = 0; doorTic = level.maptime;
		if (job == 5) job = 0;
		for (int i = 0; i < men.Size(); i++) if (men[i].sqRole == RSQCO_Marine.SQ_DOOR || men[i].sqRole == RSQCO_Marine.SQ_GATE) men[i].SqLeave(why, false);
		Say("the door is done: " .. why);
	}
	// (place.zs WsDoorGo) they stood ready at it: no half a second's wait
	bool Ready() { return live && doorPast > 0 && level.maptime < doorPast + 70; }

	// ------------------------------------------------------------------------------------------------ 5: a man down
	const SQ_YOURS = 175;           // tics a man at your feet is left to you. THIS LANE'S
	private void ManDown(RSQCO_Marine r, PlayerPawn you)
	{
		int now = level.maptime;
		if (fallen != null && (!fallen.isDown || fallen.downLate)) { FallenOver("he is up, or it is too late"); }
		if (helper != null && helper.sqRole != RSQCO_Marine.SQ_HELP && !(job != 0 && jobMan == helper)) helper = null;
		// (the man who was DOWN has been sent home: nobody stands over the place any more)
		if (fallen == null) for (int i = 0; i < men.Size(); i++) if (men[i].sqRole == RSQCO_Marine.SQ_GUARD) men[i].SqLeave("he is gone", false);
		if (men.Size() < 2 || r.youDown) return;
		fallen = null;
		for (int i = 0; i < men.Size(); i++) if (men[i].isDown && !men[i].downDuel && !men[i].downLate) { fallen = men[i]; break; }
		if (fallen == null) return;
		wanted = max(wanted, now + 70);
		if (helper != null || job != 0 || now < fallen.downTic + SQ_HELP_AT || now % 9 != 2 || field == null || r.RetreatOn()) return;
		// (he lies at your feet: yours to do. But if you do not, they come: they had stood by for all of his twenty seconds. The game of 2026-12-29, 08:57)
		if (fallen.Distance2D(you) < 72.0 && now < fallen.downTic + SQ_YOURS) return;
		RSQCO_Marine best = null;
		double least = SQ_HELP_FAR;
		for (int i = 0; i < men.Size(); i++)
		{
			let m = men[i];
			if (m == fallen || !m.SqFit() || m.sqRole == RSQCO_Marine.SQ_RUN || m.health < 25) continue;
			if (m.foe != null && m.Distance2D(m.foe) < 128.0) continue;
			if (m.mate == 0 && r.BnCover()) continue;           // (you need him: the next one goes. It was nobody then)
			double far = m.Distance2D(fallen);
			if (far < least) { least = far; best = m; }
		}
		if (best == null) return;
		if (best.sqRole != 0) best.SqLeave("a man is down", false);
		if (!Send(best, RSQCO_Marine.SQ_HELP, 0, fallen)) return;
		helper = best;
		// another stands over him
		for (int i = 0; i < men.Size(); i++)
		{
			let m = men[i];
			if (m == fallen || m == helper || !m.SqFree() || nFoes == 0) continue;
			Vector2 u = (mid - fallen.pos.xy);
			if (u.Length() < 1.0) break;
			u = u.Unit();
			Vector2 p = fallen.pos.xy + u * 60.0;
			if (field.Straight(m.pos.xy, p) && (p - you.pos.xy).Length() < 480.0) m.SqTake(RSQCO_Marine.SQ_GUARD, null, p, Yaw(u));
			break;
		}
		Say(String.Format("marine %d goes to marine %d", helper.mate, fallen.mate));
	}
	private void FallenOver(String why)
	{
		for (int i = 0; i < men.Size(); i++) if (men[i].sqRole == RSQCO_Marine.SQ_HELP || men[i].sqRole == RSQCO_Marine.SQ_GUARD) men[i].SqLeave(why, true);
		if (job != 0 && jobFor != null) job = 0;
		helper = null; fallen = null;
	}

	// ------------------------------------------------------------------------------------------------ 6: you go round
	private void Yours(RSQCO_Marine r, PlayerPawn you)
	{
		int now = level.maptime;
		if (holdOn)
		{
			double most = 0; int n = 0;
			bool sees = false, lost = false;
			for (int i = 0; i < men.Size(); i++)
			{
				if (men[i].sqRole != RSQCO_Marine.SQ_HOLD) continue;
				n++;
				most = max(most, abs(Actor.DeltaAngle(Yaw(men[i].pos.xy - holdMid), Yaw(you.pos.xy - holdMid))));
				if (men[i].Distance2D(you) > 640.0 && !men[i].CheckSight(you)) lost = true;
				if (men[i].Distance2D(you) > 960.0) holdLost = 1000;
				if (men[i].foeSeen > now - 35 && men[i].foe != null) sees = true;
			}
			if (most > 50.0 && !holdMade) { holdMade = true; nYours++; Say(String.Format("you are %.0f degrees round: they hold the front", most)); }
			if (n == 0) { HoldOver("nobody is left on it"); return; }
			if ((mid - holdMid).Length() > 320.0) { HoldOver("they have gone somewhere else"); return; }
			holdLost = lost ? holdLost + 1 : min(holdLost, 999);
			if (holdLost > 70) { HoldOver("you are far off and out of their sight"); return; }
			if (!sees || !Fighting()) { HoldOver("nothing left to hold"); return; }
			if (you.health < 35 || r.BnCover()) { HoldOver("you need them"); return; }
			if (away > 1000.0 || (you.pos.xy - holdYou).Length() > 800.0) { HoldOver("you have left"); return; }
			if (now > holdTic + 105 && most < 35.0) { HoldOver("you did not go round"); return; }
			if (now > holdTic + 560) { HoldOver("long enough"); return; }
			return;
		}
		quiet = pace < 1.5 ? quiet + 1 : 0;
		if (quiet > 18 || !Fighting() || (you.pos.xy - anchor).Length() > 420.0) { anchor = you.pos.xy; return; }
		// (launch squad3, MAP13: you ran past them, and the three of them stopped to hold a front 22 times in a minute. So: only out of a fight you have stood in, from
		// beside a man who sees you, the two of you on one side of them; and not again for a while)
		if (now < holdNext || now < fightSince + 70) return;
		if (nFoes == 0 || r.sgRet != 0 || r.youDown || r.BnBand() >= 3 || r.BnCover() || away < 128.0 || away > 850.0) return;
		Vector2 ax = mid - anchor, d = you.pos.xy - anchor;
		if (ax.Length() < 1.0) return;
		ax = ax.Unit();
		double along = d dot ax, aside = abs(d.x * ax.y - d.y * ax.x);
		if (aside < 112.0 || aside < abs(along) * 1.2) return;
		int n = 0;
		for (int i = 0; i < men.Size(); i++)
		{
			let m = men[i];
			if (!m.SqFree() || TsKeeps(m) || m.foe == null || m.foeSeen < now - 9 || m.Distance2D(m.foe) > 900.0) continue;
			if (m.Distance2D(you) > 420.0 || Apart(m.pos.xy, you.pos.xy) > 60.0 || !m.CheckSight(you)) continue;
			m.SqTake(RSQCO_Marine.SQ_HOLD, null, m.pos.xy, 0);
			n++;
		}
		anchor = you.pos.xy;
		if (n == 0) return;
		holdOn = true; holdMade = false; holdTic = now; holdYou = you.pos.xy; holdMid = mid; holdLost = 0;
		Say(String.Format("you go to one side: %d of them hold the front", n));
	}
	private void HoldOver(String why)
	{
		holdOn = false;
		anchor = h.marine != null && h.marine.leader != null ? h.marine.leader.pos.xy : anchor;
		for (int i = 0; i < men.Size(); i++) if (men[i].sqRole == RSQCO_Marine.SQ_HOLD) men[i].SqLeave(why, false);
		roundNext = max(roundNext, level.maptime + 105);
		holdNext = level.maptime + (holdMade ? 210 : 350);
		Say("holding the front is over: " .. why);
	}
	// is anybody round their side just now: then whoever is with you is the front
	bool Around() { return roundOn && lastOut != null; }

	void Counts()
	{
		Console.Printf("RSQCO SQUAD counts: round %d arrived %d over %d; steps %d held back %d legs %d; loads %d sidearm %d big %d; doors %d; helped %d; your flank %d",
			nRound, nArrived, nCalledOff, nStep, nHeldBack, nLeg, nTopUp, nDrawn, nBig, nStack, nHelped, nYours);
		TsCounts();
	}
}

extend class RSQCO_Handler
{
	transient RSQCO_Squad squad;
	transient bool lsReal;          // ...and what is fought in there is no lesson but a fight as on any map (lessons.zs "real", hall.zs InHall)
	transient int lsSquad;          // the hall's room SQUAD TACTICS wants so many of them, 0 as the setting says (lessons.zs)
	// once a tic (WorldTick)
	void SquadTick(PlayerPawn you)
	{
		if (marine == null) { if (sides != null) sides.EndAll("he is gone"); if (squad != null) { squad.Gone(); squad = null; } return; }
		Elbow();                                                        // (mates.zs)
		if (squad == null) { squad = new("RSQCO_Squad"); squad.h = self; squad.anchor = you.pos.xy; squad.moved = you.pos.xy; }
		TacTick(you);                                                   // (tacmind.zs: what they know of the level, while it is wanted)
		// (some of them are against you: each side has a plan of its own, and this one waits. sides.zs)
		if (sides != null && sides.on)
		{
			if (squad.live) { squad.live = false; squad.Off("they are against one another"); }
			squad.Roll();
			sides.Tick(self, you);
			return;
		}
		squad.Tick(you);
	}
}

// ---- what each man does with his part of it
extend class RSQCO_Marine
{
	const SQ_GO = 1;                // on his way round their side
	const SQ_SIDE = 2;              // he is there
	const SQ_HOME = 3;              // back, the way he came
	const SQ_HOLD = 4;              // the front, while you go round
	const SQ_DOOR = 5;
	const SQ_HELP = 6;              // to a man who is DOWN, and on him
	const SQ_GUARD = 7;             // over him
	const SQ_RUN = 8;               // a retreat: past you
	const SQ_REAR = 9;              // ...and there he stands and shoots
	const SQ_GATE = 10;             // a door of yours: he is at another way into that room (tacsquad.zs)
	const SQ_WATCH = 11;            // a monster was lost: his gun is on a way out of that room (tacsquad.zs)
	const SQ_PACE = 9.0;
	const SQ_ON = 44.0;             // this near a man who is down he has hold of him
	const SQ_LIFT = 105;            // tics to get him up
	const SQ_DRY = 140;             // an empty gun is owed its magazine this long
	const SQ_MAG = 6;               // a gun of fewer shots is loaded when it is empty, not before

	int sqRole, sqTic;
	transient RSQCO_Squad sqOf;     // whose plan it is (another after a load: he starts again)
	transient RSQCO_Field sqOn;
	Array<int> sqWay;
	int sqI, sqTo2, sqTight, sqStuck;
	Vector2 sqTo;
	double sqFace;
	bool sqThere;
	double sqAlong;                 // a retreat: how far along it he stands, or runs to
	int sqKneel;                    // tics he has been getting a man up
	int sqArm; double sqArmAt;      // his arm is out, showing the way, till this tic of the film
	RSQCO_Gun sqDry; int sqDryTic;  // left empty when he drew his sidearm, and when
	int sqSide;
	Vector2 sqDir; double sqFast;

	private RSQCO_Squad SqPlan()
	{
		if (sdOf != null) return sdOf.PlanOf(self);             // (his side's: sides.zs)
		return hand != null && hand.squad != null && hand.squad.live ? hand.squad : null;
	}

	// he can be given a part at all; and he has none now
	bool SqFit()
	{
		return leader != null && !isDown && !staying && !sent && !heDown && !heOn && !NotYours() && !hunting && !holdFire && !shoOn && !psOn && !svOn && !Lounging() && !OnRest()
			&& hookPhase == 0 && hkkPhase == 0 && (mwWhy == MW_ROUND || mwWhy == MW_COVER || (mantleTics <= 0 && shoveTics <= 0)) && lsCue == "";      // (his way round may have a ledge in it: mapway.zs)
	}
	bool SqFree() { return sqRole == 0 && OnFloor() && SqFit() && !(mate == 0 && sgRet != 0); }

	// (squad.zs Tick) every tic, before the plan
	void SqUpkeep()
	{
		if (sqArm > 0)
		{
			// (the retreat's sign again, signals.zs: the wind-up of his filmed throw, stopped with the hand out)
			if (body == null || !body.ArmIn("throw")) sqArm = 0;
			else
			{
				if (body.ShotAt() >= sqArmAt) body.shotRate = 0;
				sqArm--;
				if (sqArm == 0) body.shotOn = false;
			}
		}
		if (sqRole == 0) return;
		if (!SqFit()) { SqLeave("he can not", false); return; }
	}
	// his arm out that way: to his left, or behind him, whichever turns him least off them
	void SqPoint(double yaw)
	{
		if (body == null || body.shotOn || sqArm > 0 || !body.captured) return;
		double front = foe != null ? AngleTo(foe) : angle;
		bool left = DeltaAngle(front, yaw) > 0;
		if (!body.DoArm("throw", left ? yaw - 90.0 : yaw + 180.0, 1.2)) return;
		sqArm = 40; sqArmAt = left ? 14.0 : SG_SWEEP_TO;
	}

	void SqTake(int what, RSQCO_Field f, Vector2 to, double face)
	{
		TsDrop("he has another part");
		sqRole = what; sqTic = level.maptime;
		sqOn = f; sqTo = to; sqFace = face;
		sqI = 0; sqTo2 = 0; sqStuck = 0; sqTight = 0; sqKneel = 0; sqThere = false;
		if (f == null) sqWay.Clear(); else f.Mark(sqWay, 1);
		wsHas = false; wsStage = 0; wsEase = false; wsDoor = false;
	}
	// done with it. home: he goes back the way he came, else he is what he always was from here on
	void SqLeave(String why, bool home)
	{
		int was = sqRole;
		if (mwWhy == MW_ROUND) MwDrop();                        // (mapway.zs)
		tsBackOn = false; tsSideOn = false; tsSideDone = false;
		TsFree();                                               // (what he had claimed: tacsquad.zs)
		if (sqOn != null) sqOn.Mark(sqWay, -1);
		Say(String.Format("SQUAD his part %d is over: %s", was, why));
		sqKneel = 0;
		if (home && sqOn != null && sqWay.Size() > 3 && sqI > 2 && !isDown && leader != null && !(CheckSight(leader) && WsWay(pos.xy, pos.z, leader.pos.xy)))
		{
			Array<int> rev;
			for (int i = min(sqI, sqWay.Size() - 1); i >= 0; i--) rev.Push(sqWay[i]);
			let f = sqOn;
			Vector2 to = f.At(rev[rev.Size() - 1]);
			sqWay.Copy(rev);
			SqTake(SQ_HOME, f, to, 0);
			return;
		}
		sqRole = 0; sqOn = null; sqWay.Clear();
		wsHas = false; wsStage = 0;
		if (!isDown && hand != null && leader != null && was != SQ_DOOR) HallTrail();      // (your trail, at the newest crumb he can walk straight to)
	}

	// ---- what the other files ask
	// (brain.zs BnSlack) his full rate: somebody is moving, or he is the front
	bool SqHot()
	{
		let p = SqPlan();
		if (p == null) return false;
		return sqRole == SQ_HOLD || sqRole == SQ_GUARD || sqRole == SQ_REAR || sqRole == SQ_SIDE || (sqRole == 0 && p.Around()) || p.Moving(self);
	}
	// (marine.zs Shoot) does what he hits turn on him? As ever one in three; the front man's all do, the man going round none
	bool SqTurns(Actor v)
	{
		bool one = random[RSQCO_Shot](0, 2) == 0;
		let p = SqPlan();
		if (p == null) return one;
		if (sqRole == SQ_HOLD || sqRole == SQ_GUARD || (sqRole == 0 && p.Around())) return true;
		if (sqRole == SQ_GO || sqRole == SQ_SIDE) return v.target == null;
		return one;
	}
	// (marine.zs Fight) he holds his fire on the way: they are not to look round. Not when one is on him
	bool SqQuiet()
	{
		if (TsHides()) return true;                             // (behind his cover: tacsquad.zs)
		if (sqRole == SQ_SIDE) { let p = SqPlan(); if (p == null || !p.TsHold()) return false; }      // (there, and waiting for the other one: they open up together)
		else if (sqRole != SQ_GO) return false;
		if (foe == null) return false;
		return foe.target != self && Distance2D(foe) > 192.0;
	}
	bool SqGunDown() { return (sqRole == SQ_GO && SqQuiet()) || sqRole == SQ_RUN || (sqRole == SQ_HELP && sqKneel > 0); }
	// (marine.zs Wear) his gun is up on a door with nothing behind it yet
	// (or on a way out of a room: that, and not the last place he saw it)
	bool SqAims() { return sqThere && ((sqRole == SQ_DOOR && foe == null) || ((sqRole == SQ_GATE || sqRole == SQ_WATCH) && (foe == null || foeSeen < level.maptime - 9))); }
	bool SqOnMan() { return sqRole == SQ_HELP && sqKneel > 0; }
	// (brain.zs BnWorth) everybody's
	bool SqBig(Actor mo)
	{
		let p = SqPlan();
		if (p == null || p.big == null || p.big != mo) return false;
		return !(mo.bBoss && mate == 0 && BnClaimOf(mo) >= 0.3);           // (you are on it: Rip keeps the small ones off you)
	}
	// (place.zs WsChoose)
	bool SqMayStep(double far) { let p = SqPlan(); return p == null || p.MayStep(self, far); }
	// (place.zs WsWalk) ...and on his way there, when you have changed yours and all of them have to: by turns, those who wait shoot. Not when you need him now
	bool SqMayGo(double far) { return wsCovered || wsUnseen > 9 || bnBehind > 0.5 || BnBand() >= 3 || SqMayStep(far); }
	// (place.zs) a door: Rip takes the side you do not turn to, marine 1 the same side and deeper, marine 2 the near corner of yours
	void SqThrough(Vector2 p, double yaw)
	{
		wsDoor = true; wsDoorP = p; wsDoorA = yaw; wsDoorTic = level.maptime; wsDoorSide = 0;
		wsDP = leader.pos.xy; wsDPSet = true; wsThinSet = false;
	}
	bool SqReady() { let p = SqPlan(); return p != null && p.Ready(); }

	// (squad.zs Loads) how empty he is, 1 when he is not to load now
	double SqLow()
	{
		if (isDown || body == null || leader == null || holdFire || NotYours() || sqRole == SQ_GO || sqRole == SQ_HELP || sqRole == SQ_RUN) return 1.0;
		let g = Gun();
		if (g == null || g.mag < SQ_MAG || roundsOf != g || level.maptime < loadUntil || rounds <= 0) return 1.0;
		double left = double(rounds) / max(g.mag + fitMore, 1);
		if (foe == null && level.maptime > lastFoeTic + 70) return left < 0.75 ? left : 1.0;      // (it is calm)
		if (left > 0.5 || (foe != null && Distance2D(foe) < 200.0) || BnCover()) return 1.0;
		// in a fight only while somebody else is shooting: another of them, or you
		let p = SqPlan();
		if (p == null) return 1.0;
		for (int i = 0; i < p.men.Size(); i++) if (p.men[i] != self && !p.men[i].isDown && p.men[i].foe != null) return left;
		return level.maptime < lastHisHurt + 70 ? left : 1.0;
	}
	// a new magazine, now (marine.zs Shoot had this in it)
	void LoadNow(RSQCO_Gun g)
	{
		int now = level.maptime;
		GxLoads();                                              // (what is in it now: sharpguns.zs)
		rounds = g.mag + fitMore;
		loadUntil = now + g.reload;
		nextShot = loadUntil;
		nReload++;
		if (body != null) body.Reloading(g.reload);
		if (g.sndReload != "") A_StartSound(g.sndReload, CHAN_WEAPON);
		Say(String.Format("RELOAD %s %d tics", g.title, g.reload));
	}
	bool SqOwed() { return sqDry != null && !isDown && level.maptime < sqDryTic + SQ_DRY; }
	// (marine.zs Shoot) dry, and another is loading, or you are: his sidearm till that one is done
	bool SqDraws(RSQCO_Gun g)
	{
		let p = SqPlan();
		if (p == null || !Kitted() || held != g || foe == null) return false;
		let sd = Sidearm();
		if (sd == null || sd == g || level.maptime < sqDryTic + SQ_DRY) return false;      // (once: then he loads, whoever else does)
		let m = p.Loading(self);
		if (m == null && (sdOf != null || !YouReload())) return false;      // (against you, your loading is no reason)
		sqDry = g; sqDryTic = level.maptime; held = sd;
		chooseTic = level.maptime + (m != null ? max(m.loadUntil - level.maptime, 18) : 35);
		nextShot = level.maptime + 14;
		p.nDrawn++;
		Say(String.Format("SQUAD dry while another loads: his %s", sd.title));
		return true;
	}

	// ------------------------------------------------------------------------------------------------ going there
	// one step of his way. False: he is at the end of it
	private bool SqWalk(double pace)
	{
		int now = level.maptime;
		int n = sqWay.Size();
		Vector2 to = sqTo;
		if (sqOn != null && sqI < n)
		{
			for (int g = 0; g < 8 && sqI < n; g++) { if ((sqOn.At(sqWay[sqI]) - pos.xy).Length() < 18.0) sqI++; else break; }
			if (sqI < n)
			{
				// as far along it as it is straight, looked at every fourth tic; square by square after he has been caught on something
				if (sqTo2 < sqI || ((now + born) & 3) == 0)
				{
					sqTo2 = sqI;
					if (now > sqTight) for (int k = min(sqI + 5, n - 1); k > sqI; k--) if (sqOn.Straight(pos.xy, sqOn.At(sqWay[k]))) { sqTo2 = k; break; }
				}
				sqTo2 = min(sqTo2, n - 1);
				to = sqOn.At(sqWay[sqTo2]);
				if ((to - pos.xy).Length() < 18.0) { sqI = sqTo2 + 1; if (sqI >= n) to = sqTo; }
			}
		}
		Vector2 d = to - pos.xy;
		double left = d.Length();
		if (left < 12.0 && (sqOn == null || sqI >= n)) return false;
		sqDir = d / max(left, 0.1);
		sqFast = min(pace, max(left, 2.0));
		// caught on something
		if ((pos.xy - lastPos.xy).Length() < 0.7 && now > sqTic + 24) sqStuck++; else if (sqStuck > 0) sqStuck--;
		if (sqStuck == 8 && sqOn != null)
		{
			sqTight = now + 35;
			double least = 100000.0;
			for (int i = 0; i < n; i++) { double f = (sqOn.At(sqWay[i]) - pos.xy).Length(); if (f <= least) { least = f; sqI = i; } }
		}
		return true;
	}
	// a retreat: along the way Rip has laid out (signals.zs)
	private bool SqBackWalk(RSQCO_Marine r)
	{
		int n = r.sgLong.Size();
		if (n < 2) return false;
		int hi = 0;
		double off = 1000000.0;
		for (int i = 0; i < n; i++) { double f = r.SgAway(i, pos.xy); if (f < off) { off = f; hi = i; } }
		Vector3 g = off > 72.0 ? r.SgPlace(r.sgLong[hi]) : r.SgPlace(r.sgLong[hi] + clamp(sqAlong - r.sgLong[hi], -56.0, 56.0));
		Vector3 post2 = r.SgPlace(sqAlong);
		if ((post2.xy - pos.xy).Length() < 24.0) return false;
		Vector2 d = g.xy - pos.xy;
		double left = d.Length();
		if (left < 2.0) return false;
		sqDir = d / left; sqFast = min(clamp(hand.fast * 1.15, 12.0, 20.0), left);
		if ((pos.xy - lastPos.xy).Length() < 0.7 && level.maptime > sqTic + 12) sqStuck++; else sqStuck = 0;
		return true;
	}
	// at his place: a step to one side and the other, out of your line
	private void SqRoam(double wide)
	{
		if (foe == null || foeSeen != level.maptime || (KxPlants() && !InYourFire(pos.xy))) return;      // (nothing is after him: he stands and shoots. sharp.zs)
		if (sqSide == 0) sqSide = (born & 1) ? 1 : -1;
		if (random[RSQCO_Move](0, 52) == 0) sqSide = -sqSide;
		Vector2 t = foe.pos.xy - pos.xy;
		if (t.Length() < 1.0) return;
		t = t.Unit();
		for (int k = 0; k < 2; k++)
		{
			Vector2 way = (-t.y * sqSide, t.x * sqSide);
			if ((pos.xy + way * 6.0 - sqTo).Length() < wide && !InYourFire(pos.xy + way * 24.0) && WsWay(pos.xy, pos.z, pos.xy + way * 32.0)) { sqDir = way; sqFast = FM_SPEED; return; }
			sqSide = -sqSide;
		}
	}

	// (marine.zs Think, after a retreat of Rip's) true: his part of the plan moved him this tic
	bool SqMove()
	{
		let p = SqPlan();
		if (p == null || sqRole == 0) return false;
		int now = level.maptime;
		sqFast = 0;
		bool face = false;
		wantGesture = 0;
		if (sqRole == SQ_GO)
		{
			// he shows you the way first (SqBeam)
			if (now >= sqTic + (sdOf != null ? 4 : 22))
			{
				bool on = true;
				if (mwWhy == MW_ROUND)
				{
					int by = MwRoundStep(SQ_PACE);                      // (mapway.zs)
					if (by == 2) { SqLeave("he knows no way round", false); return false; }
					sqFast = vel.xy.Length();
					if (sqFast > 0.1) sqDir = vel.xy / sqFast;
					if (by == 1) { sqFast = 0; sqTo = pos.xy; MwDrop(); on = false; }
				}
				else on = SqWalk(SQ_PACE);
				if (!on) { sqRole = SQ_SIDE; sqTic = now; sqThere = true; p.nArrived++; Say("SQUAD he is round their side"); if (body != null && foe != null) SgNotice(foe, foe.pos + (0, 0, 32)); }
			}
			if (sqStuck > 40) { SqLeave("something is in his way", true); return sqRole != 0; }
		}
		else if (sqRole == SQ_SIDE) { if (!TsSide()) SqRoam(40.0); sqFace = SqYawTo(p.mid); }
		else if (sqRole == SQ_HOLD) { if (!TsSide()) SqRoam(52.0); sqFace = SqYawTo(p.mid); }      // (from cover where he is, if there is any: tacsquad.zs)
		else if (sqRole == SQ_HOME)
		{
			bool on = SqWalk(SQ_PACE);
			if (!on || sqStuck > 40 || ((now + born) % 9 == 0 && Distance2D(leader) < DIRECT && CheckSight(leader) && WsWay(pos.xy, pos.z, leader.pos.xy))) { SqLeave("he is back", false); return false; }
		}
		else if (sqRole == SQ_GATE || sqRole == SQ_WATCH)
		{
			if (!TsPart()) return false;                            // (tacsquad.zs)
			if (SqAims()) face = true;
		}
		else if (sqRole == SQ_DOOR)
		{
			sqThere = !SqWalk(Distance2D(leader) < NEAR_SLOW ? 6.0 : SQ_PACE);
			if (sqThere) face = true;
			if (sqStuck > 30) { SqLeave("he can not get to it", false); return false; }
		}
		else if (sqRole == SQ_GUARD)
		{
			if (!sqThere) { sqThere = !SqWalk(SQ_PACE); if (sqStuck > 30) { SqLeave("he can not get there", false); return false; } }
			else SqRoam(36.0);
			sqFace = SqYawTo(p.mid);
		}
		else if (sqRole == SQ_HELP)
		{
			let f = p.fallen;
			if (f == null || !f.isDown) { SqLeave("he is up", true); return sqRole != 0; }
			bool near = Distance2D(f) < (sqKneel > 0 ? SQ_ON + 16.0 : SQ_ON) && abs(f.pos.z - pos.z) < 48.0;
			if (near)
			{
				if (sqKneel == 0) Say(String.Format("SQUAD he has hold of marine %d", f.mate));
				sqKneel++;
				f.downTic++;                                        // (his countdown stands still)
				wantYaw = AngleTo(f);
				wantLook = f.pos + (0, 0, 28);
				wantGesture = 5;
				if (sqKneel >= SQ_LIFT)
				{
					p.nHelped++;
					if (f.sdOf != null) f.SdGetUp(String.Format("marine %d got him up", mate));      // (sides.zs)
					else f.GetUp(String.Format("marine %d got him up", mate), HEALTH_FULL / 2);
					SqLeave("he is up", true);
				}
				vel.xy = (0, 0);
				angle += clamp(DeltaAngle(angle, wantYaw), -25.0, 25.0);
				SqDone(false);
				return true;
			}
			sqKneel = 0;
			sqTo = f.pos.xy;                                        // (he drags himself your way)
			if (!SqWalk(SQ_PACE + 1.0) || sqStuck > 40) { SqLeave("he can not reach him", true); return sqRole != 0; }
		}
		else if (sqRole == SQ_RUN)
		{
			if (!TsBackWalk(hand.marine) || sqStuck > 30 || now > sqTic + SG_TURN_MOST) { sqRole = SQ_REAR; sqTic = now; sqTo = pos.xy; }
		}
		else if (sqRole == SQ_REAR) { if (!TsRear()) SqRoam(28.0); sqFace = SqYawTo(p.mid); }
		// ---- his feet, his face, his head
		bool going = sqFast > 1.0;
		vel.xy = (0, 0);
		if (going) vel.xy = sqDir * sqFast;
		if (!going && flankTic == now && flankDir.Length() > 0.5) { vel.xy = flankDir * 7.0; going = true; }      // (you are in his line of fire: marine.zs Fight)
		bool runs = going && sqFast > FM_SPEED + 0.5;
		wantYaw = runs ? atan2(sqDir.y, sqDir.x) : (foe != null && !face) ? aimYaw : sqFace;
		angle += clamp(DeltaAngle(angle, wantYaw), -25.0, 25.0);
		wantLook = foe != null && !SqAims() ? foeAt + (0, 0, 32.0) : pos + (cos(wantYaw) * 256.0, sin(wantYaw) * 256.0, 38.0);
		wantGesture = going ? 1 : tsLowTic == now ? 5 : 0;
		SqDone(going);
		return true;
	}
	private double SqYawTo(Vector2 p) { return atan2(p.y - pos.y, p.x - pos.x); }
	// (as every other thing that moves him: this is not being stuck, and his legs)
	void SqDone(bool going)
	{
		bool walkingNow = InStateSequence(CurState, FindState("See"));
		if (going && !walkingNow) SetStateLabel("See");
		else if (!going && walkingNow) SetStateLabel("Spawn");
		holding = false;
		stalls = 0; bump = 0; farTics = 0; badTics = 0;
		markTic = level.maptime; markDist = 1000000.0; markPos = pos; markAt = at;
	}

	// (marine.zs Laser) his laser on the floor of the way he is going to take
	bool SqBeam()
	{
		if (sqRole != SQ_GO || level.maptime > sqTic + 30 || sdOf != null) return false;      // (against you he does not show it)
		if (mwWhy == MW_ROUND && mwState == 2 && mwX.Size() > 1) return SgBeamTo(MwAt(min(1, mwX.Size() - 1)));      // (a way by the engine's map)
		if (sqOn == null || sqWay.Size() < 2) return false;
		int k = min(sqI + 7, sqWay.Size() - 1);
		Vector2 q = sqOn.At(sqWay[k]);
		return SgBeamTo((q, sqOn.fz[sqWay[k]]));
	}
}
