//==========================================================================
//
// [TACMAP] Cover, sight, threat, hurt, claims, and finding a spot or a flank (see p_tacmap.h).
//
// Knows no engine: that header and the C++ library only.
//
// Every place given to these functions (a foe, an aim, a threat, a friend) is where somebody's FEET are; eyes are added here.
//
// Everything but SpotBuild is called from one thread, in the same order on every machine: FindSpot, ThreatAt and the rest
// have a budget of rays, and who asks first is served first. So whatever only one machine does (drawing the overlay, say)
// must not ask ThreatAt or FindSpot.
//
//==========================================================================

#include "p_tacmap.h"

#include <algorithm>
#include <array>
#include <climits>
#include <functional>
#include <queue>
#include <utility>

namespace Tac
{
	namespace
	{
		constexpr double DIAG = 0.70710678118654752;
		constexpr double UX[8] = { 1, DIAG, 0, -DIAG, -1, -DIAG, 0, DIAG };
		constexpr double UY[8] = { 0, DIAG, 1, DIAG, 0, -DIAG, -1, -DIAG };

		constexpr double COVER_REACH = 40;		// a wall no further than this is something to stand behind
		constexpr double ASIDE = 40;			// a step out from behind a corner: a body's width and a little
		constexpr double ASIDE_SEES = 64;		// ...and this much must be open in front of him then, or it is only a dent in the wall
		constexpr double STOREY = 72;			// further apart in height than this is another floor, however near it is on the map
		constexpr double CLAIM_APART = 48;		// two who claim nearer than this stand in each other's way

		constexpr size_t NOW_MOST = 256;		// claims, threats, hurts: of each
		constexpr int HURT_FADE = 4200;			// tics: two minutes
		constexpr int HURT_REACH = 128;
		constexpr int THREAT_RAYS = 256;		// a tic
		constexpr uint32_t MEMO = 16384;		// cells whose threat is remembered, a power of two

		constexpr uint32_t REACHED = 16384;		// FindSpot's memory of where it has been, a power of two
		constexpr int REACHED_MOST = 12000;		// ...which must never get full

		constexpr int AREAS_MOST = 12000;		// a pair of areas is two bits: 18 MB at the worst. Areas past this count as seen
		constexpr int AREAS_MANY = 2000;		// more than this: only pairs within 4000 units are worked out
		constexpr int SIGHT_LOOKS = 20000;		// pairs passed over in a tic, looking for one still to be done
		constexpr int SAMPLES = 10;
		constexpr double RINGS[5] = { 1024, 2048, 4000, 8000, 1e30 };	// near ones first: they matter first

		constexpr size_t FLANKS_MOST = 32;
		constexpr int TICKET_LIFE = 350;		// tics it is kept without being looked at
		constexpr int FLANK_POPS = 4000;
		constexpr int FLANK_TRIES = 4;

		double Dist2(const V3 &a, const V3 &b) { const double x = a.x - b.x, y = a.y - b.y; return std::sqrt(x * x + y * y); }
		bool Near(const V3 &a, const V3 &b, double within) { return std::fabs(a.z - b.z) < STOREY && Dist2(a, b) < within; }
		bool Sane(const V3 &a) { return std::isfinite(a.x) && std::isfinite(a.y) && std::isfinite(a.z); }
		V3 Up(const V3 &a, double h) { return { a.x, a.y, a.z + h }; }

		// Which of the eight directions is this. By comparing only: atan2 is not the same on every machine.
		int Octant(double dx, double dy)
		{
			const double ax = std::fabs(dx), ay = std::fabs(dy);
			if (ay <= ax * 0.41421356) return dx >= 0 ? 0 : 4;
			if (ax <= ay * 0.41421356) return dy >= 0 ? 2 : 6;
			if (dy > 0) return dx > 0 ? 1 : 3;
			return dx > 0 ? 7 : 5;
		}

		// Degrees, -180 to 180. Our own, for the same reason.
		double Degrees(double dx, double dy)
		{
			const double ax = std::fabs(dx), ay = std::fabs(dy);
			const double big = std::max(ax, ay);
			if (!(big > 0)) return 0;
			double t = std::min(ax, ay) / big, add = 0;
			if (t > 0.41421356) { t = (t - 1) / (t + 1); add = 45; }
			const double t2 = t * t;
			double sum = 0;
			for (int n = 21; n >= 1; n -= 2) sum = 1.0 / n - t2 * sum;
			double d = add + sum * t * 57.295779513082321;
			if (ay > ax) d = 90 - d;
			if (dx < 0) d = 180 - d;
			return dy < 0 ? -d : d;
		}

		double Turn(double d)					// into -180 to 180
		{
			if (!std::isfinite(d)) return 0;
			d -= 360 * std::floor(d / 360);
			return d > 180 ? d - 360 : d;
		}

		double ToSegment(const V3 &p, const V3 &a, const V3 &b, double *along = nullptr)
		{
			const double dx = b.x - a.x, dy = b.y - a.y, len = dx * dx + dy * dy;
			double t = len > 0 ? ((p.x - a.x) * dx + (p.y - a.y) * dy) / len : 0;
			t = std::clamp(t, 0.0, 1.0);
			if (along) *along = t;
			return Dist2(p, { a.x + dx * t, a.y + dy * t, 0 });
		}

		int Count(unsigned bits) { int n = 0; for (; bits; bits &= bits - 1) n++; return n; }

		bool Alive(const Map &m, int cell) { return cell >= 0 && (size_t)cell < m.cells.size() && m.cells[cell].gx != INT16_MIN; }
		int AreaOf(const Map &m, int cell)
		{
			if (!Alive(m, cell)) return NONE;
			const int a = m.cells[cell].area;
			return a >= 0 && (size_t)a < m.areas.size() ? a : NONE;
		}
		Cover CoverOf(const Map &m, int cell) { return cell >= 0 && (size_t)cell < m.cover.size() ? m.cover[cell] : Cover(); }

		struct Box
		{
			double x0 = 1e30, y0 = 1e30, x1 = -1e30, y1 = -1e30;
			bool Any() const { return x0 <= x1; }
			void Add(const Box &o) { x0 = std::min(x0, o.x0); y0 = std::min(y0, o.y0); x1 = std::max(x1, o.x1); y1 = std::max(y1, o.y1); }
			bool Touches(const Box &o) const { return x0 <= o.x1 && o.x0 <= x1 && y0 <= o.y1 && o.y0 <= y1; }
			double Gap(const Box &o) const
			{
				const double x = std::max({ 0.0, o.x0 - x1, x0 - o.x1 }), y = std::max({ 0.0, o.y0 - y1, y0 - o.y1 });
				return std::sqrt(x * x + y * y);
			}
		};

		// Where a claim or a hurt is, kept beside it: when the ground is built again its cell has another number or is gone,
		// and the place is all there is to find it by.
		struct Kept { int cell = NONE; V3 at; };

		template<class T> bool PlaceOf(const Map &m, const std::vector<T> &list, const std::vector<Kept> &kept, size_t i, V3 &at)
		{
			if (i < kept.size() && kept[i].cell == list[i].cell) { at = kept[i].at; return true; }
			if (!Alive(m, list[i].cell)) return false;
			at = m.At(list[i].cell);
			return true;
		}

		template<class T> void Drop(std::vector<T> &list, std::vector<Kept> &kept, size_t i)
		{
			list.erase(list.begin() + i);
			if (i < kept.size()) kept.erase(kept.begin() + i);
		}

		// The list may have been filled from outside (a loaded game): then the cell is all that is known.
		template<class T> void Keep(const Map &m, std::vector<T> &list, std::vector<Kept> &kept, bool moved)
		{
			if (kept.size() > list.size()) kept.resize(list.size());
			for (size_t i = 0; i < list.size();)
			{
				if (i >= kept.size() || kept[i].cell != list[i].cell)
				{
					if (!Alive(m, list[i].cell)) { Drop(list, kept, i); continue; }
					if (i >= kept.size()) kept.resize(i + 1);
					kept[i] = { list[i].cell, m.At(list[i].cell) };
				}
				else if (moved)
				{
					const int c = m.CellAt(kept[i].at);
					if (!Alive(m, c)) { Drop(list, kept, i); continue; }
					list[i].cell = kept[i].cell = c;
				}
				i++;
			}
		}

		int HurtLeft(const Hurt &h, int now)
		{
			const int age = std::max(0, now - h.tic);
			return age >= HURT_FADE ? 0 : (int)((int64_t)std::clamp(h.amount, 0, 1000) * (HURT_FADE - age) / HURT_FADE);
		}
	}

	struct Map::Spots
	{
		// ---- the Now layer
		std::vector<Kept> claimAt, hurtAt;
		int keptVersion = INT_MIN;
		std::vector<int> threatArea;			// where each threat is
		bool threatsNew = true;
		int threatVersion = INT_MIN;

		struct Memo { uint32_t epoch = 0; int cell = NONE, team = 0, value = 0; };
		std::vector<Memo> memo;
		uint32_t epoch = 1;						// what is remembered is good while this stays the same
		int memoTic = INT_MIN, memoVersion = INT_MIN;
		int threatRays = 0;

		// ---- what area sees what
		// Areas are numbered afresh whenever the ground is built again, so the table goes by SLOTS: an area that is still the
		// same one keeps its slot, and all that is known of it.
		typedef std::array<int, 9> Key;
		struct Slot { Key key{}; int area = NONE; Box box; };
		struct Points { bool done = false; int count = 0; V3 pt[SAMPLES]; };
		std::vector<Slot> slots;				// area NONE: free
		std::vector<Points> points;				// by slot; apart from them, for the slots are run through all the time
		std::vector<int> freeSlots, slotOf;		// slotOf: by area
		std::vector<uint64_t> known, sees;		// a bit a pair, at Pair(higher slot, lower slot): so it grows without moving anything
		int slotVersion = INT_MIN;
		struct DoorAt { V3 at; double half; };
		std::vector<DoorAt> doors;
		bool running = false, again = false;	// a pass over all pairs; another one after it
		int ring = 0, hi = 1, lo = 0, ray = 0;
		Box redo, redoNext;						// ground that has changed: what was blocked across it is looked at again

		// ---- FindSpot
		struct Reached { uint32_t stamp = 0; int cell = NONE, key = 0, base = 0; };
		std::vector<Reached> reached;
		uint32_t stamp = 0;
		int reachedCount = 0;

		// ---- flanks
		struct Flank
		{
			int ticket = 0, looked = 0, way = NONE, version = 0, asks = 0;
			bool planned = false, stale = false;	// stale: the gates and areas have been numbered again since: the way he has is good, the rest of the list is not
			V3 self, target, front; Body body; int team = 0, who = 0;
			std::vector<int> gates; size_t next = 0;	// those worth trying, best first
			std::vector<int> avoid;
			std::vector<V3> eyes;
			FlankPlan plan;
		};
		std::vector<Flank> flanks;				// by ticket, rising
		int nextTicket = 1;

		static size_t Pair(int a, int b) { if (a < b) std::swap(a, b); return (size_t)a * (size_t)(a - 1) / 2 + (size_t)b; }
		static bool Get(const std::vector<uint64_t> &v, size_t i) { return (i >> 6) < v.size() && ((v[i >> 6] >> (i & 63)) & 1); }
		static void Set(std::vector<uint64_t> &v, size_t i, bool on)
		{
			if ((i >> 6) >= v.size()) return;
			if (on) v[i >> 6] |= (uint64_t)1 << (i & 63); else v[i >> 6] &= ~((uint64_t)1 << (i & 63));
		}

		void Refresh(Map &m)
		{
			if (!m.Ready()) return;
			const bool moved = keptVersion != m.version;
			Keep(m, m.claims, claimAt, moved);
			Keep(m, m.hurts, hurtAt, moved);
			keptVersion = m.version;
		}

		// ------------------------------------------------------------------ sight
		void SyncAreas(const Map &m)
		{
			if (slotVersion == m.version && slotOf.size() == m.areas.size()) return;
			slotVersion = m.version;
			ray = 0;

			const auto whole = [](double v) { return std::isfinite(v) ? (int)std::clamp(std::floor(v), -1e9, 1e9) : 0; };
			std::vector<Key> keys(m.areas.size());
			std::vector<int> fresh(m.areas.size()), old;
			for (size_t i = 0; i < m.areas.size(); i++)
			{
				const Area &a = m.areas[i];
				keys[i] = { whole(a.mid.x), whole(a.mid.y), whole(a.mid.z), a.cells, whole(a.minx), whole(a.miny), whole(a.maxx), whole(a.maxy), (int)a.gates.size() };
				fresh[i] = (int)i;
			}
			doors.clear();
			for (const Gate &g : m.gates)
				if ((g.kind == LK_DOOR || g.kind == LK_LIFT) && doors.size() < 512) doors.push_back({ g.at, std::max(32.0, g.width / 2) });

			// Mostly a door has shut again and every area is what it was.
			bool same = slotOf.size() == keys.size();
			for (size_t i = 0; same && i < keys.size(); i++) same = slotOf[i] != NONE && slots[slotOf[i]].key == keys[i];
			if (same) return;

			for (size_t i = 0; i < slots.size(); i++) if (slots[i].area != NONE) old.push_back((int)i);
			std::sort(fresh.begin(), fresh.end(), [&](int a, int b) { return keys[a] != keys[b] ? keys[a] < keys[b] : a < b; });
			std::sort(old.begin(), old.end(), [&](int a, int b) { return slots[a].key != slots[b].key ? slots[a].key < slots[b].key : a < b; });

			slotOf.assign(m.areas.size(), NONE);
			std::vector<int> unplaced;
			size_t o = 0;
			const auto gone = [&](int s) { redoNext.Add(slots[s].box); slots[s] = Slot(); points[s] = Points(); freeSlots.push_back(s); again = true; };
			for (int a : fresh)
			{
				while (o < old.size() && slots[old[o]].key < keys[a]) gone(old[o++]);
				if (o < old.size() && slots[old[o]].key == keys[a]) { slots[old[o]].area = a; slotOf[a] = old[o++]; }
				else unplaced.push_back(a);
			}
			while (o < old.size()) gone(old[o++]);

			std::sort(unplaced.begin(), unplaced.end());
			std::sort(freeSlots.begin(), freeSlots.end(), [](int a, int b) { return a > b; });	// the lowest is taken first
			for (int a : unplaced)
			{
				int s;
				if (!freeSlots.empty())
				{
					s = freeSlots.back(); freeSlots.pop_back();
					for (int t = 0; t < (int)slots.size(); t++) if (t != s) { const size_t p = Pair(s, t); Set(known, p, false); Set(sees, p, false); }
				}
				else if ((int)slots.size() < AREAS_MOST) { s = (int)slots.size(); slots.emplace_back(); points.emplace_back(); }
				else continue;
				Slot &n = slots[s];
				n.key = keys[a]; n.area = a;
				const Area &ar = m.areas[a];
				n.box.x0 = ar.minx; n.box.y0 = ar.miny; n.box.x1 = ar.maxx; n.box.y1 = ar.maxy;
				slotOf[a] = s;
				redoNext.Add(n.box);
				again = true;
			}
			const size_t n = slots.size(), words = n < 2 ? 0 : (n * (n - 1) / 2 + 63) / 64;
			if (known.size() < words) { known.resize(words, 0); sees.resize(words, 0); }
		}

		// Points of an area to look from: its middle, its gates (what sees out of a room mostly does so there), and as far as
		// one can walk from the middle in each direction (windows).
		void Sample(const Map &m, int area, Points &s)
		{
			s.done = true; s.count = 0;
			if (area < 0 || (size_t)area >= m.areas.size()) return;
			const Area &a = m.areas[area];
			if (!Alive(m, a.midCell)) return;
			const int most = a.cells < 24 ? 3 : a.cells < 150 ? 6 : SAMPLES;
			s.pt[s.count++] = Up(m.At(a.midCell), EYE);
			for (size_t i = 0; i < a.gates.size() && s.count < 1 + most / 2; i++)
			{
				if (a.gates[i] < 0 || (size_t)a.gates[i] >= m.gates.size()) continue;
				const Gate &g = m.gates[a.gates[i]];
				const int c = g.a == area ? g.cellA : g.cellB;
				if (Alive(m, c)) s.pt[s.count++] = Up(m.At(c), EYE);
			}
			static constexpr int order[8] = { 0, 4, 2, 6, 1, 5, 3, 7 };
			for (int k = 0; k < 8 && s.count < most; k++)
			{
				int c = a.midCell;
				for (int n = 0; n < 256; n++)
				{
					const int to = m.cells[c].link[order[k]];
					if (!Alive(m, to) || m.cells[to].area != area) break;
					c = to;
				}
				if (c != a.midCell) s.pt[s.count++] = Up(m.At(c), EYE);
			}
		}

		// Two areas one walks from into the other see each other.
		static bool Joined(const Map &m, int a, int b)
		{
			const Area &x = m.areas[a], &y = m.areas[b];
			for (int i : x.gates.size() <= y.gates.size() ? x.gates : y.gates)
			{
				if (i < 0 || (size_t)i >= m.gates.size()) continue;
				const Gate &g = m.gates[i];
				if (g.kind != LK_TELE && g.kind != LK_LIFT && ((g.a == a && g.b == b) || (g.a == b && g.b == a))) return true;
			}
			return false;
		}

		// The question is whether they CAN see each other, and a ray is stopped by a door that happens to be shut. So a ray
		// that would go through a door is tried again as two, up to it and on behind it.
		bool Looks(const Map &m, const V3 &a, const V3 &b, int &rays) const
		{
			rays--;
			if (m.Ray(a, b, false)) return true;
			const double len = Dist2(a, b);
			if (len < 1) return false;
			for (const DoorAt &d : doors)
			{
				double t;
				if (ToSegment(d.at, a, b, &t) > d.half) continue;
				if (std::fabs(a.z + (b.z - a.z) * t - d.at.z) > 128) continue;
				const double t0 = std::max(0.0, t - 72 / len), t1 = std::min(1.0, t + 72 / len);
				const V3 before = { a.x + (b.x - a.x) * t0, a.y + (b.y - a.y) * t0, a.z + (b.z - a.z) * t0 };
				const V3 after = { a.x + (b.x - a.x) * t1, a.y + (b.y - a.y) * t1, a.z + (b.z - a.z) * t1 };
				rays--;
				if (!m.Ray(a, before, false)) return false;
				rays--;
				return m.Ray(after, b, false);
			}
			return false;
		}

		void SightTick(Map &m)
		{
			int rays = PIECES_RAYS, looks = SIGHT_LOOKS;
			const int rings = m.areas.size() > (size_t)AREAS_MANY ? 3 : 5;
			while (looks-- > 0)
			{
				if (!running)
				{
					if (!again) break;
					running = true; again = false;
					ring = 0; hi = 1; lo = 0; ray = 0;
					redo = redoNext; redoNext = Box();
				}
				if (hi >= (int)slots.size())
				{
					hi = 1; lo = 0; ray = 0;
					if (++ring >= rings) running = false;
					continue;
				}
				if (lo >= hi || slots[hi].area == NONE) { hi++; lo = 0; ray = 0; continue; }

				const size_t p = Pair(hi, lo);
				if (!redo.Any() && (p & 63) == 0 && lo + 64 <= hi && known[p >> 6] == ~(uint64_t)0) { lo += 64; ray = 0; continue; }

				const Slot &a = slots[hi], &b = slots[lo];
				bool todo = b.area != NONE;
				if (todo && Get(known, p))
				{
					Box both = a.box; both.Add(b.box);
					todo = redo.Any() && !Get(sees, p) && both.Touches(redo);
				}
				if (todo)
				{
					const double gap = a.box.Gap(b.box);
					todo = gap <= RINGS[ring] && (ring == 0 || gap > RINGS[ring - 1]);
				}
				if (!todo) { lo++; ray = 0; continue; }

				Points &from = points[hi], &to = points[lo];
				if (!from.done) Sample(m, a.area, from);
				if (!to.done) Sample(m, b.area, to);
				bool seen = !from.count || !to.count || (ray == 0 && Joined(m, a.area, b.area));	// nowhere to look from: better too careful
				const int all = from.count * to.count;
				while (!seen && ray < all)
				{
					if (rays < 3) { m.costs.rays += PIECES_RAYS - rays; return; }	// on with this pair next tic
					seen = Looks(m, from.pt[ray / to.count], to.pt[ray % to.count], rays);
					ray++;
				}
				Set(known, p, true);
				Set(sees, p, seen);
				lo++; ray = 0;
			}
			m.costs.rays += PIECES_RAYS - rays;
		}

		// ------------------------------------------------------------------ FindSpot: where it has been
		Reached *Find(int cell, bool add)
		{
			uint32_t i = ((uint32_t)cell * 2654435761u) >> 18;
			for (;; i = (i + 1) & (REACHED - 1))
			{
				Reached &r = reached[i];
				if (r.stamp == stamp) { if (r.cell == cell) return &r; continue; }
				if (!add || reachedCount >= REACHED_MOST) return nullptr;
				reachedCount++;
				r.stamp = stamp; r.cell = cell; r.key = INT_MAX; r.base = 0;
				return &r;
			}
		}

		// ------------------------------------------------------------------ flanks
		static bool GateOpen(const Map &m, const Gate &g, bool fromA, const Body &b)
		{
			if (!(fromA ? g.aToB : g.bToA)) return false;
			const int from = fromA ? g.cellA : g.cellB, to = fromA ? g.cellB : g.cellA;
			if (Alive(m, from) && Alive(m, to))
			{
				for (int d = 0; d < 8; d++) if (m.cells[from].link[d] == to) return m.LinkOpen(from, d, b);
				if ((size_t)from < m.farFirst.size())
				{
					int guard = 64;
					for (int f = m.farFirst[from]; f >= 0 && (size_t)f < m.fars.size() && guard-- > 0; f = (size_t)f < m.farNext.size() ? m.farNext[f] : NONE)
						if (m.fars[f].to == to) return m.FarOpen(m.fars[f], b);
				}
			}
			switch (g.kind)
			{
			case LK_DOOR: return b.doors;
			case LK_LIFT: return b.lifts;
			case LK_TELE: return b.teleports;
			case LK_CLIMB: return b.climb > 0;
			case LK_JUMP: return b.jump > 0;
			default: return true;
			}
		}

		struct Reach { std::vector<int> dist; std::vector<V3> in; };

		// About how far it is from one area to every other, never through `closed`. extra(area): what being in it costs more.
		template<class F> static void AreaSearch(const Map &m, int start, const V3 &from, int closed, const Body &b, Reach &r, F extra)
		{
			r.dist.assign(m.areas.size(), NOWAY);
			r.in.assign(m.areas.size(), V3());
			if (start < 0 || (size_t)start >= m.areas.size() || start == closed) return;
			typedef std::pair<int, int> Open;
			std::priority_queue<Open, std::vector<Open>, std::greater<Open>> open;
			r.dist[start] = 0; r.in[start] = from;
			open.push({ 0, start });
			for (int pops = 0; !open.empty() && pops < FLANK_POPS;)
			{
				const Open o = open.top(); open.pop();
				if (o.first != r.dist[o.second]) continue;
				pops++;
				for (int gi : m.areas[o.second].gates)
				{
					if (gi < 0 || (size_t)gi >= m.gates.size()) continue;
					const Gate &g = m.gates[gi];
					const bool fromA = g.a == o.second;
					const int to = fromA ? g.b : g.a;
					if (to < 0 || (size_t)to >= m.areas.size() || to == closed || to == o.second) continue;
					const int near = o.first + (int)Dist2(r.in[o.second], g.at) + 16;
					if (near >= r.dist[to] || !GateOpen(m, g, fromA, b)) continue;
					const int cost = near + extra(to);
					if (cost >= r.dist[to]) continue;
					const int cell = fromA ? g.cellB : g.cellA;
					r.dist[to] = cost;
					r.in[to] = Alive(m, cell) ? m.At(cell) : g.at;
					open.push({ cost, to });
				}
			}
		}

		// Which gates of the target's area are worth trying, best first. None: there is no second way in.
		void PlanFlank(Map &m, Flank &f)
		{
			f.planned = true; f.version = m.version;
			f.stale = false; f.asks = 0;
			f.gates.clear(); f.next = 0; f.avoid.clear();
			const int T = m.AreaAt(f.target), S = m.AreaAt(f.self), F = m.AreaAt(f.front);
			f.plan = FlankPlan(); f.plan.state = WAY_WORKING; f.plan.area = T;
			if (T < 0 || S < 0 || (size_t)T >= m.areas.size() || (size_t)S >= m.areas.size() || S == T) return;

			// the gate the front will come by
			Reach fr, me;
			AreaSearch(m, F, f.front, T, f.body, fr, [](int) { return 0; });
			int frontGate = NONE, best = NOWAY;
			bool bestWalks = false;
			for (int gi : m.areas[T].gates)
			{
				if (gi < 0 || (size_t)gi >= m.gates.size()) continue;
				const Gate &g = m.gates[gi];
				const int out = g.a == T ? g.b : g.a;
				if (out < 0 || (size_t)out >= m.areas.size() || out == T) continue;
				const bool walks = fr.dist[out] < NOWAY && GateOpen(m, g, g.a != T, f.body);
				const int d = walks ? fr.dist[out] + (int)Dist2(fr.in[out], g.at) : (int)Dist2(f.front, g.at);	// he is in there already, or nobody knows how he gets in: the nearest
				if (frontGate == NONE || (walks && !bestWalks) || (walks == bestWalks && d < best)) { frontGate = gi; best = d; bestWalks = walks; }
			}
			if (frontGate == NONE) return;
			const Gate &fg = m.gates[frontGate];
			const int frontOut = fg.a == T ? fg.b : fg.a;

			// how he gets to the others: not through the front's ground, nor where the target sees him, if there is any other way
			int rays = 32;
			std::vector<uint8_t> seen(m.areas.size(), 0);
			const V3 eye = Up(f.target, EYE);
			AreaSearch(m, S, f.self, T, f.body, me, [&](int a)
			{
				int cost = a == S ? 0 : a == F || a == frontOut ? 4000 : 0;
				if (!seen[a])
				{
					bool sees = m.AreaSees(T, a);
					if (sees && rays > 0 && Alive(m, m.areas[a].midCell)) { rays--; m.costs.rays++; sees = m.Ray(eye, Up(m.At(m.areas[a].midCell), EYE), false); }
					seen[a] = sees ? 2 : 1;
				}
				return cost + (seen[a] == 2 ? 600 : 0);
			});

			std::vector<std::pair<int, int>> list;
			for (int gi : m.areas[T].gates)
			{
				if (gi < 0 || (size_t)gi >= m.gates.size() || gi == frontGate) continue;
				const Gate &g = m.gates[gi];
				const int out = g.a == T ? g.b : g.a;
				if (out < 0 || (size_t)out >= m.areas.size() || out == T || me.dist[out] >= NOWAY) continue;
				if (Near(g.at, fg.at, 128) || (g.sector != NONE && g.sector == fg.sector)) continue;	// the other wing of the same door
				if (!GateOpen(m, g, g.a != T, f.body)) continue;
				int cost = me.dist[out] + (int)Dist2(me.in[out], g.at);
				if (out == frontOut) cost += 800;
				// from nearly the same side as the front it is hardly a flank
				const double ax = g.at.x - f.target.x, ay = g.at.y - f.target.y, bx = fg.at.x - f.target.x, by = fg.at.y - f.target.y;
				if (ax * bx + ay * by > 0.7 * std::sqrt((ax * ax + ay * ay) * (bx * bx + by * by))) cost += 400;
				list.push_back({ cost, gi });
			}
			std::sort(list.begin(), list.end());
			for (size_t i = 0; i < list.size() && i < (size_t)FLANK_TRIES; i++) f.gates.push_back(list[i].second);
			f.avoid.push_back(T);				// the way must end at the gate, not come across the room to it
			if (F != NONE && F != T && F != S) f.avoid.push_back(F);
			if (frontOut != F && frontOut != S) f.avoid.push_back(frontOut);
		}

		static bool ComesBy(const Map &m, const Flank &f, const Way &w)
		{
			if (f.plan.gate < 0 || (size_t)f.plan.gate >= m.gates.size()) return false;
			for (const Step &s : w.steps)
				if (AreaOf(m, s.cell) == f.plan.area && Dist2(s.at, f.plan.at) > std::max(128.0, m.gates[f.plan.gate].width)) return false;
			return true;
		}

		void FlankTick(Map &m)
		{
			for (size_t i = 0; i < flanks.size();)
			{
				if (m.tic - flanks[i].looked > TICKET_LIFE) { if (flanks[i].way != NONE) m.DropWay(flanks[i].way); flanks.erase(flanks.begin() + i); }
				else i++;
			}
			int plans = 1;						// one new one a tic: each is two searches over the areas
			for (Flank &f : flanks)
			{
				const bool done = f.plan.state == WAY_FOUND || f.plan.state == WAY_NOWAY;
				if (f.planned && f.version != m.version)
				{
					// the gates have been numbered again: is it still there?
					f.version = m.version;
					int now = NONE;
					if (f.plan.gate != NONE)
						for (size_t g = 0; g < m.gates.size() && now == NONE; g++) if (Near(m.gates[g].at, f.plan.at, 8)) now = (int)g;
					const int area = m.AreaAt(f.target);
					if (done) { f.plan.gate = now; f.plan.area = area; }
					else if (now == NONE || now != f.plan.gate || area != f.plan.area)
					{
						if (f.way != NONE) m.DropWay(f.way);
						f.way = NONE;
						f.planned = false;
					}
					else if (f.way == NONE) f.planned = false;
					else f.stale = true;
				}
				if (done) continue;
				if (!f.planned)
				{
					if (plans <= 0) continue;
					plans--;
					PlanFlank(m, f);
				}
				if (f.way == NONE)
				{
					if (f.next >= f.gates.size()) { f.plan.state = WAY_NOWAY; f.plan.gate = NONE; continue; }
					const int gi = f.gates[f.next];
					if (gi < 0 || (size_t)gi >= m.gates.size()) { f.next++; continue; }
					const Gate &g = m.gates[gi];
					const int inside = g.a == f.plan.area ? g.cellA : g.cellB;
					Query q;
					q.from = f.self;
					q.to = Alive(m, inside) ? m.At(inside) : g.at;
					q.body = f.body;
					q.mood = MOOD_UNSEEN | MOOD_APART;
					q.team = f.team; q.who = f.who;
					q.eyes.push_back(f.target);
					q.eyes.insert(q.eyes.end(), f.eyes.begin(), f.eyes.end());
					q.avoid = f.avoid;
					f.plan.gate = gi; f.plan.at = g.at;
					f.way = m.AskWay(q);			// NONE: too many waiting. Again next tic
					continue;
				}
				const Way *w = m.GetWay(f.way);
				if (w && (w->state == WAY_WORKING || w->state == WAY_NONE)) continue;
				if (!w && ++f.asks < 3) { f.way = NONE; if (f.stale) f.planned = false; continue; }	// lost: ask for the same again
				if (w && w->state == WAY_FOUND && !w->partial && ComesBy(m, f, *w))
				{
					f.plan.way = *w;
					f.plan.state = WAY_FOUND;
					f.plan.ok = true;
				}
				else if (f.stale) f.planned = false;
				else { f.next++; f.asks = 0; }
				m.DropWay(f.way);
				f.way = NONE;
			}
		}
	};

	void SpotsNew(Map *m) { if (!m->spots) m->spots = new Map::Spots; SpotsReset(m); }
	void SpotsDelete(Map *m) { delete m->spots; m->spots = nullptr; }
	void SpotsReset(Map *m)
	{
		m->cover.clear();
		m->claims.clear(); m->threats.clear(); m->hurts.clear();
		if (!m->spots) return;
		*m->spots = Map::Spots();
		m->spots->memo.resize(MEMO);
		m->spots->reached.resize(REACHED);
	}

	// ------------------------------------------------------------------ cover
	void Map::SpotBuild(int cell)
	{
		if (cell < 0 || (size_t)cell >= cover.size()) return;
		Cover c;
		if (Alive(*this, cell))
		{
			const V3 at = At(cell), eye = Up(at, EYE), low = Up(at, CROUCH);
			bool eyeStop[8], lowStop[8];
			for (int k = 0; k < 8; k++)
			{
				const double dx = UX[k] * COVER_REACH, dy = UY[k] * COVER_REACH;
				eyeStop[k] = !Ray(eye, { eye.x + dx, eye.y + dy, eye.z }, true);
				lowStop[k] = !Ray(low, { low.x + dx, low.y + dy, low.z }, true);
				if (lowStop[k]) (eyeStop[k] ? c.full : c.low) |= (uint8_t)(1 << k);
			}
			// The steps aside are the same eight places for every direction, so each is looked at once, and only if it is needed.
			int8_t aside[8] = {};				// 0 not looked at, 1 can be stood on, -1 cannot
			double asideZ[8] = {};
			for (int k = 0; k < 8; k++)
			{
				if (!(c.full & (1 << k))) continue;
				for (int side = 2; side <= 6; side += 4)
				{
					const int j = (k + side) & 7;
					if (eyeStop[j]) continue;
					const double x = at.x + UX[j] * ASIDE, y = at.y + UY[j] * ASIDE;
					if (!aside[j])
					{
						const Stand s = StandAt(x, y, at.z, BODY_R, BODY_H, STEP, true);
						aside[j] = s.ok && s.z >= at.z - STEP ? 1 : -1;
						asideZ[j] = s.z;
					}
					if (aside[j] < 0) continue;
					const double z = asideZ[j] + EYE;
					if (Ray({ x, y, z }, { x + UX[k] * ASIDE_SEES, y + UY[k] * ASIDE_SEES, z }, true)) { c.corner |= (uint8_t)(1 << k); break; }
				}
			}
		}
		cover[cell] = c;
	}

	// ------------------------------------------------------------------ sight
	bool Map::AreaSees(int a, int b) const
	{
		if (a == b || !spots || a < 0 || b < 0) return true;
		const Spots &s = *spots;
		if (s.slotVersion != version || s.slotOf.size() != areas.size() || (size_t)a >= areas.size() || (size_t)b >= areas.size()) return true;
		const int x = s.slotOf[a], y = s.slotOf[b];
		if (x == NONE || y == NONE) return true;
		const size_t p = Spots::Pair(x, y);
		return !Spots::Get(s.known, p) || Spots::Get(s.sees, p);
	}

	void Map::SightChanged(double minx, double miny, double maxx, double maxy)
	{
		if (!spots || !(minx <= maxx && miny <= maxy)) return;
		Box box;
		box.x0 = minx; box.y0 = miny; box.x1 = maxx; box.y1 = maxy;
		spots->redoNext.Add(box);
		spots->again = true;
	}

	void Map::NowRefresh() { if (spots) spots->Refresh(*this); }

	// ------------------------------------------------------------------ a spot
	Spot Map::FindSpot(const SpotQuery &q, std::vector<Spot> *all)
	{
		Spot out;
		if (all) all->clear();
		if (!spots || !Ready() || !Sane(q.self) || !Sane(q.around) || !Sane(q.aim)) return out;
		for (const V3 &f : q.foes) if (!Sane(f)) return out;
		Spots &s = *spots;
		s.Refresh(*this);
		s.SyncAreas(*this);

		const size_t foes = std::min<size_t>(q.foes.size(), 8);
		const double furthest = std::max(0.0, q.furthest);

		// ---- the ground he can get to: outward from where he stands and, when that is some way off, from the middle of
		// where he is to look as well, at the same time, so that neither uses up all the cells
		struct Open { int key, cell; bool operator>(const Open &o) const { return key != o.key ? key > o.key : cell > o.cell; } };
		std::priority_queue<Open, std::vector<Open>, std::greater<Open>> open;
		if (++s.stamp == 0) { for (auto &r : s.reached) r.stamp = 0; s.stamp = 1; }
		s.reachedCount = 0;
		const auto reach = [&](int cell, int key, int base)
		{
			Spots::Reached *r = s.Find(cell, true);
			if (!r || r->key <= key) return;
			r->key = key; r->base = base;
			open.push({ key, cell });
		};
		const int mine = CellAt(q.self), middle = CellAt(q.around);
		const double off = Dist2(q.self, q.around);
		if (Alive(*this, mine) && off <= furthest + 256) reach(mine, 0, 0);
		if (Alive(*this, middle) && middle != mine && (off > 128 || !Alive(*this, mine)))
		{
			int base = (int)std::min(off, 100000.0);
			const int a = AreaOf(*this, mine), b = AreaOf(*this, middle);
			if (a != NONE && b != NONE && a != b) base = std::max(base, AreaDistance(a, b, q.body, &q.self, &q.around));
			if (base < NOWAY) reach(middle, 0, base);
		}
		const double bound = std::max(furthest, off <= furthest + 256 ? off : 0.0) + 128;

		// ---- claims of friends that matter here
		std::vector<V3> taken;
		if ((q.want & SP_FREE) && q.team != 0)
			for (size_t i = 0; i < claims.size(); i++)
			{
				V3 at;
				if (claims[i].team == q.team && claims[i].who != q.who && claims[i].until > tic && PlaceOf(*this, claims, s.claimAt, i, at)
					&& Dist2(at, q.around) <= furthest + q.apart) taken.push_back(at);
			}

		const int aimArea = (q.want & SP_SEES) ? AreaAt(q.aim) : NONE;
		int foeArea[8];
		for (size_t i = 0; i < foes; i++) foeArea[i] = AreaAt(q.foes[i]);

		struct Maybe { int cell; int score; int guess; };	// guess: the part of the score that is only what the eight directions say of the foes
		std::vector<Maybe> list;
		int pops = 0;
		while (!open.empty() && pops < SPOT_CELLS)
		{
			const Open o = open.top(); open.pop();
			const Spots::Reached *r = s.Find(o.cell, false);
			if (!r || r->key != o.key) continue;
			pops++;
			const int base = r->base;
			const Cell &c = cells[o.cell];
			const V3 at = At(o.cell);

			for (int d = 0; d < 8; d++)
			{
				const int to = c.link[d];
				if (!Alive(*this, to) || Dist2(At(to), q.around) > bound || !LinkOpen(o.cell, d, q.body)) continue;
				const int more = c.kind[d] == LK_CLIMB ? 64 : c.kind[d] == LK_DOOR ? 48 : c.kind[d] == LK_DROP ? 16 : 0;
				reach(to, o.key + (d & 1 ? 45 : 32) + more, base);
			}
			if ((size_t)o.cell < farFirst.size())
			{
				int guard = 64;
				for (int f = farFirst[o.cell]; f >= 0 && (size_t)f < fars.size() && guard-- > 0; f = (size_t)f < farNext.size() ? farNext[f] : NONE)
				{
					const int to = fars[f].to;
					if (!Alive(*this, to) || Dist2(At(to), q.around) > bound || !FarOpen(fars[f], q.body)) continue;
					reach(to, o.key + 128 + (fars[f].kind == LK_TELE ? 0 : (int)Dist2(at, At(to))), base);
				}
			}

			// ---- may he stand here at all
			if (c.flags & CF_DOOR) continue;		// it would shut on him
			if ((q.want & SP_NOHURT) && (c.flags & CF_HURTS)) continue;
			if (q.notArea != NONE && c.area == q.notArea) continue;
			const double d = Dist2(at, q.around);
			if (d < q.nearest || d > furthest) continue;
			const double toAim = Dist2(at, q.aim);
			if (toAim < q.aimLo || toAim > q.aimHi) continue;
			if (q.angleLo >= 0 || q.side)
			{
				const double turn = Turn(Degrees(at.x - q.aim.x, at.y - q.aim.y) - q.angleFrom);	// over 0: anticlockwise, as yaw grows
				if (q.angleLo >= 0 && (std::fabs(turn) < q.angleLo || std::fabs(turn) > q.angleHi)) continue;
				if ((q.side > 0 && turn < 0) || (q.side < 0 && turn > 0)) continue;
			}
			if (q.hasYou && q.fromYou > 0 && ToSegment(at, q.you, q.aim) < q.fromYou) continue;
			bool free = true;
			for (const V3 &t : taken) if (Near(at, t, q.apart)) { free = false; break; }
			if (!free || !Fits(o.cell, q.body)) continue;

			// ---- how good does it look, without a single ray
			const Cover cv = CoverOf(*this, o.cell);
			const unsigned behind = cv.full | cv.low;
			int score = 2000 - std::min(base + o.key, 1000000);
			score += Count(behind) * 24;
			if (!behind) score -= 150;				// out in the middle
			for (int k = 0; k < 8; k++)				// a ledge: no floor there, and nothing to stop a fall or a shot either
				if ((c.link[k] == NONE || c.kind[k] == LK_DROP) && !(behind & (1u << k))) { score -= 80; break; }
			if (c.flags & CF_LIFT) score -= 200;
			int guess = 0;
			for (size_t i = 0; i < foes; i++)
			{
				const unsigned bit = 1u << Octant(q.foes[i].x - at.x, q.foes[i].y - at.y);
				if (cv.full & bit) guess += 400;
				else if (cv.low & bit) guess += 300;
				if (!AreaSees(c.area, foeArea[i])) guess += 300;
			}
			if (foes) guess /= (int)foes;
			if (q.want & SP_SEES)
			{
				const unsigned bit = 1u << Octant(q.aim.x - at.x, q.aim.y - at.y);
				if ((cv.full & bit) && !(cv.corner & bit)) guess -= 400;	// his nose is against a wall
				if (!AreaSees(c.area, aimArea)) guess -= 400;
			}
			list.push_back({ o.cell, score, guess });
		}
		costs.pops += pops;

		std::sort(list.begin(), list.end(), [](const Maybe &a, const Maybe &b)
			{ return a.score + a.guess != b.score + b.guess ? a.score + a.guess > b.score + b.guess : a.cell < b.cell; });

		// ---- and now with real rays, the best looking first
		const bool best = (q.want & SP_BEST) && foes && (q.want & (SP_COVER | SP_HIDDEN));
		const int raysMost = best ? SPOT_RAYS * 3 : SPOT_RAYS;
		int rays = raysMost;
		const auto clear = [&](const V3 &a, const V3 &b, bool shot) { rays--; return Ray(a, b, shot); };

		const auto foeEye = [&](size_t i) { return Up(q.foes[i], i < q.foeEyes.size() && std::isfinite(q.foeEyes[i]) ? q.foeEyes[i] : EYE); };
		// from there to what he is to see: does his friend stand in the line?
		const auto through = [&](const V3 &p)
		{
			if (!q.hasYou || !(q.youClear > 0)) return false;
			double along = 0;
			return ToSegment(q.you, p, q.aim, &along) < q.youClear && along > 0 && along < 1;
		};

		// A step to either side from which `mark` is seen. Straight aside from the wall, as SpotBuild tried it: square to the
		// line to `mark` he would catch on the corner he hides behind.
		const auto peek = [&](const V3 &at, const Cover &cv, const V3 &mark, V3 &where)
		{
			static constexpr int turns[3] = { 0, 1, 7 };
			const int k = Octant(mark.x - at.x, mark.y - at.y);
			for (int turn : turns)
			{
				const int wall = (k + turn) & 7;
				if (!(cv.corner & (1u << wall))) continue;
				for (int side = 2; side <= 6; side += 4)
				{
					if (rays < 2) return false;
					const int j = (wall + side) & 7;
					V3 p = { at.x + UX[j] * ASIDE, at.y + UY[j] * ASIDE, at.z };
					const Stand st = StandAt(p.x, p.y, at.z, q.body.radius, q.body.height, q.body.step, true);
					if (!st.ok || st.z < at.z - q.body.step) continue;
					p.z = st.z;
					rays--;							// walking there costs about what a ray does
					if (!Straight(at, p, q.body, true)) continue;
					if (!through(p) && clear(Up(p, EYE), Up(mark, EYE), false)) { where = p; return true; }
				}
			}
			return false;
		};

		// 1 good, 0 not, -1 the rays ran out before it was known
		const auto test = [&](const Maybe &m, Spot &spot)
		{
			const V3 at = At(m.cell), eye = Up(at, EYE);
			const Cover cv = CoverOf(*this, m.cell);
			spot.at = spot.peek = at; spot.cell = m.cell; spot.cover = CV_NONE;
			// Cells know a lift at both its heights. He wants to stand there now, not when it comes.
			const Stand now = StandAt(at.x, at.y, at.z, q.body.radius, q.body.height, q.body.step, true);
			if (!now.ok || std::fabs(now.z - at.z) > q.body.step) return 0;
			int covered = 0;
			bool low = false;
			if (q.want & (SP_COVER | SP_HIDDEN))
				for (size_t i = 0; i < foes; i++)
				{
					const V3 foe = foeEye(i);
					if (q.want & SP_HIDDEN)
					{
						if (rays < 1) return -1;
						if (clear(foe, eye, false)) return 0;
					}
					if (q.want & SP_COVER)
					{
						if (rays < 1) return -1;
						if (!clear(foe, eye, true)) { covered += 400; continue; }
						if (rays < 1) return -1;
						if (clear(foe, Up(at, CROUCH), true))
						{
							if (i == 0 || spot.bare >= q.bareMost) return 0;
							spot.bare++;
							continue;
						}
						covered += 300;
						low = true;
					}
				}
			bool corner = false;
			if (q.want & SP_SEES)
			{
				if (rays < 1) return -1;
				if (through(at) || !clear(eye, Up(q.aim, EYE), false))
				{
					if (!peek(at, cv, q.aim, spot.peek)) return rays < 2 ? -1 : 0;
					corner = true;
				}
			}
			if (foes && (q.want & SP_COVER)) spot.cover = low ? (corner ? CV_LOW | CV_CORNER : CV_LOW) : corner ? CV_CORNER : CV_FULL;
			else
			{
				// nobody asked for cover: say what the eight directions say of it
				const V3 &from = foes ? q.foes[0] : q.aim;
				const unsigned bit = 1u << Octant(from.x - at.x, from.y - at.y);
				spot.cover = corner || (cv.corner & bit) ? CV_CORNER : (cv.full & bit) ? CV_FULL : (cv.low & bit) ? CV_LOW : CV_NONE;
			}
			spot.score = m.score + (foes && (q.want & SP_COVER) ? covered / (int)foes : m.guess);
			if (best)
			{
				// What is hidden so far is his middle. A hand's breadth inside the edge, and every shot finds his shoulder
				for (size_t i = 0; i < foes && i < 2 && rays >= 2; i++)
				{
					const V3 foe = foeEye(i);
					const double dx = foe.x - at.x, dy = foe.y - at.y, len = std::sqrt(dx * dx + dy * dy);
					if (len < 1) continue;
					const double sx = -dy / len * (q.body.radius - 2), sy = dx / len * (q.body.radius - 2);
					if (clear(foe, { at.x + sx, at.y + sy, at.z + CROUCH }, true) || clear(foe, { at.x - sx, at.y - sy, at.z + CROUCH }, true)) spot.sides++;
				}
				spot.score -= spot.bare * 750 + spot.sides * 250;
			}
			spot.ok = true;
			return 1;
		};

		// Rays go first to those that look covered at all: there are always more cells near by in the open. And cells side by
		// side mostly fail together, so the neighbours of one that failed wait until the rest of their sort have been tried.
		const bool needRays = (q.want & SP_SEES) || (foes && (q.want & (SP_COVER | SP_HIDDEN)));
		const int enough = best ? 8 : needRays ? 4 : 1;
		std::vector<Spot> found;
		size_t likely = 0;
		if (foes && (q.want & (SP_COVER | SP_HIDDEN)))
			likely = std::stable_partition(list.begin(), list.end(), [](const Maybe &m) { return m.guess > 0; }) - list.begin();
		std::vector<V3> failed;
		std::vector<size_t> later;
		int good = 0;
		const auto attempt = [&](size_t i)
		{
			Spot spot;
			const int is = test(list[i], spot);
			if (is == 0) failed.push_back(At(list[i].cell));
			else if (is > 0)
			{
				good++;
				found.push_back(spot);
			}
		};
		for (int sort = 0; sort < 2; sort++)
		{
			later.clear();
			for (size_t i = sort ? likely : 0; i < (sort ? list.size() : likely) && good < enough && (rays > 0 || !needRays); i++)
			{
				const V3 at = At(list[i].cell);
				bool wait = false;
				for (const V3 &f : failed) if (Near(at, f, 64)) { wait = true; break; }
				if (wait) later.push_back(i); else attempt(i);
			}
			for (size_t i = 0; i < later.size() && good < enough && rays > 0; i++) attempt(later[i]);
		}

		std::sort(found.begin(), found.end(), [](const Spot &a, const Spot &b) { return a.score != b.score ? a.score > b.score : a.cell < b.cell; });
		if (!found.empty()) out = found[0];

		// Behind a wall, and where he is to look was not said: if a step aside shows him the first of the foes, tell him.
		if (out.ok && !(q.want & SP_SEES) && foes && (out.cover == CV_FULL || out.cover == CV_CORNER))
			out.cover = peek(out.at, CoverOf(*this, out.cell), q.foes[0], out.peek) ? CV_CORNER : CV_FULL;
		if (all && out.ok) { found[0] = out; *all = std::move(found); }
		costs.rays += raysMost - rays;
		return out;
	}

	// ------------------------------------------------------------------ a flank
	int Map::AskFlank(const V3 &self, const V3 &target, const V3 &front, const Body &b, int team, int who, const std::vector<V3> &eyes)
	{
		if (!spots || !Ready() || spots->flanks.size() >= FLANKS_MOST || !Sane(self) || !Sane(target) || !Sane(front)) return NONE;
		Spots::Flank f;
		f.ticket = spots->nextTicket;
		spots->nextTicket = f.ticket == INT_MAX ? 1 : f.ticket + 1;
		f.looked = tic;
		f.self = self; f.target = target; f.front = front;
		f.body = b; f.team = team; f.who = who;
		for (const V3 &e : eyes) if (Sane(e) && f.eyes.size() < 7) f.eyes.push_back(e);	// (the target's are the eighth)
		f.plan.state = WAY_WORKING;
		spots->flanks.push_back(f);
		return f.ticket;
	}

	const FlankPlan *Map::GetFlank(int ticket) const
	{
		if (spots) for (Spots::Flank &f : spots->flanks) if (f.ticket == ticket) { f.looked = tic; return &f.plan; }
		return nullptr;
	}

	void Map::DropFlank(int ticket)
	{
		if (!spots) return;
		for (size_t i = 0; i < spots->flanks.size(); i++)
		{
			if (spots->flanks[i].ticket != ticket) continue;
			if (spots->flanks[i].way != NONE) DropWay(spots->flanks[i].way);
			spots->flanks.erase(spots->flanks.begin() + i);
			return;
		}
	}

	// ------------------------------------------------------------------ claims
	bool Map::ClaimSpot(int team, int who, const V3 &at, int tics)
	{
		if (!spots || !Ready() || who == 0 || !Sane(at)) return false;
		Spots &s = *spots;
		s.Refresh(*this);
		const int cell = CellAt(at);
		if (!Alive(*this, cell)) return false;
		const V3 place = At(cell);
		for (size_t i = 0; i < claims.size();)
		{
			if (claims[i].until <= tic) { Drop(claims, s.claimAt, i); continue; }
			i++;
		}
		size_t mine = claims.size();
		for (size_t i = 0; i < claims.size(); i++)
		{
			if (claims[i].team != team) continue;
			if (claims[i].who == who) { mine = i; continue; }
			V3 p;
			if (team != 0 && PlaceOf(*this, claims, s.claimAt, i, p) && (claims[i].cell == cell || Near(p, place, CLAIM_APART))) return false;	// team 0: nobody's friend
		}
		if (mine == claims.size())
		{
			if (claims.size() >= NOW_MOST) return false;
			claims.emplace_back();
			s.claimAt.resize(claims.size());
		}
		Claim &c = claims[mine];
		c.team = team; c.who = who; c.cell = cell;
		c.until = tic + std::clamp(tics, 1, 1 << 28);
		s.claimAt[mine] = { cell, place };
		return true;
	}

	void Map::Release(int team, int who)
	{
		if (!spots) return;
		for (size_t i = 0; i < claims.size();)
		{
			if (claims[i].team == team && claims[i].who == who) Drop(claims, spots->claimAt, i);
			else i++;
		}
	}

	int Map::ClaimedBy(int team, const V3 &at, double within) const
	{
		if (!spots) return 0;
		int who = 0;
		double best = within;
		for (size_t i = 0; i < claims.size(); i++)
		{
			V3 p;
			if (claims[i].team != team || claims[i].until <= tic || !PlaceOf(*this, claims, spots->claimAt, i, p) || std::fabs(p.z - at.z) >= STOREY) continue;
			const double d = Dist2(p, at);
			if (who ? d < best : d <= best) { best = d; who = claims[i].who; }
		}
		return who;
	}

	// ------------------------------------------------------------------ threat and hurt
	void Map::AddThreat(int team, const V3 &at, double reach, int amount, int tics)
	{
		if (!spots || amount <= 0 || !(reach > 0) || tics <= 0 || !Sane(at)) return;
		amount = std::min(amount, 1000);
		const int until = tic + std::min(tics, 1 << 28);
		spots->threatsNew = true;
		// He who threatens is told of again and again as he moves: that is one threat, not ten.
		size_t to = threats.size();
		for (size_t i = 0; i < threats.size() && to == threats.size(); i++)
			if (threats[i].team == team && Near(threats[i].at, at, 32)) to = i;
		if (to == threats.size())
		{
			if (threats.size() < NOW_MOST) threats.emplace_back();
			else { to = 0; for (size_t i = 1; i < threats.size(); i++) if (threats[i].until < threats[to].until) to = i; }
			threats[to] = Threat();
		}
		Threat &t = threats[to];
		if (t.until <= tic) t = Threat();
		t.at = at; t.team = team;
		t.reach = std::max(t.reach, reach);
		t.amount = std::max(t.amount, amount);
		t.until = std::max(t.until, until);
	}

	void Map::AddHurt(int team, const V3 &at, int amount)
	{
		if (!spots || !Ready() || amount <= 0 || !Sane(at)) return;
		Spots &s = *spots;
		s.Refresh(*this);
		const int cell = CellAt(at);
		if (!Alive(*this, cell)) return;
		size_t to = hurts.size();
		int left = 0;
		for (size_t i = 0; i < hurts.size() && to == hurts.size(); i++)
			if (hurts[i].team == team && hurts[i].cell == cell) { to = i; left = HurtLeft(hurts[i], tic); }
		if (to == hurts.size())
		{
			if (hurts.size() < NOW_MOST) { hurts.emplace_back(); s.hurtAt.resize(hurts.size()); }
			else { to = 0; for (size_t i = 1; i < hurts.size(); i++) if (HurtLeft(hurts[i], tic) < HurtLeft(hurts[to], tic)) to = i; }
		}
		hurts[to] = { cell, team, tic, std::min(1000, left + std::min(amount, 1000)) };
		s.hurtAt[to] = { cell, At(cell) };
		s.epoch++;
	}

	int Map::ThreatAt(int team, int cell) const
	{
		if (!spots || (threats.empty() && hurts.empty()) || !Alive(*this, cell)) return 0;
		Spots &s = *spots;
		if (s.memo.size() != MEMO) return 0;
		if (s.memoTic != tic) { s.memoTic = tic; s.threatRays = THREAT_RAYS; s.epoch++; }
		if (s.memoVersion != version) { s.memoVersion = version; s.epoch++; }
		if (s.threatsNew || s.threatVersion != version || s.threatArea.size() != threats.size())
		{
			s.threatsNew = false; s.threatVersion = version; s.epoch++;
			s.threatArea.resize(threats.size());
			for (size_t i = 0; i < threats.size(); i++) s.threatArea[i] = AreaAt(threats[i].at);
		}
		Spots::Memo &memo = s.memo[((uint32_t)cell * 2654435761u + (uint32_t)team * 40503u) >> 18];
		if (memo.epoch == s.epoch && memo.cell == cell && memo.team == team) return memo.value;

		const V3 at = At(cell);
		const int area = cells[cell].area;
		int sum = 0;
		for (size_t i = 0; i < hurts.size() && sum < 1000; i++)
		{
			V3 p;
			if (hurts[i].team != team || !PlaceOf(*this, hurts, s.hurtAt, i, p) || !Near(p, at, HURT_REACH)) continue;
			sum += HurtLeft(hurts[i], tic) * (HURT_REACH - (int)Dist2(p, at)) / HURT_REACH;
		}
		for (size_t i = 0; i < threats.size() && sum < 1000; i++)
		{
			const Threat &t = threats[i];
			if (t.team != team || t.until <= tic || !(t.reach > 0)) continue;
			const double d = Dist2(t.at, at);
			if (d >= t.reach) continue;
			const int much = (int)(std::clamp(t.amount, 0, 1000) * (t.reach - d) / t.reach);
			if (much <= 0 || !AreaSees(s.threatArea[i], area)) continue;
			if (s.threatRays > 0)					// after that, that the rooms see each other must do
			{
				s.threatRays--;
				if (!Ray(Up(t.at, EYE), Up(at, EYE), false)) continue;
			}
			sum += much;
		}
		memo.epoch = s.epoch; memo.cell = cell; memo.team = team; memo.value = std::min(sum, 1000);
		return memo.value;
	}

	// ------------------------------------------------------------------ one tic
	void Map::SpotTick(int now)
	{
		tic = now;
		if (!spots) return;
		Spots &s = *spots;
		s.Refresh(*this);
		for (size_t i = 0; i < claims.size();) { if (claims[i].until <= now) Drop(claims, s.claimAt, i); else i++; }
		for (size_t i = 0; i < hurts.size();) { if (HurtLeft(hurts[i], now) <= 0) Drop(hurts, s.hurtAt, i); else i++; }
		for (size_t i = 0; i < threats.size();)
		{
			if (threats[i].until <= now) { threats.erase(threats.begin() + i); s.threatsNew = true; }
			else i++;
		}
		if (!Ready()) return;
		s.SyncAreas(*this);
		s.SightTick(*this);
		s.FlankTick(*this);
	}
}
