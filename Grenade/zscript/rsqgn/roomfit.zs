// =====================================================================================================================
// THE ROOM FIT (owner 2026-12-16 04:39: "some of the barrel explosions clip through, especially the big one, when it is
// inside. which is a shame as i love both of them"). RSQGN_CeilFit (explosions.zs) keeps a frame's top under the ceiling
// at the blast point, and that point only. The barrel art is wide (#6 Heavy reaches 124 units each side at x1, 247 at
// the default Barrel Explosion Size of 2; the mushroom 317), so its sides reached past walls and under the lower
// ceilings of door lintels and the rooms next door, and the engine hides whatever part of a sprite is behind those: the
// blast looked cut off. Nothing fitted it sideways.
//
// Once, when a barrel goes off (never per tic), the room is measured round the blast:
//   1 WALLS: 8 traces out to how far the chosen art reaches sideways (barrel_reach.zs, measured from the art itself by
//     tools/barrel_reach.py), at the height of the art's body;
//   2 SLIDE: the blast point moves away from walls that are closer than the art reaches, into the open part of the room
//     (at most SLIDE_MAX, 0.8 m, so it still reads as that barrel's; never through a wall: the move is traced too);
//   3 CEILINGS: the lowest ceiling over the footprint after the slide (the blast point and 8 points round it, each
//     inside the room), not just over the blast point. A sky ceiling counts as open;
//   4 SCALE: the art is scaled down, width and height together ("scaled, not scrunched", 11-27), until it fits both.
// The answer is the scale (1 = as designed) and where to play it; the per-tic ceiling fit still runs on top, unchanged.
// Cost: 8 traces, at most one more for the slide, and 9 sector lookups, once a barrel.
// =====================================================================================================================
class RSQGN_RoomFit play
{
	const DIRS = 8;
	const MARGIN = 4.0;      // map units kept clear of walls and ceilings
	const MIN_K = 0.3;       // never scaled below this: smaller reads as a different, weaker blast
	const MIN_BIG = 0.45;    // a big one (Heavy, the mega, the mushroom) squeezed below this plays #5 Snap instead
	const OPEN = 1e9;        // no ceiling over it: a sky
	const SLIDE_MAX = 32.0;  // the farthest a blast is slid off its barrel (0.8 m): further, it no longer reads as that barrel's

	// Explosions Fit the Room (RSQGN_CvKeep.Find('rsqgn_roomfit').GetBool()): on by default
	static bool On() { return RSQGN_CvKeep.Find('rsqgn_roomfit').GetBool(); }

	// how far art reaches at scale k: sideways, and up from the foot
	static double ReachW(int seq, bool flip, double k)
	{
		return k * (flip ? RSQGN_Reach.FlipW(seq) : RSQGN_Reach.W(seq));
	}
	static double ReachTop(int seq, bool flip, double k)
	{
		return k * (flip ? RSQGN_Reach.FlipTOP(seq) : RSQGN_Reach.TOP(seq));
	}

	// a: the blast (its pos is the blast point, its floorz the floor under it). seq/flip: what will play. k: its scale.
	// Returns: the scale to multiply k by (1 when it fits as it is), and the x and y to play it at.
	static double, double, double Fit(Actor a, int seq, bool flip, double k)
	{
		if (!a) return 1.0, 0, 0;
		Vector2 at = a.pos.xy;
		if (k <= 0) return 1.0, at.x, at.y;
		double w = ReachW(seq, flip, k);
		double top = ReachTop(seq, flip, k);
		if (w <= 1 || top <= 1) return 1.0, at.x, at.y;
		double foot = a.pos.z;

		// ---- 1 WALLS ----
		// the art's body: a third of the way up, under the ceiling over the blast point
		double room0 = a.ceilingz - foot;
		double tz = foot + clamp(min(top, room0) * 0.33, 8.0, max(8.0, room0 - 8.0));
		double free[DIRS];
		FLineTraceData t;
		bool cramped = false;
		for (int i = 0; i < DIRS; i++)
		{
			free[i] = w;
			if (a.LineTrace(i * 45.0, w + MARGIN, 0, TRF_ABSPOSITION | TRF_THRUACTORS, tz, at.x, at.y, t)
				&& (t.HitType == TRACE_HitWall || t.HitType == TRACE_HasHitSky))
			{
				free[i] = max(0.0, t.Distance - MARGIN);
				if (free[i] < w) cramped = true;
			}
		}

		// ---- 2 SLIDE ----
		Vector2 c = at;
		if (cramped)
		{
			Vector2 push = (0, 0);
			for (int i = 0; i < DIRS; i++)
			{
				double gap = w - free[i];
				if (gap > 0) push -= (cos(i * 45.0), sin(i * 45.0)) * gap;
			}
			// opposite walls cancel; the sum counts each wall about twice (its neighbours see it too)
			push *= 0.5;
			double len = push.Length();
			double most = min(w * 0.5, SLIDE_MAX);
			if (len > most) { push *= most / len; len = most; }
			if (len > 1)
			{
				Vector2 dir = push / len;
				if (a.LineTrace(atan2(dir.y, dir.x), len + MARGIN, 0, TRF_ABSPOSITION | TRF_THRUACTORS, tz, at.x, at.y, t)
					&& t.HitType != TRACE_HitNone)
				{
					len = max(0.0, t.Distance - MARGIN * 2);
				}
				c = at + dir * len;
				// the walls as seen from the new point, without new traces: a wall the slide moved toward is that much nearer,
				// one it moved away from that much further
				for (int i = 0; i < DIRS; i++) free[i] = max(0.0, free[i] - (dir.x * cos(i * 45.0) + dir.y * sin(i * 45.0)) * len);
			}
		}
		double minFree = w;
		for (int i = 0; i < DIRS; i++) minFree = min(minFree, free[i]);
		double kW = minFree / w;

		// ---- 3 CEILINGS ----
		double low = Ceil(a, c);
		for (int i = 0; i < DIRS; i++)
		{
			double r = min(free[i], w) * 0.85;
			if (r < 8) continue;
			low = min(low, Ceil(a, c + (cos(i * 45.0), sin(i * 45.0)) * r));
		}
		double kH = 1.0;
		if (low < OPEN)
		{
			double room = low - MARGIN - foot;
			kH = room > 1 ? room / top : MIN_K;
		}

		// ---- 4 SCALE ----
		double s = clamp(min(kW, kH), MIN_K, 1.0);
		return s, c.x, c.y;
	}

	// the ceiling at p, OPEN under a sky (open above)
	static double Ceil(Actor a, Vector2 p)
	{
		let sec = a.Level.PointInSector(p);
		if (!sec) return OPEN;
		if (sec.GetTexture(Sector.ceiling) == skyflatnum) return OPEN;
		return sec.ceilingplane.ZatPoint(p);
	}
}
