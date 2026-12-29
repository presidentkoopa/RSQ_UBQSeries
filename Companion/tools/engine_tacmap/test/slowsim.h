#pragma once
//==========================================================================
//
// [TACMAP] A body that walks by the Doom rules, one unit at a time, and a ray that asks every line there is.
//
// Written on purpose without looking at how the core does it: slow and plain, so that the two can be held against each
// other. If they differ, one of them is wrong.
//
//==========================================================================

#include "wadload.h"

// LIFTS_BOTH: a lift is where he needs it. Which of its two heights that is can be read three ways when they are near each other,
// so WalkTo tries all three: the upper one if he can step up to it, the one nearer to where he is, the one nearer to where he goes.
enum : unsigned { NOW = 0, DOORS_OPEN = 1, LIFTS_BOTH = 2, MOVERS_FREE = 3, LIFT_NEARER = 4, LIFT_GOAL = 8 };

struct Fit
{
	bool ok = false;
	double floor = 0, ceil = 0;
	int sector = Tac::NONE;
	const char *why = "";
	bool nearProp = false, onSlope = false, onLift = false;		// where the contract leaves room for another answer
	int lifts = 0;									// how many
	std::vector<int> doors;							// door sectors under the box
};

struct Walked
{
	bool ok = false;
	const char *why = "";
	Tac::V3 at;										// how far he got
	double fell = 0, rose = 0;						// the most at once
	std::vector<int> doors;
};

struct SlowSim
{
	const Level &L;
	explicit SlowSim(const Level &l) : L(l) {}

	Fit BoxAt(double x, double y, double z, double r, double h, double step, unsigned mode, bool monster = false, double goal = 0) const;
	// `air`: in a jump: he keeps his height and lands at the end.
	Walked Walk(const Tac::V3 &a, const Tac::V3 &b, const Tac::Body &body, double step, unsigned mode, bool air = false) const;
	Walked WalkTo(const Tac::V3 &a, const Tac::V3 &b, const Tac::Body &body, double step, unsigned mode, bool air = false) const;	// ...and arrives at b's height
	bool Ray(const Tac::V3 &a, const Tac::V3 &b, bool shot) const;
	// Is the answer a matter of a hair? A ray along an edge may fairly go either way.
	bool RayMayBe(const Tac::V3 &a, const Tac::V3 &b, bool shot, bool answer) const;
	// The whole of a way, step by step, doors opened and lifts ridden.
	Walked Follow(const Tac::V3 &from, const Tac::Way &way, const Tac::Body &body) const;
	Tac::Plane FloorOf(int sector, double x, double y, double z, double step, unsigned mode, double goal) const;
};
