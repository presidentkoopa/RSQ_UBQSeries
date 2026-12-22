// RSQ Texture Lights: THE ROOM'S GLOW ON ITS FLOOR AND CEILING (FIELD, experimental, 2026-12-18).
//
// Owner 2026-12-18 14:15: "the right side wall is glowing in the first frame, but the floor it is connected to has no
// neon and no glow? does our floor and ceiling glow have these weird kind of limits?"
//
// THE LIMIT. Glow In The Dark's colour is the engine's sector glow: a band on a WALL, strongest where the wall meets
// the floor (or the ceiling) and gone a "glow height" up. The engine gives that band to walls only. A floor's own face
// never has it, so the colour stops dead at the foot of the wall.
//
// WHAT THIS DOES. The same band, carried on across the floor: as strong as the wall's at the seam, gone one glow height
// out from the wall. The same under the ceiling. For that a floor pixel has to know two things no shader is given:
// how far it is from the nearest wall, and its room's glow colour. Both come from canvases of the field:
//   RSTLGLF  per texel (16 units): the floor's height there (red, green) and the distance to the nearest wall that
//            rises from that floor, + 32 (blue). A texel inside a wall: red 255, blue 32 - how deep.
//   RSTLGLC  the same for the ceiling and the walls that come down from it
//   RSTLGLS  the sector there (red, green); blue: a corner for the vertical neon, see below
//   RSTLHDR  rows 4 and on, THE PALETTE: every sector's glow, three texels each (x = sector & 255, y = 4 + (sector >> 8) * 3;
//            a material can be given 9 textures of its own and the field has 9, so the palette lives in the numbers):
//            its floor's colour, its ceiling's colour, and both glow heights / 2. Read straight from the sector
//            (Sector.GetGlowColor), so whatever Glow In The Dark does to a room (a pulse, a re-roll, a flash, DOWN
//            red) is one or two fills, and a map's own glowing sectors work too. Nothing is repainted.
// A surface compares each texel's height with its own (pixelpos.y): a texel on a higher floor is a wall right there,
// one on a lower floor says nothing. The colours of the texels on its own level are blended, so two rooms on one
// level run into each other across a doorway with no seam.
//
// Nothing here is saved or changes the game.

extend class RSTL_Handler
{
	const GL_WORK = 8000;           // sums a tic (PCVR; owner 2026-12-18 14:15: "fuck quest. pcvr all the way")
	const GL_FAR = 96;              // distances past this are all "far" (GL_BIN below reaches farther than this)

	transient Array<int> glKey, glCx, glCy, glState, glVer, glSum;      // a 512-unit cell each; state 0 to do, 1 done
	transient Array<int> glFirst, glCount;                              // three run lists a cell (floor, ceiling, sector): cell * 3 + layer
	transient Array<int> glPos, glCol;
	transient Array<int> glSecFirst, glSecCount, glSecs;                // the sectors in each cell
	transient Map<int, int> glMap;
	transient Array<int> glRoom, glSRoom, glORoom;      // how much fits in each cell's places: its eight layers' runs, its rooms, its table (sheets.zs StoreRuns)
	transient int glSerial;
	// the cell being worked out
	transient int glJob, glStage, glAt;
	transient Array<int> glTS;                  // per texel: its sector, -1 in a wall, -2 unknown (a slope)
	transient Array<int> glThin;                // per texel: 1 a thin wall or shut door passes through it (for RF_Shadow)
	// THE EDGES OF FLOORS AND CEILINGS (owner 2026-12-19 00:43: "if neon is on the wall where it meets the floor, should it
	// not also be on the floor where it meets the wall?"). Neon's lines were on walls only, so a floor or a ceiling seen
	// without its wall (a step from above, the underside of a lowered ceiling) had no edge at all. Per texel and layer
	// (0 floor, 1 ceiling) the three nearest edge LINES within GL_EDGE units of the texel's middle: a wall, or a line the
	// floor's (ceiling's) height changes at. Each as the distance to the line and the direction to it, so the shader
	// knows the line to a quarter unit though the picture is 16 units a texel. Only lines whose nearest point to the
	// texel's middle is inside the line (not its end): a stored line is a real edge there.
	// A CANVAS IS PAINTED ONLY AS FAR AS THE GAME'S WINDOW IS WIDE (seen on the rig 2026-12-19: in an 800 wide window
	// nothing landed past x 800 of a 1280 wide canvas, whichever way it was filled; in a 1300 wide one all of it did). So
	// no canvas is wider than 512 (the smallest window is 640): the three pictures are each two wide, and the right
	// halves hold the TWO nearest edges (three are kept, so a tie is settled the same way everywhere):
	//   RSTLGLF x + 256: the floor's   red d1, green a1, blue d2      RSTLGLC x + 256: the ceiling's, the same
	//   RSTLGLS x + 256: red the floor's a2, green the ceiling's a2
	// d: 1 + quarter units (0: none); a: the direction, 256 to the turn.
	const GL_EDGE = 26;
	transient Array<double> glEd, glEx, glEy;   // texel * 6 + layer * 3 + which
	// EACH EDGE'S OWN HEIGHT (owner 2026-12-19 07:33: "window side lines closing that gap, figuring out why a shallow ledge
	// can still show gaps"). WHY: a ledge's height came from the texel whose MIDDLE stands in the sector behind the wall.
	// A ledge under 16 units deep has no texel middle in it for whole stretches (none at all, when it runs along the
	// grid), so its line had holes or was missing; and a window's side line asked the same texels where the opening
	// begins and ends. Now every edge carries the height it is an edge AT: for a floor's edge the higher of the two
	// floors that meet there (a ledge's top, a sill), for a ceiling's the lower of the two ceilings (an underside, a
	// lintel), read from the line itself. RSTLGLX (a fourth picture, two wide like the others): left the floor's two
	// edges, right the ceiling's; each height + 2048 in 12 bits, 0 none. The shader needs no texel behind the wall.
	transient Array<double> glEh;
	// NO LEDGE NEAR (structure lane 2026-12-21). A wall pixel looked through eighteen texels for a ledge's edge above it and
	// an underside's below it, and on most walls there is none: their own foot and top are edges too, and never count
	// (RF_Ledge: 3 units clear of both). So each texel says it once, in the two bits its pointer leaves free: RSTLGLS
	// x + 256, blue: + 64 NO floor's edge within a texel stands higher than the lowest floor of the lines that pass here,
	// + 128 NO ceiling's edge hangs lower than their highest ceiling. With the bit no edge could pass the shader's own
	// test, so it need not look: the same picture. Wherever it is not certain (a cell's rim, a slope, a door or a lift
	// near, a cell not worked out or not painted yet) the bits are off and the shader looks as before.
	transient Array<double> glMn, glMx;         // per texel: the lowest floor and the highest ceiling beside a line that passes through it
	transient Array<double> glTopF, glLowC;     // per texel: its highest floor's edge, its lowest ceiling's
	transient bool glPoly;                      // the map has walls that travel (polyobjects): then every wall looks as before
	int LedgeSpan(Line l, double x0, double y0, double x1, double y1)      // (gives the work done, for the caller's budget)
	{
		Sector fs = l.frontsector, bs = l.backsector;
		if (!fs) return 0;
		double mn = fs.floorplane.ZatPoint(l.v1.p), mx = fs.ceilingplane.ZatPoint(l.v1.p);
		if (bs) { mn = min(mn, bs.floorplane.ZatPoint(l.v1.p)); mx = max(mx, bs.ceilingplane.ZatPoint(l.v1.p)); }
		if (fs.floorplane.isSlope() || fs.ceilingplane.isSlope() || (bs && (bs.floorplane.isSlope() || bs.ceilingplane.isSlope()))) { mn = -1.0e6; mx = 1.0e6; }
		double ll = max(1.0, l.delta.Length()), st = 6.0 / ll;
		// only the piece of the line inside the cell
		double ua = 0, ub = 1;
		if (abs(l.delta.x) > 0.01) { double p = (x0 - 6 - l.v1.p.x) / l.delta.x, q = (x1 + 6 - l.v1.p.x) / l.delta.x; ua = max(ua, min(p, q)); ub = min(ub, max(p, q)); }
		if (abs(l.delta.y) > 0.01) { double p = (y0 - 6 - l.v1.p.y) / l.delta.y, q = (y1 + 6 - l.v1.p.y) / l.delta.y; ua = max(ua, min(p, q)); ub = min(ub, max(p, q)); }
		int done = 0;
		for (double u = ua; u <= ub + st; u += st)
		{
			done++;
			double qx = l.v1.p.x + l.delta.x * min(u, 1.0), qy = l.v1.p.y + l.delta.y * min(u, 1.0);
			if (qx < x0 - 6 || qx > x1 + 6 || qy < y0 - 6 || qy > y1 + 6) continue;
			for (int k = 0; k < 4; k++)      // (the texels round the place: one the line only clips at a corner is not missed)
			{
				int i = int(floor((qx + (k & 1 ? 4.5 : -4.5) - x0) / TEXEL)), j = int(floor((y1 - qy + (k & 2 ? 4.5 : -4.5)) / TEXEL));
				if (i < 0 || i >= G || j < 0 || j >= G) continue;
				int idx = j * G + i;
				if (mn < glMn[idx]) glMn[idx] = mn;
				if (mx > glMx[idx]) glMx[idx] = mx;
			}
		}
		return done;
	}
	// AT WHAT HEIGHTS A LEDGE CAN BE (rebuild lane 2026-12-22). The bits above clear a wall with no ledge near; but on a wall that
	// has one the shader looked through nine texels at every height of it, and on 30 to 80 of 100 wall pixels it found
	// nothing: the ledge was 100 units further up, or belonged to the wall round the corner. So for every line, and
	// every texel it passes through, the edges that RF_LedgeAt could take there: along the line (0.94 in the shader), and
	// through some place on it in that texel (1.25), each with a little to spare. Per texel and layer their heights,
	// when there are one or two, else the lowest and the highest: RF_Ledge does not look when its pixel is out of reach of them (RF_LedNone). It hangs on
	// the painted numbers and the lines alone, never on where a floor is now, so a lift or a door cannot make it wrong.
	transient Array<int> glLAll, glHLo, glHHi, glHMore, glQHave;      // heights + 2048; texel * 2 + layer; glQ*: texel * 4 + layer * 2 + which, its direction as painted
	transient Array<double> glQx, glQy;
	int LedgeHeights(Line l, double x0, double y1)
	{
		double ll = l.delta.Length();
		if (ll < 0.01) return 1;
		double ax = l.v1.p.x - x0, ay = l.v1.p.y - (y1 - SHEET), dx = l.delta.x, dy = l.delta.y, nx = -dy / ll, ny = dx / ll;      // in the cell, y up
		int i0 = max(0, int(floor((min(ax, ax + dx) - 0.1) / TEXEL))), i1 = min(G - 1, int(floor((max(ax, ax + dx) + 0.1) / TEXEL)));
		int j0 = max(0, int(floor((min(ay, ay + dy) - 0.1) / TEXEL))), j1 = min(G - 1, int(floor((max(ay, ay + dy) + 0.1) / TEXEL)));
		int done = 1;
		for (int j = j0; j <= j1; j++)
			for (int i = i0; i <= i1; i++)
			{
				done++;
				// the piece of the line in this texel (and a tenth of a unit round it: a line on the seam is in both)
				double ua = 0, ub = 1, lx = i * TEXEL - 0.1, hx = (i + 1) * TEXEL + 0.1, ly = j * TEXEL - 0.1, hy = (j + 1) * TEXEL + 0.1;
				if (abs(dx) > 0.0001) { double p = (lx - ax) / dx, q = (hx - ax) / dx; ua = max(ua, min(p, q)); ub = min(ub, max(p, q)); }
				else if (ax < lx || ax > hx) continue;
				if (abs(dy) > 0.0001) { double p = (ly - ay) / dy, q = (hy - ay) / dy; ua = max(ua, min(p, q)); ub = min(ub, max(p, q)); }
				else if (ay < ly || ay > hy) continue;
				if (ua > ub) continue;
				int me = ((G - 1 - j) * G + i) * 2;
				for (int m = 0; m < 9; m++)
				{
					int ci = i + m % 3 - 1, cj = j + m / 3 - 1, r = G - 1 - cj, o = (ci >= 0 && ci < G && r >= 0 && r < G) ? r * G + ci : G * G + (r + 2) * (G + 4) + ci + 2;      // (TexAt)
					if (!glQd[o * 6] && !glQd[o * 6 + 3]) continue;
					double rx = ax - (ci + 0.5) * TEXEL, ry = ay - (cj + 0.5) * TEXEL;
					for (int k = 0; k < 4; k++)
					{
						int at = o * 6 + (k >> 1) * 3 + (k & 1), dq = glQd[at];
						if (!dq) { k |= 1; continue; }                // no nearer one, no further one either
						done++;
						int qi = o * 4 + k;
						if (!glQHave[qi]) { glQHave[qi] = 1; double a = glQa[at] * 1.40625; glQx[qi] = cos(a); glQy[qi] = sin(a); }
						double ex = glQx[qi], ey = glQy[qi];
						if (abs(ex * nx + ey * ny) < 0.93) continue;
						double f = rx * ex + ry * ey - (dq - 1) * 0.25, fs = dx * ex + dy * ey, fa = f + fs * ua, fb = f + fs * ub;
						if (min(fa, fb) > 1.3 || max(fa, fb) < -1.3) continue;
						int h = glQh[at], s2 = me + (k >> 1);
						if (!h) continue;
						// (a third height: then only the lowest and the highest are kept)
						if (glHHi[s2] && glHLo[s2] != glHHi[s2] && h != glHLo[s2] && h != glHHi[s2]) glHMore[s2] = 1;
						if (h < glHLo[s2]) glHLo[s2] = h;
						if (h > glHHi[s2]) glHHi[s2] = h;
					}
				}
			}
		return done;
	}
	int LedgeBits(int idx, int x, int y)
	{
		if (glPoly) return 0;
		if (glMn[idx] > 0.9e6) return 0;            // no line passes here: no wall, nobody asks
		return (x == 0 || y == 0 || x == G - 1 || y == G - 1 ? 0 : LedgeBitsNear(idx)) | (glHHi[idx * 2] ? 0 : 64) | (glHHi[idx * 2 + 1] ? 0 : 128);
	}
	int LedgeBitsNear(int idx)
	{
		int b = 192;
		double lo = glMn[idx] + 1.9, hi = glMx[idx] - 1.9;
		for (int dy = -G; dy <= G; dy += G)
			for (int dx = -1; dx <= 1; dx++)
			{
				int o = idx + dy + dx;
				if (glUseT[o]) return 0;
				if (glTopF[o] > lo) b &= ~64;
				if (glLowC[o] < hi) b &= ~128;
			}
		return b;
	}
	// THE TWO TEXELS ROUND THE CELL (rebuild lane 2026-12-22): the tables below ask a place's nine texels, and at a cell's rim
	// some of them are the next cell's. Their edges are worked out here as well, from the same lines in the same order, so
	// they are the numbers the next cell paints. The sectors those edges take their heights from count as this cell's
	// (glRimSec): when one of them moves, both cells are worked out again. Column i, row j (down); inside: the cell's own.
	transient Array<int> glRimSec;
	int TexAt(int i, int j) { return i >= 0 && i < G && j >= 0 && j < G ? j * G + i : G * G + (j + 2) * (G + 4) + i + 2; }
	// EACH EDGE'S NUMBERS ONCE (rebuild 2026-12-22): the three above were asked some twenty thousand times a cell, an angle among them
	// each time. glEList holds the places that got an edge (EdgeAdd); when all are in, EdgeCodes works each one out once into
	// glQd, glQa, glQh, and the next cell wipes these places alone, not all 28 thousand.
	transient Array<int> glEList, glQd, glQa, glQh;
	void EdgeCodes()
	{
		for (int j = 0; j < glEList.Size(); j++)
		{
			int b = glEList[j];
			for (int k = b; k < b + 3 && glEd[k] <= GL_EDGE; k++) { glQd[k] = EdgeD(k); glQa[k] = EdgeA(k); glQh[k] = EdgeH(k); }
		}
	}
	void EdgeWipe(int ne)
	{
		if (glEd.Size() != ne * 6 || glQd.Size() != ne * 6)
		{
			glEd.Resize(ne * 6); glEx.Resize(ne * 6); glEy.Resize(ne * 6); glEh.Resize(ne * 6); glQd.Resize(ne * 6); glQa.Resize(ne * 6); glQh.Resize(ne * 6);
			glQHave.Resize(ne * 4); glQx.Resize(ne * 4); glQy.Resize(ne * 4);
			for (int k = 0; k < ne * 6; k++) { glEd[k] = 1000; glQd[k] = 0; glQa[k] = 0; glQh[k] = 0; }
			for (int k = 0; k < ne * 4; k++) glQHave[k] = 0;
		}
		else for (int j = 0; j < glEList.Size(); j++)
		{
			int b = glEList[j], q = b / 6 * 4 + (b % 6 ? 2 : 0);
			for (int k = b; k < b + 3; k++) { glEd[k] = 1000; glQd[k] = 0; glQa[k] = 0; glQh[k] = 0; }
			glQHave[q] = 0; glQHave[q + 1] = 0;
		}
		glEList.Clear();
	}
	int EdgeH(int at) { return glEd[at] <= GL_EDGE ? clamp(int(floor(glEh[at] + 0.5)) + 2048, 1, 4095) : 0; }
	void EdgeAdd(int base, double d, double nx, double ny, double h)
	{
		for (int k = 0; k < 3; k++) if (glEd[base + k] < 999 && abs(glEd[base + k] - d) < 0.3 && glEx[base + k] * nx + glEy[base + k] * ny > 0.999) return;      // the same line (a wall in two pieces)
		// (two lines just as far, a 16 deep step's two edges from its middle: the same one of the two wins in every texel,
		// so the texel next door always holds the other)
		double key = nx + ny * 0.37;
		for (int k = 0; k < 3; k++)
		{
			if (d > glEd[base + k] + 0.01) continue;
			if (d > glEd[base + k] - 0.01 && key <= glEx[base + k] + glEy[base + k] * 0.37) continue;
			if (glEd[base] > 999) glEList.Push(base);
			for (int m = 2; m > k; m--) { glEd[base + m] = glEd[base + m - 1]; glEx[base + m] = glEx[base + m - 1]; glEy[base + m] = glEy[base + m - 1]; glEh[base + m] = glEh[base + m - 1]; }
			glEd[base + k] = d; glEx[base + k] = nx; glEy[base + k] = ny; glEh[base + k] = h;
			return;
		}
	}
	int EdgeD(int at) { return glEd[at] <= GL_EDGE ? 1 + clamp(int(glEd[at] * 4 + 0.5), 0, 254) : 0; }
	int EdgeA(int at) { return glEd[at] <= GL_EDGE ? int(floor(atan2(glEy[at], glEx[at]) / 360.0 * 256.0 + 0.5)) & 255 : 0; }
	// ONE ROOM ALL ROUND (rebuild lane 2026-12-22). A floor's pixel asks nine places round it which room they are in, to blend
	// the rooms' colors, and the four texels it lies between for the room and the edges near it; mostly they say the same. The
	// sector picture's blue is a corner's code (1 to 225) or 0: a texel with no corner of its own now says there what the
	// script knows, 227 +
	//   1  the nine places a pixel IN this texel asks (field.glsl RF_FlatColNew: they depend on its 32 unit square alone) are in
	//      this texel's own room or in none, and one of them is in it
	//   2, 4  none of the four texels from this one on (it, east, north, north-east) has an edge of the floor (of the ceiling)
	//   8  those four are in this one's room, or in none
	const RS_N = G + 4;
	transient Array<int> glRS, glFl;            // the sectors of the cell and 2 texels round it (rows from the south; -1 none); the bits
	int EdgeFree(int i, int j, int layer)       // (the picture's row j - 1 is the texel to the north)
	{
		int k = layer * 3;
		if (i < G - 1 && j > 0) { int a = (j * G + i) * 6 + k, b = a - G * 6; return !glQd[a] && !glQd[a + 6] && !glQd[b] && !glQd[b + 6]; }
		return !glQd[TexAt(i, j) * 6 + k] && !glQd[TexAt(i + 1, j) * 6 + k] && !glQd[TexAt(i, j - 1) * 6 + k] && !glQd[TexAt(i + 1, j - 1) * 6 + k];
	}
	void OneRooms()
	{
		for (int j = 0; j < G; j++) for (int i = 0; i < G; i++) { glRS[(G + 1 - j) * RS_N + i + 2] = max(-1, glTS[j * G + i]); glFl[j * G + i] = 0; }
		for (int ly = 0; ly < G / 2; ly++)
			for (int lx = 0; lx < G / 2; lx++)
			{
				int one = -1; bool same = true, there = false;
				for (int k = 0; k < 9 && same; k++)
				{
					int x = lx * 2 + (k % 3) * 2 - 1, y = ly * 2 + (k / 3) * 2 - 1, sc = glRS[(y + 2) * RS_N + x + 2];
					if (sc < 0) continue;
					if (one < 0) one = sc; else if (sc != one) same = false;
					if (x >= 0 && x < G && y >= 0 && y < G) there = true;       // (beyond the cell a room's number does not say there is floor)
				}
				if (!same || !there) continue;
				for (int k = 0; k < 4; k++) { int idx = (G - 1 - ly * 2 - (k >> 1)) * G + lx * 2 + (k & 1); if (glTS[idx] == one) glFl[idx] = 1; }
			}
		for (int y = 0; y < G; y++)
			for (int x = 0; x < G; x++)
			{
				int at = (y + 2) * RS_N + x + 2, me = glRS[at];
				if (me < 0) continue;
				int e = glRS[at + 1], n = glRS[at + RS_N], ne = glRS[at + RS_N + 1];
				if ((e < 0 || e == me) && (n < 0 || n == me) && (ne < 0 || ne == me)) glFl[(G - 1 - y) * G + x] |= 8;
			}
	}
	transient Array<int> glUseT;                // per texel: 1 a door's, lift's, switch's or exit's line passes through it (frames.zs UseBuild; RF_Use)
	transient Array<double> glZF, glZC, glDF, glDC;
	transient Array<int> glL;                   // the lines near the cell
	transient Array<double> glLff, glLbf, glLfc, glLbc;     // each one's floors and ceilings (back: the same as front on a one-sided line)
	transient Array<int> glLsolid;
	// VERTICAL NEON (owner 2026-12-18 16:11: "our Neon possibly being vertical? we are one step away from a wild synthwave
	// / cyberpunk wireframe world"; 16:26 "let's go on vertical neon"). Neon's lines run along the floor and the ceiling.
	// A wireframe needs the uprights: a line up every CORNER. A corner is a vertex where the walls change direction by
	// more than about 20 degrees, or where a wall ends (a door's jamb, the side of a step). A wall here is a line with
	// something to see on it: one-sided, or two floors or two ceilings of different heights. The corner's place goes in
	// RSTLGLS's blue for the texel it falls in: 1 + 15 * x + y, x and y its place inside the texel in 14ths. A wall
	// pixel asks the four texels around it and measures its true distance to each corner (field.glsl RF_Corner).
	// THE LIGHT AN UPRIGHT GIVES OFF (owner 2026-12-19 06:38: "it really does look like the top neon is giving off that
	// light, what would it take for us to get that vertically"). The shader must know how far a pixel is from the
	// nearest corner's line, up to 40 units off, and looking through every texel that near is 36 lookups a pixel. So
	// each texel of open floor carries a pointer: which texel (up to 3 away each way) holds the nearest corner that its
	// middle can SEE (a corner behind a wall lights nothing on this side). RSTLGLS x + 256, blue: 1 + 7 * (dx + 3) +
	// (dy + 3), 0 none. (A corner that is an opening's edge counts too: the shader asks RF_Opening at which heights.)
	transient Array<int> glPt;
	transient Array<double> glPd;
	transient bool glCornDone;
	transient Array<double> glCornX, glCornY;
	transient Array<int> glCornPart;            // 1: an opening's edge (the wall runs on flat past it at some height: RF_EdgeHere)
	transient Array<int> glCnP;                 // per texel of the cell being worked out: its corner is such a one
	transient Array<int> glCn;                  // per texel of the cell being worked out: its corner's code, 0 none

	void GlowCorners()
	{
		glCornDone = true;
		glCornX.Clear(); glCornY.Clear(); glCornPart.Clear();
		int nv = level.vertexes.Size();
		Array<int> cnt; Array<double> ax, ay; Array<int> turn;
		cnt.Resize(nv); ax.Resize(nv); ay.Resize(nv); turn.Resize(nv);
		for (int v = 0; v < nv; v++) { cnt[v] = 0; turn[v] = 0; }
		for (int i = 0; i < level.lines.Size(); i++)
		{
			Line l = level.lines[i];
			Sector fs = l.frontsector, bs = l.backsector;
			if (!fs || fs == bs) continue;
			if (bs)
			{
				double ff = fs.floorplane.ZatPoint(l.v1.p), fc = fs.ceilingplane.ZatPoint(l.v1.p);
				double bf = bs.floorplane.ZatPoint(l.v1.p), bc = bs.ceilingplane.ZatPoint(l.v1.p);
				if (abs(ff - bf) < 0.5 && abs(fc - bc) < 0.5 && fc - ff >= 2 && bc - bf >= 2) continue;      // nothing to see on it
			}
			double len = l.delta.Length();
			if (len < 1) continue;
			double dx = l.delta.x / len, dy = l.delta.y / len;
			for (int e = 0; e < 2; e++)
			{
				int v = e ? l.v2.Index() : l.v1.Index();
				if (cnt[v] == 0) { ax[v] = dx; ay[v] = dy; }
				else if (abs(ax[v] * dy - ay[v] * dx) > 0.34) turn[v] = 1;
				cnt[v]++;
			}
		}
		// each corner's lines, to tell an OPENING'S EDGE from a corner that is one at every height. At a window's side the
		// wall under the sill and over the lintel runs straight on: at those heights exactly two walls meet there, in one
		// line. Such a corner is marked, and the shader draws its upright line only where the opening is.
		Array<int> first, fill, vl;
		first.Resize(nv + 1); fill.Resize(nv);
		int tot = 0;
		for (int v = 0; v < nv; v++) { first[v] = tot; fill[v] = 0; tot += (cnt[v] == 1 || turn[v]) ? cnt[v] : 0; }
		first[nv] = tot;
		vl.Resize(tot);
		for (int i = 0; i < level.lines.Size(); i++)
		{
			Line l = level.lines[i];
			Sector fs = l.frontsector, bs = l.backsector;
			if (!fs || fs == bs || l.delta.Length() < 1) continue;
			if (bs)
			{
				double ff = fs.floorplane.ZatPoint(l.v1.p), fc = fs.ceilingplane.ZatPoint(l.v1.p);
				double bf = bs.floorplane.ZatPoint(l.v1.p), bc = bs.ceilingplane.ZatPoint(l.v1.p);
				if (abs(ff - bf) < 0.5 && abs(fc - bc) < 0.5 && fc - ff >= 2 && bc - bf >= 2) continue;
			}
			for (int e = 0; e < 2; e++)
			{
				int v = e ? l.v2.Index() : l.v1.Index();
				if (!(cnt[v] == 1 || turn[v]) || fill[v] >= cnt[v]) continue;
				vl[first[v] + fill[v]] = i; fill[v]++;
			}
		}
		Array<double> hs;
		int parts = 0;
		for (int v = 0; v < nv; v++)
		{
			if (!(cnt[v] == 1 || turn[v])) continue;
			int part = 0, n = fill[v];
			if (n >= 2 && n <= 12)
			{
				hs.Clear();
				for (int k = 0; k < n; k++)
				{
					Line l = level.lines[vl[first[v] + k]];
					hs.Push(l.frontsector.floorplane.ZatPoint(l.v1.p)); hs.Push(l.frontsector.ceilingplane.ZatPoint(l.v1.p));
					if (l.backsector) { hs.Push(l.backsector.floorplane.ZatPoint(l.v1.p)); hs.Push(l.backsector.ceilingplane.ZatPoint(l.v1.p)); }
				}
				for (int a = 1; a < hs.Size(); a++)      // sorted (a few numbers)
					for (int b = a; b > 0 && hs[b] < hs[b - 1]; b--) { double sw = hs[b]; hs[b] = hs[b - 1]; hs[b - 1] = sw; }
				for (int a = 0; a + 1 < hs.Size() && !part; a++)
				{
					if (hs[a + 1] - hs[a] < 4) continue;
					double z = (hs[a] + hs[a + 1]) * 0.5;
					int walls = 0, w0 = -1, w1 = -1;
					for (int k = 0; k < n; k++)
					{
						Line l = level.lines[vl[first[v] + k]];
						double ff = l.frontsector.floorplane.ZatPoint(l.v1.p), fc = l.frontsector.ceilingplane.ZatPoint(l.v1.p);
						bool wall;
						if (!l.backsector) wall = z > ff && z < fc;
						else
						{
							double bf = l.backsector.floorplane.ZatPoint(l.v1.p), bc = l.backsector.ceilingplane.ZatPoint(l.v1.p);
							wall = (z > min(ff, bf) && z < max(ff, bf)) || (z > min(fc, bc) && z < max(fc, bc));
						}
						if (!wall) continue;
						if (walls == 0) w0 = k; else w1 = k;
						walls++;
					}
					if (walls != 2) continue;
					// two walls at this height: in one line through the corner?
					Line la = level.lines[vl[first[v] + w0]], lb = level.lines[vl[first[v] + w1]];
					Vector2 da = (la.v1.Index() == v ? la.delta : -la.delta).Unit(), db = (lb.v1.Index() == v ? lb.delta : -lb.delta).Unit();
					if (abs(da.x * db.y - da.y * db.x) < 0.34 && da dot db < 0) part = 1;
				}
			}
			glCornX.Push(level.vertexes[v].p.x); glCornY.Push(level.vertexes[v].p.y); glCornPart.Push(part);
			parts += part;
		}
		if (rstl_debug) Console.Printf("RSTL glow: %d corners for the vertical neon (of %d vertexes), %d of them an opening's edge", glCornX.Size(), nv, parts);
	}

	void GlowClear()
	{
		glKey.Clear(); glCx.Clear(); glCy.Clear(); glState.Clear(); glVer.Clear(); glSum.Clear();
		glFirst.Clear(); glCount.Clear(); glPos.Clear(); glCol.Clear(); glRoom.Clear(); glSRoom.Clear(); glORoom.Clear();
		glSecFirst.Clear(); glSecCount.Clear(); glSecs.Clear(); glMap.Clear();
		glOpFirst.Clear(); glOpCount.Clear(); glOpKey.Clear(); glOpVal.Clear();
		glJob = 0; glSerial++; giveN++;
	}

	// the heights of a cell's sectors, as one number: it changes when a door or a lift moves
	int GlowSum(int t)
	{
		int sum = 0;
		for (int k = 0; k < glSecCount[t]; k++)
		{
			Sector s = level.sectors[glSecs[glSecFirst[t] + k]];
			sum = sum * 31 + int(s.floorplane.ZatPoint(s.centerspot) * 8) + int(s.ceilingplane.ZatPoint(s.centerspot) * 8) * 7;
		}
		return sum;
	}

	// THE CORNER TABLE (rebuild lane 2026-12-22; field.glsl RF_OpTab has the why): for every corner of the cell just worked
	// out, the sill and the lintel of its opening, by RF_Opening's own steps on the very numbers the pictures are painted
	// from (EdgeD, EdgeA, EdgeH), so the shader reads what it would have found. Left out, and looked for by the shader as
	// before: a corner that stands within a hair of a limit, where the
	// graphics card's rounding could fall on the other side of it. field.zs OpenPaint puts them in the picture.
	const OP_HAIR = 0.02;
	const OP_LED = 0x1000000;
	transient Array<int> glOpFirst, glOpCount, glOpKey, glOpVal;      // a cell's: key = place in 14ths of a texel + 1, x << 12 | y; val = sill + 2048 << 12 | lintel + 2048, 0 none
	void OpenTable(int t, int nn, double y1)
	{
		while (glOpFirst.Size() <= t) { glOpFirst.Push(0); glOpCount.Push(0); }
		tPos.Clear(); tCol.Clear();
		int tx0 = glCx[t] * G, ty1 = int(y1 / TEXEL) - 1, cnt = 0;       // the west texel, and the north one, on the map
		for (int idx = 0; idx < nn; idx++)
		{
			if (!glCn[idx]) continue;
			int c = glCn[idx] - 1, ox = c / 15, oy = c % 15;
			int bi = idx % G + (ox == 14 ? 1 : 0), bj = idx / G - (oy == 14 ? 1 : 0);      // the texel RF_Opening looks round
			double fx = (ox == 14 ? 0.0 : ox / 14.0) - 0.5, fy = (oy == 14 ? 0.0 : oy / 14.0) - 0.5;
			int zs = 0, zl = 0; bool sure = true;
			for (int i = 0; i < 9 && sure; i++)
			{
				int di = i % 3 - 1, dj = i / 3 - 1;                      // dj: north is up, the picture's rows run south
				int e6 = TexAt(bi + di, bj - dj) * 6;
				double rx = (fx - di) * 16.0, ry = (fy - dj) * 16.0;
				double far = sqrt(rx * rx + ry * ry) + 1.32;
				for (int layer = 0; layer < 2 && sure; layer++)
				{
					int eb = e6 + layer * 3;
					if (!glQd[eb]) continue;
					for (int k = 0; k < 2; k++)
					{
						int dq = glQd[eb + k];
						double d = (dq - 1) * 0.25;
						if (abs(d - far) < OP_HAIR) { sure = false; break; }
						if (d > far) continue;
						if (!dq) break;
						double a = glQa[eb + k] * 0.02454369 * 57.29577951308232;
						double ex = cos(a), ey = sin(a);
						double off = abs(rx * ex + ry * ey - d);
						if (abs(off - 1.3) < OP_HAIR) { sure = false; break; }
						if (off > 1.3) continue;
						double qx = ex * d - rx, qy = ey * d - ry, q2 = qx * qx + qy * qy;
						if (abs(q2 - 196.0) < 1.0) { sure = false; break; }
						if (q2 > 196.0) continue;
						int h = glQh[eb + k];
						if (!h) continue;
						if (layer) zl = zl ? min(zl, h) : h; else zs = max(zs, h);
					}
				}
			}
			if (!sure) continue;
			int kx = (((tx0 + idx % G) & 255) * 14 + ox) % 3584 + 1, ky = (((ty1 - idx / G) & 255) * 14 + oy) % 3584 + 1;
			tPos.Push((kx << 12) | ky); tCol.Push((zs << 12) | zl); cnt++;
		}
		// and the ledges' heights (LedgeHeights), for the texels whose bits do not already say none: OP_LED marks them
		if (!glPoly)
			for (int y = 0; y < G; y++)
				for (int x = 0; x < G; x++)
				{
					int idx = y * G + x;
					if (glMn[idx] > 0.9e6) continue;
					int none = LedgeBits(idx, x, y);
					for (int layer = 0; layer < 2; layer++)
					{
						if ((none & (64 << layer)) || !glHHi[idx * 2 + layer]) continue;
						tPos.Push(OP_LED | ((2 + layer) << 16) | (((ty1 - y) & 255) << 8) | ((tx0 + x) & 255));
						// the higher first: these two heights and no other. The lower first (or both the same): all from the one to the other
						int lo = glHLo[idx * 2 + layer], hi = glHHi[idx * 2 + layer];
						tCol.Push(glHMore[idx * 2 + layer] ? (lo << 12) | hi : (hi << 12) | lo);
					}
				}
		glOpFirst[t] = StoreRuns(glOpKey, glOpVal, glOpFirst[t], glORoom[t]); glOpCount[t] = tPos.Size(); glORoom[t] = max(glORoom[t], tPos.Size());
		if (rstl_debug) Console.Printf("RSTL glow cell %d %d: %d corners and %d ledge heights for the table", glCx[t], glCy[t], cnt, glOpCount[t] - cnt);
	}

	void PlaneGlowTick()
	{
		// the pictures are also what the shadows, the upright neon and the ledges read: worked out while any of them is on
		if (!(rstl_gdfloor || rstl_shadow > 0 || rstl_gdcorner > 0 || rstl_gdledge > 0) || !FieldMode())
		{
			if (glKey.Size()) GlowClear();
			return;
		}
		if (level.maptime < 4) return;
		// a cell whose floors or ceilings moved is worked out again (its old picture stays up meanwhile)
		if (level.maptime % 35 == 11)
			for (int t = 0; t < glKey.Size(); t++)
				if (glState[t] == 1 && glSecCount[t] && GlowSum(t) != glSum[t]) { glState[t] = 0; giveN++; }
		if (!glJob) GlowGive();
		if (glJob) GlowStep();
	}

	transient int glIdle, glIdleN;
	void GlowGive()
	{
		int cells = PlayerCells(SHEET);
		if (glIdle == cells && glIdleN == giveN + 1) return;
		int best = 1000, bx = 0, by = 0, bt = -1;
		for (int p = 0; p < MAXPLAYERS; p++)
		{
			if (!playeringame[p] || !players[p].mo) continue;
			Vector3 pp = players[p].mo.pos;
			int pcx = int(floor(pp.x / SHEET)), pcy = int(floor(pp.y / SHEET));
			for (int dy = -3; dy <= 3; dy++)
				for (int dx = -3; dx <= 3; dx++)
				{
					int d = dx * dx + dy * dy;
					if (d >= best) continue;
					int key = ((pcx + dx + 128) & 255) | (((pcy + dy + 128) & 255) << 8);
					int t = -1;
					if (glMap.CheckKey(key)) { t = glMap.Get(key); if (glState[t]) continue; }
					best = d; bx = pcx + dx; by = pcy + dy; bt = t;
				}
		}
		if (best >= 1000) { glIdle = cells; glIdleN = giveN + 1; return; }
		if (bt < 0)
		{
			bt = glKey.Size();
			int key = ((bx + 128) & 255) | (((by + 128) & 255) << 8);
			glKey.Push(key); glCx.Push(bx); glCy.Push(by); glState.Push(0); glVer.Push(0); glSum.Push(0);
			for (int k = 0; k < 8; k++) { glFirst.Push(0); glCount.Push(0); }
			glSecFirst.Push(0); glSecCount.Push(0);
			glMap.Insert(key, bt);
		}
		glJob = bt + 1; glStage = 0; glAt = 0;
	}

	// (No local here may be called g: ZScript does not tell it from G, the texels a side.)
	// THE MAP'S LINES AND CORNERS, SORTED INTO THE CELLS (rebuild 2026-12-22, blueprint step 6): once a map. Until then every new
	// cell went over every line and every corner of the map to find the few near it. A cell's list holds what comes within GL_BIN of it,
	// in the map's own order, so what is worked out from it is the same. (A map with walls that wander, polyobjects: all, as before.)
	const GL_BIN = 98.0;            // no less than GL_FAR + 1, and the corners' 56
	transient bool glBinned, glBinAll;
	transient int glBx, glBy, glBw, glBh;           // the grid: its first cell, its size
	transient Array<int> glBLf, glBL, glBCf, glBC;      // each cell's first line (and the end of the last), the lines; the corners
	void GlowBins()
	{
		glBinned = true;
		int nl = level.lines.Size(), nc = glCornX.Size();
		glBinAll = false;
		for (int i = 0; i < nl && !glBinAll; i++) { let sd = level.lines[i].sidedef[0]; if (sd && (sd.Flags & Side.WALLF_POLYOBJ)) glBinAll = true; }
		if (glBinAll) return;
		double mx0 = 1e9, my0 = 1e9, mx1 = -1e9, my1 = -1e9;
		for (int i = 0; i < level.vertexes.Size(); i++) { Vector2 p = level.vertexes[i].p; mx0 = min(mx0, p.x); mx1 = max(mx1, p.x); my0 = min(my0, p.y); my1 = max(my1, p.y); }
		glBx = int(floor((mx0 - GL_BIN) / SHEET)); glBy = int(floor((my0 - GL_BIN) / SHEET));
		glBw = int(floor((mx1 + GL_BIN) / SHEET)) - glBx + 1; glBh = int(floor((my1 + GL_BIN) / SHEET)) - glBy + 1;
		int cells = glBw * glBh;
		for (int what = 0; what < 2; what++)
		{
			Array<int> at;
			at.Resize(cells + 1);
			for (int c = 0; c <= cells; c++) at[c] = 0;
			int n = what ? nc : nl, total = 0;
			// counted, then put in
			for (int pass = 0; pass < 2; pass++)
			{
				for (int i = 0; i < n; i++)
				{
					double ax, ay, bx, by;
					if (what) { ax = glCornX[i]; ay = glCornY[i]; bx = ax; by = ay; }
					else { Line l = level.lines[i]; ax = l.v1.p.x; ay = l.v1.p.y; bx = l.v2.p.x; by = l.v2.p.y; }
					int cx0 = int(floor((min(ax, bx) - GL_BIN) / SHEET)) - glBx, cx1 = int(floor((max(ax, bx) + GL_BIN) / SHEET)) - glBx;
					int cy0 = int(floor((min(ay, by) - GL_BIN) / SHEET)) - glBy, cy1 = int(floor((max(ay, by) + GL_BIN) / SHEET)) - glBy;
					for (int cy = cy0; cy <= cy1; cy++)
						for (int cx = cx0; cx <= cx1; cx++)
						{
							int c = cy * glBw + cx;
							if (!pass) at[c]++;
							else if (what) glBC[at[c]++] = i;
							else glBL[at[c]++] = i;
						}
				}
				if (pass) break;
				for (int c = 0; c <= cells; c++) { int k = at[c]; at[c] = total; total += k; }
				if (what) { glBCf.Copy(at); glBC.Resize(total); } else { glBLf.Copy(at); glBL.Resize(total); }
			}
		}
		if (rstl_debug) Console.Printf("RSTL glow: %d lines and %d corners sorted into %d x %d cells", nl, nc, glBw, glBh);
	}
	int GlowBin(int t)      // the cell's place in the grid, -1: nothing of the map near it
	{
		int cx = glCx[t] - glBx, cy = glCy[t] - glBy;
		return (cx < 0 || cy < 0 || cx >= glBw || cy >= glBh) ? -1 : cy * glBw + cx;
	}

	void GlowStep()
	{
		int t = glJob - 1, left = GL_WORK, nn = G * G;
		if (!glCornDone) GlowCorners();
		if (!glBinned) GlowBins();
		int bin = glBinAll ? -1 : GlowBin(t);
		double x0 = glCx[t] * SHEET, y1 = (glCy[t] + 1) * SHEET, x1 = x0 + SHEET, y0 = y1 - SHEET;
		if (glStage == 0)
		{
			if (glTS.Size() != nn) { glTS.Resize(nn); glZF.Resize(nn); glZC.Resize(nn); glDF.Resize(nn); glDC.Resize(nn); }
			if (glThin.Size() != nn) glThin.Resize(nn);
			if (glUseT.Size() != nn) glUseT.Resize(nn);
			if (glMn.Size() != nn) { glMn.Resize(nn); glMx.Resize(nn); glTopF.Resize(nn); glLowC.Resize(nn); }
			int ne = nn + (G + 4) * (G + 4);
			if (glAt == 0) { EdgeWipe(ne); glRimSec.Clear(); }
			if (useLine.Size() != level.lines.Size()) UseBuild();
			while (left > 0 && glAt < nn)
			{
				int idx = glAt++;
				Vector2 p = (x0 + (idx % G + 0.5) * TEXEL, y1 - (idx / G + 0.5) * TEXEL);
				Sector sec = level.PointInSector(p);
				double fz = sec.floorplane.ZatPoint(p), cz = sec.ceilingplane.ZatPoint(p);
				left -= 3;
				glDF[idx] = 1000; glDC[idx] = 1000; glZF[idx] = fz; glZC[idx] = cz; glThin[idx] = 0; glUseT[idx] = 0; glMn[idx] = 1.0e6; glMx[idx] = -1.0e6;
				if (cz - fz < 2 || !level.IsPointInLevel((p.x, p.y, fz + 1))) glTS[idx] = -1;
				else if (sec.floorplane.isSlope() || sec.ceilingplane.isSlope()) glTS[idx] = -2;
				else glTS[idx] = sec.Index();
			}
			// and which room is where in the 2 texels round it (OneRooms)
			if (glRS.Size() != RS_N * RS_N) { glRS.Resize(RS_N * RS_N); glFl.Resize(nn); }
			while (left > 0 && glAt >= nn && glAt < nn + RS_N * RS_N)
			{
				int k = glAt++ - nn, x = k % RS_N, y = k / RS_N;
				if (x >= 2 && x < G + 2 && y >= 2 && y < G + 2) { glAt += G - 1; continue; }
				left -= 2;
				glRS[k] = level.PointInSector((x0 + (x - 2 + 0.5) * TEXEL, y0 + (y - 2 + 0.5) * TEXEL)).Index();
			}
			if (glAt >= nn + RS_N * RS_N) { OneRooms(); glStage = 1; glAt = 0; glLAll.Clear(); glL.Clear(); glLff.Clear(); glLbf.Clear(); glLfc.Clear(); glLbc.Clear(); glLsolid.Clear(); }
			return;
		}
		if (glStage == 1)
		{
			// the lines within reach of the cell
			int n = glBinAll ? level.lines.Size() : bin < 0 ? 0 : glBLf[bin + 1] - glBLf[bin];
			while (left > 0 && glAt < n)
			{
				int lk = glAt++;
				Line l = level.lines[glBinAll ? lk : glBL[glBLf[bin] + lk]];
				left--;
				double ax = l.v1.p.x, ay = l.v1.p.y, bx = l.v2.p.x, by = l.v2.p.y;
				if (max(ax, bx) + GL_FAR < x0 || min(ax, bx) - GL_FAR > x1 || max(ay, by) + GL_FAR < y0 || min(ay, by) - GL_FAR > y1) continue;
				left -= LedgeSpan(l, x0, y0, x1, y1);
				if (max(ax, bx) + 1 >= x0 && min(ax, bx) - 1 <= x1 && max(ay, by) + 1 >= y0 && min(ay, by) - 1 <= y1) glLAll.Push(l.Index());
				Sector fs = l.frontsector, bs = l.backsector;
				if (!fs || fs == bs) continue;
				double ff = fs.floorplane.ZatPoint(l.v1.p), fc = fs.ceilingplane.ZatPoint(l.v1.p);
				bool solid = !bs || fc - ff < 2;
				double bf = ff, bc = fc;
				if (bs)
				{
					bf = bs.floorplane.ZatPoint(l.v1.p); bc = bs.ceilingplane.ZatPoint(l.v1.p);
					if (bc - bf < 2) solid = true;          // a shut door is a wall
					if (!solid && abs(bf - ff) < 0.5 && abs(bc - fc) < 0.5) continue;      // nothing rises or comes down here
				}
				glL.Push(l.Index()); glLff.Push(ff); glLbf.Push(bf); glLfc.Push(fc); glLbc.Push(bc); glLsolid.Push(solid ? 1 : 0);
			}
			if (glAt >= n) { glStage = 2; glAt = 0; }
			return;
		}
		if (glStage == 2)
		{
			while (left > 0 && glAt < glL.Size())
			{
				int li = glAt++;
				Line l = level.lines[glL[li]];
				double ax = l.v1.p.x, ay = l.v1.p.y, dx = l.delta.x, dy = l.delta.y, bx = ax + dx, by = ay + dy;
				double l2 = max(1.0, dx * dx + dy * dy);
				double ff = glLff[li], bf = glLbf[li], fc = glLfc[li], bc = glLbc[li];
				bool solid = glLsolid[li] != 0;
				bool fe = solid || abs(ff - bf) >= 0.5, ce = solid || abs(fc - bc) >= 0.5;      // an edge of the floor, of the ceiling
				double ll = sqrt(l2);
				if (fe || ce)
				{
					int ri0 = max(-2, int(floor((min(ax, bx) - GL_EDGE - 1 - x0) / TEXEL))), ri1 = min(G + 1, int(floor((max(ax, bx) + GL_EDGE + 1 - x0) / TEXEL)));
					int rj0 = max(-2, int(floor((y1 - max(ay, by) - GL_EDGE - 1) / TEXEL))), rj1 = min(G + 1, int(floor((y1 - min(ay, by) + GL_EDGE + 1) / TEXEL)));
					bool rim = false;
					for (int j = rj0; j <= rj1; j++)
						for (int i = ri0; i <= ri1; i++)
						{
							if (i >= 0 && i < G && j >= 0 && j < G) { i = G - 1; continue; }
							left--;
							// (word for word the cell's own, below)
							double wx = x0 + (i + 0.5) * TEXEL - ax, wy = y1 - (j + 0.5) * TEXEL - ay;
							double tu = (wx * dx + wy * dy) / ll;
							if (tu < 0.5 || tu > ll - 0.5) continue;
							double fx = dx / ll * tu - wx, fy = dy / ll * tu - wy;
							double pd = sqrt(fx * fx + fy * fy);
							if (pd > GL_EDGE) continue;
							if (pd < 0.05) { fx = -dy / ll; fy = dx / ll; } else { fx /= pd; fy /= pd; }
							int rb = TexAt(i, j) * 6;
							if (fe) EdgeAdd(rb, pd, fx, fy, max(ff, bf));
							if (ce) EdgeAdd(rb + 3, pd, fx, fy, min(fc, bc));
							rim = true;
						}
					if (rim)
					{
						int s0 = l.frontsector.Index(), s1 = l.backsector ? l.backsector.Index() : s0;
						if (glRimSec.Find(s0) == glRimSec.Size()) glRimSec.Push(s0);
						if (glRimSec.Find(s1) == glRimSec.Size()) glRimSec.Push(s1);
					}
				}
				int i0 = max(0, int(floor((min(ax, bx) - GL_FAR - x0) / TEXEL))), i1 = min(G - 1, int(floor((max(ax, bx) + GL_FAR - x0) / TEXEL)));
				int j0 = max(0, int(floor((y1 - max(ay, by) - GL_FAR) / TEXEL))), j1 = min(G - 1, int(floor((y1 - min(ay, by) + GL_FAR) / TEXEL)));
				for (int j = j0; j <= j1; j++)
				{
					double py = y1 - (j + 0.5) * TEXEL;
					for (int i = i0; i <= i1; i++)
					{
						int idx = j * G + i, ts = glTS[idx];
						left--;
						if (fe || ce)
						{
							double wx = x0 + (i + 0.5) * TEXEL - ax, wy = py - ay;
							double tu = (wx * dx + wy * dy) / ll;
							if (tu >= 0.5 && tu <= ll - 0.5)
							{
								double fx = dx / ll * tu - wx, fy = dy / ll * tu - wy;      // from the texel's middle to the line
								double pd = sqrt(fx * fx + fy * fy);
								if (pd <= GL_EDGE)
								{
									if (pd < 0.05) { fx = -dy / ll; fy = dx / ll; } else { fx /= pd; fy /= pd; }
									if (fe) EdgeAdd(idx * 6, pd, fx, fy, max(ff, bf));          // (a one-sided line: both are its own room's)
									if (ce) EdgeAdd(idx * 6 + 3, pd, fx, fy, min(fc, bc));
									left--;
								}
							}
						}
						if (ts == -2) continue;
						bool up = solid, down = solid;
						if (ts == -1) { if (!solid) continue; }
						else if (!solid)
						{
							// a wall rises from this floor where exactly one side of the line is above it
							double z = glZF[idx] + 0.5;
							up = (ff > z) != (bf > z);
							z = glZC[idx] - 0.5;
							down = (fc < z) != (bc < z);
							if (!up && !down) continue;
						}
						double px = x0 + (i + 0.5) * TEXEL;
						double u = clamp(((px - ax) * dx + (py - ay) * dy) / l2, 0.0, 1.0);
						double qx = ax + dx * u - px, qy = ay + dy * u - py;
						double d2 = qx * qx + qy * qy;
						if (d2 > GL_FAR * GL_FAR) continue;
						double d = sqrt(d2);
						// A THIN WALL OR SHUT DOOR (shadows, field.glsl RF_Shadow): a solid line through this texel's square
						// with open room again 20 units on its far side. Such a wall can lie between two texel middles and
						// would let light through; every texel it passes through is marked, so a line of light cannot slip by.
						if (solid && ts >= 0 && d <= 9.5 && !glThin[idx])
						{
							left -= 4;
							double nx = qx, ny = qy;
							if (d < 0.5) { double ll = sqrt(l2); nx = -dy / ll; ny = dx / ll; } else { nx /= d; ny /= d; }
							for (int side = 0; side < (d < 0.5 ? 2 : 1) && !glThin[idx]; side++)
							{
								double sg = side ? -1.0 : 1.0;
								Vector2 far = (px + qx + nx * 20 * sg, py + qy + ny * 20 * sg);
								Sector fs2 = level.PointInSector(far);
								double f2 = fs2.floorplane.ZatPoint(far);
								if (fs2.ceilingplane.ZatPoint(far) - f2 >= 2 && level.IsPointInLevel((far.x, far.y, f2 + 1))) glThin[idx] = 1;
							}
						}
						if (d <= 10.0 && glL[li] < useLine.Size() && useLine[glL[li]]) glUseT[idx] = 1;
						if (up && d < glDF[idx]) glDF[idx] = d;
						if (down && d < glDC[idx]) glDC[idx] = d;
					}
				}
			}
			if (glAt >= glL.Size()) { EdgeCodes(); glStage = 3; glAt = 0; }
			return;
		}
		if (glStage == 3)
		{
			if (!tracer) tracer = new("LineTracer");
			if (glPt.Size() != nn) { glPt.Resize(nn); glPd.Resize(nn); }
			if (glAt == 0) for (int k = 0; k < nn; k++) { glPt[k] = 0; glPd[k] = 1000; }
			int nc = glBinAll ? glCornX.Size() : bin < 0 ? 0 : glBCf[bin + 1] - glBCf[bin];
			int tx0 = int(floor(x0 / TEXEL)), tyTop = int(floor(y1 / TEXEL)) - 1;      // texel (i, j) of the cell is the map's texel (tx0 + i, tyTop - j)
			while (left > 0 && glAt < nc)
			{
				int c = glAt++;
				if (!glBinAll) c = glBC[glBCf[bin] + c];
				left--;
				double cx = glCornX[c], cy = glCornY[c];
				if (cx < x0 - 56 || cx > x1 + 56 || cy < y0 - 56 || cy > y1 + 56) continue;
				int ctx = int(floor(cx / TEXEL)), cty = int(floor(cy / TEXEL));
				for (int dy = -3; dy <= 3; dy++)
					for (int dx = -3; dx <= 3; dx++)
					{
						int i = ctx - dx - tx0, j = tyTop - (cty - dy);
						if (i < 0 || i >= G || j < 0 || j >= G) continue;
						int idx = j * G + i;
						if (glTS[idx] < 0) continue;
						double px = x0 + (i + 0.5) * TEXEL, py = y1 - (j + 0.5) * TEXEL;
						double d = sqrt((px - cx) * (px - cx) + (py - cy) * (py - cy));
						if (d > 52 || d >= glPd[idx]) continue;
						if (d > 6)
						{
							left -= 25;
							double zz = (glZF[idx] + glZC[idx]) * 0.5;
							if (!Reaches((px, py, zz), (cx + (px - cx) / d * 2, cy + (py - cy) / d * 2, zz))) continue;
						}
						glPd[idx] = d; glPt[idx] = 1 + (dx + 3) * 7 + (dy + 3);
					}
			}
			if (glAt >= nc) { glStage = 4; glAt = 0; }
			return;
		}
		if (glStage == 4)
		{
			// AT WHAT HEIGHTS A LEDGE CAN BE (LedgeHeights, above)
			if (glHLo.Size() != nn * 2) { glHLo.Resize(nn * 2); glHHi.Resize(nn * 2); glHMore.Resize(nn * 2); }
			if (glAt == 0) for (int k = 0; k < nn * 2; k++) { glHLo[k] = 4096; glHHi[k] = 0; glHMore[k] = 0; }
			int na = glPoly ? 0 : glLAll.Size();
			while (left > 0 && glAt < na) left -= LedgeHeights(level.lines[glLAll[glAt++]], x0, y1);
			if (glAt >= na) { glStage = 5; glAt = 0; }
			return;
		}
		// the corners that fall in this cell
		if (glCn.Size() != nn) { glCn.Resize(nn); glCnP.Resize(nn); }
		for (int k = 0; k < nn; k++) { glCn[k] = 0; glCnP[k] = 0; }
		int ncc = glBinAll ? glCornX.Size() : bin < 0 ? 0 : glBCf[bin + 1] - glBCf[bin];
		for (int ck = 0; ck < ncc; ck++)
		{
			int c = glBinAll ? ck : glBC[glBCf[bin] + ck];
			double cx = glCornX[c], cy = glCornY[c];
			if (cx < x0 || cx >= x1 || cy < y0 || cy >= y1) continue;
			int ti = int(floor((cx - x0) / TEXEL)), tyw = int(floor(cy / TEXEL));
			int tj = int(y1 / TEXEL) - 1 - tyw;
			if (ti < 0 || ti >= G || tj < 0 || tj >= G) continue;
			int ox = clamp(int((cx - x0 - ti * TEXEL) / TEXEL * 14 + 0.5), 0, 14), oy = clamp(int((cy - tyw * TEXEL) / TEXEL * 14 + 0.5), 0, 14);
			glCn[tj * G + ti] = 1 + ox * 15 + oy;
			glCnP[tj * G + ti] = glCornPart[c];
		}
		// the three pictures as runs, and the cell's sectors
		// (they take the place of this cell's last ones: sheets.zs StoreRuns)
		while (glRoom.Size() < glKey.Size() * 8) glRoom.Push(0);
		while (glSRoom.Size() < glKey.Size()) { glSRoom.Push(0); glORoom.Push(0); }
		for (int k = 0; k < nn; k++) { glTopF[k] = -1.0e6; glLowC[k] = 1.0e6; }
		for (int j = 0; j < glEList.Size(); j++)
		{
			int e = glEList[j], k = e / 6;
			if (k >= nn) continue;
			int a = glQh[e], b = glQh[e + 1];
			if (e % 6) glLowC[k] = min(a ? a - 2048 : 1.0e6, b ? b - 2048 : 1.0e6);
			else glTopF[k] = max(a ? a - 2048 : -1.0e6, b ? b - 2048 : -1.0e6);
		}
		for (int layer = 0; layer < 8; layer++)
		{
			tPos.Clear(); tCol.Clear();
			for (int y = 0; y < G; y++)
			{
				int xs = 0, last = 0;
				for (int x = 0; x <= G; x++)
				{
					int col = 0;
					if (x < G)
					{
						int idx = y * G + x, ts = glTS[idx];
						if (layer >= 6)
						{
							int eb = idx * 6 + (layer == 7 ? 3 : 0);
							if (glQd[eb]) { col = (glQh[eb] << 12) | glQh[eb + 1]; if (col) col |= 0xFF000000; }
						}
						else if (layer >= 3)
						{
							int eb = idx * 6 + (layer == 4 ? 3 : 0);
							if (layer == 5) col = (glQa[eb + 1] << 16) | (glQa[eb + 4] << 8) | glPt[idx] | (glMn[idx] > 0.9e6 ? 0 : LedgeBits(idx, x, y));
							else if (glQd[eb]) col = (glQd[eb] << 16) | (glQa[eb] << 8) | glQd[eb + 1];
							if (col) col |= 0xFF000000;
						}
						else if (layer == 2)
						{
							if (ts >= 0)
							{
								int bl = glCn[idx];
								if (!bl) { bl = glFl[idx] | (EdgeFree(x, y, 0) << 1) | (EdgeFree(x, y, 1) << 2); if (bl) bl += 227; }
								col = 0xFF000000 | ((ts >> 8) << 16) | ((ts & 255) << 8) | bl;
							}
							else if (glCn[idx]) col = 0xFF000000 | glCn[idx];       // a corner in a wall's own texel
							if (glUseT[idx]) col |= 0xFF800000;                     // red + 128: a door's, lift's, switch's or exit's line passes here
						}
						else if (ts == -1)
						{
							double d = layer ? glDC[idx] : glDF[idx];
							col = 0xFFFFFF00 | clamp(32 - int(d), 0, 32);
							if (layer == 1 && glCnP[idx]) col |= 128;       // the ceiling picture's blue + 128: this texel's corner is an opening's edge
						}
						else if (ts >= 0)
						{
							double d = min(layer ? glDC[idx] : glDF[idx], double(GL_FAR));
							int zq = clamp(int(floor(layer ? glZC[idx] : glZF[idx])) + 16384, 1, 32767);
							col = 0xFF000000 | ((zq >> 8) << 16) | ((zq & 255) << 8) | clamp(int(d + 0.5) + 32, 32, 127);
							if (layer == 0 && glThin[idx]) col |= 128;      // the floor picture's blue + 128: a thin wall passes here
							if (layer == 1 && glCnP[idx]) col |= 128;
						}
					}
					if (col != last)
					{
						if (last) RunPut(tPos, tCol, 0, xs, x, y, last);
						xs = x; last = col;
					}
				}
			}
			int li = t * 8 + layer;
			glFirst[li] = StoreRuns(glPos, glCol, glFirst[li], glRoom[li]); glCount[li] = tPos.Size(); glRoom[li] = max(glRoom[li], tPos.Size());
		}
		OpenTable(t, nn, y1);
		tSecs.Clear();
		int lastS = -1;
		for (int idx = 0; idx < nn; idx++)
		{
			int ts = glTS[idx];
			if (ts < 0 || ts == lastS) continue;
			lastS = ts;
			if (tSecs.Find(ts) == tSecs.Size()) tSecs.Push(ts);
		}
		for (int r = 0; r < glRimSec.Size(); r++)
		{
			if (tSecs.Find(glRimSec[r]) == tSecs.Size()) tSecs.Push(glRimSec[r]);
		}
		int ns = tSecs.Size();
		glSecFirst[t] = StoreSecs(glSecs, glSecFirst[t], glSRoom[t]); glSecCount[t] = ns; glSRoom[t] = max(glSRoom[t], ns);
		glSum[t] = GlowSum(t);
		glVer[t] = ++glSerial; glState[t] = 1; glJob = 0;
		if (rstl_debug) Console.Printf("RSTL glow cell %d %d: %d lines, %d sectors, runs %d %d %d, edges %d %d", glCx[t], glCy[t], glL.Size(), ns, glCount[t * 8], glCount[t * 8 + 1], glCount[t * 8 + 2], glCount[t * 8 + 3], glCount[t * 8 + 4]);
	}
}
