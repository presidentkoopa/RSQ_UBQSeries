#pragma once
// [TACMAP] Levels drawn in code, small enough that the right answers are known by looking at them.

#include "wadload.h"
#include <string>
#include <vector>

// Rows of letters, the first row the northernmost, each letter a square of `size` units and one sector. '#' and ' ': solid rock.
struct Tiles
{
	double size = 64, ox = 0, oy = 0;
	std::vector<std::string> rows;
	struct Def { char c; Tac::Sector sec; };
	std::vector<Def> defs;

	Tac::Sector &Add(char c, double floor, double ceil);
	void Make(Level &out, const char *name) const;
	Tac::V3 Mid(int col, int row, double z = 0) const { return { ox + (col + 0.5) * size, oy + ((double)rows.size() - row - 0.5) * size, z }; }
	int Num(char c) const;			// its sector
};
