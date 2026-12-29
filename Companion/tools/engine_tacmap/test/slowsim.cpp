// [TACMAP] The slow body and the slow ray. See slowsim.h

#include "slowsim.h"
#include <algorithm>

using namespace Tac;

Plane SlowSim::FloorOf(int s, double x, double y, double z, double step, unsigned mode, double goal) const
{
	const Sector &sec = L.world.sectors[s];
	if ((mode & LIFTS_BOTH) && sec.mover == MV_LIFT)
	{
		double to = mode & LIFT_GOAL ? goal : z;
		bool up = mode & (LIFT_NEARER | LIFT_GOAL) ? std::fabs(sec.restZ - to) < std::fabs(sec.openZ - to) : sec.restZ <= z + step + 0.01;
		return FlatPlane(up ? sec.restZ : sec.openZ);
	}
	(void)x; (void)y;
	return sec.floor;
}

Fit SlowSim::BoxAt(double x, double y, double z, double r, double h, double step, unsigned mode, bool monster, double goal) const
{
	Fit f;
	const World &w = L.world;
	f.sector = L.SectorAt(x, y);
	if (f.sector < 0) { f.why = "in the void"; return f; }

	// Every sector the box lies in: the one under its middle and both sides of every line that has the box on both sides.
	std::vector<int> under = { f.sector };
	bool wall = false;
	double x1 = x - r, x2 = x + r, y1 = y - r, y2 = y + r;
	constexpr double HAIR = 1e-6;
	L.LinesNear(x1, y1, x2, y2, [&](int i)
	{
		const Line &l = w.lines[i];
		if (std::max(l.x1, l.x2) <= x1 + HAIR || std::min(l.x1, l.x2) >= x2 - HAIR || std::max(l.y1, l.y2) <= y1 + HAIR || std::min(l.y1, l.y2) >= y2 - HAIR) return;
		double dx = l.x2 - l.x1, dy = l.y2 - l.y1, len = std::hypot(dx, dy);
		if (len == 0) return;
		double lo = 1e30, hi = -1e30;
		for (int k = 0; k < 4; k++)
		{
			double side = (dx * ((k & 2 ? y2 : y1) - l.y1) - dy * ((k & 1 ? x2 : x1) - l.x1)) / len;
			lo = std::min(lo, side); hi = std::max(hi, side);
		}
		if (lo >= -HAIR || hi <= HAIR) return;
		if (l.front < 0 || l.back < 0 || (l.flags & (LF_SOLID | LF_BLOCKBODY)) || (monster && (l.flags & LF_MONSTERS))) wall = true;
		if (l.front >= 0) under.push_back(l.front);
		if (l.back >= 0) under.push_back(l.back);
	});
	std::sort(under.begin(), under.end());
	under.erase(std::unique(under.begin(), under.end()), under.end());

	f.floor = -1e30; f.ceil = 1e30;
	bool high = false;
	for (int s : under)
	{
		const Sector &sec = w.sectors[s];
		double fz = FloorOf(s, x, y, z, step, mode, goal).Z(x, y), cz = sec.ceil.Z(x, y);
		if (sec.mover == MV_DOOR) { f.doors.push_back(s); if (mode & DOORS_OPEN) cz = std::max(cz, sec.openZ); }
		if (sec.mover == MV_LIFT) { f.onLift = true; f.lifts++; }
		if (!IsFlat(sec.floor) || !IsFlat(sec.ceil)) f.onSlope = true;
		if (fz > z + step + 0.01) high = true;
		f.floor = std::max(f.floor, fz); f.ceil = std::min(f.ceil, cz);
		for (auto &slab : sec.slabs)
		{
			if (!IsFlat(slab.top) || !IsFlat(slab.bottom)) f.onSlope = true;
			if (slab.top.Z(x, y) <= z + step + 0.01) f.floor = std::max(f.floor, slab.top.Z(x, y));
			else f.ceil = std::min(f.ceil, slab.bottom.Z(x, y));
		}
	}
	bool prop = false;
	for (auto &p : w.props)
	{
		double away = std::max(std::fabs(p.x - x), std::fabs(p.y - y)) - (p.r + r);
		if (away < 1) f.nearProp = true;
		if (away < -HAIR && p.z < f.floor + h && p.z + p.h > f.floor) prop = true;
	}
	if (wall) f.why = "a wall";
	else if (high) f.why = "too high a step";
	else if (f.ceil - f.floor < h - 0.01) f.why = "no room over his head";
	else if (prop) f.why = "a pillar or the like";
	else f.ok = true;
	return f;
}

static bool Crosses(const Line &l, const V3 &a, const V3 &b)	// from its front to its back
{
	double dx = l.x2 - l.x1, dy = l.y2 - l.y1;
	double sa = dx * (a.y - l.y1) - dy * (a.x - l.x1), sb = dx * (b.y - l.y1) - dy * (b.x - l.x1);
	constexpr double ON = 1.0 / 65536;							// as the engine does (P_PointOnLineSidePrecise), or whoever walks along the line itself crosses it by rounding
	if (!(sa <= ON && sb > ON)) return false;					// under 0 is its right, the front
	double t = sa / (sa - sb), x = a.x + (b.x - a.x) * t, y = a.y + (b.y - a.y) * t;
	double len = std::hypot(dx, dy), u = ((x - l.x1) * dx + (y - l.y1) * dy) / len;
	return u > 0.1 && u < len - 0.1;							// its very end: a matter of a hair
}

Walked SlowSim::Walk(const V3 &a, const V3 &b, const Body &body, double step, unsigned mode, bool air) const
{
	Walked w;
	w.at = a;
	double len = std::hypot(b.x - a.x, b.y - a.y);
	if (!(len < 100000)) { w.why = "not a place"; return w; }
	int n = std::max(1, (int)std::ceil(len));
	double z = a.z;
	for (int i = 0; i <= n; i++)
	{
		double t = (double)i / n;
		V3 p = { a.x + (b.x - a.x) * t, a.y + (b.y - a.y) * t, z };
		Fit f = BoxAt(p.x, p.y, z, body.radius, body.height, step, mode, body.monster, b.z);
		for (int d : f.doors) if (std::find(w.doors.begin(), w.doors.end(), d) == w.doors.end()) w.doors.push_back(d);
		if (!f.ok) { w.why = f.why; return w; }
		bool flying = air && i > 0 && i < n && f.floor < z;
		if (flying && f.ceil - z < body.height) { w.why = "his head hits something in the jump"; return w; }
		if (!flying)
		{
			w.fell = std::max(w.fell, z - f.floor); w.rose = std::max(w.rose, f.floor - z);
			z = f.floor;
		}
		p.z = z;
		if (i > 0) for (int k : L.teleLines) if (Crosses(L.world.lines[k], w.at, p)) { w.why = "a teleporter takes him"; return w; }
		w.at = p;
	}
	w.ok = true;
	return w;
}

Walked SlowSim::WalkTo(const V3 &a, const V3 &b, const Body &body, double step, unsigned mode, bool air) const
{
	Walked first;
	for (unsigned lift : { 0u, (unsigned)LIFT_NEARER, (unsigned)LIFT_GOAL })
	{
		Walked w = Walk(a, b, body, step, mode | lift, air);
		if (w.ok && std::fabs(w.at.z - b.z) > 2)
		{
			// A place's height is a player's. A wider body stands higher at the same place, on what only he reaches: that is no other height.
			Fit own = BoxAt(b.x, b.y, b.z, body.radius, body.height, step, mode | lift, body.monster, b.z);
			if (body.radius <= BODY_R || !own.ok || std::fabs(own.floor - w.at.z) > 0.1) { w.ok = false; w.why = "he comes out at another height"; }
		}
		if (w.ok) return w;
		if (!lift) first = w;
		if (!(mode & LIFTS_BOTH)) break;
	}
	return first;
}

bool SlowSim::Ray(const V3 &a, const V3 &b, bool shot) const
{
	const World &w = L.world;
	struct Hit { double t; int line; };
	std::vector<Hit> hits;
	double rx = b.x - a.x, ry = b.y - a.y, rz = b.z - a.z;
	for (size_t i = 0; i < w.lines.size(); i++)		// all of them: that is what makes it worth asking
	{
		const Line &l = w.lines[i];
		double dx = l.x2 - l.x1, dy = l.y2 - l.y1, den = rx * dy - ry * dx;
		if (den == 0) continue;
		double t = ((l.x1 - a.x) * dy - (l.y1 - a.y) * dx) / den, u = ((l.x1 - a.x) * ry - (l.y1 - a.y) * rx) / den;
		if (t < 0 || t > 1 || u < 0 || u > 1) continue;
		hits.push_back({ t, (int)i });
	}
	std::sort(hits.begin(), hits.end(), [](const Hit &x, const Hit &y) { return x.t != y.t ? x.t < y.t : x.line < y.line; });

	auto inside = [&](int s, double t, bool atLine)		// is the ray in the open there?
	{
		if (s < 0) return false;
		double x = a.x + rx * t, y = a.y + ry * t, z = a.z + rz * t;
		const Sector &sec = w.sectors[s];
		if (z < sec.floor.Z(x, y) || z > sec.ceil.Z(x, y)) return false;
		if (atLine) for (auto &sl : sec.slabs) if ((shot || !sl.seethrough) && z > sl.bottom.Z(x, y) && z < sl.top.Z(x, y)) return false;
		return true;
	};
	auto through = [&](int s, double t0, double t1)		// from t0 to t1 inside one sector: does a slab lie between?
	{
		if (s < 0) return false;
		for (auto &sl : w.sectors[s].slabs)
		{
			if (sl.seethrough && !shot) continue;
			auto where = [&](double t)
			{
				double x = a.x + rx * t, y = a.y + ry * t, z = a.z + rz * t;
				return z >= sl.top.Z(x, y) ? 1 : z <= sl.bottom.Z(x, y) ? -1 : 0;
			};
			int p = where(t0), q = where(t1);
			if (p == 0 || q == 0 || p != q) return false;
		}
		return true;
	};
	int s = L.SectorAt(a.x, a.y);
	double at = 0;
	if (!inside(s, 0, true)) return false;
	for (auto &h : hits)
	{
		const Line &l = w.lines[h.line];
		if (l.front < 0 || l.back < 0 || (l.flags & LF_SOLID)) return false;
		if (l.flags & (shot ? LF_BLOCKSHOT : LF_BLOCKSIGHT)) return false;
		if (!inside(l.front, h.t, true) || !inside(l.back, h.t, true)) return false;
		// Coming from the front or from the back?
		bool fromFront = (l.x2 - l.x1) * (a.y - l.y1) - (l.y2 - l.y1) * (a.x - l.x1) < 0;
		if (!through(fromFront ? l.front : l.back, at, h.t)) return false;
		s = fromFront ? l.back : l.front;
		at = h.t;
	}
	return through(s, at, 1) && inside(s, 1, true);
}

bool SlowSim::RayMayBe(const V3 &a, const V3 &b, bool shot, bool answer) const
{
	if (Ray(a, b, shot) == answer) return true;
	double len = std::max(1., std::hypot(b.x - a.x, b.y - a.y)), nx = -(b.y - a.y) / len, ny = (b.x - a.x) / len;
	for (int i = 0; i < 9; i++)
	{
		double s = (i % 3 - 1) * 0.1, z = (i / 3 - 1) * 0.1;
		if (Ray({ a.x + nx * s, a.y + ny * s, a.z + z }, { b.x + nx * s, b.y + ny * s, b.z + z }, shot) == answer) return true;
	}
	return false;
}

Walked SlowSim::Follow(const V3 &from, const Way &way, const Body &body) const
{
	Walked w;
	w.at = from;
	double keep = body.step, owed = 0;		// owed: a wide body steps off a ledge and still has a side on it. He falls on the next stretch, and that belongs to the drop
	auto fail = [&](const char *why) { w.ok = false; w.why = why; return w; };
	for (auto &s : way.steps)
	{
		V3 a = w.at;
		double flat = std::hypot(s.at.x - a.x, s.at.y - a.y);
		Walked k;
		switch (s.kind)
		{
		case LK_WALK:
			// Shut doors are shut here: one that is on the way has to be a step of its own, or nobody opens it.
			k = WalkTo(a, s.at, body, keep, LIFTS_BOTH);
			if (!k.ok && WalkTo(a, s.at, body, keep, MOVERS_FREE).ok) k.why = "a door on the way that the way does not name";
			else if (k.ok && k.fell > std::max(body.step, owed) + 1) { k.ok = false; k.why = "a walk that falls off a ledge"; }
			owed = 0;
			break;
		case LK_DROP:
			k = WalkTo(a, s.at, body, keep, MOVERS_FREE);		// a step has one kind: it cannot say drop and door
			if (!k.ok && body.radius > BODY_R)
			{
				Walked over = Walk(a, s.at, body, keep, MOVERS_FREE);
				if (over.ok && over.at.z > s.at.z + 2 && over.at.z <= a.z + 2) { k = over; owed = over.at.z - s.at.z; }
			}
			if (k.ok && k.fell + owed > body.drop + 1) { k.ok = false; k.why = "he falls further than he may"; }
			break;
		case LK_CLIMB:
			k = WalkTo(a, s.at, body, std::max(keep, body.climb), MOVERS_FREE);
			break;
		case LK_JUMP:
			if (flat > body.jump + 4 * body.radius + 2 * CELL) { k.why = "too wide a jump"; k.at = a; break; }
			k = WalkTo(a, s.at, body, std::max(keep, body.climb), LIFTS_BOTH, true);
			break;
		case LK_DOOR:
			k = WalkTo(a, s.at, body, keep, MOVERS_FREE);
			if (k.ok && !body.doors) { k.ok = false; k.why = "a door, and he opens none"; }
			break;
		case LK_LIFT:
		{
			// To the lift's other height. He may walk a little at either end.
			k.at = a;
			int on = L.SectorAt(s.at.x, s.at.y);
			if (on < 0 || L.world.sectors[on].mover != MV_LIFT) on = L.SectorAt(a.x, a.y);
			if (on < 0 || L.world.sectors[on].mover != MV_LIFT) { k.why = "a lift step where no lift is"; break; }
			if (!body.lifts) { k.why = "a lift, and he rides none"; break; }
			const Sector &lift = L.world.sectors[on];
			V3 ride = L.SectorAt(a.x, a.y) == on ? a : s.at;
			double ends[2] = { std::min(lift.openZ, lift.restZ), std::max(lift.openZ, lift.restZ) };
			bool up = s.at.z > a.z;
			k = Walk(a, { ride.x, ride.y, a.z }, body, keep, MOVERS_FREE);
			if (!k.ok) break;
			// The ride: at every height the box must be clear of what is round the lift.
			for (double z = ends[0]; k.ok; z = std::min(z + 8, ends[1]))
			{
				Fit f = BoxAt(ride.x, ride.y, up ? ends[1] : z, body.radius, body.height, keep, MOVERS_FREE);
				if (!f.ok) { k.ok = false; k.why = "no room on the lift"; }
				if (z >= ends[1]) break;
			}
			if (!k.ok) break;
			k = WalkTo({ ride.x, ride.y, ends[up] }, s.at, body, keep, MOVERS_FREE);
			break;
		}
		case LK_TELE:
		{
			k.at = a;
			if (s.line < 0 || s.line >= (int)L.world.lines.size() || !(L.world.lines[s.line].flags & LF_TELE)) { k.why = "a teleport step without its line"; break; }
			const Line &l = L.world.lines[s.line];
			double dx = l.x2 - l.x1, dy = l.y2 - l.y1, len = std::max(1e-9, dx * dx + dy * dy);
			double t = std::clamp(((a.x - l.x1) * dx + (a.y - l.y1) * dy) / len, 0., 1.);
			if (std::hypot(l.x1 + t * dx - a.x, l.y1 + t * dy - a.y) > 80) { k.why = "too far from the teleporter's line"; break; }
			if (!body.teleports) { k.why = "a teleporter, and he uses none"; break; }
			// He comes out where it puts him and walks to the step's own place from there.
			k = WalkTo(l.teleTo, s.at, body, keep, MOVERS_FREE);
			break;
		}
		default: k.why = "a step of no kind"; k.at = a; break;
		}
		for (int d : k.doors)
		{
			w.doors.push_back(d);
			const Sector &door = L.world.sectors[d];
			bool shut = door.ceil.Z(s.at.x, s.at.y) - door.floor.Z(s.at.x, s.at.y) < body.height;
			if (shut && door.lock && !body.keysAll && !(door.lock <= 32 && (body.keys >> (door.lock - 1) & 1))) { w.at = k.at; return fail("a locked door, and he has not the key"); }
		}
		w.fell = std::max(w.fell, k.fell); w.rose = std::max(w.rose, k.rose);
		w.at = k.at;
		if (!k.ok) return fail(k.why);
	}
	w.ok = true;
	return w;
}
