// RSQ Droplets: the handler. Play side: where blood lands (decided once, when it is shed), the tiles it lands on and
// the log of marks. UI side (paint.zs, an extension of this class): paints the log onto the tiles' canvases.
//
// THE IDEA. Droplets 1.3.1 made every drop an actor that traced a line every tic, and every mark it left an actor
// that ticked for ever. Here a drop is decided the tic it is shed: its arc is traced in a few chords, the drop itself
// is one engine particle that lives exactly until the arc ends, and the mark is a row in a log that the painter draws
// into a texture when the drop arrives. A floor, wall or ceiling shows its blood on one flat model (a tile) whose
// skin is that texture. No actor per drop, no actor per mark, nothing ticking, and the marks never run out.

class RSDR_Handler : EventHandler
{
	const TMAX = 48;            // canvases declared in ANIMDEFS.rsdr (tools/gen_data.py)
	const TSIZE = 512;          // a tile: 512 x 512 texels, one texel a map unit
	const THALF = 256;
	const LOGCAP = 4096;        // marks remembered for a reload (older ones stay painted until then)
	const K_FLOOR = 0;
	const K_CEIL = 1;
	const K_WALL = 2;
	const STEP = 4;             // tics per traced chord of an arc
	const MAXFLY = 48;          // a drop that has not landed by then leaves nothing
	const EV_SOUND = 0;
	const EV_POOL = 1;
	const EV_DRIP = 2;

	// ---- tiles (saved) ----
	Actor tAct[TMAX];
	int tKind[TMAX];            // K_*
	int tGen[TMAX];             // goes up each time the tile is given to a new place: the painter wipes it
	int tLast[TMAX];            // map tic of its newest mark (the oldest tile is the one reused)
	int tSec[TMAX];             // the one sector it serves, or -1: any sector at its height
	int tWSec[TMAX];            // wall on a door or lift face: the sector whose plane hides it when it moves, or -1
	int tWPlane[TMAX];          // ... 0 its floor, 1 its ceiling
	double tWZ[TMAX];           // ... that plane's height when the tile was placed
	double tOx[TMAX], tOy[TMAX], tOz[TMAX];   // where canvas (0, 0) is: floor (west, north), wall (start, top)
	double tUx[TMAX], tUy[TMAX];              // wall: the map direction of canvas +x
	double tD[TMAX];                          // wall: its plane (normal . point)
	int tOcc[768];              // TMAX * 16: floor tiles, a bit per 32 x 32 block that holds blood (boot prints)
	int tCol[TMAX];             // the colour of the tile's newest big mark (boot prints take it)
	int nWatch;                 // tiles with a plane to watch

	// ---- the log (saved): four ints a mark ----
	Array<int> lgA;             // tile | gen << 6 | cx << 14 | cy << 23
	Array<int> lgB;             // shape | orient << 8
	Array<int> lgC;             // colour
	Array<int> lgT;             // the map tic it appears
	int lgHead;                 // marks ever logged

	// ---- things that happen later (saved) ----
	Array<int> evT, evK, evN, evC;
	Array<double> evX, evY, evZ;
	Array<Actor> evA;
	int evNext;

	// ---- wounded monsters that leave a trail, boots, hands ----
	Array<Actor> bleed;
	Array<Actor> bab;                       // Babel's floor spots waiting to land (BabelSpots)
	transient bool babAsked;
	transient class<Actor> babCls;          // Project Babel's BloodSpot, when Babel is loaded
	int cBabel, cBabSeen;
	Array<int> bleedN;
	double stepX[MAXPLAYERS], stepY[MAXPLAYERS];
	int stepN[MAXPLAYERS], stepCol[MAXPLAYERS];
	double hx[16], hy[16], hz[16];              // each player's two hands a tic ago (2 * player + hand)
	double hvx[16], hvy[16], hvz[16];           // ... and their speed, units a tic
	int hOk[16];

	// ---- the trace's answer ----
	int hitKind;                // -1 nothing, else K_*
	int hitT;                   // tics until it lands
	Vector3 hitPos;
	Line hitLine;
	int hitSide;
	Sector hitSec;

	// ---- counters (debug) ----
	int cHits, cTraces, cParts, cMarks, cTiles, cSwing, cPrints, cOther, cBehind;
	double msEmit, msTick;

	static RSDR_Handler Get() { return RSDR_Handler(EventHandler.Find("RSDR_Handler")); }

	override void WorldLoaded(WorldEvent e)
	{
		if (e.IsSaveGame || e.IsReopen) return;
		for (int i = 0; i < TMAX; i++) { tSec[i] = -1; tWSec[i] = -1; }
		evNext = int.max;
	}

	// Only vanilla's own blood is taken, and only when no other mod has: Brutal Doom's blood (RSQ Optimization's job)
	// and any monster pack's own blood class are left alone.
	override void CheckReplacement(ReplaceEvent e)
	{
		if (!rsdr_on || e.Replacee == null) return;
		if (e.Replacement != null && e.Replacement != e.Replacee) return;
		Name n = e.Replacee.GetClassName();
		if (n == 'Blood') e.Replacement = 'RSDR_Blood';
		else if (n == 'BloodSplatter' || n == 'AxeBlood') e.Replacement = 'RSDR_Splatter';
		else if (n == 'BlueBlood' || n == 'BlueBlood_LM') e.Replacement = 'RSDR_BloodBlue';
		else if (n == 'GreenBlood' || n == 'GreenBlood_LM') e.Replacement = 'RSDR_BloodGreen';
		else if (n == 'YellowBlood_LM') e.Replacement = 'RSDR_BloodYellow';
		else if (n == 'OrangeBlood_LM') e.Replacement = 'RSDR_BloodOrange';
		else if (n == 'BlackBlood_LM') e.Replacement = 'RSDR_BloodBlack';
	}

	clearscope int Budget() { return clamp(rsdr_tiles, 4, TMAX); }
	double Grav() { return level.gravity * 0.00125 * clamp(rsdr_gravity, 0.1, 2.0); }

	// ======================================================================================================
	// The arc. A particle moves by its speed and then gains its acceleration, so after n tics a drop is at
	// p + v n - g n (n - 1) / 2. The same formula gives the chords, so the mark is where the particle ends.
	// ======================================================================================================
	bool Fly(Actor tr, Vector3 p0, Vector3 v, double g)
	{
		FLineTraceData d;
		Vector3 a = p0;
		hitKind = -1;
		// Three or four chords for the whole arc: the chord length comes from how long the drop would take to reach
		// the floor under the wound (a chord of 8 tics sags 8 units under the true arc at its middle, at most).
		double h = max(1.0, p0.z - tr.floorz);
		int step = g > 0.001 ? clamp(int((v.z + sqrt(v.z * v.z + 2 * g * h)) / g / 3 + 1), STEP, 8) : 8;     // (a map may have no gravity)
		for (int n = 0; n < MAXFLY; n += step)
		{
			int m = n + step;
			Vector3 b = p0 + v * m;
			b.z -= g * m * (m - 1) * 0.5;
			Vector3 seg = b - a;
			double len = seg.Length();
			if (len < 0.05) { a = b; continue; }
			cTraces++;
			// (each chord is traced a unit past its end, so a surface exactly at a chord's end is not stepped over)
			if (tr.LineTrace(atan2(seg.y, seg.x), len + 1, -asin(seg.z / len), TRF_THRUACTORS | TRF_ABSPOSITION, a.z, a.x, a.y, d)
				&& d.HitType != TRACE_HitNone)
			{
				hitT = max(1, n + int(step * d.Distance / len + 0.5));
				hitPos = d.HitLocation;
				hitSec = d.HitSector;
				if (d.HitType == TRACE_HitFloor) hitKind = d.Hit3DFloor ? -1 : K_FLOOR;
				else if (d.HitType == TRACE_HitCeiling) hitKind = (d.Hit3DFloor || d.HitTexture == skyflatnum) ? -1 : K_CEIL;
				else if (d.HitType == TRACE_HitWall && d.HitLine)
				{
					hitKind = (d.HitTexture == skyflatnum) ? -1 : K_WALL;
					hitLine = d.HitLine; hitSide = d.LineSide;
				}
				return true;
			}
			a = b;
		}
		hitT = MAXFLY;
		return false;
	}

	// ======================================================================================================
	// Liquids take no marks. A floor is liquid by its terrain, or by the names Droplets knew.
	// ======================================================================================================
	Array<int> liqSec;          // per sector: 0 not asked, 1 dry, 2 liquid
	bool IsLiquid(Sector s)
	{
		if (liqSec.Size() != level.sectors.Size()) { liqSec.Resize(level.sectors.Size()); for (int i = 0; i < liqSec.Size(); i++) liqSec[i] = 0; }
		int i = s.Index();
		if (liqSec[i]) return liqSec[i] == 2;
		bool liq = false;
		let td = s.GetFloorTerrain(Sector.floor);
		if (td && td.IsLiquid) liq = true;
		else
		{
			String n = TexMan.GetName(s.GetTexture(Sector.floor));
			n = n.MakeUpper();
			String p4 = n.Left(4), p5 = n.Left(5), p6 = n.Left(6);
			liq = p6 == "NUKAGE" || p5 == "BLOOD" || p5 == "SLIME" && n.Mid(5, 2).ToInt() <= 8 || p4 == "LAVA" || p6 == "FWATER"
				|| p5 == "F_HWA" || p5 == "F_PWA" || p5 == "F_VWA" || p5 == "P_VWA" || p6 == "F_WATR" || p6 == "FLTFLW" || p6 == "FLTWAW"
				|| p6 == "FLTLAV" || p6 == "FLTSLU" || p6 == "FLATHU" || p4 == "X_00" || p4 == "X_01";
		}
		liqSec[i] = liq ? 2 : 1;
		return liq;
	}

	// ======================================================================================================
	// Tiles
	// ======================================================================================================
	int TakeTile(int kind)
	{
		int n = Budget(), best = -1, old = int.max;
		for (int k = 0; k < n; k++)
		{
			if (!tAct[k]) { best = k; break; }
			if (tLast[k] < old) { old = tLast[k]; best = k; }
		}
		class<Actor> cls = kind == K_FLOOR ? "RSDR_TileF" : kind == K_CEIL ? "RSDR_TileC" : "RSDR_TileW";
		if (tAct[best] && tAct[best].GetClass() != cls) { tAct[best].Destroy(); tAct[best] = null; }
		if (tWSec[best] >= 0) nWatch--;
		if (kind == K_CEIL) nWatch++;
		tKind[best] = kind;
		tGen[best] = (tGen[best] + 1) & 255;
		tLast[best] = level.maptime;
		tSec[best] = -1; tWSec[best] = -1; tCol[best] = 0;
		for (int i = 0; i < 16; i++) tOcc[best * 16 + i] = 0;
		if (!tAct[best])
		{
			tAct[best] = Actor.Spawn(cls, (0, 0, 0), NO_REPLACE);
			tAct[best].sprite = Actor.GetSpriteIndex(best < 24 ? 'RSDT' : 'RSDU');
			tAct[best].frame = best % 24;
		}
		tAct[best].bInvisible = false;
		cTiles++;
		return best;
	}

	// A floor that can move on its own (it has a tag) keeps its blood to itself, so the blood rides with it; every
	// other floor shares a tile with whatever lies at the same height. A ceiling always keeps its own (doors).
	int FlatTile(Sector sec, Vector3 p, bool ceil, int margin)
	{
		int n = Budget(), kind = ceil ? K_CEIL : K_FLOOR;
		int key = (ceil || sec.CountTags() > 0) ? sec.Index() : -1;
		for (int k = 0; k < n; k++)
		{
			let a = tAct[k];
			if (!a || tKind[k] != kind || tSec[k] != key) continue;
			if (abs((ceil ? tOz[k] : a.pos.z) - p.z) > 0.6) continue;
			double cx = p.x - tOx[k], cy = tOy[k] - p.y;
			if (cx < margin || cy < margin || cx > TSIZE - margin || cy > TSIZE - margin) continue;
			return k;
		}
		int k = TakeTile(kind);
		tSec[k] = key;
		tOx[k] = floor(p.x) - THALF; tOy[k] = floor(p.y) + THALF; tOz[k] = p.z;
		tAct[k].SetOrigin((tOx[k] + THALF, tOy[k] - THALF, p.z - (ceil ? 1 : 0)), false);
		tAct[k].angle = 0; tAct[k].roll = 0;
		if (ceil) { tWSec[k] = sec.Index(); tWPlane[k] = 1; tWZ[k] = p.z; }
		return k;
	}

	void LogMark(int k, int cx, int cy, int shape, int orient, int col, int due)
	{
		int a = k | (tGen[k] << 6) | (cx << 14) | (cy << 23);
		int b = shape | (orient << 8);
		if (lgA.Size() < LOGCAP) { lgA.Push(a); lgB.Push(b); lgC.Push(col); lgT.Push(due); }
		else { int i = lgHead % LOGCAP; lgA[i] = a; lgB[i] = b; lgC[i] = col; lgT[i] = due; }
		lgHead++;
		tLast[k] = level.maptime;
		cMarks++;
	}

	// A mark on a floor or a ceiling. False on a liquid, a slope or a 3D floor (no mark there).
	bool MarkFlat(Sector sec, Vector3 p, bool ceil, int shape, int orient, int col, int due)
	{
		if (!sec) return false;
		if (ceil ? sec.ceilingplane.isSlope() : sec.floorplane.isSlope()) return false;
		if (!ceil && IsLiquid(sec)) return false;
		int sz = RSDR_Stamps.size[shape];
		int big = max(sz & 255, sz >> 8);
		int k = FlatTile(sec, p, ceil, big / 2 + 2);
		int cx = int(p.x - tOx[k]), cy = int(tOy[k] - p.y);
		LogMark(k, cx, cy, shape, orient, col, due);
		if (!ceil && big >= 7) { tOcc[k * 16 + (cy >> 5)] |= 1 << (cx >> 5); tCol[k] = col; }
		return true;
	}

	// A mark on a wall. The wall's solid part is found from the two sectors, the mark is kept inside it, and a
	// face that belongs to a door or a lift is hidden while that door or lift is away from where it was.
	bool MarkWall(Line l, int side, Vector3 p, int shape, int col, int due, bool runs)
	{
		Sector fs = side ? l.backsector : l.frontsector;
		Sector bs = side ? l.frontsector : l.backsector;
		if (!fs) return false;
		double lo = fs.floorplane.ZatPoint(p.xy), hi = fs.ceilingplane.ZatPoint(p.xy);
		int wsec = -1, wplane = 0; double wz = 0;
		if (bs)
		{
			double bf = bs.floorplane.ZatPoint(p.xy), bc = bs.ceilingplane.ZatPoint(p.xy);
			if (p.z <= bf + 0.5) { hi = bf; wsec = bs.Index(); wplane = 0; wz = bf; }
			else if (p.z >= bc - 0.5) { lo = bc; wsec = bs.Index(); wplane = 1; wz = bc; }
			else return false;          // the open middle: a grate or a window
		}
		int sz = RSDR_Stamps.size[shape];
		int sw = sz & 255, sh = sz >> 8;
		Vector2 dir = l.delta.Unit();
		double len = l.delta.Length();
		double along = (p.xy - l.v1.p) dot dir;
		if (len < sw + 2 || hi - lo < sh + 2)
		{
			shape = RSDR_Stamps.SPECK + random[RSDR](0, RSDR_Stamps.SPECK_N - 1); runs = false;
			sw = sh = 5;
			if (len < sw + 2 || hi - lo < sh + 2) return false;
		}
		along = clamp(along, sw * 0.5 + 1, len - sw * 0.5 - 1);
		double z = clamp(p.z, lo + sh * 0.5 + 1, hi - sh * 0.5 - 1);
		Vector2 at = l.v1.p + dir * along;
		Vector2 u = side ? -dir : dir;              // canvas +x; the normal (u.y, -u.x) points at the side that was hit
		Vector2 nrm = (u.y, -u.x);
		double pd = nrm dot at;
		int n = Budget(), k = -1, margin = max(sw, sh) / 2 + 2;
		double cx, cy;
		for (int i = 0; i < n; i++)
		{
			if (!tAct[i] || tKind[i] != K_WALL || tWSec[i] != wsec) continue;
			if (tUx[i] * u.x + tUy[i] * u.y < 0.9995 || abs(tD[i] - pd) > 0.5) continue;
			cx = (at.x - tOx[i]) * tUx[i] + (at.y - tOy[i]) * tUy[i];
			cy = tOz[i] - z;
			if (cx < margin || cy < margin || cx > TSIZE - margin || cy > TSIZE - 40) continue;
			k = i; break;
		}
		if (k < 0)
		{
			k = TakeTile(K_WALL);
			tUx[k] = u.x; tUy[k] = u.y; tD[k] = pd;
			tOx[k] = at.x - u.x * THALF; tOy[k] = at.y - u.y * THALF; tOz[k] = floor(z) + THALF;
			tAct[k].SetOrigin((at.x + nrm.x * 0.3, at.y + nrm.y * 0.3, tOz[k] - THALF), false);
			tAct[k].angle = atan2(u.y, u.x);
			tAct[k].roll = 90;
			if (wsec >= 0) { tWSec[k] = wsec; tWPlane[k] = wplane; tWZ[k] = wz; nWatch++; }
			cx = THALF; cy = tOz[k] - z;
		}
		int icx = int(cx), icy = int(cy);
		LogMark(k, icx, icy, shape, random[RSDR](0, 1), col, due);
		// the run: the same strand painted longer three times, as far as the wall goes down
		if (runs)
		{
			int strand = random[RSDR](0, RSDR_Stamps.RUN0_N - 1), mir = random[RSDR](0, 1);
			double room = z - lo - sh * 0.5;
			for (int r = 0; r < 3; r++)
			{
				int rs = (r == 0 ? RSDR_Stamps.RUN0 : r == 1 ? RSDR_Stamps.RUN1 : RSDR_Stamps.RUN2) + strand;
				int rh = RSDR_Stamps.size[rs] >> 8;
				if (rh + 1 > room) break;
				LogMark(k, icx, icy + sh / 2 + rh / 2 - 1, rs, mir, col, due + 10 + r * 22);
			}
		}
		return true;
	}

	// ======================================================================================================
	// Later
	// ======================================================================================================
	void Later(int kind, int at, Vector3 p, int col, int n, Actor a)
	{
		evK.Push(kind); evT.Push(at); evX.Push(p.x); evY.Push(p.y); evZ.Push(p.z); evC.Push(col); evN.Push(n); evA.Push(a);
		if (at < evNext) evNext = at;
	}

	void RunLater()
	{
		int now = level.maptime;
		evNext = int.max;
		for (int i = evT.Size() - 1; i >= 0; i--)
		{
			if (evT[i] > now) { if (evT[i] < evNext) evNext = evT[i]; continue; }
			int kind = evK[i], col = evC[i], n = evN[i];
			Vector3 p = (evX[i], evY[i], evZ[i]);
			Actor a = evA[i];
			evT.Delete(i); evK.Delete(i); evX.Delete(i); evY.Delete(i); evZ.Delete(i); evC.Delete(i); evN.Delete(i); evA.Delete(i);
			if (kind == EV_SOUND) S_StartSoundAt(p, "rsdr/drip", CHAN_AUTO, 0, n * 0.01, 2.0);
			else if (kind == EV_POOL) Pool(a, col, n);
			else if (kind == EV_DRIP) Drip(p, col, n);
		}
	}

	// The pool under a body: when the body has come to rest, six marks, each bigger, over four seconds.
	void Pool(Actor a, int col, int tries)
	{
		if (!a) return;
		if (a.vel.xy.Length() > 0.4 || a.pos.z - a.floorz > 2)
		{
			if (tries < 6) Later(EV_POOL, level.maptime + 12, a.pos, col, tries + 1, a);
			return;
		}
		Sector s = a.CurSector;
		Vector3 p = (a.pos.xy, a.floorz);
		int steps = a.radius < 22 ? 4 : a.radius < 36 ? 5 : 6;
		int orient = random[RSDR](0, 7), t = level.maptime;
		static const int wait[] = { 0, 12, 30, 55, 90, 135 };
		for (int i = 0; i < steps && i < RSDR_Stamps.POOL_N; i++)
			if (!MarkFlat(s, p, false, RSDR_Stamps.POOL + i, orient, col, t + wait[i])) break;
	}

	// A ceiling mark drips: a drop falls straight down and leaves a dot, a few times, then stops for good.
	void Drip(Vector3 p, int col, int left)
	{
		Sector s = level.PointInSector(p.xy);
		double fz = s.floorplane.ZatPoint(p.xy), g = Grav();
		double h = p.z - fz;
		if (h < 8) return;
		int t = int(sqrt(2 * h / g) + 1);
		Vector3 from = (p.x + frandom[RSDR](-3, 3), p.y + frandom[RSDR](-3, 3), p.z - 2);
		Drop(from, (0, 0, 0), g, t, col, 2.5);
		if (MarkFlat(s, (from.xy, fz), false, RSDR_Stamps.SPECK + random[RSDR](0, RSDR_Stamps.SPECK_N - 1), 0, col, level.maptime + t))
			Later(EV_SOUND, level.maptime + t, (from.xy, fz), 0, 35, null);
		if (left > 1) Later(EV_DRIP, level.maptime + random[RSDR](30, 90), p, col, left - 1, null);
	}

	// ======================================================================================================
	// The tic. With nothing due this is a few compares.
	// ======================================================================================================
	override void WorldTick()
	{
		int now = level.maptime;
		double t0 = rsdr_debug ? MSTimeF() : 0;
		if (now >= evNext) RunLater();
		if (rsdr_swing) Hands();
		if ((now & 7) == 3)
		{
			if (nWatch > 0) Watch();
			if (rsdr_boots) Boots();
		}
		if (bleed.Size() && now % 9 == 5) Trails();
		if (bab.Size() && (now & 3) == 1) BabelSpots();
		if (rsdr_debug)
		{
			msTick += MSTimeF() - t0;
			if (now % 350 == 349 && cBabSeen) Console.Printf("RSDR t%d: Babel floor spots painted %d of %d", now, cBabel, cBabSeen);
			if (now % 350 == 349)
				Console.Printf("RSDR t%d: hits %d (swung %d, other blood %d) traces %d particles %d marks %d (boot prints %d, walls behind %d) tiles placed %d, live %d; script ms so far: hits %.2f, handler tics %.2f", now, cHits, cSwing, cOther, cTraces, cParts, cMarks, cPrints, cBehind, cTiles, LiveTiles(), msEmit, msTick);
		}
	}

	// BABEL'S FLOOR BLOOD (owner 2026-12-17 00:55: one look for all floor blood). Project Babel's blood is its own
	// (BabelBlood replaces Blood), so Droplets only adds walls and trails to it; its floor spots (BloodSpot and its
	// green and blue kin, Babel's gore.zs) are sprites with Babel's own queue that deletes the oldest. With Paint
	// Babel's Blood on, each spot is painted into the floor where it lands, with Droplets' look (wet, neon, ripple,
	// drying), and the sprite goes. Babel's spot lands in its "Done" state, frame A to D (BLD1, 14 to 25 pixels wide
	// at 0.8): the stamp follows the frame. A spot on a slope, a 3D floor or a liquid stays Babel's.
	override void WorldThingSpawned(WorldEvent e)
	{
		if (!e.thing || !rsdr_on) return;
		NoDecals(e.thing);
		if (rsdr_others <= 0 || !rsdr_babel) return;
		if (!babAsked)
		{
			babAsked = true;
			String n = "BloodSpot";         // looked up as the game runs: without Babel there is no such class
			babCls = n;
			if (rsdr_debug) Console.Printf("RSDR: Babel's BloodSpot %s", babCls ? "found" : "not loaded");
		}
		if (!babCls) return;
		// BABEL'S QUESTION KEPT BY CLASS (work order item 17, 2026-12-23; codereads/Droplets.md step 4): every new thing's
		// line of ancestors was walked to see whether it is one of Babel's floor spots. That is a fact about its class,
		// so it is kept by the class's name (1 no, 2 yes) and the walk is made once a class.
		Name bn = e.thing.GetClassName();
		int bk = babKind.GetIfExists(bn);
		if (!bk)
		{
			bk = 1;
			for (class<Object> c = e.thing.GetClass(); c; c = c.GetParentClass())
			{
				if (c == babCls) { bk = 2; break; }
				if (c == 'Actor') break;
			}
			babKind.Insert(bn, bk);
		}
		if (bk == 2) { bab.Push(e.thing); cBabSeen++; }
	}
	transient Map<Name, int> babKind;

	// ONE WALL BLOOD (owner 2026-12-17 02:17, close the gaps). Droplets paints the walls for every blood it handles
	// (all of it; other mods' blood too with With Other Blood on), so the engine's blood decals would be a second, flat
	// wall blood beside its marks, untouched by its look. Two routes make them (QZD 17.3 engine survey,
	// 17_PARTICLES_FX section 2 and 13_ACTORS): the bleed traces behind a hit victim (p_map.cpp TraceBleed, decal
	// BloodSplat), stopped by the victim's NOBLOODDECALS; and a blood actor's own Decal stamped where it hits a wall
	// (Babel's FlyingBlood "bloodsplat", Brutal Doom's), stopped by an empty DecalGenerator (script cannot make one,
	// only copy one: RSDR_NoDecal has none). Bullet holes and scorch marks are not blood and keep theirs.
	transient Map<Name, int> decalKind;     // class -> 1 its decal is blood, 0 not

	void NoDecals(Actor a)
	{
		if (a.bIsMonster)
		{
			if (rsdr_others > 0 || OurBlood(a)) a.bNoBloodDecals = true;
			return;
		}
		if (rsdr_others <= 0 || a.player) return;
		Name n = a.GetClassName();
		int k;
		bool has;
		[k, has] = decalKind.CheckValue(n);
		if (!has)
		{
			String d = a.GetDecalName();
			d = d.MakeLower();
			k = d.IndexOf("blood") >= 0 ? 1 : 0;
			decalKind.Insert(n, k);
		}
		if (k) a.DecalGenerator = GetDefaultByType('RSDR_NoDecal').DecalGenerator;
	}

	void BabelSpots()
	{
		for (int i = bab.Size() - 1; i >= 0; i--)
		{
			let a = bab[i];
			if (!a) { bab.Delete(i); continue; }
			let done = a.FindStateByString("Done", true);
			if (!done || !a.InStateSequence(a.CurState, done))
			{
				if (a.GetAge() > 350) bab.Delete(i);     // never landed
				continue;
			}
			bab.Delete(i);
			Sector sec = a.CurSector;
			if (!sec) continue;
			double fz = sec.floorplane.ZatPoint(a.pos.xy);
			if (abs(fz - a.pos.z) > 2) continue;     // a 3D floor: Babel's
			String cn = a.GetClassName();
			int fixed = cn.IndexOf("Green") >= 0 ? 0x00FF00 : cn.IndexOf("Blue") >= 0 ? 0x0000FF : 0xFF0000;
			int fr = a.frame & 3, shape;
			if (fr == 2) shape = RSDR_Stamps.SPOT10 + random[RSDR](0, RSDR_Stamps.SPOT10_N - 1);
			else if (fr == 0) shape = RSDR_Stamps.SPOT13 + random[RSDR](0, RSDR_Stamps.SPOT13_N - 1);
			else shape = RSDR_Stamps.SPLAT + random[RSDR](0, RSDR_Stamps.SPLAT_N - 1);
			if (!MarkFlat(sec, (a.pos.xy, fz), false, shape, random[RSDR](0, 7), BloodCol(null, fixed), level.maptime)) continue;
			a.Destroy();
			cBabel++;
		}
	}

	int LiveTiles() { int c = 0; for (int k = 0; k < TMAX; k++) if (tAct[k]) c++; return c; }

	// A ceiling tile follows its ceiling; a tile on a door or lift face hides while the face is away.
	void Watch()
	{
		int n = Budget();
		for (int k = 0; k < n; k++)
		{
			if (!tAct[k] || tWSec[k] < 0) continue;
			Sector s = level.sectors[tWSec[k]];
			Vector2 at = tAct[k].pos.xy;
			double z = tWPlane[k] ? s.ceilingplane.ZatPoint(at) : s.floorplane.ZatPoint(at);
			if (tKind[k] == K_CEIL)
			{
				if (z != tOz[k]) { tOz[k] = z; tAct[k].SetOrigin((at, z - 1), true); }
			}
			else tAct[k].bInvisible = abs(z - tWZ[k]) > 1;
		}
	}

	// ======================================================================================================
	// Events
	// ======================================================================================================
	override void WorldThingDied(WorldEvent e)
	{
		let mo = e.Thing;
		if (!rsdr_on || !rsdr_pools || !mo || !mo.bIsMonster || mo.bNoBlood) return;
		if (!OurBlood(mo)) return;
		Later(EV_POOL, level.maptime + 30, mo.pos, BloodCol(mo, 0), 0, mo);
	}

	override void WorldThingDamaged(WorldEvent e)
	{
		let mo = e.Thing;
		if (!rsdr_on || !mo || !mo.bIsMonster || mo.bNoBlood) return;
		bool ours = OurBlood(mo);
		if (!ours)
		{
			// another mod's blood (Brutal Doom's): With Other Blood adds the walls, the runs and the trails (OtherHit)
			if (rsdr_others <= 0) return;
			if (e.Damage > 0 && e.DamageType != 'Drowning' && e.DamageType != 'Falling')
			{
				double t0 = rsdr_debug ? MSTimeF() : 0;
				OtherHit(mo, e.Inflictor, e.DamageSource, e.Damage);
				if (rsdr_debug) msEmit += MSTimeF() - t0;
			}
		}
		if (!rsdr_trails || mo.health <= 0) return;
		if (mo.health * 3 > mo.SpawnHealth() || bleed.Size() >= 16) return;
		if (bleed.Find(mo) != bleed.Size()) return;
		bleed.Push(mo); bleedN.Push(24);
	}

	void Trails()
	{
		for (int i = bleed.Size() - 1; i >= 0; i--)
		{
			let mo = bleed[i];
			if (!mo || mo.health <= 0 || bleedN[i] <= 0) { bleed.Delete(i); bleedN.Delete(i); continue; }
			if (mo.vel.xy.Length() < 0.5 && !mo.InStateSequence(mo.CurState, mo.SeeState)) continue;
			if (mo.pos.z - mo.floorz > 4) continue;
			int shape = random[RSDR](0, 3) ? RSDR_Stamps.SPECK + random[RSDR](0, RSDR_Stamps.SPECK_N - 1) : RSDR_Stamps.SPOT7 + random[RSDR](0, RSDR_Stamps.SPOT7_N - 1);
			Vector3 p = (mo.pos.x + frandom[RSDR](-6, 6), mo.pos.y + frandom[RSDR](-6, 6), mo.floorz);
			if (MarkFlat(mo.CurSector, p, false, shape, random[RSDR](0, 7), BloodCol(mo, 0), level.maptime + 4)) bleedN[i]--;
		}
	}

	// Is this monster's blood ours? (Another mod's blood class means another mod's blood.)
	static bool OurBlood(Actor mo)
	{
		class<Actor> c = mo.GetBloodType(0);
		while (c && c != 'Actor') { if (c == 'RSDR_Blood') return true; c = (class<Actor>)(c.GetParentClass()); }
		return false;
	}

	static int BloodCol(Actor victim, int fixed)
	{
		int c = fixed;
		if (!c && victim) c = victim.BloodColor;
		c &= 0xFFFFFF;
		if (!c) c = 0xFF0000;
		// The engine's blood colour is the bright one its particles use (vanilla: FF 00 00); a mark is Droplets' dark
		// red, about half of it. And a mark must not be black: black is "no blood" to the tile's shader.
		int r = ((c >> 16) & 255) * 7 / 16, g = ((c >> 8) & 255) * 7 / 16, b = (c & 255) * 7 / 16;
		if (max(r, max(g, b)) < 40) { r = max(r, 40); g = max(g, 34); b = max(b, 30); }
		return 0xFF000000 | (r << 16) | (g << 8) | b;
	}
}

// No decal: the empty DecalGenerator that RSDR_Handler.NoDecals copies onto a blood actor (script cannot make one).
class RSDR_NoDecal : Actor
{
	Default { +NOINTERACTION; +NOBLOCKMAP; }
}
