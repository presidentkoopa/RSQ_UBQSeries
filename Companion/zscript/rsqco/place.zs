// RSQ Companion: WHERE HE STANDS (his brain, part 1; notes/BRAIN.md). Run on the rig: notes/TO_TEST.md.
//
// Until now, in a fight, he sidestepped at his gun's best distance from the monster wherever that was (marine.zs FightMove), and at ease he stopped
// behind you on your own trail. With He Thinks For Himself on he picks a PLACE. Off, StandMove says false at once and nothing here happens.
//
//   IN A FIGHT      beside you, in his own lane: square to the line from you to the middle of the monsters that are awake, never further forward
//                   than you and a step. The worse the fight, the nearer. On the side he is on already. Going there, and there, he keeps
//                   sidestepping; a longer way he runs. A new choice every WS_EVERY tics, and it must be a quarter better than where he is.
//   YOUR GUNS       he is never in front of either gun, nor in the middle of your view: he is out of it before you ask. A gun that hangs
//                   points at the floor, and reaches no further than that.
//   YOU RUN         he does not choose: he holds where he is, or comes after you.
//   YOU RELOAD      close beside you, and there he stands still and shoots.
//   YOU WALK INTO HIS LANE   he steps back and lets you by in front of him.
//   A DOOR          he comes through a little after you, goes to the side you did not turn to, clear of the opening, and faces that half.
//   AT EASE         you have stood a second: ahead of you and to one side, where you see him. You walk: on your trail, as it was.
//
// HOW IT CHOOSES. WsBegin lists the places, WS_ADAY of them are scored a tic with no trace (WsScore), then the best are tried one a tic, WS_TRIES at
// most: can he walk to it, can you see it, does it see his monster. Three traces a tic at the very worst, one place a tic, so about
// 0.7 a tic over a fight. "Free" below: the floor, the ceiling and whether a point is inside the map at all, every WS_GRAIN units.
// HE HAS NO PATHFINDING: a place he can not walk straight to is no place, but for one bend, round behind you.
//
// WHERE THE NUMBERS ARE FROM. PARTNER_REPORT 2.8 and 2.9 (the rings of 160 and 288, the trail's 64 to 256, 18 tics, 12 degrees, 25 to 55 degrees, the quarter's
// bonus, follow from 160 and stop at 112, doorways cost 4), PARTNER_REPORT_2 A2 (the lane, a step, 30 degrees, 10 units a tic for "fast", still
// for 18 tics) and C2 (doors): that researcher's own reckoning, marked GUESS there. Every other number and every weight is this lane's, tried only in a
// model outside the game (Python, 2026-12-24: thirteen little fights seen from above).
// NOT AS THE REPORT HAS IT: 25 to 55 degrees off your view AND beside you AND no more than a step ahead can not all be had while you look
// straight at the monsters: beside you is about 70 to 90. The lane comes first; you see him when you look his way.

extend class RSQCO_Marine
{
	const WS_EVERY = 18;
	const WS_ADAY = 9;              // places scored in one tic
	const WS_TRIES = 5;
	const WS_GRAIN = 16.0;
	const WS_STEP = 24.0;           // ahead of you he may be this far, no more
	const WS_LINE = 12.0;           // degrees off your gun's line he must be...
	const WS_LINE_OUT = 18.0;       // ...and a new place this far
	const WS_NEED = 144.0;          // this lane's own: when you need him he is no further from you than this
	const WS_BODY = 28.0;           // ...and never nearer to the line than this, units: his own half width and yours
	const WS_AIM = 512.0;           // how far your gun's line counts with nothing at the end of it (InYourFire's own)
	const WS_FAST = 10.0;
	const WS_RUN = 8.5;             // as fast as his filmed run can carry him: body.zs RATE_MAX, 8.7
	const WS_ROAM = 36.0;           // he sidesteps this far either side of his place
	const WS_DOOR_FOR = 105;        // a door is news this long

	bool wsHas, wsThere, wsBent, wsGoes, wsRunning, wsFollow, wsCovered;
	Vector2 wsSpot, wsBend;         // his place; and the one bend on the way to it
	bool wsNone;                    // the last choice found nothing
	double wsIdeal;                 // his gun's best distance
	int wsNext, wsStage, wsIx, wsTried, wsFightTic, wsFastTic, wsUnseen;
	double wsAx; bool wsAxSet;      // the way the fight lies, from you
	Vector2 wsMid;                  // the middle of them
	double wsBackA; bool wsBack;    // the way to those behind you
	bool wsAwake;
	int wsSide, wsSideTic;
	Array<double> wsX, wsY, wsG;    // the places: where, and what each is worth
	Array<int> wsK;
	Array<double> wsBX, wsBY;       // ...and its bend, if it has one (WSK_BEND)
	Array<double> wsOX, wsOY, wsOG, wsOBX, wsOBY;   // those that passed
	Array<int> wsOK;
	const WSK_HERE = 1;
	const WSK_TRAIL = 2;
	const WSK_LOOKED = 4;           // its walls have been looked at
	const WSK_BEND = 8;
	double wsBox1, wsBox2; bool wsBoxed;    // you have one or two ways out: these
	// your lines: gun, other gun, eyes
	double wsLA[3], wsLR[3], wsLX[3], wsLY[3], wsLTurn[3];
	int wsLN, wsIn, wsEyes, wsLinesTic;
	int wsOutTic, wsOutSide;
	int wsStuck; bool wsMoved;
	Vector2 wsBad; int wsBadTic;
	int wsRays, wsRayAll, wsRayMost, wsTics, nPlace, nOutOf;
	// a door
	Vector2 wsDP, wsThin, wsDoorP, wsDoorTo;
	double wsThinA, wsDoorA;
	bool wsDPSet, wsThinSet, wsDoor;
	int wsDoorTic, wsDoorSide;
	// at ease
	int wsStill, wsLost, wsEaseNext;
	bool wsEase; Vector2 wsEaseAt;

	// ------------------------------------------------------------------------------------------------ what costs nothing

	// floor he can walk, headroom, and inside the map, all the way from a (his feet at az) to b
	bool WsWay(Vector2 a, double az, Vector2 b)
	{
		Vector2 d = b - a;
		double len = d.Length();
		int n = int(len / WS_GRAIN) + 1;
		if (n > 40) return false;
		double z = az;
		for (int i = 1; i <= n; i++)
		{
			Vector2 q = a + d * (double(i) / n);
			Sector s = level.PointInSector(q);
			if (s == null) return false;
			double zi = s.floorplane.ZatPoint(q);
			if (abs(zi - z) > MaxStepHeight || s.ceilingplane.ZatPoint(q) - zi < WsTall()) return false;
			if (!level.IsPointInLevel((q, zi + 1.0))) return false;
			z = zi;
		}
		return true;
	}

	// how far it is open that way, up to `most`, 8 units at a time
	// (how tall he is when he walks, though he may be on a knee now: a place is chosen for standing in)
	double WsTall() { return tsLow ? tsTall : height; }
	double WsOpen(Vector2 a, double az, double yaw, double most)
	{
		Vector2 u = (cos(yaw), sin(yaw));
		double z = az;
		for (double far = 8.0; far <= most; far += 8.0)
		{
			Vector2 q = a + u * far;
			Sector s = level.PointInSector(q);
			if (s == null) return far - 8.0;
			double zi = s.floorplane.ZatPoint(q);
			if (abs(zi - z) > MaxStepHeight || s.ceilingplane.ZatPoint(q) - zi < WsTall() || !level.IsPointInLevel((q, zi + 1.0))) return far - 8.0;
			z = zi;
		}
		return most;
	}

	// a doorway or a narrow place: under 96 from wall to wall one way, 96 and more the way across. (Doom's doors are 64 and 128 wide, and his box is 32.)
	bool WsThroat(Vector2 p)
	{
		double z = FloorAt(p);
		double o[8];
		for (int k = 0; k < 8; k++) o[k] = WsOpen(p, z, k * 45.0, 72.0);
		for (int k = 0; k < 4; k++)
			if (o[k] + o[k + 4] < 96.0 && o[(k + 2) % 8] + o[(k + 6) % 8] >= 96.0) return true;
		return false;
	}

	// room for his box, and no edge under it
	bool WsRoom(Vector2 p)
	{
		double z = FloorAt(p);
		for (int k = 0; k < 4; k++) if (WsOpen(p, z, k * 90.0, 16.0) < 16.0) return false;
		return true;
	}

	double WsYaw(Vector2 v) { return atan2(v.y, v.x); }
	Vector2 WsWayOf(double yaw) { return (cos(yaw), sin(yaw)); }
	// 1 between lo and hi, down to 0 over `fade`
	double WsFit(double v, double lo, double hi, double fade)
	{
		if (v < lo) return clamp(1.0 - (lo - v) / fade, 0.0, 1.0);
		if (v > hi) return clamp(1.0 - (v - hi) / fade, 0.0, 1.0);
		return 1.0;
	}

	// ------------------------------------------------------------------------------------------------ what costs a trace

	// is the line open? Walls only. walk: what stops a walker stops it too (a railing)
	bool WsRay(Vector3 a, Vector3 b, bool walk)
	{
		Vector3 d = b - a;
		double len = d.Length();
		if (len < 4.0) return true;
		wsRays++;
		int fl = TRF_ABSPOSITION | TRF_THRUACTORS;
		if (walk) fl |= TRF_BLOCKSELF;
		FLineTraceData tr;
		if (LineTrace(atan2(d.y, d.x), len, -atan2(d.z, d.xy.Length()), fl, a.z, a.x, a.y, tr) && tr.HitType != TRACE_HitNone && tr.Distance < len - 4.0) return false;
		return true;
	}
	// (at knee height and over a step)
	bool WsWalkRay(Vector2 a, double az, Vector2 b)
	{
		double up = MaxStepHeight + 4.0;
		return WsRay((a, az + up), (b, FloorAt(b) + up), true);
	}
	bool WsYouSee(Vector2 p)
	{
		return WsRay((leader.pos.xy, leader.pos.z + leader.height * 0.75), (p, FloorAt(p) + height * 0.75), false);
	}
	// does his box fit there, among whatever stands there now
	bool WsFits(Vector2 p)
	{
		wsRays++;
		FCheckPosition tm;
		if (!CheckPosition(p, false, tm)) return false;
		return tm.ceilingz - tm.floorz >= WsTall() && abs(tm.floorz - FloorAt(p)) <= MaxStepHeight;
	}

	// ------------------------------------------------------------------------------------------------ your guns

	private void WsLine(double yaw, double down, Vector2 from, double tall)
	{
		int i = wsLN;
		wsLTurn[i] = abs(DeltaAngle(wsLA[i], yaw));
		wsLA[i] = yaw; wsLX[i] = from.x; wsLY[i] = from.y;
		wsLN++;
		if (((level.maptime + born) % 3) != 0) return;
		// how far does it reach: to the floor, or over his head, or to the monster on it
		double far = WS_AIM;
		if (down > 3.0) far = min(far, max(tall, 0.0) * cos(down) / max(sin(down), 0.01));
		else if (down < -3.0) far = min(far, max(height - tall, 0.0) * cos(down) / max(-sin(down), 0.01));
		for (int k = 0; k < bnWho.Size(); k++)
		{
			Actor mo = bnWho[k];
			if (mo == null) continue;
			Vector2 r = mo.pos.xy - from;
			double d = max(r.Length(), 1.0);
			if (d < far && abs(DeltaAngle(yaw, atan2(r.y, r.x))) < 6.0 + atan2(mo.radius, d)) far = d;
		}
		wsLR[i] = far;
	}

	// (brain.zs BnSenses reads the controllers the same way: the angle is 90 short, the pitch is positive UP)
	private void WsLines()
	{
		// (once a tic, whoever asks: a second time in one tic the turn of every line was 0, and a gun only sweeping by was one held on him)
		if (wsLinesTic == level.maptime && wsLN > 0) return;
		wsLinesTic = level.maptime;
		wsLN = 0;
		bool vr = RSQCO_Hands.InVR(leader);
		double eyes = leader.player != null ? leader.player.viewz - leader.pos.z : 41.0;
		if (vr)
		{
			WsLine(leader.AttackAngle + 90.0, -leader.AttackPitch, leader.AttackPos.xy, leader.AttackPos.z - leader.pos.z);
			// (no second gun: its line is the first one's again)
			if (leader.player.OffhandWeapon != null) WsLine(leader.OffhandAngle + 90.0, -leader.OffhandPitch, leader.OffhandPos.xy, leader.OffhandPos.z - leader.pos.z);
			else WsLine(leader.AttackAngle + 90.0, -leader.AttackPitch, leader.AttackPos.xy, leader.AttackPos.z - leader.pos.z);
		}
		else
		{
			WsLine(leader.angle, leader.pitch, leader.pos.xy, eyes);
			WsLine(leader.angle, leader.pitch, leader.pos.xy, eyes);
		}
		WsLine(leader.angle, leader.pitch, leader.pos.xy, eyes);
	}

	// which of them is he in there (the first, or -1), first..last: 0 and 1 your guns, 2 your eyes. steady: not one that is only sweeping by
	int WsInLine(Vector2 p, double wide, int first = 0, int last = 2, bool steady = false)
	{
		for (int i = first; i <= last && i < wsLN; i++)
		{
			if (steady && wsLTurn[i] > 6.0) continue;
			Vector2 r = p - (wsLX[i], wsLY[i]);
			double d = r.Length();
			if (d < 1.0 || d >= wsLR[i]) continue;
			if (abs(DeltaAngle(wsLA[i], atan2(r.y, r.x))) < max(wide, atan2(WS_BODY, d))) return i;
		}
		return -1;
	}

	// ------------------------------------------------------------------------------------------------ how the fight lies

	private void WsLook()
	{
		Vector2 way = (0, 0), mid = (0, 0), back = (0, 0);
		double all = 0;
		wsAwake = false;
		int n = bnWho.Size();
		for (int i = 0; i <= n; i++)
		{
			Actor mo = i < n ? bnWho[i] : foe;
			if (mo == null || (i == n && all > 0)) continue;            // (the one he is on, when he knows of no other)
			bool seen = i == n || bnSeeYou[i] != 0 || bnSeeHim[i] != 0;
			if (seen) wsAwake = true;
			Vector2 r = mo.pos.xy - leader.pos.xy;
			double d = max(r.Length(), 1.0);
			double w = (i < n ? max(bnPts[i], 0.2) : 1.0) * (seen ? 1.0 : 0.3) * clamp(1.2 - d / 1024.0, 0.2, 1.0);
			way += r * (w / d);
			mid += mo.pos.xy * w;
			if (abs(DeltaAngle(leader.angle, atan2(r.y, r.x))) > 100.0) back += r * (w / d);
			all += w;
		}
		wsBack = back.Length() > 0.05;
		if (wsBack) wsBackA = WsYaw(back);
		if (all <= 0) return;
		wsMid = mid / all;
		// on every side of you there is no way it lies: he keeps the one he had
		double yaw = WsYaw(way);
		bool sure = way.Length() / all >= 0.35;
		if (!wsAxSet) { wsAx = sure ? yaw : leader.angle; wsAxSet = true; }
		else if (sure && abs(DeltaAngle(wsAx, yaw)) > 30.0) { wsAx = yaw; wsNext = min(wsNext, level.maptime); }
	}

	// where you will be in ten tics, if you are walking
	Vector2 WsYou()
	{
		if (leader.vel.xy.Length() <= 2.0) return leader.pos.xy;
		return leader.pos.xy + leader.vel.xy * 10.0;
	}

	// ------------------------------------------------------------------------------------------------ the places

	private void WsAdd(Vector2 p, int kind)
	{
		wsX.Push(p.x); wsY.Push(p.y); wsG.Push(0); wsK.Push(kind); wsBX.Push(0); wsBY.Push(0);
	}
	private void WsDrop(int i)
	{
		wsX.Delete(i); wsY.Delete(i); wsG.Delete(i); wsK.Delete(i); wsBX.Delete(i); wsBY.Delete(i);
	}

	private void WsBegin()
	{
		wsX.Clear(); wsY.Clear(); wsG.Clear(); wsK.Clear(); wsBX.Clear(); wsBY.Clear();
		wsOX.Clear(); wsOY.Clear(); wsOG.Clear(); wsOK.Clear(); wsOBX.Clear(); wsOBY.Clear();
		wsIx = 0; wsTried = 0;
		wsIdeal = IdealDist(Gun()) * Nearer();
		Vector2 you = WsYou(), u = WsWayOf(wsAx);
		Vector2 q = (-u.y, u.x);
		WsAdd(wsHas ? wsSpot : pos.xy, WSK_HERE);
		static const double LANES[] = { 64.0, 96.0, 136.0 };
		for (int s = -1; s <= 1; s += 2)
		{
			// (between walls his lane is as wide as there is room for)
			double wide = WsOpen(you, leader.floorz, wsAx + 90.0 * s, 160.0) - 17.0, last = 0;
			for (int k = 0; k < 3; k++)
			{
				double aside = min(LANES[k], wide);
				if (aside < 48.0 || aside < last + 8.0) continue;
				last = aside;
				WsAdd(you + q * (aside * s) + u * 20.0, 0);
				WsAdd(you + q * (aside * s) - u * 28.0, 0);
			}
			if (wide > 8.0) WsAdd(you + q * (min(36.0, wide) * s) - u * 80.0, 0);      // over your shoulder: all a corridor has
		}
		// (ahead of you is no place at all: of the eight round you, five)
		for (int k = 2; k <= 6; k++) { WsAdd(you + WsWayOf(wsAx + k * 45.0) * 160.0, 0); WsAdd(you + WsWayOf(wsAx + k * 45.0) * 288.0, 0); }
		int n = hand.tx.Size();
		for (int k = 1; k <= 4; k++)
		{
			int i = n - 1 - int(k * 64.0 / RSQCO_Handler.STEP);
			if (i >= 0 && hand.tk[i] == RSQCO_Handler.CR_WALK) WsAdd((hand.tx[i], hand.ty[i]), WSK_TRAIL);
		}
		// are you in a corner? One or two ways out of eight
		wsBoxed = false;
		int outs = 0;
		for (int k = 0; k < 8; k++)
		{
			if (WsOpen(leader.pos.xy, leader.floorz, k * 45.0, 160.0) < 160.0) continue;
			outs++;
			if (outs == 1) { wsBox1 = k * 45.0; wsBox2 = wsBox1; } else wsBox2 = k * 45.0;
		}
		wsBoxed = outs == 1 || outs == 2;
	}

	// what it costs to go from a to b: past your body, or across your guns
	double WsCross(Vector2 you, Vector2 a, Vector2 b)
	{
		Vector2 d = b - a;
		double len = d.Length();
		if (len < 1.0) return 0;
		Vector2 u = d / len;
		double along = (you - a) dot u, c = 0;
		if (along > 0 && along < len && (a + u * along - you).Length() < SPACE) c += 4.0;
		int n = min(int(len / 32.0) + 1, 12);
		for (int i = 1; i < n; i++) if (WsInLine(a + d * (double(i) / n), WS_LINE) >= 0) { c += 3.0; break; }
		return c;
	}

	// would you stand in the line from there to his monster?
	bool WsBehindYou(Vector2 p, Vector2 to)
	{
		Vector2 d = to - p, r = leader.pos.xy - p;
		double len = d.Length();
		if (len < 1.0) return false;
		Vector2 u = d / len;
		double along = r dot u;
		return along >= 0 && along <= len && abs(r.x * u.y - r.y * u.x) < leader.radius + 16.0;      // (ThroughHim's own width)
	}

	// what place i is worth. false: it is none
	private bool WsScore(int i)
	{
		Vector2 p = (wsX[i], wsY[i]);
		bool here = (wsK[i] & WSK_HERE) != 0, cover = wsCovered;
		Vector2 you = WsYou(), u = WsWayOf(wsAx);
		Vector2 q = (-u.y, u.x);
		Vector2 r = p - you;
		double far = r.Length(), ahead = r dot u, aside = r dot q;
		int band = BnBand();
		if (far < 48.0 && !here) return false;
		// YOU NEED HIM (you reload, you are badly hurt, or it is falling apart): he is at your side or he is nowhere. (Launch room43: with them ON you every
		// place near you was too near to one of them, and he took one 160 to 290 units away while you went DOWN.)
		bool need = cover || band >= 2;
		if (need && far > WS_NEED) return false;
		double crowd = 0;
		if (ahead > (cover ? (here ? WS_STEP : 4.0) : here ? 32.0 : WS_STEP)) return false;
		if (WsInLine(p, here ? WS_LINE : WS_LINE_OUT) >= 0) return false;
		if (wsBadTic > 0 && level.maptime < wsBadTic + WS_DOOR_FOR && (p - wsBad).Length() < 40.0) return false;
		for (int k = 0; k < bnWho.Size() && k < 24; k++)
			if (bnWho[k] != null)
			{
				double off2 = (bnWho[k].pos.xy - p).Length() - bnWho[k].radius;
				if (off2 < (need ? 24.0 : 80.0)) return false;
				if (need && off2 < 80.0) crowd = 1.5;                       // (you need him: he stands beside you with one of them near, for a little less)
			}
		// ---- his lane
		double lo = cover ? 64.0 : band == 0 ? 80.0 : band == 1 ? 80.0 : band == 2 ? 64.0 : 56.0;
		double hi = cover ? 96.0 : band == 0 ? 160.0 : band == 1 ? 144.0 : band == 2 ? 112.0 : 96.0;
		double w = 4.0 * WsFit(abs(aside), lo, hi, 96.0) * WsFit(ahead, -40.0, 40.0, 160.0);
		// ---- from two sides
		w += 1.5 * min(abs(DeltaAngle(WsYaw(wsMid - p), WsYaw(wsMid - you))) / 45.0, 1.0);
		// ---- at the edge of your view, not in the middle of it
		double off = abs(DeltaAngle(leader.angle, WsYaw(r)));
		w += 2.0 * (off < 20.0 ? 0.0 : off <= 55.0 ? 1.0 : clamp(1.0 - (off - 55.0) / 65.0, 0.0, 1.0));
		if (off > 90.0) w += 2.0 * bnBehind;
		// ---- his gun
		if (foe != null)
		{
			w += clamp(1.0 - abs((foe.pos.xy - p).Length() - wsIdeal) / 300.0, 0.0, 1.0);
			if (WsBehindYou(p, foe.pos.xy)) w -= 3.0;
		}
		// ---- the side he is on; and not far
		double sideNow = (pos.xy - you) dot q;
		if (abs(sideNow) > 24.0 && sideNow * aside > 0) w += 2.5;
		w -= min((p - pos.xy).Length() / 300.0, 1.0);
		if ((wsK[i] & WSK_TRAIL) != 0) w += band == 3 ? 1.5 : 0.5;
		Sector s = level.PointInSector(p);
		if (s != null && s.damageamount > 0) w -= 1.5;
		// ---- between you and the one way out
		if (wsBoxed && far < 144.0 && (abs(DeltaAngle(wsBox1, WsYaw(r))) < 23.0 || abs(DeltaAngle(wsBox2, WsYaw(r))) < 23.0)) w -= 3.0;
		// ---- the way there: straight, or with a bend behind you
		if (!here)
		{
			double c = WsCross(you, pos.xy, p);
			if (c > 0)
			{
				Vector2 v = you - u * 80.0;
				double c2 = WsCross(you, pos.xy, v) + WsCross(you, v, p) + 0.5;
				if (c2 < c) { c = c2; wsK[i] = wsK[i] | WSK_BEND; wsBX[i] = v.x; wsBY[i] = v.y; }
			}
			w -= c;
		}
		else w += abs(w) * 0.25;                                        // he does not leave for a hair's difference
		w -= crowd;
		w += MatePlace(p);                                              // (another marine is there: mates.zs)
		w += LrSide(aside);                                             // (the side you do not step to: learn.zs)
		wsG[i] = w;
		return true;
	}

	// one more of them tried, the best first. false: enough
	private bool WsTry()
	{
		if (wsTried >= WS_TRIES) return false;
		Vector2 you = leader.pos.xy;
		for (int n = 0; n < 4; n++)
		{
			if (wsX.Size() == 0) return false;
			int b = 0;
			for (int i = 1; i < wsX.Size(); i++) if (wsG[i] > wsG[b]) b = i;
			Vector2 p = (wsX[b], wsY[b]), v = (wsBX[b], wsBY[b]);
			int kind = wsK[b];
			double w = wsG[b];
			bool here = (kind & WSK_HERE) != 0, bent = (kind & WSK_BEND) != 0;
			if ((kind & WSK_LOOKED) == 0)
			{
				// (free, but it adds up: only for the few that come this far)
				bool open = here || (WsRoom(p) && WsWay(you, leader.floorz, p));
				if (open && !here) open = bent ? (WsWay(pos.xy, pos.z, v) && WsWay(v, FloorAt(v), p)) : WsWay(pos.xy, pos.z, p);
				if (!open) { WsDrop(b); continue; }
				wsK[b] = kind | WSK_LOOKED;
				if (WsThroat(p)) { wsG[b] = w - 4.0; continue; }                 // in a doorway: back among the others, for less
			}
			WsDrop(b);
			wsTried++;
			// a clear shot is worth 3; with him badly hurt, and you not in need of him, a wall between is
			bool wantsWall = health < 40 && !wsCovered;
			if (here)
			{
				if (foe != null && BnSeesHim(foe) != wantsWall) w += 3.0;
			}
			else
			{
				bool ok = bent ? (WsWalkRay(pos.xy, pos.z, v) && WsWalkRay(v, FloorAt(v), p)) : WsWalkRay(pos.xy, pos.z, p);
				if (!ok || !WsYouSee(p)) return true;
				// (with a bend all three are spent: taken as clear as from where you stand)
				if (foe != null)
				{
					bool sight = bent ? (bnWho.Find(foe) == bnWho.Size() || BnSeesYou(foe)) : WsRay((p, FloorAt(p) + 38.0), foe.pos + (0, 0, foe.height * 0.55), false);
					if (sight != wantsWall) w += 3.0;
				}
			}
			wsOX.Push(p.x); wsOY.Push(p.y); wsOG.Push(w); wsOK.Push(kind); wsOBX.Push(v.x); wsOBY.Push(v.y);
			return true;
		}
		return true;
	}

	private void WsChoose()
	{
		for (int n = 0; n < 3 && wsOX.Size() > 0; n++)
		{
			int b = 0;
			for (int i = 1; i < wsOX.Size(); i++) if (wsOG[i] > wsOG[b]) b = i;
			if ((wsOK[b] & WSK_HERE) != 0)
			{
				if (!wsHas) { wsSpot = (wsOX[b], wsOY[b]); wsHas = true; wsThere = true; wsBent = false; wsNone = false; }
				return;
			}
			// among nearly as good ones, any
			Array<int> like;
			for (int i = 0; i < wsOX.Size(); i++) if ((wsOK[i] & WSK_HERE) == 0 && wsOG[i] >= wsOG[b] - abs(wsOG[b]) * 0.07) like.Push(i);
			if (like.Size() > 1) b = like[random[RSQCO_Move](0, like.Size() - 1)];
			Vector2 p = (wsOX[b], wsOY[b]);
			if (wsHas && (p - wsSpot).Length() < 32.0) return;              // as good as where he is
			if (wsHas && wsThere && !SqMayStep((p - pos.xy).Length())) return;      // another of them is moving: he shoots (squad.zs)
			if (WsFits(p))
			{
				wsSpot = p; wsHas = true; wsThere = false; wsRunning = false;
				wsBent = (wsOK[b] & WSK_BEND) != 0; wsBend = (wsOBX[b], wsOBY[b]);
				wsNone = false;
				nPlace++;
				Vector2 r = p - leader.pos.xy, u = WsWayOf(wsAx);
				Vector2 q = (-u.y, u.x);
				Say(String.Format("PLACE %d: %d ahead, %d to the left, worth %.1f, to walk %d%s; traces %.2f a tic, most %d", nPlace, int(r dot u), int(r dot q), wsOG[b],
					int((p - pos.xy).Length()), wsBent ? " round behind you" : "", wsTics > 0 ? double(wsRayAll) / wsTics : 0.0, wsRayMost));
				return;
			}
			wsOX.Delete(b); wsOY.Delete(b); wsOG.Delete(b); wsOK.Delete(b); wsOBX.Delete(b); wsOBY.Delete(b);
		}
		// nothing will do. Where he was going may have gone bad too, so he has no place, and FightMove has him until a choice finds one
		wsHas = false; wsNone = true;
	}

	// ------------------------------------------------------------------------------------------------ going there

	private bool WsGo(Vector2 way, double fast)
	{
		if (Distance2D(leader) < NEAR_SLOW) fast = min(fast, 8.0);              // (never fast at close quarters: marine.zs)
		vel.xy = way * fast;
		wsGoes = true;
		wsMoved = fast > 2.0;
		return true;
	}

	// may he take a step that way
	bool WsStep(Vector2 way, double far) { return WsWay(pos.xy, pos.z, pos.xy + way * far); }

	private void WsFlip()
	{
		int now = level.maptime;
		if (wsSide == 0) { wsSide = MxOffSide(random[RSQCO_Move](0, 1) == 0 ? 1 : -1); wsSideTic = now; }      // (the side it is not facing: sharpmind.zs)
		if (now - wsSideTic > FM_MIN && frandom[RSQCO_Move](0.0, 1.0) < FM_FLIP) { wsSide = MxOffSide(-wsSide); wsSideTic = now; }      // (FightMove's own odds)
	}

	// at his place: from side to side, across the line to his monster. Covering you, or with nothing to shoot at: he stands
	private bool WsRoam()
	{
		Vector2 back = wsSpot - pos.xy;
		double off = back.Length();
		if (foe == null || foeSeen != level.maptime || wsCovered || KxPlants())      // (nothing is after him: he sets his feet. sharp.zs)
		{
			if (off > 20.0 && WsStep(back / off, min(off, 40.0))) return WsGo(back / off, min(FM_SPEED, off));
			return WsGo((0, 0), 0);
		}
		WsFlip();
		Vector2 t = foe.pos.xy - pos.xy;
		if (t.Length() > 1.0)
		{
			t = t.Unit();
			for (int k = 0; k < 2; k++)
			{
				Vector2 way = (-t.y * wsSide, t.x * wsSide);
				Vector2 p = pos.xy + way * 24.0;
				if ((pos.xy + way * 6.0 - wsSpot).Length() < WS_ROAM && (p - leader.pos.xy).Length() > 44.0 && WsInLine(p, WS_LINE + 2.0) < 0 && WsStep(way, 32.0))
					return WsGo(way, FM_SPEED);
				wsSide = -wsSide; wsSideTic = level.maptime;
			}
		}
		if (off > 16.0 && WsStep(back / off, min(off, 32.0))) return WsGo(back / off, FM_SPEED);
		return WsGo((0, 0), 0);
	}

	private bool WsWalk()
	{
		int now = level.maptime;
		Vector2 d = wsSpot - pos.xy;
		if (wsBent)
		{
			d = wsBend - pos.xy;
			if (d.Length() < 24.0) { wsBent = false; d = wsSpot - pos.xy; }
		}
		double left = d.Length();
		if (wsThere && left > 56.0) wsThere = false;                            // (pushed off it)
		if (wsThere || (!wsBent && left < 14.0)) { wsThere = true; return WsRoam(); }
		if (!SqMayGo(left)) return WsGo((0, 0), 0);                             // another of them is on his way: he shoots till that one is there (squad.zs)
		wsRunning = left > (wsRunning ? 40.0 : 96.0);
		WsFlip();
		Vector2 u = d / max(left, 0.1);
		Vector2 way = u;
		// under fire he does not go straight
		if (left > 48.0 && foe != null) way = (u + (-u.y, u.x) * (0.45 * wsSide)).Unit();
		for (int k = 0; k < 2; k++)
		{
			if (WsStep(way, min(32.0, left)) && WsInLine(pos.xy + way * 32.0, WS_LINE) < 0) return WsGo(way, min(wsRunning ? WS_RUN : FM_SPEED, left));
			way = u;
			wsSide = -wsSide; wsSideTic = now;
		}
		// your gun has come across his way, or the floor has gone: he waits a moment and chooses again
		wsNext = min(wsNext, now + 2);
		if (WsInLine(pos.xy + u * 32.0, WS_LINE) < 0) { wsBad = wsSpot; wsBadTic = now; wsHas = false; }
		return WsGo((0, 0), 0);
	}

	// OUT OF YOUR LINE, now: across it, to the side he is on, and back a little. true: he is on his way
	private bool WsOut(int which)
	{
		int now = level.maptime;
		Vector2 g = WsWayOf(wsLA[which]);
		Vector2 r = pos.xy - (wsLX[which], wsLY[which]);
		int side = g.x * r.y - g.y * r.x >= 0 ? 1 : -1;
		if (wsOutSide != 0 && now < wsOutTic + 20) side = wsOutSide;            // (he does not turn about half way)
		if (now > wsOutTic + 35) { nOutOf++; Say(String.Format("PLACE out of your %s", which == 2 ? "sight" : "line of fire")); }
		for (int k = 0; k < 2; k++)
		{
			Vector2 way = ((-g.y, g.x) * side - g * 0.4).Unit();
			if (WsStep(way, 40.0))
			{
				wsOutSide = side; wsOutTic = now;
				wsNext = min(wsNext, now + 3); wsStage = 0;
				wsHas = false; wsEase = false;
				return WsGo(way, WS_RUN);
			}
			side = -side;
		}
		return false;
	}

	// you are walking into his lane: he steps back, and you pass in front of him
	private bool WsPass(double gap)
	{
		double pace = leader.vel.xy.Length();
		if (pace <= 2.0 || gap >= 120.0) return false;
		Vector2 u = leader.vel.xy / pace, r = pos.xy - leader.pos.xy, ax = WsWayOf(wsAx);
		double along = r dot u;
		if (along <= 0 || along >= pace * 16.0 + 24.0 || abs(r.x * u.y - r.y * u.x) >= 44.0) return false;
		if ((r dot ax) <= -44.0 || abs(DeltaAngle(wsAx, WsYaw(u))) <= 40.0 || !WsStep(-ax, 40.0)) return false;
		wsSpot = pos.xy; wsHas = true; wsThere = true; wsBent = false;
		wsStage = 0; wsNext = level.maptime + 9;
		return WsGo(-ax, WS_RUN);
	}

	// ------------------------------------------------------------------------------------------------ doors

	// (each 16 units you walk: how wide is it across your way? Narrow and then wide, inside 96 units: you have come through an opening)
	private void WsDoorLook()
	{
		int now = level.maptime;
		Vector2 you = leader.pos.xy;
		if (!wsDPSet || (you - wsDP).Length() > 64.0) { wsDP = you; wsDPSet = true; wsThinSet = false; wsDoor = false; }
		Vector2 d = you - wsDP;
		if (d.Length() >= 16.0)
		{
			double a = WsYaw(d);
			wsDP = you;
			double wide = WsOpen(you, FloorAt(you), a + 90.0, 120.0) + WsOpen(you, FloorAt(you), a - 90.0, 120.0);
			if (wide <= 112.0) { wsThin = you; wsThinA = a; wsThinSet = true; }
			else if (wsThinSet && (you - wsThin).Length() > 96.0) wsThinSet = false;
			else if (wsThinSet && wide >= 176.0 && abs(DeltaAngle(wsThinA, a)) < 60.0)
			{
				wsDoor = true; wsDoorP = wsThin; wsDoorA = wsThinA; wsDoorTic = now; wsDoorSide = 0;
				wsThinSet = false;
			}
		}
		if (!wsDoor || wsDoorSide != 0 || now < wsDoorTic + 9) return;
		// which side did you turn to: by where you look, else by where you went. Told by the time he is through it himself, or the roomier side is his
		Vector2 u = WsWayOf(wsDoorA);
		Vector2 q = (-u.y, u.x);
		double turned = DeltaAngle(wsDoorA, leader.angle), went = (you - wsDoorP) dot q;
		Vector2 p = wsDoorP + u * 56.0;
		double z = FloorAt(p);
		int side = turned > 20.0 ? 1 : turned < -20.0 ? -1 : went > 40.0 ? 1 : went < -40.0 ? -1 : 0;
		if (side == 0)
		{
			if (((pos.xy - wsDoorP) dot u) < 0 && now < wsDoorTic + 26) return;
			side = WsOpen(p, z, wsDoorA + 90.0, 160.0) < WsOpen(p, z, wsDoorA - 90.0, 160.0) ? 1 : -1;
		}
		if (mate == 2) side = -side;                                        // (the third man: the near corner of your side. squad.zs)
		double room = min(96.0, WsOpen(p, z, wsDoorA - 90.0 * side, 160.0) - 24.0);
		if (room < 56.0 || !WsWay(wsDoorP, FloorAt(wsDoorP), p)) { wsDoor = false; return; }      // no room for two in there: as at any time
		wsDoorSide = side;
		wsDoorTo = p - q * (room * side);
		if (mate == 1 && WsWay(wsDoorTo, FloorAt(wsDoorTo), wsDoorTo + u * 72.0)) wsDoorTo += u * 72.0;      // (the second: further in)
		z = FloorAt(wsDoorTo);
		Sector s = level.PointInSector(wsDoorTo);
		if ((s != null && s.damageamount > 0) || !WsRoom(wsDoorTo) || !WsWalkRay(p, FloorAt(p), wsDoorTo)) { wsDoor = false; return; }
		Say(String.Format("PLACE a door: you went %s, he takes the other side", side > 0 ? "left" : "right"));
	}

	// true: this tic is the door's
	private bool WsDoorGo(double gap, bool inFight)
	{
		if (!wsDoor) return false;
		int now = level.maptime;
		Vector2 u = WsWayOf(wsDoorA);
		double past = (pos.xy - wsDoorP) dot u;
		int age = now - wsDoorTic;
		if (age > WS_DOOR_FOR || gap > 256.0 || ((leader.pos.xy - wsDoorP) dot u) < 0) { wsDoor = false; return false; }
		if (inFight && past > 40.0) { wsDoor = false; wsNext = min(wsNext, now); return false; }
		if (past < 24.0 && age < (SqReady() ? 6 : WS_EVERY) + mate * 8)         // (they stood ready at it: squad.zs)
		{
			// half a second after you, and he waits for it short of the opening
			if (past > -72.0 && past < -24.0) return WsGo((0, 0), 0);
			wsGoes = false;
			return true;
		}
		Vector2 to = past < 24.0 ? wsDoorP + u * 56.0 : wsDoorTo;
		Vector2 d = to - pos.xy;
		double left = d.Length();
		if (wsDoorSide == 0 || !WsWay(pos.xy, pos.z, to))
		{
			if (past >= 24.0) { wsDoor = false; return false; }
			wsGoes = false;                                             // on your trail, till he is through
			return true;
		}
		if (left < 16.0)
		{
			wantYaw = wsDoorA - 45.0 * wsDoorSide;                      // the half you are not looking at
			return WsGo((0, 0), 0);
		}
		wantYaw = WsYaw(d);
		return WsGo(d / left, min(past < 24.0 ? 8.0 : FM_SPEED, left));      // (8: a Doom marine's walk, marine.zs)
	}

	// ------------------------------------------------------------------------------------------------ at ease

	// You have stood for a second and he is behind you, or in a doorway: ahead of you and to one side, once in ten seconds at most
	private bool WsAtEase(double gap, bool sees, double dz)
	{
		int now = level.maptime;
		wsStill = leader.vel.xy.Length() < 1.5 ? wsStill + 1 : 0;
		if (wsStill < 35 || gap > LxFar() || gap < SPACE || !sees || !directOk || waitTics > 0 || abs(dz) > MaxStepHeight) { wsEase = false; wsLost = 0; return false; }
		Vector2 you = leader.pos.xy, r = pos.xy - you;
		wsLost = abs(DeltaAngle(leader.angle, WsYaw(r))) > 75.0 ? wsLost + 1 : 0;
		if (now >= wsEaseNext && ((now + born) % 9) == 0 && (wsLost > 70 || (!wsEase && WsThroat(pos.xy))))
		{
			wsEaseNext = now + 70;
			int mine = DeltaAngle(leader.angle, WsYaw(r)) > 0 ? 1 : -1;
			for (int t = 0; t < 6; t++)
			{
				// his own side first; 46, 34, 58 degrees off your view
				int side = t < 3 ? mine : -mine;
				double off = (t % 3) == 0 ? 46.0 : (t % 3) == 1 ? 34.0 : 58.0;
				Vector2 p = you + WsWayOf(leader.angle + off * side) * 104.0;
				Sector s = level.PointInSector(p);
				if (s == null || s.damageamount > 0 || WsCross(you, pos.xy, p) >= 4.0 || WsInLine(p, WS_LINE_OUT) >= 0) continue;
				if (!WsRoom(p) || !WsWay(pos.xy, pos.z, p) || !WsWay(you, leader.floorz, p) || WsThroat(p)) continue;
				if (WsWalkRay(pos.xy, pos.z, p) && WsYouSee(p) && WsFits(p))
				{
					wsEase = true; wsEaseAt = p; wsLost = 0;
					wsEaseNext = now + 350;
					Say(String.Format("PLACE at ease, %d degrees to your %s", int(off), side > 0 ? "left" : "right"));
				}
				break;                                                  // (one of them traced a time)
			}
		}
		if (!wsEase) return false;
		Vector2 d = wsEaseAt - pos.xy;
		double left = d.Length();
		if (left <= 10.0) { wantYaw = AngleTo(leader); return WsGo((0, 0), 0); }
		if (!WsStep(d / left, min(left, 32.0))) { wsEase = false; return false; }
		wantYaw = WsYaw(d);
		return WsGo(d / left, min(FM_SPEED, left));
	}

	// ==== once a tic (marine.zs Think), when nothing else moves him. true: his way this tic is settled here: his speed is set (wsGoes), or
	// he is to come after you as he was about to (wsGoes false). false: as it was before there was a brain
	bool StandMove(double gap, bool sees)
	{
		wsGoes = false; wsRays = 0;
		if (!BrainOn() || duelOn || against || staying || isDown || heDown || hunting || (InHall() && !HallTactics()) || !OnFloor() || hand == null || level.MapName.Left(5) ~== "RSQAR"
			|| (CurSector != null && CurSector.floordata != null))             // (on a lift: it is taken as it was)
		{
			WsForget();
			return false;
		}
		bool wasMoving = wsMoved;
		wsMoved = false;
		bool mine = WsStand(gap, sees, wasMoving);
		wsTics++; wsRayAll += wsRays; wsRayMost = max(wsRayMost, wsRays);
		if (!mine || !wsGoes) return mine;
		// (as after FightMove: this is not being stuck. And his trail so far is behind him, as when he holds beside you)
		bump = 0; stalls = 0;
		markTic = level.maptime; markDist = 1000000.0;
		if (directOk && gap < LxFar()) at = hand.Newest() + 1;
		return true;
	}

	void WsForget()
	{
		wsHas = false; wsAxSet = false; wsStage = 0; wsFollow = false; wsEase = false; wsDoor = false; wsDPSet = false; wsThinSet = false;
		wsStill = 0; wsLost = 0; wsIn = 0; wsEyes = 0; wsStuck = 0; wsMoved = false; wsAwake = false; wsUnseen = 0; wsNone = false;
	}

	private bool WsStand(double gap, bool sees, bool wasMoving)
	{
		int now = level.maptime;
		WsLines();
		if (((now + born) % 9) == 4 || (foe != null && !wsAxSet)) WsLook();
		if (foe != null || wsAwake) wsFightTic = now;
		bool inFight = now < wsFightTic + 35 && wsAxSet;
		// ---- he asked for a step and got none, five tics running: something the traces do not know stands there
		if (wasMoving && (pos.xy - lastPos.xy).Length() < 0.7) wsStuck++; else wsStuck = 0;
		if (wsStuck >= 5)
		{
			wsStuck = 0;
			wsBad = wsSpot; wsBadTic = now;
			if (wsEase) wsBad = wsEaseAt;
			wsHas = false; wsEase = false; wsDoor = false; wsStage = 0; wsNext = min(wsNext, now);
		}
		// ---- your guns, before anything else. In a fight at once, and your eyes after a quarter of a second; at ease only a gun that is
		// held on him, or fired (you look at a man you talk to, and walk up to him to press Use)
		int inA = WsInLine(pos.xy, WS_LINE + (now < wsOutTic + 14 ? 4.0 : 0.0), 0, 1, true);
		int inB = inA >= 0 ? -1 : WsInLine(pos.xy, WS_LINE, 2, 2, true);
		wsIn = inA >= 0 ? wsIn + 1 : 0;
		wsEyes = inB >= 0 ? wsEyes + 1 : 0;
		if (inFight)
		{
			if (inA >= 0 && WsOut(inA)) return true;
			if (wsEyes >= 9 && WsOut(2)) return true;
		}
		else if (inA >= 0 && leader.player != null)
		{
			bool vr = RSQCO_Hands.InVR(leader);
			if (((leader.player.cmd.buttons & BT_ATTACK) != 0 || (vr && wsIn >= 9 && gap > 80.0)) && WsOut(inA)) return true;
		}
		// ---- a door you have gone through
		if (wsStage == 0) WsDoorLook();
		if (WsDoorGo(gap, inFight)) return true;
		if (!inFight)
		{
			wsHas = false; wsAxSet = false; wsStage = 0; wsFollow = false; wsNone = false;
			return WsAtEase(gap, sees, leader.pos.z - pos.z);
		}
		wsEase = false;
		// ---- you are far off, or out of his sight for a second: after you
		wsUnseen = sees ? 0 : wsUnseen + 1;
		if (gap > Leash() || wsUnseen > 35) { wsHas = false; wsStage = 0; return true; }
		if (wsHas && (wsSpot - leader.pos.xy).Length() > 480.0) wsHas = false;      // (you, or he, were put somewhere else)
		// ---- you are running
		if (leader.vel.xy.Length() > WS_FAST) wsFastTic = now;
		if (wsFastTic > 0 && now < wsFastTic + WS_EVERY)
		{
			wsStage = 0;
			wsFollow = gap > (wsFollow ? 112.0 : 160.0);
			if (wsFollow) { wsHas = false; return true; }
			if (!wsHas || !wsThere) { wsSpot = pos.xy; wsHas = true; wsThere = true; wsBent = false; }
			return WsRoam();
		}
		wsFollow = false;
		if (foe == null) wantYaw = wsBack && bnBehind > 0.25 ? wsBackA : wsAx;      // nothing to shoot at just now: he faces them, or what is behind you
		if (WsPass(gap)) return true;
		// ---- he has just stepped aside to shoot past you (marine.zs Fight): that is his place now
		if (now <= flankTic + 2 && flankDir.Length() > 0.5) { wsSpot = pos.xy; wsHas = true; wsThere = true; wsBent = false; }
		bool cover = BnCover();
		if (cover && !wsCovered) wsNext = min(wsNext, now);
		wsCovered = cover;
		if (wsHas && (cover || BnBand() >= 2) && (wsSpot - leader.pos.xy).Length() > WS_NEED + 16.0) { wsHas = false; wsStage = 0; wsNext = now; }      // (his place was a far one, and now you need him)
		// ---- he has loaded behind something a few steps from where he stood: back there, not off to another place (sharp.zs)
		if (KxBackOut()) { wsStage = 0; wsNext = now + 35; }
		// (you have berserk, so has he: that goes before standing. sharpguns.zs GxGoesIn)
		if (gxZerk && now >= loadUntil && GxMove()) return true;
		// ---- it is after you, nothing is after him: he plants his feet and shoots, and loads there too, or behind something close by (sharp.zs KxPlants). (Only WsRoam knew of
		// that, and every half second the choice below gave him another place to walk to: 268 units in two seconds. Then he gave ground to load: 146)
		if (foe != null && KxMay(gap) && ((gxHas && now < loadUntil) || KxFar()))
		{
			if (now < loadUntil - 4 && foeSeen >= now - 70) { wsStage = 0; wsNext = now + WS_EVERY; return KxHides(); }
			if (foeSeen == now)
			{
				wsSpot = pos.xy; wsHas = true; wsThere = true; wsBent = false; wsNone = false;
				wsStage = 0; wsNext = now + WS_EVERY;           // (it is out of his sight for a moment, or dead: no new place before that)
				kxFeet = pos.xy; kxFeetTic = now;
				return WsGo((0, 0), 0);
			}
		}
		// ---- the choice, a little of it each tic
		if (wsStage == 0 && now >= wsNext) { WsBegin(); wsStage = 1; wsNext = now + WS_EVERY; }
		else if (wsStage == 1)
		{
			for (int n = 0; n < WS_ADAY && wsIx < wsX.Size(); n++) { if (WsScore(wsIx)) wsIx++; else WsDrop(wsIx); }
			if (wsIx >= wsX.Size()) wsStage = 2;
		}
		else if (wsStage == 2 && wsRays == 0)
		{
			if (!WsTry()) wsStage = 3;
		}
		else if (wsStage == 3 && wsRays == 0) { wsStage = 0; WsChoose(); }
		if (GxMove()) return true;                                      // (he gives ground while he loads, or goes in with his fists: sharpguns.zs)
		if (!wsHas && wsNone) return false;                             // nowhere good: FightMove
		if (!wsHas) return WsGo((0, 0), 0);                             // choosing: a third of a second
		return WsWalk();
	}
}
