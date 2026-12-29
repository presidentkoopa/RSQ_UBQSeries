// [TACMAP] Levels drawn in code. See synth.h

#include "synth.h"

using namespace Tac;

Sector &Tiles::Add(char c, double floor, double ceil)
{
	Def d; d.c = c; d.sec.floor = FlatPlane(floor); d.sec.ceil = FlatPlane(ceil);
	defs.push_back(d);
	return defs.back().sec;
}

int Tiles::Num(char c) const
{
	for (size_t i = 0; i < defs.size(); i++) if (defs[i].c == c) return (int)i;
	return NONE;
}

void Tiles::Make(Level &L, const char *name) const
{
	L.name = name; L.format = "drawn";
	for (auto &d : defs) L.world.sectors.push_back(d.sec);
	int h = (int)rows.size(), w = 0;
	for (auto &r : rows) w = r.size() > (size_t)w ? (int)r.size() : w;
	auto at = [&](int c, int r) { return r < 0 || r >= h || c < 0 || c >= (int)rows[r].size() ? NONE : Num(rows[r][c]); };
	auto line = [&](double x1, double y1, double x2, double y2, int right, int left)
	{
		Line l;
		if (right == NONE) { l.x1 = x2; l.y1 = y2; l.x2 = x1; l.y2 = y1; l.front = left; }
		else { l.x1 = x1; l.y1 = y1; l.x2 = x2; l.y2 = y2; l.front = right; l.back = left; }
		L.world.lines.push_back(l);
	};
	// Runs of the same two neighbours become one line, as a mapper would draw it.
	for (int r = 0; r <= h; r++) for (int c = 0; c < w;)
	{
		int above = at(c, r - 1), below = at(c, r), e = c + 1;
		while (e < w && at(e, r - 1) == above && at(e, r) == below) e++;
		if (above != below) line(ox + c * size, oy + (h - r) * size, ox + e * size, oy + (h - r) * size, below, above);
		c = e;
	}
	for (int c = 0; c <= w; c++) for (int r = 0; r < h;)
	{
		int left = at(c - 1, r), right = at(c, r), e = r + 1;
		while (e < h && at(c - 1, e) == left && at(c, e) == right) e++;
		if (left != right) line(ox + c * size, oy + (h - e) * size, ox + c * size, oy + (h - r) * size, right, left);
		r = e;
	}
	L.Finish();
}
