//==========================================================================
//
// [TACMAP] Runs the three files of src/playsim that know the level (p_tacmap, p_tacpath, p_tacspots) without the engine,
// on real maps and on drawn ones, and holds what they say against a slow body and a slow ray of its own. See README.md
//
//==========================================================================

#include "wadload.h"
#include "slowsim.h"
#include "synth.h"
#include <algorithm>
#include <atomic>
#include <chrono>
#include <climits>
#include <condition_variable>
#include <cstdarg>
#include <cstdio>
#include <cstring>
#include <mutex>
#include <thread>

using namespace Tac;

//==========================================================================
//
// Loops: in order, backwards in pieces, and on so many threads
//
//==========================================================================

static void InOrder(uint32_t count, uint32_t, RangeBody body, void *ctx) { if (count) body(ctx, 0, count); }

static void Backwards(uint32_t count, uint32_t grain, RangeBody body, void *ctx)
{
	if (!grain) grain = 1;
	for (uint32_t end = count; end > 0;)
	{
		uint32_t begin = end > grain ? end - grain : 0;
		body(ctx, begin, end);
		end = begin;
	}
}

class Pool
{
	std::vector<std::thread> crew;
	std::mutex m;
	std::condition_variable wake, done;
	uint64_t job = 0;
	int busy = 0;
	bool quit = false;
	uint32_t count = 0, grain = 1;
	RangeBody body = nullptr;
	void *ctx = nullptr;
	std::atomic<uint32_t> next{ 0 };
	static thread_local bool inside;

	void Work()
	{
		inside = true;
		for (;;)
		{
			uint32_t b = next.fetch_add(grain);
			if (b >= count) break;
			body(ctx, b, count - b > grain ? b + grain : count);
		}
		inside = false;
	}
public:
	void Size(int threads)
	{
		{ std::lock_guard<std::mutex> l(m); quit = true; }
		wake.notify_all();
		for (auto &t : crew) t.join();
		crew.clear();
		quit = false;
		for (int i = 1; i < threads; i++) crew.emplace_back([this, seen = job]() mutable
		{
			for (;;)
			{
				std::unique_lock<std::mutex> l(m);
				wake.wait(l, [&] { return quit || job != seen; });
				if (quit) return;
				seen = job;
				l.unlock();
				Work();
				l.lock();
				if (--busy == 0) done.notify_one();
			}
		});
	}
	~Pool() { Size(1); }
	void Run(uint32_t c, uint32_t g, RangeBody b, void *x)
	{
		if (!c) return;
		if (!g) g = 1;
		if (inside || crew.empty() || c <= g)		// a loop inside a loop is done by whoever comes to it
		{
			for (uint32_t i = 0; i < c;) { uint32_t e = c - i > g ? i + g : c; b(x, i, e); i = e; }
			return;
		}
		{
			std::lock_guard<std::mutex> l(m);
			count = c; grain = g; body = b; ctx = x; next = 0; busy = (int)crew.size(); job++;
		}
		wake.notify_all();
		Work();
		std::unique_lock<std::mutex> l(m);
		done.wait(l, [&] { return busy == 0; });
	}
};
thread_local bool Pool::inside = false;
static Pool pool;
static void OnThreads(uint32_t c, uint32_t g, RangeBody b, void *x) { pool.Run(c, g, b, x); }

//==========================================================================
//
// Small things
//
//==========================================================================

struct Dice		// the same throws on every run
{
	uint64_t s;
	explicit Dice(uint64_t seed) : s(seed * 2654435761u + 12345) {}
	uint32_t Next() { s = s * 6364136223846793005ull + 1442695040888963407ull; return (uint32_t)(s >> 33); }
	int Below(int n) { return n > 0 ? (int)(Next() % (uint32_t)n) : 0; }
	double Real(double lo, double hi) { return lo + (hi - lo) * (Next() / 2147483648.0); }
};

static int failed = 0, passed = 0;

static std::string Fmt(const char *f, ...)
{
	char buf[1024];
	va_list a; va_start(a, f); vsnprintf(buf, sizeof buf, f, a); va_end(a);
	return buf;
}
static std::string At3(const V3 &p) { return Fmt("(%.1f %.1f %.1f)", p.x, p.y, p.z); }

static bool Say(bool ok, const std::string &what, const std::string &more = "")
{
	(ok ? passed : failed)++;
	printf("  %s  %s%s%s\n", ok ? "PASS" : "FAIL", what.c_str(), more.empty() ? "" : ": ", more.c_str());
	fflush(stdout);
	return ok;
}
static void Note(const std::string &s) { printf("  note  %s\n", s.c_str()); fflush(stdout); }

// Many of one kind: how many were tried, how many were wrong, the first few of those.
struct Tally
{
	std::string what;
	long n = 0, bad = 0, slight = 0;
	std::vector<std::string> shown;
	explicit Tally(std::string w) : what(std::move(w)) {}
	// `trim`: a body 4 units narrower or wider on each side would have made it. A corner is cut, no more: in the game he slides
	// round it (or, on a ledge, drops off it). Still wrong, but not the same as a wall in the way.
	void Add(bool ok, const std::string &how = "", bool trim = false) { n++; if (!ok) { bad++; slight += trim; if (shown.size() < 5) shown.push_back(how + (trim ? " (a corner cut by less than 4 units)" : "")); } }
	~Tally()
	{
		if (n == 0) { Note(what + ": nothing here to try it on"); return; }
		Say(bad == 0, what, bad ? Fmt("%ld of %ld wrong", bad, n) + (slight ? Fmt(", %ld of these cut a corner by less than 4 units", slight) : "") : Fmt("%ld tried", n));
		for (auto &s : shown) printf("          %s\n", s.c_str());
	}
	Tally(const Tally &) = delete; Tally &operator=(const Tally &) = delete;
};

static double Ms() { return std::chrono::duration<double, std::milli>(std::chrono::steady_clock::now().time_since_epoch()).count(); }

//==========================================================================
//
// A map being run
//
//==========================================================================

struct Run
{
	std::unique_ptr<Map> map = std::make_unique<Map>();
	Map &m = *map;
	int tic = 0, readyTics = 0;
	double worst = 0, total = 0, worstAfter = 0;

	std::vector<int> held;		// ways still wanted: looked at every tic, as whoever asks for one has to, or it is thrown away
	void Tick(int n = 1)
	{
		for (int i = 0; i < n; i++)
		{
			for (int k : held) m.GetWay(k);
			bool was = m.Ready();
			double t = Ms();
			m.Tick(++tic);
			t = Ms() - t;
			if (was) worstAfter = std::max(worstAfter, t);
			else { worst = std::max(worst, t); total += t; }
		}
	}
	bool Build(const World &w, ParallelFn par, int after = 100)
	{
		m.Begin(&w, par);
		double began = Ms();
		while (!m.Ready() && tic < 200000 && Ms() - began < 120000) Tick();
		readyTics = tic;
		if (!m.Ready()) return false;
		Tick(after);
		return true;
	}
	// Until nothing has been built for a while after something moved.
	bool Settle()
	{
		int quiet = 0;
		for (int i = 0; i < 20000 && quiet < 60; i++)
		{
			int v = m.version;
			m.costs = {};
			Tick();
			quiet = m.Ready() && v == m.version && m.costs.chunks == 0 ? quiet + 1 : 0;
		}
		return quiet >= 60;
	}
	Way Wait(int ticket, int most = 5000)
	{
		Way none;
		for (int i = 0; i < most; i++)
		{
			const Way *w = m.GetWay(ticket);
			if (!w) return none;
			if (w->state != WAY_WORKING) { Way r = *w; m.DropWay(ticket); return r; }
			Tick();
		}
		none.state = WAY_WORKING;
		return none;
	}
	Way Ask(const V3 &from, const V3 &to, const Body &b, double near1 = 0, uint32_t mood = MOOD_QUICK)
	{
		Query q; q.from = from; q.to = to; q.body = b; q.near1 = near1; q.mood = mood;
		int t = m.AskWay(q);
		return t == NONE ? Way() : Wait(t);
	}
	bool Alive(int c) const { return c >= 0 && c < (int)m.cells.size() && m.cells[c].gx != INT16_MIN; }
	std::vector<int> Living() const { std::vector<int> v; for (int i = 0; i < (int)m.cells.size(); i++) if (Alive(i)) v.push_back(i); return v; }
};

// Would a body 4 units narrower have got through, or one 4 units wider not have fallen in?
template<class F> static bool Nearly(Body b, F tries)
{
	b.radius -= 4; if (tries(b)) return true;
	b.radius += 8; return tries(b);
}

static bool Reached(const Way &w) { return w.state == WAY_FOUND && !w.partial; }
static bool Uses(const Way &w, int kind) { for (auto &s : w.steps) if (s.kind == kind) return true; return false; }
static const char *StateName(int s) { static const char *n[] = { "none", "still working", "found", "no way" }; return s >= 0 && s < 4 ? n[s] : "?"; }
static const char *KindName(int s) { static const char *n[] = { "-", "walk", "drop", "climb", "jump", "door", "lift", "teleport" }; return s >= 0 && s < 8 ? n[s] : "?"; }
static std::string Kinds(const Way &w) { std::string s = StateName(w.state); if (w.partial) s += " in part"; for (auto &t : w.steps) s += std::string(", ") + KindName(t.kind) + " " + At3(t.at); return s; }

//==========================================================================
//
// A built map without its numbering, to hold two of them against each other
//
//==========================================================================

static uint64_t Mix(uint64_t h, uint64_t v) { h ^= v + 0x9e3779b97f4a7c15ull + (h << 6) + (h >> 2); return h * 0xff51afd7ed558ccdull; }

struct Plain
{
	struct C
	{
		int gx, gy; float z; int high; uint64_t rest; int id; Cell cell; uint64_t links, fars; int cover;
		bool Same(const C &o) const { return gx == o.gx && gy == o.gy && z == o.z && high == o.high && rest == o.rest; }
	};
	std::vector<C> cells;
	std::vector<int> area;		// by sorted cell: the first sorted cell of its area
	std::vector<std::string> gates;

	explicit Plain(const Run &r)
	{
		const Map &m = r.m;
		auto key = [&](int i) -> uint64_t
		{
			if (!r.Alive(i)) return 0xdead;
			const Cell &c = m.cells[i];
			uint32_t z; memcpy(&z, &c.z, 4);
			return Mix(Mix(Mix(Mix(1, (uint16_t)c.gx), (uint16_t)c.gy), z), c.flags & CF_HIGH);
		};
		std::vector<std::vector<uint64_t>> far(m.cells.size());
		for (auto &f : m.fars) if (r.Alive(f.from) && f.kind != LK_NONE) far[f.from].push_back(Mix(Mix(key(f.to), f.kind), f.line));
		for (int i : r.Living())
		{
			const Cell &c = m.cells[i];
			uint64_t h = Mix(Mix(Mix(Mix(Mix(Mix(7, (uint8_t)c.ox), (uint8_t)c.oy), c.room), c.head), c.flags), c.sector);
			uint64_t hl = 1, hf = 1; int cv = 0;
			for (int d = 0; d < 8; d++) hl = Mix(hl, c.link[d] == NONE ? 0 : Mix(key(c.link[d]), c.kind[d]));
			std::sort(far[i].begin(), far[i].end());
			for (auto f : far[i]) hf = Mix(hf, f);
			if (i < (int)m.cover.size()) cv = m.cover[i].low | m.cover[i].corner << 8 | m.cover[i].full << 16;
			h = Mix(Mix(Mix(h, hl), hf), cv);
			cells.push_back({ c.gx, c.gy, c.z, c.flags & CF_HIGH, h, i, c, hl, hf, cv });
		}
		std::sort(cells.begin(), cells.end(), [](const C &a, const C &b)
		{
			if (a.gx != b.gx) return a.gx < b.gx;
			if (a.gy != b.gy) return a.gy < b.gy;
			if (a.z != b.z) return a.z < b.z;
			if (a.high != b.high) return a.high < b.high;
			return a.rest < b.rest;
		});
		std::vector<int> first(m.areas.size(), NONE);
		area.assign(cells.size(), NONE);
		for (size_t i = 0; i < cells.size(); i++)
		{
			int a = m.cells[cells[i].id].area;
			if (a < 0 || a >= (int)first.size()) continue;
			if (first[a] == NONE) first[a] = (int)i;
			area[i] = first[a];
		}
		for (auto &g : m.gates)
		{
			if (g.a < 0 || g.b < 0 || g.a >= (int)first.size() || g.b >= (int)first.size()) continue;
			int a = first[g.a], b = first[g.b];
			bool swap = a > b;
			gates.push_back(Fmt("%d %d %d %.1f %.1f %.1f %.1f %d %d", std::min(a, b), std::max(a, b), g.kind, g.at.x, g.at.y, g.at.z, g.width, swap ? g.bToA : g.aToB, swap ? g.aToB : g.bToA));
		}
		std::sort(gates.begin(), gates.end());
	}
};

static bool SamePlain(const Plain &a, const Plain &b, std::string &why)
{
	if (a.cells.size() != b.cells.size()) { why = Fmt("%d cells and %d", (int)a.cells.size(), (int)b.cells.size()); return false; }
	int diff = 0, first = -1, areas = 0;
	for (size_t i = 0; i < a.cells.size(); i++)
	{
		if (!a.cells[i].Same(b.cells[i])) { diff++; if (first < 0) first = (int)i; }
		if (a.area[i] != b.area[i]) areas++;
	}
	if (diff)
	{
		const Plain::C &p = a.cells[first], &q = b.cells[first];
		why = Fmt("%d cells differ, the first at square %d %d, height %.0f (and %d %d, %.0f), in its", diff, p.gx, p.gy, p.z, q.gx, q.gy, q.z);
		if (p.gx != q.gx || p.gy != q.gy || p.z != q.z || p.high != q.high) why += " place";
		if (p.cell.ox != q.cell.ox || p.cell.oy != q.cell.oy) why += " point";
		if (p.cell.room != q.cell.room) why += " room";
		if (p.cell.head != q.cell.head) why += " head";
		if (p.cell.flags != q.cell.flags) why += " flags";
		if (p.cell.sector != q.cell.sector) why += " sector";
		if (p.links != q.links) why += " links";
		if (p.fars != q.fars) why += " far-links";
		if (p.cover != q.cover) why += Fmt(" cover (%06x and %06x)", p.cover, q.cover);
		return false;
	}
	if (areas) { why = Fmt("the cells are the same but %d of them are in another area", areas); return false; }
	if (a.gates != b.gates) { why = Fmt("cells and areas are the same, the gates are not (%d and %d)", (int)a.gates.size(), (int)b.gates.size()); for (size_t i = 0; i < a.gates.size() && i < b.gates.size(); i++) if (a.gates[i] != b.gates[i]) { why += ": " + a.gates[i] + " and " + b.gates[i]; break; } return false; }
	return true;
}

//==========================================================================
//
// The invariants
//
//==========================================================================

static void CheckSameEverywhere(const World &w, uint64_t want, int wantTics)
{
	struct { const char *name; ParallelFn fn; int threads; } ways[] =
		{ { "no loop given", nullptr, 1 }, { "backwards", Backwards, 1 }, { "1 thread", OnThreads, 1 }, { "4 threads", OnThreads, 4 }, { "16 threads", OnThreads, 16 } };
	Tally t("the same Hash and the same tic of Ready, however the loop is run");
	for (auto &x : ways)
	{
		pool.Size(x.threads);
		Run r;
		bool ok = r.Build(w, x.fn);
		uint64_t h = ok ? r.m.Hash() : 0;
		t.Add(ok && h == want && r.readyTics == wantTics, Fmt("%s: %016llx, ready at tic %d; in order %016llx, tic %d", x.name, (unsigned long long)h, r.readyTics, (unsigned long long)want, wantTics));
	}
	pool.Size(1);
}

static void CheckTables(const Run &r)
{
	const Map &m = r.m;
	Tally t("every number in the tables leads somewhere");
	int n = (int)m.cells.size();
	t.Add(m.farFirst.size() == m.cells.size() && m.farNext.size() == m.fars.size(), "farFirst or farNext has another length than cells or fars");
	t.Add(m.cover.size() == m.cells.size(), "cover has another length than cells");
	for (int i : r.Living())
	{
		const Cell &c = m.cells[i];
		bool ok = c.sector >= 0 && c.sector < (int)m.world->sectors.size() && c.area >= NONE && c.area < (int)m.areas.size() && c.room >= 16 && c.room <= 64;
		for (int d = 0; d < 8; d++)
		{
			if (c.link[d] == NONE) continue;
			ok = ok && r.Alive(c.link[d]) && c.kind[d] != LK_NONE && c.kind[d] <= LK_DOOR && c.kind[d] != LK_JUMP;
			if (ok) ok = m.cells[c.link[d]].gx == c.gx + DX[d] && m.cells[c.link[d]].gy == c.gy + DY[d];
		}
		t.Add(ok, Fmt("cell %d %s", i, At3(m.At(i)).c_str()));
	}
	for (size_t i = 0; i < m.fars.size(); i++)
	{
		const Far1 &f = m.fars[i];
		if (f.kind == LK_NONE || f.from == NONE) continue;
		t.Add(r.Alive(f.from) && r.Alive(f.to) && f.line >= NONE && f.line < (int)m.world->lines.size(), Fmt("far link %d", (int)i));
	}
	for (size_t i = 0; i < m.areas.size(); i++)
	{
		const Area &a = m.areas[i];
		bool ok = a.cells == 0 || (r.Alive(a.midCell) && m.cells[a.midCell].area == (int)i);
		for (int g : a.gates) ok = ok && g >= 0 && g < (int)m.gates.size() && (m.gates[g].a == (int)i || m.gates[g].b == (int)i);
		t.Add(ok, Fmt("area %d", (int)i));
	}
	for (size_t i = 0; i < m.gates.size(); i++)
	{
		const Gate &g = m.gates[i];
		if (g.a == NONE && g.b == NONE) continue;
		t.Add(g.a >= 0 && g.b >= 0 && g.a < (int)m.areas.size() && g.b < (int)m.areas.size() && g.a != g.b && r.Alive(g.cellA) && r.Alive(g.cellB) && (g.aToB || g.bToA), Fmt("gate %d", (int)i));
	}
	(void)n;
}

static void CheckCells(const Run &r, const SlowSim &sim)
{
	Tally in("no cell is in the void"), stand("a body can stand on every cell, at its height");
	for (int i : r.Living())
	{
		V3 p = r.m.At(i);
		const Cell &c = r.m.cells[i];
		int s = sim.L.SectorAt(p.x, p.y);
		in.Add(s >= 0 && s == c.sector, Fmt("cell %d %s: in sector %d, it says %d", i, At3(p).c_str(), s, c.sector));
		if (s < 0) continue;
		Fit f = sim.BoxAt(p.x, p.y, p.z, BODY_R, BODY_H, 1, MOVERS_FREE);
		stand.Add(f.ok && std::fabs(f.floor - p.z) < 1.01, Fmt("cell %d %s: %s, floor %.1f", i, At3(p).c_str(), f.ok ? "another height" : f.why, f.floor));
	}
}

static void CheckLinks(const Run &r, const SlowSim &sim, Dice &dice)
{
	Tally walk("every walk link can be walked"), drop("every drop can be dropped down"), climb("every climb can be climbed"), door("every door link can be walked with the door open");
	std::vector<int> all = r.Living();
	int most = 40000;		// cells looked at; on a bigger map a fair sample
	Body b, all4; all4.climb = CLIMB; all4.jump = GAP; all4.keysAll = true;
	for (int k = 0; k < std::min(most, (int)all.size()); k++)
	{
		int i = (int)all.size() <= most ? all[k] : all[dice.Below((int)all.size())];
		const Cell &c = r.m.cells[i];
		for (int d = 0; d < 8; d++)
		{
			if (!r.Alive(c.link[d]) || !r.m.LinkOpen(i, d, all4)) continue;		// one that nobody may use is nobody's trouble
			V3 from = r.m.At(i), to = r.m.At(c.link[d]);
			int kind = c.kind[d];
			// A link has one kind. A walk that leads through a door has to say door; a climb or a drop beside one cannot say both.
			unsigned mode = kind == LK_WALK ? LIFTS_BOTH : MOVERS_FREE;
			Walked w = sim.WalkTo(from, to, b, kind == LK_CLIMB ? CLIMB : STEP, mode);
			const char *why = w.why;
			bool ok = w.ok;
			if (ok && kind == LK_WALK && w.fell > STEP + 0.1) { ok = false; why = "it falls further than a step"; }
			if (!ok && kind == LK_WALK && !w.ok && sim.WalkTo(from, to, b, STEP, MOVERS_FREE).ok) why = "a shut door on a link that says walk";
			(kind == LK_WALK ? walk : kind == LK_DROP ? drop : kind == LK_CLIMB ? climb : door).Add(ok, Fmt("cell %d %s to %s: %s at %s", i, At3(from).c_str(), At3(to).c_str(), why, At3(w.at).c_str()),
				!w.ok && Nearly(b, [&](const Body &x) { return sim.WalkTo(from, to, x, kind == LK_CLIMB ? CLIMB : STEP, mode).ok; }));
		}
	}
}

static void CheckStand(const Run &r, const SlowSim &sim, Dice &dice)
{
	const World &w = sim.L.world;
	Tally now("StandAt is what the slow body says, as things are now"), open("StandAt is what the slow body says, doors open"), prop("StandAt beside pillars and the like");
	int slopes = 0, lifts = 0;
	std::vector<int> all = r.Living();
	static const double sizes[3][2] = { { 16, 56 }, { 30, 56 }, { 64, 110 } };
	for (int k = 0; k < 20000; k++)
	{
		double x, y;
		if (k % 2 && !all.empty()) { V3 p = r.m.At(all[dice.Below((int)all.size())]); x = p.x + dice.Real(-40, 40); y = p.y + dice.Real(-40, 40); }
		else { x = dice.Real(w.minx - 10, w.maxx + 10); y = dice.Real(w.miny - 10, w.maxy + 10); }
		int s = sim.L.SectorAt(x, y);
		double z = s < 0 ? 0 : w.sectors[s].floor.Z(x, y) + dice.Real(-40, 140);
		const double *size = sizes[dice.Below(3)];
		bool isNow = dice.Below(3) != 0;
		Fit f = sim.BoxAt(x, y, z, size[0], size[1], STEP, isNow ? NOW : MOVERS_FREE);
		if (f.onSlope) { slopes++; continue; }
		if (!isNow && f.onLift) { lifts++; continue; }
		Map::Stand a = r.m.StandAt(x, y, z, size[0], size[1], STEP, isNow);
		auto same = [&](const Fit &g) { return a.ok == g.ok && (!a.ok || (std::fabs(a.z - g.floor) < 0.1 && std::fabs(a.ceil - g.ceil) < 0.1 && a.sector == g.sector)); };
		bool ok = same(f);
		// An edge that is touched by less than a hair may fairly count or not.
		for (int i = 0; i < 27 && !ok; i++) ok = same(sim.BoxAt(x + (i % 3 - 1) * 0.02, y + (i / 3 % 3 - 1) * 0.02, z + (i / 9 - 1) * 0.02, size[0], size[1], STEP, isNow ? NOW : MOVERS_FREE));
		(f.nearProp ? prop : isNow ? now : open).Add(ok, Fmt("%.3f %.3f from %.1f, radius %.0f: %s %.1f to %.1f sector %d; slow: %s %.1f to %.1f sector %d", x, y, z, size[0],
			a.ok ? "stands" : "does not", a.z, a.ceil, a.sector, f.ok ? "stands" : f.why, f.floor, f.ceil, f.sector));
	}
	if (slopes) Note(Fmt("%d of these points were on slopes, where the header does not say which corner counts: left out", slopes));
	if (lifts) Note(Fmt("%d were on lifts at both heights: left out here, tried below", lifts));
}

// Straight is what every way is pulled tight with: if it cuts a corner, so does everybody.
static void CheckStraight(const Run &r, const SlowSim &sim, Dice &dice)
{
	std::vector<int> all = r.Living();
	if (all.empty()) return;
	Tally yes("where Straight says yes the slow body gets there");
	int no = 0, could = 0;
	static const double sizes[3][2] = { { 16, 56 }, { 30, 56 }, { 40, 100 } };
	for (int k = 0; k < 6000; k++)
	{
		V3 a = r.m.At(all[dice.Below((int)all.size())]), b = a;
		for (int i = 0; i < 40; i++) { b = r.m.At(all[dice.Below((int)all.size())]); if (std::hypot(a.x - b.x, a.y - b.y) < 600) break; }
		Body body; const double *size = sizes[k % 3];
		body.radius = size[0]; body.height = size[1];
		bool now = k & 1, got = r.m.Straight(a, b, body, now);
		// Who begins where he does not fit is let off by the core: he is where he is. A wide body stands on higher ground than a cell says.
		if (!sim.BoxAt(a.x, a.y, a.z, size[0], size[1], STEP, now ? NOW : MOVERS_FREE).ok) continue;
		Walked w = sim.Walk(a, b, body, STEP, now ? NOW : MOVERS_FREE);
		for (unsigned lift : { (unsigned)LIFT_NEARER, (unsigned)LIFT_GOAL }) if (!w.ok && !now) w = sim.Walk(a, b, body, STEP, MOVERS_FREE | lift);
		bool ok = w.ok && std::fabs(w.at.z - b.z) <= 2 * STEP + 0.1 && w.fell <= STEP + 0.1;
		if (got) yes.Add(ok, Fmt("%s to %s, radius %.0f%s: %s at %s", At3(a).c_str(), At3(b).c_str(), size[0], now ? "" : ", movers free", w.ok ? "a fall or another height" : w.why, At3(w.at).c_str()), !ok && Nearly(body, [&](const Body &x) { Walked o = sim.Walk(a, b, x, STEP, now ? NOW : MOVERS_FREE); return o.ok && o.fell <= STEP + 0.1; }));
		else { no++; if (ok) could++; }
	}
	Note(Fmt("%d times Straight said no, and %d of those the slow body could have done", no, could));
}

static void CheckRays(const Run &r, const SlowSim &sim, Dice &dice)
{
	std::vector<int> all = r.Living();
	if (all.empty()) return;
	Tally sight("Ray is what the slow ray says, for sight"), shot("Ray is what the slow ray says, for shots");
	for (int k = 0; k < 4000; k++)
	{
		V3 a = r.m.At(all[dice.Below((int)all.size())]), b;
		for (int i = 0; i < 20; i++) { b = r.m.At(all[dice.Below((int)all.size())]); if (std::hypot(a.x - b.x, a.y - b.y) < 1500) break; }
		a.x += dice.Real(-3, 3); a.y += dice.Real(-3, 3); a.z += dice.Real(10, 50);
		b.x += dice.Real(-3, 3); b.y += dice.Real(-3, 3); b.z += dice.Real(10, 50);
		bool s = k & 1, got = r.m.Ray(a, b, s);
		(s ? shot : sight).Add(sim.RayMayBe(a, b, s, got), Fmt("%s to %s: it says %s", At3(a).c_str(), At3(b).c_str(), got ? "clear" : "blocked"));
	}
}

// The core's own links, followed as plainly as can be: where can he get at all?
static std::vector<uint8_t> Flood(const Run &r, int from, const Body &b)
{
	const Map &m = r.m;
	std::vector<uint8_t> seen(m.cells.size(), 0);
	if (!r.Alive(from)) return seen;
	std::vector<int> open = { from };
	seen[from] = 1;
	for (size_t k = 0; k < open.size(); k++)
	{
		int i = open[k];
		auto go = [&](int j) { if (r.Alive(j) && !seen[j] && m.Fits(j, b)) { seen[j] = 1; open.push_back(j); } };
		for (int d = 0; d < 8; d++) if (m.cells[i].link[d] != NONE && m.LinkOpen(i, d, b)) go(m.cells[i].link[d]);
		if (i < (int)m.farFirst.size()) for (int f = m.farFirst[i], n = 0; f >= 0 && f < (int)m.fars.size() && n < 100000; f = m.farNext[f], n++) if (m.FarOpen(m.fars[f], b)) go(m.fars[f].to);
	}
	return seen;
}

static void CheckWays(Run &r, const SlowSim &sim, Dice &dice)
{
	std::vector<int> all = r.Living();
	if (all.empty()) return;
	Tally follow("every way found can be walked to its end"), there("a way is found if and only if the links lead there"), part("a way in part can be walked too"), end("a way ends where it was asked to");
	int worst = 0; double ms = r.worstAfter; r.worstAfter = 0;
	for (int k = 0; k < 8; k++)
	{
		Body b;
		if (k & 1) { b.climb = CLIMB; b.jump = GAP; }
		if (k & 2) b.keysAll = true;
		if (k == 4) { b.doors = b.lifts = b.teleports = false; }
		if (k == 6) { b.radius = 30; b.monster = true; }
		// Nobody stands inside a shut door or under a lift that is up: he begins where one can be now.
		auto good = [&](int c) { V3 p = r.m.At(c); Fit f = sim.BoxAt(p.x, p.y, p.z, b.radius, b.height, STEP, NOW); return r.m.Fits(c, b) && f.ok && std::fabs(f.floor - p.z) < 2; };
		int from = all[dice.Below((int)all.size())];
		for (int i = 0; i < 1000 && !good(from); i++) from = all[dice.Below((int)all.size())];
		if (!good(from)) continue;
		std::vector<uint8_t> can = Flood(r, from, b);
		std::vector<int> goals, tickets, asked;
		for (int i = 0; i < 16; i++)
		{
			int to = all[dice.Below((int)all.size())];
			for (int n = 0; n < 200 && (!r.m.Fits(to, b) || (i % 4 && !can[to])); n++) to = all[dice.Below((int)all.size())];	// most of them to places he can get to
			if (!r.m.Fits(to, b)) continue;
			Query q; q.from = r.m.At(from); q.to = r.m.At(to); q.body = b;
			static const uint32_t moods[4] = { MOOD_QUICK, MOOD_UNSEEN, MOOD_SAFE | MOOD_WIDE, MOOD_APART };
			q.mood = moods[i % 4];
			if (q.mood & MOOD_UNSEEN) q.eyes.push_back(r.m.At(all[dice.Below((int)all.size())]));
			goals.push_back(to); asked.push_back(r.tic); tickets.push_back(r.m.AskWay(q));
		}
		r.held = tickets;
		for (size_t i = 0; i < tickets.size(); i++)
		{
			Way w = r.Wait(tickets[i], 20000);
			worst = std::max(worst, r.tic - asked[i]);
			V3 a = r.m.At(from), z = r.m.At(goals[i]);
			std::string name = Fmt("body %d, %s to %s: ", k, At3(a).c_str(), At3(z).c_str());
			there.Add(Reached(w) == (can[goals[i]] != 0), name + StateName(w.state) + (w.partial ? " in part" : "") + (can[goals[i]] ? ", and the links do lead there" : ", and no links lead there"));
			if (w.state != WAY_FOUND && !(w.partial && !w.steps.empty())) continue;
			Walked f = sim.Follow(a, w, b);
			(w.partial ? part : follow).Add(f.ok, name + f.why + " at " + At3(f.at), !f.ok && Nearly(b, [&](const Body &x) { return sim.Follow(a, w, x).ok; }));
			if (f.ok && !w.partial) end.Add(std::hypot(f.at.x - z.x, f.at.y - z.y) < CELL * 1.5 && std::fabs(f.at.z - z.z) < STEP + 1, name + "ends at " + At3(f.at));
		}
		r.held.clear();
	}
	Note(Fmt("the longest wait for a way was %d tics (sixteen asked at a time), the worst tic meanwhile %.2f ms", worst, r.worstAfter));
	r.worstAfter = std::max(ms, r.worstAfter);
}

// The place one stands to work an exit line.
static bool BesideLine(const Level &L, const SlowSim &sim, int line, V3 &out)
{
	const Line &l = L.world.lines[line];
	double dx = l.x2 - l.x1, dy = l.y2 - l.y1, len = std::hypot(dx, dy);
	if (len == 0) return false;
	for (double side : { 1., -1. }) for (double away : { 17., 24., 32., 48. }) for (double along : { 0.5, 0.25, 0.75 })
	{
		double x = l.x1 + dx * along + dy / len * away * side, y = l.y1 + dy * along - dx / len * away * side;
		int s = L.SectorAt(x, y);
		if (s < 0) continue;
		double z = L.world.sectors[s].floor.Z(x, y);
		if (sim.BoxAt(x, y, z, BODY_R, BODY_H, STEP, MOVERS_FREE).ok) { out = { x, y, z }; return true; }
	}
	return false;
}

enum EExit { EX_REACHED, EX_NOSTART, EX_NOEXIT, EX_NOWAY, EX_BADWAY };
static EExit TryExit(const Level &L, Run &r, std::string &more)
{
	SlowSim sim(L);
	if (!L.hasStart) { more = "it has no player start"; return EX_NOSTART; }
	if (L.exits.empty()) { more = "it has no exit line (a boss or a script ends it)"; return EX_NOEXIT; }
	Body b; b.keysAll = true;
	int tried = 0;
	Way nearest;
	for (int e : L.exits)
	{
		V3 to;
		if (!BesideLine(L, sim, e, to)) continue;
		tried++;
		Way w = r.Ask(L.start, to, b, 48);
		if (!Reached(w))
		{
			more = Fmt("line %d at %s: ", e, At3(to).c_str());
			more += w.steps.empty() ? std::string(StateName(w.state)) : "the nearest he can get is " + At3(w.steps.back().at);
			continue;
		}
		Walked f = sim.Follow(L.start, w, b);
		if (!f.ok) { more = Fmt("line %d: a way of %.0f units was found but %s at %s", e, w.length, f.why, At3(f.at).c_str()) + (Nearly(b, [&](const Body &x) { return sim.Follow(L.start, w, x).ok; }) ? " (a corner cut by less than 4 units)" : ""); return EX_BADWAY; }
		more = Fmt("line %d, %.0f units, %d steps", e, w.length, (int)w.steps.size());
		return EX_REACHED;
	}
	if (!tried) more = "nobody can stand beside its exit line as the map begins";
	return EX_NOWAY;
}

static bool CheckExit(const WadFile *wad, int mapLump, const Level &L, Run &r, bool quiet)
{
	std::string more;
	EExit e = TryExit(L, r, more);
	if (e == EX_REACHED) { if (!quiet) Say(true, "from the start to the exit", more); return true; }
	if (e == EX_NOSTART || e == EX_NOEXIT) { if (!quiet) Note("from the start to the exit: " + more); return true; }
	// Why not? A second map in which every switch has been thrown tells.
	std::string reason;
	if (e == EX_NOWAY && wad && L.farMovers > 0)
	{
		Level all; std::string err, m2;
		if (LoadLevel(*wad, mapLump, all, true, err))
		{
			Run r2;
			if (r2.Build(all.world, OnThreads, 1) && TryExit(all, r2, m2) == EX_REACHED) reason = Fmt("a switch or a trigger far from its door or lift stands between (%d such on the map)", L.farMovers);
		}
	}
	bool fair = !reason.empty();
	if (!fair && e == EX_NOWAY && L.floorSpecials > 0) { reason = Fmt("not found out; %d lines of the map move floors for good, which may be it", L.floorSpecials); fair = true; }
	if (!fair && e == EX_NOWAY && L.name == "MAP32") for (const Thing &t : L.things) if (t.type == 72) { reason = "the engine opens a door of this map when the last Keen is dead (A_KeenDie), which no line says"; fair = true; break; }
	if (fair) Note("from the start to the exit: NOT REACHED, " + more + ". Why: " + reason);
	else Say(false, "from the start to the exit", more + (e == EX_NOWAY ? ". Why: nothing on the map explains it" : ""));
	return false;
}

static void CheckMovers(Level &L, Run &r, const SlowSim &sim)
{
	const Map &m = r.m;
	Tally doors("opening a door changes the answers and no cell"), lifts("lowering a lift changes the answers and no cell");
	std::vector<int> at(L.world.sectors.size(), NONE);
	for (int i : r.Living())		// a cell squarely on the door or lift: its box touches nothing else that moves
	{
		int s = m.cells[i].sector;
		if (s < 0 || at[s] != NONE || L.world.sectors[s].mover == MV_NONE) continue;
		V3 p = m.At(i);
		if (L.world.sectors[s].mover == MV_LIFT && std::fabs(p.z - L.world.sectors[s].restZ) > 1) continue;
		Fit f = sim.BoxAt(p.x, p.y, p.z, BODY_R, BODY_H, 1, MOVERS_FREE);
		if (f.ok && (int)f.doors.size() + f.lifts <= 1) at[s] = i;
	}
	int done = 0;
	for (int s = 0; s < (int)at.size() && done < 40; s++)
	{
		if (at[s] == NONE) continue;
		done++;
		Sector &sec = L.world.sectors[s];
		Sector was = sec;
		V3 p = m.At(at[s]);
		int version = m.version;
		size_t cells = m.cells.size();
		Cell cell = m.cells[at[s]];
		Map::Stand a = m.StandAt(p.x, p.y, p.z, BODY_R, BODY_H, STEP, true);
		if (sec.mover == MV_DOOR)
		{
			if (a.ok) { sec = was; continue; }		// it is open far enough already
			sec.moving = true; r.Tick(3);
			sec.ceil = FlatPlane(was.openZ); r.Tick(3); sec.moving = false; r.Tick(3);
			Map::Stand b = m.StandAt(p.x, p.y, p.z, BODY_R, BODY_H, STEP, true);
			doors.Add(b.ok && m.version == version && m.cells.size() == cells && m.cells[at[s]].link[0] == cell.link[0] && m.CellAt(p) == at[s],
				Fmt("sector %d at %s: %s", s, At3(p).c_str(), !b.ok ? "still shut to StandAt" : m.version != version ? "the floor was built again" : "the cells changed"));
		}
		else
		{
			sec.floor = FlatPlane(was.openZ); r.Tick(5);
			Map::Stand b = m.StandAt(p.x, p.y, was.openZ, BODY_R, BODY_H, 1, true);
			Map::Stand c = m.StandAt(p.x, p.y, was.openZ, BODY_R, BODY_H, 1, false);
			Fit f = sim.BoxAt(p.x, p.y, was.openZ, BODY_R, BODY_H, 1, NOW);
			lifts.Add(a.ok && std::fabs(a.z - was.restZ) < 1 && b.ok == f.ok && (!b.ok || std::fabs(b.z - f.floor) < 1) && (c.ok == f.ok || !IsFlat(sec.ceil)) && m.version == version && m.cells.size() == cells,
				Fmt("sector %d at %s: up %d at %.0f, down %d at %.0f (slow %s), both heights %d, built again %d", s, At3(p).c_str(), a.ok, a.z, b.ok, b.z, f.ok ? "stands" : f.why, c.ok, m.version - version));
		}
		sec = was;
	}
	r.Tick(3);
}

static void CheckRebuild(Level &L, Run &r)
{
	Tally same("a floor lowered for good ends as a map that was built so"), back("...and raised again it is the first map"), local("...and only what is near is built again");
	std::vector<int> count(L.world.sectors.size(), 0);
	for (int i : r.Living()) if (r.m.cells[i].sector >= 0) count[r.m.cells[i].sector]++;
	Plain first(r);
	int done = 0;
	for (int s = 0; s < (int)count.size() && done < 3; s++)
	{
		Sector &sec = L.world.sectors[s];
		if (count[s] < 4 || sec.mover != MV_NONE || !IsFlat(sec.floor) || !sec.slabs.empty()) continue;
		double x1 = 1e9, y1 = 1e9, x2 = -1e9, y2 = -1e9;
		bool alone = true;
		for (int i : L.secLines[s])
		{
			const Line &l = L.world.lines[i];
			x1 = std::min({ x1, l.x1, l.x2 }); x2 = std::max({ x2, l.x1, l.x2 }); y1 = std::min({ y1, l.y1, l.y2 }); y2 = std::max({ y2, l.y1, l.y2 });
			for (int o : { l.front, l.back }) if (o >= 0 && L.world.sectors[o].mover != MV_NONE) alone = false;	// a door's height hangs on its neighbours: the bridge's business
		}
		if (!alone || x2 - x1 > 1500 || y2 - y1 > 1500) continue;
		done++;
		Plane was = sec.floor;
		std::vector<Cell> old = r.m.cells;
		sec.floor = FlatPlane(was.Z(0, 0) - 40);
		int before = r.tic;
		r.m.SectorChanged(s);
		bool settled = r.Settle();
		int tics = r.tic - before - 60;
		Run fresh;
		bool built = fresh.Build(L.world, OnThreads);
		std::string why = "it did not come to rest";
		bool ok = settled && built && SamePlain(Plain(r), Plain(fresh), why);
		same.Add(ok, Fmt("sector %d (%.0f %.0f to %.0f %.0f): ", s, x1, y1, x2, y2) + why);

		double reach = 2 * CHUNK * CELL + GAP;
		long moved = 0, far = 0;
		for (size_t i = 0; i < old.size() && i < r.m.cells.size(); i++)
		{
			const Cell &a = old[i], &b = r.m.cells[i];
			if (a.gx == INT16_MIN || a.sector < 0) continue;
			// Where it was: its square is counted from where the core likes, so by the point the new map gives to it, if it is there.
			if (b.gx == INT16_MIN) { continue; }
			V3 p = r.m.At((int)i);
			if (p.x > x1 - reach && p.x < x2 + reach && p.y > y1 - reach && p.y < y2 + reach) continue;
			far++;
			if (a.gx != b.gx || a.gy != b.gy || a.z != b.z || memcmp(a.link, b.link, sizeof a.link) || memcmp(a.kind, b.kind, sizeof a.kind)) moved++;
		}
		if (far) local.Add(moved == 0, Fmt("sector %d: %ld of %ld cells far from it got other numbers or links", s, moved, far));
		Note(Fmt("sector %d lowered: at rest again after %d tics", s, tics));

		sec.floor = was;
		r.m.SectorChanged(s);
		settled = r.Settle();
		why = "it did not come to rest";
		ok = settled && SamePlain(Plain(r), first, why);
		back.Add(ok, Fmt("sector %d: ", s) + why);
	}
}

static double Turn(double a) { while (a > 180) a -= 360; while (a < -180) a += 360; return a; }

// Is a spot what was asked for? Asked of the slow ray and of nothing else.
static std::string SpotWrong(const Run &r, const SlowSim &sim, const SpotQuery &q, const Spot &s)
{
	auto up = [](V3 p, double h) { p.z += h; return p; };
	if (!r.Alive(s.cell)) return "no such cell";
	double d = std::hypot(s.at.x - q.around.x, s.at.y - q.around.y), aim = std::hypot(s.at.x - q.aim.x, s.at.y - q.aim.y);
	if (d > q.furthest + CELL || d < q.nearest - CELL) return Fmt("%.0f units off, asked for %.0f to %.0f", d, q.nearest, q.furthest);
	bool aims = q.aimLo > 0 || q.aimHi < 100000 || (q.want & SP_SEES) || q.angleLo >= 0;
	if (aims && (aim < q.aimLo - CELL || aim > q.aimHi + CELL)) return Fmt("%.0f units from the aim, asked for %.0f to %.0f", aim, q.aimLo, q.aimHi);
	Fit f = sim.BoxAt(s.at.x, s.at.y, s.at.z, q.body.radius, q.body.height, STEP, MOVERS_FREE);
	if (!f.ok) return std::string("nobody can stand there: ") + f.why;
	if (q.notArea != NONE && r.m.cells[s.cell].area == q.notArea) return "in the area he was to keep out of";
	if ((q.want & SP_NOHURT) && f.sector >= 0 && sim.L.world.sectors[f.sector].hurts) return "on a floor that harms";
	if ((q.want & SP_COVER) && s.cover == CV_NONE && !q.foes.empty()) return "covered, it says, by nothing";
	for (auto &foe : q.foes)
	{
		V3 eye = up(foe, EYE);
		if ((q.want & SP_COVER) && !sim.RayMayBe(eye, up(s.at, CROUCH), true, false)) return "a shot from the foe's eyes hits him ducking";
		if ((q.want & SP_COVER) && !(s.cover & CV_LOW) && !sim.RayMayBe(eye, up(s.at, EYE), true, false)) return "corner or wall, it says, and a shot hits him standing";
		if ((q.want & SP_HIDDEN) && !sim.RayMayBe(eye, up(s.at, EYE), false, false)) return "the foe sees him standing";
	}
	if (q.want & SP_SEES)
	{
		V3 from = up((s.cover & CV_CORNER) ? s.peek : s.at, EYE);
		// The header does not say whether `aim` is somebody's feet or his eyes: seeing either will do.
		if (!sim.RayMayBe(from, up(q.aim, EYE), false, true) && !sim.RayMayBe(from, q.aim, false, true)) return "he cannot see the aim from there";
		if ((s.cover & CV_CORNER) && !sim.Walk(s.at, s.peek, q.body, q.body.step, NOW).ok) { Walked f = sim.Walk(s.at, s.peek, q.body, q.body.step, NOW); return "he cannot step to where he is to shoot from, " + At3(s.peek) + ": " + f.why + " at " + At3(f.at); }
	}
	if (q.angleLo >= 0)
	{
		double a = Turn(std::atan2(s.at.y - q.aim.y, s.at.x - q.aim.x) * 57.29577951308232 - q.angleFrom);
		if (std::fabs(a) < q.angleLo - 10 || std::fabs(a) > q.angleHi + 10) return Fmt("%.0f degrees round, asked for %.0f to %.0f", a, q.angleLo, q.angleHi);
	}
	return "";
}

static void CheckSpots(Run &r, const SlowSim &sim, Dice &dice)
{
	std::vector<int> all = r.Living();
	if (all.empty()) return;
	Tally t("every spot found is what was asked for");
	static const uint32_t wants[6] = { SP_COVER, SP_COVER | SP_SEES, SP_HIDDEN, SP_COVER | SP_FREE | SP_NOHURT, SP_SEES, SP_HIDDEN | SP_NOHURT };
	int found = 0, asked = 0, over = 0;
	double worst = 0;
	for (int k = 0; k < 300; k++)
	{
		SpotQuery q;
		q.self = r.m.At(all[dice.Below((int)all.size())]);
		V3 foe = q.self;
		for (int i = 0; i < 50; i++) { foe = r.m.At(all[dice.Below((int)all.size())]); double d = std::hypot(foe.x - q.self.x, foe.y - q.self.y); if (d > 128 && d < 1024) break; }
		q.around = q.self; q.foes.push_back(foe); q.aim = foe; q.want = wants[k % 6]; q.furthest = 512;
		if (k % 5 == 4) { q.angleFrom = dice.Real(-180, 180); q.angleLo = 30; q.angleHi = 150; }
		r.m.costs = {};
		double ms = Ms();
		Spot s = r.m.FindSpot(q);
		worst = std::max(worst, Ms() - ms);
		if (r.m.costs.rays > SPOT_RAYS) over++;
		asked++;
		if (!s.ok) continue;
		found++;
		std::string bad = SpotWrong(r, sim, q, s);
		t.Add(bad.empty(), Fmt("want %u, self %s, foe %s, spot %s cover %d: ", q.want, At3(q.self).c_str(), At3(foe).c_str(), At3(s.at).c_str(), s.cover) + bad);
	}
	Note(Fmt("%d spots found of %d asked for; the slowest answer took %.2f ms", found, asked, worst));
	if (over) Say(false, "FindSpot casts no more rays than SPOT_RAYS", Fmt("%d times it did", over));
}

static void CheckClaims(Run &r)
{
	std::vector<int> all = r.Living();
	if (all.empty()) return;
	Map &m = r.m;
	size_t mid = all.size() / 2;			// not on a lift, whose cell may be under its floor just now, nor in a shut door: there no ray goes
	for (size_t i = 0; i < all.size() && (m.cells[all[mid]].flags & (CF_LIFT | CF_DOOR)); i++) mid = (mid + 1) % all.size();
	V3 p = m.At(all[mid]);
	bool a = m.ClaimSpot(1, 11, p, 50), b = m.ClaimSpot(1, 22, p, 50), again = m.ClaimSpot(1, 11, p, 50), other = m.ClaimSpot(2, 33, p, 50);
	Say(a && !b && again && other, "a claim keeps friends out, not its owner and not another team", Fmt("first %d, friend %d, owner again %d, other team %d", a, b, again, other));
	int who = m.ClaimedBy(1, p, 32);
	r.Tick(30);
	int still = m.ClaimedBy(1, p, 32);
	r.Tick(40);
	int gone = m.ClaimedBy(1, p, 32);
	bool now = m.ClaimSpot(1, 22, p, 50);
	Say(who == 11 && still == 11 && gone == 0 && now, "a claim runs out", Fmt("at once %d, after 30 tics %d, after 70 tics %d, then the friend %d", who, still, gone, now));
	m.Release(1, 22);
	Say(m.ClaimedBy(1, p, 32) == 0, "a claim given up is free");
	m.Release(2, 33);
	int cell = m.CellAt(p), quiet = m.ThreatAt(1, cell);
	V3 near1 = p; near1.x += 1;
	m.AddThreat(1, near1, 512, 500, 40);
	r.Tick();
	int hot = m.ThreatAt(1, cell), foe = m.ThreatAt(2, cell);
	r.Tick(60);
	int cold = m.ThreatAt(1, cell);
	Say(quiet == 0 && hot > 0 && hot <= 1000 && foe == 0 && cold == 0, "a threat is felt by its team alone and passes", Fmt("before %d, during %d, the other team %d, after %d, at ", quiet, hot, foe, cold) + At3(p) + Fmt(" flags %d", cell < 0 ? -1 : m.cells[cell].flags));
	m.AddHurt(1, p, 80);
	r.Tick();
	int hurt = m.ThreatAt(1, cell);
	Say(hurt > 0 && hurt <= 1000, "where one was hurt is remembered", Fmt("%d", hurt));
	m.hurts.clear();
}

static void CheckTickets(Run &r, const Level &L, const SlowSim &sim)
{
	std::vector<int> all = r.Living();
	if (all.empty()) return;
	Map &m = r.m;
	for (int t : { -1, 0x7fffffff, INT_MIN, 123456 }) { m.DropWay(t); m.DropFlank(t); }
	bool ok = !m.GetWay(-1) && !m.GetWay(INT_MAX) && !m.GetWay(INT_MIN) && !m.GetFlank(-1) && !m.GetFlank(INT_MAX) && !m.GetFlank(INT_MIN);
	V3 off = { L.world.maxx + 50000, L.world.maxy + 50000, 0 }, nan = { NAN, NAN, NAN };
	ok = ok && m.CellAt(off) == NONE && m.AreaAt(off) == NONE && m.CellAt(nan) == NONE && !m.StandAt(off.x, off.y, 0, 16, 56, 24, true).ok && !m.StandAt(NAN, 0, 0, 16, 56, 24, true).ok;
	m.At(-1); m.At(INT_MAX); m.ThreatAt(1, -1); m.ThreatAt(1, INT_MAX); m.AreaSees(-1, INT_MAX); m.AreaDistance(-1, INT_MAX, Body());
	m.SectorChanged(-1); m.SectorChanged(INT_MAX);
	m.ClaimSpot(1, 1, off, 10); m.Release(1, 1); m.AddThreat(1, off, 100, 10, 10); m.AddHurt(1, off, 10);
	SpotQuery sq; sq.around = sq.self = off; ok = ok && !m.FindSpot(sq).ok;
	Way lost = r.Ask(off, off, Body());
	ok = ok && !Reached(lost);
	int one = NONE; { Query q; q.from = q.to = m.At(all[0]); one = m.AskWay(q); }
	m.DropWay(one);
	ok = ok && !m.GetWay(one);
	Say(ok, "a bad ticket, a bad number and a place off the map are harmless");

	std::vector<int> many;
	bool full = false;
	V3 home = m.At(all[0]);
	for (int i = 0; i < WAYS_MOST + 20; i++)
	{
		Query q; q.from = m.At(all[0]); q.to = m.At(all[(all.size() - 1) * (size_t)(i % 50) / 50]);
		int t = m.AskWay(q);
		if (t == NONE) full = true; else many.push_back(t);
	}
	Say(full && (int)many.size() <= WAYS_MOST, "no more than WAYS_MOST ways wait", Fmt("%d taken", (int)many.size()));

	// Half of the floor is built again while they wait.
	int s = m.cells[all[all.size() / 2]].sector;
	m.SectorChanged(s);
	Tally t("a ticket lives through a rebuild and its way can be walked");
	r.held = many;
	for (int k : many)
	{
		const Way *there = m.GetWay(k);
		if (!there) { t.Add(false, Fmt("ticket %d is gone", k)); continue; }
		Way w = r.Wait(k, 20000);
		if (w.state != WAY_FOUND && w.state != WAY_NOWAY) { t.Add(false, Fmt("ticket %d: %s", k, StateName(w.state))); continue; }
		if (w.state == WAY_FOUND && !w.steps.empty()) { Walked f = sim.Follow(home, w, Body()); t.Add(f.ok, Fmt("ticket %d: ", k) + f.why + " at " + At3(f.at), !f.ok && Nearly(Body(), [&](const Body &x) { return sim.Follow(home, w, x).ok; })); }
		else t.Add(true);
	}
	r.held.clear();
	r.Settle();
	Query q; q.from = q.to = home;
	int kept = m.AskWay(q), left = m.AskWay(q);
	r.held = { kept };
	r.Tick(400);
	r.held.clear();
	Say(m.GetWay(kept) && !m.GetWay(left), "a ticket nobody looks at is thrown away, and one that is looked at is not");
	m.DropWay(kept);
}

static void CheckLoader(const Level &L, Dice &dice)
{
	long bad = 0, n = 20000;
	V3 where;
	for (long i = 0; i < n; i++)
	{
		double x = dice.Real(L.world.minx, L.world.maxx), y = dice.Real(L.world.miny, L.world.maxy);
		if (L.Cast(x, y, false) != L.Cast(x, y, true)) { if (!bad++) where = { x, y, 0 }; }
	}
	if (bad) Note(Fmt("%ld of %ld points are in one sector seen from the left and in another seen from the right, the first at %.0f %.0f: the map has sectors that are not closed", bad, n, where.x, where.y));
}

static bool CheckLevel(Level &L, const WadFile *wad, int mapLump)
{
	int before = failed;
	printf("%s (%s): %d sectors, %d lines, %d props\n", L.name.c_str(), L.format.c_str(), (int)L.world.sectors.size(), (int)L.world.lines.size(), (int)L.world.props.size());
	fflush(stdout);
	for (size_t i = 0; i < L.notes.size() && i < 5; i++) Note(L.notes[i]);
	Dice dice(L.world.lines.size() * 31 + L.world.sectors.size());
	CheckLoader(L, dice);
	SlowSim sim(L);
	Run r;
	bool ready = r.Build(L.world, InOrder);
	if (!Say(ready, "it gets ready", Fmt("tic %d, %d cells, %d areas, %d gates", r.readyTics, (int)r.Living().size(), (int)r.m.areas.size(), (int)r.m.gates.size()))) return false;
	CheckSameEverywhere(L.world, r.m.Hash(), r.readyTics);
	CheckTables(r);
	CheckCells(r, sim);
	CheckLinks(r, sim, dice);
	CheckStand(r, sim, dice);
	CheckStraight(r, sim, dice);
	CheckRays(r, sim, dice);
	CheckWays(r, sim, dice);
	CheckExit(wad, mapLump, L, r, false);
	CheckMovers(L, r, sim);
	CheckSpots(r, sim, dice);
	CheckClaims(r);
	CheckTickets(r, L, sim);
	CheckRebuild(L, r);
	return failed == before;
}

//==========================================================================
//
// Drawn levels, with the right answers known
//
//==========================================================================

static bool Expect(bool ok, const std::string &what, const Way &w) { return Say(ok, what, ok ? "" : Kinds(w)); }

static void Follows(const SlowSim &sim, const V3 &from, const Way &w, const Body &b, const char *what)
{
	Walked f = sim.Follow(from, w, b);
	Say(Reached(w) && f.ok, std::string(what) + ", walked", f.ok ? "" : f.why + (" at " + At3(f.at)));
}

template<class F> static void Drawn(const char *name, Tiles &t, F asks)
{
	Level L;
	t.Make(L, name);
	printf("drawn: %s\n", name);
	{
		Run r;
		if (!Say(r.Build(L.world, InOrder), "it gets ready")) return;
		SlowSim sim(L);
		asks(L, r, sim);
	}
	CheckLevel(L, nullptr, 0);
}

static void Synth()
{
	Body plain, fit;
	fit.climb = CLIMB; fit.jump = GAP;
	{
		Tiles t; t.size = 64; t.ox = 7; t.oy = 13;		// off the grid on purpose
		t.rows = { "###############", "#aaaaaa#aaaaaa#", "#aaaaaa#aaaaaa#", "#aaaaaaaaaaaaa#", "#aaaaaa#aaaaaa#", "#aaaaaa#aaaaaa#", "###############" };
		t.Add('a', 0, 128);
		Drawn("two rooms and a doorway", t, [&](Level &, Run &r, SlowSim &sim)
		{
			V3 a = t.Mid(2, 1), b = t.Mid(12, 1);
			int aa = r.m.AreaAt(a), ab = r.m.AreaAt(b);
			Say(aa != NONE && ab != NONE && aa != ab, "the rooms are two areas", Fmt("%d and %d", aa, ab));
			bool gate = false;
			for (auto &g : r.m.gates) if (std::hypot(g.at.x - t.Mid(7, 3).x, g.at.y - t.Mid(7, 3).y) < 80 && g.width >= 32 && g.width <= 80) gate = true;
			Say(gate, "there is a gate in the doorway, 64 wide");
			Say(r.m.gates.size() <= 3, "and not many more", Fmt("%d", (int)r.m.gates.size()));
			Way w = r.Ask(a, b, plain);
			Expect(Reached(w), "there is a way", w); Follows(sim, a, w, plain, "the way");
			double straight = 2 * std::hypot(5 * 64, 2 * 64);
			Say(w.length >= straight - 40 && w.length < straight * 1.15, "it is about as long as it must be", Fmt("%.0f, a string would be %.0f", w.length, straight));
			Say(!r.m.Straight(a, b, plain, true) && r.m.Straight(a, t.Mid(2, 5), plain, true), "Straight knows the wall");
			V3 ea = a, eb = b; ea.z = eb.z = EYE;
			Say(!r.m.Ray(ea, eb, false) && r.m.Ray(ea, { t.Mid(2, 5).x, t.Mid(2, 5).y, EYE }, false), "Ray knows the wall");
			Say(r.m.AreaSees(aa, ab), "one room sees some of the other through the doorway");
			int d = r.m.AreaDistance(aa, ab, plain);
			Say(d > 0 && d < 2000 && d != NOWAY, "AreaDistance is a distance", Fmt("%d", d));
		});
	}
	{
		Tiles t; t.size = 64;
		t.rows = { "###########", "#aaaa#bbbb#", "#aaaaDbbbb#", "#aaaa#bbbb#", "###########" };
		t.Add('a', 0, 128); t.Add('b', 0, 128);
		Sector &d = t.Add('D', 0, 0); d.mover = MV_DOOR; d.openZ = 124; d.moverLine = 0;
		auto asks = [&](Level &L, Run &r, SlowSim &sim)
		{
			V3 a = t.Mid(1, 2), b = t.Mid(9, 2);
			int lock = L.world.sectors[t.Num('D')].lock;
			Body who = plain, has = plain;
			if (lock) has.keys = 1u << (lock - 1);
			Way w = r.Ask(a, b, has);
			Expect(Reached(w) && Uses(w, LK_DOOR), "the way leads through the door and says so", w); Follows(sim, a, w, has, "the way");
			if (lock)
			{
				w = r.Ask(a, b, who); Expect(!Reached(w), "without the key there is none", w);
				who.keys = ~has.keys; w = r.Ask(a, b, who); Expect(!Reached(w), "nor with the other keys", w);
				who.keys = 0; who.keysAll = true; w = r.Ask(a, b, who); Expect(Reached(w), "with all keys there is", w);
			}
			who = has; who.doors = false;
			w = r.Ask(a, b, who); Expect(!Reached(w), "who opens no doors has none", w);
			V3 ea = a, eb = b; ea.z = eb.z = EYE;
			bool shut = r.m.Ray(ea, eb, false), walk = r.m.Straight(a, b, has, true), free = r.m.Straight(a, b, has, false);
			Sector &door = L.world.sectors[t.Num('D')];
			Plane was = door.ceil; door.ceil = FlatPlane(124); r.Tick(2);
			Say(!shut && !walk && free && r.m.Ray(ea, eb, false) && r.m.Straight(a, b, has, true), "shut it stops sight and body, open neither", Fmt("%d %d %d", shut, walk, free));
			door.ceil = was; r.Tick(2);
		};
		Drawn("a door", t, asks);
		t.defs[2].sec.lock = 2;
		Drawn("a locked door", t, asks);
	}
	{
		Tiles t; t.size = 64;
		t.rows = { "###########", "#aaaa#bbbb#", "#aaaaLbbbb#", "#aaaaLbbbb#", "#aaaa#bbbb#", "###########" };
		t.Add('a', 0, 256); t.Add('b', 128, 256);
		Sector &d = t.Add('L', 128, 256); d.mover = MV_LIFT; d.openZ = 0; d.restZ = 128; d.moverLine = 0;
		Drawn("a lift", t, [&](Level &, Run &r, SlowSim &sim)
		{
			V3 a = t.Mid(1, 2), b = t.Mid(9, 2, 128);
			Way w = r.Ask(a, b, plain);
			Expect(Reached(w) && Uses(w, LK_LIFT), "up by the lift", w); Follows(sim, a, w, plain, "up");
			Way down = r.Ask(b, a, plain);
			Expect(Reached(down), "and down again", down); Follows(sim, b, down, plain, "down");
			Body none = plain; none.lifts = false;
			w = r.Ask(a, b, none); Expect(!Reached(w), "who rides no lifts does not get up", w);
			none.drop = 64; w = r.Ask(b, a, none); Expect(!Reached(w), "nor down, if he does not jump off either", w);
		});
	}
	{
		Tiles t; t.size = 64;
		t.rows = { "###########", "#aaaaabbbb#", "#aaaaabbbb#", "#aaaaabbbb#", "###########" };
		t.Add('a', 0, 256); t.Add('b', 48, 256);
		Drawn("a ledge", t, [&](Level &, Run &r, SlowSim &sim)
		{
			V3 a = t.Mid(1, 2), b = t.Mid(9, 2, 48);
			Way w = r.Ask(a, b, plain); Expect(!Reached(w), "48 is too high a step", w);
			w = r.Ask(a, b, fit); Expect(Reached(w) && Uses(w, LK_CLIMB), "a climber pulls himself up", w); Follows(sim, a, w, fit, "up");
			w = r.Ask(b, a, plain); Expect(Reached(w) && Uses(w, LK_DROP), "down one drops", w); Follows(sim, b, w, plain, "down");
			Body careful = plain; careful.drop = 24;
			w = r.Ask(b, a, careful); Expect(!Reached(w), "who drops no further than a step does not", w);
			Say(r.m.AreaAt(a) != r.m.AreaAt(b), "above and below are two areas");
		});
	}
	{
		Tiles t; t.size = 64;
		t.rows = { "############", "#aaaappaaaa#", "#aaaappaaaa#", "#aaaappaaaa#", "############" };
		t.Add('a', 0, 256); t.Add('p', -200, 256);
		Drawn("a gap 128 wide", t, [&](Level &, Run &r, SlowSim &sim)
		{
			V3 a = t.Mid(1, 2), b = t.Mid(10, 2);
			Way w = r.Ask(a, b, plain); Expect(!Reached(w), "who does not jump does not get over", w);
			Body j = plain; j.jump = GAP;
			w = r.Ask(a, b, j); Expect(Reached(w) && Uses(w, LK_JUMP), "who jumps 160 does", w); Follows(sim, a, w, j, "over");
			j.jump = 100; w = r.Ask(a, b, j); Expect(!Reached(w), "who jumps 100 does not", w);
		});
	}
	{
		Tiles t; t.size = 64;
		t.rows = { "#########", "###uuu###", "###uuu###", "#hhsssii#", "#hhsssii#", "###uuu###", "###uuu###", "#########" };
		t.Add('u', 0, 256); t.Add('h', 112, 256); t.Add('i', 112, 256);
		Sector &s = t.Add('s', 0, 256); s.slabs.push_back({ FlatPlane(96), FlatPlane(112), false });
		Drawn("a bridge", t, [&](Level &, Run &r, SlowSim &sim)
		{
			V3 a = t.Mid(1, 3, 112), b = t.Mid(7, 3, 112), c = t.Mid(4, 1), d = t.Mid(4, 6);
			Way w = r.Ask(a, b, plain);
			bool high = true; for (auto &x : w.steps) if (x.at.z < 111) high = false;
			Expect(Reached(w) && high, "over it, all the way at its height", w); Follows(sim, a, w, plain, "over");
			w = r.Ask(c, d, plain);
			bool low = true; for (auto &x : w.steps) if (x.at.z > 1) low = false;
			Expect(Reached(w) && low, "under it", w); Follows(sim, c, w, plain, "under");
			V3 on = t.Mid(4, 3, 112), under = t.Mid(4, 3, 0);
			int c1 = r.m.CellAt(on), c2 = r.m.CellAt(under);
			Say(r.Alive(c1) && r.Alive(c2) && c1 != c2 && std::fabs(r.m.At(c1).z - 112) < 1 && std::fabs(r.m.At(c2).z) < 1, "one place, two floors", Fmt("%d %d", c1, c2));
			Map::Stand s1 = r.m.StandAt(on.x, on.y, 112, 16, 56, 24, true), s2 = r.m.StandAt(on.x, on.y, 0, 16, 56, 24, true);
			Say(s1.ok && s1.z == 112 && s2.ok && s2.z == 0 && s2.ceil == 96, "StandAt on it and under it");
			Say(!r.m.Ray({ on.x, on.y, 41 }, { on.x, on.y, 153 }, false), "it stops a ray straight up");
			Way up = r.Ask(c, a, plain); Expect(!Reached(up), "nobody walks up through it", up);
		});
	}
	{
		Tiles t; t.size = 64;
		t.rows = { "#############", "#aaaaaaaaaaa#", "#aaaaaaaaaaa#", "#aaaaaaaaaaa#", "#aaaaaXaaaaa#", "#aaaaaaaaaaa#", "#aaaaaaaaaaa#", "#aaaaaaaaaaa#", "#############" };
		t.rows[4][6] = '#';
		t.Add('a', 0, 128);
		Drawn("a pillar", t, [&](Level &, Run &r, SlowSim &sim)
		{
			V3 foe = t.Mid(11, 4), behind = t.Mid(5, 4);
			SpotQuery q; q.around = q.self = behind; q.self.y += 96; q.foes.push_back(foe); q.aim = foe; q.furthest = 200; q.want = SP_COVER | SP_FREE;
			Spot s = r.m.FindSpot(q);
			std::string bad = s.ok ? SpotWrong(r, sim, q, s) : "none found";
			Say(bad.empty() && s.at.x < behind.x + 64, "cover from it is found behind it", bad.empty() ? At3(s.at) : bad);
			q.want = SP_COVER | SP_SEES;
			s = r.m.FindSpot(q);
			bad = s.ok ? SpotWrong(r, sim, q, s) : "none found";
			Say(bad.empty(), "a corner to shoot from is found", bad.empty() ? At3(s.at) + " stepping to " + At3(s.peek) : bad);
			q.want = SP_HIDDEN | SP_FREE;
			s = r.m.FindSpot(q);
			if (s.ok)
			{
				r.m.ClaimSpot(1, 7, s.at, 1000);
				q.team = 1; q.who = 8; q.apart = 64;
				Spot o = r.m.FindSpot(q);
				Say(!o.ok || std::hypot(o.at.x - s.at.x, o.at.y - s.at.y) >= 63, "a spot a friend has claimed is not given twice", At3(o.at));
				r.m.Release(1, 7);
			}
			else Say(false, "a place out of sight is found behind it");
		});
	}
	{
		Tiles t; t.size = 32;
		t.rows = { "######################", "#aaaaaaaaaaaaaaaaaaaa#", "#aaaaaaaaaaaaaaaaaaaa#", "#aaaaaaaaaaaaaaaaaaaa#", "#aaaaaaaaawaaaaaaaaaa#", "#aaaaaaaaawaaaaaaaaaa#", "#aaaaaaaaawaaaaaaaaaa#", "#aaaaaaaaawaaaaaaaaaa#", "#aaaaaaaaawaaaaaaaaaa#", "#aaaaaaaaawaaaaaaaaaa#",
			"#aaaaaaaaaaaaaaaaaaaa#", "#aaaaaaaaaaaaaaaaaaaa#", "######################" };
		t.Add('a', 0, 128); t.Add('w', 34, 128);
		Drawn("a low wall", t, [&](Level &, Run &r, SlowSim &sim)
		{
			V3 foe = t.Mid(19, 6), at = t.Mid(8, 6);
			int c = r.m.CellAt(at);
			for (int i : r.Living()) { V3 p = r.m.At(i), b = r.m.At(c); if (p.z == 0 && std::fabs(p.y - at.y) < 24 && p.x < t.Mid(10, 6).x && p.x > b.x) c = i; }	// the nearest behind it
			Say(r.Alive(c) && c < (int)r.m.cover.size() && (r.m.cover[c].low & 1), "right behind it there is low cover against the east", Fmt("low %02x corner %02x full %02x at %s", r.m.cover[c].low, r.m.cover[c].corner, r.m.cover[c].full, At3(r.m.At(c)).c_str()));
			SpotQuery q; q.around = q.self = at; q.foes.push_back(foe); q.aim = foe; q.furthest = 100; q.want = SP_COVER | SP_SEES;
			Spot s = r.m.FindSpot(q);
			std::string bad = s.ok ? SpotWrong(r, sim, q, s) : "none found";
			Say(bad.empty() && s.cover == CV_LOW, "to duck behind and shoot over: found", bad.empty() ? Fmt("cover %d at ", s.cover) + At3(s.at) : bad);
		});
	}
	{
		// A room with a door to the west and one to the east, and a corridor all the way round it.
		Tiles t; t.size = 64;
		t.rows = { "#################", "#aaaaaaaaaaaaaaa#", "#aaaaaaaaaaaaaaa#", "#aa###########aa#", "#aa#rrrrrrrrr#aa#", "#aa#rrrrrrrrr#aa#", "#aaarrrrrrrrraaa#", "#aa#rrrrrrrrr#aa#", "#aa#rrrrrrrrr#aa#", "#aa###########aa#", "#aaaaaaaaaaaaaaa#", "#aaaaaaaaaaaaaaa#", "#################" };
		t.Add('a', 0, 128); t.Add('r', 0, 128);
		Drawn("a ring for a flank", t, [&](Level &, Run &r, SlowSim &sim)
		{
			V3 foe = t.Mid(8, 6), front = t.Mid(1, 6), me = t.Mid(1, 8);
			int k = r.m.AskFlank(me, foe, front, plain, 1, 5);
			FlankPlan p;
			for (int i = 0; i < 3000; i++) { const FlankPlan *g = r.m.GetFlank(k); if (!g) break; p = *g; if (p.state != WAY_WORKING) break; r.Tick(); }
			Say(p.ok && p.state == WAY_FOUND, "there is a flank", StateName(p.state));
			Say(p.ok && p.at.x > foe.x, "it comes in by the east door, not by the one in front", At3(p.at));
			if (p.ok)
			{
				Walked f = sim.Follow(me, p.way, plain);
				Say(f.ok, "its way can be walked", f.why);
				bool through = false; for (auto &s : p.way.steps) if (std::hypot(s.at.x - t.Mid(3, 6).x, s.at.y - t.Mid(3, 6).y) < 48) through = true;
				Say(!through, "and does not go through the front door");
			}
			r.m.DropFlank(k);
			Say(!r.m.GetFlank(k), "a flank's ticket can be given back");
		});
	}
	{
		Tiles t; t.size = 64;
		t.rows = { "############", "#aaaa##bbbb#", "#aaaa##bbbb#", "#aaaT##bbbb#", "############", "#nnnnnnnnnn#", "#nnhhhhhhnn#", "#nnnnnnnnnn#", "############" };
		t.Add('a', 0, 128); t.Add('b', 0, 128); t.Add('T', 0, 128); t.Add('n', 0, 128); t.Add('h', 0, 128).hurts = true;
		Level L; t.Make(L, "teleporter");
		printf("drawn: a teleporter, and a floor that harms\n");
		int pad = t.Num('T');
		for (size_t i = 0; i < L.world.lines.size(); i++)
		{
			Line &l = L.world.lines[i];
			if (l.back < 0 || (l.front != pad && l.back != pad)) continue;
			if (l.front == pad) { std::swap(l.x1, l.x2); std::swap(l.y1, l.y2); std::swap(l.front, l.back); }		// one goes in from its front
			l.flags |= LF_TELE; l.teleTo = t.Mid(9, 2); L.teleLines.push_back((int)i);
		}
		L.Finish();
		{
			Run r; SlowSim sim(L);
			if (Say(r.Build(L.world, InOrder), "it gets ready"))
			{
				V3 a = t.Mid(1, 1), b = t.Mid(10, 1);
				Way w = r.Ask(a, b, plain); Expect(Reached(w) && Uses(w, LK_TELE), "through the teleporter", w); Follows(sim, a, w, plain, "the way");
				Body none = plain; none.teleports = false;
				w = r.Ask(a, b, none); Expect(!Reached(w), "who uses none stays", w);
				w = r.Ask(b, a, plain); Expect(!Reached(w), "and nobody comes back", w);
				// switched off while the game runs, and on again: as the bridge tells it (AroundLine)
				auto turn = [&](bool on) { for (int li : L.teleLines) { Line &l = L.world.lines[li]; l.flags = on ? l.flags | LF_TELE : l.flags & ~LF_TELE;
					r.m.PropsChanged((l.x1 + l.x2) / 2, (l.y1 + l.y2) / 2, 32); } return r.Settle(); };
				Say(turn(false), "switched off, it comes to rest");
				w = r.Ask(a, b, plain); Expect(!Reached(w) && !Uses(w, LK_TELE), "a teleporter switched off leads nowhere", w);
				Say(turn(true), "switched on, it comes to rest");
				w = r.Ask(a, b, plain); Expect(Reached(w) && Uses(w, LK_TELE), "and one switched on leads there", w);
				{
					Run late; for (int li : L.teleLines) L.world.lines[li].flags &= ~LF_TELE;
					Say(late.Build(L.world, InOrder), "built while it was off");
					for (int li : L.teleLines) { Line &l = L.world.lines[li]; l.flags |= LF_TELE; late.m.PropsChanged((l.x1 + l.x2) / 2, (l.y1 + l.y2) / 2, 32); }
					late.Settle();
					w = late.Ask(a, b, plain); Expect(Reached(w) && Uses(w, LK_TELE), "one that is made a teleporter later leads there", w);
				}
				V3 c = t.Mid(1, 6), d = t.Mid(10, 6);
				w = r.Ask(c, d, plain, 0, MOOD_SAFE);
				bool clean = Reached(w); V3 at = c;
				for (auto &s : w.steps) { for (int i = 0; i <= 64; i++) { int n = L.SectorAt(at.x + (s.at.x - at.x) * i / 64, at.y + (s.at.y - at.y) * i / 64); if (n >= 0 && L.world.sectors[n].hurts) clean = false; } at = s.at; }
				Expect(clean, "who wants to be safe walks round the floor that harms", w);
			}
		}
		CheckLevel(L, nullptr, 0);
	}
	{
		printf("drawn: maps that are broken\n");
		for (int k = 0; k < 6; k++)
		{
			Level L; Tiles t; t.size = 128; t.rows = { "aaaa", "abba", "aaaa" }; t.Add('a', 0, 128); t.Add('b', 0, 128);
			const char *what = "";
			if (k == 0) { what = "nothing at all"; }
			else t.Make(L, "broken");
			if (k == 1) { what = "a side missing"; L.world.lines.erase(L.world.lines.begin()); }
			if (k == 2) { what = "lines of no sector and of no length"; for (size_t i = 0; i < L.world.lines.size(); i += 3) L.world.lines[i].front = NONE; Line z; z.x1 = z.x2 = 100; z.y1 = z.y2 = 100; z.front = 0; z.back = 1; L.world.lines.push_back(z); }
			if (k == 3) { what = "a floor over its ceiling"; L.world.sectors[1].floor = FlatPlane(500); }
			if (k == 4) { what = "corners at the ends of the world"; Line z; z.x1 = z.y1 = -32768; z.x2 = z.y2 = 32767; z.front = z.back = 0; L.world.lines.push_back(z); }
			if (k == 5) { what = "a door and a lift that point nowhere"; L.world.sectors[1].mover = MV_DOOR; L.world.sectors[1].moverLine = 99999; L.world.sectors[1].openZ = -500; L.world.sectors[0].mover = MV_LIFT; L.world.sectors[0].openZ = L.world.sectors[0].restZ = 0; }
			L.Finish();
			Run r;
			bool ok = r.Build(L.world, InOrder);
			if (ok && !r.Living().empty()) { V3 p = r.m.At(r.Living()[0]); r.Ask(p, r.m.At(r.Living().back()), fit); SpotQuery q; q.around = q.self = p; q.foes.push_back(p); r.m.FindSpot(q); }
			Say(ok, what, Fmt("ready at tic %d, %d cells", r.readyTics, (int)r.m.cells.size()));
		}
	}
}

//==========================================================================
//
// Pictures
//
//==========================================================================

struct Picture
{
	int w = 0, h = 0;
	double scale = 1, ox = 0, oy = 0;
	std::vector<uint8_t> px;
	explicit Picture(const World &wo)
	{
		double sx = wo.maxx - wo.minx + 64, sy = wo.maxy - wo.miny + 64;
		scale = std::min(0.5, 3000 / std::max(sx, sy));
		w = std::max(1, (int)(sx * scale)); h = std::max(1, (int)(sy * scale));
		ox = wo.minx - 32; oy = wo.maxy + 32;
		px.assign((size_t)w * h * 3, 16);
	}
	void Dot(int x, int y, uint32_t c) { if (x >= 0 && y >= 0 && x < w && y < h) { uint8_t *p = &px[((size_t)y * w + x) * 3]; p[0] = (uint8_t)(c >> 16); p[1] = (uint8_t)(c >> 8); p[2] = (uint8_t)c; } }
	void Box(double x, double y, double r, uint32_t c)
	{
		for (int j = (int)((oy - y - r) * scale); j < std::max((oy - y + r) * scale, (int)((oy - y - r) * scale) + 1.); j++)
			for (int i = (int)((x - r - ox) * scale); i < std::max((x + r - ox) * scale, (int)((x - r - ox) * scale) + 1.); i++) Dot(i, j, c);
	}
	void Line2(double x1, double y1, double x2, double y2, uint32_t c, int fat = 0)
	{
		double ax = (x1 - ox) * scale, ay = (oy - y1) * scale, bx = (x2 - ox) * scale, by = (oy - y2) * scale;
		int n = (int)std::max(std::fabs(bx - ax), std::fabs(by - ay)) + 1;
		for (int i = 0; i <= n; i++) for (int j = -fat; j <= fat; j++) for (int k = -fat; k <= fat; k++) Dot((int)(ax + (bx - ax) * i / n) + j, (int)(ay + (by - ay) * i / n) + k, c);
	}
	bool Save(const char *path)
	{
		FILE *f = nullptr;
#ifdef _MSC_VER
		fopen_s(&f, path, "wb");
#else
		f = fopen(path, "wb");
#endif
		if (!f) return false;
		fprintf(f, "P6\n%d %d\n255\n", w, h);
		fwrite(px.data(), 1, px.size(), f);
		fclose(f);
		return true;
	}
};

static int DrawMap(const Level &L, const char *path)
{
	Run r;
	if (!r.Build(L.world, OnThreads)) { printf("it did not get ready\n"); return 1; }
	Picture p(L.world);
	for (int i : r.Living())
	{
		const Cell &c = r.m.cells[i];
		V3 at = r.m.At(i);
		uint32_t h = (uint32_t)(c.area + 1) * 2654435761u;
		uint32_t col = c.area == NONE ? 0x303030 : (60 + (h >> 24) / 2) << 16 | (60 + (h >> 16 & 255) / 2) << 8 | (60 + (h >> 8 & 255) / 2);
		if (c.flags & CF_HURTS) col = 0x208020;
		if (c.flags & CF_DOOR) col = 0xc08020;
		if (c.flags & CF_LIFT) col = 0x2080c0;
		p.Box(at.x, at.y, CELL / 2.0 - 1, col);
		if (i < (int)r.m.cover.size())
		{
			const Cover &v = r.m.cover[i];
			for (int k = 0; k < 8; k++)		// a dot on the side that is covered
			{
				uint32_t dot = v.full >> k & 1 ? 0x000000 : v.corner >> k & 1 ? 0xffff60 : v.low >> k & 1 ? 0x60ffff : 0;
				if (!((v.full | v.corner | v.low) >> k & 1)) continue;
				double len = k & 1 ? 0.7071 : 1;
				p.Box(at.x + DX[k] * len * 11, at.y + DY[k] * len * 11, 1, dot);
			}
		}
	}
	for (auto &l : L.world.lines) p.Line2(l.x1, l.y1, l.x2, l.y2, l.back < 0 || l.front < 0 ? 0xe0e0e0 : l.flags & LF_TELE ? 0xff40ff : 0x606060);
	for (auto &g : r.m.gates)
	{
		if (g.a == NONE) continue;
		double a = (g.yaw + 90) / 57.29577951308232, x = std::cos(a) * g.width / 2, y = std::sin(a) * g.width / 2;
		p.Line2(g.at.x - x, g.at.y - y, g.at.x + x, g.at.y + y, g.kind == LK_WALK ? 0xffffff : 0xffa000, 1);
	}
	std::string said = "no way drawn: ";
	if (L.hasStart)
	{
		SlowSim sim(L);
		Body b; b.keysAll = true;
		V3 to; bool have = false;
		for (int e : L.exits) if (BesideLine(L, sim, e, to)) { have = true; break; }
		if (!have) said += "no exit line one can stand at";
		else
		{
			Way w = r.Ask(L.start, to, b, 48);
			if (w.steps.empty()) said += StateName(w.state);
			else
			{
				V3 a = L.start;
				for (auto &s : w.steps) { p.Line2(a.x, a.y, s.at.x, s.at.y, s.kind == LK_WALK ? 0xff2020 : 0xff80ff, 1); a = s.at; }
				said = Fmt("red: the way from the start to the exit, %.0f units%s", w.length, w.partial ? ", as near as he can get" : "");
			}
		}
		p.Box(L.start.x, L.start.y, 20, 0x20ff20);
	}
	else said += "no start";
	if (!p.Save(path)) { printf("cannot write %s\n", path); return 1; }
	printf("%s: %d x %d, %d areas, %d gates. %s\n", path, p.w, p.h, (int)r.m.areas.size(), (int)r.m.gates.size(), said.c_str());
	return 0;
}

static int OneWay(const Level &L, double x1, double y1, double x2, double y2)
{
	Run r;
	if (!r.Build(L.world, OnThreads)) { printf("it did not get ready\n"); return 1; }
	SlowSim sim(L);
	auto put = [&](double x, double y) { int s = L.SectorAt(x, y); return V3{ x, y, s < 0 ? 0 : L.world.sectors[s].floor.Z(x, y) }; };
	V3 a = put(x1, y1), b = put(x2, y2);
	int bad = 0;
	for (int k = 0; k < 2; k++)
	{
		Body body; body.keysAll = true;
		if (k) { body.climb = CLIMB; body.jump = GAP; }
		int asked = r.tic;
		Way w = r.Ask(a, b, body);
		printf("%s: %s%s, %.0f units, cost %d, %d steps, answered after %d tics\n", k ? "one who climbs and jumps" : "a plain walker with all keys", StateName(w.state), w.partial ? " in part" : "", w.length, w.cost, (int)w.steps.size(), r.tic - asked);
		for (auto &s : w.steps) printf("    %-8s %s%s\n", KindName(s.kind), At3(s.at).c_str(), s.line == NONE ? "" : Fmt("  line %d", s.line).c_str());
		if (w.steps.empty()) continue;
		Walked f = sim.Follow(a, w, body);
		printf("  %s  the slow body %s%s at %s\n", f.ok ? "PASS" : "FAIL", f.ok ? "walked it" : "was stopped: ", f.ok ? "" : f.why, At3(f.at).c_str());
		if (!f.ok) bad++;
	}
	return bad ? 1 : 0;
}

//==========================================================================
//
// What it costs
//
//==========================================================================

static void Head() { printf("%-9s %6s %8s %6s %6s %9s %9s %9s  %-16s  %s\n", "map", "tics", "cells", "areas", "gates", "worst ms", "whole ms", "after ms", "hash", "exit"); }

static bool Row(const Level &L, const WadFile *wad, int lump)
{
	printf("%-9s ", L.name.c_str()); fflush(stdout);
	Run r;
	bool ok = r.Build(L.world, OnThreads, 200);
	if (!ok) { printf("NOT READY after %d tics\n", r.tic); failed++; return false; }
	printf("%6d %8d %6d %6d %9.2f %9.1f %9.2f  %016llx  ", r.readyTics, (int)r.Living().size(), (int)r.m.areas.size(), (int)r.m.gates.size(), r.worst, r.total, r.worstAfter, (unsigned long long)r.m.Hash());
	std::string more;
	EExit e = TryExit(L, r, more);
	printf("%s%s\n", e == EX_REACHED ? "" : e == EX_NOWAY ? "NOT REACHED " : e == EX_BADWAY ? "BAD WAY " : "", more.c_str());
	fflush(stdout);
	(void)wad; (void)lump;
	return e != EX_BADWAY;
}

static void Big()		// a field of a million cells with pillars and trenches in it
{
	Tiles t; t.size = 256; t.ox = t.oy = -16000;
	for (int y = 0; y < 125; y++)
	{
		std::string s;
		for (int x = 0; x < 125; x++) s += x % 7 == 3 && y % 5 == 2 ? '#' : y % 11 == 6 && x % 13 ? 'b' : 'a';
		t.rows.push_back(s);
	}
	t.Add('a', 0, 512); t.Add('b', -20, 512);
	Level L; t.Make(L, "big");
	Head();
	Row(L, nullptr, 0);
}

//==========================================================================

static int Usage()
{
	printf("tacmap_test synth                         drawn levels with known answers\n"
		"tacmap_test all <wad>                     every map: what it costs, and whether the exit is reached\n"
		"tacmap_test check <wad> <map|all>         everything that must hold\n"
		"tacmap_test picture <wad> <map> <out.ppm> a picture of it\n"
		"tacmap_test way <wad> <map> x y x y       one way, step by step\n"
		"tacmap_test big                           a million cells\n"
		"  -threads n before the command: how many for `all`, `big`, `picture` and `way` (8 if not said)\n");
	return 2;
}

int main(int argc, char **argv)
{
	int threads = 8;
	std::vector<std::string> a;
	for (int i = 1; i < argc; i++)
	{
		if (!strcmp(argv[i], "-threads") && i + 1 < argc) threads = std::clamp(atoi(argv[++i]), 1, 64);
		else a.push_back(argv[i]);
	}
	if (a.empty()) return Usage();
	pool.Size(threads);
	std::string cmd = a[0], err;
	if (cmd == "big") { Big(); return failed ? 1 : 0; }
	if (cmd == "synth")
	{
		Synth();
		printf("\n%d passed, %d failed\n", passed, failed);
		return failed ? 1 : 0;
	}
	if (a.size() < 2) return Usage();
	WadFile wad;
	if (!wad.Open(a[1].c_str(), err)) { printf("%s\n", err.c_str()); return 2; }
	if (cmd == "all")
	{
		Head();
		int bad = 0, n = 0;
		for (int m : wad.maps)
		{
			Level L;
			if (!LoadLevel(wad, m, L, false, err)) { printf("%-9s cannot be read: %s\n", wad.lumps[m].name.c_str(), err.c_str()); continue; }
			n++;
			if (!Row(L, &wad, m)) bad++;
		}
		printf("\n%d maps, %d of them wrong, %d threads\n", n, bad, threads);
		return bad ? 1 : 0;
	}
	if (a.size() < 3) return Usage();
	if (cmd == "check")
	{
		std::vector<int> which;
		if (a[2] == "all") which = wad.maps;
		else if (wad.FindMap(a[2]) >= 0) which.push_back(wad.FindMap(a[2]));
		if (which.empty()) { printf("no map %s in it\n", a[2].c_str()); return 2; }
		for (int m : which)
		{
			Level L;
			if (!LoadLevel(wad, m, L, false, err)) { printf("%s cannot be read: %s\n", wad.lumps[m].name.c_str(), err.c_str()); failed++; continue; }
			CheckLevel(L, &wad, m);
		}
		printf("\n%d passed, %d failed\n", passed, failed);
		return failed ? 1 : 0;
	}
	Level L;
	int m = wad.FindMap(a[2]);
	if (m < 0) { printf("no map %s in it\n", a[2].c_str()); return 2; }
	if (!LoadLevel(wad, m, L, false, err)) { printf("cannot be read: %s\n", err.c_str()); return 2; }
	if (cmd == "picture" && a.size() >= 4) return DrawMap(L, a[3].c_str());
	if (cmd == "way" && a.size() >= 7) return OneWay(L, atof(a[3].c_str()), atof(a[4].c_str()), atof(a[5].c_str()), atof(a[6].c_str()));
	return Usage();
}
