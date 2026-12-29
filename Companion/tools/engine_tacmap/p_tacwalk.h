#pragma once
//==========================================================================
//
// [TACMAP] Following a way (p_tacmap.h): what everybody does who has been given one and has legs.
//
// Asks, asks again when the goal has gone elsewhere or the ground has changed, keeps the old way under his feet until the new
// one is there, knows which step he is at, and says when it is taking too long. It never moves anybody: it says where to head,
// and the caller does his own walking. Monsters (p_enemy.cpp) and bots (bots/b_move.cpp) use it.
//
// Knows no engine, like p_tacmap.h, and is the same on every machine for the same reasons: only tics, whole steps and the map.
//
//==========================================================================

#include <algorithm>
#include "p_tacmap.h"

namespace Tac
{
	inline double Flat(const V3 &a, const V3 &b) { const double x = b.x - a.x, y = b.y - a.y; return std::sqrt(x * x + y * y); }

	struct Walker
	{
		int ticket = NONE;					// the way he is on. Always one that was found
		int next = NONE;					// the one he has asked for
		int step = 0;						// the step he is walking to
		V3 from;							// where that stretch began
		int since = 0;						// ...and when
		V3 goal;							// what he asked the last time
		int asked = -100000;				// ...and when
		int wait = 0;						// how long before he may ask again
	};

	inline void WalkDrop(Map &m, Walker &w)
	{
		if (w.ticket != NONE) m.DropWay(w.ticket);
		if (w.next != NONE) m.DropWay(w.next);
		w.ticket = w.next = NONE;
	}

	// He has a new way: which of its steps is his? He has walked on since he asked, so the first may lie behind him. The furthest of
	// the first few he can walk straight to; no further than the first that is not a walk.
	inline void WalkStart(const Map &m, Walker &w, const Way &way, const V3 &pos, const Body &body, int tic)
	{
		w.step = 0; w.from = pos; w.since = tic;
		int last = 0;
		while (last < 5 && last + 1 < (int)way.steps.size() && way.steps[last + 1].kind == LK_WALK) ++last;
		for (; last > 0; --last)
			if (m.Straight(pos, way.steps[last].at, body, true)) { w.step = last; break; }
	}

	// Every tic he means to go to q.to. `mayAsk`: how many more questions may be asked now, by all who share it; null: as he likes.
	// WAY_FOUND: he has one, GetWay(w.ticket). WAY_WORKING: later. WAY_NOWAY: there is none, he asks again in a while.
	inline int WalkAsk(Map &m, Walker &w, const Query &q, int tic, int *mayAsk = nullptr)
	{
		const Way *has = w.ticket != NONE ? m.GetWay(w.ticket) : nullptr;	// looked at every time, or it is thrown away
		if (!has) w.ticket = NONE;
		if (w.next != NONE)
		{
			const Way *n = m.GetWay(w.next);
			if (n && n->state == WAY_FOUND && !n->steps.empty())
			{
				if (w.ticket != NONE) m.DropWay(w.ticket);
				w.ticket = w.next; w.next = NONE; w.wait = 35;
				has = m.GetWay(w.ticket);	// again: dropping the other may have moved it
				if (has) WalkStart(m, w, *has, q.from, q.body, tic);
			}
			else if (!n || n->state != WAY_WORKING)
			{
				m.DropWay(w.next); w.next = NONE;
				w.wait = n ? 175 : 35;		// no way there: the same question gets the same answer for a while
			}
		}
		const double moved = Flat(w.goal, q.to) + std::fabs(w.goal.z - q.to.z);
		if (w.asked >= 0 && moved > 96 && w.wait > 35) w.wait = 35;		// a different goal altogether
		if (w.next == NONE && tic - w.asked >= w.wait)
		{
			const bool ask = !has || has->stamp != m.version || moved > std::max(96.0, Flat(q.from, q.to) * 0.15);
			if (ask && (!mayAsk || *mayAsk > 0))
			{
				if (mayAsk) --*mayAsk;
				w.next = m.AskWay(q);
				w.goal = q.to; w.asked = tic; w.wait = 35;
			}
		}
		return has ? WAY_FOUND : w.next != NONE ? WAY_WORKING : WAY_NOWAY;
	}

	struct Aim
	{
		bool over = false;					// he is at the end of it
		V3 from, at;						// the stretch he is on
		uint8_t kind = LK_WALK;				// how one gets to `at`
		int line = NONE;
		bool last = false;
		uint8_t afterKind = LK_NONE; V3 after;	// the step after that, if there is one
	};

	inline bool WalkArrived(const Step &s, const V3 &from, const V3 &pos, double reach, double step)
	{
		const double d = Flat(pos, s.at), dz = std::fabs(pos.z - s.at.z);
		switch (s.kind)
		{
		case LK_TELE:	return d <= reach + 64 && dz <= 64;
		case LK_LIFT:	return d <= reach + 32 && dz <= step;
		case LK_JUMP:
		case LK_CLIMB:	return d <= reach + 16 && dz <= step;
		default: break;
		}
		if (dz > (s.kind == LK_DROP ? step : 48.0)) return false;
		if (d <= reach) return true;
		// gone past it, not far to the side: nobody turns round for a corner he has already taken
		const double len = Flat(from, s.at);
		if (len < 1 || d > 80) return false;
		const double ux = (s.at.x - from.x) / len, uy = (s.at.y - from.y) / len;
		const double ox = pos.x - s.at.x, oy = pos.y - s.at.y;
		return ox * ux + oy * uy >= 0 && std::fabs(ox * uy - oy * ux) <= reach * 2;
	}

	// Which step is he at, and what is it? Steps he has reached are taken off. reach: how near is near enough for him, step: what he steps up.
	inline Aim WalkAim(const Map &m, Walker &w, const Way &way, const V3 &pos, double reach, double step, int tic)
	{
		Aim a;
		const int n = (int)way.steps.size();
		if (w.step < 0) w.step = 0;
		for (int i = 0; i < 4 && w.step < n && WalkArrived(way.steps[w.step], w.from, pos, reach, step); ++i)
		{
			w.from = way.steps[w.step].at;
			++w.step; w.since = tic;
		}
		if (w.step >= n) { a.over = true; a.from = a.at = pos; return a; }
		const Step &s = way.steps[w.step];
		a.from = w.from; a.at = s.at; a.kind = s.kind; a.line = s.line; a.last = w.step + 1 == n;
		if (!a.last) { a.afterKind = way.steps[w.step + 1].kind; a.after = way.steps[w.step + 1].at; }
		if (s.kind == LK_TELE && m.world && s.line >= 0 && s.line < (int)m.world->lines.size())
		{
			// `at` is where he comes out. What he has to walk to is the line, over it from its front: the front is on its right hand
			const Line &l = m.world->lines[s.line];
			const double dx = l.x2 - l.x1, dy = l.y2 - l.y1, len2 = dx * dx + dy * dy;
			if (len2 > 0)
			{
				const double len = std::sqrt(len2);
				const double t = std::clamp(((w.from.x - l.x1) * dx + (w.from.y - l.y1) * dy) / len2, 0.2, 0.8);
				a.at = { l.x1 + dx * t - dy / len * 48, l.y1 + dy * t + dx / len * 48, w.from.z };
			}
		}
		return a;
	}

	// It takes longer than it can, or he has been thrown far off it. speed: units a tic he makes.
	inline bool WalkLate(const Walker &w, const Aim &a, const V3 &pos, double speed, int tic)
	{
		const double len = Flat(a.from, a.at);
		double most = 70 + 3 * len / std::max(speed, 0.5);
		if (a.kind == LK_DOOR) most += 140;
		if (a.kind == LK_LIFT) most += 525;
		if (a.afterKind == LK_LIFT) most += 350;	// the lift is still to come
		if (tic - w.since > most) return true;
		if (len < 1) return Flat(pos, a.at) > 192;
		const double ux = (a.at.x - a.from.x) / len, uy = (a.at.y - a.from.y) / len;
		return std::fabs((pos.x - a.from.x) * uy - (pos.y - a.from.y) * ux) > 160;
	}

	// The point on his stretch a little ahead of him. Heading for it rather than for the end keeps him on the line that was checked,
	// also when he can only walk in eight directions.
	inline V3 WalkAhead(const Aim &a, const V3 &pos, double ahead)
	{
		const double dx = a.at.x - a.from.x, dy = a.at.y - a.from.y, len = std::sqrt(dx * dx + dy * dy);
		if (len < 1) return a.at;
		const double t = std::max(0.0, ((pos.x - a.from.x) * dx + (pos.y - a.from.y) * dy) / len) + ahead;
		if (t >= len) return a.at;
		return { a.from.x + dx * t / len, a.from.y + dy * t / len, a.from.z + (a.at.z - a.from.z) * t / len };
	}

	// Is a door or a lift in his way as things are now? It looks no more than 128 units ahead: what is further may have changed by then.
	enum EAhead : uint8_t { AH_CLEAR, AH_MOVING, AH_SHUT };		// SHUT: at rest, and somebody has to work it
	struct Ahead { uint8_t state = AH_CLEAR; uint8_t mover = MV_NONE; int sector = NONE; int line = NONE; };
	inline Ahead WalkMover(const Map &m, const Aim &a, const V3 &pos, const Body &b)
	{
		Ahead h;
		if (!m.world) return h;
		const World &wd = *m.world;
		auto say = [&](int s, const Sector &sec)
		{
			h.state = sec.moving ? AH_MOVING : AH_SHUT; h.mover = sec.mover; h.sector = s;
			h.line = a.line != NONE && a.kind != LK_TELE ? a.line : sec.moverLine;
			if (h.line < 0 || h.line >= (int)wd.lines.size()) h.line = NONE;
		};
		if (a.kind == LK_LIFT)
		{	// he stands on it, and it is not up (or down) yet
			const int s = wd.SectorAt(a.at.x, a.at.y);
			if (s < 0 || s >= (int)wd.sectors.size()) return h;
			const Sector &sec = wd.sectors[s];
			if (sec.mover == MV_LIFT && std::fabs(sec.floor.Z(a.at.x, a.at.y) - a.at.z) > b.step) say(s, sec);
			return h;
		}
		const double len = Flat(pos, a.at), most = std::min(len, 128.0);
		if (len < 1) return h;
		int before = NONE;
		for (int i = 0; i <= 8; ++i)
		{
			const double t = most * i / 8 / len;
			const double x = pos.x + (a.at.x - pos.x) * t, y = pos.y + (a.at.y - pos.y) * t;
			const int s = wd.SectorAt(x, y);
			if (s == before || s < 0 || s >= (int)wd.sectors.size()) continue;
			before = s;
			const Sector &sec = wd.sectors[s];
			if (sec.mover == MV_NONE) continue;
			const double f = sec.floor.Z(x, y);
			if (sec.mover == MV_DOOR && sec.ceil.Z(x, y) - f < b.height) { say(s, sec); return h; }
			// a lift that is up while he is below, or down while he goes on above
			if (sec.mover == MV_LIFT && (f > std::max(pos.z, a.at.z) + b.step || f < std::min(pos.z, a.at.z) - b.step)) { say(s, sec); return h; }
			// ...or that he is to step on lower down than it is now
			if (sec.mover == MV_LIFT && i > 0 && f > pos.z + b.step) { say(s, sec); return h; }
		}
		return h;
	}
}
