//==========================================================================
//
// [TACMAP] The floor of a level: where a body can stand, what steps lead from there, the rooms and the ways between them,
// and keeping all of it right as the map moves. See p_tacmap.h for what it is for and for what it promises.
//
// This file knows no engine: the header and the C++ library, nothing else.
//
// HOW IT IS BUILT, a share each tic, in this order:
//   grid     which lines are near a place
//   list     which chunks have any floor in them at all
//   floor    each chunk's cells            (many cores, each chunk into a buffer of its own, joined in chunk order)
//   links    the steps from cell to cell   (many cores, each cell writes only itself)
//   far      cover, lifts, teleporters and jumps, by chunk
//   flood    areas and gates, on a copy, which then takes the place of the old
//
// ONE FACT CARRIES MOST OF IT. A box of half width r about p touches a segment exactly when r is more than the segment's
// distance from p, measured the square way (the larger of dx and dy). So one number a line answers for bodies of every width.
//
//==========================================================================

#include "p_tacmap.h"

#include <algorithm>
#include <cstring>
#include <functional>
#include <iterator>

// A machine that melts a*b+c into one operation rounds otherwise than one that does not, and a netgame may have both.
#if defined(__clang__)
#pragma clang fp contract(off)
#endif

namespace Tac
{

namespace
{
	constexpr double EPS = 1e-4;				// flush against a wall is not touching it
	constexpr double SWEEP = BODY_R / 2;		// on a slope: how far a swept box goes between two looks
	constexpr double SLIVER = 1e-5;				// what a swept box touches for less of its way than this is a matter of rounding
	constexpr int WIDE_KNOWN = 48;				// Side::wide goes no further: no Doom monster but the spider is wider
	constexpr double FAR_OFF = 1e9;				// a plane that cannot be worked out is this far the wrong way, so nobody stands there
	constexpr double WORLD_MOST = 500000;		// a line further out than this is broken (and its square would not fit an int16_t)
	constexpr int NEAR_R = 64;					// Cell::room goes no further
	constexpr int PIECES_LINES = 40000;			// lines put into the grid a tic
	constexpr int PIECES_LIST = 4096;			// chunks looked at for whether there is anything in them, a tic
	constexpr int SQUARE_MOST = 8;				// storeys in one square
	constexpr int SPECK = 8;					// an area of fewer cells than this is not a place, and goes to its neighbour

	int FloorDiv(double v, double by) { return int(std::floor(v / by)); }

	double FloorZ(const Plane &p, double x, double y) { const double z = p.Z(x, y); return std::isfinite(z) ? z : FAR_OFF; }
	double CeilZ(const Plane &p, double x, double y) { const double z = p.Z(x, y); return std::isfinite(z) ? z : -FAR_OFF; }
	bool Flat(const Plane &p) { return p.a == 0 && p.b == 0; }
	bool Same(const Plane &p, const Plane &q) { return p.a == q.a && p.b == q.b && p.c == q.c && p.d == q.d; }

	// Is the shape that matters to the floor the same? A door that opens and shuts, and a lift between its two heights, are.
	bool SameShape(const Sector &p, const Sector &q)
	{
		if (p.mover != q.mover || p.hurts != q.hurts || p.slabs.size() != q.slabs.size()) return false;
		if (p.mover == MV_LIFT && p.moverLine != q.moverLine) return false;	// its far links name the line
		if (p.mover == MV_LIFT ? (p.openZ != q.openZ || p.restZ != q.restZ) : !Same(p.floor, q.floor)) return false;
		if (!Same(p.ceil, q.ceil))
		{
			if (p.mover != MV_DOOR || !Flat(p.ceil) || !Flat(q.ceil)) return false;
			if (std::max(CeilZ(p.ceil, 0, 0), p.openZ) != std::max(CeilZ(q.ceil, 0, 0), q.openZ)) return false;
		}
		else if (p.mover == MV_DOOR && p.openZ != q.openZ) return false;
		for (size_t i = 0; i < p.slabs.size(); i++)
			if (!Same(p.slabs[i].bottom, q.slabs[i].bottom) || !Same(p.slabs[i].top, q.slabs[i].top)) return false;
		return true;
	}

	// The storey of a sector one is in who comes from height z and steps up no more than `step`.
	struct Span { double lo = 0, hi = 0; int level = 0; };	// level: 0 the floor, 1 a lift's upper stand, 2 + n the top of slab n

	Span SpanIn(const Sector &s, double x, double y, double z, double step, bool now)
	{
		Span o;
		const double reach = z + step + EPS;
		if (s.mover == MV_LIFT && !now)
		{
			const double up = std::max(s.openZ, s.restZ), down = std::min(s.openZ, s.restZ);
			o.lo = up <= reach ? up : down;
			o.level = up <= reach && up > down ? 1 : 0;
		}
		else o.lo = FloorZ(s.floor, x, y);
		o.hi = CeilZ(s.ceil, x, y);
		if (s.mover == MV_DOOR && !now) o.hi = std::max(o.hi, s.openZ);
		for (size_t i = 0; i < s.slabs.size(); i++)
		{
			const double t = FloorZ(s.slabs[i].top, x, y), b = CeilZ(s.slabs[i].bottom, x, y);
			if (t < b) continue;
			if (t <= reach) { if (t > o.lo) { o.lo = t; o.level = 2 + int(i); } }
			else if (b < o.hi) o.hi = b;
		}
		return o;
	}

	struct GridLine							// what is asked of a line over and over, worked out once
	{
		double x1 = 0, y1 = 0, dx = 0, dy = 0;
		double minx = 0, miny = 0, maxx = 0, maxy = 0;
		double inv = 0;						// 1 / (|dx| + |dy|). 0: a broken line, which is in no grid
		// how wide a box about (x, y) may be before it touches this
		double Dist(double x, double y) const
		{
			const double gx = std::max(minx - x, x - maxx), gy = std::max(miny - y, y - maxy);
			const double n = std::fabs((x - x1) * dy - (y - y1) * dx) * inv;
			return std::max(n, std::max(gx, gy));
		}
		// A box of half width r goes from (x, y) by (vx, vy): between which parts of that, 0 to 1, does it touch this? False: never.
		// Exact, however small the corner it clips. Dist is the largest of six straight lines in t, so the answer is one piece.
		bool Touch(double x, double y, double vx, double vy, double r, double &t0, double &t1) const
		{
			t0 = 0; t1 = 1;
			auto cut = [&](double v, double dv, double lo, double hi)
			{
				if (dv == 0) return v > lo && v < hi;
				double a = (lo - v) / dv, b = (hi - v) / dv;
				if (b < a) std::swap(a, b);
				t0 = std::max(t0, a); t1 = std::min(t1, b);
				return t0 < t1;
			};
			return cut(x, vx, minx - r, maxx + r) && cut(y, vy, miny - r, maxy + r)
				&& cut(((x - x1) * dy - (y - y1) * dx) * inv, (vx * dy - vy * dx) * inv, -r, r);
		}
		// over 0: (x, y) is on its front side
		double Side(double x, double y) const { return (x - x1) * dy - (y - y1) * dx; }
		V2 Nearest(double x, double y) const
		{
			const double t = std::clamp(((x - x1) * dx + (y - y1) * dy) / (dx * dx + dy * dy), 0.0, 1.0);
			return { x1 + t * dx, y1 + t * dy };
		}
	};

	struct Near { std::vector<int> lines; std::vector<Prop> props; };		// what is about a place. A line may be in it twice

	struct Foot { double lo = 0, hi = 0; int sector = NONE, level = 0, door = NONE; bool mon = false, touched = false; };	// a box that stands

	// The floors he has just come over. Nobody goes a hair at a time: a stair too thin to put a stride on is no help in getting up, so a floor
	// is held against every one less than a stride back.
	struct Trail
	{
		static constexpr double STRIDE = 8;
		static constexpr int MOST = 12;
		double end[MOST] = {}, z[MOST] = {}; int n = 0;
		void Add(double at, double floor)
		{
			if (n && z[n - 1] == floor) { end[n - 1] = at; return; }
			int k = 0;
			while (k < n && (end[k] <= at - STRIDE * 4 || n - k == MOST)) k++;
			if (k) { for (int i = k; i < n; i++) { end[i - k] = end[i]; z[i - k] = z[i]; } n -= k; }
			end[n] = at; z[n++] = floor;
		}
		void Reach(double at, double &lo, double &hi) const
		{
			lo = hi = z[n - 1];
			for (int i = n - 2; i >= 0 && end[i] > at - STRIDE + 1e-6; i--) { lo = std::min(lo, z[i]); hi = std::max(hi, z[i]); }
		}
	};

	struct NewCell { Cell c; uint8_t clear = 0; uint8_t level = 0; int door = NONE; };

	struct Side								// what a cell has that nobody outside needs
	{
		int next = NONE;					// another storey of the same square
		int door = NONE;					// the door sector its body touches
		uint8_t clear = 0;					// no line and no prop at all is nearer than this, up to NEAR_R
		uint8_t level = 0;					// Span::level
		bool edge = false;					// CF_EDGE, until all are linked
		// The widest body that goes along link k, its radius, up to WIDE_KNOWN, without touching...
		uint8_t wide[8] = {};				// ...what stops everybody: a corner between two cells may leave less room than either has
		uint8_t mons[8] = {};				// ...a line that stops monsters only
		uint8_t shut[8] = {};				// ...a door beside it, which bars his way while it is shut though he does not mean to go in
		uint8_t tall[8] = {};				// ...and the clear height on the way, in 8 unit steps: a lintel between them
	};

	struct Chunk
	{
		int cx = 0, cy = 0;
		int sector = NONE;					// no line is near: all of it is this sector
		bool lines = false, built = false, dirty = false, farDirty = false;
		std::vector<int> ids;				// its cells
		std::vector<int> first;				// by square, CHUNK * CHUNK of them; empty while it has no cells
		std::vector<int> touch;				// every sector that had a say in it, sorted
		int work = 1;						// how dear it is to build: the lines near it
		std::vector<int> own;				// the lines whose front middle is in it. Any of them may be made a teleporter while the game runs
		std::vector<int> tele;				// ...and those that are one now
		std::vector<NewCell> buf;			// what a worker made, until it is joined
		std::vector<Far1> farBuf;
	};

	struct Edge { int a = 0, b = 0; int saddle = 0, count = 0; };			// two regions that meet
	bool EdgeLess(const Edge &p, const Edge &q) { return p.a != q.a ? p.a < q.a : p.b < q.b; }

	struct Cross							// one step from area to area. a < b always; fwd: it goes from a into b
	{
		int a = 0, b = 0, kind = 0, tag = 0, ca = 0, cb = 0; bool fwd = true;
		bool Group(const Cross &o) const { return a == o.a && b == o.b && kind == o.kind && tag == o.tag; }
	};
	bool CrossLess(const Cross &p, const Cross &q)
	{
		if (p.a != q.a) return p.a < q.a;
		if (p.b != q.b) return p.b < q.b;
		if (p.kind != q.kind) return p.kind < q.kind;
		if (p.tag != q.tag) return p.tag < q.tag;
		if (p.ca != q.ca) return p.ca < q.ca;
		if (p.cb != q.cb) return p.cb < q.cb;
		return p.fwd < q.fwd;
	}

	enum EFlood { FL_IDLE, FL_ROOM, FL_SEEDS, FL_DIST, FL_UP, FL_TOPS, FL_LABEL, FL_EDGES, FL_MERGE, FL_SPECKS, FL_AREAS, FL_MIDS, FL_CROSS, FL_GATES, FL_DOORS, FL_PUBLISH };

	struct Flood							// the working copy of areas and gates
	{
		int stage = FL_IDLE, cur = 0, n = 0, rounds = 0;
		std::vector<int> dist, queue, par, label;
		std::vector<uint8_t> top;
		std::vector<int> doors;				// door cells
		std::vector<int> root, peak, size; std::vector<uint8_t> tied;		// by region
		std::vector<Edge> edges, slice;
		std::vector<int> final;				// region to area
		std::vector<double> sx, sy, best;
		std::vector<Area> areas; std::vector<Gate> gates;
		std::vector<Cross> cross, crossSlice;
		void Clear() { *this = Flood(); }
	};

	int Find(std::vector<int> &p, int i) { while (p[i] != i) { p[i] = p[p[i]]; i = p[i]; } return i; }

	enum EStage { ST_NONE, ST_COUNT, ST_FILL, ST_LIST, ST_FLOOR, ST_LINKS, ST_FAR, ST_FLOOD, ST_READY };

	bool HasKey(const Body &b, int lock)
	{
		if (lock <= 0 || b.keysAll) return true;
		return lock <= 32 && ((b.keys >> (lock - 1)) & 1u);
	}
}

struct Map::Build
{
	Map *m = nullptr;
	const World *w = nullptr;
	ParallelFn par = nullptr;
	int stage = ST_NONE, cur = 0;

	// ---- lines and props by place
	double ox = 0, oy = 0, bucket = 64;
	int bw = 0, bh = 0;
	std::vector<GridLine> gl;
	std::vector<int> bFirst, bItem, bFill;
	std::vector<int> pFirst; std::vector<Prop> pItem;		// copies: the bridge may take props out of World at any time
	bool propsDirty = false;

	// ---- squares and chunks
	int gx0 = 0, gy0 = 0, cw = 0, ch = 0;
	std::vector<int> chunkAt; std::vector<Chunk> chunks;
	std::vector<Side> side;
	std::vector<int> freeCells;								// a heap, the lowest on top
	std::vector<int> farOwner;								// by far link: the chunk that made it (it may begin just over the border)
	std::vector<std::pair<int, int>> teles;					// a teleporter line, and the chunk it belongs to
	std::vector<int> dirty, farDirty;						// chunks to be done again, in the order they were asked for

	// ---- what the sectors looked like when the floor was made
	struct Snap { Sector s; bool sure = true; double minx = FAR_OFF, miny = FAR_OFF, maxx = -FAR_OFF, maxy = -FAR_OFF; };
	std::vector<Snap> snaps;

	Flood fl;
	bool areasDirty = false;

	// ------------------------------------------------------------------ small things
	template<class F> void Par(size_t count, uint32_t grain, F &&f)
	{
		if (count == 0) return;
		if (par && count > 1)
		{
			typedef std::remove_reference_t<F> Fn;
			par(uint32_t(count), grain, [](void *ctx, uint32_t b, uint32_t e) { for (uint32_t i = b; i < e; i++) (*static_cast<Fn *>(ctx))(i); }, &f);
		}
		else for (uint32_t i = 0; i < count; i++) f(i);
	}

	const Sector *Sec(int i) const { return i >= 0 && size_t(i) < w->sectors.size() ? &w->sectors[i] : nullptr; }
	bool HasGrid() const { return w && stage >= ST_LIST; }
	bool Alive(int c) const { return c >= 0 && size_t(c) < m->cells.size() && m->cells[c].gx != INT16_MIN; }

	static double MidX(int gx) { return (gx + 0.5) * CELL; }

	int ChunkOf(int gx, int gy) const
	{
		const int x = gx - gx0, y = gy - gy0;
		if (x < 0 || y < 0 || x >= cw * CHUNK || y >= ch * CHUNK) return NONE;
		return chunkAt[(x / CHUNK) + size_t(y / CHUNK) * cw];
	}
	int Square(int gx, int gy) const { return (gx - gx0) % CHUNK + (gy - gy0) % CHUNK * CHUNK; }
	int FirstIn(int gx, int gy) const
	{
		const int c = ChunkOf(gx, gy);
		if (c < 0 || chunks[c].first.empty()) return NONE;
		return chunks[c].first[Square(gx, gy)];
	}

	// Every bucket a segment goes through, and those it all but touches. f says false to stop; so does this.
	template<class F> bool Along(double x1, double y1, double x2, double y2, F &&f) const
	{
		const double E = 0.01;
		if (y2 < y1) { std::swap(x1, x2); std::swap(y1, y2); }
		const int r0 = std::max(0, FloorDiv(y1 - E - oy, bucket)), r1 = std::min(bh - 1, FloorDiv(y2 + E - oy, bucket));
		for (int r = r0; r <= r1; r++)
		{
			double xa = x1, xb = x2;
			if (y2 - y1 > E)
			{
				const double t0 = std::clamp((oy + r * bucket - E - y1) / (y2 - y1), 0.0, 1.0);
				const double t1 = std::clamp((oy + (r + 1) * bucket + E - y1) / (y2 - y1), 0.0, 1.0);
				xa = x1 + t0 * (x2 - x1); xb = x1 + t1 * (x2 - x1);
			}
			if (xb < xa) std::swap(xa, xb);
			const int c0 = std::max(0, FloorDiv(xa - E - ox, bucket)), c1 = std::min(bw - 1, FloorDiv(xb + E - ox, bucket));
			for (int c = c0; c <= c1; c++) if (!f(size_t(r) * bw + c)) return false;
		}
		return true;
	}

	void Gather(double x0, double y0, double x1, double y1, Near &n) const
	{
		n.lines.clear(); n.props.clear();
		const int c0 = std::max(0, FloorDiv(x0 - ox, bucket)), c1 = std::min(bw - 1, FloorDiv(x1 - ox, bucket));
		const int r0 = std::max(0, FloorDiv(y0 - oy, bucket)), r1 = std::min(bh - 1, FloorDiv(y1 - oy, bucket));
		for (int r = r0; r <= r1; r++) for (int c = c0; c <= c1; c++)
		{
			const size_t k = size_t(r) * bw + c;
			for (int i = bFirst[k]; i < bFirst[k + 1]; i++)
			{
				const GridLine &l = gl[bItem[i]];
				if (l.minx <= x1 && l.maxx >= x0 && l.miny <= y1 && l.maxy >= y0) n.lines.push_back(bItem[i]);
			}
			if (pFirst.empty()) continue;
			for (int i = pFirst[k]; i < pFirst[k + 1]; i++)
			{
				const Prop &p = pItem[i];
				if (p.x - p.r < x1 && p.x + p.r > x0 && p.y - p.r < y1 && p.y + p.r > y0) n.props.push_back(p);
			}
		}
	}

	// ...each once, in order, for whoever goes over them again and again
	void GatherOnce(double x0, double y0, double x1, double y1, Near &n) const
	{
		Gather(x0, y0, x1, y1, n);
		std::sort(n.lines.begin(), n.lines.end());
		n.lines.erase(std::unique(n.lines.begin(), n.lines.end()), n.lines.end());
	}

	// Is there a level here at all? A point outside of it lies behind the first wall one meets. (An engine's own search gives
	// some sector for any point, so SectorAt cannot be trusted with this.)
	bool Inside(double x, double y) const
	{
		const double py = y + 1.0 / 128;					// so as not to go exactly through corners
		const int r = FloorDiv(py - oy, bucket);
		if (r < 0 || r >= bh) return false;
		int hit = NONE; double hx = 0;
		for (int c = std::max(0, FloorDiv(x - ox, bucket)); c < bw; c++)
		{
			const size_t k = size_t(r) * bw + c;
			for (int i = bFirst[k]; i < bFirst[k + 1]; i++)
			{
				const GridLine &l = gl[bItem[i]];
				if (l.maxx < x || (l.y1 <= py) == (l.y1 + l.dy <= py)) continue;
				const double cx = l.x1 + (py - l.y1) / l.dy * l.dx;
				if (cx >= x && (hit < 0 || cx < hx || (cx == hx && bItem[i] < hit))) { hit = bItem[i]; hx = cx; }
			}
			if (hit >= 0 && hx <= ox + (c + 1) * bucket) break;
		}
		if (hit < 0) return false;
		// from the west of it: is that its front?
		const Line &l = w->lines[hit];
		return Sec(gl[hit].dy < 0 ? l.front : l.back) != nullptr;
	}

	// ------------------------------------------------------------------ does a box stand
	// `sec` is the sector it was in a little way back, if known: then the map is only asked where lines are touched.
	bool Probe(const Near &n, double x, double y, double z, double r, double h, double step, bool now, int sec, Foot &f) const
	{
		double lo = -FAR_OFF, hi = FAR_OFF;
		bool touched = false;
		f.door = NONE; f.mon = f.touched = false;
		for (int li : n.lines)
		{
			const GridLine &g = gl[li];
			if (g.Dist(x, y) >= r - EPS) continue;
			const Line &l = w->lines[li];
			const Sector *a = Sec(l.front), *b = Sec(l.back);
			if ((l.flags & (LF_SOLID | LF_BLOCKBODY)) || !a || !b) return false;
			if (l.flags & LF_MONSTERS) f.mon = true;
			f.touched = touched = true;
			const V2 q = g.Nearest(x, y);
			const Span sa = SpanIn(*a, q.x, q.y, z, step, now);
			lo = std::max(lo, sa.lo); hi = std::min(hi, sa.hi);
			if (a->mover == MV_DOOR) f.door = l.front;
			if (a == b) continue;
			const Span sb = SpanIn(*b, q.x, q.y, z, step, now);
			lo = std::max(lo, sb.lo); hi = std::min(hi, sb.hi);
			if (b->mover == MV_DOOR) f.door = l.back;
		}
		if (touched || sec < 0) sec = w->SectorAt(x, y);
		const Sector *s = Sec(sec);
		if (!s) return false;
		const Span c = SpanIn(*s, x, y, z, step, now);
		f.lo = std::max(lo, c.lo); f.hi = std::min(hi, c.hi);
		f.sector = sec; f.level = c.level;
		if (s->mover == MV_DOOR) f.door = sec;
		if (!(f.lo <= z + step + EPS) || !(f.hi - f.lo >= h - EPS)) return false;
		for (const Prop &p : n.props)
		{
			if (std::max(std::fabs(p.x - x), std::fabs(p.y - y)) >= r + p.r - EPS) continue;
			if (p.z < f.lo + h && p.z + p.h > f.lo) return false;
		}
		return true;
	}

	// Would a box going from p to q be put through a teleporter? It works from its front only, and on the line is still in front. The
	// engine asks which side of the whole endless line his middle is on, and whether his box touches the piece of it that is there: so
	// he need not cross that piece itself.
	bool Teleports(const Near &n, const V2 &p, const V2 &q, double r) const
	{
		constexpr double ON = 1.0 / 65536;
		for (int li : n.lines)
		{
			if (!(w->lines[li].flags & LF_TELE)) continue;
			const GridLine &g = gl[li];
			const double sp = g.Side(p.x, p.y), sq = g.Side(q.x, q.y);
			if (!(sp >= -ON) || sq >= -ON) continue;
			const double t = std::clamp(sp / (sp - sq), 0.0, 1.0);
			if (g.Dist(p.x + (q.x - p.x) * t, p.y + (q.y - p.y) * t) < r - EPS) return true;
		}
		return false;
	}

	bool Sloped(int i) const
	{
		const Sector *s = Sec(i);
		if (!s) return false;
		if (!Flat(s->floor) || !Flat(s->ceil)) return true;
		for (const Slab &l : s->slabs) if (!Flat(l.bottom) || !Flat(l.top)) return true;
		return false;
	}

	// A box of half width r goes from p by (dx, dy). What it touches changes only at certain points of the way; between two of them all
	// is the same (but on a slope, which is looked at every SWEEP units besides). So the way is cut there, and f looks at the middle of
	// each piece: nothing is stepped over, and where nothing is near one look does. f gets the piece from t0 to t1, 0 to 1 the whole
	// way, and the lines and props it may touch; it says false to stop. The last piece has no length: it is the end.
	template<class F> bool Go(const Near &n, const V2 &p, double dx, double dy, double r, int sec, F &&f) const
	{
		static thread_local Near hit;
		static thread_local std::vector<double> cuts;
		const double len = std::sqrt(dx * dx + dy * dy), least = len > 0 ? SLIVER / len : 1;
		hit.lines.clear(); hit.props.clear(); cuts.clear();
		bool slope = Sloped(sec);
		double t0, t1;
		for (int li : n.lines)
		{
			const GridLine &g = gl[li];
			if (!g.Touch(p.x, p.y, dx, dy, r - EPS, t0, t1)) continue;
			hit.lines.push_back(li);
			cuts.push_back(t0); cuts.push_back(t1);
			const Line &l = w->lines[li];
			if (l.front == l.back) continue;
			slope = slope || Sloped(l.front) || Sloped(l.back);
			const double a = g.Side(p.x, p.y), b = g.Side(p.x + dx, p.y + dy);		// where his middle goes over it: another sector
			if ((a > 0) != (b > 0)) cuts.push_back(std::clamp(a / (a - b), t0, t1));
		}
		for (const Prop &q : n.props)
		{
			t0 = 0; t1 = 1;
			bool in = true;
			for (int axis = 0; axis < 2; axis++)
			{
				const double v = axis ? p.y - q.y : p.x - q.x, dv = axis ? dy : dx, far1 = r + q.r - EPS;
				if (dv == 0) { in = in && std::fabs(v) < far1; continue; }
				const double a = (-far1 - v) / dv, b = (far1 - v) / dv;
				t0 = std::max(t0, std::min(a, b)); t1 = std::min(t1, std::max(a, b));
			}
			if (!in || t0 >= t1) continue;
			hit.props.push_back(q);
			cuts.push_back(t0); cuts.push_back(t1);
		}
		if (slope) for (int i = 1, looks = int(std::ceil(len / SWEEP)); i < looks; i++) cuts.push_back(double(i) / looks);
		std::sort(cuts.begin(), cuts.end());
		cuts.push_back(1);
		double from = 0;
		for (double t : cuts)
		{
			if (t - from < least) continue;
			if (!f(from, t, hit)) return false;
			from = t;
		}
		return f(1.0, 1.0, hit);
	}

	// ------------------------------------------------------------------ the grids
	void Start()
	{
		const size_t n = w->lines.size();
		gl.assign(n, GridLine());
		snaps.clear(); snaps.resize(w->sectors.size());
		for (size_t i = 0; i < snaps.size(); i++) snaps[i].s = w->sectors[i];
		double x0 = FAR_OFF, y0 = FAR_OFF, x1 = -FAR_OFF, y1 = -FAR_OFF;
		for (size_t i = 0; i < n; i++)
		{
			const Line &l = w->lines[i];
			GridLine &g = gl[i];
			// written so that a value that is no number fails
			if (!(std::fabs(l.x1) < WORLD_MOST && std::fabs(l.y1) < WORLD_MOST && std::fabs(l.x2) < WORLD_MOST && std::fabs(l.y2) < WORLD_MOST)) continue;
			g.x1 = l.x1; g.y1 = l.y1; g.dx = l.x2 - l.x1; g.dy = l.y2 - l.y1;
			const double sum = std::fabs(g.dx) + std::fabs(g.dy);
			if (sum < 1e-6) continue;
			g.inv = 1 / sum;
			g.minx = std::min(l.x1, l.x2); g.maxx = std::max(l.x1, l.x2);
			g.miny = std::min(l.y1, l.y2); g.maxy = std::max(l.y1, l.y2);
			x0 = std::min(x0, g.minx); y0 = std::min(y0, g.miny); x1 = std::max(x1, g.maxx); y1 = std::max(y1, g.maxy);
			for (int s : { l.front, l.back }) if (Sec(s))
			{
				Snap &p = snaps[s];
				p.minx = std::min(p.minx, g.minx); p.miny = std::min(p.miny, g.miny);
				p.maxx = std::max(p.maxx, g.maxx); p.maxy = std::max(p.maxy, g.maxy);
			}
		}
		if (x1 < x0) x0 = y0 = x1 = y1 = 0;					// a map without a line
		const double big = CELL * CHUNK;
		const int cx0 = FloorDiv(x0, big), cy0 = FloorDiv(y0, big);
		cw = FloorDiv(x1, big) - cx0 + 1; ch = FloorDiv(y1, big) - cy0 + 1;
		gx0 = cx0 * CHUNK; gy0 = cy0 * CHUNK;
		ox = cx0 * big; oy = cy0 * big;
		for (bucket = 64; cw * big / bucket * (ch * big / bucket) > 2e6; ) bucket *= 2;
		bw = int(std::ceil(cw * big / bucket)); bh = int(std::ceil(ch * big / bucket));
		bFirst.assign(size_t(bw) * bh + 1, 0);
		PropGrid();
		stage = ST_COUNT; cur = 0;
	}

	void PropGrid()
	{
		propsDirty = false;
		pFirst.clear(); pItem.clear();
		if (w->props.empty()) return;
		pFirst.assign(size_t(bw) * bh + 1, 0);
		std::vector<int> fill;
		for (int pass = 0; pass < 2; pass++)
		{
			for (const Prop &p : w->props)
			{
				if (!(std::fabs(p.x) < WORLD_MOST && std::fabs(p.y) < WORLD_MOST && p.r > 0 && p.r < 4096)) continue;
				const int c0 = std::max(0, FloorDiv(p.x - p.r - ox, bucket)), c1 = std::min(bw - 1, FloorDiv(p.x + p.r - ox, bucket));
				const int r0 = std::max(0, FloorDiv(p.y - p.r - oy, bucket)), r1 = std::min(bh - 1, FloorDiv(p.y + p.r - oy, bucket));
				for (int r = r0; r <= r1; r++) for (int c = c0; c <= c1; c++)
				{
					const size_t k = size_t(r) * bw + c;
					if (pass == 0) pFirst[k + 1]++; else pItem[fill[k]++] = p;
				}
			}
			if (pass) break;
			for (size_t k = 1; k < pFirst.size(); k++) pFirst[k] += pFirst[k - 1];
			pItem.resize(pFirst.back());
			fill.assign(pFirst.begin(), pFirst.end() - 1);
		}
	}

	// Lines into buckets: counted first, then laid out, so that no bucket has to grow. Both passes in pieces.
	void GridStep()
	{
		const int n = int(gl.size()), to = std::min(n, cur + PIECES_LINES);
		for (; cur < to; cur++)
		{
			const GridLine &g = gl[cur];
			if (g.inv == 0) continue;
			Along(g.x1, g.y1, g.x1 + g.dx, g.y1 + g.dy, [&](size_t k) { if (stage == ST_COUNT) bFirst[k + 1]++; else bItem[bFill[k]++] = cur; return true; });
		}
		if (cur < n) return;
		cur = 0;
		if (stage == ST_COUNT)
		{
			for (size_t k = 1; k < bFirst.size(); k++) bFirst[k] += bFirst[k - 1];
			bItem.resize(bFirst.back());
			bFill.assign(bFirst.begin(), bFirst.end() - 1);
			stage = ST_FILL;
		}
		else
		{
			std::vector<int>().swap(bFill);
			chunkAt.assign(size_t(cw) * ch, NONE);
			stage = ST_LIST;
		}
	}

	// A chunk with lines about it is worth building. One without is all one sector or all nothing, and the same as the one before
	// it in the row if that has no lines either, so that the emptiness round a map costs next to nothing.
	int listRun = -2;										// the sector of the run of lineless chunks we are in; NONE: outside. -2: not in one
	void ListStep()
	{
		Near n;
		const int all = cw * ch, to = std::min(all, cur + PIECES_LIST);
		const double big = CELL * CHUNK, wide = NEAR_R + CELL;
		for (; cur < to; cur++)
		{
			const int cx = cur % cw, cy = cur / cw;
			const double x = ox + cx * big, y = oy + cy * big;
			if (cx == 0) listRun = -2;
			Gather(x - wide, y - wide, x + big + wide, y + big + wide, n);
			Chunk c;
			c.cx = cx; c.cy = cy; c.lines = !n.lines.empty(); c.work = 1 + int(n.lines.size());
			if (c.lines) listRun = -2;
			else
			{
				if (listRun == -2) listRun = Inside(x + big / 2, y + big / 2) ? w->SectorAt(x + big / 2, y + big / 2) : NONE;
				if (!Sec(listRun)) continue;
				c.sector = listRun;
			}
			chunkAt[cur] = int(chunks.size());
			chunks.push_back(std::move(c));
		}
		if (cur < all) return;
		// a teleporter belongs to the chunk just in front of its middle
		for (size_t i = 0; i < gl.size(); i++)
		{
			const GridLine &g = gl[i];
			if (g.inv == 0 || !Sec(w->lines[i].back)) continue;
			const int k = ChunkOf(FloorDiv(g.x1 + g.dx / 2, CELL), FloorDiv(g.y1 + g.dy / 2, CELL));
			if (k >= 0) chunks[k].own.push_back(int(i));
		}
		int64_t all2 = 0;
		for (int k = 0; k < int(chunks.size()); k++) { TelesOf(k); all2 += chunks[k].work; }
		budget = int(std::max<int64_t>(PIECES_WORK, all2 / WORK_TICS));
		// Room for all of them now. Growing a million cells one doubling at a time would copy them all in one tic, more than once.
		const size_t most = std::min(chunks.size() * CHUNK * CHUNK, size_t(4) << 20);
		m->cells.reserve(most); m->cover.reserve(most); m->farFirst.reserve(most); side.reserve(most);
		cur = 0; stage = ST_FLOOR;
	}

	// Which of its lines are teleporters now? A script may switch one on or off.
	int budget = PIECES_WORK;								// work a tic, for this map
	void TelesOf(int k)
	{
		Chunk &c = chunks[k];
		std::vector<int> now;
		for (int li : c.own) if (w->lines[li].flags & LF_TELE) now.push_back(li);
		if (now == c.tele) return;
		c.tele.swap(now);
		teles.erase(std::remove_if(teles.begin(), teles.end(), [k](const std::pair<int, int> &t) { return t.second == k; }), teles.end());
		for (int li : c.tele) teles.push_back({ li, k });
		std::sort(teles.begin(), teles.end());
	}

	// ------------------------------------------------------------------ a chunk's cells
	// May one who stands at z not go over this line? Doors count as open and a lift at the better of its heights.
	bool Bars(int li, double x, double y, double z) const
	{
		const Line &l = w->lines[li];
		const Sector *a = Sec(l.front), *b = Sec(l.back);
		if ((l.flags & (LF_SOLID | LF_BLOCKBODY)) || !a || !b) return true;
		const V2 q = gl[li].Nearest(x, y);
		for (const Sector *s : { a, b })
		{
			const Span p = SpanIn(*s, q.x, q.y, z, STEP, false);
			if (p.lo > z + STEP + EPS || p.hi - std::max(p.lo, z) < BODY_H - EPS) return true;
		}
		return false;
	}
	bool Bars(const Prop &p, double z) const { return p.z < z + BODY_H && p.z + p.h > z; }

	// A door or a lift next door: one can stand touching it, but not always, so it is better not to.
	bool Shy(int li, int own) const
	{
		for (int s : { w->lines[li].front, w->lines[li].back })
			if (s != own && Sec(s) && Sec(s)->mover != MV_NONE) return true;
		return false;
	}

	// How far off the middle of the square there is most room, along one axis: between what is on this side and on that.
	static int Shift(double lo, double hi)
	{
		const double good = 32;								// more than this is not worth leaving the middle for
		double s = 0;
		if (lo >= good && hi >= good) return 0;
		if (lo + hi >= 2 * good) s = lo < good ? good - lo : hi - good;
		else s = (hi - lo) / 2;
		return std::clamp(int(std::floor(s + 0.5)), -CELL / 2, CELL / 2 - 1);
	}

	void Squeeze(const Near &n, double x, double y, double z, int own, int &sx, int &sy) const
	{
		double d[2][2] = { { NEAR_R, NEAR_R }, { NEAR_R, NEAR_R } };		// [axis][this side, that side]
		auto box = [&](double x0, double y0, double x1, double y1)
		{
			if (y0 < y + BODY_R && y1 > y - BODY_R)
			{
				if (x1 <= x) d[0][0] = std::min(d[0][0], x - x1); else if (x0 >= x) d[0][1] = std::min(d[0][1], x0 - x);
			}
			if (x0 < x + BODY_R && x1 > x - BODY_R)
			{
				if (y1 <= y) d[1][0] = std::min(d[1][0], y - y1); else if (y0 >= y) d[1][1] = std::min(d[1][1], y0 - y);
			}
		};
		for (int li : n.lines)
		{
			const GridLine &g = gl[li];
			if (!Bars(li, x, y, z) && !Shy(li, own)) continue;
			// only the piece of it that is level with the body counts, so that a slanting wall is as near as it is there
			for (int axis = 0; axis < 2; axis++)
			{
				const double c = axis ? x : y, p = axis ? g.x1 : g.y1, dp = axis ? g.dx : g.dy, q = axis ? g.y1 : g.x1, dq = axis ? g.dy : g.dx;
				double t0 = 0, t1 = 1;
				if (std::fabs(dp) > 1e-9)
				{
					t0 = (c - BODY_R - p) / dp; t1 = (c + BODY_R - p) / dp;
					if (t0 > t1) std::swap(t0, t1);
					t0 = std::max(t0, 0.0); t1 = std::min(t1, 1.0);
					if (t0 >= t1) continue;
				}
				else if (p <= c - BODY_R || p >= c + BODY_R) continue;
				const double qa = std::min(q + t0 * dq, q + t1 * dq), qb = std::max(q + t0 * dq, q + t1 * dq);
				const double at = axis ? y : x;
				if (qb <= at) d[axis][0] = std::min(d[axis][0], at - qb); else if (qa >= at) d[axis][1] = std::min(d[axis][1], qa - at);
			}
		}
		for (const Prop &p : n.props) if (Bars(p, z)) box(p.x - p.r, p.y - p.r, p.x + p.r, p.y + p.r);
		sx = Shift(d[0][0], d[0][1]); sy = Shift(d[1][0], d[1][1]);
	}

	// Stands somebody at this point on this storey of this sector? How good a place is it? 0: he does not.
	int TryPoint(const Near &n, double x, double y, int own, int level, bool sure, NewCell &out) const
	{
		const Sector &s = w->sectors[own];
		if (!sure && w->SectorAt(x, y) != own) return 0;
		double z;
		if (level >= 2) z = FloorZ(s.slabs[level - 2].top, x, y);
		else if (s.mover == MV_LIFT) z = level ? std::max(s.openZ, s.restZ) : std::min(s.openZ, s.restZ);
		else z = FloorZ(s.floor, x, y);
		if (!(std::fabs(z) < FAR_OFF / 2)) return 0;
		if (level >= 2 || s.mover != MV_LIFT)				// too steep to walk up: the engine's own limit (AActor::MaxSlopeSteepness, about 45 degrees)
		{
			const Plane &g = level >= 2 ? s.slabs[level - 2].top : s.floor;
			if (std::fabs(g.c) < 46342 / 65536.0 * std::sqrt(g.a * g.a + g.b * g.b + g.c * g.c)) return 0;
		}
		if (SpanIn(s, x, y, z, 0, false).level != level) return 0;			// something lies on it
		Foot f;
		for (int i = 0; ; i++)								// a toe on the next stair lifts him, and from there he may have a toe on another
		{
			if (!Probe(n, x, y, z, BODY_R, BODY_H, STEP, false, own, f)) return 0;
			if (f.lo <= z + EPS) break;
			if (i == 3) return 0;
			z = f.lo;
		}
		double room = NEAR_R, clear = NEAR_R, shy = NEAR_R;
		for (int li : n.lines)
		{
			const double d = gl[li].Dist(x, y);
			if (d >= NEAR_R) continue;
			clear = std::min(clear, d);
			if (d < room && Bars(li, x, y, f.lo)) room = d;
			if (d < shy && Shy(li, own)) shy = d;
		}
		for (const Prop &p : n.props)
		{
			const double d = std::max(std::fabs(p.x - x), std::fabs(p.y - y)) - p.r;
			clear = std::min(clear, d);
			if (d < room && Bars(p, f.lo)) room = d;
		}
		// two walls each of which leaves him room may be too much together, but then he would not have stood; so never under his own width
		out.c.room = uint8_t(std::clamp(int(std::floor(room + EPS)), int(BODY_R), NEAR_R));
		out.clear = uint8_t(std::clamp(int(std::floor(clear + EPS)), 0, NEAR_R));
		out.c.head = uint8_t(std::clamp(int(std::floor((f.hi - f.lo + EPS) / 8)), 0, 255));
		out.c.z = float(f.lo) + 0.0f;							// (a flat floor at 0 comes out as minus 0)
		out.c.sector = own;
		out.c.flags = 0;
		out.level = uint8_t(std::min(level, 255));
		out.door = f.door;
		if (f.door >= 0) out.c.flags |= CF_DOOR;
		if (s.mover == MV_LIFT && level < 2) out.c.flags |= CF_LIFT | (level ? CF_HIGH : 0);
		if (s.hurts && level < 2) out.c.flags |= CF_HURTS;
		int score = std::min<int>(out.c.room, 32);
		if (shy < BODY_R - EPS) score -= 12;
		return score;
	}

	void BuildSquare(int gx, int gy, const Near &n, int mid, std::vector<NewCell> &out) const
	{
		const double x = MidX(gx), y = MidX(gy);
		// The sectors that have a part of this square. Doors first: one is often thinner than a square, and must not be lost to the room beside it.
		int secs[12], ns = 0;
		auto add = [&](int s, bool doors)
		{
			if (!Sec(s) || (Sec(s)->mover == MV_DOOR) != doors || ns >= 12) return;
			for (int i = 0; i < ns; i++) if (secs[i] == s) return;
			secs[ns++] = s;
		};
		for (int doors = 1; doors >= 0; doors--)
		{
			add(mid, doors != 0);
			for (int li : n.lines) if (gl[li].Dist(x, y) < CELL / 2) { add(w->lines[li].front, doors != 0); add(w->lines[li].back, doors != 0); }
		}
		const size_t before = out.size();
		for (int i = 0; i < ns; i++)
		{
			const int own = secs[i];
			const Sector &s = w->sectors[own];
			const int levels = 2 + int(std::min<size_t>(s.slabs.size(), 200));
			for (int lv = 0; lv < levels && out.size() - before < SQUARE_MOST; lv++)
			{
				if (lv == 1 && (s.mover != MV_LIFT || s.openZ == s.restZ)) continue;
				NewCell best; int score = 0, bx = 0, by = 0;
				int seen[24][2], tries = 0;
				auto look = [&](int px, int py)
				{
					px = std::clamp(px, -CELL / 2, CELL / 2 - 1); py = std::clamp(py, -CELL / 2, CELL / 2 - 1);
					for (int k = 0; k < tries; k++) if (seen[k][0] == px && seen[k][1] == py) return;
					if (tries >= 12) return;
					seen[tries][0] = px; seen[tries][1] = py; tries++;
					NewCell c;
					const int sc = TryPoint(n, x + px, y + py, own, lv, n.lines.empty(), c);
					if (sc > score) { score = sc; best = c; bx = px; by = py; }
				};
				if (lv == 1 && out.size() > before && out.back().c.sector == own && out.back().level == 0)
				{
					// one who rides goes straight up: if he can stand up there over where he stands down here, that is the place
					look(out.back().c.ox, out.back().c.oy);
					if (score > 0) score = 32;
				}
				if (own == mid && score == 0) look(0, 0);
				if (score < (lv == 1 ? 1 : 32) && !(n.lines.empty() && n.props.empty()))
				{
					double z = lv >= 2 ? FloorZ(s.slabs[lv - 2].top, x, y) : FloorZ(s.floor, x, y);
					if (s.mover == MV_LIFT && lv < 2) z = lv ? std::max(s.openZ, s.restZ) : std::min(s.openZ, s.restZ);
					int sx = 0, sy = 0;
					Squeeze(n, x, y, z, own, sx, sy);
					look(sx, sy); look(sx, 0); look(0, sy);
					if (own != mid)							// not under the middle: just inside of the lines it begins at
					{
						int lines = 0;
						for (int li : n.lines)
						{
							const Line &l = w->lines[li];
							const GridLine &g = gl[li];
							if (l.front == l.back || (l.front != own && l.back != own) || g.Dist(x, y) >= CELL / 2) continue;
							const V2 q = g.Nearest(x, y);
							const double len = std::sqrt(g.dx * g.dx + g.dy * g.dy), in = l.front == own ? 4 : -4;
							const int qx = int(std::floor(q.x + g.dy / len * in - x + 0.5)), qy = int(std::floor(q.y - g.dx / len * in - y + 0.5));
							look(qx, qy);
							if (std::fabs(g.dx) > std::fabs(g.dy)) look(sx, qy); else look(qx, sy);
							if (++lines == 3) break;
						}
					}
					if (score == 0) { look(10, 0); look(0, 10); look(-10, 0); look(0, -10); }
				}
				if (score == 0) continue;
				// within a step of one that is here already it is the same place (stairs finer than a square)
				bool twice = false;
				for (size_t k = before; k < out.size(); k++) if (std::fabs(out[k].c.z - best.c.z) <= STEP) twice = true;
				if (twice) continue;
				if (!n.lines.empty() && !Inside(x + bx, y + by)) continue;
				best.c.gx = int16_t(gx); best.c.gy = int16_t(gy);
				best.c.ox = int8_t(bx); best.c.oy = int8_t(by);
				out.push_back(best);
			}
		}
	}

	void BuildChunk(Chunk &c) const
	{
		c.buf.clear(); c.touch.clear();
		static thread_local Near all, n;
		const double big = CELL * CHUNK, wide = NEAR_R + CELL;
		const double x0 = ox + c.cx * big, y0 = oy + c.cy * big;
		GatherOnce(x0 - wide, y0 - wide, x0 + big + wide, y0 + big + wide, all);
		for (int li : all.lines) { c.touch.push_back(w->lines[li].front); c.touch.push_back(w->lines[li].back); }
		if (c.sector >= 0) c.touch.push_back(c.sector);
		for (int j = 0; j < CHUNK; j++)
		{
			int run = c.lines ? -2 : c.sector;				// as in ListStep: squares with no line near are like the one before
			for (int i = 0; i < CHUNK; i++)
			{
				const int gx = gx0 + c.cx * CHUNK + i, gy = gy0 + c.cy * CHUNK + j;
				const double x = MidX(gx), y = MidX(gy), reach = NEAR_R + CELL / 2;
				n.lines.clear(); n.props.clear();
				for (int li : all.lines) if (gl[li].Dist(x, y) < reach) n.lines.push_back(li);
				for (const Prop &p : all.props) if (std::max(std::fabs(p.x - x), std::fabs(p.y - y)) - p.r < reach) n.props.push_back(p);
				int mid;
				if (!n.lines.empty()) { mid = w->SectorAt(x, y); if (c.lines) run = -2; }
				else
				{
					if (run == -2) run = Inside(x, y) ? w->SectorAt(x, y) : NONE;
					mid = run;
					if (mid < 0) continue;
				}
				if (Sec(mid)) c.touch.push_back(mid);
				BuildSquare(gx, gy, n, mid, c.buf);
			}
		}
		std::sort(c.touch.begin(), c.touch.end());
		c.touch.erase(std::unique(c.touch.begin(), c.touch.end()), c.touch.end());
	}

	// ------------------------------------------------------------------ a chunk's cells take their places
	int NewSlot()
	{
		if (!freeCells.empty())
		{
			std::pop_heap(freeCells.begin(), freeCells.end(), std::greater<int>());
			const int c = freeCells.back();
			freeCells.pop_back();
			return c;
		}
		m->cells.emplace_back(); side.emplace_back(); m->cover.emplace_back(); m->farFirst.push_back(NONE);
		return int(m->cells.size()) - 1;
	}

	void Put(int c, const NewCell &n)
	{
		m->cells[c] = n.c;
		Side &s = side[c];
		s = Side();
		s.door = n.door; s.clear = n.clear; s.level = n.level;
	}

	void Thread(Chunk &c)									// its squares find its cells
	{
		c.first.clear();
		if (c.ids.empty()) return;
		c.first.assign(CHUNK * CHUNK, NONE);
		for (size_t i = c.ids.size(); i-- > 0; )
		{
			const int id = c.ids[i];
			int &f = c.first[Square(m->cells[id].gx, m->cells[id].gy)];
			side[id].next = f; f = id;
		}
	}

	// A sector on its way somewhere was measured half way: whatever it says next is news.
	void Unsure(const Chunk &c)
	{
		// The lines of a sector do not always go round it (one with a side missing, one made of a single line), but a chunk knows whom it asked.
		const double big = CELL * CHUNK, x0 = ox + c.cx * big, y0 = oy + c.cy * big;
		for (int s : c.touch) if (Sec(s))
		{
			Snap &p = snaps[s];
			p.minx = std::min(p.minx, x0 + big / 2); p.maxx = std::max(p.maxx, x0 + big / 2);
			p.miny = std::min(p.miny, y0 + big / 2); p.maxy = std::max(p.maxy, y0 + big / 2);
		}
		for (int s : c.touch) if (Sec(s) && w->sectors[s].moving) snaps[s].sure = false;
	}

	void Join(Chunk &c)
	{
		c.ids.clear();
		for (const NewCell &n : c.buf) { const int id = NewSlot(); Put(id, n); c.ids.push_back(id); }
		std::vector<NewCell>().swap(c.buf);
		Thread(c);
		Unsure(c);
		c.built = true;
	}

	// ------------------------------------------------------------------ links
	struct Swept { bool ok = false, fell = false, rose = false; int door = NONE; double head = FAR_OFF; };

	Swept Sweep(const Near &n, int a, int b, double step) const
	{
		Swept r;
		const V3 p = m->At(a), q = m->At(b);
		const double dx = q.x - p.x, dy = q.y - p.y, len = std::sqrt(dx * dx + dy * dy);
		double z = p.z, head = p.z + m->cells[a].head * 8.0, lo = 0, hi = 0;
		Trail trail;
		trail.Add(0, z);
		int sec = m->cells[a].sector;
		V2 was = { p.x, p.y };
		const bool through = Go(n, was, dx, dy, BODY_R, sec, [&](double t0, double t1, const Near &hit)
		{
			const double t = (t0 + t1) / 2;
			const V2 at = { p.x + dx * t, p.y + dy * t };
			Foot f;
			trail.Reach(t0 * len, lo, hi);
			if (!Probe(hit, at.x, at.y, lo, BODY_R, BODY_H, step, false, sec, f)) return false;
			const double room = f.hi - std::max(z, f.lo);
			if (room < BODY_H - EPS) return false;
			if (f.lo - lo > STEP + EPS) { if (head - f.lo < BODY_H - EPS) return false; r.rose = true; }
			if (hi - f.lo > STEP + EPS) r.fell = true;
			if (Teleports(hit, was, at, BODY_R)) return false;
			if (f.door >= 0) r.door = f.door;
			r.head = std::min(r.head, room);
			trail.Add(t1 * len, f.lo);
			z = f.lo; head = f.hi; sec = f.touched ? NONE : f.sector; was = at;
			return true;
		});
		if (!through) return r;
		// over a rail and down again is no step: what it costs could not be told from the two heights
		r.ok = std::fabs(z - m->cells[b].z) <= 1 && !(r.rose && r.fell);
		return r;
	}

	bool Before(const Cell &p, const Cell &q) const { return p.gy != q.gy ? p.gy < q.gy : p.gx < q.gx; }
	bool SameChunk(const Cell &p, const Cell &q) const { return (p.gx - gx0) / CHUNK == (q.gx - gx0) / CHUNK && (p.gy - gy0) / CHUNK == (q.gy - gy0) / CHUNK; }

	// Nearer than half of this to anything, a corner between two cells may be nearer still.
	bool Roomy(int a, int b, double apart) const { return side[a].clear + side[b].clear - apart >= WIDE_KNOWN * 2; }

	struct Least { int wall = 0, mons = 0, door = 0; };
	Least Widest(const Near &n, int a, int b, int cap) const
	{
		const V3 p = m->At(a), q = m->At(b);
		return WidestAt(n, p, q, std::max(p.z, q.z), std::min({ int(m->cells[a].room), int(m->cells[b].room), cap }), cap, cap <= WIDE_KNOWN && Roomy(a, b, std::max(std::fabs(q.x - p.x), std::fabs(q.y - p.y))));
	}
	Least WidestAt(const Near &n, const V3 &p, const V3 &q, double z, int wall, int cap, bool roomy) const
	{
		Least o; o.wall = wall; o.mons = o.door = cap;
		if (roomy) return o;
		const double x = (p.x + q.x) / 2, y = (p.y + q.y) / 2, vx = q.x - p.x, vy = q.y - p.y, half = std::max(std::fabs(vx), std::fabs(vy)) / 2;
		for (int li : n.lines)
		{
			const GridLine &g = gl[li];
			const double near1 = g.Dist(x, y) - half;			// it comes no nearer than this
			if (near1 >= std::max({ o.wall, o.mons, o.door })) continue;
			const Line &l = w->lines[li];
			const Sector *f = Sec(l.front), *k = Sec(l.back);
			int *mine[3]; int count = 0;
			if (o.wall > near1 && Bars(li, x, y, z)) mine[count++] = &o.wall;
			if (o.mons > near1 && (l.flags & LF_MONSTERS)) mine[count++] = &o.mons;
			if (o.door > near1 && ((f && f->mover == MV_DOOR) || (k && k->mover == MV_DOOR))) mine[count++] = &o.door;
			if (count == 0) continue;
			int lo = std::max(0, int(std::floor(near1))), hi = 0;
			for (int i = 0; i < count; i++) hi = std::max(hi, *mine[i]);
			double t0, t1;
			if (!g.Touch(p.x, p.y, vx, vy, hi - EPS, t0, t1)) continue;
			while (hi - lo > 1) { const int r = (lo + hi) / 2; if (g.Touch(p.x, p.y, vx, vy, r - EPS, t0, t1)) hi = r; else lo = r; }
			for (int i = 0; i < count; i++) *mine[i] = std::min(*mine[i], lo);
		}
		for (const Prop &e : n.props)
		{
			const int d = int(std::floor(std::max(0.0, std::max(std::fabs(e.x - x), std::fabs(e.y - y)) - e.r - half) + EPS));	// a little less than there is
			if (d < o.wall && Bars(e, z)) o.wall = d;
		}
		o.wall = std::max(o.wall, int(BODY_R));				// it has been walked at that width
		return o;
	}
	// ...for one too wide for what was found out beforehand
	Least WidestNow(int a, int b) const
	{
		static thread_local Near n;
		const V3 u = m->At(a), v = m->At(b);
		const double r = NEAR_R;
		Gather(std::min(u.x, v.x) - r, std::min(u.y, v.y) - r, std::max(u.x, v.x) + r, std::max(u.y, v.y) + r, n);
		return Widest(n, a, b, NEAR_R);
	}

	// A lift goes past everything between its two heights: is its shaft as wide as he is, at this point of it?
	bool Shaft(const V3 &at, double low, double r) const
	{
		static thread_local Near n;
		Gather(at.x - r, at.y - r, at.x + r, at.y + r, n);
		Foot f;
		return Probe(n, at.x, at.y, low, r, BODY_H, STEP, false, NONE, f);
	}

	// low, high: a lift's two stands. They may not be at the same point: then he has a few steps to go on it, at either end.
	bool Rides(int low, int high, const Body &b) const
	{
		const V3 u = m->At(low), v = m->At(high);
		if (!Shaft({ v.x, v.y, u.z }, u.z, b.radius) || !Shaft({ u.x, u.y, v.z }, v.z, b.radius)) return false;
		return (u.x == v.x && u.y == v.y) || (m->Straight({ u.x, u.y, v.z }, v, b, false) && m->Straight({ v.x, v.y, u.z }, u, b, false));
	}

	// May this body go through this door, now?
	bool DoorOpens(int s, const Body &b, const V3 &at) const
	{
		if (!Sec(s)) return true;
		const Sector &t = w->sectors[s];
		if (t.mover != MV_DOOR) return true;				// it has opened for good; the floor will hear of it
		if (CeilZ(t.ceil, at.x, at.y) - FloorZ(t.floor, at.x, at.y) >= b.height) return true;	// it stands open
		return b.doors && t.moverLine >= 0 && (b.once || !t.once) && HasKey(b, t.lock);	// no line: it worked once, and is shut for good
	}
	// Every door a box of half width r touches on its way from a to b. f says false to stop.
	template<class F> void DoorsBeside(int a, int b, double r, F &&f) const
	{
		static thread_local Near n;
		const V3 u = m->At(a), v = m->At(b);
		GatherOnce(std::min(u.x, v.x) - r, std::min(u.y, v.y) - r, std::max(u.x, v.x) + r, std::max(u.y, v.y) + r, n);
		double t0, t1;
		for (int li : n.lines) for (int s : { w->lines[li].front, w->lines[li].back })
			if (Sec(s) && Sec(s)->mover == MV_DOOR && gl[li].Touch(u.x, u.y, v.x - u.x, v.y - u.y, r - EPS, t0, t1) && !f(s)) return;
	}

	// inOrder: the cells of this chunk are done one after the other on this core, so those before this one have their links.
	// Many cores do this at once, and each reads its neighbours: so it writes nothing they look at. The EDGE flag waits in Side.
	void LinkCell(int a, const Near &n, bool inOrder)
	{
		Cell &c = m->cells[a];
		const V3 p = m->At(a);
		uint8_t tall[8] = {}; Least least[8]; bool edge = false;
		for (int k = 0; k < 8; k++)
		{
			int link = NONE; uint8_t kind = LK_NONE;
			double bestdz = 0;
			for (int b = FirstIn(c.gx + DX[k], c.gy + DY[k]); b >= 0; b = side[b].next)
			{
				const Cell &d = m->cells[b];
				const double dz = double(d.z) - c.z;
				const V3 q = m->At(b);
				Swept s;
				const double apart = std::max(std::fabs(q.x - p.x), std::fabs(q.y - p.y));
				if (d.sector == c.sector && side[b].level == side[a].level && !((d.flags | c.flags) & CF_DOOR)
					&& apart + BODY_R <= side[a].clear) { s.ok = true; s.head = std::min(c.head, d.head) * 8; }	// nothing at all between: most of a level is this
				else
				{
					// Between two on the level a walk is a walk both ways. It is always measured from the one whose square comes first, so that
					// both say the same, and that one has often said it already.
					if (d.z == c.z && Before(d, c))
					{
						if (!inOrder || !SameChunk(c, d)) s = Sweep(n, b, a, STEP);
						else if (d.link[k ^ 4] == a && d.kind[k ^ 4] == LK_WALK) { s.ok = true; s.head = side[b].tall[k ^ 4] * 8; }
					}
					// ...but a teleporter takes one who comes from its front, and not one who comes back
					if (s.ok && Teleports(n, { p.x, p.y }, { q.x, q.y }, BODY_R)) s.ok = false;
					if (!s.ok || s.fell || s.rose) s = Sweep(n, a, b, STEP);
					// corners are for walking only: whoever drops or climbs does it straight over the edge
					if (!s.ok && (k & 1) == 0 && dz > STEP && dz <= CLIMB) s = Sweep(n, a, b, CLIMB);
				}
				if (!s.ok || ((k & 1) && (s.fell || s.rose))) continue;
				const uint8_t kd = s.rose ? LK_CLIMB : s.fell ? LK_DROP : s.door >= 0 ? LK_DOOR : LK_WALK;
				// of two storeys: the one he can walk to, else the nearer in height
				const bool easy = kd == LK_WALK || kd == LK_DOOR, had = kind == LK_WALK || kind == LK_DOOR;
				if (link >= 0 && (easy != had ? had : std::fabs(dz) >= bestdz)) continue;
				link = b; kind = kd; bestdz = std::fabs(dz);
				tall[k] = uint8_t(std::clamp(int(std::floor((s.head + EPS) / 8)), 0, 255));
			}
			if (link >= 0) least[k] = Widest(n, a, link, WIDE_KNOWN);
			c.link[k] = link; c.kind[k] = kind;
			if (kind != LK_WALK && kind != LK_DOOR) edge = true;
		}
		side[a].edge = edge;
		for (int k = 0; k < 8; k++) { side[a].wide[k] = uint8_t(least[k].wall); side[a].mons[k] = uint8_t(least[k].mons); side[a].shut[k] = uint8_t(least[k].door); side[a].tall[k] = tall[k]; }
	}

	void SetEdge(int a) { Cell &c = m->cells[a]; c.flags = uint8_t(side[a].edge ? c.flags | CF_EDGE : c.flags & ~CF_EDGE); }

	// Nothing further off than this has a say: a neighbour's point is at most 63 away, and the widest body measured there (WIDE_KNOWN) reaches 48 more.
	static constexpr double LINK_R = 112;

	void LinkOne(int a)
	{
		static thread_local Near n;
		const V3 p = m->At(a);
		n.lines.clear(); n.props.clear();
		if (!AllPlain(a)) GatherOnce(p.x - LINK_R, p.y - LINK_R, p.x + LINK_R, p.y + LINK_R, n);
		LinkCell(a, n, false);
	}

	// Can every neighbour be told without looking at a line?
	bool AllPlain(int a) const
	{
		const Cell &c = m->cells[a];
		const V3 p = m->At(a);
		if (c.flags & CF_DOOR) return false;
		for (int k = 0; k < 8; k++) for (int b = FirstIn(c.gx + DX[k], c.gy + DY[k]); b >= 0; b = side[b].next)
		{
			const V3 q = m->At(b);
			const double apart = std::max(std::fabs(q.x - p.x), std::fabs(q.y - p.y));
			if (m->cells[b].sector != c.sector || side[b].level != side[a].level || (m->cells[b].flags & CF_DOOR)
				|| apart + BODY_R > side[a].clear || !Roomy(a, b, apart)) return false;
		}
		return true;
	}

	void LinkChunk(const Chunk &c)
	{
		if (c.ids.empty()) return;
		static thread_local Near all, n;
		const double big = CELL * CHUNK, x0 = ox + c.cx * big, y0 = oy + c.cy * big;
		GatherOnce(x0 - LINK_R, y0 - LINK_R, x0 + big + LINK_R, y0 + big + LINK_R, all);
		for (int a : c.ids)
		{
			n.lines.clear(); n.props.clear();
			if (!AllPlain(a))
			{
				const V3 p = m->At(a);
				for (int li : all.lines) if (gl[li].Dist(p.x, p.y) < LINK_R) n.lines.push_back(li);
				for (const Prop &q : all.props) if (std::max(std::fabs(q.x - p.x), std::fabs(q.y - p.y)) - q.r < LINK_R) n.props.push_back(q);
			}
			LinkCell(a, n, true);
		}
	}

	// ------------------------------------------------------------------ what is no step to the next square
	bool WalkNearby(int a, int b) const						// is b a short walk from a anyway?
	{
		constexpr int R = 14, W = R * 2 + 1, MOST = 500;
		int seen[W * W][2];
		for (auto &s : seen) s[0] = s[1] = NONE;
		int queue[MOST], head = 0, tail = 0;
		const int gx = m->cells[a].gx, gy = m->cells[a].gy;
		queue[tail++] = a; seen[R + R * W][0] = a;
		while (head < tail)
		{
			const Cell &c = m->cells[queue[head++]];
			for (int k = 0; k < 8; k++)
			{
				const int d = c.link[k];
				if (d < 0 || (c.kind[k] != LK_WALK && c.kind[k] != LK_DOOR)) continue;
				if (d == b) return true;
				const int x = m->cells[d].gx - gx + R, y = m->cells[d].gy - gy + R;
				if (x < 0 || y < 0 || x >= W || y >= W || tail >= MOST) continue;
				int *s = seen[x + y * W];
				if (s[0] == d || s[1] == d) continue;
				if (s[0] < 0) s[0] = d; else if (s[1] < 0) s[1] = d; else continue;
				queue[tail++] = d;
			}
		}
		return false;
	}

	// He flies at the height he took off from. How wide is what he flies over? Under 0: something is in the way.
	// deep: the floor counts as gap when it is lower than this. Floor no lower than where he lands is no gap but the way down to it.
	// got: how far he came. low: the lowest floor he came over.
	double Flight(const Near &n, const V3 &p, const V2 &q, int sec, double deep, double &got, double &low) const
	{
		const double dx = q.x - p.x, dy = q.y - p.y, len = std::sqrt(dx * dx + dy * dy);
		double gap = 0, first = -1;							// gap: how far he has nothing under him. A gap is his own width wider than that
		V2 was = { p.x, p.y };
		got = 0; low = p.z;
		const bool through = Go(n, was, dx, dy, BODY_R, sec, [&](double t0, double t1, const Near &hit)
		{
			const double t = (t0 + t1) / 2;
			const V2 at = { p.x + dx * t, p.y + dy * t };
			Foot f;
			if (!Probe(hit, at.x, at.y, p.z, BODY_R, BODY_H, STEP, false, sec, f)) return false;
			if (f.hi - std::max(p.z, f.lo) < BODY_H + 8 || f.door >= 0 || Teleports(hit, was, at, BODY_R)) return false;	// 8: he leaves the ground
			if (f.lo < deep) gap += len * (t1 - t0);
			if (first < 0 && p.z - f.lo > STEP) first = len * t0;
			low = std::min(low, f.lo);
			if (first < 0 && len * t1 > 56) return false;	// he is not at the brink: another cell is
			if (gap + 2 * BODY_R > GAP) return false;
			got = len * t1; sec = f.touched ? NONE : f.sector; was = at;
			return true;
		});
		return !through ? -1 : gap > 0 ? gap + 2 * BODY_R : 0;
	}

	void Jumps(Chunk &c) const
	{
		static thread_local Near n;
		for (int slant = 0; slant < 2; slant++) for (int a : c.ids)		// straight ones first, everywhere: a slanting one only where there is none
		{
			const Cell &ca = m->cells[a];
			if (!(ca.flags & CF_EDGE) || (ca.flags & CF_DOOR)) continue;
			const V3 p = m->At(a);
			for (int k = slant; k < 8; k += 2)
			{
				if (ca.kind[k] != LK_NONE && ca.kind[k] != LK_DROP) continue;
				const double unit = (k & 1) ? 1.41421356237309505 : 1.0;
				const int most = int((GAP + 56) / (CELL * unit));
				const V2 end = { p.x + DX[k] * most * CELL, p.y + DY[k] * most * CELL };
				GatherOnce(std::min(p.x, end.x) - 48, std::min(p.y, end.y) - 48, std::max(p.x, end.x) + 48, std::max(p.y, end.y) + 48, n);	// (where he lands may be 31 beside that line, and he is 16 wide)
				double got = 0, low = 0;
				Flight(n, p, end, ca.sector, -FAR_OFF, got, low);	// how far can he fly this way at all, and over what
				if (low >= p.z - STEP) continue;
				bool done = false;
				for (int s = 2; s <= most && !done && s * CELL * unit <= got + CELL; s++)
				{
					for (int b = FirstIn(ca.gx + DX[k] * s, ca.gy + DY[k] * s); b >= 0; b = side[b].next)
					{
						const Cell &cb = m->cells[b];
						if (cb.z > ca.z + STEP || cb.z < ca.z - 128 || cb.z <= low + STEP || (cb.flags & CF_DOOR)) continue;
						const V3 q = m->At(b);
						bool have = false;					// one jump at a place is enough
						for (const Far1 &f : c.farBuf)
						{
							if (f.kind != LK_JUMP) continue;
							const V3 u = m->At(f.from), v = m->At(f.to);
							if (std::max(std::fabs(u.x - p.x), std::fabs(u.y - p.y)) <= 80 && std::max(std::fabs(v.x - q.x), std::fabs(v.y - q.y)) <= 112) { have = true; break; }
						}
						if (have) { done = true; break; }
						double got2 = 0, low2 = 0;
						const double gap = Flight(n, p, { q.x, q.y }, ca.sector, std::min(p.z, q.z) - STEP, got2, low2);
						if (gap <= 0) continue;
						Foot land;							// does he come down on this storey, or on a bridge over it?
						if (!Probe(n, q.x, q.y, p.z, BODY_R, BODY_H, STEP, false, NONE, land) || std::fabs(land.lo - cb.z) > 1) continue;
						done = true;						// whatever is behind it is reached from there
						if (WalkNearby(a, b)) break;
						Far1 f; f.from = a; f.to = b; f.kind = LK_JUMP; f.width = float(gap);
						c.farBuf.push_back(f);
						break;
					}
				}
			}
		}
	}

	void Fars(Chunk &c) const
	{
		c.farBuf.clear();
		auto add = [&](int from, int to, uint8_t kind, int line)
		{
			for (const Far1 &f : c.farBuf) if (f.from == from && f.to == to && f.kind == kind) return;
			Far1 f; f.from = from; f.to = to; f.kind = kind; f.line = line;
			c.farBuf.push_back(f);
		};
		for (int a : c.ids)
		{
			const Cell &ca = m->cells[a];
			if (!(ca.flags & CF_HIGH)) continue;
			int low = NONE;
			for (int k = -1; k < 8 && low < 0; k++)			// under it, or beside that
				for (int b = FirstIn(ca.gx + (k < 0 ? 0 : DX[k]), ca.gy + (k < 0 ? 0 : DY[k])); b >= 0 && low < 0; b = side[b].next)
					if (m->cells[b].sector == ca.sector && (m->cells[b].flags & (CF_LIFT | CF_HIGH)) == CF_LIFT
						&& Rides(b, a, Body())) low = b;
			if (low < 0) continue;
			const int line = w->sectors[ca.sector].moverLine;
			add(low, a, LK_LIFT, line); add(a, low, LK_LIFT, line);
		}
		for (int li : c.tele)
		{
			const GridLine &g = gl[li];
			const int to = m->CellAt(w->lines[li].teleTo, 128);
			if (to < 0) continue;
			const double len = std::sqrt(g.dx * g.dx + g.dy * g.dy);
			const int n = std::clamp(int(len / 96), 1, 4);
			for (int i = 0; i < n; i++)
			{
				const double t = (i + 0.5) / n, x = g.x1 + g.dx * t + g.dy / len * 20, y = g.y1 + g.dy * t - g.dx / len * 20;
				const int s = w->SectorAt(x, y);
				if (!Sec(s)) continue;
				const int from = m->CellAt({ x, y, FloorZ(w->sectors[s].floor, x, y) }, 64);
				if (from < 0) continue;
				const V3 p = m->At(from);
				if (g.Side(p.x, p.y) >= 0) add(from, to, LK_TELE, li);	// on it is in front of it
			}
		}
		Jumps(c);
	}

	// Far links are few: laid out anew whenever any of them changes. gone: sorted cells that are no more; again: chunks whose own are replaced.
	void KeepFars(const std::vector<int> &gone, const std::vector<int> &again)
	{
		std::vector<Far1> &all = m->fars;
		for (const Far1 &f : all) m->farFirst[f.from] = NONE;
		size_t keep = 0;
		for (size_t i = 0; i < all.size(); i++)
		{
			const Far1 f = all[i];
			const int k = farOwner[i];
			if (std::binary_search(again.begin(), again.end(), k)) continue;
			if (std::binary_search(gone.begin(), gone.end(), f.from) || std::binary_search(gone.begin(), gone.end(), f.to)) { AskFars(k); continue; }
			farOwner[keep] = k; all[keep++] = f;
		}
		all.resize(keep); farOwner.resize(keep);
		for (int k : again)
		{
			all.insert(all.end(), chunks[k].farBuf.begin(), chunks[k].farBuf.end());
			farOwner.resize(all.size(), k);
			std::vector<Far1>().swap(chunks[k].farBuf);
		}
		m->farNext.assign(all.size(), NONE);
		for (size_t i = all.size(); i-- > 0; ) { m->farNext[i] = m->farFirst[all[i].from]; m->farFirst[all[i].from] = int(i); }
	}

	void AskFars(int k)
	{
		if (k < 0 || chunks[k].farDirty) return;
		chunks[k].farDirty = true; farDirty.push_back(k);
	}
	void AskChunk(int k)
	{
		if (k < 0 || chunks[k].dirty || !chunks[k].built) return;			// not built yet: it will be, from what is true then
		chunks[k].dirty = true; dirty.push_back(k);
	}

	// ------------------------------------------------------------------ the map has changed
	static std::vector<int> Take(std::vector<int> &q, int most)
	{
		const size_t n = std::min(q.size(), size_t(most));
		std::vector<int> t(q.begin(), q.begin() + n);
		q.erase(q.begin(), q.begin() + n);
		std::sort(t.begin(), t.end());
		return t;
	}

	void RebuildStep()
	{
		const std::vector<int> batch = Take(dirty, PIECES_REBUILD);
		if (batch.empty()) return;
		for (int k : batch) TelesOf(k);
		Par(batch.size(), 1, [&](uint32_t i) { BuildChunk(chunks[batch[i]]); });
		m->costs.chunks += int(batch.size());

		// Who is still there keeps his number. Who is not is taken out first, so that nothing leads to him when his slot is given away.
		std::vector<std::vector<int>> took(batch.size());
		std::vector<int> gone;
		for (size_t i = 0; i < batch.size(); i++)
		{
			Chunk &c = chunks[batch[i]];
			c.dirty = false;
			took[i].assign(c.buf.size(), NONE);
			std::vector<int> old = c.ids;
			std::sort(old.begin(), old.end());
			std::vector<uint8_t> used(old.size(), 0);
			for (size_t j = 0; j < c.buf.size(); j++)
			{
				const Cell &n = c.buf[j].c;
				if (c.first.empty()) break;
				int best = NONE; double bd = STEP;
				for (int b = c.first[Square(n.gx, n.gy)]; b >= 0; b = side[b].next)
				{
					const double d = std::fabs(double(m->cells[b].z) - n.z);
					const size_t at = std::lower_bound(old.begin(), old.end(), b) - old.begin();
					if (!used[at] && (d < bd || (d == bd && best < 0))) { bd = d; best = b; }
				}
				if (best < 0) continue;
				used[std::lower_bound(old.begin(), old.end(), best) - old.begin()] = 1;
				took[i][j] = best;
			}
			for (size_t j = 0; j < old.size(); j++) if (!used[j]) gone.push_back(old[j]);
		}
		std::sort(gone.begin(), gone.end());
		bool changed = !gone.empty(), shape = !gone.empty();
		if (!gone.empty()) KeepFars(gone, {});
		for (int c : gone)
		{
			m->cells[c] = Cell(); m->cells[c].gx = INT16_MIN;
			side[c] = Side(); m->cover[c] = Cover();
			freeCells.push_back(c); std::push_heap(freeCells.begin(), freeCells.end(), std::greater<int>());
		}
		for (size_t i = 0; i < batch.size(); i++)
		{
			Chunk &c = chunks[batch[i]];
			c.ids.clear();
			for (size_t j = 0; j < c.buf.size(); j++)
			{
				int id = took[i][j];
				if (id < 0) { id = NewSlot(); Put(id, c.buf[j]); changed = shape = true; }
				else
				{
					const Cell was = m->cells[id];
					const Side old = side[id];
					Put(id, c.buf[j]);
					std::copy(old.wide, old.wide + 8, side[id].wide); std::copy(old.mons, old.mons + 8, side[id].mons);
					std::copy(old.shut, old.shut + 8, side[id].shut); std::copy(old.tall, old.tall + 8, side[id].tall);
					Cell &n = m->cells[id];
					n.area = was.area;
					std::copy(was.link, was.link + 8, n.link); std::copy(was.kind, was.kind + 8, n.kind);
					n.flags |= was.flags & CF_EDGE;
					if (n.z != was.z || n.ox != was.ox || n.oy != was.oy || n.room != was.room || n.head != was.head || n.flags != was.flags || n.sector != was.sector) changed = true;
					if ((n.flags ^ was.flags) & (CF_DOOR | CF_LIFT | CF_HIGH)) shape = true;
					if (n.z != was.z || n.ox != was.ox || n.oy != was.oy || n.room != was.room) shape = true;	// where gates and middles are, and how wide
				}
				c.ids.push_back(id);
			}
			std::vector<NewCell>().swap(c.buf);
			Thread(c);
			Unsure(c);
		}

		// Steps: theirs, and those of the squares just outside that lead in.
		std::vector<int> again, rim;
		for (int k : batch)
		{
			const Chunk &c = chunks[k];
			again.insert(again.end(), c.ids.begin(), c.ids.end());
			const int x0 = gx0 + c.cx * CHUNK - 1, y0 = gy0 + c.cy * CHUNK - 1, x1 = x0 + CHUNK + 1, y1 = y0 + CHUNK + 1;
			for (int y = y0; y <= y1; y++) for (int x = x0; x <= x1; x += (y == y0 || y == y1) ? 1 : CHUNK + 1)
				if (!std::binary_search(batch.begin(), batch.end(), ChunkOf(x, y))) for (int b = FirstIn(x, y); b >= 0; b = side[b].next) rim.push_back(b);
			for (int dy = -1; dy <= 1; dy++) for (int dx = -1; dx <= 1; dx++) AskFars(ChunkOf(x0 + 1 + dx * CHUNK, y0 + 1 + dy * CHUNK));
		}
		for (const auto &t : teles)							// a teleporter that led nowhere may lead here now
		{
			const V3 &to = w->lines[t.first].teleTo;
			if (!(std::fabs(to.x) < WORLD_MOST && std::fabs(to.y) < WORLD_MOST)) continue;
			for (int k = 0; k < 9; k++)						// CellAt looks 128 about the place
			{
				const int c = ChunkOf(FloorDiv(to.x, CELL) + (k % 3 - 1) * 4, FloorDiv(to.y, CELL) + (k / 3 - 1) * 4);
				if (c >= 0 && std::binary_search(batch.begin(), batch.end(), c)) { AskFars(t.second); break; }
			}
		}
		std::sort(rim.begin(), rim.end());
		rim.erase(std::unique(rim.begin(), rim.end()), rim.end());
		again.insert(again.end(), rim.begin(), rim.end());
		std::sort(again.begin(), again.end());
		std::vector<Cell> was(again.size()); std::vector<Side> had(again.size());
		for (size_t i = 0; i < again.size(); i++) { was[i] = m->cells[again[i]]; had[i] = side[again[i]]; }
		Par(batch.size(), 1, [&](uint32_t i) { LinkChunk(chunks[batch[i]]); });
		Par(rim.size(), 32, [&](uint32_t i) { LinkOne(rim[i]); });
		for (int c : again) SetEdge(c);
		Par(again.size(), 32, [&](uint32_t i) { m->SpotBuild(again[i]); });
		m->costs.links += int(again.size()) * 8;
		for (size_t i = 0; i < again.size(); i++)
		{
			Cell &n = m->cells[again[i]];
			if (std::memcmp(was[i].kind, n.kind, sizeof(n.kind))) changed = shape = true;
			if (std::memcmp(was[i].link, n.link, sizeof(n.link))) changed = shape = true;
			const Side &o = side[again[i]];
			if (std::memcmp(had[i].wide, o.wide, sizeof(o.wide)) || std::memcmp(had[i].tall, o.tall, sizeof(o.tall))
				|| std::memcmp(had[i].mons, o.mons, sizeof(o.mons)) || std::memcmp(had[i].shut, o.shut, sizeof(o.shut))) changed = true;
			// new ground belongs to what it lies beside until the areas are done again
			if (n.area < 0 && !(n.flags & CF_DOOR))
				for (int k = 0; k < 8 && n.area < 0; k++) if (n.kind[k] == LK_WALK) n.area = m->cells[n.link[k]].area;
		}
		if (changed) m->version++;
		if (shape) areasDirty = true;
	}

	void FarStep()
	{
		if (!dirty.empty()) return;							// first the ground they start from
		const std::vector<int> batch = Take(farDirty, PIECES_REBUILD);
		if (batch.empty()) return;
		for (int k : batch) chunks[k].farDirty = false;
		Par(batch.size(), 1, [&](uint32_t i) { Fars(chunks[batch[i]]); });
		// the same as they were? Then nobody need hear of it
		std::vector<std::vector<Far1>> was(batch.size());
		for (size_t i = 0; i < m->fars.size(); i++)
		{
			const auto it = std::lower_bound(batch.begin(), batch.end(), farOwner[i]);
			if (it != batch.end() && *it == farOwner[i]) was[it - batch.begin()].push_back(m->fars[i]);
		}
		bool same = true;
		for (size_t i = 0; i < batch.size() && same; i++)
		{
			const std::vector<Far1> &p = was[i], &q = chunks[batch[i]].farBuf;
			same = p.size() == q.size();
			for (size_t j = 0; same && j < p.size(); j++)
				same = p[j].from == q[j].from && p[j].to == q[j].to && p[j].kind == q[j].kind && p[j].line == q[j].line && p[j].width == q[j].width;
		}
		if (same) { for (int k : batch) std::vector<Far1>().swap(chunks[k].farBuf); return; }
		KeepFars({}, batch);
		m->version++;
		areasDirty = true;
	}

	// ------------------------------------------------------------------ areas and gates
	// Each cell knows how far it is from the nearest wall or brink. Uphill in that is towards the middle of a room; where nothing is
	// further uphill is a middle, or the line down a corridor. All that climbs to the same middle is a region, and regions are put
	// together again unless the floor really narrows between them.
	bool Within(int c, int k) const							// a step inside a room
	{
		const Cell &p = m->cells[c];
		const int d = p.link[k];
		return p.kind[k] == LK_WALK && d >= 0 && d < fl.n && !((p.flags | m->cells[d].flags) & CF_DOOR);
	}

	void FloodStart()
	{
		fl.Clear();
		areasDirty = false;
		fl.n = int(m->cells.size());
		fl.stage = FL_ROOM;
	}

	void FloodNext(int next) { fl.stage = next; fl.cur = 0; fl.rounds = 0; }

	static void Pack(std::vector<Edge> &e)					// sorted, one of each pair
	{
		std::sort(e.begin(), e.end(), EdgeLess);
		size_t k = 0;
		for (size_t i = 0; i < e.size(); i++)
		{
			if (k && e[k - 1].a == e[i].a && e[k - 1].b == e[i].b) { e[k - 1].count += e[i].count; e[k - 1].saddle = std::max(e[k - 1].saddle, e[i].saddle); }
			else e[k++] = e[i];
		}
		e.resize(k);
	}

	void Unite(int a, int b)								// a and b are roots
	{
		if (b < a) std::swap(a, b);
		fl.root[b] = a;
		fl.peak[a] = std::max(fl.peak[a], fl.peak[b]); fl.size[a] += fl.size[b]; fl.tied[a] |= fl.tied[b];
	}

	bool OnePlace(const Edge &e, int a, int b) const
	{
		const int lo = std::min(fl.peak[a], fl.peak[b]), hi = std::max(fl.peak[a], fl.peak[b]);
		// about as wide as each other, and hardly narrower where they meet
		if (e.saddle * 4 >= lo * 3 && (hi <= lo + 1 || hi * 2 <= lo * 3)) return true;
		// or the smaller lies open to the other along its side, like the aisle of a hall: over 0.6 of the side of a square of its size
		const double small = std::min(fl.size[a], fl.size[b]), open = e.count;
		return open * open >= 0.36 * small;
	}

	bool MergeRound(bool specks)							// true: something was put together
	{
		std::vector<Edge> &e = fl.edges;
		size_t k = 0;
		for (Edge d : e)
		{
			d.a = Find(fl.root, d.a); d.b = Find(fl.root, d.b);
			if (d.a == d.b) continue;
			if (d.b < d.a) std::swap(d.a, d.b);
			e[k++] = d;
		}
		e.resize(k);
		Pack(e);
		bool any = false;
		if (specks)
		{
			std::vector<int> best(fl.root.size(), NONE);		// the edge each small one is most open to
			for (size_t i = 0; i < e.size(); i++) for (int r : { e[i].a, e[i].b })
				if (fl.size[r] < SPECK && (best[r] < 0 || e[i].count > e[best[r]].count)) best[r] = int(i);
			for (size_t r = 0; r < best.size(); r++) if (best[r] >= 0)
			{
				const int a = Find(fl.root, e[best[r]].a), b = Find(fl.root, e[best[r]].b);
				if (a == b || std::min(fl.size[a], fl.size[b]) >= SPECK) continue;
				Unite(a, b); any = true;
			}
			return any;
		}
		std::vector<int> order(e.size());
		for (size_t i = 0; i < order.size(); i++) order[i] = int(i);
		std::stable_sort(order.begin(), order.end(), [&](int p, int q) { return e[p].saddle > e[q].saddle; });
		for (int i : order)
		{
			const int a = Find(fl.root, e[i].a), b = Find(fl.root, e[i].b);
			if (a == b || !OnePlace(e[i], a, b)) continue;
			Unite(a, b); any = true;
		}
		return any;
	}

	void AddCross(int c, int d, int kind, int tag)
	{
		const int p = fl.label[c], q = fl.label[d];
		if (p < 0 || q < 0 || p == q) return;
		Cross x;
		x.kind = kind; x.tag = tag; x.fwd = p < q;
		x.a = std::min(p, q); x.b = std::max(p, q);
		x.ca = p < q ? c : d; x.cb = p < q ? d : c;
		fl.crossSlice.push_back(x);
	}

	int DoorBetween(int a, int b) const
	{
		if (side[a].door >= 0) return side[a].door;
		if (side[b].door >= 0) return side[b].door;
		Near n;												// thinner than anything one could stand in, which is rare
		const V3 p = m->At(a), q = m->At(b);
		Gather(std::min(p.x, q.x) - BODY_R, std::min(p.y, q.y) - BODY_R, std::max(p.x, q.x) + BODY_R, std::max(p.y, q.y) + BODY_R, n);
		return Sweep(n, a, b, CLIMB).door;
	}

	static double Yaw(double x, double y)
	{
		// to an eighth of a degree: the last digits of an arc tangent are not the same everywhere
		double a = std::floor(std::atan2(y, x) * (180 / 3.14159265358979323846) * 8 + 0.5) / 8;
		return a < 0 ? a + 360 : a;
	}

	// How much floor there is to either side of a cell: in a doorway of two squares both cells stand near the middle of it.
	double Half(int c) const { return std::min<double>(m->cells[c].room, CELL); }

	// The gate itself, from the places on either side that make it up.
	void AddGate(Gate g, const std::vector<std::pair<int, int>> &pairs)
	{
		double mx = 0, my = 0, vx = 0, vy = 0;
		for (const auto &p : pairs)
		{
			const V3 a = m->At(p.first), b = m->At(p.second);
			mx += a.x + b.x; my += a.y + b.y;
			const double dx = b.x - a.x, dy = b.y - a.y, len = std::sqrt(dx * dx + dy * dy);
			if (len > 1) { vx += dx / len; vy += dy / len; }
		}
		const double n = double(pairs.size());
		mx /= n * 2; my /= n * 2;
		size_t best = 0; double bd = 0, bx = 0, by = 0;
		for (size_t i = 0; i < pairs.size(); i++)
		{
			const V3 a = m->At(pairs[i].first), b = m->At(pairs[i].second);
			const double x = (a.x + b.x) / 2, y = (a.y + b.y) / 2, d = (x - mx) * (x - mx) + (y - my) * (y - my);
			// of two as near, by where they are and not by number, or a floor built again would have its gate elsewhere
			if (i == 0 || d < bd || (d == bd && (x != bx ? x < bx : y < by))) { bd = d; best = i; bx = x; by = y; }
		}
		g.cellA = pairs[best].first; g.cellB = pairs[best].second;
		const V3 a = m->At(g.cellA), b = m->At(g.cellB);
		g.at = { (a.x + b.x) / 2, (a.y + b.y) / 2, g.kind == LK_WALK || g.kind == LK_DOOR ? (a.z + b.z) / 2 : std::max(a.z, b.z) };
		if (vx * vx + vy * vy < 0.25 * n * n) { vx = b.x - a.x; vy = b.y - a.y; }	// all round a pit there is no one way
		const double len = std::sqrt(vx * vx + vy * vy);
		if (len > 1e-6) { vx /= len; vy /= len; g.yaw = Yaw(vx, vy); } else { vx = 1; vy = 0; }
		double wide[2];										// on this side and on that: it is as wide as the narrower
		for (int k = 0; k < 2; k++)
		{
			double lo = FAR_OFF, hi = -FAR_OFF;
			for (const auto &i : pairs)
			{
				const int c = k ? i.second : i.first;
				const V3 p = m->At(c);
				const double t = (p.x - a.x) * -vy + (p.y - a.y) * vx, r = Half(c);
				lo = std::min(lo, t - r); hi = std::max(hi, t + r);
			}
			wide[k] = hi - lo;
		}
		g.width = std::min(wide[0], wide[1]);
		fl.gates.push_back(g);
	}

	void GroupGates(size_t from, size_t to)					// one pair of areas, one kind: a gate for each unbroken run of it
	{
		struct Place { int gy, gx, i; };
		const int n = int(to - from);
		std::vector<Place> pl(n); std::vector<int> up(n);
		for (int i = 0; i < n; i++) up[i] = i;
		auto less = [](const Place &p, const Place &q) { return p.gy != q.gy ? p.gy < q.gy : p.gx != q.gx ? p.gx < q.gx : p.i < q.i; };
		const bool whole = fl.cross[from].kind == LK_LIFT;	// a lift is one, whatever its shape
		const int reach = fl.cross[from].kind == LK_JUMP ? 5 : 1;	// of jumps side by side only every third or so was kept
		if (whole) for (int i = 1; i < n; i++) up[i] = 0;
		// Unbroken on either side will do. Asking one side only, the answer would hang on which of the two areas has the lower number.
		for (int that = 0; that < 2 && !whole; that++)
		{
			for (int i = 0; i < n; i++) { const Cross &x = fl.cross[from + i]; const Cell &c = m->cells[that ? x.cb : x.ca]; pl[i] = { c.gy, c.gx, i }; }
			std::sort(pl.begin(), pl.end(), less);
			for (const Place &p : pl) for (int dy = 0; dy <= reach; dy++)		// the rows before have looked at this one
			{
				for (auto it = std::lower_bound(pl.begin(), pl.end(), Place{ p.gy + dy, p.gx - reach, -1 }, less); it != pl.end() && it->gy == p.gy + dy && it->gx <= p.gx + reach; ++it)
				{
					const int a = Find(up, p.i), b = Find(up, it->i);
					if (a != b) up[std::max(a, b)] = std::min(a, b);
				}
			}
		}
		std::vector<std::pair<int, int>> run;				// root, member: runs come out by their lowest member
		for (int i = 0; i < n; i++) run.push_back({ Find(up, i), i });
		std::sort(run.begin(), run.end());
		std::vector<std::pair<int, int>> pairs;
		for (int i = 0; i < n; )
		{
			const int r = run[i].first;
			Gate g;
			g.a = fl.cross[from].a; g.b = fl.cross[from].b; g.kind = uint8_t(fl.cross[from].kind);
			g.aToB = g.bToA = false;
			pairs.clear();
			for (; i < n && run[i].first == r; i++)
			{
				const Cross &x = fl.cross[from + run[i].second];
				if (x.fwd) g.aToB = true; else g.bToA = true;
				if (pairs.empty() || pairs.back() != std::make_pair(x.ca, x.cb)) pairs.push_back({ x.ca, x.cb });
			}
			if (g.kind == LK_LIFT) g.sector = fl.cross[from].tag;
			AddGate(g, pairs);
			Gate &made = fl.gates.back();
			if (g.kind == LK_DOOR) made.sector = DoorBetween(made.cellA, made.cellB);
		}
	}

	// A doorway is all the door cells that hang together, and leads between every two areas it touches.
	void DoorGates()
	{
		std::vector<uint8_t> seen(fl.doors.size(), 0);
		auto index = [&](int c) { const auto it = std::lower_bound(fl.doors.begin(), fl.doors.end(), c); return it != fl.doors.end() && *it == c ? int(it - fl.doors.begin()) : NONE; };
		struct Rim { int area, cell, from; bool in, out; };
		std::vector<int> group; std::vector<Rim> rim;
		for (size_t i = 0; i < fl.doors.size(); i++)
		{
			if (seen[i] || !Alive(fl.doors[i])) continue;
			group.assign(1, fl.doors[i]); seen[i] = 1; rim.clear();
			for (size_t g = 0; g < group.size(); g++)
			{
				const int c = group[g];
				const Cell &p = m->cells[c];
				for (int k = 0; k < 8; k++) for (int d = FirstIn(p.gx + DX[k], p.gy + DY[k]); d >= 0; d = side[d].next)
				{
					const bool out = p.link[k] == d, in = m->cells[d].link[k ^ 4] == c;
					if ((!in && !out) || d >= fl.n) continue;
					const int j = index(d);
					if (j >= 0) { if (!seen[j]) { seen[j] = 1; group.push_back(d); } }
					else if (fl.label[d] >= 0) rim.push_back({ fl.label[d], d, c, in, out });
				}
			}
			std::stable_sort(rim.begin(), rim.end(), [](const Rim &p, const Rim &q) { return p.area < q.area; });
			for (size_t p0 = 0, p1; p0 < rim.size(); p0 = p1)
			{
				for (p1 = p0; p1 < rim.size() && rim[p1].area == rim[p0].area; p1++) {}
				for (size_t q0 = p1, q1; q0 < rim.size(); q0 = q1)
				{
					for (q1 = q0; q1 < rim.size() && rim[q1].area == rim[q0].area; q1++) {}
					Gate g;
					g.a = rim[p0].area; g.b = rim[q0].area; g.kind = LK_DOOR;
					bool ai = false, ao = false, bi = false, bo = false;
					for (size_t k = p0; k < p1; k++) { ai |= rim[k].in; ao |= rim[k].out; }
					for (size_t k = q0; k < q1; k++) { bi |= rim[k].in; bo |= rim[k].out; }
					g.aToB = ai && bo; g.bToA = bi && ao;
					if (!g.aToB && !g.bToA) continue;
					// each on this side with the nearest on that
					std::vector<std::pair<int, int>> pairs;
					for (size_t k = p0; k < p1; k++)
					{
						if (k > p0 && rim[k].cell == rim[k - 1].cell) continue;
						const V3 u = m->At(rim[k].cell);
						int best = NONE; double bd = 0;
						for (size_t l = q0; l < q1; l++)
						{
							const V3 v = m->At(rim[l].cell);
							const double d = (v.x - u.x) * (v.x - u.x) + (v.y - u.y) * (v.y - u.y);
							if (best < 0 || d < bd) { bd = d; best = rim[l].cell; }
						}
						pairs.push_back({ rim[k].cell, best });
					}
					AddGate(g, pairs);
					Gate &made = fl.gates.back();
					// its middle is a door cell, the one nearest to where it came out; how wide it is, the door cells say
					int best = NONE; double bd = 0, lo = FAR_OFF, hi = -FAR_OFF;
					const V3 o = m->At(group[0]);
					const double px = -(m->At(made.cellB).y - m->At(made.cellA).y), py = m->At(made.cellB).x - m->At(made.cellA).x, len = std::sqrt(px * px + py * py);
					for (int c : group)
					{
						const V3 v = m->At(c);
						const double d = (v.x - made.at.x) * (v.x - made.at.x) + (v.y - made.at.y) * (v.y - made.at.y);
						if (best < 0 || d < bd) { bd = d; best = c; }
						if (len > 1) { const double t = ((v.x - o.x) * px + (v.y - o.y) * py) / len; lo = std::min(lo, t - Half(c)); hi = std::max(hi, t + Half(c)); }
					}
					made.at = m->At(best); made.sector = side[best].door;
					if (len > 1) made.width = hi - lo;
				}
			}
		}
	}

	void Publish()
	{
		m->areas.swap(fl.areas); m->gates.swap(fl.gates);
		const std::vector<int> &label = fl.label;
		std::vector<Cell> &all = m->cells;
		Par((all.size() + 4095) / 4096, 1, [&](uint32_t b)
		{
			const size_t end = std::min(all.size(), size_t(b + 1) * 4096);
			for (size_t c = size_t(b) * 4096; c < end; c++) if (all[c].gx != INT16_MIN) all[c].area = c < label.size() ? label[c] : NONE;
		});
		// only cells made while this was being worked out can have none now, and then it is done again
		for (size_t i = 0; i < m->gates.size(); i++)
		{
			m->areas[m->gates[i].a].gates.push_back(int(i));
			m->areas[m->gates[i].b].gates.push_back(int(i));
		}
		fl.Clear();
		m->version++;
	}

	void FloodStep()
	{
		if (fl.stage == FL_IDLE)
		{
			if (!areasDirty || !dirty.empty()) return;
			FloodStart();
		}
		int left = PIECES_FLOOD;
		// The ground may be built again while this goes on. So every cell is looked at as it is now, and what comes out is done once more after.
		while (left > 0 && fl.stage != FL_IDLE)
		{
			const int from = fl.cur, to = std::min(fl.n, fl.cur + left);
			switch (fl.stage)
			{
			case FL_ROOM:									// one a tic where they are big: fresh memory is slow to touch
				switch (fl.rounds++)
				{
				case 0: fl.dist.assign(fl.n, 0); break;
				case 1: fl.par.assign(fl.n, 0); break;
				case 2: fl.label.assign(fl.n, NONE); break;
				default: fl.top.assign(fl.n, 0); fl.queue.reserve(fl.n); FloodNext(FL_SEEDS); break;
				}
				left -= fl.n / 4;
				continue;
			case FL_SEEDS:
				for (int c = from; c < to; c++)
				{
					if (!Alive(c)) continue;
					if (m->cells[c].flags & CF_DOOR) { fl.doors.push_back(c); continue; }
					for (int k = 0; k < 8; k++) if (!Within(c, k)) { fl.dist[c] = 1; fl.queue.push_back(c); break; }
				}
				break;
			case FL_DIST:
				{
					const int upto = std::min(int(fl.queue.size()), from + (left + 1) / 2);	// each counts double: this one jumps about in memory
					int c = from;
					for (; c < upto; c++)
					{
						const int p = fl.queue[c];
						if (!Alive(p)) continue;
						for (int k = 0; k < 8; k++) if (Within(p, k) && fl.dist[m->cells[p].link[k]] == 0)
						{
							fl.dist[m->cells[p].link[k]] = fl.dist[p] + 1;
							fl.queue.push_back(m->cells[p].link[k]);
						}
					}
					left -= (c - from) * 2; fl.cur = c;
					if (c >= int(fl.queue.size())) FloodNext(FL_UP);
				}
				continue;
			case FL_UP:
				for (int c = from; c < to; c++)
				{
					fl.par[c] = c;
					if (!Alive(c) || (m->cells[c].flags & CF_DOOR)) continue;
					int best = fl.dist[c];
					for (int k = 0; k < 8; k++) if (Within(c, k))
					{
						const int d = m->cells[c].link[k];
						if (fl.dist[d] > best || (fl.dist[d] == best && fl.par[c] != c && d < fl.par[c])) { best = fl.dist[d]; fl.par[c] = d; }
					}
					fl.top[c] = fl.par[c] == c;
				}
				break;
			case FL_TOPS:
				for (int c = from; c < to; c++)
				{
					if (!fl.top[c] || !Alive(c)) continue;
					for (int k = 0; k < 8; k++) if (Within(c, k))
					{
						const int d = m->cells[c].link[k];
						if (!fl.top[d] || fl.dist[d] != fl.dist[c]) continue;
						const int a = Find(fl.par, c), b = Find(fl.par, d);
						if (a != b) fl.par[std::max(a, b)] = std::min(a, b);
					}
				}
				break;
			case FL_LABEL:
				for (int c = from; c < to; c++)
				{
					if (!Alive(c) || (m->cells[c].flags & CF_DOOR)) continue;
					const int r = Find(fl.par, c);
					if (fl.label[r] < 0)					// a region's number waits at its root
					{
						fl.label[r] = int(fl.root.size());
						fl.root.push_back(fl.label[r]); fl.peak.push_back(std::max(1, fl.dist[r])); fl.size.push_back(0); fl.tied.push_back(0);
					}
					fl.label[c] = fl.label[r];
					fl.size[fl.label[c]]++;
				}
				break;
			case FL_EDGES:
				fl.slice.clear();
				for (int c = from; c < to; c++)
				{
					const int a = fl.label[c];
					if (a < 0 || !Alive(c)) continue;
					for (int k = 0; k < 8; k++)
					{
						if (m->cells[c].kind[k] == LK_DOOR) fl.tied[a] = 1;
						if ((k & 1) || !Within(c, k)) continue;
						const int d = m->cells[c].link[k], b = fl.label[d];
						// each border is met from both sides: only the lower side counts it, or a border would be twice as long as it is
						if (b >= 0 && a < b) fl.slice.push_back({ a, b, std::min(fl.dist[c], fl.dist[d]), 1 });
					}
				}
				Pack(fl.slice);
				if (!fl.slice.empty())
				{
					std::vector<Edge> all;
					all.reserve(fl.edges.size() + fl.slice.size());
					std::merge(fl.edges.begin(), fl.edges.end(), fl.slice.begin(), fl.slice.end(), std::back_inserter(all), EdgeLess);
					Pack(all);
					fl.edges.swap(all);
				}
				if (to == fl.n) for (const Far1 &f : m->fars) for (int c : { f.from, f.to }) if (c < fl.n && fl.label[c] >= 0) fl.tied[fl.label[c]] = 1;
				break;
			case FL_MERGE:
			case FL_SPECKS:
				left -= 1000 + int(fl.edges.size()) * 4;
				if (!MergeRound(fl.stage == FL_SPECKS) || ++fl.rounds >= 24)
				{
					const int next = fl.stage + 1;
					FloodNext(next);
					if (next == FL_AREAS) fl.final.assign(fl.root.size(), -2);
				}
				continue;
			case FL_AREAS:
				for (int c = from; c < to; c++)
				{
					if (fl.label[c] < 0) continue;
					if (!Alive(c)) { fl.label[c] = NONE; continue; }
					const int r = Find(fl.root, fl.label[c]);
					if (fl.final[r] == -2)
					{
						// the top of a crate is no place
						if (fl.size[r] < 4 && !fl.tied[r]) fl.final[r] = NONE;
						else
						{
							fl.final[r] = int(fl.areas.size());
							fl.areas.emplace_back(); fl.sx.push_back(0); fl.sy.push_back(0); fl.best.push_back(0);
							fl.areas.back().minx = fl.areas.back().miny = FAR_OFF; fl.areas.back().maxx = fl.areas.back().maxy = -FAR_OFF;
						}
					}
					const int a = fl.label[c] = fl.final[r];
					if (a < 0) continue;
					const V3 p = m->At(c);
					Area &ar = fl.areas[a];
					ar.cells++; fl.sx[a] += p.x; fl.sy[a] += p.y;
					ar.minx = std::min(ar.minx, p.x - BODY_R); ar.maxx = std::max(ar.maxx, p.x + BODY_R);
					ar.miny = std::min(ar.miny, p.y - BODY_R); ar.maxy = std::max(ar.maxy, p.y + BODY_R);
				}
				break;
			case FL_MIDS:
				for (int c = from; c < to; c++)
				{
					const int a = fl.label[c];
					if (a < 0 || !Alive(c)) continue;
					Area &ar = fl.areas[a];
					const V3 p = m->At(c);
					const double mx = fl.sx[a] / ar.cells, my = fl.sy[a] / ar.cells, d = (p.x - mx) * (p.x - mx) + (p.y - my) * (p.y - my);
					if (ar.midCell < 0 || d < fl.best[a]) { ar.midCell = c; fl.best[a] = d; ar.mid = { mx, my, p.z }; }
				}
				break;
			case FL_CROSS:
				fl.crossSlice.clear();
				for (int c = from; c < to; c++)
				{
					if (fl.label[c] < 0 || !Alive(c)) continue;
					const Cell &p = m->cells[c];
					for (int k = 0; k < 8; k++) if (p.link[k] >= 0 && p.link[k] < fl.n) AddCross(c, p.link[k], p.kind[k], 0);
				}
				if (to == fl.n)
					for (const Far1 &f : m->fars) if (f.from < fl.n && f.to < fl.n)
						AddCross(f.from, f.to, f.kind, f.kind == LK_LIFT ? m->cells[f.from].sector : f.kind == LK_TELE ? f.line : 0);
				if (!fl.crossSlice.empty())
				{
					std::sort(fl.crossSlice.begin(), fl.crossSlice.end(), CrossLess);
					const size_t had = fl.cross.size();
					fl.cross.insert(fl.cross.end(), fl.crossSlice.begin(), fl.crossSlice.end());
					std::inplace_merge(fl.cross.begin(), fl.cross.begin() + had, fl.cross.end(), CrossLess);
				}
				break;
			case FL_GATES:
				{
					size_t i = size_t(from);
					while (i < fl.cross.size() && left > 0)
					{
						size_t j = i;
						while (j < fl.cross.size() && fl.cross[j].Group(fl.cross[i])) j++;
						// a cell may have gone since
						bool whole = true;
						for (size_t k = i; k < j; k++) if (!Alive(fl.cross[k].ca) || !Alive(fl.cross[k].cb)) { whole = false; break; }
						if (whole) GroupGates(i, j); else areasDirty = true;
						left -= int(j - i) * 8 + 8;
						i = j;
					}
					fl.cur = int(i);
					if (i >= fl.cross.size()) FloodNext(FL_DOORS);
				}
				continue;
			case FL_DOORS:
				DoorGates();
				left -= int(fl.doors.size()) * 8;
				FloodNext(FL_PUBLISH);
				continue;
			case FL_PUBLISH:
				Publish();
				return;
			}
			left -= to - from; fl.cur = to;
			if (to >= fl.n) FloodNext(fl.stage + 1);
		}
	}

	// ------------------------------------------------------------------ the first building
	void Step()
	{
		const int n = int(chunks.size());
		int to = cur;
		if (stage == ST_FLOOR || stage == ST_LINKS || stage == ST_FAR)
			for (int work = 0; to < n && to < cur + PIECES_CHUNKS && (to == cur || work + chunks[to].work <= budget); to++) work += chunks[to].work;
		switch (stage)
		{
		case ST_COUNT: case ST_FILL: GridStep(); break;
		case ST_LIST: ListStep(); break;
		case ST_FLOOR:
			Par(to - cur, 1, [&](uint32_t i) { BuildChunk(chunks[cur + i]); });
			for (int i = cur; i < to; i++) Join(chunks[i]);
			m->costs.chunks += to - cur;
			cur = to;
			if (cur >= n) { cur = 0; stage = ST_LINKS; }
			break;
		case ST_LINKS:
			Par(to - cur, 1, [&](uint32_t i) { LinkChunk(chunks[cur + i]); });
			for (int i = cur; i < to; i++) { for (int c : chunks[i].ids) SetEdge(c); m->costs.links += int(chunks[i].ids.size()) * 8; }
			cur = to;
			if (cur >= n) { cur = 0; stage = ST_FAR; }
			break;
		case ST_FAR:
			Par(to - cur, 1, [&](uint32_t i) { for (int c : chunks[cur + i].ids) m->SpotBuild(c); Fars(chunks[cur + i]); });
			cur = to;
			if (cur >= n)
			{
				std::vector<int> all(n);
				for (int i = 0; i < n; i++) all[i] = i;
				KeepFars({}, all);
				cur = 0; stage = ST_FLOOD;
				FloodStart();
			}
			break;
		case ST_FLOOD:
			FloodStep();
			if (fl.stage == FL_IDLE) stage = ST_READY;
			break;
		}
	}
};

// ---------------------------------------------------------------------- the map itself
Map::Map()
{
	build = new Build;
	build->m = this;
	PathsNew(this);
	SpotsNew(this);
}

Map::~Map()
{
	SpotsDelete(this);
	PathsDelete(this);
	delete build;
	build = nullptr;
}

void Map::Begin(const World *w, ParallelFn par)
{
	delete build;
	build = new Build;
	build->m = this; build->w = w; build->par = par;
	world = w;
	version = 0; costs = Costs();
	cells.clear(); cover.clear(); fars.clear(); farFirst.clear(); farNext.clear(); areas.clear(); gates.clear();
	PathsReset(this);
	SpotsReset(this);
	if (!w) return;
	build->Start();
	// a map of the usual size has its line grid at once, so that StandAt, Straight and Ray answer from the first tic
	if (w->lines.size() <= size_t(PIECES_LINES)) while (build->stage < ST_LIST) build->GridStep();
}

void Map::Tick(int t)
{
	tic = t;
	if (!world || build->stage == ST_NONE) return;
	if (build->propsDirty) build->PropGrid();
	if (build->stage < ST_READY) { build->Step(); return; }
	build->RebuildStep();
	build->FarStep();
	build->FloodStep();
	NowRefresh();
	PathTick(t);
	SpotTick(t);
}

bool Map::Ready() const { return build->stage == ST_READY; }

double Map::Progress() const
{
	const Build &b = *build;
	const double part = b.chunks.empty() ? 0 : double(b.cur) / double(b.chunks.size());
	switch (b.stage)
	{
	case ST_NONE: return 0;
	case ST_COUNT: return 0.01;
	case ST_FILL: return 0.02;
	case ST_LIST: return 0.03;
	case ST_FLOOR: return 0.05 + 0.25 * part;
	case ST_LINKS: return 0.30 + 0.25 * part;
	case ST_FAR: return 0.55 + 0.25 * part;
	case ST_FLOOD: return 0.80 + 0.19 * int(b.fl.stage) / int(FL_PUBLISH);
	}
	return 1;
}

void Map::SectorChanged(int sector)
{
	Build &b = *build;
	if (!world || b.stage == ST_NONE || !b.Sec(sector) || size_t(sector) >= b.snaps.size()) return;
	Build::Snap &s = b.snaps[sector];
	const Sector &now = world->sectors[sector];
	const bool same = s.sure && SameShape(s.s, now);
	s.s = now; s.sure = true;
	if (same || b.stage < ST_FLOOR || s.minx > s.maxx) return;
	SightChanged(s.minx, s.miny, s.maxx, s.maxy);
	const double big = CELL * CHUNK, wide = NEAR_R + CELL;
	const int x0 = std::max(0, FloorDiv(s.minx - wide - b.ox, big)), x1 = std::min(b.cw - 1, FloorDiv(s.maxx + wide - b.ox, big));
	const int y0 = std::max(0, FloorDiv(s.miny - wide - b.oy, big)), y1 = std::min(b.ch - 1, FloorDiv(s.maxy + wide - b.oy, big));
	for (int y = y0; y <= y1; y++) for (int x = x0; x <= x1; x++)
	{
		const int k = b.chunkAt[size_t(y) * b.cw + x];
		if (k >= 0 && std::binary_search(b.chunks[k].touch.begin(), b.chunks[k].touch.end(), sector)) b.AskChunk(k);
	}
}

void Map::PropsChanged(double x, double y, double r)
{
	Build &b = *build;
	if (!world || b.stage == ST_NONE || !(std::fabs(x) < WORLD_MOST && std::fabs(y) < WORLD_MOST)) return;
	b.propsDirty = true;									// once a tic, however many barrels go up together
	if (b.stage < ST_FLOOR) return;
	const double big = CELL * CHUNK, wide = NEAR_R + CELL + std::clamp(r, 0.0, 4096.0);
	for (int cy = std::max(0, FloorDiv(y - wide - b.oy, big)); cy <= std::min(b.ch - 1, FloorDiv(y + wide - b.oy, big)); cy++)
		for (int cx = std::max(0, FloorDiv(x - wide - b.ox, big)); cx <= std::min(b.cw - 1, FloorDiv(x + wide - b.ox, big)); cx++)
			b.AskChunk(b.chunkAt[size_t(cy) * b.cw + cx]);
}

Map::Stand Map::StandAt(double x, double y, double z, double r, double h, double step, bool now) const
{
	Stand s;
	if (!build->HasGrid() || !(std::fabs(x) < WORLD_MOST && std::fabs(y) < WORLD_MOST)) return s;
	static thread_local Near n;
	build->Gather(x - r, y - r, x + r, y + r, n);
	Foot f;
	s.ok = build->Probe(n, x, y, z, r, h, step, now, NONE, f);
	if (s.ok) { s.z = f.lo; s.ceil = f.hi; s.sector = f.sector; }
	return s;
}

bool Map::Straight(const V3 &a, const V3 &b, const Body &body, bool now, uint8_t *over) const
{
	if (!build->HasGrid()) return false;
	const double dx = b.x - a.x, dy = b.y - a.y, len = std::sqrt(dx * dx + dy * dy);
	const double r = std::max(body.radius, 1.0);
	if (over) *over = 0;
	if (!(len < 32768) || !(std::fabs(a.x) < WORLD_MOST && std::fabs(a.y) < WORLD_MOST)) return false;
	static thread_local Near n;
	build->Gather(a.x - r, a.y - r, a.x + r, a.y + r, n);
	double z = a.z;
	Foot f;
	// he is where he is, even if by our reckoning he does not fit there (then he is let off the first bit of it); and he may be in the air
	double let = 0;
	if (build->Probe(n, a.x, a.y, z, r, body.height, body.step, now, NONE, f)) z = f.lo; else let = r / 2;
	const int parts = std::max(1, int(std::ceil(len / 128)));	// what is near is asked for a stretch at a time
	V2 was = { a.x, a.y };
	Trail trail;
	trail.Add(0, z);
	for (int i = 0; i < parts; i++)
	{
		const V2 p = { a.x + dx * i / parts, a.y + dy * i / parts };
		const double vx = dx / parts, vy = dy / parts;
		build->Gather(std::min(p.x, p.x + vx) - r, std::min(p.y, p.y + vy) - r, std::max(p.x, p.x + vx) + r, std::max(p.y, p.y + vy) + r, n);
		int sec = world->SectorAt(p.x, p.y);
		const bool through = build->Go(n, p, vx, vy, r, sec, [&](double t0, double t1, const Near &hit)
		{
			const double t = (t0 + t1) / 2;
			const V2 at = { p.x + vx * t, p.y + vy * t };
			double lo = 0, hi = 0;
			trail.Reach(len * (i + t0) / parts, lo, hi);
			const bool ok = build->Probe(hit, at.x, at.y, lo, r, body.height, body.step, now, sec, f);
			if (len * (i + t) / parts < let && (i + t) / parts < 1) return true;
			if (!ok || f.hi - std::max(z, f.lo) < body.height - EPS || hi - f.lo > body.step + EPS || (body.monster && f.mon)) return false;
			if (build->Teleports(hit, was, at, r)) return false;
			if (over) *over |= uint8_t((f.level < 2 && world->sectors[f.sector].hurts ? CF_HURTS : 0) | (f.door >= 0 ? CF_DOOR : 0));
			trail.Add(len * (i + t1) / parts, f.lo);
			z = f.lo; sec = f.touched ? NONE : f.sector; was = at;
			return true;
		});
		if (!through) return false;
	}
	return std::fabs(z - b.z) <= STEP * 2;					// else he has come out on another storey
}

bool Map::Ray(const V3 &a, const V3 &b, bool shot) const
{
	const Build &bd = *build;
	if (!bd.HasGrid()) return false;
	if (!(std::fabs(a.x) < WORLD_MOST && std::fabs(a.y) < WORLD_MOST && std::fabs(b.x) < WORLD_MOST && std::fabs(b.y) < WORLD_MOST)) return false;
	const double dx = b.x - a.x, dy = b.y - a.y, dz = b.z - a.z;
	struct Hit { double t, lean; int line; bool front; };	// lean: of lines that meet on the ray, which one comes first just to the side that counts
	static thread_local std::vector<Hit> hits;
	hits.clear();
	const uint8_t stops = uint8_t(LF_SOLID | (shot ? LF_BLOCKSHOT : LF_BLOCKSIGHT));
	const bool open = bd.Along(a.x, a.y, b.x, b.y, [&](size_t k)
	{
		for (int i = bd.bFirst[k]; i < bd.bFirst[k + 1]; i++)
		{
			const int li = bd.bItem[i];
			const GridLine &g = bd.gl[li];
			const double p = g.Side(a.x, a.y), q = g.Side(b.x, b.y);
			if ((p > 0) == (q > 0)) continue;
			// which side of the ray each end is on: an end on it counts to one side always, so no ray slips between two walls that meet
			const double s1 = (g.x1 - a.x) * dy - (g.y1 - a.y) * dx, s2 = (g.x1 + g.dx - a.x) * dy - (g.y1 + g.dy - a.y) * dx;
			if ((s1 > 0) == (s2 > 0)) continue;
			const Line &l = world->lines[li];
			if ((l.flags & stops) || !bd.Sec(l.front) || !bd.Sec(l.back)) return false;
			if (l.front != l.back) hits.push_back({ p / (p - q), (g.dx * dx + g.dy * dy) / (g.dx * dy - g.dy * dx), li, p > 0 });
		}
		return true;
	});
	if (!open) return false;
	std::sort(hits.begin(), hits.end(), [](const Hit &p, const Hit &q) { return p.t != q.t ? p.t < q.t : p.lean != q.lean ? p.lean < q.lean : p.line < q.line; });
	int sec = world->SectorAt(a.x, a.y);
	double t0 = 0;
	for (size_t i = 0; i <= hits.size(); i++)
	{
		if (i && i < hits.size() && hits[i].line == hits[i - 1].line) continue;	// it lies in several buckets
		const double t1 = i < hits.size() ? hits[i].t : 1;
		const Sector *s = bd.Sec(sec);
		if (!s) return false;
		// everything here is straight, so what holds at both ends holds between them
		const V3 p = { a.x + dx * t0, a.y + dy * t0, a.z + dz * t0 }, q = { a.x + dx * t1, a.y + dy * t1, a.z + dz * t1 };
		if (p.z < FloorZ(s->floor, p.x, p.y) - 0.01 || q.z < FloorZ(s->floor, q.x, q.y) - 0.01) return false;
		if (p.z > CeilZ(s->ceil, p.x, p.y) + 0.01 || q.z > CeilZ(s->ceil, q.x, q.y) + 0.01) return false;
		for (const Slab &sl : s->slabs)
		{
			if (sl.seethrough && !shot) continue;
			const double u0 = p.z - sl.bottom.Z(p.x, p.y), u1 = q.z - sl.bottom.Z(q.x, q.y);	// over its underside
			const double v0 = sl.top.Z(p.x, p.y) - p.z, v1 = sl.top.Z(q.x, q.y) - q.z;			// under its top
			double in = std::max(std::min(u0, v0), std::min(u1, v1));
			const double turn = (u0 - v0) - (u1 - v1);
			if (std::fabs(turn) > 1e-9)
			{
				const double t = (u0 - v0) / turn;			// deepest where it is as far from one as from the other
				if (t > 0 && t < 1) in = std::max(in, u0 + (u1 - u0) * t);
			}
			if (in > 0.01) return false;
		}
		if (i == hits.size()) break;
		const Line &l = world->lines[hits[i].line];
		sec = hits[i].front ? l.back : l.front;
		t0 = t1;
	}
	return true;
}

V3 Map::At(int c) const
{
	if (c < 0 || size_t(c) >= cells.size()) return V3();
	const Cell &p = cells[c];
	return { (p.gx + 0.5) * CELL + p.ox, (p.gy + 0.5) * CELL + p.oy, p.z };
}

int Map::CellAt(const V3 &p, double within) const
{
	const Build &b = *build;
	if (cells.empty() || !(std::fabs(p.x) < WORLD_MOST && std::fabs(p.y) < WORLD_MOST) || !std::isfinite(p.z)) return NONE;
	within = std::clamp(within, 0.0, 2048.0);
	const int gx = FloorDiv(p.x, CELL), gy = FloorDiv(p.y, CELL), rings = int(within / CELL) + 1;
	struct Pick { double cost; int cell; bool tried; };
	constexpr int MOST = 12;
	Pick pick[MOST]; int n = 0, rays = 0;
	for (int r = 0; r <= rings; r++)
	{
		for (int dy = -r; dy <= r; dy++) for (int dx = -r; dx <= r; dx += (dy == -r || dy == r) ? 1 : std::max(1, 2 * r))
			for (int c = b.FirstIn(gx + dx, gy + dy); c >= 0; c = b.side[c].next)
			{
				const V3 q = At(c);
				const double up = q.z - p.z, x = q.x - p.x, y = q.y - p.y, d = std::sqrt(x * x + y * y);
				if (d > within && r > 0) continue;
				if (up > STEP * 2 || up < -256) continue;		// under him may be far: he can be in the air
				const double cost = d + (std::fabs(up) <= STEP ? std::fabs(up) / 4 : std::fabs(up) * 2);
				int at = n;
				while (at > 0 && (cost < pick[at - 1].cost || (cost == pick[at - 1].cost && c < pick[at - 1].cell))) at--;
				if (at >= MOST) continue;
				n = std::min(n + 1, MOST);
				for (int i = n - 1; i > at; i--) pick[i] = pick[i - 1];
				pick[at] = { cost, c, false };
			}
		// Nothing further out can be nearer than r squares. The nearest one with no wall between is his: beside a thin wall the other side's may be nearer.
		for (int i = 0; i < n && (pick[i].cost <= r * CELL || r == rings); i++)
		{
			if (pick[i].tried) continue;
			pick[i].tried = true;
			const V3 q = At(pick[i].cell);
			if (std::max(std::fabs(q.x - p.x), std::fabs(q.y - p.y)) < b.side[pick[i].cell].clear) return pick[i].cell;
			if (++rays > 10) return pick[0].cell;
			if (Ray({ p.x, p.y, std::max(p.z, q.z) + STEP + 4 }, { q.x, q.y, std::max(p.z, q.z) + STEP + 4 }, false)) return pick[i].cell;
		}
	}
	return n ? pick[0].cell : NONE;
}

int Map::AreaAt(const V3 &p) const
{
	const int c = CellAt(p);
	if (c < 0) return NONE;
	if (cells[c].area >= 0) return cells[c].area;
	// in a doorway, or on a crate: the room he would step into
	for (int k = 0; k < 8; k++) if (cells[c].link[k] >= 0 && cells[cells[c].link[k]].area >= 0) return cells[cells[c].link[k]].area;
	for (int k = 0; k < 8; k++) if (cells[c].link[k] >= 0)
		for (int j = 0; j < 8; j++)
		{
			const int d = cells[cells[c].link[k]].link[j];
			if (d >= 0 && cells[d].area >= 0) return cells[d].area;
		}
	return NONE;
}

bool Map::Fits(int c, const Body &b) const
{
	if (c < 0 || size_t(c) >= cells.size() || cells[c].gx == INT16_MIN) return false;
	return cells[c].room >= b.radius && cells[c].head * 8 >= b.height;
}

bool Map::LinkOpen(int c, int dir, const Body &b) const
{
	if (dir < 0 || dir > 7 || c < 0 || size_t(c) >= cells.size() || cells[c].gx == INT16_MIN) return false;
	const Cell &p = cells[c];
	const int d = p.link[dir];
	if (d < 0 || !Fits(d, b) || p.room < b.radius) return false;
	const Cell &q = cells[d];
	const double rise = double(q.z) - p.z;
	const Side &s1 = build->side[c];
	if (s1.tall[dir] * 8 < b.height) return false;
	Build::Least least; least.wall = s1.wide[dir]; least.mons = s1.mons[dir]; least.door = s1.shut[dir];
	if (b.radius > WIDE_KNOWN) least = build->WidestNow(c, d);
	if (b.radius > least.wall || (b.monster && b.radius > least.mons)) return false;
	if (b.radius > BODY_R && b.radius > least.door)
	{
		bool open = true;
		build->DoorsBeside(c, d, b.radius, [&](int s) { open = build->DoorOpens(s, b, At(d)); return open; });
		if (!open) return false;
	}
	switch (p.kind[dir])
	{
	case LK_WALK: case LK_DOOR:
		// every step on it is within STEP. Who steps less high than everybody has to have it measured for him
		if (b.step < STEP)
		{
			const V3 u = At(c), v = At(d);
			if (build->side[c].clear < std::max(std::fabs(v.x - u.x), std::fabs(v.y - u.y)) + b.radius && !Straight(u, v, b, false)) return false;
		}
		break;
	case LK_DROP:
		if (-rise > b.drop) return false;
		break;
	case LK_CLIMB:
		if (std::max(rise, STEP + 1) > std::max(b.step, std::min(b.climb, CLIMB))) return false;
		break;
	default: return false;
	}
	if (p.kind[dir] == LK_DOOR || ((p.flags | q.flags) & CF_DOOR))
	{
		// his box may touch two doors at once, one from either cell
		const int one = build->side[d].door, two = build->side[c].door;
		for (int s : { one >= 0 ? one : two >= 0 ? two : build->DoorBetween(c, d), two })
		{
			if (!build->DoorOpens(s, b, At(d))) return false;
		}
	}
	if (!b.lifts && (q.flags & CF_LIFT) && build->Sec(q.sector))
	{
		// who cannot call a lift may still walk over one that happens to be there
		const V3 at = At(d);
		if (std::fabs(FloorZ(world->sectors[q.sector].floor, at.x, at.y) - q.z) > b.step) return false;
	}
	return true;
}

bool Map::FarOpen(const Far1 &f, const Body &b) const
{
	if (!Fits(f.from, b) || !Fits(f.to, b)) return false;
	switch (f.kind)
	{
	case LK_LIFT:
		{
			const Sector *s = build->Sec(cells[f.from].sector);
			if (!b.lifts || !s || s->mover != MV_LIFT) return false;
			if (b.radius > BODY_R && !(cells[f.from].z < cells[f.to].z ? build->Rides(f.from, f.to, b) : build->Rides(f.to, f.from, b))) return false;
			return s->moving || (s->moverLine >= 0 && HasKey(b, s->lock));
		}
	case LK_TELE: return b.teleports;
	case LK_JUMP: return f.width <= std::min(b.jump, GAP);
	}
	return false;
}

int Map::DoorOn(int c, int dir, const Body &b) const
{
	if (dir < 0 || dir > 7 || c < 0 || size_t(c) >= cells.size() || cells[c].link[dir] < 0) return NONE;
	const int d = cells[c].link[dir];
	if (cells[c].kind[dir] == LK_DOOR) return build->DoorBetween(c, d);
	int found = NONE;
	if (b.radius > BODY_R && b.radius > build->side[c].shut[dir]) build->DoorsBeside(c, d, b.radius, [&](int s) { found = s; return false; });
	return found;
}

uint64_t Map::Hash() const
{
	uint64_t h = 1469598103934665603ull;
	auto num = [&](uint64_t v) { h = (h ^ v) * 1099511628211ull; h ^= h >> 32; };
	auto real = [&](double v) { uint64_t u; if (v == 0) v = 0; std::memcpy(&u, &v, 8); num(u); };		// there are two zeros
	auto whole = [&](int64_t v) { num(uint64_t(v)); };
	whole(int64_t(cells.size()));
	for (size_t i = 0; i < cells.size(); i++)
	{
		const Cell &c = cells[i];
		if (c.gx == INT16_MIN) { num(1); continue; }
		num(uint64_t(uint16_t(c.gx)) << 48 | uint64_t(uint16_t(c.gy)) << 32 | uint64_t(uint8_t(c.ox)) << 24 | uint64_t(uint8_t(c.oy)) << 16 | uint64_t(c.room) << 8 | c.head);
		num(uint64_t(c.flags) << 32 | uint32_t(c.sector));
		real(c.z); whole(c.area);
		for (int k = 0; k < 8; k++) num(uint64_t(c.kind[k]) << 32 | uint32_t(c.link[k]));
		if (i < cover.size()) num(uint64_t(cover[i].low) << 16 | uint64_t(cover[i].corner) << 8 | cover[i].full);
	}
	for (const Far1 &f : fars) { whole(f.from); whole(f.to); whole(f.kind); whole(f.line); real(f.width); }
	for (const Area &a : areas) { whole(a.cells); whole(a.midCell); real(a.mid.x); real(a.mid.y); whole(int64_t(a.gates.size())); }
	for (const Gate &g : gates) { whole(g.a); whole(g.b); whole(g.kind); whole(g.cellA); whole(g.cellB); whole(g.sector); num(uint64_t(g.aToB) * 2 + g.bToA); real(g.at.x); real(g.at.y); real(g.width); }
	for (const Claim &c : claims) { whole(c.team); whole(c.who); whole(c.cell); whole(c.until); }
	for (const Threat &t : threats) { real(t.at.x); real(t.at.y); real(t.at.z); real(t.reach); whole(t.team); whole(t.until); whole(t.amount); }
	for (const Hurt &t : hurts) { whole(t.cell); whole(t.team); whole(t.tic); whole(t.amount); }
	return h;
}

}
