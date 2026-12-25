// RSQ_ArcadeSystems -- POOL (owner 2026-12-23 01:47: "find us a pool table, lol, and model us a pool cue and balls, try to get us a pool game, ONLY IF YOU THINK
// YOU CAN PROGRAM A 3d CUE to move by itself as if it is held by one of our 2d monsters so we can get a game going").
//
// EIGHT BALL, bar rules: break; the first ball down after the break says who has the solids and who the stripes; your own first, then the eight. The cue ball down,
// nothing hit, or the wrong ball hit first: the other one has ball in hand. The eight too soon, or with a foul, loses; on the break it is put back up.
//
// THE CUE IS A THING OF ITS OWN. A shot is a line: the point on the cue ball, a direction, a power. The cue lies on that line, tipped up just enough to clear the
// rail and any ball under it (Tilt), and the monster is put to it: he walks round the table, never through it (Way), stands behind the shot where a man would
// (Stand), bends, strokes it two or three times, draws back, goes through the ball, stays down, and straightens. Else it stands upright at his side.
//
// THE BALLS (Roll, Pair, Edge, Cloth): each has a speed and a spin of its own. The tip's place on the ball gives the spin; the cloth drags at the ball until it rolls;
// a struck ball takes the speed and the striker keeps its spin, and so it follows, stops or draws back. Small steps, and two balls that have met are run back to where
// they touched. Balls at rest cost nothing. A shot is the whole stick, not only its way along the cloth: the tip's place and a raised cue give spin round every axis,
// so a ball struck down on one side curves, and one struck down hard hops (the slate gives half of it back), over another ball or off the table. Off the table is a
// foul: it is picked up and put back; the eight off the table loses.
//
// HE PLAYS: a cue off the rack, or out of the hand of the one who waits, by the grip. Fresh rack, his break. The hand that took it is the back hand, the other is the
// bridge, the cue lies through both and what the TIP does is what the ball gets. One hand works too. The rail lifts the stick, never his hand. Ball in hand: he picks
// it up and puts it down. Drop the cue, or put it back, and the two monsters go on with it. Without a headset: use takes the cue, he looks where to shoot, holds use
// for power, lets go. The other one waits for him however long it takes. Beat it once a visit for a little gold (without RSQ Score, a box of bullets).
//
// WHO THEY ARE is the cast's (cast.zs, 01:52): two of the evening's people, each with an eye and a temper of his own (RSQAS_HockeyToy.Nature); it is told who beat him
// and whom he beat. Without the cast, any two that this game has pictures of.
//
// No words: what is down stands in a row under the rack, each ball at its own place, with the face of whoever has them over his half; the one whose turn it is is lit.
// The table's own numbers are BARROOM's (/lanes) and the model's. Nothing here is in a savegame.
class RSQAS_PropPool : RSQAS_Prop {}
class RSQAS_PropPoolLamp : RSQAS_Prop {}
class RSQAS_PropCueRack : RSQAS_Prop {}
class RSQAS_PropCue : RSQAS_Prop { Default { +INTERPOLATEANGLES } }
class RSQAS_PropCue2 : RSQAS_PropCue {}
class RSQAS_PropBall : RSQAS_Prop { Default { +INTERPOLATEANGLES } }
class RSQAS_PropBall0 : RSQAS_PropBall {}
class RSQAS_PropBall1 : RSQAS_PropBall {}
class RSQAS_PropBall2 : RSQAS_PropBall {}
class RSQAS_PropBall3 : RSQAS_PropBall {}
class RSQAS_PropBall4 : RSQAS_PropBall {}
class RSQAS_PropBall5 : RSQAS_PropBall {}
class RSQAS_PropBall6 : RSQAS_PropBall {}
class RSQAS_PropBall7 : RSQAS_PropBall {}
class RSQAS_PropBall8 : RSQAS_PropBall {}
class RSQAS_PropBall9 : RSQAS_PropBall {}
class RSQAS_PropBall10 : RSQAS_PropBall {}
class RSQAS_PropBall11 : RSQAS_PropBall {}
class RSQAS_PropBall12 : RSQAS_PropBall {}
class RSQAS_PropBall13 : RSQAS_PropBall {}
class RSQAS_PropBall14 : RSQAS_PropBall {}
class RSQAS_PropBall15 : RSQAS_PropBall {}

class RSQAS_PoolToy : RSQAS_Toy
{
	// Places are reckoned from the bed's middle on the floor, x along the table. Heights in the reckoning are TRUE ones: the engine draws a height TALLER times as
	// tall, so they are divided by it on the way to an actor (At3) and multiplied on the way from a hand (True3).
	const PLX = 880.0; const PLY = 152.0; const TALLER = 1.2;
	const BRAD = 1.05; const BDIA = 2.1;
	const FARX = 32.15; const FARY = 15.55;                         // a ball's middle against the cushions (33.2 by 16.6)
	const NOSEX = 33.2; const NOSEY = 16.6; const EDGEX = 39.4; const EDGEY = 22.8;
	const BEDZ = 26.52; const BALLZ = 27.57; const RAILZ = 28.08;   // map 22.1, 22.975, 23.4
	const HEADX = -18.0; const FOOTX = 16.6;                        // where the cue ball breaks from; where the rack's first ball stands
	const RACKX = 0.0; const RACKY = 94.0;                          // the cues on the wall
	const TRAYY = 92.4; const TRAYZ = 14.0; const TRAYSTEP = 2.6;   // what is down: a row on the wall, under them (TRAYZ a map height)
	const CUELONG = 49.0; const BACKHAND = 39.0;                       // the cue; how far behind the tip his back hand has it
	const SLIDEF = 0.054; const ROLLF = 0.0058;                     // the cloth on a sliding ball and a rolling one, units a tic each tic
	const HARDEST = 9.0; const RAD = 57.2957795;
	const LEANS = 1.0;                                              // -1 bends them the other way
	const PRIZE = 60;

	enum EBall { B_ON, B_DROP, B_GONE, B_RETURN, B_TRAY, B_FLY, B_OFF }
	enum EPhase { PH_RACK, PH_THINK, PH_CHALK, PH_SET, PH_WALK, PH_BEND, PH_STROKE, PH_PULL, PH_DRIVE, PH_ROLL, PH_HIS, PH_OVER }

	// ---- the balls
	Actor ball[16];
	double bx[16], by[16], vx[16], vy[16], wx[16], wy[16], wz[16];  // where, how fast (units a tic), what spin (radians a tic)
	Vector3 facex[16], facey[16];                                   // which way the ball itself is turned
	double bz[16], vz[16];                                          // how high over the cloth, and how fast up
	double wasA[16], wasP[16], wasR[16];
	int bst[16], bt[16];                                            // EBall, and its clock
	Vector3 flyFrom[16]; double toX[16], toY[16];
	bool moved[16];
	const GRAV = 0.294; const WOOD = 1.56; const FLOORZ1 = -26.52;     // gravity in the balls' own size (57 mm is 2.1); the rail's top, and the floor, for a ball's middle over the cloth
	int offs;                                                       // bits: what left the table
	int rolls, firstHit, downs, cushT, clickT;                      // how long this shot has run; what the cue ball met first; bits: what fell
	bool breaks;                                                    // this shot is the break, its balls not met yet

	// ---- the game
	int ph, pt, turn, breaker, winner, group[2], inHand;            // group 1 solids, 2 stripes, 0 not yet; inHand 1 anywhere, 2 behind the line, to break
	int legals; bool was8, paid, racked;
	int order[15];

	// ---- the two
	RSQAS_Puppet pup[2];
	int who[2], look[2], mood[2], stance[2];
	int folk[2]; double nat[10];            // which of the cast's people, -1 none; and how he differs from his kind
	Vector2 w[2], goal[2];
	double heading[2], bend[2], laid[2], sulk[2], faded[2]; int swap;
	Actor cue[2];
	State drawnState[2]; int drawnRot[2]; TextureID drawnPic[2];
	Actor face[2]; int faceIs[2];

	// ---- a shot
	Vector2 aimed; double power, topspin, tiltT, gap, gapGo; int strokes; bool ready;
	Vector2 cueAt;
	double shCh, shGx, shGy, shV, shCo, shDx, shDy;                 // what Pot() found
	PlayerPawn guy;

	// ---- him
	Actor hisCue; RSQAS_HockeyBuzz buzz[2];
	int hand, side, lost, ballHand;                                 // his back hand, -1 no cue; whose place he has, -1 none; how long the cue has lain; the hand with the cue ball
	int stale; Vector3 lastHand;                                    // tics since his hand was last read (a slow frame), and where it was
	Vector3 hisDir, tipRaw, tipShown; double thrust; bool fresh, charging; double charge;

	// ---- PLACES
	static Vector3 At3(Vector3 p) { return (PLX + p.x, PLY + p.y, p.z / TALLER); }
	static Vector3 True3(Vector3 p) { return (p.x - PLX, p.y - PLY, p.z * TALLER); }
	static double PockX(int q) { return (q % 3 - 1) * 33.6; }
	static double PockY(int q) { return (q < 3 ? -1 : 1) * (q % 3 == 1 ? 17.9 : 17.0); }
	static double MouthX(int q) { return (q % 3 - 1) * 33.0; }
	static double MouthY(int q) { return (q < 3 ? -1 : 1) * (q % 3 == 1 ? 17.3 : 16.4); }
	double Gap2(int i, double x, double y) { return (bx[i] - x) * (bx[i] - x) + (by[i] - y) * (by[i] - y); }
	Service Of(String n) { let it = ServiceIterator.Find(n); return it ? it.Next() : null; }

	// ---- THE BALLS
	void Lie(Actor g, Vector3 tip, Vector3 d)                       // the cue: its tip, and which way it points
	{
		if (!g) return;
		g.SetOrigin(At3(tip), true);
		if (abs(d.x) + abs(d.y) > 0.002) g.angle = atan2(d.y, d.x);
		g.pitch = -asin(clamp(d.z, -1.0, 1.0));
	}
	// A BALL REALLY ROLLS: its own two axes are turned by its spin, and the actor's three angles read back off them (fallmap.zs Sheet has the rule)
	void Spins(int i)
	{
		Vector3 s = (wx[i], wy[i], wz[i]);
		double a = s.Length();
		if (a < 0.0005) return;
		Vector3 k = s / a, p = facex[i], q = facey[i];
		double c = cos(a * RAD), n = sin(a * RAD);
		p = p * c + (k cross p) * n + k * ((k dot p) * (1 - c));
		q = q * c + (k cross q) * n + k * ((k dot q) * (1 - c));
		p = p / max(p.Length(), 0.001); q = q - p * (p dot q); q = q / max(q.Length(), 0.001);
		facex[i] = p; facey[i] = q;
		Show(i);
	}
	void Show(int i)
	{
		let g = ball[i];
		if (!g) return;
		Vector3 p = facex[i], q = facey[i];
		double pm = asin(clamp(p.z, -1.0, 1.0)), an = abs(p.x) + abs(p.y) > 0.0001 ? atan2(p.y, p.x) : wasA[i];
		Vector3 y0 = (-sin(an), cos(an), 0), z0 = (-sin(pm) * cos(an), -sin(pm) * sin(an), cos(pm));
		double ro = atan2(q dot z0, q dot y0), pi1 = -pm;
		// the same turn can be said two ways: the one nearer to the last, so it never spins about between two tics
		double one = abs(Actor.DeltaAngle(wasA[i], an)) + abs(Actor.DeltaAngle(wasP[i], pi1)) + abs(Actor.DeltaAngle(wasR[i], ro));
		double two = abs(Actor.DeltaAngle(wasA[i], an + 180)) + abs(Actor.DeltaAngle(wasP[i], 180 - pi1)) + abs(Actor.DeltaAngle(wasR[i], ro + 180));
		if (two < one) { an += 180; pi1 = 180 - pi1; ro += 180; }
		g.angle = an; g.pitch = pi1; g.roll = ro;
		wasA[i] = an; wasP[i] = pi1; wasR[i] = ro;
	}
	void Still(int i) { vx[i] = vy[i] = wx[i] = wy[i] = wz[i] = vz[i] = 0; }
	bool Goes(int i) { return bst[i] == B_ON && (vx[i] != 0 || vy[i] != 0 || wx[i] != 0 || wy[i] != 0 || vz[i] != 0 || bz[i] != 0); }
	bool Moving() { for (int i = 0; i < 16; i++) if (Goes(i)) return true; return false; }
	void SetAt(int i, double x, double y) { bx[i] = x; by[i] = y; bz[i] = 0; bst[i] = B_ON; Still(i); if (ball[i]) { ball[i].bInvisible = false; ball[i].SetOrigin(At3((x, y, BALLZ)), true); } }
	void Fly(int i, double x, double y, int late)                   // through the air to its place on the table
	{
		if (!ball[i]) return;
		flyFrom[i] = True3(ball[i].pos); toX[i] = x; toY[i] = y; bst[i] = B_FLY; bt[i] = -late; bz[i] = 0; Still(i);
	}
	double SlotX(int i) { return RACKX + (i - 8) * TRAYSTEP; }

	void Noise(int i, String s, double vol, double pit) { if (ball[i]) ball[i].A_StartSound(s, CHAN_AUTO, 0, clamp(vol, 0.05, 1.0), ATTN_NORM, pit + frandom[rsqastoy](-0.03, 0.03)); }
	void Click(int i, double hard)
	{
		if (hard < 0.06 || (clickT > 1 && hard < 1.5)) return;
		clickT++;
		Noise(i, hard < 0.7 ? "rsqas/pool_click1" : hard < 2.0 ? "rsqas/pool_click2" : "rsqas/pool_click3", 0.15 + hard * 0.28, 1.0);
	}

	void Roll()                                                     // one tic of it
	{
		double most = 0;
		for (int i = 0; i < 16; i++) if (bst[i] == B_ON) most = max(most, sqrt(vx[i] * vx[i] + vy[i] * vy[i] + vz[i] * vz[i]));
		int n = clamp(int(most / 0.4) + 1, 1, 26);
		double part = 1.0 / n;
		clickT = 0; if (cushT > 0) cushT--;
		for (int k = 0; k < n; k++)
		{
			for (int i = 0; i < 16; i++)
			{
				moved[i] = bst[i] == B_ON && (vx[i] != 0 || vy[i] != 0 || vz[i] != 0 || bz[i] != 0);
				if (!moved[i]) continue;
				bx[i] += vx[i] * part; by[i] += vy[i] * part;
				if (bz[i] != 0 || vz[i] != 0) Air(i, part);
			}
			for (int i = 0; i < 15; i++)
			{
				if (bst[i] != B_ON) continue;
				for (int j = i + 1; j < 16; j++)
				{
					if ((!moved[i] && !moved[j]) || bst[j] != B_ON) continue;
					double dx = bx[i] - bx[j];
					if (dx >= BDIA || dx <= -BDIA) continue;
					double dy = by[i] - by[j], dz = bz[i] - bz[j];
					if (dx * dx + dy * dy + dz * dz < BDIA * BDIA) { Pair(i, j, part); moved[i] = moved[j] = true; }
				}
			}
			for (int i = 0; i < 16; i++) if (bst[i] == B_ON && (abs(bx[i]) > FARX || abs(by[i]) > FARY)) { if (bz[i] > 1.0) Over1(i); else Edge(i); }
		}
		rolls++;
		double slow = ROLLF * (1 + max(0, rolls - 260) / 50.0);           // (nothing creeps for ever)
		for (int i = 0; i < 16; i++)
		{
			if (!Goes(i)) continue;
			if (bz[i] == 0) Cloth(i, slow);
			Spins(i);
			if (ball[i] && bst[i] == B_ON) ball[i].SetOrigin(At3((bx[i], by[i], BALLZ + bz[i])), true);
		}
	}
	// A BALL OFF THE CLOTH: it falls, and the slate gives half of it back. Over the rail there is the wood, and past the wood the floor
	bool OnWood(int i) { return abs(bx[i]) > NOSEX || abs(by[i]) > NOSEY; }
	void Air(int i, double part)
	{
		vz[i] -= GRAV * part; bz[i] += vz[i] * part;
		double ground = bz[i] > 0.8 && OnWood(i) ? WOOD : 0;
		if (bz[i] > ground) return;
		double hard = -vz[i];
		bz[i] = ground;
		if (hard > 0.3) { vz[i] = hard * 0.5; Noise(i, "rsqas/pool_cushion", 0.1 + hard * 0.3, 1.3); }
		else
		{
			vz[i] = 0;
			if (ground > 0 && abs(vx[i]) + abs(vy[i]) < 0.25) { vx[i] = bx[i] < 0 ? 0.25 : -0.25; vy[i] = by[i] < 0 ? 0.12 : -0.12; }      // (it does not stay lying on the wood)
		}
	}
	void Over1(int i)                                               // it is up over the cushion: is it past the wood
	{
		if (abs(bx[i]) < EDGEX && abs(by[i]) < EDGEY) return;
		bst[i] = B_OFF; bt[i] = 0; offs |= 1 << i; if (i == 0) downs |= 1;
	}
	void Falls(int i)                                               // one tic of a ball that has left the table, to the floor and along it
	{
		vz[i] -= GRAV; bz[i] += vz[i]; bx[i] += vx[i]; by[i] += vy[i];
		if (bz[i] < FLOORZ1) { double hard = -vz[i]; bz[i] = FLOORZ1; vz[i] = hard > 0.6 ? hard * 0.5 : 0; vx[i] *= 0.93; vy[i] *= 0.93; wy[i] = vx[i] / BRAD; wx[i] = -vy[i] / BRAD; if (hard > 0.6) Noise(i, "rsqas/pool_cushion", 0.2 + hard * 0.12, 1.4); }
		if (abs(bx[i]) > 90) { bx[i] = clamp(bx[i], -90, 90); vx[i] *= -0.5; }
		if (abs(by[i]) > 85) { by[i] = clamp(by[i], -85, 85); vy[i] *= -0.5; }
		Spins(i);
		if (ball[i]) ball[i].SetOrigin(At3((bx[i], by[i], BALLZ + bz[i])), true);
	}
	void Pair(int i, int j, double part)
	{
		if (bz[i] != 0 || bz[j] != 0 || vz[i] != 0 || vz[j] != 0) { Pair3(i, j); return; }
		double rx = bx[i] - bx[j], ry = by[i] - by[j], dvx = vx[i] - vx[j], dvy = vy[i] - vy[j];
		double b = rx * dvx + ry * dvy, d = max(0.001, sqrt(rx * rx + ry * ry));
		if (b < 0)
		{
			double a = dvx * dvx + dvy * dvy, c = rx * rx + ry * ry - BDIA * BDIA;
			double t = min((b + sqrt(max(0, b * b - a * c))) / a, part * 1.01);               // back to where they touched
			bx[i] -= vx[i] * t; by[i] -= vy[i] * t; bx[j] -= vx[j] * t; by[j] -= vy[j] * t;
			rx = bx[i] - bx[j]; ry = by[i] - by[j]; d = max(0.001, sqrt(rx * rx + ry * ry));
			double nx = rx / d, ny = ry / d, vn = dvx * nx + dvy * ny;
			if (vn < 0)
			{
				double push = -0.97 * vn, side1 = dvy * nx - dvx * ny - BRAD * (wz[i] + wz[j]);
				double rub = -clamp(side1 / 7, -0.05 * push, 0.05 * push);                       // the throw
				vx[i] += nx * push - ny * rub; vy[i] += ny * push + nx * rub;
				vx[j] -= nx * push - ny * rub; vy[j] -= ny * push + nx * rub;
				wz[i] -= 2.5 * rub / BRAD; wz[j] -= 2.5 * rub / BRAD;
				if (i == 0 && firstHit < 0) { firstHit = j; if (breaks) { breaks = false; Noise(j, "rsqas/pool_break", 0.9, 1.0); } }
				Click(i, push);
			}
			bx[i] += vx[i] * t; by[i] += vy[i] * t; bx[j] += vx[j] * t; by[j] += vy[j] * t;
			rx = bx[i] - bx[j]; ry = by[i] - by[j]; d = max(0.001, sqrt(rx * rx + ry * ry));
		}
		if (d < BDIA)
		{
			double q = (BDIA - d) * 0.5 / d;
			bx[i] += rx * q; by[i] += ry * q; bx[j] -= rx * q; by[j] -= ry * q;
		}
	}
	void Pair3(int i, int j)                                        // one of them is in the air: along the line between them, whichever way that lies
	{
		Vector3 r = (bx[i] - bx[j], by[i] - by[j], bz[i] - bz[j]);
		double d = max(0.001, r.Length()); r = r / d;
		double vn = (vx[i] - vx[j]) * r.x + (vy[i] - vy[j]) * r.y + (vz[i] - vz[j]) * r.z;
		if (vn < 0)
		{
			double push = -0.97 * vn;
			vx[i] += r.x * push; vy[i] += r.y * push; vz[i] += r.z * push;
			vx[j] -= r.x * push; vy[j] -= r.y * push; vz[j] -= r.z * push;
			if (i == 0 && firstHit < 0) firstHit = j;
			Click(i, push);
		}
		double q = (BDIA - d) * 0.5;
		if (q <= 0) return;
		bx[i] += r.x * q; by[i] += r.y * q; bz[i] = max(0, bz[i] + r.z * q);
		bx[j] -= r.x * q; by[j] -= r.y * q; bz[j] = max(0, bz[j] - r.z * q);
	}
	void Edge(int i)
	{
		// the cushions' noses, and the jaws of the pockets: from, to
		static const double WALL[] = {
			2.6, 16.6, 29.9, 16.6,  2.6, 16.6, 2.2, 18.2,  29.9, 16.6, 32.3, 18.5,  33.2, 13.3, 35.1, 15.7,
			-2.6, 16.6, -29.9, 16.6,  -2.6, 16.6, -2.2, 18.2,  -29.9, 16.6, -32.3, 18.5,  -33.2, 13.3, -35.1, 15.7,
			2.6, -16.6, 29.9, -16.6,  2.6, -16.6, 2.2, -18.2,  29.9, -16.6, 32.3, -18.5,  33.2, -13.3, 35.1, -15.7,
			-2.6, -16.6, -29.9, -16.6,  -2.6, -16.6, -2.2, -18.2,  -29.9, -16.6, -32.3, -18.5,  -33.2, -13.3, -35.1, -15.7,
			33.2, -13.3, 33.2, 13.3,  -33.2, -13.3, -33.2, 13.3 };
		for (int q = 0; q < 6; q++) if (Gap2(i, PockX(q), PockY(q)) < 2.1 * 2.1) { Down(i, q); return; }
		for (int k = 0; k < 72; k += 4)
		{
			double ax = WALL[k], ay = WALL[k + 1], ex = WALL[k + 2] - ax, ey = WALL[k + 3] - ay;
			double f = clamp(((bx[i] - ax) * ex + (by[i] - ay) * ey) / (ex * ex + ey * ey), 0.0, 1.0);
			double nx = bx[i] - ax - ex * f, ny = by[i] - ay - ey * f, d = nx * nx + ny * ny;
			if (d >= BRAD * BRAD || d < 0.000001) continue;
			d = sqrt(d); nx /= d; ny /= d;
			bx[i] += nx * (BRAD - d); by[i] += ny * (BRAD - d);
			double vn = vx[i] * nx + vy[i] * ny;
			if (vn >= 0) continue;
			double e = max(0.58, 0.80 + 0.04 * vn), push = -(1 + e) * vn;
			double rub = -clamp((vy[i] * nx - vx[i] * ny - BRAD * wz[i]) * 2 / 7, -0.16 * push, 0.16 * push);
			vx[i] += nx * push - ny * rub; vy[i] += ny * push + nx * rub; wz[i] -= 2.5 * rub / BRAD;
			// what it was rolling into the cushion with is mostly taken off it
			double along = BRAD * wy[i] * -ny - BRAD * wx[i] * nx, off = -0.3 * e * vn;
			wy[i] = (-ny * along + nx * off) / BRAD; wx[i] = -(nx * along + ny * off) / BRAD;
			if (cushT <= 0 && vn < -0.12) { cushT = 3; Noise(i, "rsqas/pool_cushion", 0.1 - vn * 0.25, 1.0); }
		}
		// whatever happens, it is on the table
		if (!(abs(bx[i]) <= 34.6) || !(abs(by[i]) <= 18.6))
		{
			bx[i] = abs(bx[i]) <= 99 ? clamp(bx[i], -FARX, FARX) : 0; by[i] = abs(by[i]) <= 99 ? clamp(by[i], -FARY, FARY) : 0;
			if (abs(vx[i]) <= 99 && abs(vy[i]) <= 99) { vx[i] *= -0.4; vy[i] *= -0.4; } else Still(i);
		}
	}
	void Cloth(int i, double slow)
	{
		double sx = vx[i] - BRAD * wy[i], sy = vy[i] + BRAD * wx[i], s = sqrt(sx * sx + sy * sy);         // how its foot slides on the cloth
		if (s > 3.5 * SLIDEF)
		{
			sx = sx / s * SLIDEF; sy = sy / s * SLIDEF;
			vx[i] -= sx; vy[i] -= sy; wx[i] -= 2.5 * sy / BRAD; wy[i] += 2.5 * sx / BRAD;
		}
		else
		{
			double a = vx[i] - sx * 2 / 7, b = vy[i] - sy * 2 / 7, v = sqrt(a * a + b * b);
			if (v <= slow * 1.5) a = b = 0; else { a -= a / v * slow; b -= b / v * slow; }
			vx[i] = a; vy[i] = b; wy[i] = a / BRAD; wx[i] = -b / BRAD;
		}
		if (abs(wz[i]) < 0.012 || (vx[i] == 0 && vy[i] == 0)) wz[i] = 0; else wz[i] -= wz[i] < 0 ? -0.012 : 0.012;
	}
	void Down(int i, int q)
	{
		downs |= 1 << i;
		bst[i] = B_DROP; bt[i] = 0; bz[i] = 0; flyFrom[i] = (bx[i], by[i], BALLZ); toX[i] = PockX(q); toY[i] = PockY(q);
		Noise(i, "rsqas/pool_pocket", 0.45 + 0.2 * sqrt(vx[i] * vx[i] + vy[i] * vy[i]), 1.0);
		Still(i);
	}
	void Errands()                                                  // the balls that are not on the cloth
	{
		for (int i = 0; i < 16; i++)
		{
			let g = ball[i];
			if (!g || bst[i] == B_ON || bst[i] == B_TRAY) continue;
			int t = ++bt[i];
			if (bst[i] == B_OFF) { if (t < 90) Falls(i); }
			else if (bst[i] == B_DROP)
			{
				double u = min(1, t / 4.0);
				g.SetOrigin(At3((flyFrom[i].x + (toX[i] - flyFrom[i].x) * u, flyFrom[i].y + (toY[i] - flyFrom[i].y) * u, BALLZ - t * t * 0.09)), true);
				if (t >= 9) { bst[i] = B_GONE; bt[i] = 0; g.bInvisible = true; }
			}
			else if (bst[i] == B_GONE && i > 0 && t > 40)               // down the pipe, and along the row to its own place
			{
				bst[i] = B_RETURN; bt[i] = 0; g.bInvisible = false;
				g.SetOrigin((PLX + RACKX + (i < 8 ? -25 : 25), PLY + TRAYY - 2.3, TRAYZ), false);
				g.A_StartSound("rsqas/pool_return", CHAN_BODY, 0, 0.5);
			}
			else if (bst[i] == B_RETURN)
			{
				double x = g.pos.x - PLX, d = SlotX(i) - x, go = clamp(d, -0.7, 0.7);
				g.SetOrigin((PLX + x + go, PLY + TRAYY - 2.3 * min(1, abs(d - go) / 2.5), TRAYZ), true);       // (before the others, and tucked in at its place)
				wx[i] = 0; wy[i] = go / BRAD; wz[i] = 0; Spins(i); wy[i] = 0;
				if (abs(d) <= 0.7) { bst[i] = B_TRAY; g.A_StopSound(CHAN_BODY); Noise(i, "rsqas/pool_click1", 0.3, 1.0); }
			}
			else if (bst[i] == B_FLY && t > 0)
			{
				if (t == 1) g.bInvisible = false;
				double u = min(1, t / 18.0);
				Vector3 p = flyFrom[i] * (1 - u) + (toX[i], toY[i], BALLZ) * u;
				p.z += sin(180 * u) * 9;
				g.SetOrigin(At3(p), true);
				if (u >= 1) { SetAt(i, toX[i], toY[i]); Noise(i, "rsqas/pool_click1", 0.3, 0.8); }
			}
		}
	}
	bool Flying() { for (int i = 0; i < 16; i++) if (bst[i] == B_FLY || bst[i] == B_DROP || (bst[i] == B_OFF && bt[i] < 90)) return true; return false; }
	bool FreeAt(double x, double y, int but)
	{
		for (int k = 0; k < 16; k++) if (k != but && bst[k] == B_ON && Gap2(k, x, y) < (BDIA + 0.1) * (BDIA + 0.1)) return false;
		return true;
	}
	double, double FreeBy(double x, double y, int but, double maxX)               // the nearest place to that where a ball can lie
	{
		x = clamp(x, -31.0, maxX); y = clamp(y, -14.5, 14.5);
		for (int n = 0; n < 160; n++)
		{
			double a = n * 137.5, r = 0.35 * sqrt(double(n)) * 1.6, px = clamp(x + cos(a) * r, -31.0, maxX), py = clamp(y + sin(a) * r, -14.5, 14.5);
			if (FreeAt(px, py, but)) return px, py;
		}
		return x, y;
	}

	// ---- THE RULES
	int LeftOf(int g) { int n = 0; for (int i = 1; i < 16; i++) if (i != 8 && (i < 8) == (g == 1) && (bst[i] == B_ON || bst[i] == B_FLY)) n++; return n; }
	bool May(int i, int s)                                          // may he go for that one
	{
		if (i < 1 || bst[i] != B_ON) return false;
		if (!group[s]) return i != 8;
		if (!LeftOf(group[s])) return i == 8;
		return i != 8 && (i < 8) == (group[s] == 1);
	}
	void NewGame(int s)
	{
		breaker = s; turn = s; winner = -1; group[0] = group[1] = 0; inHand = 2; ph = PH_RACK; pt = 0; racked = false; ballHand = -1; charging = false;
		Array<int> lots;
		for (int i = 1; i < 16; i++) if (i != 8) lots.Push(i);
		for (int k = 0; k < 15; k++) order[k] = 0;
		order[4] = 8;                                                   // the eight in the middle, one of each in the back corners
		int one = Random[rsqastoy](0, 6), two = Random[rsqastoy](7, 13);
		order[10] = lots[one]; order[14] = lots[two];
		lots.Delete(two); lots.Delete(one);
		for (int k = 0; k < 15; k++) if (!order[k]) { int n = Random[rsqastoy](0, lots.Size() - 1); order[k] = lots[n]; lots.Delete(n); }
		int lo = 1 - s;                                                 // the other one racks
		if (lo == side) lo = s;
		goal[lo] = (62, 8); goal[1 - lo] = (-62, -30);
	}
	void RackUp()
	{
		racked = true;
		int k = 0;
		double g = BRAD * 1.004;
		for (int r = 0; r < 5; r++) for (int c = 0; c <= r; c++) { Fly(order[k], FOOTX + r * g * 1.7320508, (2 * c - r) * g, k * 3); k++; }
		Fly(0, HEADX, frandom[rsqastoy](-4, 4), 50);
		Say("rsqas/pool_return", ball[order[0]]);
	}
	void Begin()                                                    // whoever's turn it is
	{
		pt = 0; ready = false; ballHand = -1; charging = false; fresh = true;
		goal[1 - turn] = Spot(1 - turn);
		if (side == turn)
		{
			ph = PH_HIS;
			if (inHand && bst[0] != B_ON) { double x, y; [x, y] = FreeBy(HEADX, 0, 0, inHand == 2 ? HEADX : 31.0); Fly(0, x, y, 0); }
			return;
		}
		ph = inHand ? PH_SET : PH_THINK;
		if (inHand)
		{
			Lay2(turn);
			goal[turn] = Clear((toX[0], toY[0] + (toY[0] < 0 ? -40 : 40)));
			if (inHand == 2) goal[turn] = Clear((-60, toY[0]));
		}
	}
	void Judge()
	{
		int s = turn; bool brk = inHand == 2, good = false;
		bool foul = (downs & 1) || offs || firstHit < 0 || (!brk && !(legals & (1 << firstHit)));
		inHand = 0;
		if ((offs & (1 << 8)) && !brk) { offs = 0; Fly(8, FOOTX, 0, 0); Over(1 - s); return; }
		for (int i = 1; i < 16; i++) if (offs & (1 << i)) { double x, y; [x, y] = FreeBy(FOOTX, 0, i, 31); Fly(i, x, y, 0); }     // off the table: picked up and put back
		offs = 0;
		if (downs & (1 << 8))
		{
			if (brk) { double x, y; [x, y] = FreeBy(FOOTX, 0, 8, 31); if (ball[8]) { ball[8].bInvisible = false; Fly(8, x, y, 0); } }
			else { Over(was8 && !foul ? s : 1 - s); return; }
		}
		for (int i = 1; i < 16; i++)
		{
			if (i == 8 || !(downs & (1 << i))) continue;
			int q = i < 8 ? 1 : 2;
			if (!group[s]) { good = true; if (!brk && !foul) { group[s] = q; group[1 - s] = 3 - q; } }
			else if (q == group[s]) good = true;
		}
		if (foul) { inHand = 1; turn = 1 - s; }
		else if (!good) turn = 1 - s;
		else Act(s, "Missile", 14, 0);
		if (foul) Act(s, "Pain", 18, 0.3);
		Begin();
	}
	void Over(int s)
	{
		winner = s; ph = PH_OVER; pt = 0;
		if (side >= 0 && folk[1 - side] >= 0 && !sitter[1 - side]) RSQAS_Cast.Result(folk[1 - side], s == side ? RSQAS_Cast.POOL_LOST : RSQAS_Cast.POOL_WON);
		Act(s, "Missile", 60, 0.4); Act(1 - s, "Pain", 50, 0.4);
		sulk[1 - s] = 1;
		for (int i = 0; i < 2; i++) if (sitter[i]) { sitter[i].news = i == s ? 3 : 4; sulk[i] = 0; }
		if (s != side || paid) return;
		paid = true;                                                    // he won: once a visit
		let mo = guy;
		let b = Of("RS_ScoreService");
		if (b && mo && b.GetInt("gold.add", "POOL", PRIZE, 0, mo) >= 0) { Say("rsqas/cranewin", mo); return; }
		let g = Actor.Spawn("ClipBox", (PLX - 58, PLY - 50, 8), ALLOW_REPLACE);
		if (g) g.A_StartSound("rsqas/cranewin", CHAN_AUTO);
	}
	void Act(int s, String what, int howLong, double vol)
	{
		if (sitter[s]) { if (howLong == 14) sitter[s].news = 1; else if (howLong == 18) sitter[s].news = 2; return; }      // (14: one down, he goes on; 18: a foul)
		if (s == side || !pup[s] || !pup[s].mo) return;
		State st = what == "Pain" ? pup[s].Of("Pain") : pup[s].Of("Missile");
		if (!st) st = pup[s].Of("Melee");
		pup[s].Go(st); mood[s] = howLong;
		let d = GetDefaultByType(pup[s].kind);
		if (vol > 0) pup[s].mo.A_StartSound(what == "Pain" ? d.PainSound : d.SeeSound, CHAN_VOICE, 0, vol);
	}

	// ---- THE MONSTERS' HEADS. How far off its aim (degrees), how far off its power, how the eight shakes it, how it likes a bank, how often it just hits it
	static double Skill(int k, int what)
	{
		static const double T[] = {
			0.60, 0.06, 0.3, 0.20, 0.05,
			1.10, 0.10, 0.5, 0.10, 0.10,
			0.80, 0.08, 0.4, 0.15, 0.06,
			0.95, 0.12, 0.3, 0.30, 0.22,
			0.70, 0.07, 0.2, 0.15, 0.10,
			0.50, 0.08, 0.5, 0.45, 0.10,
			0.45, 0.05, 0.2, 0.20, 0.04,
			0.35, 0.04, 0.4, 0.50, 0.03 };
		return T[clamp(k, 0, 7) * 5 + clamp(what, 0, 4)];
	}
	double Has(int s, int what)                                     // what this one has of it
	{
		if (sitter[s]) return Skill(0, what);                            // (seats.zs)
		double v = Skill(who[s], what); int n = s * 5;
		if (what < 2) return v * nat[n];
		if (what == 3) return clamp(v + nat[n + 4], 0.05, 0.9);
		if (what == 4) return clamp(v + nat[n + 1] * 0.3, 0.01, 0.4);
		return v;
	}
	double Wild(int s) { return Has(s, 0) * (group[s] && !LeftOf(group[s]) ? 1 + Has(s, 2) : 1.0); }
	static double Gauss() { return frandom[rsqastoy](-1, 1) + frandom[rsqastoy](-1, 1) + frandom[rsqastoy](-1, 1); }
	static double Within(double z)                                  // how often an error stays inside so many of its usual size
	{
		z = z / 1.4142;
		double q = 1 + z * (0.278393 + z * (0.230389 + z * (0.000972 + z * 0.078108)));
		q = q * q; return 1 - 1 / (q * q);
	}
	bool Clean(double ax, double ay, double cx, double cy, int but)   // can a ball go from here to there. The cue ball and `but` are not in the way
	{
		double ex = cx - ax, ey = cy - ay, l = ex * ex + ey * ey;
		if (l < 0.0001) return true;
		for (int k = 1; k < 16; k++)
		{
			if (bst[k] != B_ON || k == but) continue;
			double f = clamp(((bx[k] - ax) * ex + (by[k] - ay) * ey) / l, 0.0, 1.0);
			if (Gap2(k, ax + ex * f, ay + ey * f) < 2.06 * 2.06) return false;
		}
		return true;
	}
	// from there, that ball in that pocket: the cue ball must come to where a ghost of it touches the ball on the pocket's line
	bool Pot(int s, double cx, double cy, int i, int q)
	{
		double px = MouthX(q), py = MouthY(q), dx = px - bx[i], dy = py - by[i], d = sqrt(dx * dx + dy * dy);
		if (d < 0.5) return false;
		dx /= d; dy /= d;
		bool mid1 = q % 3 == 1;
		if (mid1 && abs(dy) < 0.55) return false;
		double gx = bx[i] - dx * BDIA, gy = by[i] - dy * BDIA, ex = gx - cx, ey = gy - cy, c = sqrt(ex * ex + ey * ey);
		if (abs(gx) > FARX + 0.02 || abs(gy) > FARY + 0.02 || c < 0.05) return false;
		double co = (ex * dx + ey * dy) / c;
		if (co < 0.22 || !Clean(cx, cy, gx, gy, i) || !Clean(bx[i], by[i], px, py, i)) return false;
		double wide = mid1 ? 1.5 * abs(dy) : d > 6 ? 1.35 * (0.55 + 0.45 * min(1, 2.2 * min(abs(dx), abs(dy)))) : 1.35;
		shCh = Within(wide / d * BDIA * co / (c + BDIA) * RAD / Wild(s)) * (1 - 0.006 * Reach(cx, cy, ex / c, ey / c));
		double vt = 1.42 * sqrt(0.30 + 2 * ROLLF * d), vc = vt / (0.96 * co);
		shGx = gx; shGy = gy; shCo = co; shDx = dx; shDy = dy;
		shV = clamp((vc + min(0.4 * vc, SLIDEF * c / max(vc, 0.3))) * 1.10, 0.8, 5.5);
		return true;
	}
	double Reach(double cx, double cy, double dx, double dy)          // how far he must lean out over the table for it
	{
		double hx = 44 - abs(cx - dx * 38), hy = 27.5 - abs(cy - dy * 38);
		return hx <= 0 || hy <= 0 ? 0 : min(hx, hy);
	}
	void Take(double dx, double dy, double v, double top) { double l = max(0.001, sqrt(dx * dx + dy * dy)); aimed = (dx / l, dy / l); power = v; topspin = top; }

	void Choose(int s)
	{
		double cx = bx[0], cy = by[0];
		if (inHand == 2) { Take(FOOTX - cx, -cy, 6.5, 0.1); return; }
		double best = -1, chance = 0, ex, ey, dx = 1, dy = 0, co = 1, v = 1, gx, gy;
		for (int i = 1; i < 16; i++) for (int q = 0; q < 6; q++)
		{
			if (!May(i, s) || !Pot(s, cx, cy, i, q)) continue;
			double sc = shCh + frandom[rsqastoy](-0.05, 0.05) - (shV > 4 ? 0.03 : 0);
			if (sc > best) { best = sc; chance = shCh; gx = shGx; gy = shGy; v = shV; co = shCo; dx = shDx; dy = shDy; }
		}
		bool mess = best > -1 && frandom[rsqastoy](0, 1) < Has(s, 4) * 0.5;
		if (!mess && chance > 0.16)
		{
			ex = gx - cx; ey = gy - cy;
			double l = max(0.001, sqrt(ex * ex + ey * ey)), top = 0.1 * Random[rsqastoy](-2, 3);
			ex /= l; ey /= l;
			if (co > 0.975) top = -0.30;                                    // dead straight: it must not go in after it
			else
			{
				double tx = ex - dx * co, ty = ey - dy * co, tl = max(0.001, sqrt(tx * tx + ty * ty));
				tx /= tl; ty /= tl;
				for (int q = 0; q < 6; q++)                                   // nor off it into another
				{
					double ax = PockX(q) - gx, ay = PockY(q) - gy;
					if (ax * tx + ay * ty > 0 && abs(ax * ty - ay * tx) < 2.8) top = 0.35;
				}
			}
			Take(ex, ey, v, top);
			return;
		}
		if (!mess && frandom[rsqastoy](0, 1) < 0.35 + Has(s, 3) && BankShot(s, cx, cy)) return;
		// THE FULLEST HIT THERE IS on one of its own: soft, and leave it at that; or with everything it has, and see
		best = -99;
		for (int i = 1; i < 16; i++)
		{
			if (!May(i, s)) continue;
			ex = bx[i] - cx; ey = by[i] - cy;
			double l = max(0.001, sqrt(ex * ex + ey * ey));
			for (int o = 0; o < 5; o++)
			{
				double side1 = o == 0 ? 0 : (o < 3 ? 0.5 : 0.85) * (o & 1 ? 1 : -1);
				double hx = bx[i] - ey / l * side1 * BDIA - cx, hy = by[i] + ex / l * side1 * BDIA - cy, d = max(0.001, sqrt(hx * hx + hy * hy)), back = sqrt(1 - side1 * side1) * BDIA;
				hx /= d; hy /= d;
				gx = cx + hx * (d - back); gy = cy + hy * (d - back);
				if (abs(gx) > FARX || abs(gy) > FARY || !Clean(cx, cy, gx, gy, i)) continue;
				double sc = -abs(side1) - l / 60 + frandom[rsqastoy](0, 0.3);
				if (sc <= best) continue;
				best = sc; dx = hx; dy = hy; v = 0.75 + l * 0.016;
			}
		}
		if (best > -99) { if (mess) Take(dx, dy, frandom[rsqastoy](3.5, 6), 0.3 * Random[rsqastoy](-1, 1)); else Take(dx, dy, v, 0); return; }
		// nothing to be seen: off a cushion at it
		int from = Random[rsqastoy](0, 14), turn4 = Random[rsqastoy](0, 3);
		for (int n = 0; n < 60; n++)
		{
			int i = (from + n / 4) % 15 + 1, r = (turn4 + n) % 4;
			if (!May(i, s)) continue;
			bool flat = r < 2;
			double m = (flat ? FARY : FARX) * (r & 1 ? 1 : -1), mx = flat ? bx[i] : 2 * m - bx[i], my = flat ? 2 * m - by[i] : by[i];
			double run = flat ? my - cy : mx - cx;
			if (abs(run) < 0.1) continue;
			double f = (m - (flat ? cy : cx)) / run, hx = cx + (mx - cx) * f, hy = cy + (my - cy) * f;
			if (f <= 0 || abs(hx) > 32.2 || abs(hy) > 15.6 || !Clean(cx, cy, hx, hy, i) || !Clean(hx, hy, bx[i], by[i], i)) continue;
			Take(mx - cx, my - cy, 1.7 + 0.012 * sqrt((mx - cx) * (mx - cx) + (my - cy) * (my - cy)), 0.2);
			return;
		}
		double a = frandom[rsqastoy](0, 360);
		Take(cos(a), sin(a), 4, 0);
	}
	bool BankShot(int s, double cx, double cy)                      // a ball off one cushion: the pocket, seen in the rail
	{
		double best = -9;
		for (int i = 1; i < 16; i++)
		{
			if (!May(i, s)) continue;
			for (int q = 0; q < 6; q++) for (int r = 0; r < 4; r++)
			{
				double px = MouthX(q), py = MouthY(q);
				bool flat = r < 2, mid1 = q % 3 == 1;
				double m = (flat ? FARY : FARX) * (r & 1 ? 1 : -1);
				if (flat ? mid1 && (py > 0) == (m > 0) : !mid1 && (px > 0) == (m > 0)) continue;
				double dx = (flat ? px : 2 * m - px) - bx[i], dy = (flat ? 2 * m - py : py) - by[i], d = max(0.001, sqrt(dx * dx + dy * dy));
				dx /= d; dy /= d;
				double into = (flat ? dy : dx) * (m > 0 ? 1 : -1);
				if (into <= 0.2) continue;
				double f = (m - (flat ? by[i] : bx[i])) / (flat ? dy : dx), hx = bx[i] + dx * f, hy = by[i] + dy * f;
				if (flat ? abs(hx) > 29 || abs(hx) < 3.5 : abs(hy) > 12.5) continue;
				double gx = bx[i] - dx * BDIA, gy = by[i] - dy * BDIA, ex = gx - cx, ey = gy - cy, c = sqrt(ex * ex + ey * ey);
				if (c < 0.1 || abs(gx) > FARX || abs(gy) > FARY) continue;
				double co = (ex * dx + ey * dy) / c, sc = co - d / 90 - c / 150;
				if (co < 0.5 || sc <= best) continue;
				if (!Clean(cx, cy, gx, gy, i) || !Clean(bx[i], by[i], hx, hy, i) || !Clean(hx, hy, px, py, i)) continue;
				best = sc;
				Take(ex, ey, min(5.5, 1.42 * sqrt(0.9 + 2 * ROLLF * d) / (0.96 * co) * 1.45), 0);
			}
		}
		return best > -9;
	}
	void Lay2(int s)                                                // ball in hand: where does it want the cue ball
	{
		if (inHand == 2) { toX[0] = HEADX; if (bst[0] == B_ON) toY[0] = by[0]; else toY[0] = frandom[rsqastoy](-4, 4); return; }
		double best = -1, fx, fy;
		[fx, fy] = FreeBy(frandom[rsqastoy](-25, 25), frandom[rsqastoy](-12, 12), 0, 31);
		for (int i = 1; i < 16; i++) for (int q = 0; q < 6; q++) for (int o = 12; o <= 20; o += 8)
		{
			if (!May(i, s)) continue;
			double a = atan2(MouthY(q) - by[i], MouthX(q) - bx[i]) + frandom[rsqastoy](-14, 14), x = bx[i] - cos(a) * (o + BDIA), y = by[i] - sin(a) * (o + BDIA);
			if (abs(x) > 30 || abs(y) > 13.5 || !FreeAt(x, y, 0) || !Pot(s, x, y, i, q) || shCh <= best) continue;
			best = shCh; fx = x; fy = y;
		}
		toX[0] = fx; toY[0] = fy;
	}

	// ---- THE CUE ON ITS LINE
	// how much it must be tipped up behind the ball, as a slope: over the rail, and over any ball that lies under it
	double Tilt(Vector2 c, Vector2 d, double top)
	{
		double zt = BALLZ + top * BRAD, ex = abs(d.x) > 0.001 ? ((d.x > 0 ? NOSEX : -NOSEX) + c.x) / d.x : 999, ey = abs(d.y) > 0.001 ? ((d.y > 0 ? NOSEY : -NOSEY) + c.y) / d.y : 999;
		double up = max(0.03, (RAILZ + 0.55 - zt) / max(min(ex, ey), 1.0));
		for (int k = 1; k < 16; k++)
		{
			if (bst[k] != B_ON) continue;
			Vector2 r = (bx[k], by[k]) - c;
			double back = -(r dot d), off = abs(r.x * d.y - r.y * d.x);
			if (back > 0.5 && back < CUELONG && off < BRAD + 0.5) up = max(up, (BEDZ + BDIA + 0.45 - zt) / max(back - 0.6, 0.9));
		}
		return min(up, 0.8);
	}
	Vector3 Along(Vector2 d, double slope) { double l = 1 / sqrt(1 + slope * slope); return (d.x * l, d.y * l, -slope * l); }
	// a place on the floor that is not in the table, nor in the walls
	static Vector2 Clear(Vector2 p)
	{
		double gx = 45 - abs(p.x), gy = 28.5 - abs(p.y);
		if (gx > 0 && gy > 0) { if (gx < gy) p = (p.x < 0 ? -45.0 : 45.0, p.y); else p = (p.x, p.y < 0 ? -28.5 : 28.5); }
		return (clamp(p.x, -80, 80), clamp(p.y, -66, 66));
	}
	Vector2 Stand(Vector2 c, Vector2 d, Vector2 eye)                // where he stands to it: behind it, his body off the line on the side away from who looks
	{
		Vector2 p = c - d * 38;
		if (abs(p.x) < 44 && abs(p.y) < 27.5)                           // that is on the table: back out along the line if it is not far, else to the nearest rail
		{
			double ex = abs(d.x) > 0.001 ? ((d.x > 0 ? 45.0 : -45.0) + c.x) / d.x : 999, ey = abs(d.y) > 0.001 ? ((d.y > 0 ? 28.5 : -28.5) + c.y) / d.y : 999, l = min(ex, ey);
			if (l < 48) p = c - d * l;
		}
		Vector2 n = (-d.y, d.x);
		if (((eye - p) dot n) > 0) n = -n;
		return Clear(Clear(p) + n * 5);
	}
	static bool Hits(Vector2 a, Vector2 b)                          // does the straight way cross the table
	{
		double t0 = 0, t1 = 1; Vector2 d = b - a;
		for (int k = 0; k < 2; k++)
		{
			double p = k ? a.y : a.x, v = k ? d.y : d.x, m = k ? 27.5 : 44.0;
			if (abs(v) < 0.0001) { if (abs(p) >= m) return false; continue; }
			double u0 = (-m - p) / v, u1 = (m - p) / v;
			t0 = max(t0, min(u0, u1)); t1 = min(t1, max(u0, u1));
		}
		return t1 - t0 > 0.001;
	}
	static Vector2 Corner(int k) { return (k & 1 ? 55.0 : -55.0, k & 2 ? 38.0 : -38.0); }
	Vector2 Way(Vector2 a, Vector2 b)                               // the next place to walk to on the way there, round the table
	{
		if (!Hits(a, b)) return b;
		double best = 9999; Vector2 go = Clear(a);
		for (int k = 0; k < 4; k++)
		{
			Vector2 c = Corner(k);
			double l = (c - a).Length(), rest = 9999;
			if (l < 0.5 || Hits(a, c)) continue;
			if (!Hits(c, b)) rest = (b - c).Length();
			else for (int j = 0; j < 4; j++)
			{
				Vector2 e = Corner(j);
				if (j != k && !Hits(c, e) && !Hits(e, b)) rest = min(rest, (e - c).Length() + (b - e).Length());
			}
			if (l + rest < best) { best = l + rest; go = c; }
		}
		return go;
	}
	Vector2 Spot(int s)                                             // where the other one waits: off the shot's line, out of the way
	{
		let mo = guy;
		Vector2 best = (62, 44), c = (bx[0], by[0]), eye = mo ? mo.pos.xy - (PLX, PLY) : (0, -80);
		double top = -9999;
		for (int k = 0; k < 6; k++)
		{
			Vector2 p = k < 4 ? (k & 1 ? 63.0 : -63.0, k & 2 ? 46.0 : -46.0) : (0, k == 4 ? -58.0 : 58.0), r = p - c;
			double line = ready ? abs(r.x * aimed.y - r.y * aimed.x) : 40, sc = min((p - goal[1 - s]).Length(), 50) + min(line, 40) - (p - w[s]).Length() * 0.25;
			if ((p - eye).Length() < 34) sc -= 60;
			if (sc > top) { top = sc; best = p; }
		}
		return best;
	}
	// his own stick, as it lies: d the way it points, o how far off the ball's middle the tip met it. The push goes along the stick; what of it goes down, the slate throws back
	void Strike(Vector3 d, double v, Vector3 o)
	{
		double flat = max(0.05, sqrt(d.x * d.x + d.y * d.y));
		v = min(v, HARDEST);
		Launch((d.x / flat, d.y / flat), v * flat, 0, 0);
		Vector3 spin = (o cross d) * (2.5 * v / (BRAD * BRAD));
		wx[0] = spin.x; wy[0] = spin.y; wz[0] = spin.z;
		double hop = (-d.z - 0.2) * v * 0.7;                            // (the few degrees the rail makes him lift it by do not count)
		if (hop > 0.25) { vz[0] = hop; bz[0] = 0.001; }
	}
	void Launch(Vector2 d, double v, double sideways, double top)    // the tip meets the ball
	{
		legals = 0; for (int i = 1; i < 16; i++) if (May(i, turn)) legals |= 1 << i;
		was8 = group[turn] && !LeftOf(group[turn]);
		v = min(v, HARDEST);
		vx[0] = d.x * v; vy[0] = d.y * v;
		double spin = 2.5 * v * top / BRAD;                             // (top and sideways: where on the ball, in its own radius)
		wy[0] = spin * d.x; wx[0] = -spin * d.y; wz[0] = 2.5 * v * sideways / BRAD;
		rolls = 0; firstHit = -1; downs = offs = 0; vz[0] = bz[0] = 0; ph = PH_ROLL; pt = 0; ballHand = -1; charging = false;
		Noise(0, "rsqas/pool_cue", 0.25 + v * 0.14, 0.94 + min(v, 6) * 0.02);
		breaks = inHand == 2 && v > 3;               // (it is heard when the balls meet)
	}

	// ---- THE PLACE LAID OUT
	void Person(int s, RSQAS_Person p) { if (p) Come(s, RSQAS_HockeyToy.KindOf(p.kind), p); else Come(s, Another()); }
	void Come(int s, int k, RSQAS_Person p = null)                                         // a monster takes that place
	{
		if (pup[s]) pup[s].Wipe();
		who[s] = k; mood[s] = 0; stance[s] = 0; drawnState[s] = null; drawnRot[s] = -1; bend[s] = laid[s] = sulk[s] = 0; faceIs[s] = -1;
		folk[s] = p ? p.id : -1;
		for (int n = 0; n < 5; n++) nat[s * 5 + n] = RSQAS_HockeyToy.Nature(p, n);
		look[s] = p ? p.tier : Of("RSQMN_RosterService") ? Random[rsqastoy](1, 11) : 1;
		pup[s] = RSQAS_Puppet.Make(RSQAS_HockeyToy.Kind(k), (PLX + w[s].x, PLY + w[s].y, 0), 1.0);
		if (!pup[s] || !pup[s].mo) return;
		let g = pup[s].mo;
		double tallNow = 0;
		if (g.picnum.IsValid()) { Vector2 sz = TexMan.GetScaledSize(g.picnum); tallNow = sz.y * g.scale.y; }
		if (tallNow > 8) { double f = RSQAS_HockeyToy.Skill(k, 5) / tallNow; g.scale = (g.scale.x * f * (p ? p.wide : 1.0), g.scale.y * f * (p ? p.high : 1.0)); }
		g.bRollSprite = true;
	}
	int Another()
	{
		Array<int> may1;
		for (int k = 1; k < 8; k++) if (k != who[0] && k != who[1] && RSQAS_HockeyToy.There(k)) may1.Push(k);     // (the chaingunner is at the hockey)
		return may1.Size() ? may1[Random[rsqastoy](0, may1.Size() - 1)] : 1;
	}
	override void Lay()
	{
		Put("RSQAS_PropPool", (PLX, PLY, 0));
		Put("RSQAS_PropPoolLamp", (PLX, PLY, 0));
		Put("RSQAS_PropCueRack", (PLX + RACKX, PLY + RACKY, 0), 180);         // (it faces +y at angle 0, as the booths and couches do)
		for (int i = -3; i <= 3; i += 2) Block(PLX + i * 5.5, PLY, 6.8, 26);          // (over 24, or he steps up on it; as small as that, so he reaches the cue ball)
		for (int i = 0; i < 16; i++)
		{
			String nm = String.Format("RSQAS_PropBall%d", i);
			class<Actor> c = nm;
			ball[i] = null;
			if (c) ball[i] = Put(c, (PLX + (i ? SlotX(i) : HEADX), PLY + (i ? TRAYY : 0), i ? TRAYZ : BALLZ / TALLER));
			bst[i] = i ? B_TRAY : B_ON; bt[i] = 0; bx[i] = i ? 0 : HEADX; by[i] = 0; Still(i);
			double a = frandom[rsqastoy](0, 360), p = i ? 90 : frandom[rsqastoy](-60, 60);
			facex[i] = i ? (0, 0, 1) : (cos(a) * cos(p), sin(a) * cos(p), sin(p)); facey[i] = i ? (1, 0, 0) : (-sin(a), cos(a), 0);
			wasA[i] = wasP[i] = wasR[i] = 0; Show(i);
		}
		for (int s = 0; s < 2; s++)
		{
			who[s] = -1; w[s] = goal[s] = (s ? 62.0 : -62.0, 40); heading[s] = 270; faded[s] = 1;
			cue[s] = Put("RSQAS_PropCue", (PLX, PLY, 40)); face[s] = null;
		}
		hisCue = Put("RSQAS_PropCue2", (PLX, PLY, 40)); if (hisCue) hisCue.bInvisible = true;
		buzz[0] = buzz[1] = null; hand = side = ballHand = -1; lost = 0; swap = -1; cueAt = (0, 0); aimed = (1, 0); gap = 2; ready = false; charging = false; tiltT = 0.03;
		Write((PLX, PLY, 0), 270);                                      // (a page to lay his faint line on)
		Person(0, RSQAS_Cast.Who(RSQAS_Cast.POOL, 0)); Person(1, RSQAS_Cast.Who(RSQAS_Cast.POOL, 1));
		NewGame(Random[rsqastoy](0, 1));
	}
	override void Wipe()
	{
		sitter[0] = sitter[1] = null;
		for (int s = 0; s < 2; s++) { if (pup[s]) pup[s].Wipe(); pup[s] = null; if (buzz[s]) buzz[s].Destroy(); if (face[s]) face[s].Destroy(); }
		Super.Wipe();
	}

	// ---- HIM
	void Pulse(PlayerPawn mo, int h, double amp, int tics)
	{
		if (!mo || !mo.OverrideAttackPosDir || h < 0 || h > 1) return;
		if (!buzz[h]) buzz[h] = RSQAS_HockeyBuzz(Actor.Spawn("RSQAS_HockeyBuzz", mo.pos, NO_REPLACE));
		if (!buzz[h]) return;
		bool lefty = vr_control_scheme >= 10;
		buzz[h].feels = mo; buzz[h].left = h == 0 ? lefty : !lefty; buzz[h].amp = clamp(amp, 0.1, 1.0); buzz[h].total = buzz[h].tleft = tics;
	}
	bool AtRack(RSQAS_ToyHands h, int i)
	{
		if (!h.vr) return h.Off(i, (PLX + RACKX, PLY + RACKY - 2, 40)) < 13;
		Vector3 p = h.palm[i] - (PLX + RACKX, PLY + RACKY, 0);
		return h.good[i] && abs(p.x) < 18 && p.y > -13 && p.z > 8 && p.z < 80;
	}
	void PickUp(RSQAS_ToyHands h, int i, int seat)
	{
		hand = i; lost = 0; fresh = true; charging = false;
		Pulse(h.mo, i, 0.35, 2);
		Say("rsqas/pool_chalk", hisCue);
		if (hisCue) hisCue.bInvisible = false;
		if (side >= 0) return;                                          // it was only on the floor
		side = seat;
		if (swap == seat) { swap = -1; faded[seat] = 1; Fade(seat); }
		NewGame(side);
	}
	void Quit()                                                     // the cue is back in the rack, and the monster has its place again
	{
		int was = side;
		side = hand = ballHand = -1; lost = 0; charging = false; Rub();
		if (hisCue) hisCue.bInvisible = true;
		if (ph == PH_HIS && was >= 0) { SetDown(); Begin(); }
	}
	void SetDown()                                                  // the cue ball, where he has it in his hand
	{
		ballHand = -1;
		if (bst[0] != B_ON || !inHand) return;
		double x, y; [x, y] = FreeBy(bx[0], by[0], 0, inHand == 2 ? HEADX + 1.4 : 31.0);
		SetAt(0, x, y);
	}
	void Him(RSQAS_ToyHands h)
	{
		double gone = (h.mo.pos.xy - (PLX, PLY)).Length();
		bool took = false;
		if (hand < 0)
		{
			if (side >= 0 && (++lost > 280 || gone > 240)) { Quit(); return; }
			for (int i = 0; i < 2 && !took; i++)
			{
				bool can = AtRack(h, i);
				int seat = sitter[1 - turn] ? turn : 1 - turn;                   // (not Rip's: seats.zs)
				if (!can && side >= 0 && hisCue)                                // where he dropped it
				{
					Vector3 t = hisCue.pos, d = (cos(hisCue.angle), sin(hisCue.angle), 0);
					for (int k = 0; k <= 4 && !can; k++) can = h.Off(i, t - d * (k * 11) + (0, 0, 2)) < (h.vr ? 14 : 9);
				}
				if (!can && side < 0 && pup[seat] && pup[seat].mo && cue[seat] && swap != seat)          // out of its hand
				{
					Vector3 t = cue[seat].pos;
					for (int k = 0; k <= 4 && !can; k++) can = h.Off(i, (t.x, t.y, 8 + k * 8)) < (h.vr ? 7 : 5);
				}
				if (!can) continue;
				h.Want(i);
				if (h.press[i]) { PickUp(h, i, seat); took = true; }
			}
			if (hand < 0) return;
		}
		h.Want(hand);
		if (!h.good[hand]) return;
		if (gone > 260) { Quit(); return; }
		if (!took && (h.vr ? !h.grip[hand] : h.press[0] && AtRack(h, 0)))
		{
			if (AtRack(h, hand)) { Say("rsqas/pool_chalk", hisCue); Quit(); return; }
			hand = -1; lost = 0; if (ballHand >= 0) SetDown(); Say("rsqas/pool_cushion", hisCue);        // it falls
			return;
		}
		bool mine = ph == PH_HIS && turn == side && !Flying();
		if (mine && inHand && InHand2(h, took)) took = true;                // (the press that put it down is not the shot's)
		if (h.vr) Stick(h, mine && ballHand < 0 && bst[0] == B_ON);
		else Look2(h, mine && ballHand < 0 && bst[0] == B_ON, took);
	}
	// BALL IN HAND: he picks it up and puts it down, as often as he likes before he shoots
	bool InHand2(RSQAS_ToyHands h, bool took)
	{
		double maxX = inHand == 2 ? HEADX + 1.4 : 31.0;
		if (ballHand < 0)
		{
			if (!h.vr) { if (fresh) { ballHand = 0; fresh = false; } return false; }
			int i = 1 - hand;
			if (h.Off(i, At3((bx[0], by[0], BALLZ))) > 6) return false;
			h.Want(i);
			if (h.press[i]) { ballHand = i; Pulse(h.mo, i, 0.3, 2); }
			return false;
		}
		Vector3 q = True3(h.palm[ballHand]);
		bool put1;
		if (h.vr) { h.Want(ballHand); put1 = !h.grip[ballHand] || !h.good[ballHand]; }
		else
		{
			Vector2 e; bool ok; [e, ok] = Gaze(h);
			if (ok) q = (e.x, e.y, BALLZ); else q = (bx[0], by[0], BALLZ);
			put1 = h.press[0] && !took;
		}
		bx[0] = clamp(q.x, -31, maxX); by[0] = clamp(q.y, -14.5, 14.5);
		if (put1)
		{
			SetDown(); Noise(0, "rsqas/pool_click1", 0.35, 0.8); fresh = false;
			return true;
		}
		if (ball[0]) ball[0].SetOrigin(At3((bx[0], by[0], max(BALLZ + 0.6, min(q.z, BALLZ + 14)))), true);
		if (ball[0]) h.Hold(ballHand, "grip", ball[0].pos, true);
		return false;
	}
	Vector2, bool Gaze(RSQAS_ToyHands h)                            // where he looks on the cloth
	{
		if (h.way[0].z > -0.05) return (0, 0), false;
		Vector3 e = (h.mo.pos.xy, h.mo.player.viewz), q = e + h.way[0] * ((e.z - BALLZ / TALLER) / -h.way[0].z);
		return (q.x - PLX, q.y - PLY), true;
	}
	static double Enters(Vector2 p, Vector2 d, double mx, double my)    // how far along that way the box begins; -1 it is never met, 0 inside it already
	{
		double t0 = 0, t1 = 9999;
		for (int k = 0; k < 2; k++)
		{
			double a = k ? p.y : p.x, v = k ? d.y : d.x, m = k ? my : mx;
			if (abs(v) < 0.0001) { if (abs(a) >= m) return -1; continue; }
			double u0 = (-m - a) / v, u1 = (m - a) / v;
			t0 = max(t0, min(u0, u1)); t1 = min(t1, max(u0, u1));
		}
		return t1 > t0 ? t0 : -1;
	}
	// THE STICK IN HIS HANDS
	void Stick(RSQAS_ToyHands h, bool mayHit)
	{
		int o = 1 - hand;
		// a frame that comes late gives a hand that stands still and then leaps: the leap is shared out over the tics it took, or a hitch would be a hard shot
		if ((h.palm[hand] - lastHand).Length() < 0.0001 && stale < 12 && !fresh) { stale++; Lie(hisCue, tipShown, hisDir); OnCue(h, hisDir); return; }
		int took = stale + 1; stale = 0; lastHand = h.palm[hand];
		Vector3 b = True3(h.palm[hand]), d = (h.way[hand].x, h.way[hand].y, h.way[hand].z * TALLER);
		d = d / max(d.Length(), 0.001);
		double calm = 0.35;                                             // one hand: it is steadied more
		if (h.good[o] && ballHand != o)
		{
			Vector3 f = True3(h.palm[o]) - b;
			double l = f.Length();
			if (l > 7 && l < 48 && (f dot d) > 0.35 * l) { d = f / l; calm = 0.6; }
		}
		if (fresh || (hisDir dot d) < 0.5) hisDir = d;
		hisDir = hisDir * (1 - calm) + d * calm;
		hisDir = hisDir / max(hisDir.Length(), 0.001);
		d = hisDir;
		// the rail stops the stick, never his hands: it is lifted over the wood, and kept off the cloth
		double flat = sqrt(d.x * d.x + d.y * d.y);
		if (flat > 0.3)
		{
			Vector2 p = (d.x / flat, d.y / flat);
			double slope = d.z / flat, need = slope, e2 = Enters(b.xy, p, EDGEX, EDGEY), e1 = Enters(b.xy, p, NOSEX, NOSEY), far = BACKHAND * flat;
			if (e2 > 3 && e2 < far) need = max(need, (RAILZ + 0.4 - b.z) / e2);
			if (e1 > 3 && e1 < far) { need = max(need, (RAILZ + 0.4 - b.z) / e1); need = max(need, (BEDZ + 0.3 - b.z) / far); }
			if (need > slope && need < 1.5) { d = (p.x, p.y, need); d = d / d.Length(); flat = sqrt(d.x * d.x + d.y * d.y); }
		}
		Vector3 tip = b + d * BACKHAND, was = tipShown, step1 = tip - tipRaw;
		if (fresh || step1.Length() > 14 * took) { fresh = false; tipRaw = tipShown = tip; thrust = 0; Lie(hisCue, tip, d); OnCue(h, d); return; }
		double go = (step1 dot d) / took, speed = max((go + thrust) * 0.5, go * 0.7);
		tipRaw = tip; thrust = go;
		tipShown = tip;
		if (mayHit && flat > 0.4)
		{
			// where the tip meets the ball, along the stick
			Vector3 r = (bx[0], by[0], BALLZ) - was;
			double s = r dot d, adv = (tip - was) dot d;
			Vector3 off = r - d * s;
			double wide = off.Length();
			if (wide < BRAD)
			{
				double meets = s - sqrt(BRAD * BRAD - wide * wide) - 0.12;
				if (meets > -0.8 && adv >= meets)
				{
					if (speed > 0.22 && go * took > 0.6 * step1.Length())
					{
						double v = speed * 1.35;
						if (wide > 0.68 * BRAD) { v *= 0.4; Noise(0, "rsqas/pool_chalk", 0.8, 1.4); }                      // it slips off the side of it
						Strike(d, max(v, 0.15), off * -0.75);
						Pulse(h.mo, hand, 0.25 + v * 0.15, 3); if (calm > 0.5) Pulse(h.mo, o, 0.15 + v * 0.08, 2);
					}
					else tipShown = was + d * meets;                                // only laid against it: it stops there
				}
			}
		}
		Lie(hisCue, tipShown, d);
		OnCue(h, d);
	}
	// both his hands on it: the back one closed round it, the other loosely, wherever along it that hand is
	void OnCue(RSQAS_ToyHands h, Vector3 d)
	{
		Vector3 b = tipShown - d * BACKHAND;
		h.Hold(hand, "grip", At3(b), true);
		int o = 1 - hand;
		if (!h.good[o] || ballHand == o) return;
		Vector3 f = True3(h.palm[o]) - b;
		double l = f dot d;
		if (l > 7 && l < BACKHAND - 2 && (f - d * l).Length() < 7) h.Hold(o, "relax", At3(b + d * l), true);
	}
	// WITHOUT A HEADSET: the cue goes behind the ball, along his look; use held is power, let go is the shot
	void Look2(RSQAS_ToyHands h, bool mayHit, bool took)
	{
		Rub();
		Vector2 e; bool ok; [e, ok] = Gaze(h);
		Vector2 c = (bx[0], by[0]), d = e - c;
		if (!mayHit || (!ok && !charging) || (h.mo.pos.xy - (PLX, PLY)).Length() > 130)
		{
			charging = false;
			Vector2 p = h.mo.pos.xy - (PLX, PLY) + (h.way[0].y, -h.way[0].x) * 13 + (cos(h.ang[0]), sin(h.ang[0])) * 12;       // held upright beside him
			if (ph == PH_ROLL && pt < 14) return;
			Lie(hisCue, (p.x, p.y, 52), (0.05, 0, 0.99875));
			return;
		}
		if (ok && d.Length() > 1.2) aimed = d / d.Length();
		if (h.press[0] && !took) { charging = true; charge = 0; }
		double v = 0.5 + 6.0 * charge * charge, slope = Tilt(c, aimed, 0);
		Vector3 dir = Along(aimed, slope);
		Lie(hisCue, (c.x, c.y, BALLZ) - dir * (BRAD + 1.2 + (charging ? charge * 9 : 0)), dir);
		if (charging && !h.grip[0]) { Lie(hisCue, (c.x, c.y, BALLZ) + dir * 0.6, dir); Launch(aimed, v, 0, 0); return; }
		if (charging) charge = min(1, charge + 1 / 50.0);
		// the faint line, to the first thing it meets
		double l = 80;
		for (int k = 1; k < 16; k++)
		{
			if (bst[k] != B_ON) continue;
			Vector2 r = (bx[k], by[k]) - c;
			double f = r dot aimed, o = r.x * aimed.y - r.y * aimed.x;
			if (f > 0 && abs(o) < BDIA) l = min(l, f - sqrt(BDIA * BDIA - o * o));
		}
		if (abs(aimed.x) > 0.001) l = min(l, ((aimed.x > 0 ? FARX : -FARX) - c.x) / aimed.x);
		if (abs(aimed.y) > 0.001) l = min(l, ((aimed.y > 0 ? FARY : -FARY) - c.y) / aimed.y);
		if (l < 1.5) return;
		Vector2 a = c + aimed * BRAD, b = c + aimed * l, n = (-aimed.y, aimed.x);
		Vector3 up = (n.x, 0, -n.y);
		let g = page.Sheet("RSQAS_TiltLine", 4, (a.x, BALLZ / TALLER, -a.y) - up * 0.12, (b.x, BALLZ / TALLER, -b.y) - up * 0.12, up, 0.24);
		if (g) { g.A_SetRenderStyle(0.4, STYLE_Add); sign.Push(g); }
	}

	// ---- THE MONSTER WHOSE TURN IT IS
	static double Ease(double u) { u = clamp(u, 0.0, 1.0); return u * u * (3 - 2 * u); }
	bool There2(int s) { return (w[s] - goal[s]).Length() < 0.6 && (!sitter[s] || sitter[s].Here(10)); }
	void Shooter(PlayerPawn mo)
	{
		int s = turn;
		Vector2 eye = mo.pos.xy - (PLX, PLY);
		pt++;
		switch (ph)
		{
		case PH_SET:                                                    // he sets the cue ball down
			if (bst[0] == B_FLY) return;
			if (bst[0] == B_ON && abs(bx[0] - toX[0]) + abs(by[0] - toY[0]) < 0.2) { ph = PH_THINK; pt = 0; return; }
			if (!There2(s) && pt < 260) return;
			if (ball[0])
			{
				double x, y; [x, y] = FreeBy(toX[0], toY[0], 0, 31);
				if (bst[0] != B_ON) ball[0].SetOrigin((PLX + w[s].x, PLY + w[s].y, 30), false);
				Fly(0, x, y, 0);
			}
			return;
		case PH_THINK:
			if (pt < 16 || Flying()) return;
			{
				Choose(s);
				double a = atan2(aimed.y, aimed.x) + Gauss() * Wild(s) * (inHand == 2 ? 0.5 : 1.0);
				aimed = (cos(a), sin(a)); power = clamp(power * (1 + Gauss() * Has(s, 1)), 0.5, 7.0);
				cueAt = (bx[0], by[0]);
				if (min(FARX - abs(cueAt.x), FARY - abs(cueAt.y)) < 1.0) topspin = max(topspin, 0.25);         // against a cushion there is only its upper half to hit
				tiltT = Tilt(cueAt, aimed, topspin);
				ready = true;
				goal[s] = Stand(cueAt, aimed, eye);
				goal[1 - s] = s == 1 - side ? goal[1 - s] : Spot(1 - s);
				strokes = Random[rsqastoy](2, 3); gap = 2; gapGo = 0;
				ph = Random[rsqastoy](0, 99) < 35 ? PH_CHALK : PH_WALK; pt = 0;
			}
			return;
		case PH_CHALK:
			if ((pt == 8 || pt == 24) && cue[s]) cue[s].A_StartSound("rsqas/pool_chalk", CHAN_AUTO, 0, 0.5);
			if (pt >= 44) { ph = PH_WALK; pt = 0; }
			return;
		case PH_WALK:
			if (!There2(s) && pt < 420) return;
			if ((eye - goal[s]).Length() < 20 && pt < 420) return;            // he is standing there: it waits for him to move, a while
			w[s] = goal[s];
			ph = PH_BEND; pt = 0;
			return;
		case PH_BEND: gap = 2; if (pt >= 20) { ph = PH_STROKE; pt = 0; } return;
		case PH_STROKE:                                                 // to and fro, and no two quite the same
			gap = 1.0 + (2.6 + sin(pt * 9.0) * 0.7) * (0.5 - 0.5 * cos(360.0 * pt / 30.0));
			if (pt >= strokes * 30) { ph = PH_PULL; pt = 0; }
			return;
		case PH_PULL:
			gap = 1.0 + (2.0 + min(power, 6) * 1.5) * Ease(pt / 16.0);
			if (pt >= 21) { ph = PH_DRIVE; pt = 0; gapGo = 0; }
			return;
		case PH_DRIVE:
			if (pt == 1) Act(s, "Missile", 26, 0);
			gapGo = min(gapGo + power * 0.25, max(0.6, power / 1.35)); gap -= gapGo;
			if (gap > 0) return;
			gap = 0; bx[0] = cueAt.x; by[0] = cueAt.y;
			Launch(aimed, power * cos(atan2(tiltT, 1)), 0, topspin);
			return;
		}
	}
	// what each has in its hand, and how it stands
	void Holds(int s, PlayerPawn mo)
	{
		let g = cue[s];
		if (!g || !pup[s] || !pup[s].mo) return;
		bool bows = s == turn && s != side, down1 = bows && ph >= PH_BEND && ph <= PH_DRIVE;
		if (bows && ph == PH_ROLL)
		{
			down1 = pt < 28;                                                // it stays down a moment after
			gap = max(gap - (pt < 5 ? gapGo * 0.6 : 0), -(1.5 + min(power, 6) * 0.9));
		}
		laid[s] = clamp(laid[s] + (down1 ? 0.06 : -0.06), 0.0, 1.0);
		bend[s] += ((down1 ? 1.0 : sulk[s] * 0.8) - bend[s]) * 0.12;
		// upright at its side, on the side he sees it from; tipped to the hand for the chalk
		Vector2 e = w[s] - (mo.pos.xy - (PLX, PLY)); e = e / max(e.Length(), 0.01);
		Vector2 p = w[s] + (e.y, -e.x) * 12 - e * 4;
		bool chalks = bows && ph == PH_CHALK;
		double bob = chalks ? sin(pt * 34.0) * 0.8 : 0;
		Vector3 up = (-e.y * (chalks ? 0.25 : 0.10), e.x * (chalks ? 0.25 : 0.10), 1), tip = (p.x, p.y, CUELONG + 0.6 + bob);
		up = up / up.Length();
		if (sitter[s]) { [tip, up] = GuestCue(s, bob); }
		if (laid[s] > 0)
		{
			double u = Ease(laid[s]);
			Vector3 dir = Along(aimed, tiltT), on1 = (cueAt.x, cueAt.y, BALLZ + topspin * BRAD) - dir * (BRAD * 0.95 + 0.1 + gap);
			tip = tip * (1 - u) + on1 * u;
			tip.z += sin(180 * u) * 5;                                       // (over the rail on its way down)
			up = up * (1 - u) + dir * u; up = up / max(up.Length(), 0.001);
		}
		g.bInvisible = s == side || faded[s] < 0.5;
		Lie(g, tip, up);
		if (sitter[s]) GuestHands(s, tip, up);
	}

	// ---- ANOTHER MOD'S BODY AT THE TABLE (seats.zs). It walks where the monster of that place would, that monster is away meanwhile, and its hands are put on the cue
	override int HisSeat() { return side; }
	override bool SeatFree(int s)
	{
		if (shut || taken || side == s || sitter[0] || sitter[1] || !pup[s] || !cue[s] || swap == s) return false;
		return !(turn == s && ph >= PH_WALK && ph <= PH_ROLL);          // (not in the middle of its shot)
	}
	override bool SitDown(int s, Actor a)
	{
		w[s] = Clear(a.pos.xy - (PLX, PLY)); heading[s] = a.angle; bend[s] = laid[s] = sulk[s] = 0; faceIs[s] = -1;
		sitter[s] = RSQAS_Seat.Make(self, a, (PLX + w[s].x, PLY + w[s].y, 0), heading[s]);
		sitter[s].look = ball[0];
		if (pup[s].mo) pup[s].mo.bInvisible = true;
		return true;
	}
	override void StandUp(int s)
	{
		if (sitter[s] && pup[s] && pup[s].mo) { pup[s].mo.bInvisible = false; faceIs[s] = -1; }
		Super.StandUp(s);
	}
	// upright in his right hand, before him and to that side
	Vector3, Vector3 GuestCue(int s, double bob)
	{
		Vector2 f = (cos(heading[s]), sin(heading[s])), r = (f.y, -f.x), p = w[s] + r * 9 + f * 8;
		return (p.x, p.y, CUELONG + 0.6 + bob), (0, 0, 1);
	}
	void GuestHands(int s, Vector3 tip, Vector3 d)
	{
		let g = sitter[s];
		double u = Ease(laid[s]), a = abs(d.x) + abs(d.y) > 0.002 ? atan2(d.y, d.x) : heading[s], p = -asin(clamp(d.z, -1.0, 1.0));
		g.Lead(0, At3(tip - d * (15 + (BACKHAND - 15) * u)), a, p);
		g.Lead(1, At3(tip - d * 11), a, p);                             // (the bridge: he takes it as far up the cue as his arm goes)
		g.hands = 1 | 4 | (laid[s] > 0.45 ? 2 | 8 : 0);
	}
	void Guests()
	{
		for (int s = 0; s < 2; s++)
		{
			let g = sitter[s];
			if (!g) continue;
			if (!g.There()) { StandUp(s); continue; }
			if (g.busy > 0) g.busy--;
			g.Place((PLX + w[s].x, PLY + w[s].y, 0), heading[s]);
		}
	}
	void Fade(int s)
	{
		if (!pup[s] || !pup[s].mo) return;
		if (faded[s] >= 0.99) pup[s].mo.A_SetRenderStyle(1.0, STYLE_Normal); else pup[s].mo.A_SetRenderStyle(max(0, faded[s]), STYLE_Translucent);
	}
	void People(PlayerPawn mo)
	{
		if (swap >= 0)                                                  // a new one for the one who lost
		{
			int s = swap;
			if (sulk[s] > 0) { faded[s] -= 0.05; if (faded[s] <= 0) { faded[s] = 0; Person(s, folk[s] >= 0 ? RSQAS_Cast.Next(RSQAS_Cast.POOL, folk[s]) : null); } }
			else { faded[s] += 0.05; if (faded[s] >= 1) { faded[s] = 1; swap = -1; } }
			Fade(s);
		}
		for (int s = 0; s < 2; s++)
		{
			if (!pup[s] || !pup[s].mo) continue;
			if (s == side) goal[s] = (60, 58);                              // he has its place: it watches from the wall
			// it walks
			Vector2 next = Way(w[s], goal[s]), d = next - w[s];
			double l = d.Length(), pace = sulk[s] > 0 ? 1.0 : 1.9;
			if (sitter[s] && !sitter[s].Here(26)) l = 0;                      // (it waits for him to come up)
			bool walks = l > 0.05;
			if (walks) w[s] = l <= pace ? next : w[s] + d * (pace / l);
			Vector2 toBall = (bx[0], by[0]) - w[s];
			double want = walks && l > 1 ? atan2(d.y, d.x) : laid[s] > 0.2 ? atan2(aimed.y, aimed.x) : atan2(toBall.y, toBall.x);
			heading[s] += clamp(Actor.DeltaAngle(heading[s], want), -14, 14);
			let g = pup[s].mo;
			// bent to it: sunk and tilted a little, toward where the cue points as he sees it
			Vector2 e = (PLX + w[s].x, PLY + w[s].y) - mo.pos.xy; e = e / max(e.Length(), 0.01);
			double across = cos(heading[s]) * e.y - sin(heading[s]) * e.x;
			g.SetOrigin((PLX + w[s].x, PLY + w[s].y, -6 * bend[s]), true);
			g.roll = across * 11 * bend[s] * LEANS;
			pup[s].Step();
			if (mood[s] > 0) mood[s]--;
			int st = walks ? 1 : 0;
			if (mood[s] == 0 && (stance[s] != st + 1 || pup[s].ended))
			{
				State going = pup[s].Of("Spawn");
				if (st || !going) going = pup[s].Of("See");
				if (!pup[s].Go(going)) pup[s].Go(pup[s].Of("See"));
				stance[s] = st + 1;
			}
			if (mood[s] > 0) stance[s] = 0;
			Dress(s, mo.pos.xy, heading[s]);
			Holds(s, mo);
		}
	}
	// its frame as he sees it from where he is, in its color's own painted picture (as hockey.zs)
	void Dress(int s, Vector2 eye, double facing)
	{
		static const String COLOUR[] = { "", "", "green", "blue", "purple", "cyan", "brown", "yellow", "fireblu", "gray", "red", "abyss", "black", "white" };
		let g = pup[s].mo; State st = pup[s].cur;
		if (!st) return;
		double ang = atan2(g.pos.y - eye.y, g.pos.x - eye.x) - facing;
		TextureID a, b, x; bool fa, fb, fl; Vector2 sc;
		[a, fa, sc] = RSQAS_Pic.Of(st, 0);
		[b, fb, sc] = RSQAS_Pic.Of(st, 1);
		double off = a == b && fa == fb ? 202.5 : 191.25;
		int rot = int(floor(((ang + off) % 360 + 360) % 360 / 22.5)) & 15;
		if (st == drawnState[s] && rot == drawnRot[s] && g.picnum == drawnPic[s]) return;
		[x, fl, sc] = RSQAS_Pic.Of(st, rot);
		if (!x.IsValid()) { x = b; fl = fb; }
		if (!x.IsValid()) return;
		if (look[s] >= 2)
		{
			String c = COLOUR[clamp(look[s], 0, 13)], nm = TexMan.GetName(x);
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
		drawnState[s] = st; drawnRot[s] = rot; drawnPic[s] = x;
	}
	// WHO HAS WHICH: a small face over his half of the row, bright when it is his turn. His own is the one from the bottom of his screen
	void Faces()
	{
		for (int s = 0; s < 2; s++)
		{
			int now = !group[s] ? 0 : group[s] * 4 + (turn == s ? 2 : 1) + (side == s ? 100 : 0);
			if (now == faceIs[s]) continue;
			faceIs[s] = now;
			if (face[s]) face[s].Destroy();
			if (!now) continue;
			TextureID x; bool fl;
			if (side == s) x = TexMan.CheckForTexture("STFST01", TexMan.Type_Any);
			else if (sitter[s]) x = TexMan.CheckForTexture("STFEVL0", TexMan.Type_Any);      // (Doom's own, the grin: not the one that is his)
			else if (pup[s]) [x, fl] = RSQAS_Look.Of(pup[s].Of("See"), look[s]);
			if (!x.IsValid()) continue;
			Vector2 sz = TexMan.GetScaledSize(x), ofs = TexMan.GetScaledOffset(x);
			double k = (side == s || sitter[s] ? 6.0 : 9.0) / max(1, sz.y);
			let g = Actor.Spawn("RSQAS_CardGlyph", (PLX + RACKX + (group[s] == 1 ? -10.4 : 10.4) - sz.x * k * 0.5 + ofs.x * k, PLY + TRAYY + 1.0, TRAYZ + 2 + (sz.y - ofs.y) * k), NO_REPLACE);
			if (!g) continue;
			g.angle = 270; g.picnum = x; g.bXFlip = fl; g.scale = (k, k);
			g.A_SetRenderStyle(turn == s ? 1.0 : 0.35, STYLE_Translucent);
			face[s] = g;
		}
	}

	override void Step(RSQAS_ToyHands h)
	{
		if (!ball[0] || !hisCue || !h.mo) return;
		guy = h.mo;
		if (side < 0 && (h.mo.pos.xy - (PLX, PLY)).Length() > 640) return;      // he is off in the break room: it can wait
		Him(h);
		if (hand < 0 && side >= 0)                                      // the cue he let fall
		{
			Vector3 p = hisCue.pos;
			double z = max(p.z - 1.0 - lost * 0.35, 0.6);
			hisCue.pitch += clamp(Actor.DeltaAngle(hisCue.pitch, 0), -9, 9);
			hisCue.SetOrigin((p.x, p.y, z), true);
		}
		Errands();
		if (ph == PH_ROLL)
		{
			pt++;
			if (Moving()) Roll();
			else if (pt > 30 && !Flying()) Judge();
		}
		else if (ph == PH_RACK)
		{
			pt++;
			int lo = side == 1 - breaker ? breaker : 1 - breaker;
			if (!racked) { if ((There2(lo) || pt > 220) && pt > 20 && swap < 0) { RackUp(); pt = 0; } }
			else if (pt > 75 && !Flying()) { sulk[0] = sulk[1] = 0; Begin(); }
		}
		else if (ph == PH_OVER)
		{
			if (++pt > 110 && !(sitter[0] && sitter[0].busy) && !(sitter[1] && sitter[1].busy))
			{
				int lo = 1 - winner;
				if (lo != side && !sitter[lo] && Random[rsqastoy](0, 99) < 45) swap = lo;          // the one who lost goes, and a new challenger comes
				NewGame(winner);
			}
		}
		else if (ph != PH_HIS) Shooter(h.mo);
		People(h.mo);
		Guests();
		Faces();
	}
}
