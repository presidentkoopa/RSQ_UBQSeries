// [TACMAP] Doom maps for the tests, without the engine. See wadload.h

#include "wadload.h"
#include <algorithm>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <map>

using namespace Tac;

//==========================================================================
//
// The file
//
//==========================================================================

static int I16(const uint8_t *p) { return (int16_t)(p[0] | (p[1] << 8)); }
static int U16(const uint8_t *p) { return p[0] | (p[1] << 8); }
static uint32_t U32(const uint8_t *p) { return p[0] | (p[1] << 8) | (p[2] << 16) | ((uint32_t)p[3] << 24); }

static std::string Name8(const uint8_t *p)
{
	std::string s;
	for (int i = 0; i < 8 && p[i]; i++) s += (char)toupper(p[i]);
	return s;
}

bool WadFile::Open(const char *path, std::string &err)
{
	FILE *f = nullptr;
#ifdef _MSC_VER
	fopen_s(&f, path, "rb");
#else
	f = fopen(path, "rb");
#endif
	if (!f) { err = std::string("cannot open ") + path; return false; }
	fseek(f, 0, SEEK_END);
	long n = ftell(f);
	fseek(f, 0, SEEK_SET);
	data.resize(n > 0 ? n : 0);
	size_t got = data.empty() ? 0 : fread(data.data(), 1, data.size(), f);
	fclose(f);
	if (got != data.size() || got < 12 || (memcmp(data.data(), "IWAD", 4) && memcmp(data.data(), "PWAD", 4))) { err = "not a WAD (a pk3 has to be unpacked first)"; return false; }
	size_t count = U32(&data[4]), dir = U32(&data[8]);
	if (dir > got || count > (got - dir) / 16) { err = "the WAD's directory is broken"; return false; }
	for (size_t i = 0; i < count; i++)
	{
		const uint8_t *p = &data[dir + i * 16];
		Lump l; l.pos = U32(p); l.size = U32(p + 4); l.name = Name8(p + 8);
		if (l.pos > got || l.size > got - l.pos) l.pos = l.size = 0;
		lumps.push_back(l);
	}
	for (size_t i = 0; i + 1 < lumps.size(); i++)
		if (lumps[i + 1].name == "THINGS" || lumps[i + 1].name == "TEXTMAP") maps.push_back((int)i);
	return true;
}

int WadFile::FindMap(const std::string &name) const
{
	std::string n = name;
	for (auto &c : n) c = (char)toupper(c);
	for (size_t i = maps.size(); i-- > 0;) if (lumps[maps[i]].name == n) return maps[i];	// the last of a name counts, as in the engine
	return -1;
}

//==========================================================================
//
// Edges, bounds, buckets, and which sector a point is in
//
//==========================================================================

// Does the line touch the box, its edge included? (May say yes a hair too often; it only fills buckets.)
static bool NearBox(const Line &l, double x1, double y1, double x2, double y2)
{
	if (std::max(l.x1, l.x2) < x1 || std::min(l.x1, l.x2) > x2 || std::max(l.y1, l.y2) < y1 || std::min(l.y1, l.y2) > y2) return false;
	double dx = l.x2 - l.x1, dy = l.y2 - l.y1;
	auto side = [&](double x, double y) { return dx * (y - l.y1) - dy * (x - l.x1); };
	double a = side(x1, y1), b = side(x2, y1), c = side(x1, y2), d = side(x2, y2);
	return !((a > 0 && b > 0 && c > 0 && d > 0) || (a < 0 && b < 0 && c < 0 && d < 0));
}

void Level::Finish()
{
	int ns = (int)world.sectors.size();
	secLines.assign(ns, {});
	special.resize(world.lines.size());
	tag.resize(world.lines.size());
	bool any = false;
	for (size_t i = 0; i < world.lines.size(); i++)
	{
		Line &l = world.lines[i];
		if (l.front < 0 || l.front >= ns) l.front = NONE;
		if (l.back < 0 || l.back >= ns) l.back = NONE;
		if (l.front >= 0) secLines[l.front].push_back((int)i);
		if (l.back >= 0 && l.back != l.front) secLines[l.back].push_back((int)i);
		if (l.front < 0 || l.back < 0) l.flags |= LF_SOLID;
		double ax = std::min(l.x1, l.x2), bx = std::max(l.x1, l.x2), ay = std::min(l.y1, l.y2), by = std::max(l.y1, l.y2);
		if (!any) { world.minx = ax; world.maxx = bx; world.miny = ay; world.maxy = by; any = true; }
		world.minx = std::min(world.minx, ax); world.maxx = std::max(world.maxx, bx);
		world.miny = std::min(world.miny, ay); world.maxy = std::max(world.maxy, by);
	}
	bw = any ? (int)((world.maxx - world.minx) / BUCKET) + 1 : 0;
	bh = any ? (int)((world.maxy - world.miny) / BUCKET) + 1 : 0;
	bfirst.assign((size_t)bw * bh + 1, 0);
	blines.clear();
	for (int pass = 0; pass < 2; pass++)
	{
		std::vector<int> at(bfirst.begin(), bfirst.end());
		for (size_t i = 0; i < world.lines.size(); i++)
		{
			const Line &l = world.lines[i];
			int ax = Clampi((std::min(l.x1, l.x2) - world.minx) / BUCKET, bw), bx = Clampi((std::max(l.x1, l.x2) - world.minx) / BUCKET, bw);
			int ay = Clampi((std::min(l.y1, l.y2) - world.miny) / BUCKET, bh), by = Clampi((std::max(l.y1, l.y2) - world.miny) / BUCKET, bh);
			for (int y = ay; y <= by; y++) for (int x = ax; x <= bx; x++)
			{
				double cx = world.minx + x * BUCKET, cy = world.miny + y * BUCKET;
				if (!NearBox(l, cx - 0.01, cy - 0.01, cx + BUCKET + 0.01, cy + BUCKET + 0.01)) continue;
				if (pass) blines[at[y * bw + x]++] = (int)i;
				else bfirst[y * bw + x + 1]++;
			}
		}
		if (!pass)
		{
			for (size_t i = 1; i < bfirst.size(); i++) bfirst[i] += bfirst[i - 1];
			blines.assign(bfirst.back(), 0);
		}
	}
	world.self = this;
	world.sectorAt = [](const void *self, double x, double y) { return static_cast<const Level *>(self)->SectorAt(x, y); };
}

// A line cast sideways to the nearest line. The ray runs a hair above y (a line counts from its lower end up to but without its
// upper one), so a corner is crossed once and never falls between two lines; two lines from one corner are told apart by slope.
int Level::Cast(double x, double y, bool left) const
{
	if (!(x >= world.minx && x <= world.maxx && y >= world.miny && y <= world.maxy) || bw <= 0) return NONE;	// NaN too
	int row = Clampi((y - world.miny) / BUCKET, bh), col = Clampi((x - world.minx) / BUCKET, bw);
	int dir = left ? -1 : 1, best = NONE;
	double bestAt = 0, bestSlope = 0;
	for (int c = col; c >= 0 && c < bw; c += dir)
	{
		for (int i = bfirst[row * bw + c]; i < bfirst[row * bw + c + 1]; i++)
		{
			const Line &l = world.lines[blines[i]];
			if ((l.y1 <= y) == (l.y2 <= y)) continue;
			double slope = (l.x2 - l.x1) / (l.y2 - l.y1);
			double at = ((l.y1 == y ? l.x1 : l.y2 == y ? l.x2 : l.x1 + (y - l.y1) * slope) - x) * dir;	// at a corner: exactly the corner
			double s = slope * dir;
			if (at < 0 || (at == 0 && s < 0) || (at == 0 && s == 0 && left)) continue;
			if (best == NONE || at < bestAt || (at == bestAt && s < bestSlope)) { best = blines[i]; bestAt = at; bestSlope = s; }
		}
		// Nothing in a square further on can be nearer than its near edge.
		double edge = left ? x - (world.minx + c * BUCKET) : world.minx + (c + 1) * BUCKET - x;
		if (best != NONE && bestAt < edge) break;
	}
	if (best == NONE) return NONE;
	const Line &l = world.lines[best];
	bool up = l.y2 > l.y1;			// its front is to the right of where it points: up, that is east
	return up != left ? l.back : l.front;
}

double Level::NextCeil(int s) const
{
	double z = 1e9;
	for (int i : secLines[s])
	{
		const Line &l = world.lines[i];
		int o = l.front == s ? l.back : l.front;
		if (o >= 0 && o != s) z = std::min(z, std::min(world.sectors[o].ceil.Z(l.x1, l.y1), world.sectors[o].ceil.Z(l.x2, l.y2)));
	}
	return z;
}

double Level::NextFloor(int s) const
{
	double z = 1e9;
	for (int i : secLines[s])
	{
		const Line &l = world.lines[i];
		z = std::min(z, std::min(world.sectors[s].floor.Z(l.x1, l.y1), world.sectors[s].floor.Z(l.x2, l.y2)));
		int o = l.front == s ? l.back : l.front;
		if (o >= 0 && o != s) z = std::min(z, std::min(world.sectors[o].floor.Z(l.x1, l.y1), world.sectors[o].floor.Z(l.x2, l.y2)));
	}
	return z;
}

bool Level::SetDoor(int s, int line, int lock, bool once)
{
	if (s < 0 || s >= (int)world.sectors.size()) return false;
	Sector &sec = world.sectors[s];
	double top = NextCeil(s) - 4;
	if (sec.mover != MV_NONE || top > 1e8 || !IsFlat(sec.ceil) || top <= sec.ceil.Z(0, 0) + 1) return false;	// it has one, stands alone, or is open
	sec.mover = MV_DOOR; sec.moverLine = line; sec.lock = lock; sec.once = once; sec.openZ = top;
	return true;
}

bool Level::SetLift(int s, int line, bool once)
{
	if (s < 0 || s >= (int)world.sectors.size()) return false;
	Sector &sec = world.sectors[s];
	double low = NextFloor(s);
	if (sec.mover != MV_NONE || !IsFlat(sec.floor) || low > 1e8 || low >= sec.floor.Z(0, 0) - 1) return false;
	sec.mover = MV_LIFT; sec.moverLine = line; sec.once = once; sec.openZ = low; sec.restZ = sec.floor.Z(0, 0);
	return true;
}

//==========================================================================
//
// What a thing or a line number means
//
//==========================================================================

struct PropType { int type, r, h; bool hangs; };
static const PropType PROPS[] =
{
	{ 25, 16, 64, false }, { 26, 16, 64, false }, { 27, 16, 56, false }, { 28, 16, 64, false }, { 29, 16, 42, false },
	{ 30, 16, 52, false }, { 31, 16, 40, false }, { 32, 16, 52, false }, { 33, 16, 40, false }, { 35, 16, 60, false },
	{ 36, 16, 40, false }, { 37, 16, 40, false }, { 41, 16, 54, false }, { 42, 16, 26, false }, { 43, 16, 56, false },
	{ 44, 16, 68, false }, { 45, 16, 68, false }, { 46, 16, 68, false }, { 47, 16, 40, false }, { 48, 16, 128, false },
	{ 49, 16, 68, true }, { 50, 16, 84, true }, { 51, 16, 84, true }, { 52, 16, 68, true }, { 53, 16, 52, true },
	{ 54, 32, 108, false }, { 55, 16, 37, false }, { 56, 16, 37, false }, { 57, 16, 37, false }, { 70, 16, 32, false },
	{ 73, 16, 88, true }, { 74, 16, 88, true }, { 75, 16, 64, true }, { 76, 16, 64, true }, { 77, 16, 64, true }, { 78, 16, 64, true },
	{ 85, 16, 80, false }, { 86, 16, 60, false }, { 2028, 16, 48, false }, { 2035, 10, 42, false },
};

enum EWork { W_NONE, W_DOOR, W_LIFT, W_TELE, W_EXIT, W_FLOOR };
struct Work { EWork what = W_NONE; bool here = false; int lock = 0; bool once = false; };	// here: it works the sector behind the line itself

static bool In(int v, std::initializer_list<int> list) { for (int i : list) if (i == v) return true; return false; }

// Locks: 1 red, 2 blue, 3 yellow, card or skull. (The engine numbers "either of them" 129 to 131; see the README.)
static Work DoomLine(int s)
{
	Work w;
	auto door = [&](bool here, bool once, int lock = 0) { w.what = W_DOOR; w.here = here; w.once = once; w.lock = lock; };
	if (In(s, { 11, 51, 52, 124, 197, 198 })) w.what = W_EXIT;
	else if (In(s, { 39, 97 })) w.what = W_TELE;
	else if (In(s, { 1, 117 })) door(true, false);
	else if (In(s, { 31, 118 })) door(true, true);
	else if (s == 26 || s == 32) door(true, s == 32, 2);
	else if (s == 27 || s == 34) door(true, s == 34, 3);
	else if (s == 28 || s == 33) door(true, s == 33, 1);
	else if (In(s, { 2, 4, 29, 103, 108, 109, 111, 112 })) door(false, true);
	else if (In(s, { 46, 61, 63, 86, 90, 105, 106, 114, 115 })) door(false, false);
	else if (s == 99 || s == 133) door(false, s == 133, 2);
	else if (s == 134 || s == 135) door(false, s == 135, 1);
	else if (s == 136 || s == 137) door(false, s == 137, 3);
	else if (In(s, { 10, 21, 121, 122, 53 })) { w.what = W_LIFT; w.once = s != 53; }
	else if (In(s, { 62, 88, 120, 123, 87 })) w.what = W_LIFT;
	else if (In(s, { 5, 7, 8, 9, 14, 15, 18, 19, 20, 22, 23, 24, 30, 36, 37, 38, 45, 47, 55, 56, 58, 59, 60, 64, 65, 66, 67, 68, 69, 70, 71,
		82, 83, 84, 91, 92, 93, 94, 95, 96, 98, 100, 101, 102, 119, 127, 128, 129, 130, 131, 132, 140 })) w.what = W_FLOOR;
	else if (s >= 0x3800 && s < 0x4000)		// Boom: a door, with a lock below 0x3c00
	{
		static const int keys[8] = { 0, 1, 2, 3, 1, 2, 3, 0 };
		bool locked = s < 0x3c00;
		if (locked || ((s >> 5) & 3) < 2) door((s & 7) >= 6, !(s & 1), locked ? keys[(s >> 6) & 7] : 0);
	}
	else if (s >= 0x3400 && s < 0x3800) { w.what = W_LIFT; w.here = (s & 7) >= 6; w.once = !(s & 1); }
	else if (s >= 0x6000 && s < 0x8000) w.what = W_FLOOR;
	return w;
}

static Work ZLine(int s, const int *args, bool repeat)
{
	Work w;
	w.once = !repeat;
	w.here = args[0] == 0;
	if (s == 243 || s == 244 || s == 74 || s == 75) w.what = W_EXIT;
	else if (s == 70 || s == 71) w.what = W_TELE;
	else if (s == 11 || s == 12) w.what = W_DOOR;
	else if (s == 13) { w.what = W_DOOR; w.lock = args[3] > 128 ? args[3] - 128 : args[3]; if (w.lock > 3 && w.lock <= 6) w.lock -= 3; }
	else if (s == 202) { w.what = (args[2] & 127) < 2 ? W_DOOR : W_NONE; w.lock = args[4] > 128 ? args[4] - 128 : args[4]; }
	else if (In(s, { 60, 62, 63, 64, 203, 206 })) w.what = W_LIFT;
	else if ((s >= 20 && s <= 36) || (s >= 200 && s <= 205) || In(s, { 46, 47, 66, 67, 68, 138, 217, 235, 238, 239, 240, 241, 242, 250 })) w.what = W_FLOOR;
	return w;
}

static bool Harms(int special, bool zdoom)
{
	int s = special;
	if (!zdoom)
	{
		if (s & 0x60) return true;		// Boom's bits
		s &= 31;
		return In(s, { 4, 5, 7, 11, 16 });
	}
	s &= 0xff;
	return In(s, { 68, 69, 71, 75, 80, 105, 115, 116, 196 });
}

//==========================================================================
//
// The map
//
//==========================================================================

struct RawLine { int special = 0, tag = 0, args[5] = {}; bool repeat = false; };

// UDMF: `name = value;` and `block { ... }`. All values are kept as text.
struct Block { std::string kind; std::map<std::string, std::string> v; };
static std::vector<Block> ParseText(const char *p, const char *end)
{
	std::vector<Block> out;
	std::string word, key;
	bool in = false, value = false;
	auto flush = [&]() { if (value && in && !out.empty()) out.back().v[key] = word; word.clear(); value = false; };
	while (p < end)
	{
		if (*p == '/' && p + 1 < end && p[1] == '/') { while (p < end && *p != '\n') p++; continue; }
		if (*p == '/' && p + 1 < end && p[1] == '*') { p += 2; while (p + 1 < end && !(p[0] == '*' && p[1] == '/')) p++; p = std::min(p + 2, end); continue; }
		if (*p == '"')
		{
			for (p++; p < end && *p != '"'; p++) { if (*p == '\\' && p + 1 < end) p++; word += *p; }
			if (p < end) p++;
			continue;
		}
		char c = *p++;
		if (c == '{') { out.push_back({ word, {} }); word.clear(); in = true; }
		else if (c == '}') { in = false; word.clear(); value = false; }
		else if (c == '=') { key = word; word.clear(); value = true; }
		else if (c == ';') flush();
		else if ((unsigned char)c > ' ') word += (char)tolower(c);
	}
	return out;
}
static double Num(const Block &b, const char *k, double d = 0) { auto i = b.v.find(k); return i == b.v.end() ? d : atof(i->second.c_str()); }
static int Int(const Block &b, const char *k, int d = 0) { return (int)Num(b, k, d); }
static bool Yes(const Block &b, const char *k) { auto i = b.v.find(k); return i != b.v.end() && i->second == "true"; }
static bool Sky(std::string s) { for (auto &c : s) c = (char)toupper(c); return s == "F_SKY1" || s == "F_SKY"; }

bool LoadLevel(const WadFile &wad, int at, Level &L, bool farMovers, std::string &err)
{
	if (at < 0 || at >= (int)wad.lumps.size()) { err = "no such map"; return false; }
	L.name = wad.lumps[at].name;
	World &w = L.world;
	std::vector<RawLine> raw;
	std::vector<int> tags;
	bool doomLines = false;
	bool text = at + 1 < (int)wad.lumps.size() && wad.lumps[at + 1].name == "TEXTMAP";

	if (text)
	{
		L.format = "UDMF";
		const Lump &t = wad.lumps[at + 1];
		const char *p = (const char *)wad.data.data() + t.pos;
		std::vector<Block> blocks = ParseText(p, p + t.size);
		std::vector<V2> verts; std::vector<int> sides;
		for (auto &b : blocks)
		{
			if (b.kind == "vertex") verts.push_back({ Num(b, "x"), Num(b, "y") });
			else if (b.kind == "sidedef") sides.push_back(Int(b, "sector", NONE));
		}
		auto side = [&](int s) { return s >= 0 && s < (int)sides.size() ? sides[s] : NONE; };
		for (auto &b : blocks)
		{
			if (b.kind == "linedef")
			{
				int v1 = Int(b, "v1", -1), v2 = Int(b, "v2", -1);
				Line l; RawLine r;
				if (v1 >= 0 && v2 >= 0 && v1 < (int)verts.size() && v2 < (int)verts.size()) { l.x1 = verts[v1].x; l.y1 = verts[v1].y; l.x2 = verts[v2].x; l.y2 = verts[v2].y; }
				else L.notes.push_back("a line without its corners");
				l.front = side(Int(b, "sidefront", NONE)); l.back = side(Int(b, "sideback", NONE));
				if (Yes(b, "blocking") || Yes(b, "blockplayers") || Yes(b, "blockeverything")) l.flags |= LF_BLOCKBODY;
				if (Yes(b, "blockmonsters")) l.flags |= LF_MONSTERS;
				if (Yes(b, "blocksight") || Yes(b, "blockeverything")) l.flags |= LF_BLOCKSIGHT;
				if (Yes(b, "blockhitscan") || Yes(b, "blockeverything")) l.flags |= LF_BLOCKSHOT;
				r.special = Int(b, "special"); r.tag = Int(b, "id"); r.repeat = Yes(b, "repeatspecial");
				for (int i = 0; i < 5; i++) r.args[i] = Int(b, ("arg" + std::to_string(i)).c_str());
				w.lines.push_back(l); raw.push_back(r);
			}
			else if (b.kind == "sector")
			{
				Sector s;
				s.floor = FlatPlane(Num(b, "heightfloor")); s.ceil = FlatPlane(Num(b, "heightceiling"));
				if (Num(b, "floorplane_c") != 0) s.floor = { Num(b, "floorplane_a"), Num(b, "floorplane_b"), Num(b, "floorplane_c"), Num(b, "floorplane_d") };
				if (Num(b, "ceilingplane_c") != 0) s.ceil = { Num(b, "ceilingplane_a"), Num(b, "ceilingplane_b"), Num(b, "ceilingplane_c"), Num(b, "ceilingplane_d") };
				auto tex = b.v.find("textureceiling");
				s.sky = tex != b.v.end() && Sky(tex->second);
				s.hurts = Harms(Int(b, "special"), true) || Int(b, "damageamount") > 0;
				w.sectors.push_back(s); tags.push_back(Int(b, "id"));
			}
			else if (b.kind == "thing")
			{
				Thing t;
				t.x = Num(b, "x"); t.y = Num(b, "y"); t.z = Num(b, "height"); t.type = Int(b, "type");
				t.here = (Yes(b, "skill3") || !b.v.count("skill3")) && (Yes(b, "single") || !b.v.count("single"));
				L.things.push_back(t);
			}
		}
		// The old name spaces keep Doom's own line numbers.
		std::string head(p, std::min<size_t>(t.size, 400));
		for (auto &c : head) c = (char)tolower(c);
		doomLines = head.find("\"doom\"") != std::string::npos;
		if (doomLines) for (size_t i = 0; i < raw.size(); i++) if (raw[i].args[0]) raw[i].tag = raw[i].args[0];
	}
	else
	{
		int lump[5] = { -1, -1, -1, -1, -1 };	// things, lines, sides, vertexes, sectors
		static const char *names[5] = { "THINGS", "LINEDEFS", "SIDEDEFS", "VERTEXES", "SECTORS" };
		bool hexen = false;
		for (int i = at + 1; i < (int)wad.lumps.size() && i <= at + 11; i++)
		{
			for (int k = 0; k < 5; k++) if (lump[k] < 0 && wad.lumps[i].name == names[k]) lump[k] = i;
			if (wad.lumps[i].name == "BEHAVIOR") hexen = true;
			if (i > at + 1 && wad.lumps[i].name == "THINGS") break;
		}
		for (int k = 0; k < 5; k++) if (lump[k] < 0) { err = std::string("no ") + names[k]; return false; }
		auto bytes = [&](int k) { return wad.data.data() + wad.lumps[lump[k]].pos; };
		auto count = [&](int k, int each) { return (int)(wad.lumps[lump[k]].size / each); };
		L.format = hexen ? "Hexen" : "Doom";
		doomLines = !hexen;

		int nv = count(3, 4), nd = count(2, 30), ns = count(4, 26);
		for (int i = 0; i < ns; i++)
		{
			const uint8_t *p = bytes(4) + i * 26;
			Sector s;
			s.floor = FlatPlane(I16(p)); s.ceil = FlatPlane(I16(p + 2));
			s.sky = Sky(Name8(p + 12));
			s.hurts = Harms(U16(p + 22), hexen);
			w.sectors.push_back(s); tags.push_back(U16(p + 24));
		}
		int ls = hexen ? 16 : 14;
		for (int i = 0; i < count(1, ls); i++)
		{
			const uint8_t *p = bytes(1) + i * ls;
			Line l; RawLine r;
			int v1 = U16(p), v2 = U16(p + 2), fl = U16(p + 4);
			if (v1 < nv && v2 < nv)
			{
				const uint8_t *a = bytes(3) + v1 * 4, *b = bytes(3) + v2 * 4;
				l.x1 = I16(a); l.y1 = I16(a + 2); l.x2 = I16(b); l.y2 = I16(b + 2);
			}
			else L.notes.push_back("line " + std::to_string(i) + " has no such corner");
			int s1, s2;
			if (hexen)
			{
				r.special = p[6];
				for (int k = 0; k < 5; k++) r.args[k] = p[7 + k];
				r.repeat = (fl & 0x200) != 0;
				s1 = U16(p + 12); s2 = U16(p + 14);
			}
			else { r.special = U16(p + 6); r.tag = U16(p + 8); s1 = U16(p + 10); s2 = U16(p + 12); }
			auto side = [&](int s) { return s < nd ? U16(bytes(2) + s * 30 + 28) : NONE; };
			l.front = side(s1); l.back = side(s2);
			if (fl & 1) l.flags |= LF_BLOCKBODY;
			if (fl & 2) l.flags |= LF_MONSTERS;
			w.lines.push_back(l); raw.push_back(r);
		}
		int ts = hexen ? 20 : 10;
		for (int i = 0; i < count(0, ts); i++)
		{
			const uint8_t *p = bytes(0) + i * ts;
			Thing t;
			if (hexen) { t.x = I16(p + 2); t.y = I16(p + 4); t.z = I16(p + 6); t.type = U16(p + 10); int f = U16(p + 12); t.here = (f & 2) && (f & 0x100); }
			else { t.x = I16(p); t.y = I16(p + 2); t.type = U16(p + 6); int f = U16(p + 8); t.here = (f & 2) && !(f & 16); }
			L.things.push_back(t);
		}
	}
	if (w.lines.empty() || w.sectors.empty()) { err = "no lines or no sectors"; return false; }

	for (size_t i = 0; i < raw.size(); i++) { L.special.push_back(raw[i].special); L.tag.push_back(doomLines ? raw[i].tag : raw[i].args[0]); }
	L.Finish();

	std::map<int, std::vector<int>> tagged;		// in order, for the same answer every time
	for (size_t i = 0; i < tags.size(); i++) if (tags[i]) tagged[tags[i]].push_back((int)i);

	auto isNear = [&](int line, int s)
	{
		const Line &l = w.lines[line];
		double x = (l.x1 + l.x2) / 2, y = (l.y1 + l.y2) / 2;
		for (int i : L.secLines[s])
		{
			const Line &o = w.lines[i];
			double dx = o.x2 - o.x1, dy = o.y2 - o.y1, len = dx * dx + dy * dy;
			double t = len > 0 ? std::clamp(((x - o.x1) * dx + (y - o.y1) * dy) / len, 0., 1.) : 0;
			if (std::hypot(o.x1 + t * dx - x, o.y1 + t * dy - y) <= 256) return true;
		}
		return false;
	};

	// 3D floors first: a door's or a lift's neighbours do not depend on them, a teleporter's landing does not either.
	if (!doomLines) for (size_t i = 0; i < raw.size(); i++) if (raw[i].special == 160 && w.lines[i].front >= 0)
	{
		if ((raw[i].args[1] & 3) != 1) continue;		// water and the like: not solid
		const Sector &model = w.sectors[w.lines[i].front];
		Slab slab; slab.bottom = model.floor; slab.top = model.ceil; slab.seethrough = raw[i].args[3] < 255;
		auto t = tagged.find(raw[i].args[0]);
		if (t != tagged.end()) for (int s : t->second) if (s != w.lines[i].front) w.sectors[s].slabs.push_back(slab);
	}
	for (auto &s : w.sectors) std::stable_sort(s.slabs.begin(), s.slabs.end(), [](const Slab &a, const Slab &b) { return a.bottom.Z(0, 0) < b.bottom.Z(0, 0); });

	// Twice: a door works better by the line on it than by a switch, so those are given out first.
	for (int pass = 0; pass < 2; pass++) for (size_t i = 0; i < raw.size(); i++)
	{
		Work k = doomLines ? DoomLine(raw[i].special) : ZLine(raw[i].special, raw[i].args, raw[i].repeat);
		if (k.what == W_NONE || k.here != (pass == 0)) continue;
		if (k.what == W_EXIT) { L.exits.push_back((int)i); continue; }
		if (k.what == W_FLOOR) { L.floorSpecials++; continue; }
		if (k.what == W_TELE)
		{
			int id = doomLines ? raw[i].tag : raw[i].args[1];
			for (auto &t : L.things) if (t.type == 14)
			{
				int s = L.SectorAt(t.x, t.y);
				if (s < 0 || (id && tags[s] != id)) continue;
				w.lines[i].flags |= LF_TELE;
				w.lines[i].teleTo = { t.x, t.y, w.sectors[s].floor.Z(t.x, t.y) };
				L.teleLines.push_back((int)i);
				break;
			}
			continue;
		}
		std::vector<int> targets;
		if (k.here) { if (w.lines[i].back >= 0) targets.push_back(w.lines[i].back); }
		else { auto t = tagged.find(doomLines ? raw[i].tag : raw[i].args[0]); if (t != tagged.end()) targets = t->second; }
		for (int s : targets)
		{
			if (!k.here && !isNear((int)i, s) && w.sectors[s].mover == MV_NONE)
			{
				L.farMovers++;
				if (!farMovers) continue;
			}
			if (k.what == W_DOOR) L.SetDoor(s, (int)i, k.lock, k.once);
			else L.SetLift(s, (int)i, k.once);
		}
	}
	std::sort(L.exits.begin(), L.exits.end());

	for (auto &t : L.things)
	{
		int s = L.SectorAt(t.x, t.y);
		if (s < 0) continue;
		double lo = w.sectors[s].floor.Z(t.x, t.y), hi = w.sectors[s].ceil.Z(t.x, t.y);
		if (t.type == 1) { L.hasStart = true; L.start = { t.x, t.y, lo }; }	// the last one is the player, those before it are voodoo dolls
		if (!t.here) continue;
		for (auto &p : PROPS) if (p.type == t.type) w.props.push_back({ t.x, t.y, p.hangs ? hi - p.h : lo + t.z, (double)p.r, (double)p.h });
	}
	return true;
}
