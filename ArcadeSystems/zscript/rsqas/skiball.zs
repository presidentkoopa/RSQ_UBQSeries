// RSQ_ArcadeSystems -- SKI BALL (owner 2026-12-23 12:06: "a few ski ball lanes or four bowling lanes, could OTEX and some clever decals get us there?"; 12:27:
// "we can play all these games right?"; 12:50: "the minigames don't have to do anything yet": so it pays nothing).
//
// FOUR ALLEYS in the lounge's north wall, as in the picture he picked. A press on the button lets nine balls down into the trough. He takes one, and rolls it up the
// lane with his own hand: over the hump it is in the air, and it comes down among the rings: 10, 20, 30, 40, 50, and a hundred in either corner. It drops through
// the hole it finds, or falls short; too soft a one runs back down to him. On the board: the count, and how many balls are left. Numbers only.
// Without a headset: use on the button, use on a ball, look where to roll it, hold use for power, let go.
//
// FOR THE LOUNGE'S DRESSING: RSQAS_SkiToy.Here() is this, null while it is not laid out; Here().alley[0..3].shut (dark, takes nothing) and .taken (somebody else's:
// lit, takes nothing from him) may be set at any time.
// Heights in the reckoning are true ones, 1.2 times the map's; the tables of numbers are tools/arcade/forge/lanes.py's too. Nothing is in a savegame.
class RSQAS_SkiBed : RSQAS_Prop {}              // A cyan, B pink, C amber, D shut
class RSQAS_SkiTubes : RSQAS_Prop {}
class RSQAS_SkiRings : RSQAS_Prop {}            // A lit, B dark
class RSQAS_SkiButton : RSQAS_Prop {}
class RSQAS_SkiCollar : RSQAS_Prop {}
class RSQAS_SkiBall : RSQAS_Prop { Default { +INTERPOLATEANGLES } }

// ONE BALL ON ITS WAY, worked out by hand: up the lane, off the hump, through the air, about among the rings, down a hole or back. Numbers alone (tools/arcade/
// forge/lanes_try.py runs this same text). x from the alley's middle, y from its front, z true, from the floor.
class RSQAS_SkiRun play
{
	const SBALL = 1.5; const HALF = 13.8; const PULL = 0.2689;
	const LIPY = 84.0; const DECKY = 88.0; const DECKZ = 22.5; const LEANC = 0.743145; const LEANS1 = 0.669131;    // the target board: its foot, and its 42 degrees
	const DECKLONG = 42.0; const BACKY = 121.0; const ROOFZ = 67.0; const RIM = 2.5;
	double x, y, z, vx, vy, vz;
	int run;                                                        // 0 nothing, 1 on its way, 2 in a hole, 3 it comes back down the lane to him, 4 fell short of the board or past the rings, 5 it is out on the floor
	int hole, still, age;                                           // which hole
	double knock; bool hopped, onDeck, onLane;                      // for the ears

	double RingX(int i) { return i == 5 ? -10.4 : i == 6 ? 10.4 : 0; }
	double RingV(int i) { static const double RV[] = { 19.5, 19.5, 21.5, 23.6, 33.4, 37.4, 37.4 }; return RV[i]; }
	double RingR(int i) { static const double RR[] = { 12.6, 7.9, 5.6, 3.4, 2.8, 2.2, 2.2 }; return RR[i]; }
	double HoleV(int i) { static const double HV[] = { 9.05, 13.4, 17.9, 23.3, 33.2, 37.4, 37.4 }; return HV[i]; }
	static int Worth(int i) { static const int PTS[] = { 10, 20, 30, 40, 50, 100, 100 }; return PTS[clamp(i, 0, 6)]; }
	static double LaneZ(double at)
	{
		double t = at - 76;
		return t < 0 ? 18 + (max(at, 6.0) - 6) * 3 / 70 : 21 + 0.0429 * t + 0.0848 * t * t;
	}
	void Off1(double nx, double ny, double nz, double deep, double give, double rub)       // pushed out along n, and thrown back
	{
		x += nx * deep; y += ny * deep; z += nz * deep;
		double vn = vx * nx + vy * ny + vz * nz;
		if (vn >= 0) return;
		knock = max(knock, -vn);
		double j = -(1 + (vn < -0.35 ? give : 0.0)) * vn;
		vx += nx * j; vy += ny * j; vz += nz * j;
		vx *= 1 - rub; vy *= 1 - rub; vz *= 1 - rub;
	}
	void Bit(double dt)
	{
		vz -= PULL * dt;
		x += vx * dt; y += vy * dt; z += vz * dt;
		if (z < SBALL) { Off1(0, 0, 1, SBALL - z, 0.45, 0.05); run = 5; return; }                                     // the floor
		if (y < 0.5 || abs(x) > HALF + 2.4) return;                                                                 // not over the alley: it falls on
		if (abs(x) > HALF - SBALL && (y > LIPY || z < 27.5)) { double s = x < 0 ? -1.0 : 1.0; if (y > LIPY || abs(x) < HALF + 0.8) Off1(-s, 0, 0, abs(x) - HALF + SBALL, 0.45, 0.01); }
		onLane = onDeck = false;
		if (y < LIPY)
		{
			double g = LaneZ(y), k = y > 76 ? 0.0429 + 0.1696 * (y - 76) : 0.0429, l = sqrt(1 + k * k), deep = SBALL - (z - g) / l;
			if (z < g - 4) { vy = -abs(vy) * 0.3; if (z < 16) { y = -SBALL; } return; }                                     // against its front
			if (deep > -0.05) onLane = true;
			if (deep > 0) Off1(0, -k / l, 1 / l, deep, 0.2, 0.0);
			if (y < 7 && vy <= 0.05 && z < 22) run = 3;
			return;
		}
		if (z < 21.5 && y < 91) { run = 4; return; }                                                                // between the hump and the board
		if (y < LIPY + SBALL && z < 26.8) { y = LIPY + SBALL; vy = abs(vy) * 0.2; }
		if (z > ROOFZ - SBALL && y > 91.4 - SBALL) { if (y < 93 && vy > 0 && z > ROOFZ + 0.5) Off1(0, -1, 0, y - 91.4 + SBALL, 0.3, 0.1); else Off1(0, 0, -1, z - ROOFZ + SBALL, 0.3, 0.1); }
		if (y > BACKY - SBALL) Off1(0, -1, 0, y - BACKY + SBALL, 0.22, 0.1);
		double v = (y - DECKY) * LEANC + (z - DECKZ) * LEANS1, up = -(y - DECKY) * LEANS1 + (z - DECKZ) * LEANC;
		if (v < -0.8 || v > DECKLONG + 2) return;
		// over a small ring, its middle inside it: it is a cup, and the ball is in it
		if (up < RIM + 1.3)
		for (int i = 3; i < 7; i++)
		{
			double dx = x - RingX(i), dv = v - RingV(i), r = RingR(i) - 0.2;
			if (dx * dx + dv * dv < r * r) { run = 2; hole = i; return; }
		}
		// the rings: the nearest place on each, round at its top
		if (up < RIM + SBALL + 0.3)
		for (int i = 0; i < 7; i++)
		{
			double dx = x - RingX(i), dv = v - RingV(i), d = sqrt(dx * dx + dv * dv), r = RingR(i);
			if (i == 0 && dv > 0) { dv = 0; d = abs(dx); }                 // (the 10's goes straight up along the cheeks: what is past the others comes down in it)
			if (abs(d - r) > SBALL + 0.3 || d < 0.01) continue;
			double px = dx / d * (d - r), pv = dv / d * (d - r), pu = up - clamp(up, 0.0, RIM), l = sqrt(px * px + pv * pv + pu * pu), deep = SBALL + 0.3 - l;
			if (deep <= 0 || l < 0.001) continue;
			px /= l; pv /= l; pu /= l;
			Off1(px, pv * LEANC - pu * LEANS1, pv * LEANS1 + pu * LEANC, deep, 0.12, 0.05);
			v = (y - DECKY) * LEANC + (z - DECKZ) * LEANS1; up = -(y - DECKY) * LEANS1 + (z - DECKZ) * LEANC;
		}
		if (up < SBALL + 0.5)
		for (int i = 0; i < 7; i++)
		{
			double dx = x - RingX(i), dv = v - HoleV(i), d = sqrt(dx * dx + dv * dv);
			if (d > 1.9) continue;
			if (d < 1.35) { run = 2; hole = i; return; }
			vx -= dx * 0.10 * dt; vy -= dv * LEANC * 0.10 * dt; vz -= dv * LEANS1 * 0.10 * dt;              // its rim tips the ball in
		}
		if (up < SBALL)
		{
			onDeck = true;
			Off1(0, -LEANS1, LEANC, SBALL - up, 0.10, 0.0);
			double drag = 1 - 0.022 * dt; vx *= drag; vy *= drag; vz *= drag;
		}
	}
	void Tic()
	{
		knock = 0; hopped = false;
		if (run != 1) return;
		bool was = y < LIPY;
		double v = sqrt(vx * vx + vy * vy + vz * vz);
		int n = clamp(int(v / 0.45) + 2, 3, 24);
		for (int k = 0; k < n && run == 1; k++) Bit(1.0 / n);
		if (was && y >= LIPY) hopped = true;
		age++;
		if (v < 0.09 && y > LIPY) { if (++still > 10) { still = 0; vx += x > 0 ? -0.35 : 0.35; vy -= 0.2; } } else still = 0;       // lodged somewhere: it is helped on
		if (age > 700) run = 4;
		if (!(abs(x) < 400) || !(abs(y) < 600) || !(abs(z) < 400)) run = 4;
	}
	void Send(double ax, double ay, double az, double gx, double gy, double gz) { x = ax; y = ay; z = az; vx = gx; vy = gy; vz = gz; run = 1; still = 0; age = 0; hole = -1; knock = 0; }
}

class RSQAS_SkiOne play
{
	Actor mo; RSQAS_Rolls lies; RSQAS_SkiRun go;
	int st, t, rest, place; double tx;                              // place: which of the nine in the trough
}
class RSQAS_SkiAlley play
{
	bool shut, taken;                                               // dark; somebody else's
	bool wasShut;
	int num; double mid;
	Actor bed, tubes, rings, button; Array<Actor> digits;
	RSQAS_SkiOne ball[9];
	int count, left, down; bool begun, on[2];                       // left: how many of the nine have not yet come to an end; down: the button, pressed in
}
class RSQAS_SkiToy : RSQAS_RollToy
{
	const FRONTY = 432.0; const SR = 1.5; const TROUGHY = 3.15; const TROUGHZ = 17.05; const GAPX = 3.05;
	const BUTX = 15.0; const BUTY = 3.0; const BUTZ = 27.3; const FALLG = 0.2689;
	enum ESki { SK_AWAY, SK_COMES, SK_LIES, SK_HAND, SK_RUNS, SK_SINKS, SK_FLOOR }
	RSQAS_SkiAlley alley[4];
	int heldA[2], heldB[2];                                         // whose ball a hand has: which alley, -1 none, and which ball
	bool tookNow;

	static RSQAS_SkiToy Here()
	{
		let r = RSQAS_Toys(EventHandler.Find("RSQAS_Toys"));
		if (!r) return null;
		for (int i = 0; i < r.toys.Size(); i++) { let b = RSQAS_SkiToy(r.toys[i]); if (b && b.laid) return b; }
		return null;
	}
	// order.zs: this alley is out of order, or somebody else's
	override bool Mark(int n, bool s, bool t)
	{
		if (n < 0 || n > 3 || !alley[n]) return false;
		alley[n].shut = s; alley[n].taken = t;
		return true;
	}
	Vector3 World(RSQAS_SkiAlley a, double x, double y, double z) { return ToMap((a.mid + x, FRONTY + y, z)); }
	static double PlaceX(int k) { return -12.2 + k * GAPX; }

	override void Lay()
	{
		Super.Lay();
		if (!Floor0(1200, 480) || !Floor0(1320, 480) || !Floor0(1260, 548) || !Floor0(1260, 410)) return;
		laid = true;
		for (int n = 0; n < 4; n++)
		{
			if (!alley[n]) { alley[n] = new("RSQAS_SkiAlley"); alley[n].num = n; alley[n].mid = 1200 + n * 40; }
			let a = alley[n];
			a.bed = Put("RSQAS_SkiBed", (a.mid, FRONTY, 0)); a.tubes = Put("RSQAS_SkiTubes", (a.mid, FRONTY, 0)); a.rings = Put("RSQAS_SkiRings", (a.mid, FRONTY, 0));
			Put("RSQAS_SkiCollar", World(a, BUTX, BUTY, 27)); a.button = Put("RSQAS_SkiButton", World(a, BUTX, BUTY, BUTZ));
			for (int k = 0; k < 4; k++) Block(a.mid, FRONTY + 16.5 + k * 32, 16.2, k < 3 ? 23 : 75);
			for (int k = 0; k < 9; k++)
			{
				let b = new("RSQAS_SkiOne"); a.ball[k] = b;
				b.mo = Put("RSQAS_SkiBall", World(a, 0, 30, 5)); b.lies = new("RSQAS_Rolls"); b.go = new("RSQAS_SkiRun"); b.st = SK_AWAY; b.place = -1;
				double q = frandom[rsqastoy](0, 360);
				b.lies.Set3((cos(q), sin(q), 0.4), (-sin(q), cos(q), 0)); b.lies.Show(b.mo);
				if (b.mo) b.mo.bInvisible = true;
			}
			a.digits.Clear(); a.count = a.left = a.down = 0; a.begun = false; a.on[0] = a.on[1] = false;
			Dark(a);
		}
		heldA[0] = heldA[1] = -1;
	}
	override void Wipe() { for (int n = 0; n < 4; n++) if (alley[n]) Rub2(alley[n]); Super.Wipe(); }
	static int Hue(int n) { static const int HUES[] = { 0, 1, 1, 2 }; return HUES[clamp(n, 0, 3)]; }
	void Dark(RSQAS_SkiAlley a)
	{
		a.wasShut = a.shut;
		if (a.bed) a.bed.frame = a.shut ? 3 : Hue(a.num);
		if (a.tubes) a.tubes.frame = a.shut ? 3 : Hue(a.num);
		if (a.rings) a.rings.frame = a.shut ? 1 : 0;
		if (a.button) a.button.frame = a.shut ? 1 : 0;
		if (a.shut)
		{
			for (int k = 0; k < 9; k++) if (a.ball[k].st != SK_HAND) Gone(a.ball[k]);
			a.left = 0; a.begun = false;
		}
		Tell(a);
	}
	void Gone(RSQAS_SkiOne b) { b.st = SK_AWAY; b.place = -1; if (b.mo) { b.mo.bInvisible = true; b.mo.A_StopSound(CHAN_BODY); } }

	// ---- THE BOARD
	void Rub2(RSQAS_SkiAlley a) { for (int i = 0; i < a.digits.Size(); i++) if (a.digits[i]) a.digits[i].Destroy(); a.digits.Clear(); }
	void Digit(RSQAS_SkiAlley a, int ch, double x, double top, double wide, double high)
	{
		a.digits.Push(page.Flat(String.Format("graphics/rsqas/lanes/RQLD%c.png", ch), x, top / TALL2, 0, wide, high / TALL2));
	}
	void Tell(RSQAS_SkiAlley a)
	{
		Rub2(a);
		if (a.shut || !a.begun) return;
		Write((a.mid, FRONTY + 90.8, 0), 270);
		String s = String.Format("%d", a.count);
		int n = s.Length();
		for (int i = 0; i < n; i++) Digit(a, s.ByteAt(i), 5.6 - (n - i) * 5.4, 84.2, 4.4, 13);
		Digit(a, 48 + clamp(a.left, 0, 9), 8.6, 77.8, 2.4, 6.6);
	}

	// ---- THE NINE
	void Pours(RSQAS_SkiAlley a)                                    // the button: nine balls down
	{
		a.down = 8; Sound1(a.button, "rsqas/ski_button", 0.8);
		if (a.shut || a.taken || (a.begun && a.left > 0)) return;       // (there are some to play yet)
		a.begun = true; a.count = 0; a.left = 9;
		for (int k = 0; k < 9; k++)
		{
			let b = a.ball[k];
			if (b.st == SK_HAND) continue;
			b.st = SK_COMES; b.place = k; b.tx = PlaceX(k); b.t = -k * 4 - 5; b.go.x = 12.6; b.go.y = TROUGHY; b.go.z = 19;
			if (b.mo) b.mo.bInvisible = true;
		}
		Sound1(a.bed, "rsqas/ski_balls", 0.8);
		Tell(a);
	}
	void Back(RSQAS_SkiAlley a, RSQAS_SkiOne b)                     // into the trough again: the nearest free place
	{
		int best = -1; double near = 99;
		for (int k = 0; k < 9; k++)
		{
			bool full = false;
			for (int q = 0; q < 9; q++) if (a.ball[q] != b && (a.ball[q].st == SK_COMES || a.ball[q].st == SK_LIES) && a.ball[q].place == k) full = true;
			double d = abs(PlaceX(k) - b.go.x);
			if (!full && d < near) { near = d; best = k; }
		}
		b.st = SK_COMES; b.t = 0; b.place = max(0, best); b.tx = PlaceX(b.place);
	}
	void Put2(RSQAS_SkiAlley a, RSQAS_SkiOne b, bool slides = true) { if (b.mo) b.mo.SetOrigin(World(a, b.go.x, b.go.y, b.go.z), slides); }
	void Over(RSQAS_SkiAlley a) { a.left = max(0, a.left - 1); Tell(a); }
	void One(RSQAS_SkiAlley a, RSQAS_SkiOne b)
	{
		let g = b.go;
		b.t++;
		switch (b.st)
		{
		case SK_COMES:                                                  // along the trough to its place
			{
				if (b.t < 0) break;
				if (b.mo && b.mo.bInvisible) { b.mo.bInvisible = false; Put2(a, b, false); }
				double step1 = clamp(b.tx - g.x, -1.1, 1.1);
				g.x += step1; g.y += clamp(TROUGHY - g.y, -0.8, 0.8); g.z += clamp(TROUGHZ - g.z, -0.5, 0.5);
				b.lies.Turn((0, step1 / SR, 0), b.mo); Put2(a, b);
				if (abs(b.tx - g.x) < 0.01 && abs(g.y - TROUGHY) < 0.01 && abs(g.z - TROUGHZ) < 0.01) { b.st = SK_LIES; Sound1(b.mo, "rsqas/ski_knock", 0.2, 1.2); }
			}
			break;
		case SK_RUNS:
			{
				g.Tic();
				Put2(a, b);
				double v = sqrt(g.vx * g.vx + g.vy * g.vy);
				if (g.onLane || g.onDeck) b.lies.Turn((-(g.vy * (g.onDeck ? 1.34 : 1.0)) / SR, g.vx / SR, 0), b.mo);
				Rumble(b.mo, "rsqas/ski_roll", g.onLane || g.onDeck ? clamp(v / 8, 0.0, 0.6) : 0, 0.75 + v * 0.07);
				if (g.hopped) Sound1(b.mo, "rsqas/ski_ramp", 0.5);
				else if (g.knock > 0.5) Sound1(b.mo, "rsqas/ski_knock", 0.15 + g.knock * 0.16);
				if (g.run == 1) break;
				if (b.mo) b.mo.A_StopSound(CHAN_BODY);
				b.t = 0;
				if (g.run == 2)                                                 // down a hole
				{
					b.st = SK_SINKS; a.count += RSQAS_SkiRun.Worth(g.hole);
					Sound1(b.mo, "rsqas/ski_drop", 0.8, 0.94 + g.hole * 0.03);
					Over(a);
				}
				else if (g.run == 3) Back(a, b);                                // it runs back down to him
				else if (g.run == 4) { Gone(b); Sound1(a.rings, "rsqas/ski_ramp", 0.35, 0.8); Over(a); }       // short of the board
				else { b.st = SK_FLOOR; b.rest = 0; }
			}
			break;
		case SK_SINKS:
			{
				double hv = g.HoleV(g.hole), hx = g.RingX(g.hole), deep = 1.2 - b.t * 0.8;
				g.x += (hx - g.x) * 0.5; g.y += (88 + hv * 0.743 - deep * 0.669 - g.y) * 0.5; g.z += (22.5 + hv * 0.669 + deep * 0.743 - g.z) * 0.6;
				Put2(a, b);
				if (b.t > 6) Gone(b);
			}
			break;
		case SK_FLOOR:                                                  // he has let it fall, or it hopped out: over the floor till it lies, and then it is back in the trough
			{
				g.vz -= FALLG; g.x += g.vx; g.y += g.vy; g.z += g.vz;
				if (g.z < SR) { g.z = SR; if (g.vz < -0.8) { Sound1(b.mo, "rsqas/ski_knock", 0.1 - g.vz * 0.1, 0.8); g.vz *= -0.4; } else g.vz = 0; g.vx *= 0.975; g.vy *= 0.975; }
				double wx = a.mid + g.x;
				if (g.y > -SR) { g.y = -SR; g.vy = -abs(g.vy) * 0.4; }
				if (g.y < -390) { g.y = -390; g.vy = abs(g.vy) * 0.4; }
				if (wx < 1142 || wx > 1554) { g.x = clamp(wx, 1142, 1554) - a.mid; g.vx *= -0.4; }
				b.lies.Turn((-g.vy / SR, g.vx / SR, 0), b.mo); Put2(a, b);
				b.rest = abs(g.vx) + abs(g.vy) < 0.06 && g.vz == 0 ? b.rest + 1 : 0;
				if (b.rest > 140 || b.t > 500) { g.x = 12.6; g.y = TROUGHY; g.z = 19; Back(a, b); if (b.mo) b.mo.bInvisible = true; }
			}
			break;
		}
	}

	// ---- HIM
	void Him(RSQAS_ToyHands h)
	{
		tookNow = false;
		double gone = (h.mo.pos.xy - (1260, 440)).Length();
		for (int i = 0; i < 2; i++)
		{
			if (heldA[i] >= 0) { Holds(h, i, gone); continue; }
			if (!h.good[i] || gone > 420) { for (int n = 0; n < 4; n++) alley[n].on[i] = false; continue; }
			// the button: a finger on it, or use
			bool pushed = false;
			for (int n = 0; n < 4; n++)
			{
				let a = alley[n];
				bool now = h.Off(i, World(a, BUTX, BUTY, BUTZ + 0.8)) < (h.vr ? 2.8 : 3.2);
				if (h.vr ? now && !a.on[i] : now && h.press[i]) { Pours(a); Pulse(h.mo, i, 0.3, 2); pushed = true; }
				a.on[i] = now;
			}
			if (pushed) continue;
			int ba = -1, bb = -1; double near = h.vr ? 4.2 : 3.4;
			for (int n = 0; n < 4; n++)
			{
				if (alley[n].shut || alley[n].taken || alley[n].left < 1) continue;
				for (int k = 0; k < 9; k++)
				{
					let b = alley[n].ball[k];
					if (b.st != SK_LIES && b.st != SK_FLOOR) continue;
					double o = h.Off(i, World(alley[n], b.go.x, b.go.y, b.go.z));
					if (o < near) { near = o; ba = n; bb = k; }
				}
			}
			if (ba < 0) continue;
			h.Want(i);
			if (!h.press[i]) continue;
			let b = alley[ba].ball[bb];
			b.st = SK_HAND; b.place = -1; b.t = b.rest = 0; heldA[i] = ba; heldB[i] = bb; tookNow = true; charging2 = false;
			swing[i].Fresh();
			if (b.mo) b.mo.A_StopSound(CHAN_BODY);
			Pulse(h.mo, i, 0.2, 2); Sound1(b.mo, "rsqas/ski_knock", 0.25, 1.1);
		}
	}
	void Holds(RSQAS_ToyHands h, int i, double gone)
	{
		let a = alley[heldA[i]]; let b = a.ball[heldB[i]]; let g = b.go;
		h.Want(i);
		if (gone > 460 || a.shut)                                       // he has walked off with it
		{
			heldA[i] = -1; g.x = 12.6; g.y = TROUGHY; g.z = 19;
			if (a.shut) Gone(b); else { Back(a, b); if (b.mo) b.mo.bInvisible = true; }
			return;
		}
		if (!h.good[i]) return;
		if (!h.vr) { Looks(h, a, b); return; }
		Vector3 up = HandUp(h, i), at = ToTrue(h.palm[i]) + h.way[i] * 0.9 - up * 0.6;
		at.z = max(at.z, SR);
		b.lies.Set3(h.way[i], up cross h.way[i]); b.lies.Show(b.mo);
		if (b.mo) b.mo.SetOrigin(ToMap(at), true);
		h.Hold(i, "grip", h.palm[i], true);
		swing[i].Feed(at, h.rol[i], h.mo.angle);
		if (h.grip[i]) return;
		Vector3 v; double turned; [v, turned] = swing[i].LetGo();
		heldA[i] = -1;
		b.t = b.rest = 0;
		// it goes up whichever alley it is let go before
		double flat = sqrt(v.x * v.x + v.y * v.y), way1 = atan2(v.x, max(v.y, 0.001));
		if (v.y > 0.4 && abs(way1) < 45 && at.y > FRONTY - 30)
		{
			way1 = Straighter(way1, 0.5, 9, 26); flat = clamp(flat * 1.7, 1.2, 9.0);
			v = (sin(way1) * flat, cos(way1) * flat, clamp(v.z * 0.5, -2.0, 1.0));
			Pulse(h.mo, i, 0.2, 2);
		}
		else if (v.Length() > 5) v *= 5 / v.Length();
		b.st = SK_RUNS;
		g.Send(clamp(at.x - a.mid, -200, 400), at.y - FRONTY, at.z, v.x, v.y, v.z);
		if (abs(g.x) < 15.5 && g.y > 0 && g.y < 80 && g.z < RSQAS_SkiRun.LaneZ(g.y) + SR) g.z = RSQAS_SkiRun.LaneZ(g.y) + SR;      // his hand was in the boards: the ball is on them
	}
	void Looks(RSQAS_ToyHands h, RSQAS_SkiAlley a, RSQAS_SkiOne b)  // without a headset: it lies ready at the lane's foot, and goes where he looks
	{
		let g = b.go;
		double way1 = Actor.DeltaAngle(h.mo.angle, 90), x = clamp((h.mo.pos.x - a.mid) * 0.6, -11.0, 11.0);         // (plus is to the right)
		bool ready = abs(way1) < 50 && abs(h.mo.pos.x - a.mid) < 24 && h.mo.pos.y > FRONTY - 70;
		if (ready) { g.x = x; g.y = 9 - (charging2 ? charge2 * 6 : 0); g.z = RSQAS_SkiRun.LaneZ(9) + SR + 0.4 + (charging2 ? charge2 : 0); Put2(a, b); }
		else
		{
			charging2 = false;
			Vector2 f = (cos(h.mo.angle), sin(h.mo.angle));
			if (b.mo) b.mo.SetOrigin((h.mo.pos.x + f.x * 18 + f.y * 7, h.mo.pos.y + f.y * 18 - f.x * 7, h.mo.player.viewz - 16), true);
			g.x = h.mo.pos.x + f.x * 18 - a.mid; g.y = h.mo.pos.y + f.y * 18 - FRONTY; g.z = 20;
			if (h.press[0] && !tookNow) { heldA[0] = -1; b.st = SK_FLOOR; b.t = b.rest = 0; g.vx = g.vy = g.vz = 0; }                // put down
			return;
		}
		if (h.press[0] && !tookNow) { charging2 = true; charge2 = 0; }
		if (!charging2) return;
		if (h.grip[0]) { charge2 = min(1, charge2 + 1 / 50.0); return; }
		charging2 = false; heldA[0] = -1;
		double s = 2.7 + 3.2 * charge2;
		b.st = SK_RUNS; b.t = 0;
		way1 = clamp(way1, -30.0, 30.0);
		g.Send(x, 9, RSQAS_SkiRun.LaneZ(9) + SR, sin(way1) * s, cos(way1) * s, 0);
	}

	override void Step(RSQAS_ToyHands h)
	{
		if (!laid || !h.mo) return;
		if ((h.mo.pos.xy - (1260, 480)).Length() > 700) return;          // he is not here: it can wait
		Him(h);
		for (int n = 0; n < 4; n++)
		{
			let a = alley[n];
			if (a.shut != a.wasShut) Dark(a);
			if (a.down > 0) { a.down--; if (a.button) a.button.SetOrigin(World(a, BUTX, BUTY, BUTZ - (a.down > 0 ? 0.6 : 0)), true); }
			if (a.left < 1 && !a.begun) continue;
			for (int k = 0; k < 9; k++) if (a.ball[k].st != SK_AWAY && a.ball[k].st != SK_LIES && a.ball[k].st != SK_HAND) One(a, a.ball[k]);
		}
	}
}
