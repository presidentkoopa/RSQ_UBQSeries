// ============================================================================
// RSQ FX PHASE 3: the exact flight of a combat card (fx.zs C_EXACT: BD's own fire, smoke and trails in a fight).
//
// RSQ Gore's drop flight (emit.zs Fly) is one trace along the chord and the move that meets it; good for blood, a tic
// or a few units off for BD's effects at a wall (the rig's per-tic proof, 2026-12-03: a radius-8 spark showed one tic
// too long; a DOOMBOUNCE flame came back from the wall 3 units off and did not bounce off the floor at all). Here a
// combat card's missile flies as the engine moves BD's actor (p_mobj.cpp P_XYMovement / P_ZMovement, p_map.cpp
// FSlide::BounceWall, AActor::FloorBounceMissile), tic by tic against the one line the chord meets:
//   - XY: the move split in steps of radius - 1 (MAXMOVE 30 when that is 0 or less); a step whose box (BD's radius)
//     straddles the line is blocked, the actor stays at the last free step. A thin, fast actor whose box never touches
//     the line passes it, as BD's does (an ExplosionParticle flies on beyond a wall).
//   - Z after XY, then gravity while above the floor; the floor is met within 2 units (z <= floorz + 2), set on it.
//   - a wall bounce: the speed times WallBounceFactor (2 if under 1), mirrored about the line, the z speed kept; a
//     floor or ceiling bounce: the whole velocity, z reflected, times BounceFactor; AutoOff stops bouncing (a floor
//     bounce leaving under 3 up, any ceiling bounce) for an actor with gravity.
//   - otherwise it dies there: its Death splash and children where and when BD's would show them.
// A segment is (index i, position and velocity shown at i): its VisualThinker starts from x - (w + g), w + g, so that
// after its own tick (move, then gravity) it shows x with w left, exactly as the actor (emit.zs EmitVar's convention).
// ============================================================================

extend class RSQGO_Manager
{
	const FX_MAXMOVE = 30.0;
	const FX_MAX_SEG = 6;

	transient Array<int> xsI;                   // segment: first index
	transient Array<double> xsX, xsY, xsZ;      // the position its actor shows at that index
	transient Array<double> xsVX, xsVY, xsVZ;   // the velocity it has left there
	transient int xEndI, xHit;                  // the index it dies at (-1 lives on), how
	transient Vector3 xHitPos;

	// The engine's side of a point (p_maputil.h P_PointOnLineSidePrecise).
	static int FxSide(Line l, double x, double y)
	{
		return ((y - l.v1.p.y) * l.delta.x + (l.v1.p.x - x) * l.delta.y) > (1. / 65536) ? 1 : 0;
	}

	// The box (centre x, y; half size r) straddles the line within its bounding box (p_map.cpp PIT_CheckLine:
	// box-bbox test, then BoxOnLineSide == -1).
	static bool FxBoxOnLine(Line l, double x, double y, double r)
	{
		double lx0 = min(l.v1.p.x, l.v2.p.x), lx1 = max(l.v1.p.x, l.v2.p.x);
		double ly0 = min(l.v1.p.y, l.v2.p.y), ly1 = max(l.v1.p.y, l.v2.p.y);
		if (x + r <= lx0 || x - r >= lx1 || y + r <= ly0 || y - r >= ly1) return false;
		int s = FxSide(l, x - r, y - r);
		return FxSide(l, x + r, y - r) != s || FxSide(l, x - r, y + r) != s || FxSide(l, x + r, y + r) != s;
	}

	// One flight of card c from p0 / v0 (the actor's spawn values) for life tics: the segments and how it ends.
	void FxPlan(Actor src, int c, Vector3 p0, Vector3 v0, double g, int life)
	{
		let d = data;
		xsI.Clear(); xsX.Clear(); xsY.Clear(); xsZ.Clear(); xsVX.Clear(); xsVY.Clear(); xsVZ.Clear();
		xEndI = -1;
		xHit = HIT_NONE;
		let def = GetDefaultByType(d.cBDCls[c]);
		double rad = def ? def.radius : d.cRadius[c];
		double hgt = def ? def.height : 1;
		bool noGrav = def ? def.bNoGravity : g == 0;
		int bmask = d.cBounce[c];
		double wbf = d.cWallBF[c], bf = d.cBF[c];
		double maxmove = rad - 1;
		if (maxmove <= 0) maxmove = FX_MAXMOVE;
		// the moves done so far (k), where it stands (x) and the velocity of the next move (w)
		Vector3 x = p0, w = v0;
		int k = 0;
		Line skip = null;               // a line the actor passed through without touching it
		PushSeg(-1, x, w, g);           // the first segment: index 0 shows p0 + v0 (k = 0 here: see PushSeg)
		for (int seg = 0; seg < FX_MAX_SEG && k < life; seg++)
		{
			int left = life - k;
			// the floor and the ceiling it meets first (flat under its path: the sector at the start)
			double fz = FloorFor(x, rad);
			bool sky = boxSky;
			let sec = level.PointInSector(x.xy);
			double cz = sec ? sec.ceilingplane.ZatPoint(x.xy) : x.z + 4096;
			int tf = -1, tc = -1;
			{
				double z = x.z, vz = w.z;
				for (int m = 1; m <= left; m++)
				{
					z += vz;
					if (z + hgt > cz) { tc = m; break; }
					if (z <= fz + STEP_FLOOR) { tf = m; break; }
					vz -= g;
				}
			}
			int tEnd = tf >= 0 ? tf : (tc >= 0 ? tc : left);
			// the line the chord meets first, then the engine's steps against it
			int tw = -1;
			Vector3 wPos;
			Line wl = null;
			Vector3 pEnd = PosAt(x, w, g, tEnd);
			Vector3 dv = level.Vec3Diff(x, pEnd);
			double len = dv.Length();
			if (len >= 1)
			{
				FLineTraceData tr;
				src.LineTrace(atan2(dv.y, dv.x), len + rad + 2, -atan2(dv.z, dv.xy.Length()), TRF_THRUACTORS | TRF_ABSPOSITION,
					x.z, x.x, x.y, tr);
				if (tr.HitType == TRACE_HitWall && tr.HitLine && tr.HitLine != skip) wl = tr.HitLine;
			}
			if (wl)
			{
				Vector2 q = x.xy;
				int s0 = FxSide(wl, q.x, q.y);
				for (int m = 1; m <= tEnd && tw < 0; m++)
				{
					Vector2 mv = (w.x, w.y);
					double sp = max(abs(mv.x), abs(mv.y));
					int steps = sp > maxmove ? int(1 + sp / maxmove) : 1;
					for (int st = 1; st <= steps; st++)
					{
						Vector2 qn = q + mv * (double(st) / steps);
						if (FxBoxOnLine(wl, qn.x, qn.y, rad))
						{
							tw = m;
							wPos = (q.x + mv.x * (double(st - 1) / steps), q.y + mv.y * (double(st - 1) / steps), 0);
							break;
						}
					}
					if (tw < 0)
					{
						q += mv;
						if (FxSide(wl, q.x, q.y) != s0) { skip = wl; break; }      // through it, untouched
					}
				}
			}
			// the first of floor, ceiling, wall
			int ev = HIT_NONE, tm = left;
			if (tw >= 0 && (tf < 0 || tw <= tf) && (tc < 0 || tw <= tc)) { ev = HIT_WALL; tm = tw; }
			else if (tf >= 0) { ev = HIT_FLOOR; tm = tf; }
			else if (tc >= 0) { ev = HIT_CEILING; tm = tc; }
			if (ev == HIT_NONE)
			{
				if (skip && tEnd < left)
				{
					// passed a line: go on from there (the next trace starts beyond it)
					x = PosAt(x, w, g, tEnd);
					w.z -= g * tEnd;
					k += tEnd;
					continue;
				}
				return;                 // it lives its whole life (or the cap) in the air
			}
			// the move tm: z moves, then gravity while above the floor; xy as the event says
			double wz = w.z - g * (tm - 1);         // the z speed of move tm
			Vector3 at = PosAt(x, w, g, tm);
			double zAfter = at.z;
			bool grav = zAfter > fz && !noGrav;
			if (ev == HIT_WALL) at = (wPos.x, wPos.y, zAfter);
			int i = k + tm - 1;                     // the index it shows this at
			bool bounce = false;
			Vector3 nw;
			if (ev == HIT_WALL && (bmask & RSQGO_Data.B_WALLS))
			{
				double la = atan2(wl.delta.y, wl.delta.x) + (FxSide(wl, at.x, at.y) == 1 ? 180 : 0);
				double na = 2 * la - atan2(w.y, w.x);
				double ml = (w.xy).Length() * wbf;
				if (ml < 1) ml = 2;
				nw = (cos(na) * ml, sin(na) * ml, grav ? wz - g : wz);
				bounce = true;
			}
			else if (ev == HIT_FLOOR && (bmask & RSQGO_Data.B_FLOORS) && !sky)
			{
				at.z = fz;
				double vz = grav ? wz - g : wz;
				nw = (w.x * bf, w.y * bf, -vz * bf);
				bounce = true;
				if ((bmask & RSQGO_Data.B_AUTOOFF) && !noGrav && nw.z < 3) bmask = 0;
			}
			else if (ev == HIT_CEILING && (bmask & RSQGO_Data.B_CEILINGS))
			{
				at.z = cz - hgt;
				double vz = grav ? wz - g : wz;
				nw = (w.x * bf, w.y * bf, -vz * bf);
				bounce = true;
				if ((bmask & RSQGO_Data.B_AUTOOFF) && !noGrav) bmask = 0;
			}
			if (!bounce)
			{
				if (ev == HIT_FLOOR) at.z = fz;
				if (ev == HIT_CEILING) at.z = cz - hgt;
				xEndI = i;
				xHit = (ev == HIT_FLOOR && sky) ? HIT_NONE : ev;
				xHitPos = at;
				return;
			}
			// the bounce: from index i it shows `at` with nw left
			PushSeg(i, at, nw, g);
			skip = null;
			x = at;
			w = nw;
			k = i + 1;
		}
	}

	// A segment shown from index i (-1: the first, from the spawn values themselves).
	private void PushSeg(int i, Vector3 at, Vector3 w, double g)
	{
		if (i < 0)
		{
			xsI.Push(0); xsX.Push(at.x); xsY.Push(at.y); xsZ.Push(at.z);
			xsVX.Push(w.x); xsVY.Push(w.y); xsVZ.Push(w.z);
			return;
		}
		// start values s, u: s + u = at, u - g = w (emit.zs EmitVar / the VisualThinker: move, then gravity)
		Vector3 u = (w.x, w.y, w.z + g);
		Vector3 s = at - u;
		xsI.Push(i); xsX.Push(s.x); xsY.Push(s.y); xsZ.Push(s.z);
		xsVX.Push(u.x); xsVY.Push(u.y); xsVZ.Push(u.z);
	}

	// Process for an exact flying card (emit.zs Process calls it): the planned segments, its children along them, and
	// where it dies its Death splash, floor or wall children, decal, landing sound.
	void ProcessExact(int c, Actor src, Vector3 p0, Vector3 v0, double ang, int delay, int depth, double g, int v,
		bool draw, bool pure, bool uw)
	{
		let d = data;
		FxPlan(src, c, p0, v0, g, d.cLife[c]);
		// the plan, copied: the children below fly their own (re-entrant)
		Array<int> sI; Array<double> sX, sY, sZ, sVX, sVY, sVZ;
		sI.Copy(xsI); sX.Copy(xsX); sY.Copy(xsY); sZ.Copy(xsZ); sVX.Copy(xsVX); sVY.Copy(xsVY); sVZ.Copy(xsVZ);
		int endI = xEndI;
		int hit = xHit;
		Vector3 hitPos = xHitPos;
		int n = sI.Size();
		for (int j = 0; j < n; j++)
		{
			int tS = sI[j];
			int tE = j + 1 < n ? sI[j + 1] : endI;
			Vector3 ps = (sX[j], sY[j], sZ[j]);
			Vector3 vs = (sVX[j], sVY[j], sVZ[j]);
			vtDepth = depth;
			if (draw) EmitVar(v, c, ps, vs, g, delay, tS, tE, 0, false, 0);
			RunKids(c, RSQGO_Data.P_DROP, src, ps, vs, g, ang, delay, 1 - tS, depth, tS, tE, 0, false, uw);
		}
		if (hit == HIT_NONE) return;
		int tDie = endI;
		Vector3 lp = hitPos;
		bool fx = !pure || draw;
		int grp = v >= 0 ? v - d.cVar0[c] : -1;
		if (hit == HIT_FLOOR)
		{
			if (d.cSpotC[c] && ResidueKeeps())
			{
				if (delay + tDie <= 0) PlaceSpot(lp, c, ang);
				else QueueActor("RSQGO_SpotFrom", lp, (ang, 0, 0), c, delay + tDie);
				statSpots++;
			}
			if (fx)
			{
				RunKids(c, RSQGO_Data.P_FLOOR, src, lp, (0, 0, 0), 0, ang, delay + tDie, 0, depth, 0, -1, 0, false);
				vtDepth = depth;
				Splash(c, d.cSpl0[c], d.cSplN[c], lp, delay + tDie, grp);
			}
		}
		else if (fx)
		{
			RunKids(c, RSQGO_Data.P_WALL, src, lp, (0, 0, 0), 0, ang, delay + tDie, 0, depth, 0, -1, 0, false);
			vtDepth = depth;
			Splash(c, d.cWSpl0[c], d.cWSplN[c], lp, delay + tDie, grp);
		}
		if (fx && d.cLandSound[c] != "") PushSound(c, lp, delay + tDie);
	}
}
