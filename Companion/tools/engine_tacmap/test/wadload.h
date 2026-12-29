#pragma once
//==========================================================================
//
// [TACMAP] Doom maps for the tests, without the engine.
//
// Reads a WAD (Doom and Hexen format maps, and UDMF) or a level drawn in code and makes the Tac::World the engine's bridge
// would make of it. It is a stand-in, not the engine: it knows the vanilla line numbers, the common ZDoom ones and Boom's
// generalised doors and lifts, and no scripts.
//
//==========================================================================

#include "../../src/playsim/p_tacmap.h"
#include <string>
#include <memory>

struct Lump { std::string name; size_t pos = 0, size = 0; };
struct WadFile
{
	std::vector<uint8_t> data;
	std::vector<Lump> lumps;
	std::vector<int> maps;							// lump numbers of the map markers
	bool Open(const char *path, std::string &err);
	int FindMap(const std::string &name) const;		// index in lumps, or -1
};

struct Thing { double x = 0, y = 0, z = 0; int type = 0; bool here = true; };

struct Level
{
	std::string name, format;
	Tac::World world;
	std::vector<Thing> things;
	std::vector<int> special, tag;					// by line, as the map has them (for messages)
	std::vector<std::vector<int>> secLines;			// by sector: the lines at its edge
	std::vector<int> exits;							// lines that end the level
	std::vector<int> teleLines;
	std::vector<std::string> notes;					// what was wrong with it, what was left out
	int floorSpecials = 0;							// lines that raise or lower a floor for good: ground the tests cannot foresee
	int farMovers = 0;								// doors and lifts worked from far away, left out unless asked for
	bool hasStart = false;
	Tac::V3 start;

	// Lines by squares of BUCKET units: what is near a point. Reading only, so any thread may.
	static constexpr double BUCKET = 128;
	int bw = 0, bh = 0;
	std::vector<int> bfirst, blines;

	Level() = default;
	Level(const Level &) = delete; Level &operator=(const Level &) = delete;	// world.self points at it

	void Finish();									// lines and sectors are in: the edges, the bounds, the buckets, SectorAt
	int SectorAt(double x, double y) const { return Cast(x, y, false); }
	int Cast(double x, double y, bool left) const;	// looks to the right for the nearest line, or to the left: a closed map says the same both ways
	template<class F> void LinesNear(double x1, double y1, double x2, double y2, F f) const	// may name a line twice
	{
		if (bw <= 0 || bh <= 0) return;
		int ax = Clampi((x1 - world.minx) / BUCKET, bw), bx = Clampi((x2 - world.minx) / BUCKET, bw);
		int ay = Clampi((y1 - world.miny) / BUCKET, bh), by = Clampi((y2 - world.miny) / BUCKET, bh);
		for (int y = ay; y <= by; y++) for (int x = ax; x <= bx; x++)
			for (int i = bfirst[y * bw + x]; i < bfirst[y * bw + x + 1]; i++) f(blines[i]);
	}
	static int Clampi(double v, int n) { return v < 0 ? 0 : v >= n ? n - 1 : (int)v; }

	double NextCeil(int sector) const;				// lowest ceiling beside it; 1e9 if it stands alone
	double NextFloor(int sector) const;				// lowest floor beside it, or its own
	bool SetDoor(int sector, int line, int lock, bool once);
	bool SetLift(int sector, int line, bool once);
};

// `farMovers`: also doors and lifts whose switch or trigger is far from them. Off, they are walls: nobody who comes to such a
// door can open it. The tests turn it on to learn whether a switch is why an exit cannot be reached.
bool LoadLevel(const WadFile &wad, int mapLump, Level &out, bool farMovers, std::string &err);

inline Tac::Plane FlatPlane(double z) { Tac::Plane p; p.a = p.b = 0; p.c = 1; p.d = -z; return p; }
inline bool IsFlat(const Tac::Plane &p) { return p.a == 0 && p.b == 0; }
