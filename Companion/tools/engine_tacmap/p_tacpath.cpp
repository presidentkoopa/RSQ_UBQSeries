//==========================================================================
//
// [TACMAP] Ways: how a body gets from here to there over the floor p_tacmap.cpp has built. See p_tacmap.h.
//
// A way is asked for (AskWay: a ticket) and found some tics later (PathTick), in four stages:
//   ROOMS   a search over the gates only: which areas to go through. A few hundred steps even on a huge map
//   CELLS   A* over cells, kept to those areas and their neighbours. Fails: once more over EVERYTHING
//   LINE    the string of cells is pulled straight where he can walk it straight
// Every ticket has a state of its own, so all of them move on together and a long one does not hold up a short one. The
// state is in pages of 256 cells, taken as the search gets there: a short way on a map of a million cells costs little.
//
// Everything here is counted in whole numbers (see the header: the same on every machine). Lengths too are made of whole
// numbers first, because a compiler for ARM may join a*b+c into one rounding and one for x64 does not.
//
//==========================================================================

#include "p_tacmap.h"

#include <algorithm>
#include <cstdlib>
#include <climits>
#include <memory>

namespace Tac
{
	namespace
	{
		// ---- what a step costs, in units
		constexpr int COST_STRAIGHT = 32, COST_DIAGONAL = 45;
		constexpr int COST_DOOR = 96, COST_LIFT = 350, COST_CLIMB = 140, COST_JUMP = 180, COST_DROP = 16, COST_TELE = 64;
		constexpr int COST_HURTS = 320;			// a cell that burns is worth a way round of ten cells. Twice that when he wants it SAFE
		constexpr int COST_SEEN = 96;			// UNSEEN: a cell in somebody's sight
		constexpr int COST_CLAIMED = 160;		// APART: a cell at a friend's claimed spot
		constexpr int COST_TRAIL = 64;			// APART: a cell on a friend's way
		constexpr int COST_DOUBT = 600;			// a gate whose one known cell will not let him through: another cell of it may
		constexpr int COST_MOST = 100000;		// the dearest a single cell gets, whatever the asker says
		constexpr int LIMIT = NOWAY - 1;

		// ---- shares of a tic besides PIECES_POPS, all searches together
		constexpr int WAY_RAYS = 256;			// rays for UNSEEN
		constexpr int WAY_TESTS = 48;			// Straight, counted 1 and 1 more for each 8 cells of length

		constexpr int POPS_MOST = 300000;		// one search ends after so many cells and gives the nearest it got to
		constexpr int POPS_DOUBT = 60000;		// ...and after so many when the rooms have already said there is no way
		constexpr int POPS_ATONCE = 4000;		// AreaDistance, which cannot wait for the next tic
		constexpr int SHARE_LEAST = 250;		// cells one search gets at a time: less, and with many of them memory is all it waits for
		constexpr int LEG_MOST = 32;			// the longest straight piece, cells
		constexpr int RESTARTS = 3;				// how often it begins again because the map was rebuilt under it
		constexpr int SETTLE = 35;				// tics it waits at most for a rebuilding to end, or for a friend's way to be found
		constexpr int EYES_MOST = 8;
		constexpr int TICKET_LIFE = 350;		// tics a ticket is kept that nobody looks at
		constexpr int SIGHT_MOST = 4096;		// UNSEEN: further off nobody is looked out for, and a ray across a whole huge map is slow
		constexpr int TELE_GROUPS = 32;
		constexpr int FARS_MOST = 256;			// far links looked at from one cell; only a broken chain is longer

		constexpr int PAGE_BITS = 8, PAGE = 1 << PAGE_BITS;
		constexpr int PAGES_MOST = 8192;		// about 50 MB. Above it only the oldest search goes on, until pages come back

		inline int Whole(double v) { return (int)std::floor(std::clamp(v, -1.0e6, 1.0e6)); }
		inline bool Sane(const V3 &p) { return std::isfinite(p.x) && std::isfinite(p.y) && std::isfinite(p.z); }

		// The least it can cost to walk so many squares.
		inline int Octile(int dx, int dy)
		{
			dx = std::abs(dx); dy = std::abs(dy);
			return COST_STRAIGHT * std::max(dx, dy) + (COST_DIAGONAL - COST_STRAIGHT) * std::min(dx, dy);
		}
		// ...and the same measure between two points, for the search over rooms.
		inline int Far(const V3 &a, const V3 &b)
		{
			return Octile(Whole(a.x) - Whole(b.x), Whole(a.y) - Whole(b.y)) / CELL;
		}
		inline int64_t Dist2(const V3 &a, const V3 &b, bool flat)
		{
			const int64_t dx = Whole(a.x) - Whole(b.x), dy = Whole(a.y) - Whole(b.y), dz = flat ? 0 : Whole(a.z) - Whole(b.z);
			return dx * dx + dy * dy + dz * dz;
		}
		double Length(const V3 &a, const V3 &b)
		{
			const int64_t dx = Whole(a.x * 16) - Whole(b.x * 16), dy = Whole(a.y * 16) - Whole(b.y * 16), dz = Whole(a.z * 16) - Whole(b.z * 16);
			return std::sqrt((double)(dx * dx + dy * dy + dz * dz)) / 16;
		}

		inline int KindCost(int kind)
		{
			switch (kind)
			{
			case LK_DOOR: return COST_DOOR;
			case LK_LIFT: return COST_LIFT;
			case LK_CLIMB: return COST_CLIMB;
			case LK_JUMP: return COST_JUMP;
			case LK_DROP: return COST_DROP;
			case LK_TELE: return COST_TELE;
			default: return 0;
			}
		}

		// A trail is kept in squares of 128 units: walking one cell beside a friend is still walking with him. Squares and
		// not cells, so it stays right when cells get other numbers.
		inline uint32_t TrailKey(int gx, int gy) { return ((uint32_t)((gx >> 2) + 32768) << 16) | (uint32_t)(((gy >> 2) + 32768) & 0xffff); }

		int DirOf(int dx, int dy)
		{
			for (int d = 0; d < 8; d++) if (DX[d] == dx && DY[d] == dy) return d;
			return NODIR;
		}
	}

	//==========================================================================
	//
	//==========================================================================

	struct Map::Paths
	{
		enum ENode : uint8_t { NF_CLOSED = 1, NF_PRICED = 2, NF_RAYED = 4, NF_SEEN = 8 };
		struct Node
		{
			uint32_t stamp = 0;					// the search it belongs to; any other: not reached yet
			int g = LIMIT;
			int parent = NONE;
			int via = NONE;						// 0 to 7: that link of the parent. 8 and up: far link via - 8
			int extra = 0;						// what standing here costs beyond the step. Over gates: what passing it costs, under 0 closed to him
			uint8_t wide = 0;					// ...and the part of it that is only about keeping off the walls
			uint8_t flags = 0;
		};
		struct Page { Node n[PAGE]; };
		// g is kept so that an entry whose node has since been reached cheaper is known for old. The order is total: no two machines can differ.
		struct Open
		{
			int f, id, g;
			bool operator<(const Open &o) const { return f != o.f ? f > o.f : id != o.id ? id > o.id : g > o.g; }	// std heaps have the largest on top
		};
		enum EStage : uint8_t { ST_NEW, ST_ROOMS, ST_CELLS, ST_ALL, ST_LINE, ST_DONE };
		struct Eye { V3 at; int area = NONE; };
		struct Purse { int pops = 0, rays = 0, tests = 0; };

		struct Ticket
		{
			int id = 0;
			Query q;
			Way way;
			uint8_t stage = ST_NEW;
			int version = 0, restarts = 0, waited = 0;
			mutable int looked = 0;				// the tic somebody last asked how it stands
			std::vector<V3> avoidAt;			// the middles of the areas to avoid: after a rebuilding areas have other numbers

			// the search
			uint32_t number = 0;
			std::vector<int> table;				// page of each 256 ids, or NONE
			std::vector<int> pages;				// those taken
			std::vector<Open> open;
			int popped = 0, cap = POPS_MOST;
			int start = NONE, goal = NONE;		// cells
			int goalX = 0, goalY = 0;			// the goal's square
			V3 to;								// where it is, on the floor
			double near1 = 0; int64_t near2 = 0; int slack = 0;
			bool short1 = false;				// even the goal itself is not quite where he wanted to go
			int teleRest = NOWAY;				// at least so much from the entry of a teleporter to the goal
			int best = NONE, bestG = 0; int64_t bestD = 0;
			std::vector<Eye> eyes;
			std::vector<int> avoid;				// sorted
			std::vector<uint8_t> allowed;		// by area: the rooms to go through and their neighbours

			// the line
			std::vector<int> cells, via;		// the way cell by cell, and how each is come to
			std::vector<int> kept;				// indices of those that stay
			int anchor = 0, good = 0, bad = 0, end = 0, leap = 0;
			bool reached = false;

			// for friends that want to go another way
			std::vector<uint32_t> trail; std::vector<int> rooms;	// sorted
		};

		Map *m;
		std::vector<std::unique_ptr<Ticket>> tickets;	// by id
		int next = 0;
		uint32_t number = 0;
		int served = 0;							// the last ticket that had its share
		int seenVersion = -1; bool quiet = false;

		std::vector<std::unique_ptr<Page>> pages;
		std::vector<int> freePages;

		// Where teleporters are, as boxes of squares, one for each line: for the guess.
		struct Tele { int line; int x0, y0, x1, y1, ex0, ey0, ex1, ey1; };
		std::vector<Tele> teles; int teleVersion = -1;

		Ticket scratch;							// AreaDistance's

		explicit Paths(Map *map) : m(map) {}

		// ------------------------------------------------------------------ small things
		bool Live(int c) const { return c >= 0 && c < (int)m->cells.size() && m->cells[c].gx != INT16_MIN; }
		bool IsArea(int a) const { return a >= 0 && a < (int)m->areas.size(); }
		int PagesOut() const { return (int)pages.size() - (int)freePages.size(); }

		Ticket *Find(int id) const
		{
			auto it = std::lower_bound(tickets.begin(), tickets.end(), id, [](const std::unique_ptr<Ticket> &t, int i) { return t->id < i; });
			return it != tickets.end() && (*it)->id == id ? it->get() : nullptr;
		}

		// ------------------------------------------------------------------ a search's state
		void GiveBack(Ticket &t)
		{
			freePages.insert(freePages.end(), t.pages.begin(), t.pages.end());
			t.pages.clear();
			t.table.clear();
			t.open.clear();
		}
		void NewSearch(Ticket &t, size_t ids)
		{
			GiveBack(t);
			if (++number == 0) number = 1;		// 0 is a page nobody has used
			t.number = number;
			t.table.assign((ids >> PAGE_BITS) + 1, NONE);
			t.popped = 0;
			t.best = NONE;
		}
		Node &At(Ticket &t, int id)
		{
			const size_t p = (size_t)id >> PAGE_BITS;
			if (p >= t.table.size()) t.table.resize(p + 1, NONE);
			if (t.table[p] == NONE)
			{
				if (freePages.empty()) { freePages.push_back((int)pages.size()); pages.push_back(std::make_unique<Page>()); }
				t.table[p] = freePages.back(); freePages.pop_back();
				t.pages.push_back(t.table[p]);
			}
			Node &n = pages[t.table[p]]->n[id & (PAGE - 1)];
			if (n.stamp != t.number) { n = Node(); n.stamp = t.number; }
			return n;
		}
		bool Closed(const Ticket &t, int id) const	// done with already? Asked before anything dearer is
		{
			const size_t p = (size_t)id >> PAGE_BITS;
			if (p >= t.table.size() || t.table[p] == NONE) return false;
			const Node &n = pages[t.table[p]]->n[id & (PAGE - 1)];
			return n.stamp == t.number && (n.flags & NF_CLOSED);
		}
		void Push(Ticket &t, int f, int id, int g) { t.open.push_back({ f, id, g }); std::push_heap(t.open.begin(), t.open.end()); }
		void Pop(Ticket &t) { std::pop_heap(t.open.begin(), t.open.end()); t.open.pop_back(); }

		// ------------------------------------------------------------------ friends
		bool Friend(const Ticket &t, const Ticket &o) const
		{
			return &o != &t && o.q.team == t.q.team && (o.q.who != t.q.who || t.q.who == 0);
		}
		bool Apart(const Ticket &t) const { return (t.q.mood & MOOD_APART) && t.q.team != 0; }

		// ------------------------------------------------------------------ rooms
		// What it costs to go through this gate into b (or a), under 0: he cannot.
		int GateCost(const Body &b, const Gate &g, bool intoB) const
		{
			if (!(intoB ? g.aToB : g.bToA)) return -1;
			const int from = intoB ? g.cellA : g.cellB, into = intoB ? g.b : g.a;
			int least = NOWAY;
			if (Live(from))
			{
				const Cell &c = m->cells[from];
				for (int d = 0; d < 8; d++)
					if (Live(c.link[d]) && m->cells[c.link[d]].area == into && m->LinkOpen(from, d, b)) least = std::min(least, KindCost(c.kind[d]));
				if (from < (int)m->farFirst.size())
				{
					int most = FARS_MOST;
					for (int f = m->farFirst[from]; f >= 0 && f < (int)m->fars.size() && most-- > 0; f = f < (int)m->farNext.size() ? m->farNext[f] : NONE)
						if (Live(m->fars[f].to) && m->cells[m->fars[f].to].area == into && m->FarOpen(m->fars[f], b)) least = std::min(least, KindCost(m->fars[f].kind));
				}
			}
			if (least < NOWAY) return least;

			// The one cell we know of will not do. Another of the same gate may, unless it is a matter of what he can do at all.
			// Wrong here is not fatal: when the rooms give no way, everything is searched.
			switch (g.kind)
			{
			case LK_DOOR: if (!b.doors) return -1; break;
			case LK_LIFT: if (!b.lifts) return -1; break;
			case LK_TELE: if (!b.teleports) return -1; break;
			case LK_CLIMB: if (b.climb <= 0) return -1; break;
			case LK_JUMP: if (b.jump <= 0) return -1; break;
			default: break;
			}
			if ((g.kind == LK_DOOR || g.kind == LK_LIFT) && m->world && g.sector >= 0 && g.sector < (int)m->world->sectors.size())
			{
				const int lock = m->world->sectors[g.sector].lock;
				if (!b.once && m->world->sectors[g.sector].once) return -1;
				if (lock != 0 && !b.keysAll && !(lock >= 1 && lock <= 32 && ((b.keys >> (lock - 1)) & 1))) return -1;
			}
			return KindCost(g.kind) + COST_DOUBT;
		}

		// What each 32 units through this area cost more, as far as it can be told of a whole room.
		int RoomExtra(const Ticket &t, int area) const
		{
			int extra = 0;
			if (std::binary_search(t.avoid.begin(), t.avoid.end(), area)) extra += std::clamp(t.q.avoidCost, 0, COST_MOST);
			for (const Eye &e : t.eyes)
				if (e.area == NONE || !IsArea(e.area) || m->AreaSees(e.area, area)) { extra += COST_SEEN / 3; break; }	// a third: that some of it is seen does not mean his way through it is
			if ((t.q.mood & MOOD_SAFE) && Live(m->areas[area].midCell) && !(m->threats.empty() && m->hurts.empty()))
				extra += std::clamp(m->ThreatAt(t.q.team, m->areas[area].midCell), 0, 1000) / 4;
			if (Apart(t))
				for (const auto &o : tickets)
					if (Friend(t, *o) && o->way.state == WAY_FOUND && o->way.stamp == m->version && std::binary_search(o->rooms.begin(), o->rooms.end(), area)) extra += COST_TRAIL;
			return std::min(extra, COST_MOST);
		}

		// Where he stands once through: a teleporter puts him elsewhere than its gate.
		V3 GateExit(const Gate &g, bool intoB) const
		{
			const int c = intoB ? g.cellB : g.cellA;
			return g.kind == LK_TELE && Live(c) ? m->At(c) : g.at;
		}

		int RoomsGuess(const Ticket &t, const V3 &at) const { return t.teleRest < NOWAY ? 0 : Far(at, t.to); }

		// From a place in `area` to each gate of it, and to the goal if it is in here. A node is a gate and the side it was left by:
		// gate * 2 into b, gate * 2 + 1 into a; one more than those is the goal.
		void RoomsExpand(Ticket &t, int id, int g, const V3 &at, int area, int goalArea, Purse &purse)
		{
			const int extra = RoomExtra(t, area), total = (int)m->gates.size();
			auto reach = [&](int to, const V3 &where, int more, const V3 &after)
			{
				const int64_t dist = Far(at, where);
				const int64_t g2 = g + dist + dist * extra / CELL + more;
				Node &n = At(t, to);
				if (g2 >= LIMIT / 2 || (n.flags & NF_CLOSED) || g2 >= n.g) return;
				n.g = (int)g2; n.parent = id;
				Push(t, n.g + RoomsGuess(t, after), to, n.g);
			};
			if (area == goalArea) reach(total * 2, t.to, 0, t.to);
			const std::vector<int> &list = m->areas[area].gates;
			purse.pops -= (int)list.size() / 8;		// a yard with two hundred ways out is more than one piece of work
			for (int gi : list)
			{
				if (gi < 0 || gi >= total || (id >= 0 && id / 2 == gi)) continue;
				const Gate &gate = m->gates[gi];
				if (gate.a == gate.b || (gate.a != area && gate.b != area)) continue;
				const bool intoB = gate.a == area;
				if (!IsArea(intoB ? gate.b : gate.a)) continue;
				const int to = gi * 2 + (intoB ? 0 : 1);
				Node &n = At(t, to);
				if (!(n.flags & NF_PRICED)) { n.flags |= NF_PRICED; n.extra = GateCost(t.q.body, gate, intoB); }
				if (n.extra < 0) continue;
				reach(to, gate.at, n.extra, GateExit(gate, intoB));
			}
		}

		// Go on with it. 0: more to do, 1: there (the goal's node holds the cost), -1: no way.
		int RoomsRun(Ticket &t, int goalArea, Purse &purse)
		{
			const int last = (int)m->gates.size() * 2;
			while (purse.pops > 0)
			{
				if (t.open.empty()) return -1;
				const Open top = t.open.front();
				Pop(t);
				purse.pops--; m->costs.pops++;
				if (top.id < 0 || top.id > last) continue;
				Node &n = At(t, top.id);
				if ((n.flags & NF_CLOSED) || n.g != top.g) continue;
				n.flags |= NF_CLOSED;
				if (top.id == last) return 1;
				const Gate &gate = m->gates[top.id / 2];
				const bool intoB = !(top.id & 1);
				const int area = intoB ? gate.b : gate.a;
				if (IsArea(area)) RoomsExpand(t, top.id, top.g, GateExit(gate, intoB), area, goalArea, purse);
			}
			return 0;
		}

		void Allow(Ticket &t, int area)
		{
			if (!IsArea(area)) return;
			t.allowed[area] = 1;
			for (int gi : m->areas[area].gates)
			{
				if (gi < 0 || gi >= (int)m->gates.size()) continue;
				const Gate &g = m->gates[gi];
				if (IsArea(g.a)) t.allowed[g.a] = 1;
				if (IsArea(g.b)) t.allowed[g.b] = 1;
			}
		}

		// ------------------------------------------------------------------ cells
		void FindTeles()
		{
			if (teleVersion == m->version) return;
			teleVersion = m->version;
			teles.clear();
			for (const Far1 &f : m->fars)
			{
				if (f.kind != LK_TELE || !Live(f.from) || !Live(f.to)) continue;
				const Cell &a = m->cells[f.from], &b = m->cells[f.to];
				Tele *in = nullptr;
				for (Tele &t : teles) if (t.line == f.line) { in = &t; break; }
				if (!in && (int)teles.size() == TELE_GROUPS) in = &teles.back();	// too many to tell apart: one box over the rest guesses too little, which is allowed
				if (!in) { teles.push_back({ f.line, a.gx, a.gy, a.gx, a.gy, b.gx, b.gy, b.gx, b.gy }); continue; }
				in->x0 = std::min<int>(in->x0, a.gx); in->y0 = std::min<int>(in->y0, a.gy); in->x1 = std::max<int>(in->x1, a.gx); in->y1 = std::max<int>(in->y1, a.gy);
				in->ex0 = std::min<int>(in->ex0, b.gx); in->ey0 = std::min<int>(in->ey0, b.gy); in->ex1 = std::max<int>(in->ex1, b.gx); in->ey1 = std::max<int>(in->ey1, b.gy);
			}
		}
		static int BoxAway(int x, int y, int x0, int y0, int x1, int y1)
		{
			return Octile(std::max({ 0, x0 - x, x - x1 }), std::max({ 0, y0 - y, y - y1 }));
		}

		// Never more than it really costs: straight there, or straight to the nearest teleporter and from the best exit straight there.
		int Guess(const Ticket &t, const Cell &c) const
		{
			int h = std::max(0, Octile(c.gx - t.goalX, c.gy - t.goalY) - t.slack);
			if (t.teleRest < NOWAY)
				for (const Tele &e : teles)
				{
					if (h <= t.teleRest) break;
					h = std::min(h, BoxAway(c.gx, c.gy, e.x0, e.y0, e.x1, e.y1) + t.teleRest);
				}
			return h;
		}

		// What standing on this cell costs him beyond the step there. Told once a search and remembered. False: no rays left this tic.
		bool Price(Ticket &t, int id, Node &n, Purse &purse)
		{
			if (n.flags & NF_PRICED) return true;
			const Cell &c = m->cells[id];
			const uint32_t mood = t.q.mood;

			bool seen = false;
			if (!t.eyes.empty())
			{
				// Every other cell takes the word of the one he comes from, when that one was looked at itself: half the rays.
				const Node *p = nullptr;
				if (((c.gx + c.gy) & 1) && Live(n.parent) && m->cells[n.parent].area == c.area)
				{
					p = &At(t, n.parent);
					if (!(p->flags & NF_RAYED)) p = nullptr;
				}
				if (p) seen = (p->flags & NF_SEEN) != 0;
				else
				{
					V3 at = m->At(id); at.z += EYE;
					bool began = false;
					for (const Eye &e : t.eyes)
					{
						if (Dist2(e.at, at, true) > (int64_t)SIGHT_MOST * SIGHT_MOST) continue;
						if (IsArea(e.area) && IsArea(c.area) && !m->AreaSees(e.area, c.area)) continue;
						if (!began && purse.rays <= 0) return false;
						began = true;				// from here on it is finished, a few rays over the share: at most 7
						purse.rays--; m->costs.rays++;
						if (m->Ray(e.at, at, false)) { seen = true; break; }
					}
					n.flags |= NF_RAYED;
				}
				if (seen) n.flags |= NF_SEEN;
			}

			int extra = seen ? COST_SEEN : 0;
			if (c.flags & CF_HURTS) extra += (mood & MOOD_SAFE) ? COST_HURTS * 2 : COST_HURTS;
			if (!t.avoid.empty() && std::binary_search(t.avoid.begin(), t.avoid.end(), c.area)) extra += std::clamp(t.q.avoidCost, 0, COST_MOST);
			if ((mood & MOOD_SAFE) && !(m->threats.empty() && m->hurts.empty()))
			{
				extra += std::clamp(m->ThreatAt(t.q.team, id), 0, 1000) / 4;
				purse.pops--;					// it goes through all threats: as much work as a cell
			}
			if (Apart(t))
			{
				for (const Claim &k : m->claims)
				{
					if (k.team != t.q.team || k.who == t.q.who || k.until <= m->tic || !Live(k.cell)) continue;
					const Cell &o = m->cells[k.cell];
					if (std::abs(o.gx - c.gx) <= 2 && std::abs(o.gy - c.gy) <= 2 && std::fabs(o.z - c.z) < BODY_H) { extra += COST_CLAIMED; break; }
				}
				const uint32_t key = TrailKey(c.gx, c.gy);
				int friends = 0;
				for (const auto &o : tickets)
					if (friends < 3 && Friend(t, *o) && o->way.state == WAY_FOUND && std::binary_search(o->trail.begin(), o->trail.end(), key)) friends++;
				extra += COST_TRAIL * friends * ((c.flags & CF_DOOR) || c.room < 48 ? 3 : 1);	// in a doorway they would stand in each other's fire
			}
			int wide = 0;
			if (mood & MOOD_WIDE) wide = std::max(0, 64 - (int)c.room) + ((c.flags & CF_EDGE) ? 8 : 0);
			n.extra = std::min(extra, COST_MOST) + wide;
			n.wide = (uint8_t)wide;
			n.flags |= NF_PRICED;
			return true;
		}

		// A walk for a player may be a door for one so wide that he touches the door beside it: somebody has to open it.
		int LinkKind(int from, int dir, const Body &b) const
		{
			const int kind = m->cells[from].kind[dir];
			return kind == LK_WALK && b.radius > BODY_R && m->DoorOn(from, dir, b) != NONE ? (int)LK_DOOR : kind;
		}

		// A door is paid for once, on coming into it, however deep it is.
		int LinkCost(const Cell &from, int dir, int kind) const
		{
			const int base = (dir & 1) ? COST_DIAGONAL : COST_STRAIGHT;
			return kind == LK_DOOR && (from.flags & CF_DOOR) ? base : base + KindCost(kind);
		}

		void Reach(Ticket &t, int from, int g, int to, int cost, int via)
		{
			const Cell &c = m->cells[to];
			if (t.stage == ST_CELLS && c.area >= 0 && c.area < (int)t.allowed.size() && !t.allowed[c.area]) return;
			Node &n = At(t, to);
			if (n.flags & NF_CLOSED) return;
			const int64_t g2 = (int64_t)g + cost + ((n.flags & NF_PRICED) ? n.extra : 0);
			if (g2 >= n.g || g2 >= LIMIT / 2) return;
			n.g = (int)g2; n.parent = from; n.via = via;
			Push(t, n.g + Guess(t, c), to, n.g);
		}

		void CellsBegin(Ticket &t, EStage stage, int cap)
		{
			t.stage = stage;
			t.cap = cap;
			NewSearch(t, m->cells.size());
			Node &n = At(t, t.start);
			n.g = 0; n.flags = NF_PRICED;		// he is there already: it costs nothing
			Push(t, Guess(t, m->cells[t.start]), t.start, 0);
		}

		bool IsNear(const Ticket &t, int cell) const
		{
			if (t.near1 <= 0) return false;
			const V3 at = m->At(cell);
			return Dist2(at, t.to, true) <= t.near2 && std::fabs(at.z - t.to.z) <= CLIMB;
		}

		// 0: more to do, 1: at the goal (t.best), -1: it cannot be reached from here (t.best: the nearest).
		int CellsRun(Ticket &t, Purse &purse)
		{
			while (purse.pops > 0)
			{
				if (t.open.empty() || t.popped >= t.cap) return -1;
				const Open top = t.open.front();
				if (!Live(top.id)) { Pop(t); purse.pops--; continue; }
				Node &n = At(t, top.id);
				if ((n.flags & NF_CLOSED) || n.g != top.g) { Pop(t); purse.pops--; m->costs.pops++; continue; }

				// What a cell costs is found out only when its turn comes: most of those at the rim never have one, and rays are dear.
				if (!(n.flags & NF_PRICED))
				{
					if (!Price(t, top.id, n, purse)) return 0;
					if (n.extra > 0)
					{
						Pop(t);
						if ((int64_t)n.g + n.extra >= LIMIT / 2) { n.flags |= NF_CLOSED; continue; }
						n.g += n.extra;
						Push(t, top.f + n.extra, top.id, n.g);
						continue;
					}
				}

				const Cell &c = m->cells[top.id];
				bool there = top.id == t.goal;
				if (!there && IsNear(t, top.id))
				{
					// Near, but behind a wall, is not what anybody means by near. (If nothing better comes up it is taken in the end.)
					there = t.goal == NONE || (c.area != NONE && Live(t.goal) && m->cells[t.goal].area == c.area);
					if (!there)
					{
						if (purse.rays <= 0) return 0;
						purse.rays--; m->costs.rays++;
						V3 a = m->At(top.id), b = t.to; a.z += EYE; b.z += EYE;
						there = m->Ray(a, b, false);
					}
				}

				Pop(t);
				purse.pops--; m->costs.pops++; t.popped++;
				n.flags |= NF_CLOSED;
				const int64_t d = Dist2(m->At(top.id), t.to, false);
				if (there || t.best == NONE || d < t.bestD || (d == t.bestD && (n.g < t.bestG || (n.g == t.bestG && top.id < t.best)))) { t.best = top.id; t.bestD = d; t.bestG = n.g; }
				if (there) return 1;

				for (int d8 = 0; d8 < 8; d8++)
				{
					const int to = c.link[d8];
					if (to < 0 || Closed(t, to) || !Live(to) || !m->LinkOpen(top.id, d8, t.q.body)) continue;
					Reach(t, top.id, top.g, to, LinkCost(c, d8, LinkKind(top.id, d8, t.q.body)), d8);
				}
				if (top.id < (int)m->farFirst.size())
				{
					int most = FARS_MOST;
					for (int f = m->farFirst[top.id]; f >= 0 && f < (int)m->fars.size() && most-- > 0; f = f < (int)m->farNext.size() ? m->farNext[f] : NONE)
					{
						const Far1 &far1 = m->fars[f];
						if (far1.from != top.id || !Live(far1.to) || !m->FarOpen(far1, t.q.body)) continue;
						const Cell &o = m->cells[far1.to];
						Reach(t, top.id, top.g, far1.to, KindCost(far1.kind) + (far1.kind == LK_TELE ? 0 : Octile(o.gx - c.gx, o.gy - c.gy)), 8 + f);
					}
				}
			}
			return 0;
		}

		// ------------------------------------------------------------------ the beginning
		// The cell under a point; somebody in the air is over one.
		int Ground(const V3 &p, const Body &b) const
		{
			int c = m->CellAt(p);
			if (!Live(c))
			{
				const Stand s = m->StandAt(p.x, p.y, p.z, std::min(b.radius, BODY_R), BODY_H, STEP, true);
				if (s.ok) c = m->CellAt({ p.x, p.y, s.z });
			}
			return Live(c) ? c : NONE;
		}

		void Fail(Ticket &t)
		{
			GiveBack(t);
			t.way.state = WAY_NOWAY;
			t.way.stamp = m->version;
			t.stage = ST_DONE;
			Tidy(t);
		}
		void Tidy(Ticket &t)		// what only the search needed
		{
			std::vector<int>().swap(t.table); std::vector<int>().swap(t.pages); std::vector<Open>().swap(t.open);
			std::vector<uint8_t>().swap(t.allowed);
			std::vector<int>().swap(t.cells); std::vector<int>().swap(t.via); std::vector<int>().swap(t.kept);
		}

		void Begin(Ticket &t)
		{
			t.version = m->version;
			t.short1 = false;
			t.eyes.clear(); t.avoid.clear();
			t.teleRest = NOWAY;
			if (!Sane(t.q.from) || !Sane(t.q.to)) { Fail(t); return; }

			t.start = Ground(t.q.from, t.q.body);
			if (t.start == NONE) t.start = m->CellAt(t.q.from, 256);
			if (!Live(t.start)) { Fail(t); return; }
			t.goal = Ground(t.q.to, t.q.body);
			if (t.goal == NONE)
			{
				t.goal = m->CellAt(t.q.to, 256);
				if (!Live(t.goal)) t.goal = NONE;
				t.short1 = true;
			}
			t.near1 = std::isfinite(t.q.near1) ? std::clamp(t.q.near1, 0.0, 100000.0) : 0;
			const Cell &s = m->cells[t.start];
			t.to = t.q.to;
			if (t.goal != NONE)
			{
				const Cell &g = m->cells[t.goal];
				t.goalX = g.gx; t.goalY = g.gy;
				t.to.z = g.z;
				if (t.short1) t.to = m->At(t.goal);
				// Too big for where he wants to go (a baron, and you in a corner): beside it is as far as he gets, and it must not cost a search of the whole map.
				else if (t.goal != t.start && !m->Fits(t.goal, t.q.body))
				{
					const double beside = std::clamp(t.q.body.radius, 0.0, 256.0) + 2 * CELL;
					if (beside > t.near1) { t.near1 = beside; t.short1 = true; }
				}
			}
			else
			{
				const V3 at = m->At(t.start);
				t.goalX = s.gx + (Whole(t.to.x) - Whole(at.x)) / CELL;
				t.goalY = s.gy + (Whole(t.to.y) - Whole(at.y)) / CELL;
			}
			t.near2 = (int64_t)Whole(t.near1) * Whole(t.near1);
			// Octile overrates a slanting distance by up to a tenth, and a cell's standing point is not its middle.
			t.slack = t.near1 > 0 ? Whole(t.near1) + Whole(t.near1) / 8 + 3 * COST_DIAGONAL : t.goal == NONE ? 3 * COST_DIAGONAL : 0;

			if (t.q.body.teleports)
			{
				FindTeles();
				for (const Tele &e : teles)
					t.teleRest = std::min(t.teleRest, COST_TELE + std::max(0, BoxAway(t.goalX, t.goalY, e.ex0, e.ey0, e.ex1, e.ey1) - t.slack));
			}
			if (t.q.mood & MOOD_UNSEEN)
				for (const V3 &e : t.q.eyes)
				{
					if (!Sane(e)) continue;
					// Given at his feet or at his eyes, both come to the same; one that flies looks from where he is.
					Eye eye; eye.at = e;
					const int c = m->CellAt(e);
					if (Live(c)) { eye.area = m->cells[c].area; if (std::fabs(e.z - m->cells[c].z) < 72) eye.at.z = m->cells[c].z + EYE; }
					t.eyes.push_back(eye);
				}
			for (size_t i = 0; i < t.q.avoid.size(); i++)
			{
				int a = t.q.avoid[i];
				if (t.restarts > 0 || t.way.stamp != m->version) a = i < t.avoidAt.size() && Sane(t.avoidAt[i]) ? m->AreaAt(t.avoidAt[i]) : NONE;
				if (IsArea(a)) t.avoid.push_back(a);
			}
			std::sort(t.avoid.begin(), t.avoid.end());

			// The rooms
			if (t.goal == NONE) { CellsBegin(t, ST_ALL, POPS_DOUBT); return; }
			const int from = s.area, into = m->cells[t.goal].area;
			t.allowed.assign(m->areas.size(), 0);
			if (!IsArea(from) || !IsArea(into)) { CellsBegin(t, ST_ALL, POPS_MOST); return; }
			if (from == into) { Allow(t, from); CellsBegin(t, ST_CELLS, POPS_MOST); return; }
			t.stage = ST_ROOMS;
			NewSearch(t, m->gates.size() * 2 + 1);
			Purse none;
			RoomsExpand(t, NONE, 0, m->At(t.start), from, into, none);
		}

		void RoomsDone(Ticket &t)
		{
			Allow(t, m->cells[t.start].area);
			Allow(t, m->cells[t.goal].area);
			int id = At(t, (int)m->gates.size() * 2).parent;
			for (int most = (int)m->gates.size() * 2; id >= 0 && id / 2 < (int)m->gates.size() && most-- > 0; id = At(t, id).parent)
			{
				Allow(t, m->gates[id / 2].a);
				Allow(t, m->gates[id / 2].b);
			}
			CellsBegin(t, ST_CELLS, POPS_MOST);
		}

		// ------------------------------------------------------------------ the end
		void CellsDone(Ticket &t, bool reached)
		{
			// The nearest may well be near enough, only not in sight.
			t.reached = reached || (Live(t.best) && IsNear(t, t.best));
			if (!Live(t.best) || (!t.reached && t.best == t.start)) { Fail(t); return; }

			t.cells.clear(); t.via.clear();
			int id = t.best;
			for (int most = t.popped + 1; id != NONE && most-- > 0;)
			{
				const Node &n = At(t, id);
				t.cells.push_back(id); t.via.push_back(n.via);
				id = n.parent;
			}
			std::reverse(t.cells.begin(), t.cells.end());
			std::reverse(t.via.begin(), t.via.end());

			// Is it all still there? It is, unless the map was rebuilt under a search that had begun again too often already.
			size_t whole = Live(t.cells[0]) ? 1 : 0;
			while (whole > 0 && whole < t.cells.size() && StillLinked(t.cells[whole - 1], t.cells[whole], t.via[whole])) whole++;
			if (whole < t.cells.size()) { t.cells.resize(whole); t.via.resize(whole); t.reached = false; }
			if (whole == 0 || (whole == 1 && !t.reached)) { Fail(t); return; }

			t.way.cost = At(t, t.cells.back()).g;
			t.kept.assign(1, 0);
			t.anchor = 0; t.end = 0;
			t.stage = ST_LINE;
		}
		bool StillLinked(int from, int to, int via) const
		{
			if (!Live(from) || !Live(to) || via < 0) return false;
			if (via < 8) return m->cells[from].link[via] == to;
			return via - 8 < (int)m->fars.size() && m->fars[via - 8].from == from && m->fars[via - 8].to == to;
		}
		int KindOf(const Ticket &t, int i) const	// how cell i of the way is come to
		{
			const int via = t.via[i], from = i > 0 ? t.cells[i - 1] : NONE;
			if (via < 0 || !Live(from)) return LK_WALK;
			if (via < 8) return LinkKind(from, via, t.q.body);
			return via - 8 < (int)m->fars.size() ? m->fars[via - 8].kind : (int)LK_WALK;
		}

		// Along the squares under the line, by walking links only, and no worse for what he asked than the cells it replaces.
		// 1 yes, 0 no, -1: no rays left this tic (what was found out is remembered, so the next try gets further).
		int LineAsGood(Ticket &t, int i, int j, Purse &purse)
		{
			int64_t rawBase = 0, rawHard = 0, rawAll = 0, base = 0, hard = 0, all = 0;
			for (int k = i + 1; k <= j; k++)
			{
				Node &n = At(t, t.cells[k]);
				if (!Price(t, t.cells[k], n, purse)) return -1;
				rawBase += (t.via[k] & 1) ? COST_DIAGONAL : COST_STRAIGHT;
				rawHard += n.extra - n.wide; rawAll += n.extra;
			}
			int at = t.cells[i];
			const int goal = t.cells[j];
			const int x0 = m->cells[at].gx, y0 = m->cells[at].gy, dx = m->cells[goal].gx - x0, dy = m->cells[goal].gy - y0;
			const int count = std::max(std::abs(dx), std::abs(dy));
			if (count == 0 || count > LEG_MOST) return 0;
			auto round = [count](int v, int k) { return v >= 0 ? (2 * v * k + count) / (2 * count) : -((-2 * v * k + count) / (2 * count)); };
			auto step = [&](int from, int dir) -> int
			{
				const Cell &c = m->cells[from];
				dir &= 7;
				return Live(c.link[dir]) && LinkKind(from, dir, t.q.body) == LK_WALK && m->LinkOpen(from, dir, t.q.body) ? c.link[dir] : NONE;
			};
			auto count1 = [&](int cell, int dir) -> bool
			{
				Node &n = At(t, cell);
				if (!Price(t, cell, n, purse)) return false;
				base += (dir & 1) ? COST_DIAGONAL : COST_STRAIGHT;
				hard += n.extra - n.wide; all += n.extra;
				return true;
			};
			for (int k = 1; k <= count; k++)
			{
				const int dir = DirOf(round(dx, k) - round(dx, k - 1), round(dy, k) - round(dy, k - 1));
				if (dir == NODIR) return 0;
				int to = step(at, dir);
				if (to == NONE && (dir & 1))
				{
					// The corner itself may have no link where both sides of it have.
					for (int turn1 = -1; turn1 <= 1 && to == NONE; turn1 += 2)
					{
						const int mid = step(at, dir + turn1);
						if (mid == NONE) continue;
						to = step(mid, dir - turn1);
						if (to != NONE && !count1(mid, 0)) return -1;
					}
				}
				if (to == NONE) return 0;
				if (!count1(to, dir)) return -1;
				if (hard > rawHard) return 0;
				at = to;
			}
			if (at != goal) return 0;				// under or over it
			return (t.q.mood & MOOD_WIDE) && base + all > rawBase + rawAll ? 0 : 1;
		}

		// Can he walk it straight, and not over a corner of floor that harms, or through a corner of a doorway, that cells i to j have kept
		// off? Counting cells cannot tell: the line goes between their points. And a door on a step that says WALK nobody would open.
		bool Clean(const Ticket &t, const V3 &a, const V3 &b, int i, int j) const
		{
			uint8_t over = 0;
			if (!m->Straight(a, b, t.q.body, false, &over)) return false;
			for (int k = i; k <= j && over; k++) if (Live(t.cells[k])) over &= (uint8_t)~m->cells[t.cells[k]].flags;
			return !over;
		}

		bool LineRun(Ticket &t, Purse &purse)	// true: done
		{
			const int last = (int)t.cells.size() - 1;
			while (t.anchor < last)
			{
				if (t.end == 0)
				{
					if (KindOf(t, t.anchor + 1) != LK_WALK) { t.kept.push_back(++t.anchor); continue; }	// its near end is kept already
					int e = t.anchor + 1;
					while (e < last && e - t.anchor < LEG_MOST && KindOf(t, e + 1) == LK_WALK) e++;
					t.end = e; t.good = t.anchor + 1; t.bad = e + 1; t.leap = 2;
				}
				while (t.good + 1 < t.bad)
				{
					if (purse.tests <= 0) return false;
					// Further and further until it fails, then halves between
					const int j = t.bad == t.end + 1 ? std::min(t.anchor + t.leap, t.end) : (t.good + t.bad) / 2;
					const int fine = LineAsGood(t, t.anchor, j, purse);
					if (fine < 0) return false;
					bool ok = fine > 0;
					purse.tests--;
					if (ok)
					{
						purse.tests -= (j - t.anchor) / 8;
						ok = Clean(t, m->At(t.cells[t.anchor]), m->At(t.cells[j]), t.anchor, j);
					}
					if (ok) { t.good = j; t.leap *= 2; } else t.bad = j;
				}
				t.kept.push_back(t.good);
				t.anchor = t.good;
				t.end = 0;
			}
			return true;
		}

		int LineOf(const Ticket &t, int i, int kind) const	// the line that works it
		{
			if (kind == LK_WALK || kind == LK_DROP || kind == LK_CLIMB) return NONE;
			const int via = t.via[i];
			if (via >= 8 && via - 8 < (int)m->fars.size() && m->fars[via - 8].line != NONE) return m->fars[via - 8].line;
			if (!m->world) return NONE;
			const auto &sectors = m->world->sectors;
			const uint8_t want = kind == LK_DOOR ? MV_DOOR : kind == LK_LIFT ? MV_LIFT : MV_NONE;
			if (want == MV_NONE) return NONE;
			auto line = [&](int s) { return s >= 0 && s < (int)sectors.size() && sectors[s].mover == want ? sectors[s].moverLine : NONE; };
			if (kind == LK_DOOR && i > 0 && via >= 0 && via < 8 && Live(t.cells[i - 1]))
			{
				const int l = line(m->DoorOn(t.cells[i - 1], via, t.q.body));
				if (l != NONE) return l;
			}
			int l = line(m->cells[t.cells[i]].sector);
			if (l == NONE && i > 0) l = line(m->cells[t.cells[i - 1]].sector);
			if (l == NONE && i > 0 && m->world->sectorAt)
			{
				// A door too thin for a cell of its own lies between the two.
				const V3 a = m->At(t.cells[i - 1]), b = m->At(t.cells[i]);
				for (int k = 1; k < 8 && l == NONE; k++) l = line(m->world->SectorAt(a.x + (b.x - a.x) * (k * 0.125), a.y + (b.y - a.y) * (k * 0.125)));
			}
			return l;
		}

		void LineDone(Ticket &t, Purse &purse)
		{
			Way &w = t.way;
			w.steps.clear();
			for (int i : t.kept)
			{
				Step s;
				s.cell = t.cells[i]; s.at = m->At(s.cell);
				s.kind = (uint8_t)KindOf(t, i); s.line = LineOf(t, i, s.kind);
				w.steps.push_back(s);
			}

			// He stands somewhere on the first cell, not on its point: if he can go on from where he is, he need not go there first.
			V3 from = t.q.from; from.z = m->cells[t.start].z;
			if (w.steps.size() >= 2 && w.steps[1].kind == LK_WALK)
			{
				purse.tests--;
				if (Clean(t, from, w.steps[1].at, 0, t.kept[1])) w.steps.erase(w.steps.begin());
			}
			// And the last is where he asked for, not the point of its cell.
			if (t.reached && !t.short1 && t.cells.back() == t.goal && Dist2(t.to, w.steps.back().at, true) > 1)
			{
				purse.tests -= 2;
				const Stand s = m->StandAt(t.to.x, t.to.y, t.to.z, t.q.body.radius, t.q.body.height, t.q.body.step, false);
				const V3 to = { t.to.x, t.to.y, s.z };
				Step &end = w.steps.back();
				const V3 before = w.steps.size() >= 2 ? w.steps[w.steps.size() - 2].at : from;
				if (s.ok && end.kind == LK_WALK && Clean(t, before, to, t.kept.size() >= 2 ? t.kept[t.kept.size() - 2] : 0, (int)t.cells.size() - 1)) end.at = to;
				else if (s.ok && m->Straight(end.at, to, t.q.body, false))
				{
					Step more; more.at = to; more.cell = t.goal;
					w.steps.push_back(more);
				}
			}

			w.length = 0;
			V3 at = from;
			for (const Step &s : w.steps)
			{
				if (s.kind != LK_TELE) w.length += Length(at, s.at);
				at = s.at;
			}
			w.partial = !t.reached || t.short1;
			w.stamp = m->version;
			w.state = WAY_FOUND;

			// For friends
			if (t.q.team != 0)
			{
				t.trail.clear(); t.rooms.clear();
				for (int c : t.cells)
				{
					t.trail.push_back(TrailKey(m->cells[c].gx, m->cells[c].gy));
					if (m->cells[c].area != NONE) t.rooms.push_back(m->cells[c].area);
				}
				std::sort(t.trail.begin(), t.trail.end());
				t.trail.erase(std::unique(t.trail.begin(), t.trail.end()), t.trail.end());
				std::sort(t.rooms.begin(), t.rooms.end());
				t.rooms.erase(std::unique(t.rooms.begin(), t.rooms.end()), t.rooms.end());
			}
			GiveBack(t);
			Tidy(t);
			t.stage = ST_DONE;
		}

		// ------------------------------------------------------------------ one ticket's share of a tic
		void Work(Ticket &t, Purse &purse)
		{
			while (t.stage != ST_DONE && purse.pops > 0)
			{
				switch (t.stage)
				{
				case ST_NEW:
					purse.pops -= 8;			// finding both ends
					Begin(t);
					break;

				case ST_ROOMS:
				{
					const int r = RoomsRun(t, Live(t.goal) ? m->cells[t.goal].area : NONE, purse);
					if (r == 0) return;
					if (!Live(t.start)) { Fail(t); return; }
					if (r > 0 && Live(t.goal)) RoomsDone(t);
					else CellsBegin(t, ST_ALL, POPS_DOUBT);
					break;
				}
				case ST_CELLS:
				case ST_ALL:
				{
					const int r = CellsRun(t, purse);
					if (r == 0) return;
					if (r < 0 && t.stage == ST_CELLS && t.popped < t.cap && Live(t.start)) CellsBegin(t, ST_ALL, POPS_MOST);
					else CellsDone(t, r > 0);
					break;
				}
				case ST_LINE:
					if (purse.tests <= 0 || !LineRun(t, purse)) return;
					LineDone(t, purse);
					break;

				default:
					return;
				}
			}
		}

		// Is there something that keeps it from going on this tic? Counts what it waits, so it is asked once a tic.
		bool Waits(Ticket &t)
		{
			if (t.stage != ST_NEW && t.version != m->version)
			{
				if (t.restarts < RESTARTS)
				{
					t.restarts++;					// (`waited` goes on: on a map that never comes to rest he shall not wait for ever)
					GiveBack(t);
					t.stage = ST_NEW;
				}
				// Else it goes on with what it has: every index is looked at before it is used, and the way it finds is gone over once more.
				// Over gates that cannot be done, their numbers mean something else now.
				else if (t.stage == ST_ROOMS || !SameWay(t)) { Fail(t); return true; }
				else t.version = m->version;
			}
			if (t.stage != ST_NEW) return false;
			if (!quiet && t.waited < SETTLE) { t.waited++; return true; }	// a floor is just being rebuilt: beginning now is beginning again next tic
			if (Apart(t) && t.waited < SETTLE)
				for (const auto &o : tickets)
				{
					if (o->id >= t.id) break;
					// Friends who ask together would all find the same way. So one after the other.
					if (Friend(t, *o) && o->way.state == WAY_WORKING) { t.waited++; return true; }
				}
			return false;
		}
		// A way being straightened: does it still hang together?
		bool SameWay(const Ticket &t) const
		{
			if (!Live(t.start)) return false;
			if (t.stage != ST_LINE) return true;
			for (size_t i = 1; i < t.cells.size(); i++) if (!StillLinked(t.cells[i - 1], t.cells[i], t.via[i])) return false;
			return true;
		}

		void Tick()
		{
			quiet = seenVersion == m->version;
			seenVersion = m->version;

			std::vector<Ticket *> work;
			for (const auto &t : tickets) if (t->way.state == WAY_WORKING && !Waits(*t)) work.push_back(t.get());
			if (work.empty()) return;
			const Ticket *oldest = work.front();

			// Everybody the same share, in the order of the tickets, beginning after the one who had his last; what the quick ones leave
			// over goes round again. So a long search holds a short one up by a few tics at most, however many there are.
			size_t first = 0;
			while (first < work.size() && work[first]->id <= served) first++;
			if (first < work.size()) std::rotate(work.begin(), work.begin() + first, work.end());
			Purse all; all.pops = PIECES_POPS; all.rays = WAY_RAYS; all.tests = WAY_TESTS;
			while (!work.empty() && all.pops > 0)
			{
				const int n = std::clamp(all.pops / SHARE_LEAST, 1, (int)work.size());
				const Purse share = { std::max(1, all.pops / n), std::max(1, all.rays / n), std::max(1, all.tests / n) };
				bool moved = false;
				for (Ticket *&t : work)
				{
					if (all.pops <= 0) break;
					if (t != oldest && PagesOut() > PAGES_MOST) continue;
					const Purse got = { std::min(share.pops, all.pops), std::min(share.rays, all.rays), std::min(share.tests, all.tests) };
					Purse left = got;
					Work(*t, left);
					served = t->id;
					all.pops -= got.pops - left.pops; all.rays -= got.rays - left.rays; all.tests -= got.tests - left.tests;
					if (left.pops != got.pops || left.rays != got.rays || left.tests != got.tests) moved = true;
					if (t->stage == ST_DONE) t = nullptr;
				}
				work.erase(std::remove(work.begin(), work.end(), nullptr), work.end());
				if (!moved) break;
			}
		}
	};

	//==========================================================================
	//
	// what p_tacmap.h promises
	//
	//==========================================================================

	void PathsNew(Map *m) { m->paths = new Map::Paths(m); }
	void PathsDelete(Map *m) { delete m->paths; m->paths = nullptr; }
	void PathsReset(Map *m)
	{
		PathsDelete(m);
		PathsNew(m);			// numbers begin again: a machine that has played other maps before must not count differently
	}

	int Map::AskWay(const Query &q)
	{
		if (!paths || (int)paths->tickets.size() >= WAYS_MOST) return NONE;
		// Tickets are not in a saved game but scripts remember their numbers. Numbers that grow with the tic keep an old one from meaning somebody else's way.
		paths->next = std::max(paths->next + 1, (int)(((uint32_t)tic & 0xffffff) * WAYS_MOST) + 1);

		auto t = std::make_unique<Paths::Ticket>();
		t->id = paths->next;
		t->q = q;
		if (t->q.eyes.size() > EYES_MOST) t->q.eyes.resize(EYES_MOST);
		for (int a : t->q.avoid)
		{
			V3 at = { NAN, NAN, NAN };
			if (a >= 0 && a < (int)areas.size()) at = paths->Live(areas[a].midCell) ? At(areas[a].midCell) : areas[a].mid;
			t->avoidAt.push_back(at);
		}
		t->way.state = WAY_WORKING;
		t->way.stamp = version;
		t->looked = tic;
		paths->tickets.push_back(std::move(t));
		return paths->next;
	}

	const Way *Map::GetWay(int ticket) const
	{
		const Paths::Ticket *t = paths ? paths->Find(ticket) : nullptr;
		if (!t) return nullptr;
		t->looked = tic;
		return &t->way;
	}

	void Map::DropWay(int ticket)
	{
		Paths::Ticket *t = paths ? paths->Find(ticket) : nullptr;
		if (!t) return;
		paths->GiveBack(*t);
		for (size_t i = 0; i < paths->tickets.size(); i++)
			if (paths->tickets[i].get() == t) { paths->tickets.erase(paths->tickets.begin() + i); break; }
	}

	void Map::PathTick(int)
	{
		if (!paths) return;
		// Whoever has forgotten his would use up the few there are for good.
		for (size_t i = paths->tickets.size(); i-- > 0; )
		{
			const int gone = tic - paths->tickets[i]->looked;
			if (gone > TICKET_LIFE || gone < 0) DropWay(paths->tickets[i]->id);
		}
		if (!paths->tickets.empty() && Ready()) paths->Tick();
	}

	int Map::AreaDistance(int areaA, int areaB, const Body &b, const V3 *from, const V3 *to)
	{
		if (!paths || !paths->IsArea(areaA) || !paths->IsArea(areaB)) return NOWAY;
		if (areaA == areaB) return 0;
		auto middle = [this](int a) { return paths->Live(areas[a].midCell) ? At(areas[a].midCell) : areas[a].mid; };

		Paths::Ticket &t = paths->scratch;
		t.q.body = b;
		const V3 start = from ? *from : middle(areaA);
		t.to = to ? *to : middle(areaB);
		t.teleRest = NOWAY;
		if (b.teleports) { paths->FindTeles(); if (!paths->teles.empty()) t.teleRest = 0; }
		paths->NewSearch(t, gates.size() * 2 + 1);
		Paths::Purse purse; purse.pops = POPS_ATONCE;
		paths->RoomsExpand(t, NONE, 0, start, areaA, areaB, purse);
		const int found = paths->RoomsRun(t, areaB, purse);
		// Not at the end of it (thousands of rooms): then the least it can still be, which is good enough for "about".
		const int cost = found > 0 ? paths->At(t, (int)gates.size() * 2).g : found == 0 && !t.open.empty() ? std::max(t.open.front().f, Far(start, t.to)) : NOWAY;
		paths->GiveBack(t);
		return cost;
	}
}
