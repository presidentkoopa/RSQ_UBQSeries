// RSQ_ArcadeSystems -- BOWLING (owner 2026-12-23 12:06: "a few ski ball lanes or four bowling lanes, could OTEX and some clever decals get us there?"; 12:27: "we
// can play all these games right? boiwlin too?"; 12:50: "the minigames don't have to do anything yet": so there is no prize).
//
// FOUR LANES behind the bar room's north wall, as in the picture he picked. The balls lie on the return, five colors. He takes one (grip: the fingers go in),
// swings, and lets go: it has the speed and the way his hand had over the last few tics, and the turning of his wrist, which is the hook. Oil for the first two
// thirds of the lane, then dry wood. Ten pins that are bodies of their own (RSQAS_BowlDeck). Then the bar comes down, the ones that stand are lifted, the fallen
// are swept, the others put back, and the ball comes home up the return. Ten frames, counted as in any alley.
//
// WHICH LANE: whichever he throws down. A lane that is free takes his ball and keeps his card; one that is taken, or still busy, lets its bar down and the ball
// comes home for nothing; one that is shut is dark and has no pins. Without a headset: use on a ball takes it, he looks where to throw, holds use for power, lets go.
//
// THE BOARD over each lane: the ten pins as lamps, the count, and the ten frames' throws. No words.
//
// TWO OF THE EVENING'S PEOPLE bowl on one of the outer lanes (cast.zs), one better than the other: they fetch a ball, walk up, swing, let go and stand and look.
//
// FOR THE LANES' DRESSING: RSQAS_BowlToy.Here() is this, null while it is not laid out; Here().lane[0..3].shut and .taken may be set at any time.
// The tables of numbers are tools/arcade/forge/lanes.py's too. Heights in the reckoning are true ones, 1.2 times the map's, as in pool.zs. Nothing is in a savegame.
class RSQAS_BowlBed : RSQAS_Prop {}             // frame A lit, B shut
class RSQAS_BowlTubes : RSQAS_Prop {}           // A to D the four lanes' colors, E dark
class RSQAS_BowlHouse : RSQAS_Prop {}
class RSQAS_LaneArtLeft : RSQAS_Prop {}         // the neon on the walls and over the pits: tools/arcade/forge/lanewall.py (owner 2026-12-23 14:48: "Some decorations on the bowling lane wall pleas")
class RSQAS_LaneArtRight : RSQAS_Prop {}
class RSQAS_LaneArtOver : RSQAS_Prop {}
class RSQAS_BowlPit : RSQAS_Prop {}             // A lit, B dark
class RSQAS_BowlPin : RSQAS_Prop { Default { +INTERPOLATEANGLES } }
class RSQAS_BowlBall : RSQAS_Prop { Default { +INTERPOLATEANGLES } }          // A to E its color
class RSQAS_BowlBar : RSQAS_Prop {}
class RSQAS_BowlSetter : RSQAS_Prop {}
class RSQAS_BowlBoard : RSQAS_Prop {}
class RSQAS_BowlReturn : RSQAS_Prop {}

// THE BALL AND TEN PINS, WORKED OUT BY HAND. Numbers alone, no actor: tools/arcade/forge/lanes_try.py runs this same text ten thousand times over to see that it
// throws strikes, spares and splits as a lane does. x from the lane's middle, y on from the head pin (the foul line is 546 before it), z up from the boards.
//
// The ball skids, then rolls: its foot slides on the oil for the first two thirds and bites after it, and what it was turned by the wrist goes over into a
// sideways way, late (Skid). A pin is a thing with a middle, a way it stands and a turning of its own: it touches the boards with the rim of its foot, its belly
// and its head, and another pin or the ball wherever their sides are nearest; every touch is a push at that place, along it and a little across it. So it slides,
// totters, comes to rest again, goes over, sweeps round, rolls, and flies back off the cheeks; nothing of that is told it.
class RSQAS_BowlDeck play
{
	const BALLR = 3.6; const BALLM = 4.4; const PINCM = 5.6;        // the ball's size and its weight in pins; how high a pin's middle is
	const PULL = 0.2689;                                             // gravity, units a tic each tic
	const SPIN1 = 12.5; const SPIN2 = 1.7;                          // a pin's slowness to turn, end over end and round itself
	const EDGE1 = 18.0; const CHEEK = 25.6; const TROUGH = -2.05; const LASTY = 34.0; const CURTAIN = 47.0;
	const OILTO = -186.0; const OILY = 0.0105; const DRY = 0.054;

	double qx[10], qy[10], qz[10], vx[10], vy[10], vz[10];          // a pin's middle, and how it goes
	double ux[10], uy[10], uz[10], ox[10], oy[10], oz[10];          // which way its head is, and how it turns (radians a tic)
	int pst[10], calm[10];                                          // 0 stands at rest, 1 is moved, 2 lies at rest, 3 is not there
	double bx, by, bz, bvx, bvy, bvz, bwx, bwy;                     // the ball
	int ballSt;                                                     // 0 none, 1 on the boards, 2 in the gutter, 3 in the pit, 4 come to rest
	int ballT, gutT;
	double loudest; int loudAt, knocks; bool struck, thud1;         // for the ears, this tic: the hardest knock, where, how many; the ball has met a pin; it met the curtain

	double SpotX(int i) { static const double SX[] = { 0, -5, 5, -10, 0, 10, -15, -5, 5, 15 }; return SX[i]; }
	double SpotY(int i) { static const double SY[] = { 0, 8.7, 8.7, 17.4, 17.4, 17.4, 26.1, 26.1, 26.1, 26.1 }; return SY[i]; }
	void Stood(int i, double x, double y)
	{
		qx[i] = x; qy[i] = y; qz[i] = PINCM; vx[i] = vy[i] = vz[i] = ox[i] = oy[i] = oz[i] = ux[i] = uy[i] = 0; uz[i] = 1; pst[i] = 0; calm[i] = 0;
	}
	void Rack() { for (int i = 0; i < 10; i++) Stood(i, SpotX(i), SpotY(i)); ballSt = 0; struck = false; }
	double Wide(double h)                                           // how far a pin's side is from its middle line, so high up
	{
		static const double WD[] = { 0.98, 1.20, 1.40, 1.66, 1.88, 2.00, 1.98, 1.80, 1.55, 1.24, 0.99, 0.86, 0.90, 1.05, 1.00, 0.80 };
		h = clamp(h, 0.0, 13.99);
		int n = int(h);
		return WD[n] + (WD[n + 1] - WD[n]) * (h - n);
	}
	double Yields(int i, double ax, double ay, double az, double nx, double ny, double nz)      // how easily it gives way there, along n
	{
		double cx = ay * nz - az * ny, cy = az * nx - ax * nz, cz = ax * ny - ay * nx, k = cx * ux[i] + cy * uy[i] + cz * uz[i];
		return 1 + (cx * cx + cy * cy + cz * cz) / SPIN1 + k * k * (1 / SPIN2 - 1 / SPIN1);
	}
	void Shove(int i, double jx, double jy, double jz, double ax, double ay, double az)         // a push j at a, from its middle
	{
		vx[i] += jx; vy[i] += jy; vz[i] += jz;
		double cx = ay * jz - az * jy, cy = az * jx - ax * jz, cz = ax * jy - ay * jx, k = (cx * ux[i] + cy * uy[i] + cz * uz[i]) * (1 / SPIN2 - 1 / SPIN1);
		ox[i] += cx / SPIN1 + ux[i] * k; oy[i] += cy / SPIN1 + uy[i] * k; oz[i] += cz / SPIN1 + uz[i] * k;
	}
	void Heard(double hard, int i) { if (hard > 0.12) knocks++; if (hard > loudest) { loudest = hard; loudAt = i; } }
	// against what does not move: the boards, the cheeks, the curtain
	void Against(int i, double ax, double ay, double az, double nx, double ny, double nz, double deep, double give, double rub)
	{
		qx[i] += nx * deep * 0.5; qy[i] += ny * deep * 0.5; qz[i] += nz * deep * 0.5;
		double px = vx[i] + oy[i] * az - oz[i] * ay, py = vy[i] + oz[i] * ax - ox[i] * az, pz = vz[i] + ox[i] * ay - oy[i] * ax, vn = px * nx + py * ny + pz * nz;
		if (vn >= 0) return;
		double jn = -(vn < -0.4 ? 1 + give : 1.0) * vn / Yields(i, ax, ay, az, nx, ny, nz), jx = nx * jn, jy = ny * jn, jz = nz * jn;
		px -= nx * vn; py -= ny * vn; pz -= nz * vn;
		double t = sqrt(px * px + py * py + pz * pz);
		if (t > 0.0001) { px /= t; py /= t; pz /= t; double jt = min(rub * jn, t / Yields(i, ax, ay, az, px, py, pz)); jx -= px * jt; jy -= py * jt; jz -= pz * jt; }
		Shove(i, jx, jy, jz, ax, ay, az);
		if (nz < 0.5) Heard(jn * 0.5, i);
	}
	double Ground(double x, double y) { return y > LASTY || abs(x) > EDGE1 ? TROUGH : 0; }
	void Lies(int i)                                                // the boards under it, and the cheeks beside it
	{
		// which way is down, across its middle line
		double dx = uz[i] * ux[i], dy = uz[i] * uy[i], dz = uz[i] * uz[i] - 1, l = sqrt(dx * dx + dy * dy + dz * dz);
		if (l < 0.0004) { dx = 1; dy = 0; dz = 0; } else { dx /= l; dy /= l; dz /= l; }
		if (qz[i] < 9)
		for (int k = 0; k < 3; k++)
		{
			double h = k == 0 ? 0.0 : k == 1 ? 5.2 : 13.2, w = k == 0 ? 0.98 : k == 1 ? 2.0 : 1.06;
			double ax = ux[i] * (h - PINCM) + dx * w, ay = uy[i] * (h - PINCM) + dy * w, az = uz[i] * (h - PINCM) + dz * w;
			double gx = qx[i] + ax, gy = qy[i] + ay, deep = Ground(gx, gy) - qz[i] - az;
			if (deep <= 0) continue;
			if (deep > 1.0 && gy < LASTY && abs(gx) < EDGE1 && abs(gx) > EDGE1 - 3) Against(i, ax, ay, az, gx < 0 ? -1.0 : 1.0, 0, 0, 0.4, 0.1, 0.1);      // it leans on the edge of the gutter
			else Against(i, ax, ay, az, 0, 0, 1, min(deep, 1.0), 0.28, 0.24);
		}
		if (abs(qx[i]) > CHEEK - 9)
		for (int k = 0; k < 3; k++)
		{
			double h = k == 0 ? 0.4 : k == 1 ? 5.2 : 13.2, w = Wide(h), s = qx[i] < 0 ? -1.0 : 1.0, sx = qx[i] + ux[i] * (h - PINCM), deep = s * sx + w - CHEEK;
			if (deep > 0) Against(i, ux[i] * (h - PINCM) + s * w, uy[i] * (h - PINCM), uz[i] * (h - PINCM), -s, 0, 0, min(deep, 2.0), 0.45, 0.2);
		}
		if (qy[i] > CURTAIN - 9)
		for (int k = 0; k < 3; k += 2)
		{
			double h = k == 0 ? 0.4 : 13.2, w = 1.0, deep = qy[i] + uy[i] * (h - PINCM) + w - CURTAIN;
			if (deep > 0) Against(i, ux[i] * (h - PINCM), uy[i] * (h - PINCM) + w, uz[i] * (h - PINCM), 0, -1, 0, min(deep, 2.0), 0.0, 0.6);
		}
	}
	double hitI, hitJ, hitD;                                        // where along each they are nearest, and how far apart their sides are (less than 0: into each other)
	void Try1(int i, int j, double a, double b)
	{
		double rx = qx[i] + ux[i] * a - qx[j] - ux[j] * b, ry = qy[i] + uy[i] * a - qy[j] - uy[j] * b, rz = qz[i] + uz[i] * a - qz[j] - uz[j] * b;
		double d = sqrt(rx * rx + ry * ry + rz * rz) - Wide(a + PINCM) - Wide(b + PINCM);
		if (d < hitD) { hitD = d; hitI = a; hitJ = b; }
	}
	void Meets(int i, int j)
	{
		double rx = qx[i] - qx[j], ry = qy[i] - qy[j], rz = qz[i] - qz[j];
		if (rx * rx + ry * ry + rz * rz > 260) return;
		double lo = 0.9 - PINCM, hi = 13.5 - PINCM;
		double m = ux[i] * ux[j] + uy[i] * uy[j] + uz[i] * uz[j], a = ux[i] * rx + uy[i] * ry + uz[i] * rz, b = ux[j] * rx + uy[j] * ry + uz[j] * rz, q = 1 - m * m, s, t;
		s = q > 0.0004 ? clamp((m * b - a) / q, lo, hi) : 0;
		t = clamp(m * s + b, lo, hi); s = clamp(m * t - a, lo, hi);
		hitD = 0;
		Try1(i, j, s, t);
		Try1(i, j, -0.4, clamp(m * -0.4 + b, lo, hi)); Try1(i, j, clamp(m * -0.4 - a, lo, hi), -0.4);       // and at the belly of each: they are not sticks
		if (hitD >= 0) return;
		s = hitI; t = hitJ;
		double nx = qx[i] + ux[i] * s - qx[j] - ux[j] * t, ny = qy[i] + uy[i] * s - qy[j] - uy[j] * t, nz = qz[i] + uz[i] * s - qz[j] - uz[j] * t, d = sqrt(nx * nx + ny * ny + nz * nz);
		if (d < 0.001) { nx = 1; ny = nz = 0; } else { nx /= d; ny /= d; nz /= d; }
		double wi = Wide(s + PINCM), wj = Wide(t + PINCM);
		double ax = ux[i] * s - nx * wi, ay = uy[i] * s - ny * wi, az = uz[i] * s - nz * wi, cx = ux[j] * t + nx * wj, cy = uy[j] * t + ny * wj, cz = uz[j] * t + nz * wj;
		double p = min(-hitD, 1.0) * 0.4;
		if (pst[i] != 1) { pst[i] = 1; calm[i] = 0; } if (pst[j] != 1) { pst[j] = 1; calm[j] = 0; }
		qx[i] += nx * p; qy[i] += ny * p; qz[i] += nz * p; qx[j] -= nx * p; qy[j] -= ny * p; qz[j] -= nz * p;
		double px = vx[i] + oy[i] * az - oz[i] * ay - vx[j] - oy[j] * cz + oz[j] * cy, py = vy[i] + oz[i] * ax - ox[i] * az - vy[j] - oz[j] * cx + ox[j] * cz, pz = vz[i] + ox[i] * ay - oy[i] * ax - vz[j] - ox[j] * cy + oy[j] * cx;
		double vn = px * nx + py * ny + pz * nz;
		if (vn >= 0) return;
		double jn = -(vn < -0.3 ? 1.62 : 1.0) * vn / (Yields(i, ax, ay, az, nx, ny, nz) + Yields(j, cx, cy, cz, nx, ny, nz)), jx = nx * jn, jy = ny * jn, jz = nz * jn;
		px -= nx * vn; py -= ny * vn; pz -= nz * vn;
		double g = sqrt(px * px + py * py + pz * pz);
		if (g > 0.0001) { px /= g; py /= g; pz /= g; double jt = min(0.14 * jn, g / (Yields(i, ax, ay, az, px, py, pz) + Yields(j, cx, cy, cz, px, py, pz))); jx -= px * jt; jy -= py * jt; jz -= pz * jt; }
		Shove(i, jx, jy, jz, ax, ay, az); Shove(j, -jx, -jy, -jz, cx, cy, cz);
		Heard(jn, i);
	}
	void BallMeets(int i)
	{
		double rx = bx - qx[i], ry = by - qy[i], rz = bz - qz[i];
		if (rx * rx + ry * ry + rz * rz > 180) return;
		double s = clamp(rx * ux[i] + ry * uy[i] + rz * uz[i], 0.6 - PINCM, 13.5 - PINCM);
		double nx = rx - ux[i] * s, ny = ry - uy[i] * s, nz = rz - uz[i] * s, d = sqrt(nx * nx + ny * ny + nz * nz), w = Wide(s + PINCM), deep = w + BALLR - d;
		if (deep <= 0 || d < 0.001) return;
		nx /= d; ny /= d; nz /= d;                                      // from the pin to the ball
		if (pst[i] != 1) { pst[i] = 1; calm[i] = 0; }
		qx[i] -= nx * deep * 0.8; qy[i] -= ny * deep * 0.8; qz[i] -= nz * deep * 0.5; bx += nx * deep * 0.2; by += ny * deep * 0.2;
		double ax = ux[i] * s + nx * w, ay = uy[i] * s + ny * w, az = uz[i] * s + nz * w;
		double px = bvx - vx[i] - oy[i] * az + oz[i] * ay, py = bvy - vy[i] - oz[i] * ax + ox[i] * az, pz = bvz - vz[i] - ox[i] * ay + oy[i] * ax, vn = px * nx + py * ny + pz * nz;
		if (vn >= 0) return;
		double jn = -(vn < -0.3 ? 1.68 : 1.0) * vn / (Yields(i, ax, ay, az, nx, ny, nz) + 1 / BALLM), jx = nx * jn, jy = ny * jn, jz = nz * jn;
		px -= nx * vn; py -= ny * vn; pz -= nz * vn;
		double g = sqrt(px * px + py * py + pz * pz);
		if (g > 0.0001) { px /= g; py /= g; pz /= g; double jt = min(0.10 * jn, g / (Yields(i, ax, ay, az, px, py, pz) + 1 / BALLM)); jx -= px * jt; jy -= py * jt; jz -= pz * jt; }
		Shove(i, -jx, -jy, -jz, ax, ay, az);
		bvx += jx / BALLM; bvy += jy / BALLM;                            // (its weight keeps it on the boards)
		struck = true;
		Heard(jn, i);
	}
	// one tic of the ball on the lane: how its foot slides, and what the boards do about it
	void Skid(double rubs)
	{
		double sx = bvx - BALLR * bwy, sy = bvy + BALLR * bwx, s = sqrt(sx * sx + sy * sy);
		if (s > 3.5 * rubs)
		{
			sx = sx / s * rubs; sy = sy / s * rubs;
			bvx -= sx; bvy -= sy; bwx -= 2.5 * sy / BALLR; bwy += 2.5 * sx / BALLR;
		}
		else
		{
			double a = bvx - sx * 2 / 7, b = bvy - sy * 2 / 7, v = sqrt(a * a + b * b), slow = 0.0022;
			if (v < slow * 1.5) a = b = 0; else { a -= a / v * slow; b -= b / v * slow; }
			bvx = a; bvy = b; bwy = a / BALLR; bwx = -b / BALLR;
		}
	}
	void Part(double dt)
	{
		if (ballSt == 1)
		{
			bx += bvx * dt; by += bvy * dt;
			if (bz > BALLR || bvz > 0)
			{
				bvz -= PULL * dt; bz += bvz * dt;
				if (bz <= BALLR) { bz = BALLR; if (bvz < -0.5) { bvz *= -0.22; if (bvz < 0.2) bvz = 0; } else bvz = 0; }
			}
			if (abs(bx) > EDGE1 + 0.4 && by < LASTY && bz < BALLR + 1.5) { ballSt = 2; gutT = 0; bvy *= 0.92; }
			if (by > LASTY + 1) { ballSt = 3; ballT = 0; }
		}
		else if (ballSt == 2)
		{
			by += bvy * dt;
			double to = bx < 0 ? -22.0 : 22.0;
			bx += (to - bx) * min(1, 0.45 * dt); bz += (BALLR + TROUGH - bz) * min(1, 0.4 * dt);
			if (by > LASTY + 1) { ballSt = 3; ballT = 0; bvx = 0; }
		}
		else if (ballSt == 3)
		{
			bvz -= PULL * dt; bx += bvx * dt; by += bvy * dt; bz += bvz * dt;
			if (bz < BALLR + TROUGH) { bz = BALLR + TROUGH; bvz = 0; }
			if (by > CURTAIN - BALLR) { by = CURTAIN - BALLR; if (bvy > 0.6) thud1 = true; bvy *= -0.08; bvx *= 0.3; }
			if (abs(bx) > CHEEK - BALLR) { bx = clamp(bx, -CHEEK + BALLR, CHEEK - BALLR); bvx *= -0.3; }
		}
		if (by < -24 && ballSt < 3) { bool any = false; for (int i = 0; i < 10; i++) if (pst[i] == 1) any = true; if (!any) return; }
		for (int i = 0; i < 10; i++)
		{
			if (pst[i] != 1) continue;
			vz[i] -= PULL * dt;
			qx[i] += vx[i] * dt; qy[i] += vy[i] * dt; qz[i] += vz[i] * dt;
			double ax = (oy[i] * uz[i] - oz[i] * uy[i]) * dt, ay = (oz[i] * ux[i] - ox[i] * uz[i]) * dt, az = (ox[i] * uy[i] - oy[i] * ux[i]) * dt;
			ax += ux[i]; ay += uy[i]; az += uz[i];
			double l = max(0.001, sqrt(ax * ax + ay * ay + az * az));
			ux[i] = ax / l; uy[i] = ay / l; uz[i] = az / l;
		}
		if (ballSt == 1 || ballSt == 3) for (int i = 0; i < 10; i++) if (pst[i] != 3) BallMeets(i);
		for (int i = 0; i < 9; i++)
		{
			if (pst[i] == 3) continue;
			for (int j = i + 1; j < 10; j++) if (pst[j] != 3 && (pst[i] == 1 || pst[j] == 1)) Meets(i, j);
		}
		for (int i = 0; i < 10; i++) if (pst[i] == 1) Lies(i);
	}
	void Tic()                                                      // one tic of all of it
	{
		loudest = 0; loudAt = 0; knocks = 0; thud1 = false;
		double most = ballSt > 0 && ballSt < 4 ? sqrt(bvx * bvx + bvy * bvy + bvz * bvz) : 0;
		bool any = false;
		for (int i = 0; i < 10; i++) if (pst[i] == 1) { any = true; most = max(most, sqrt(vx[i] * vx[i] + vy[i] * vy[i] + vz[i] * vz[i]) + 5 * sqrt(ox[i] * ox[i] + oy[i] * oy[i] + oz[i] * oz[i])); }
		if (ballSt == 0 || ballSt == 4) { if (!any) return; }
		if (ballSt == 1 && bz <= BALLR + 0.05) Skid(by < OILTO ? OILY : DRY);
		int n = !any && by < -24 ? clamp(int(most / 3) + 1, 1, 6) : clamp(int(most / 0.5) + 2, 5, 26);
		double dt = 1.0 / n;
		for (int k = 0; k < n; k++) Part(dt);
		if (ballSt > 0) ballT++;
		if (ballSt == 2 && gutT < 100) gutT++;
		for (int i = 0; i < 10; i++)
		{
			if (pst[i] != 1) continue;
			double keep = qz[i] < 3.2 ? 0.97 : 0.996;                     // (lying, it rubs along; in the air nothing holds it)
			vx[i] *= keep; vy[i] *= keep; ox[i] *= keep; oy[i] *= keep; oz[i] *= keep;
			if (!(abs(qx[i]) < 200) || !(abs(qy[i]) < 300) || !(abs(qz[i]) < 200) || !(abs(ox[i]) + abs(oy[i]) + abs(oz[i]) < 30)) { pst[i] = 3; continue; }       // whatever happens, no number runs away
			if (qy[i] < -60) { pst[i] = 3; continue; }
			double v = abs(vx[i]) + abs(vy[i]) + abs(vz[i]), w = abs(ox[i]) + abs(oy[i]) + abs(oz[i]);
			if (uz[i] > 0.9985 && qz[i] > PINCM - 0.3 && v < 0.10 && w < 0.022) { if (++calm[i] > 5) Stood(i, qx[i], qy[i]); }
			else if (uz[i] < 0.7 && v < 0.12 && w < 0.05) { if (++calm[i] > 8) { pst[i] = 2; vx[i] = vy[i] = vz[i] = ox[i] = oy[i] = oz[i] = 0; } }
			else calm[i] = 0;
		}
	}
	bool Busy() { for (int i = 0; i < 10; i++) if (pst[i] == 1) return true; return false; }
	bool Up(int i) { return pst[i] < 2 && uz[i] > 0.93 && qz[i] > 4 && qy[i] < LASTY && abs(qx[i]) < EDGE1 + 0.5; }       // it still stands
	void Throw1(double x, double y, double z, double fx, double fy, double fz, double turns)      // the ball leaves the hand; turns: round its own way, radians a tic, plus is clockwise seen from behind
	{
		bx = x; by = y; bz = max(z, BALLR); bvx = fx; bvy = fy; bvz = fz;
		double v = max(0.001, sqrt(fx * fx + fy * fy));
		bwx = -fy / BALLR * 0.35 + turns * fx / v; bwy = fx / BALLR * 0.35 + turns * fy / v;
		ballSt = 1; ballT = 0; gutT = 0; struck = false;
	}
}

// ---- what bowling and ski ball share
// HOW A BALL LIES: its own two axes, turned by its spin, and the actor's three angles read back off them (pool.zs Spins and Show)
class RSQAS_Rolls play
{
	Vector3 px, qy; double wasA, wasP, wasR;
	void Set3(Vector3 a, Vector3 b) { px = a / max(a.Length(), 0.001); qy = b - px * (px dot b); qy = qy / max(qy.Length(), 0.001); }
	void Turn(Vector3 s, Actor g)                                   // radians, round s
	{
		double a = s.Length();
		if (a < 0.0005) return;
		Vector3 k = s / a;
		double c = cos(a * 57.2957795), n = sin(a * 57.2957795);
		Set3(px * c + (k cross px) * n + k * ((k dot px) * (1 - c)), qy * c + (k cross qy) * n + k * ((k dot qy) * (1 - c)));
		Show(g);
	}
	void Show(Actor g)
	{
		if (!g) return;
		double pm = asin(clamp(px.z, -1.0, 1.0)), an = abs(px.x) + abs(px.y) > 0.0001 ? atan2(px.y, px.x) : wasA;
		Vector3 y0 = (-sin(an), cos(an), 0), z0 = (-sin(pm) * cos(an), -sin(pm) * sin(an), cos(pm));
		double ro = atan2(qy dot z0, qy dot y0), pi1 = -pm;
		double one = abs(Actor.DeltaAngle(wasA, an)) + abs(Actor.DeltaAngle(wasP, pi1)) + abs(Actor.DeltaAngle(wasR, ro));
		double two = abs(Actor.DeltaAngle(wasA, an + 180)) + abs(Actor.DeltaAngle(wasP, 180 - pi1)) + abs(Actor.DeltaAngle(wasR, ro + 180));
		if (two < one) { an += 180; pi1 = 180 - pi1; ro += 180; }
		g.angle = an; g.pitch = pi1; g.roll = ro;
		wasA = an; wasP = pi1; wasR = ro;
	}
}
// WHAT A HAND WAS DOING when it let go: its last few steps, each shared out over the tics it took (a late frame is a hand that stands still and then leaps), and
// how fast the wrist was turning. The best two together of the last four: a hand has begun to stop by the time its fingers are open.
class RSQAS_Swing play
{
	Vector3 last, st[4]; double tw[4], lastRol, lastAng; int stale, many; bool any;
	void Fresh() { any = false; many = 0; stale = 0; }
	void Feed(Vector3 p, double rol, double facing)
	{
		if (any && (p - last).Length() < 0.0001 && stale < 12) { stale++; return; }
		int took = stale + 1;
		Vector3 d = (p - last) / took;
		// (a snap turn moves the hand without a swing; more than that in a tic is tracking lost)
		if (any && abs(Actor.DeltaAngle(lastAng, facing)) < 6 * took && d.Length() < 14)
		{
			for (int k = 3; k > 0; k--) { st[k] = st[k - 1]; tw[k] = tw[k - 1]; }
			st[0] = d; tw[0] = Actor.DeltaAngle(lastRol, rol) / took; many = min(4, many + 1);
		}
		any = true; stale = 0; last = p; lastRol = rol; lastAng = facing;
	}
	Vector3, double LetGo()
	{
		if (many < 1 || stale > 6) return (0, 0, 0), 0;
		if (many < 2) return st[0], tw[0];
		Vector3 best = (0, 0, 0); double turned = 0;
		for (int k = 0; k + 1 < many; k++) { Vector3 v = (st[k] + st[k + 1]) * 0.5; if (v.Length() > best.Length()) best = v; }
		for (int k = 0; k < many; k++) turned += tw[k] / many;
		return best, abs(turned) < 60 ? turned : 0;
	}
}
class RSQAS_RollToy : RSQAS_Toy
{
	const TALL2 = 1.2;
	RSQAS_HockeyBuzz buzz[2]; RSQAS_Swing swing[2];
	bool laid; double charge2; bool charging2;
	static Vector3 ToMap(Vector3 p) { return (p.x, p.y, p.z / TALL2); }
	static Vector3 ToTrue(Vector3 p) { return (p.x, p.y, p.z * TALL2); }
	// is the room there? Until its map has it these are not laid out
	static bool Floor0(double x, double y)
	{
		if (!level.IsPointInLevel((x, y, 8))) return false;
		double z = level.PointInSector((x, y)).floorplane.ZatPoint((x, y));
		return abs(z) < 1.5;
	}
	void Pulse(PlayerPawn mo, int h, double amp, int tics)          // (as pool.zs)
	{
		if (!mo || !mo.OverrideAttackPosDir || h < 0 || h > 1) return;
		if (!buzz[h]) buzz[h] = RSQAS_HockeyBuzz(Actor.Spawn("RSQAS_HockeyBuzz", mo.pos, NO_REPLACE));
		if (!buzz[h]) return;
		bool lefty = vr_control_scheme >= 10;
		buzz[h].feels = mo; buzz[h].left = h == 0 ? lefty : !lefty; buzz[h].amp = clamp(amp, 0.1, 1.0); buzz[h].total = buzz[h].tleft = tics;
	}
	void Sound1(Actor g, String s, double vol, double pit = 1.0) { if (g) g.A_StartSound(s, CHAN_AUTO, 0, clamp(vol, 0.05, 1.0), ATTN_NORM, pit + frandom[rsqastoy](-0.03, 0.03)); }
	void Rumble(Actor g, String s, double vol, double pit)          // a ball's roll: louder and higher the faster
	{
		if (!g) return;
		if (vol < 0.02) { g.A_StopSound(CHAN_BODY); return; }
		if (!g.IsActorPlayingSound(CHAN_BODY)) g.A_StartSound(s, CHAN_BODY, CHANF_LOOPING, vol, ATTN_NORM, pit);
		g.A_SoundVolume(CHAN_BODY, vol); g.A_SoundPitch(CHAN_BODY, pit);
	}
	static Vector3 HandUp(RSQAS_ToyHands h, int i)                  // the back of the hand
	{
		double a = h.ang[i], p = h.pit[i], r = h.rol[i];
		return (sin(p) * cos(a), sin(p) * sin(a), cos(p)) * cos(r) - (-sin(a), cos(a), 0) * sin(r);
	}
	// a hand is never as true as a lane is long: near to straight ahead its error is made smaller, and a real throw to the side stays one
	static double Straighter(double a, double k, double from, double to)
	{
		double u = clamp((abs(a) - from) / (to - from), 0.0, 1.0);
		return a * (k + (1 - k) * u * u * (3 - 2 * u));
	}
	override void Lay() { for (int i = 0; i < 2; i++) { buzz[i] = null; swing[i] = new("RSQAS_Swing"); swing[i].Fresh(); } laid = false; charging2 = false; }
	override void Wipe() { for (int i = 0; i < 2; i++) if (buzz[i]) buzz[i].Destroy(); laid = false; Super.Wipe(); }
}

// ---- A CARD: every throw, one after another
class RSQAS_BowlCard play
{
	int got[24], many;
	void Clear() { many = 0; }
	void Add(int n) { if (many < 21) got[many++] = clamp(n, 0, 10); }
	// which frame it is (0 to 9, 10 when it is over), which ball of it, and whether that ball has all ten before it
	int, int, bool Now()
	{
		int i = 0;
		for (int f = 0; f < 9; f++)
		{
			if (i >= many) return f, 0, true;
			if (got[i] == 10) { i++; continue; }
			if (i + 1 >= many) return f, 1, false;
			i += 2;
		}
		int k = many - i;
		if (k <= 0) return 9, 0, true;
		if (k == 1) return 9, 1, got[i] == 10;
		if (k == 2 && (got[i] == 10 || got[i] + got[i + 1] == 10)) return 9, 2, !(got[i] == 10 && got[i + 1] != 10);
		return 10, 0, true;
	}
	int At(int i) { return i < many ? got[i] : 0; }
	int Total()
	{
		int i = 0, t = 0;
		for (int f = 0; f < 10 && i < many; f++)
		{
			if (At(i) == 10) { t += 10 + At(i + 1) + At(i + 2); i++; }
			else if (At(i) + At(i + 1) == 10) { t += 10 + At(i + 2); i += 2; }
			else { t += At(i) + At(i + 1); i += 2; }
		}
		return t;
	}
}

class RSQAS_BowlLane play
{
	bool shut, taken;                                               // dark, and takes nothing; somebody else's
	bool wasShut, folks;                                            // (as it is drawn); the two who bowl here
	int num; double mid;
	RSQAS_BowlDeck deck;
	Actor bed, tubes, pit, bar, setter, pin[10], lamp[10]; double wasA[10], wasP[10];
	Array<Actor> marks;
	int ph, pt, after, ball, upWas, turn, quietT, crashT, shown;
	bool newRack, guard; double barZ;
	RSQAS_BowlCard card[2];
}
class RSQAS_BowlOne play                                          // one of the five balls
{
	Actor mo; RSQAS_Rolls lies; RSQAS_BowlDeck own;                 // own: for a lane that does not count
	int st, t, rest, where; Vector3 p, v; double turns;
}
class RSQAS_BowlMan play                                          // one of the two who bowl
{
	RSQAS_Puppet pup; int who, look, folk, mood, stance; double wild, fast, hook;
	Vector2 w, goal; double heading, facing;                        // facing: where he looks when he stands (cheer.zs)
	State drawnState; int drawnRot; TextureID drawnPic;
}

class RSQAS_BowlToy : RSQAS_RollToy
{
	const FOULY = 484.0; const HEADY = 1030.0; const LANETOP = 2.4; const NEARY = 476.0;
	const RETX = 978.0; const RETY = 449.0; const RACKTOP = 22.5;   // the return, and a ball's middle in its grooves
	const BOARDY = 633.6; const BOARDZ = 80.0;
	const BARFRONT = -5.6; const BARUP = 37.0; const BARDOWN = 2.7;
	const LIFTS = 26.0;                                             // how high the pins are taken out of the way
	const NBALL = 5; const BR = 3.6; const FALLG = 0.2689;
	enum EBallAt { AT_RACK, AT_HAND, AT_LOOSE, AT_LANE, AT_STRAY, AT_HOME, AT_FOLK }
	enum ELane { LN_WAIT, LN_ROLL, LN_BAR, LN_LIFT, LN_SWEEP, LN_LOWER, LN_CLEAR }
	enum EFolk { FK_IDLE, FK_FETCH, FK_GRAB, FK_WALK, FK_AIM, FK_RUN, FK_WATCH }

	RSQAS_BowlLane lane[4];
	RSQAS_BowlOne ball[5];
	Array<int> rack;                                                // which balls lie on the return, the first at its foot
	int held[2];                                                    // which ball a hand has, -1 none
	bool tookNow;
	RSQAS_BowlMan man[2];
	int apart;                                                      // so many tics yet the two are at something else, and nobody bowls (cheer.zs)
	int folkLane, fph, fpt, fturn, fball; double fx, fway, fspeed, fturns;

	static RSQAS_BowlToy Here()
	{
		let r = RSQAS_Toys(EventHandler.Find("RSQAS_Toys"));
		if (!r) return null;
		for (int i = 0; i < r.toys.Size(); i++) { let b = RSQAS_BowlToy(r.toys[i]); if (b && b.laid) return b; }
		return null;
	}
	// order.zs: this lane is out of order, or somebody else's. false: there is no such lane, or somebody is bowling on it
	override bool Mark(int n, bool s, bool t)
	{
		if (n < 0 || n > 3 || !lane[n] || lane[n].folks) return false;
		lane[n].shut = s; lane[n].taken = t;
		return true;
	}
	static double MidOf(int n) { static const double MIDS[] = { 884, 936, 1020, 1072 }; return MIDS[clamp(n, 0, 3)]; }

	// ---- LAID OUT
	override void Lay()
	{
		Super.Lay();
		if (!Floor0(RETX, RETY) || !Floor0(MidOf(0), 700) || !Floor0(MidOf(3), 700) || !Floor0(MidOf(1), 1060) || !Floor0(RETX, 380)) return;
		laid = true;
		Put("RSQAS_BowlHouse", (RETX, 774, 0)); Put("RSQAS_BowlReturn", (RETX, RETY, 0));
		Put("RSQAS_LaneArtLeft", (846, 745, 51.7)); Put("RSQAS_LaneArtRight", (1112, 745, 51.7)); Put("RSQAS_LaneArtOver", (RETX, 1020.6, 33.3));
		for (int k = -1; k <= 1; k++) Block(RETX, RETY + k * 19, 10, 18);
		Block(RETX, 1048, 16, 60);
		for (int n = 0; n < 4; n++)
		{
			if (!lane[n]) { lane[n] = new("RSQAS_BowlLane"); lane[n].num = n; lane[n].mid = MidOf(n); lane[n].deck = new("RSQAS_BowlDeck"); lane[n].card[0] = new("RSQAS_BowlCard"); lane[n].card[1] = new("RSQAS_BowlCard"); }
			let l = lane[n];
			l.bed = Put("RSQAS_BowlBed", (l.mid, 774, 0)); l.tubes = Put("RSQAS_BowlTubes", (l.mid, 774, 0)); l.pit = Put("RSQAS_BowlPit", (l.mid, 774, 0));
			Put("RSQAS_BowlBoard", (l.mid, BOARDY + 0.4, BOARDZ / TALL2));
			l.bar = Put("RSQAS_BowlBar", (l.mid, HEADY + BARFRONT, BARUP / TALL2)); l.setter = Put("RSQAS_BowlSetter", (l.mid, HEADY, 40)); 
			Block(l.mid, 1048, 26, 60);
			l.deck.Rack();
			for (int i = 0; i < 10; i++) { l.pin[i] = Put("RSQAS_BowlPin", (l.mid, HEADY, 0)); l.wasA[i] = l.wasP[i] = 0; ShowPin(l, i, 0); }
			l.marks.Clear();
			for (int i = 0; i < 10; i++) l.lamp[i] = null;
			l.ph = LN_WAIT; l.pt = 0; l.ball = -1; l.turn = 0; l.folks = false; l.guard = false; l.barZ = BARUP; l.shown = -1; l.quietT = l.crashT = 0; l.newRack = true;
			l.card[0].Clear(); l.card[1].Clear();
			if (l.bar) l.bar.bInvisible = true; if (l.setter) l.setter.bInvisible = true;
			Dark(l);
		}
		rack.Clear();
		for (int i = 0; i < NBALL; i++)
		{
			let b = new("RSQAS_BowlOne"); ball[i] = b;
			b.mo = Put("RSQAS_BowlBall", ToMap(Slot(i))); b.lies = new("RSQAS_Rolls"); b.own = new("RSQAS_BowlDeck");
			for (int k = 0; k < 10; k++) b.own.pst[k] = 3;
			if (b.mo) b.mo.frame = i;
			double a = frandom[rsqastoy](0, 360), e = frandom[rsqastoy](-40, 40);
			b.lies.Set3((cos(a) * cos(e), sin(a) * cos(e), sin(e)), (-sin(a), cos(a), 0.2)); b.lies.Show(b.mo);
			b.st = AT_RACK; b.p = Slot(i); b.v = (0, 0, 0); b.where = -1; rack.Push(i);
		}
		held[0] = held[1] = -1; fball = -1;
		Folks();
	}
	override void Wipe()
	{
		for (int s = 0; s < 2; s++) if (man[s] && man[s].pup) { man[s].pup.Wipe(); man[s].pup = null; }
		for (int n = 0; n < 4; n++) if (lane[n]) { Unmark(lane[n]); if (lane[n].folks) { lane[n].taken = false; lane[n].folks = false; } }
		Super.Wipe();
	}
	void Dark(RSQAS_BowlLane l)                                     // lit, or shut
	{
		l.wasShut = l.shut;
		if (l.bed) l.bed.frame = l.shut ? 1 : 0;
		if (l.tubes) l.tubes.frame = l.shut ? 4 : l.num;
		if (l.pit) l.pit.frame = l.shut ? 1 : 0;
		for (int i = 0; i < 10; i++) if (l.pin[i]) l.pin[i].bInvisible = l.shut || l.deck.pst[i] == 3;
		if (l.shut) Unmark(l); else { l.shown = -1; Lamps(l); Tally(l); }
	}

	// ---- THE BOARD OVER A LANE
	void Unmark(RSQAS_BowlLane l)
	{
		for (int i = 0; i < l.marks.Size(); i++) if (l.marks[i]) l.marks[i].Destroy();
		l.marks.Clear();
		for (int i = 0; i < 10; i++) if (l.lamp[i]) { l.lamp[i].Destroy(); l.lamp[i] = null; }
		l.shown = -1;
	}
	Actor Hang(RSQAS_BowlLane l, String pic, double x, double top, double wide, double high)
	{
		Write((l.mid, BOARDY, 0), 270);
		return page.Flat("graphics/rsqas/lanes/" .. pic .. ".png", x, top / TALL2, 0, wide, high / TALL2);
	}
	int Standing(RSQAS_BowlLane l) { int b = 0; for (int i = 0; i < 10; i++) if (l.deck.Up(i)) b |= 1 << i; return b; }
	void Lamps(RSQAS_BowlLane l)                                    // the ten pins: lit while they stand
	{
		int b = l.ph == LN_LOWER || l.ph == LN_CLEAR || l.ph == LN_WAIT || l.ph == LN_ROLL ? Standing(l) : l.shown;
		if (l.shut || b == l.shown) return;
		int r = 0, c = 0;
		for (int i = 0; i < 10; i++)
		{
			bool on = b & (1 << i);
			if (!l.lamp[i] || l.shown < 0 || on != ((l.shown & (1 << i)) != 0))
			{
				if (l.lamp[i]) l.lamp[i].Destroy();
				l.lamp[i] = Hang(l, on ? "RQLP1" : "RQLP0", -12.2 + (c - r * 0.5) * 4, BOARDZ + 14.5 + r * 3.5, 3, 3);
			}
			if (++c > r) { r++; c = 0; }
		}
		l.shown = b;
	}
	void Tally(RSQAS_BowlLane l)                                    // the count, and what fell in each frame
	{
		for (int i = 0; i < l.marks.Size(); i++) if (l.marks[i]) l.marks[i].Destroy();
		l.marks.Clear();
		let c = l.card[l.folks ? l.turn : 0];
		if (l.shut || c.many < 1) return;
		String s = String.Format("%d", c.Total());
		for (int i = 0; i < int(s.Length()); i++) l.marks.Push(Hang(l, String.Format("RQLA%c", s.ByteAt(i)), 19 - (int(s.Length()) - i) * 6, BOARDZ + 24.8, 5, 11));
		int i = 0;
		for (int f = 0; f < 10 && i < c.many; f++)
		{
			int most = f == 9 ? 3 : c.got[i] == 10 ? 1 : 2, left = 10;
			for (int k = 0; k < most && i < c.many; k++)
			{
				int g = c.got[i++];
				String m = String.Format("RQLA%d", g);
				if (g == 0) m = "RQLAD"; else if (g == left) m = left == 10 && (k == 0 || f == 9) ? "RQLAX" : "RQLAS";
				left -= g; if (left <= 0) left = 10;
				l.marks.Push(Hang(l, m, -19.7 + f * 3.8 + (most == 1 ? 0.95 : k * 1.8), BOARDZ + 7.0, 1.6, 3.6));
			}
		}
	}

	// ---- THE PINS AND THE MACHINE BEHIND THEM
	void ShowPin(RSQAS_BowlLane l, int i, double up)
	{
		let g = l.pin[i]; let d = l.deck;
		if (!g) return;
		g.bInvisible = l.shut || d.pst[i] == 3;
		double a = abs(d.ux[i]) + abs(d.uy[i]) > 0.0005 ? atan2(d.uy[i], d.ux[i]) : l.wasA[i], p = acos(clamp(d.uz[i], -1.0, 1.0));
		if (abs(Actor.DeltaAngle(l.wasA[i], a)) > 90) { a += 180; p = -p; }          // (the same lean said the other way: it never whirls about as it totters)
		g.angle = a; g.pitch = p; l.wasA[i] = a; l.wasP[i] = p;
		g.SetOrigin((l.mid + d.qx[i], HEADY + d.qy[i], (LANETOP + d.qz[i] + up) / TALL2), true);
	}
	void BarTo(RSQAS_BowlLane l, double y, double z)
	{
		l.barZ = z;
		if (!l.bar) return;
		l.bar.bInvisible = z > BARUP - 0.5;
		l.bar.SetOrigin((l.mid, HEADY + y, z / TALL2), true);
	}
	void PlateTo(RSQAS_BowlLane l, double up)                       // the plate the pins hang in: `up` over where it holds them on the boards
	{
		if (!l.setter) return;
		l.setter.bInvisible = up >= LIFTS;
		l.setter.SetOrigin((l.mid, HEADY, (LANETOP + 16.0 + up) / TALL2), true);
	}
	static double Ease(double u) { u = clamp(u, 0.0, 1.0); return u * u * (3 - 2 * u); }
	void PinNoise(RSQAS_BowlLane l)
	{
		let d = l.deck;
		if (l.crashT > 0) l.crashT--;
		if (l.quietT > 0) l.quietT--;
		if (d.thud1) Sound1(ball[l.ball].mo, "rsqas/lane_pit", 0.3 + abs(d.bvy) * 0.1 + 0.3);
		double hard = d.loudest;
		if (hard < 0.12) return;
		if (d.struck && !l.crashT && hard > 3.0 && l.upWas == 1023) { l.crashT = 40; Sound1(l.pin[d.loudAt], "rsqas/lane_crash", 0.45 + hard * 0.06); return; }
		if ((l.crashT > 10 && hard < 2.5) || (l.quietT > 0 && hard < 2.0)) return;
		l.quietT = 2;
		Sound1(l.pin[d.loudAt], hard < 0.7 ? "rsqas/lane_pin1" : hard < 2.2 ? "rsqas/lane_pin2" : "rsqas/lane_pin3", 0.18 + hard * 0.2);
	}
	void StepLane(RSQAS_BowlLane l)
	{
		if (l.shut != l.wasShut) Dark(l);
		if (l.ph == LN_WAIT)                                            // at rest: only the bar, if a ball comes that is not for it
		{
			double z = l.guard ? BARDOWN : BARUP;
			if (l.barZ != z) { if (l.guard && l.barZ == BARUP) Sound1(l.bar, "rsqas/lane_bar", 0.6); BarTo(l, BARFRONT, l.barZ + clamp(z - l.barZ, -4.0, 3.0)); }
			return;
		}
		let d = l.deck;
		l.pt++;
		switch (l.ph)
		{
		case LN_ROLL:
			{
				d.Tic();
				let b = ball[l.ball];
				Rides(b, d, l.mid);
				for (int i = 0; i < 10; i++) if (d.pst[i] == 1 || (d.calm[i] && d.pst[i] != 3)) ShowPin(l, i, 0);
				PinNoise(l);
				if (d.ballSt == 2 && d.gutT == 1) { Sound1(b.mo, "rsqas/lane_gutter", 0.8); Tell(l.num, 3, !l.folks); }
				double v = abs(d.bvx) + abs(d.bvy);
				if (d.ballSt == 1 && v < 0.04) d.ballSt = 4;                    // it has come to rest on the boards: the bar takes it too
				if (d.ballSt >= 3 || d.struck) l.after++;
				if (l.after % 4 == 1) Lamps(l);
				if ((d.ballSt >= 3 && l.after > 26 && !d.Busy()) || l.after > 150 || l.pt > 1500) Counted(l);
			}
			break;
		case LN_BAR:
			if (l.pt == 1) Sound1(l.bar, "rsqas/lane_bar", 0.8);
			BarTo(l, BARFRONT, BARUP + (BARDOWN - BARUP) * Ease(l.pt / 13.0));
			if (l.pt >= 14) { l.pt = 0; l.ph = l.newRack ? LN_SWEEP : LN_LIFT; }
			break;
		case LN_LIFT:                                                   // the ones that stand are taken up out of the way
			{
				double u = l.pt < 12 ? 0 : LIFTS * Ease((l.pt - 12) / 16.0);
				PlateTo(l, l.pt < 12 ? LIFTS * (1 - Ease(l.pt / 11.0)) : u);
				if (l.pt >= 12) for (int i = 0; i < 10; i++) if (l.shown & (1 << i)) ShowPin(l, i, u);
				if (l.pt >= 28) { l.ph = LN_SWEEP; l.pt = 0; }
			}
			break;
		case LN_SWEEP:
			{
				double y = l.pt <= 24 ? BARFRONT + 46 * Ease(l.pt / 24.0) : BARFRONT + 46 * (1 - Ease((l.pt - 24) / 16.0));
				BarTo(l, y, BARDOWN);
				if (l.pt <= 24) Sweep(l, y);
				if (l.pt == 25) { Homeward(l.ball); l.ball = -1; for (int i = 0; i < 10; i++) if (l.newRack || !(l.shown & (1 << i))) { d.pst[i] = 3; ShowPin(l, i, 0); } }
				if (l.pt >= 40)
				{
					if (l.newRack) { d.Rack(); l.shown = -1; NextCard(l); }
					l.ph = LN_LOWER; l.pt = 0;
					for (int i = 0; i < 10; i++) if (d.pst[i] != 3) { d.Stood(i, d.qx[i], d.qy[i]); ShowPin(l, i, LIFTS); }
					Lamps(l);
				}
			}
			break;
		case LN_LOWER:
			{
				double u = l.pt <= 20 ? LIFTS * (1 - Ease(l.pt / 20.0)) : LIFTS * Ease((l.pt - 22) / 14.0);
				PlateTo(l, u);
				if (l.pt <= 20) for (int i = 0; i < 10; i++) if (d.pst[i] != 3) ShowPin(l, i, u);
				if (l.pt == 20) Sound1(l.setter, "rsqas/lane_set", 0.8);
				if (l.pt >= 36) { l.ph = LN_CLEAR; l.pt = 0; }
			}
			break;
		case LN_CLEAR:
			BarTo(l, BARFRONT, BARDOWN + (BARUP - BARDOWN) * Ease(l.pt / 10.0));
			if (l.pt >= 10) { l.ph = LN_WAIT; l.pt = 0; d.ballSt = 0; d.struck = false; }
			break;
		}
	}
	void Sweep(RSQAS_BowlLane l, double y)                          // what the bar pushes before it: the fallen, the ball, and at a frame's end the ones still up
	{
		let d = l.deck;
		for (int i = 0; i < 10; i++)
		{
			if (d.pst[i] == 3 || (!l.newRack && (l.shown & (1 << i)))) continue;
			double reach = 1.6 + 5.6 * abs(d.uy[i]), into = y + reach - d.qy[i];
			if (into <= 0) continue;
			d.qy[i] += into;
			if (d.uz[i] > 0.15) { double t = min(80, acos(clamp(d.uz[i], -1.0, 1.0)) + into * 14); d.ux[i] = 0; d.uy[i] = -sin(t); d.uz[i] = cos(t); d.qz[i] = max(2.0, 5.6 * cos(t) + sin(t)); }        // pushed at its foot it falls back over the bar's top
			if (d.qy[i] > 36) d.qz[i] = max(0, d.qz[i] - 0.8);
			if (d.qy[i] > 43) d.pst[i] = 3;
			ShowPin(l, i, 0);
		}
		if (l.ball >= 0 && d.ballSt != 3 && d.by < y + 4.4 && d.by > -8) { d.by = y + 4.4; Rides(ball[l.ball], d, l.mid); }
	}
	void Counted(RSQAS_BowlLane l)                                  // what fell goes on the card, and what comes next
	{
		int now = Standing(l) & l.upWas, n = 0;
		for (int i = 0; i < 10; i++) if ((l.upWas & (1 << i)) && !(now & (1 << i))) n++;
		l.shown = -1; Lamps(l); l.shown = now;
		let c = l.card[l.folks ? l.turn : 0];
		c.Add(n); Tally(l);
		int f, k; bool full; [f, k, full] = c.Now();
		l.newRack = full;
		if (l.ball >= 0) Rumble(ball[l.ball].mo, "rsqas/lane_roll", 0, 1);
		l.ph = LN_BAR; l.pt = 0;
		if (l.folks) Cheer(n, now == 0);
		if (now == 0) Tell(l.num, l.upWas == 1023 ? 1 : 2, !l.folks);
	}
	void Tell(int n, int how, bool his) { for (int i = 0; i < room.toys.Size(); i++) if (room.toys[i]) room.toys[i].Bowled(n, how, his); }
	void NextCard(RSQAS_BowlLane l)                                 // at two on a lane, the other one's turn when a frame is done
	{
		if (!l.folks) return;
		int f, k; bool full; [f, k, full] = l.card[l.turn].Now();
		if (k == 0) l.turn = 1 - l.turn;
		Tally(l);
	}

	// ---- THE BALLS
	static Vector3 Slot(int k) { return (RETX + (k % 2 ? -3.7 : 3.7), 426.4 + k * 6.6, RACKTOP); }
	void Rides(RSQAS_BowlOne b, RSQAS_BowlDeck d, double mid)       // a ball on a lane is where the reckoning has it
	{
		b.p = (mid + d.bx, HEADY + d.by, LANETOP + d.bz);
		if (b.mo) { b.mo.SetOrigin(ToMap(b.p), true); b.mo.bInvisible = d.ballSt == 3 && d.ballT > 40; }
		if (d.ballSt == 2) b.lies.Turn((-d.bvy / BR, 0, 0), b.mo); else b.lies.Turn((d.bwx, d.bwy, 0), b.mo);
		double v = sqrt(d.bvx * d.bvx + d.bvy * d.bvy);
		Rumble(b.mo, "rsqas/lane_roll", d.ballSt < 3 && d.bz < BR + 0.6 ? clamp(v / 8, 0.0, 0.9) : 0, 0.66 + v * 0.055);
	}
	void Homeward(int i)                                            // down behind, and it comes up the return a while later
	{
		if (i < 0) return;
		let b = ball[i];
		b.st = AT_HOME; b.t = 0; b.where = -1;
		if (b.mo) { b.mo.A_StopSound(CHAN_BODY); b.mo.bInvisible = true; }
	}
	int LaneAt(double x, double wide) { for (int n = 0; n < 4; n++) if (abs(x - MidOf(n)) < wide) return n; return -1; }
	void Down(int i, int n)                                         // over the foul line, onto lane n
	{
		let b = ball[i]; let l = lane[n];
		bool his = !l.shut && !l.taken && l.ph == LN_WAIT && l.barZ == BARUP, theirs = l.folks && fball == i && l.ph == LN_WAIT;
		let d = his || theirs ? l.deck : b.own;
		d.Throw1(b.p.x - l.mid, FOULY - HEADY + 0.1, b.p.z - LANETOP, b.v.x, max(b.v.y, 1.2), b.v.z, b.turns);
		if (!his && !theirs) { b.st = AT_STRAY; b.where = n; b.t = 0; if (!l.shut && l.ph == LN_WAIT) l.guard = true; return; }
		int f, k; bool full; [f, k, full] = l.card[his ? 0 : l.turn].Now();
		if (f == 10) { l.card[0].Clear(); l.card[1].Clear(); Tally(l); }                // the last game is over: a fresh card
		b.st = AT_LANE; b.where = n;
		l.ball = i; l.upWas = Standing(l); l.ph = LN_ROLL; l.pt = l.after = 0; l.crashT = l.quietT = 0;
	}
	void Stray(int i)                                               // down a lane that does not count: against its bar, or away into the dark
	{
		let b = ball[i]; let d = b.own; let l = lane[b.where];
		b.t++;
		d.Tic(); Rides(b, d, l.mid);
		if (d.ballSt == 2 && d.gutT == 1) { Sound1(b.mo, "rsqas/lane_gutter", 0.8); Tell(l.num, 3, true); }
		bool stops = !l.shut && d.by > BARFRONT - BR - 1;
		if (stops) Sound1(b.mo, "rsqas/lane_pit", 0.6);
		if (!stops && d.ballSt < 3 && b.t < 1500 && abs(d.bvx) + abs(d.bvy) > 0.04) return;
		d.ballSt = 0;
		Homeward(i);
		bool more = false;
		for (int k = 0; k < NBALL; k++) if (ball[k].st == AT_STRAY && ball[k].where == l.num) more = true;
		if (!more) l.guard = false;
	}
	void Loose(int i)                                               // through the air, or over the floor before the lanes
	{
		let b = ball[i];
		double most = b.v.Length();
		int n = clamp(int(most / 1.2) + 1, 1, 12);
		double dt = 1.0 / n;
		for (int k = 0; k < n; k++)
		{
			b.v.z -= FALLG * dt; b.p += b.v * dt;
			double low = BR + (b.p.y > NEARY ? LANETOP * min(1, (b.p.y - NEARY) / (FOULY - NEARY)) : 0);
			if (b.p.z < low)
			{
				if (b.v.z < -1.0) { Sound1(b.mo, "rsqas/lane_drop", 0.1 - b.v.z * 0.22); b.v.z *= -0.24; } else b.v.z = 0;
				b.p.z = low;
				b.v.x *= 1 - 0.006 * dt; b.v.y *= 1 - 0.006 * dt;
			}
			if (b.p.y >= FOULY)
			{
				int at = LaneAt(b.p.x, 21);
				if (at >= 0 && b.v.y > 0) { Down(i, at); return; }
				b.p.y = FOULY - 0.1; b.v.y = -abs(b.v.y) * 0.3;
			}
			// the walls, and the return itself
			if (b.p.x < 646 || b.p.x > 1106) { b.p.x = clamp(b.p.x, 646, 1106); b.v.x *= -0.4; }
			if (b.p.y < 270) { b.p.y = 270; b.v.y *= -0.4; }
			double ox = b.p.x - RETX, oy = b.p.y - RETY;
			if (abs(ox) < 9 + BR && abs(oy) < 30 + BR && b.p.z < 20)
			{
				if (30 + BR - abs(oy) < 9 + BR - abs(ox)) { b.p.y = RETY + (oy < 0 ? -30 - BR : 30 + BR); b.v.y *= -0.3; } else { b.p.x = RETX + (ox < 0 ? -9 - BR : 9 + BR); b.v.x *= -0.3; }
			}
		}
		if (b.p.z < BR + LANETOP + 0.1) b.lies.Turn((-b.v.y / BR, b.v.x / BR, 0), b.mo);
		if (b.mo) b.mo.SetOrigin(ToMap(b.p), true);
		double v = sqrt(b.v.x * b.v.x + b.v.y * b.v.y);
		Rumble(b.mo, "rsqas/lane_roll", b.v.z == 0 && v > 0.3 ? clamp(v / 10, 0.0, 0.7) : 0, 0.62 + v * 0.05);
		b.t++;
		b.rest = v < 0.12 && b.v.z == 0 ? b.rest + 1 : 0;
		if (b.rest > 0) { b.v.x = 0; b.v.y = 0; }
		if (b.rest > 280 || b.t > 1400) Homeward(i);                      // nobody has picked it up
	}
	void Balls()
	{
		for (int k = 0; k < rack.Size(); k++)                          // the ones on the return roll down to the lowest free place
		{
			let b = ball[rack[k]];
			Vector3 to = Slot(k), d = to - b.p;
			double l = d.Length();
			if (l < 0.01) continue;
			double go = min(l, b.where == -2 ? 0.75 : 0.5);
			d = d / l;
			b.p += d * go;
			b.lies.Turn((-d.y * go / BR, d.x * go / BR, 0), b.mo);
			if (b.mo) b.mo.SetOrigin(ToMap(b.p), true);
			if (l <= go) { b.p = to; if (b.where == -2 && k > 0) Sound1(b.mo, "rsqas/pool_click1", 0.25, 0.55); b.where = -1; }
		}
		for (int i = 0; i < NBALL; i++)
		{
			let b = ball[i];
			if (b.st == AT_LOOSE) Loose(i);
			else if (b.st == AT_STRAY) Stray(i);
			else if (b.st == AT_HOME)
			{
				if (++b.t == 76 && b.mo) { b.mo.SetOrigin(ToMap((RETX, 472, RACKTOP)), false); b.mo.A_StartSound("rsqas/lane_return", CHAN_AUTO); }
				if (b.t < 110) continue;
				b.st = AT_RACK; b.p = (RETX, 472, RACKTOP); b.where = -2; b.rest = 0; rack.Push(i);
				if (b.mo) { b.mo.SetOrigin(ToMap(b.p), false); b.mo.bInvisible = false; }
			}
		}
	}
	void OffRack(int i) { for (int k = rack.Size() - 1; k >= 0; k--) if (rack[k] == i) rack.Delete(k); }

	// ---- HIM
	void Him(RSQAS_ToyHands h)
	{
		tookNow = false;
		double gone = (h.mo.pos.xy - (RETX, RETY)).Length();
		for (int i = 0; i < 2; i++)
		{
			if (held[i] >= 0) { Holds(h, i, gone); continue; }
			if (!h.good[i] || gone > 300) continue;
			int best = -1; double near = h.vr ? 6.2 : 6.0;
			for (int k = 0; k < NBALL; k++)
			{
				if (ball[k].st != AT_RACK && ball[k].st != AT_LOOSE) continue;
				double o = h.Off(i, ToMap(ball[k].p));
				if (o < near) { near = o; best = k; }
			}
			if (best < 0) continue;
			h.Want(i);
			if (!h.press[i]) continue;
			let b = ball[best];
			OffRack(best);
			b.st = AT_HAND; b.where = -1; b.t = b.rest = 0; held[i] = best; tookNow = true; charging2 = false;
			swing[i].Fresh();
			if (b.mo) b.mo.A_StopSound(CHAN_BODY);
			Pulse(h.mo, i, 0.35, 2); Sound1(b.mo, "rsqas/pool_click1", 0.3, 0.6);
		}
	}
	void Holds(RSQAS_ToyHands h, int i, double gone)
	{
		let b = ball[held[i]];
		h.Want(i);
		if (gone > 330) { Homeward(held[i]); held[i] = -1; return; }          // he has walked off with it: it is back on the return soon
		if (!h.good[i]) return;
		if (!h.vr) { Looks(h, b); return; }
		// it hangs from his fingers, its holes toward his palm
		Vector3 up = HandUp(h, i), at = ToTrue(h.palm[i]) + h.way[i] * 1.0 - up * 2.9;
		at.z = max(at.z, BR);
		b.p = at;
		b.lies.Set3(h.way[i], up cross h.way[i]); b.lies.Show(b.mo);
		if (b.mo) b.mo.SetOrigin(ToMap(at), true);
		h.Hold(i, "grip", h.palm[i], true);
		swing[i].Feed(at, h.rol[i], h.mo.angle);
		if (h.grip[i]) return;
		// HE LETS GO
		Vector3 v; double turned; [v, turned] = swing[i].LetGo();
		held[i] = -1;
		b.st = AT_LOOSE; b.t = b.rest = 0; b.turns = 0;
		double flat = sqrt(v.x * v.x + v.y * v.y), a = atan2(v.x, max(v.y, 0.001));       // from straight down the lanes, plus is to the right
		if (v.y > 0.5 && abs(a) < 50 && at.y > 370)
		{
			a = Straighter(a, 0.3, 7, 24); flat = clamp(flat * 1.6, 2.6, 11.0);
			b.v = (sin(a) * flat, cos(a) * flat, clamp(v.z * 0.6, -2.0, 1.2));
			if (abs(turned) > 2.5) b.turns = clamp(turned * 0.0192, -0.9, 0.9);          // (degrees a tic; the wrist's turn is the ball's, a little more)
			Pulse(h.mo, i, 0.25 + flat * 0.04, 3);
		}
		else b.v = v.Length() > 6 ? v * (6 / v.Length()) : v;
	}
	void Looks(RSQAS_ToyHands h, RSQAS_BowlOne b)                   // without a headset: held low before him, along his look
	{
		Vector2 f = (cos(h.mo.angle), sin(h.mo.angle));
		double back = charging2 ? charge2 * 13 : 0, eyeZ = h.mo.player.viewz * TALL2;
		Vector3 at = (h.mo.pos.x + f.x * (20 - back) + f.y * 8, h.mo.pos.y + f.y * (20 - back) - f.x * 8, max(BR, eyeZ - 30 - back * 0.2));
		b.p = at;
		b.lies.Set3((f.x, f.y, 0), (-f.y, f.x, 0)); b.lies.Show(b.mo);
		if (b.mo) b.mo.SetOrigin(ToMap(at), true);
		if (h.press[0] && !tookNow)
		{
			for (int k = 0; k < 5; k++) if (h.Off(0, ToMap(Slot(k))) < 6)       // use on the return again: he puts it back
			{
				b.st = AT_RACK; b.where = -1; rack.Push(held[0]); held[0] = -1; charging2 = false; Sound1(b.mo, "rsqas/pool_click1", 0.3, 0.6);
				return;
			}
			charging2 = true; charge2 = 0;
		}
		if (!charging2) return;
		if (h.grip[0]) { charge2 = min(1, charge2 + 1 / 45.0); return; }
		charging2 = false; held[0] = -1;
		double s = 3.0 + 7.0 * charge2;
		b.st = AT_LOOSE; b.t = b.rest = 0; b.turns = 0;
		b.p = (h.mo.pos.x + f.x * 20, h.mo.pos.y + f.y * 20, BR + 2); b.v = (f.x * s, f.y * s, 0);
	}

	// ---- THE TWO WHO BOWL
	void Folks()
	{
		folkLane = -1; fph = FK_IDLE; fpt = 0; fturn = 0; fball = -1;
		int first = Random[rsqastoy](0, 1) ? 3 : 0;
		for (int k = 0; k < 2 && folkLane < 0; k++) { int n = k ? 3 - first : first; if (!lane[n].shut && !lane[n].taken) folkLane = n; }
		if (folkLane < 0) return;
		lane[folkLane].taken = lane[folkLane].folks = true; lane[folkLane].turn = 0;
		let c = RSQAS_Cast.Tonight();
		for (int s = 0; s < 2; s++)
		{
			if (!man[s]) man[s] = new("RSQAS_BowlMan");
			let m = man[s];
			RSQAS_Person p = m.folk >= 0 && m.who > 0 ? RSQAS_Cast.Him(m.folk) : null;       // (laid out again: the same two)
			if (!p && c) { int id = c.Pick(RSQAS_Cast.POOL, -1); if (id >= 0) { p = c.folk[id]; p.place = RSQAS_Cast.PLACES; } }        // busy: nobody else asks for him
			Comes(s, p);
		}
		// one of them can do it
		if (abs(man[0].wild - man[1].wild) < 2.2) { int s = man[0].wild < man[1].wild ? 1 : 0; man[s].wild += 3.5; }
	}
	Vector2 Waits(int s) { double x = MidOf(folkLane), o = folkLane == 0 ? -1 : 1; return (x + (s ? 14 : -10) + o * 3, s ? 392 : 402); }
	void Comes(int s, RSQAS_Person p)
	{
		let m = man[s];
		m.folk = p ? p.id : -1;
		m.who = p ? RSQAS_HockeyToy.KindOf(p.kind) : Random[rsqastoy](1, 3);
		for (int k = 0; k < 8 && !RSQAS_HockeyToy.There(m.who); k++) m.who = 1 + k % 3;
		m.look = p ? p.tier : 1; m.mood = m.stance = 0; m.drawnState = null; m.drawnRot = -1;
		double own = p ? ((p.id * 29 + 7) % 10) / 9.0 : frandom[rsqastoy](0, 1);
		m.wild = 0.9 + 7.0 * own * own * RSQAS_HockeyToy.Nature(p, 0);     // how far off he is by the time it is at the pins
		m.fast = 5.6 + RSQAS_HockeyToy.Skill(m.who, 3) * 3.0 + own; m.hook = own < 0.55 ? 0.22 : 0;
		m.w = m.goal = Waits(s); m.heading = m.facing = 90;
		m.pup = RSQAS_Puppet.Make(RSQAS_HockeyToy.Kind(m.who), (m.w.x, m.w.y, 0), 1.0);
		if (!m.pup || !m.pup.mo) return;
		let g = m.pup.mo;
		double tallNow = 0;
		if (g.picnum.IsValid()) { Vector2 sz = TexMan.GetScaledSize(g.picnum); tallNow = sz.y * g.scale.y; }
		if (tallNow > 8) { double f = RSQAS_HockeyToy.Skill(m.who, 5) / tallNow; g.scale = (g.scale.x * f * (p ? p.wide : 1.0), g.scale.y * f * (p ? p.high : 1.0)); }
	}
	void Mood(int s, StateLabel l, int tics) { let m = man[s]; if (m.pup && m.pup.Go(m.pup.Of(l))) { m.mood = tics; m.stance = 0; } }
	void Cheer(int n, bool none) { if (n >= 9 || none) Mood(fturn, "Missile", 16); else if (n < 3) Mood(fturn, "Pain", 18); }
	static double Bell() { double t = 0; for (int i = 0; i < 6; i++) t += frandom[rsqastoy](-1, 1); return t * 0.7071; }
	void Aims(RSQAS_BowlMan m, RSQAS_BowlLane l)                    // where he stands, where he sends it, and how
	{
		int b = Standing(l), first = -1; double sum = 0; int many = 0;
		for (int i = 0; i < 10; i++) if (b & (1 << i)) { if (first < 0) first = i; }
		if (first < 0) first = 0;
		for (int i = 0; i < 10; i++) if ((b & (1 << i)) && abs(l.deck.SpotX(i) - l.deck.SpotX(first)) < 7) { sum += l.deck.SpotX(i); many++; }
		double to = b == 1023 ? (m.hook > 0 ? -2.4 : 2.4) : many ? sum / many : 0;
		fspeed = clamp(m.fast + frandom[rsqastoy](-0.5, 0.5), 4.5, 10.0); fturns = b == 1023 ? m.hook : 0;
		fx = clamp(to * 0.4 + (fturns > 0 ? -5 : 0) + frandom[rsqastoy](-2, 2), -11.0, 11.0);
		double drift = 0;
		if (fturns > 0)                                                 // he knows how much his own hook takes: rolled once in his head
		{
			let d = ball[fball].own;
			d.Throw1(0, FOULY - HEADY, 3.6, 0, fspeed, 0, fturns);
			for (int k = 0; k < 200 && d.ballSt == 1 && d.by < -6; k++) d.Tic();
			drift = d.bx; d.ballSt = 0;
		}
		double miss = Bell() * m.wild + (Random[rsqastoy](0, 99) < m.wild * 3 ? frandom[rsqastoy](-14, 14) : 0);
		fway = atan2(to - drift - fx + miss, HEADY - FOULY);
	}
	void Bowlers(PlayerPawn mo)
	{
		if (folkLane < 0) return;
		let l = lane[folkLane];
		if (l.shut)                                                     // their lane has gone dark: they go and find another
		{
			if (fball >= 0) { if (ball[fball].st == AT_FOLK) Homeward(fball); fball = -1; }
			l.taken = l.folks = false;
			for (int s = 0; s < 2; s++) if (man[s].pup) man[s].pup.Wipe();
			Folks();
			if (folkLane < 0) return;
			l = lane[folkLane];
		}
		if (apart > 0 && (fball < 0 || ball[fball].st != AT_FOLK)) { apart--; for (int s = 0; s < 2; s++) Moves(s, mo); return; }
		fpt++;
		let m = man[fturn];
		double side1 = folkLane == 0 ? -1 : 1;
		bool there1 = (m.w - m.goal).Length() < 0.6;
		switch (fph)
		{
		case FK_IDLE:
			fturn = l.turn;
			man[0].goal = Waits(0); man[1].goal = Waits(1);
			if (fpt > 40 && l.ph == LN_WAIT && rack.Size() > 0) { fph = FK_FETCH; fpt = 0; }
			break;
		case FK_FETCH:
			m.goal = (RETX + side1 * 24, 436);
			if (rack.Size() < 1) { fph = FK_IDLE; fpt = 0; break; }
			if ((mo.pos.xy - m.goal).Length() < 22 && fpt < 300) { m.goal = m.w; break; }      // he is standing there: it waits a while
			if ((m.w - m.goal).Length() < 0.6) { fph = FK_GRAB; fpt = 0; }
			break;
		case FK_GRAB:
			if (fpt < 12) break;
			fball = -1;
			for (int k = rack.Size() - 1; k >= 0 && fball < 0; k--) if (ball[rack[k]].where == -1) fball = rack[k];
			if (fball < 0) { fph = FK_IDLE; fpt = 0; break; }
			OffRack(fball); ball[fball].st = AT_FOLK; ball[fball].where = -1; Sound1(ball[fball].mo, "rsqas/pool_click1", 0.3, 0.6);
			Aims(m, l);
			m.goal = (l.mid + fx - 8, 412);
			fph = FK_WALK; fpt = 0;
			break;
		case FK_WALK: if (there1 || fpt > 260) { m.w = m.goal; fph = FK_AIM; fpt = 0; } break;
		case FK_AIM:
			if ((abs(mo.pos.x - l.mid) < 22 && mo.pos.y > 420) && fpt < 500) break;             // he is on the lane: nobody bowls at him
			if (fpt > 34 && l.ph == LN_WAIT && !l.guard && l.barZ == BARUP) { fph = FK_RUN; fpt = 0; }
			break;
		case FK_RUN:
			if (fpt == 30) Mood(fturn, "Missile", 14);
			if (fpt >= 36)
			{
				let b = ball[fball];
				b.p = (l.mid + fx, FOULY + 0.1, LANETOP + BR + 0.8); b.v = (sin(fway) * fspeed, cos(fway) * fspeed, 0); b.turns = fturns;
				Down(fball, folkLane);
				if (l.ball != fball) fball = -1;
				fph = FK_WATCH; fpt = 0;
			}
			break;
		case FK_WATCH:
			if (l.ph != LN_ROLL && l.ph != LN_BAR) m.goal = Waits(fturn);
			if (l.ph == LN_WAIT && fpt > 30) { fball = -1; fph = FK_IDLE; fpt = 0; }
			break;
		}
		for (int s = 0; s < 2; s++) Moves(s, mo);
		if (fball >= 0 && ball[fball].st == AT_FOLK) Carries(m, ball[fball], l);
	}
	void Carries(RSQAS_BowlMan m, RSQAS_BowlOne b, RSQAS_BowlLane l)
	{
		Vector3 at;
		if (fph == FK_RUN)                                              // back, and through, low over the boards
		{
			double u = fpt / 36.0, a = u < 0.3 ? 40 * (1 - Ease(u / 0.3)) : u < 0.65 ? -62 * Ease((u - 0.3) / 0.35) : -62 + 72 * Ease((u - 0.65) / 0.35);
			double in1 = Ease(u);
			at = (m.w.x + 8, m.w.y + 27 * sin(a), 33.4 - 27 * cos(a));
			at.x = at.x * (1 - in1) + (l.mid + fx) * in1;
		}
		else { double a = m.heading; at = (m.w.x + cos(a) * 9 + sin(a) * 6, m.w.y + sin(a) * 9 - cos(a) * 6, 33); }
		b.p = at;
		if (b.mo) b.mo.SetOrigin(ToMap(at), true);
	}
	void Moves(int s, PlayerPawn mo)
	{
		let m = man[s];
		if (!m || !m.pup || !m.pup.mo) return;
		bool runs = fph == FK_RUN && s == fturn;
		if (runs) { m.w.y = 412 + 58 * Ease(min(1, fpt / 40.0)); m.goal = m.w; }
		Vector2 d = m.goal - m.w; double l = d.Length();
		bool walks = l > 0.05 || (runs && fpt < 30);
		if (l > 0.05) m.w = l <= 1.7 ? m.goal : m.w + d * (1.7 / l);
		double want = l > 1 ? atan2(d.y, d.x) : m.facing;
		m.heading += clamp(Actor.DeltaAngle(m.heading, want), -14, 14);
		m.pup.mo.SetOrigin((m.w.x, m.w.y, 0), true);
		m.pup.Step();
		if (m.mood > 0) m.mood--;
		int st = walks ? 1 : 0;
		if (m.mood == 0 && (m.stance != st + 1 || m.pup.ended))
		{
			State going = m.pup.Of("Spawn");
			if (st || !going) going = m.pup.Of("See");
			if (!m.pup.Go(going)) m.pup.Go(m.pup.Of("See"));
			m.stance = st + 1;
		}
		if (m.mood > 0) m.stance = 0;
		Dress(m, mo.pos.xy);
	}
	// its frame as he sees it from where he is, in its color's own painted picture (as pool.zs)
	void Dress(RSQAS_BowlMan m, Vector2 eye)
	{
		static const String COLOUR[] = { "", "", "green", "blue", "purple", "cyan", "brown", "yellow", "fireblu", "gray", "red", "abyss", "black", "white" };
		let g = m.pup.mo; State st = m.pup.cur;
		if (!st) return;
		double ang = atan2(g.pos.y - eye.y, g.pos.x - eye.x) - m.heading;
		TextureID a, b, x; bool fa, fb, fl; Vector2 sc;
		[a, fa, sc] = st.GetSpriteTexture(0);
		[b, fb, sc] = st.GetSpriteTexture(1);
		double off = a == b && fa == fb ? 202.5 : 191.25;
		int rot = int(floor(((ang + off) % 360 + 360) % 360 / 22.5)) & 15;
		if (st == m.drawnState && rot == m.drawnRot && g.picnum == m.drawnPic) return;
		[x, fl, sc] = st.GetSpriteTexture(rot);
		if (!x.IsValid()) { x = b; fl = fb; }
		if (!x.IsValid()) return;
		if (m.look >= 2)
		{
			String c = COLOUR[clamp(m.look, 0, 13)], nm = TexMan.GetName(x);
			nm.Replace(String.Format("%c", 92), "^");
			TextureID p = TexMan.CheckForTexture(String.Format("rsrecolour/%s/%s.png", c, nm), TexMan.Type_Any);
			if (!p.IsValid())
			{
				p = TexMan.CheckForTexture(String.Format("rsrecolour/%s/%s0.png", c, nm.Left(5)), TexMan.Type_Any);
				if (p.IsValid()) fl = false;
			}
			if (p.IsValid()) x = p;
		}
		g.picnum = x; g.bXFlip = fl;
		m.drawnState = st; m.drawnRot = rot; m.drawnPic = x;
	}

	override void Step(RSQAS_ToyHands h)
	{
		if (!laid || !h.mo) return;
		if ((h.mo.pos.xy - (RETX, 560)).Length() > 700) return;          // he is not here: it can wait
		Him(h);
		Balls();
		for (int n = 0; n < 4; n++) StepLane(lane[n]);
		Bowlers(h.mo);
	}
}
