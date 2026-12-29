#pragma once
//==========================================================================
//
// [TACMAP] The level, as somebody who has to fight in it knows it.
//
// Where a body can stand and walk, what rooms there are and every way into them, what can be hidden behind, what sees
// what, who threatens which ground and who has claimed which spot. Worked out by the engine for any map, so nobody has
// to place points in it by hand. For monsters, bots and companions of any mod (scripts: zscript/tacmap.zs).
//
// NOTHING IS BUILT UNTIL SOMEBODY ASKS (Want), and a game in which nobody asks is the game it was.
//
// THREE FILES THAT KNOW NO ENGINE, and one that does:
//   p_tacmap.cpp     the floor, the links, areas and gates, keeping them right as the map moves
//   p_tacpath.cpp    ways
//   p_tacspots.cpp   cover, sight, threat, hurt, claims, and finding a spot or a flank
//   p_tacbridge.cpp  the engine's side: the snapshot (TacWorld), the tic, scripts, saving, the overlay
// The first three include this header and the C++ library ONLY, so that tools/tacmap can build them alone and run them
// on real maps without starting a game. They never see a sector_t.
//
// THE SAME ON EVERY MACHINE. Scripts act on the answers, so every machine in a netgame must get the same one on the same
// tic. So: work is measured in PIECES, never in time or in cores; a parallel loop writes only its own elements and what
// joins them is done afterwards, in order (jobsystem.h); no hash order, no pointer order, no randomness, no float sums
// whose order may differ. Costs are whole numbers. Ties are broken by the lower index.
//
//==========================================================================

#include <cstdint>
#include <cstddef>
#include <cmath>
#include <vector>

namespace Tac
{
	// ------------------------------------------------------------------ numbers
	constexpr int CELL = 32;				// map units a cell. Each cell keeps its OWN standing point (Cell::ox, oy), so a gap narrower than two cells is not lost
	constexpr int CHUNK = 16;				// cells a side of a chunk, the piece the floor is built and rebuilt in
	constexpr int NODIR = 255;
	constexpr double STEP = 24.0;			// what everybody can step up
	constexpr double BODY_R = 16.0;			// the smallest body it is made for: a player's
	constexpr double BODY_H = 56.0;
	constexpr double CLIMB = 67.0;			// 1.2 of a player's height: the highest ledge anybody pulls himself up
	constexpr double GAP = 160.0;			// the widest gap anybody jumps
	constexpr double EYE = 41.0;			// a player's eyes and gun over his feet
	constexpr double CROUCH = 24.0;			// ...and when he ducks
	constexpr int NONE = -1;
	constexpr int NOWAY = 0x3fffffff;

	struct V2 { double x = 0, y = 0; };
	struct V3 { double x = 0, y = 0, z = 0; };

	// ------------------------------------------------------------------ the snapshot of the map: the bridge fills it, everybody else reads it
	struct Plane { double a = 0, b = 0, c = 1, d = 0; double Z(double x, double y) const { return -(a * x + b * y + d) / c; } };	// a*x + b*y + c*z + d = 0

	struct Slab { Plane bottom, top; bool seethrough = false; };	// a solid 3D floor

	enum EMover : uint8_t { MV_NONE, MV_DOOR, MV_LIFT };
	struct Sector
	{
		Plane floor, ceil;
		std::vector<Slab> slabs;			// lowest first
		uint8_t mover = MV_NONE;			// it is a door or a lift that works again and again (or a door that is still to be opened once)
		int moverLine = NONE;				// the line that works it
		int lock = 0;						// the key that line asks for, 0 none
		bool once = false;					// that line works a single time
		double openZ = 0;					// a door: its ceiling when open. A lift: its floor when it is down
		double restZ = 0;					// a lift: its floor when it is up (where it rests)
		bool moving = false;				// now
		bool hurts = false;					// the floor harms who stands on it
		bool sky = false;
	};
	enum ELine : uint8_t { LF_SOLID = 1, LF_BLOCKBODY = 2, LF_BLOCKSIGHT = 4, LF_BLOCKSHOT = 8, LF_TELE = 16, LF_MONSTERS = 32 };	// SOLID: one-sided. BLOCKBODY: stops every body. MONSTERS: stops monsters only
	struct Line
	{
		double x1 = 0, y1 = 0, x2 = 0, y2 = 0;
		int front = NONE, back = NONE;		// sectors
		uint8_t flags = 0;
		V3 teleTo;							// LF_TELE: where crossing it from its front puts you
	};
	struct Prop { double x = 0, y = 0, z = 0, r = 0, h = 0; };	// a solid thing that does not walk: a pillar, a lamp, a barrel (not kept as cover)

	struct World
	{
		std::vector<Sector> sectors;
		std::vector<Line> lines;
		std::vector<Prop> props;
		double minx = 0, miny = 0, maxx = 0, maxy = 0;
		// Which sector is this point in, or NONE. May be called on any thread, so it must only read.
		int (*sectorAt)(const void *self, double x, double y) = nullptr;
		const void *self = nullptr;
		int SectorAt(double x, double y) const { return sectorAt(self, x, y); }
	};

	// A loop over [0, count) handed to many cores; null: done in order on this one. The body writes only its own elements.
	typedef void (*RangeBody)(void *ctx, uint32_t begin, uint32_t end);
	typedef void (*ParallelFn)(uint32_t count, uint32_t grain, RangeBody body, void *ctx);

	// ------------------------------------------------------------------ who asks
	struct Body
	{
		double radius = BODY_R, height = BODY_H, step = STEP;
		double climb = 0;					// the highest ledge he gets up (0: none). At most CLIMB
		double jump = 0;					// the widest gap he jumps (0: none). At most GAP
		double drop = 100000;				// the furthest he lets himself fall
		uint32_t keys = 0;					// bit n: he has key n+1. keysAll: he has them all
		bool keysAll = false;
		bool doors = true, lifts = true, teleports = true;
		bool once = true;					// he may work a door that can be worked a single time
		bool monster = false;				// lines that stop monsters stop him
		bool operator==(const Body &) const = default;
	};

	// ------------------------------------------------------------------ the floor
	// A CELL is one place to stand: one square of the grid at one height (a bridge gives a square two of them).
	enum ELink : uint8_t { LK_NONE, LK_WALK, LK_DROP, LK_CLIMB, LK_JUMP, LK_DOOR, LK_LIFT, LK_TELE };
	enum ECell : uint8_t { CF_DOOR = 1, CF_LIFT = 2, CF_HURTS = 4, CF_EDGE = 8, CF_HIGH = 16 };	// EDGE: one of its eight sides cannot be walked. HIGH: this is the lift's upper stand
	struct Cell
	{
		int16_t gx = 0, gy = 0;				// its square
		int8_t ox = 0, oy = 0;				// its standing point, off the middle of the square, in units
		uint8_t room = 0;					// the widest body that fits at that point: its radius in units, 16 to 64
		uint8_t head = 0;					// clear height over it, in 8 unit steps
		uint8_t flags = 0;					// ECell
		float z = 0;						// the floor there
		int sector = NONE;					// under its standing point
		int area = NONE;
		int link[8] = { NONE, NONE, NONE, NONE, NONE, NONE, NONE, NONE };	// the cell a step to E, NE, N, NW, W, SW, S, SE leads to, or NONE
		uint8_t kind[8] = {};				// ELink of each (WALK, DROP, CLIMB, DOOR)
	};
	// A link that is not a step to the next square: a lift's two heights, a teleporter, a gap that can be jumped.
	struct Far1 { int from = NONE, to = NONE; uint8_t kind = LK_NONE; int line = NONE; float width = 0; };

	// ------------------------------------------------------------------ rooms and the ways between them
	// An AREA is a stretch of floor one would call a place: a room, a corridor, a yard, a ledge. A GATE is where two meet.
	struct Area
	{
		V3 mid; int cells = 0; int midCell = NONE;	// midCell: the one of its cells nearest the middle
		double minx = 0, miny = 0, maxx = 0, maxy = 0;
		std::vector<int> gates;				// every way in or out, as indices of gates
	};
	struct Gate
	{
		int a = NONE, b = NONE;				// areas
		V3 at; double yaw = 0;				// its middle, and the way from a into b, degrees
		double width = 0;
		uint8_t kind = LK_WALK;				// the hardest thing on it: a door, a drop, a lift...
		bool aToB = true, bToA = true;		// a drop goes one way only
		int sector = NONE;					// a door's or a lift's
		int cellA = NONE, cellB = NONE;		// a cell of each side
	};

	// ------------------------------------------------------------------ a way
	enum EWay : uint8_t { WAY_NONE, WAY_WORKING, WAY_FOUND, WAY_NOWAY };
	enum EMood : uint32_t
	{
		MOOD_QUICK = 0,
		MOOD_UNSEEN = 1,					// keeps out of the sight of those it is told of (Query::eyes)
		MOOD_SAFE = 2,						// threat and hurt cost him
		MOOD_APART = 4,						// where friends of his are going costs him (claims and ways of his team)
		MOOD_WIDE = 8						// the middle of the floor rather than along the walls
	};
	struct Step { V3 at; uint8_t kind = LK_WALK; int line = NONE; int cell = NONE; };	// kind: how one gets TO it
	struct Query
	{
		V3 from, to;
		Body body;
		uint32_t mood = MOOD_QUICK;
		int team = 0;
		int who = 0;						// a number of the asker's: his own claims do not count against him
		std::vector<V3> eyes;				// those he would rather not be seen by, at most 8: where they stand (feet; every place in this header is)
		std::vector<int> avoid;				// areas he would rather not go through (a flank: the front door's)
		int avoidCost = 1500;				// ...and what each such cell costs more, units
		double near1 = 0;					// it is enough to get this near
	};
	struct Way
	{
		uint8_t state = WAY_NONE;
		std::vector<Step> steps;			// straightened: only where one turns, and both ends of whatever is not a walk
		int cost = 0; double length = 0;
		bool partial = false;				// no way all the way: this leads to the nearest he can get
		int stamp = 0;						// Map::version when it was found
	};

	// ------------------------------------------------------------------ spots
	enum ECover : uint8_t { CV_NONE = 0, CV_LOW = 1, CV_CORNER = 2, CV_FULL = 4 };	// LOW: ducks behind it, shoots over it. CORNER: a step aside and he sees past it. FULL: a wall
	struct Cover { uint8_t low = 0, corner = 0, full = 0; };	// bit k: against somebody in direction k (k * 45 degrees, 0 is east)

	enum ESpot : uint32_t
	{
		SP_COVER = 1,						// must be covered from every one of `foes`
		SP_SEES = 2,						// must see `aim` from there (standing; for a corner, after the step aside)
		SP_HIDDEN = 4,						// must not be seen from any of `foes`, standing
		SP_FREE = 8,						// nobody of his team has claimed it, or anything within `apart` of it
		SP_NOHURT = 16,						// not on a floor that harms
		SP_BEST = 32						// not the first that will do: the one the fewest of `foes` see, and see least of (his sides count too). Looks along three times the rays
	};
	struct SpotQuery
	{
		V3 around;							// he looks about here
		double nearest = 0, furthest = 768;
		Body body; V3 self;					// who he is and where he stands
		uint32_t want = SP_COVER | SP_FREE | SP_NOHURT;
		std::vector<V3> foes;				// at most 8. The worst for him first
		std::vector<double> foeEyes;		// ...how high over its feet each of them looks and shoots from; one not given: EYE
		int bareMost = 0;					// SP_COVER: so many of them may see him there all the same, but never the first. Against a crowd there is hardly ever a spot that hides him from all
		V3 aim; double aimLo = 0, aimHi = 100000;	// how far from `aim` he wants to be
		V3 you; bool hasYou = false; double fromYou = 0;	// a friend whose line of fire (you to aim) he keeps out of, this wide
		double youClear = 0;				// SP_SEES: ...and that friend must not stand this near his own line of fire
		double angleFrom = 0, angleLo = -1, angleHi = 181;	// seen from `aim`, how far round from the direction `angleFrom` (degrees); lo under 0: no matter
		int side = 0;						// -1 or 1: only that side of angleFrom
		double apart = 64; int team = 0, who = 0;
		int notArea = NONE;
	};
	struct Spot { bool ok = false; V3 at; int cell = NONE; uint8_t cover = CV_NONE; double score = 0; V3 peek; uint8_t bare = 0, sides = 0; };	// peek: where he steps to shoot, for a corner. bare: how many of the foes see him there all the same; sides: how many of the first two see an edge of him (SP_BEST)

	struct Claim { int team = 0, who = 0; int cell = NONE; int until = 0; };
	struct Threat { V3 at; double reach = 0; int team = 0, until = 0; int amount = 0; };	// `team` is who it threatens
	struct Hurt { int cell = NONE; int team = 0; int tic = 0; int amount = 0; };

	struct FlankPlan { bool ok = false; int area = NONE; int gate = NONE; V3 at; int state = WAY_NONE; Way way; };	// the gate he comes in by, and the way there

	// ------------------------------------------------------------------ the whole of it
	struct Costs { int chunks = 0, links = 0, pops = 0, rays = 0; };	// what was done, in pieces, since it was last asked

	class Map
	{
	public:
		Map(); ~Map();
		Map(const Map &) = delete; Map &operator=(const Map &) = delete;

		// ---- p_tacmap.cpp
		void Begin(const World *w, ParallelFn par);	// a new map. The world stays where it is and is changed in place by the bridge; nothing is built yet
		void Tick(int tic);					// one tic's share: PIECES_* below. Calls PathTick and SpotTick. Until Ready, only building is done
		bool Ready() const;					// floor, links, areas and gates are there. Same tic on every machine
		double Progress() const;			// 0 to 1
		void SectorChanged(int sector);		// its planes have come to rest somewhere else, or its door or lift line is new: that ground is built again
		void PropsChanged(double x, double y, double r);
		int version = 0;					// counts up whenever cells may have got other numbers or links

		// The box of a body at a point: may it stand there, on what floor? `z` is where he comes from: the floor must be no more than `step`
		// over it (it may be any distance under). Movers count as they are NOW when `now`, else doors as open and lifts at both heights.
		struct Stand { bool ok = false; double z = 0, ceil = 0; int sector = NONE; };
		Stand StandAt(double x, double y, double z, double r, double h, double step, bool now) const;
		bool Straight(const V3 &a, const V3 &b, const Body &body, bool now, uint8_t *over = nullptr) const;	// can he walk straight from a to b, his whole width, stepping no more than body.step. over: what is on the way, CF_HURTS (under his middle) and CF_DOOR (his body touches it)
		bool Ray(const V3 &a, const V3 &b, bool shot) const;	// nothing solid between: walls, floors, ceilings, 3D floors, doors as they are now. shot: what stops a shot, not sight
		int CellAt(const V3 &p, double within = 96) const;		// the cell he stands on or the nearest at about his height; NONE
		V3 At(int cell) const;
		int AreaAt(const V3 &p) const;
		bool LinkOpen(int cell, int dir, const Body &b) const;	// may this body use that link, now (keys, doors, width, height, how far down)
		bool FarOpen(const Far1 &f, const Body &b) const;
		int DoorOn(int cell, int dir, const Body &b) const;		// the door sector this body touches on that link, or NONE. A wide one touches doors beside a link that is a WALK to a player
		bool Fits(int cell, const Body &b) const;
		uint64_t Hash() const;				// of everything built and everything in the Now layer: two machines compare it

		const World *world = nullptr;
		std::vector<Cell> cells;			// those of a chunk lie together; a rebuilt chunk's are replaced. A cell that is gone has gx == INT16_MIN
		std::vector<Far1> fars; std::vector<int> farFirst, farNext;	// by cell: farFirst[cell], then farNext[far]
		std::vector<Area> areas; std::vector<Gate> gates;

		// ---- p_tacpath.cpp
		int AskWay(const Query &q);			// a ticket. The answer comes some tics later. NONE: too many waiting (WAYS_MOST). One nobody looks at (GetWay) for 350 tics is dropped
		const Way *GetWay(int ticket) const;	// null: no such ticket. WAY_WORKING: later
		void DropWay(int ticket);
		void PathTick(int tic);
		int AreaDistance(int areaA, int areaB, const Body &b, const V3 *from = nullptr, const V3 *to = nullptr);	// about how far to walk, units; NOWAY. From the places in them, or from middle to middle. At once: it is a search over areas only

		// ---- p_tacspots.cpp
		void SpotBuild(int cell);			// its cover (called for a chunk's cells once they stand, on many cores: writes cover[cell] only)
		std::vector<Cover> cover;			// by cell
		bool AreaSees(int a, int b) const;	// can any of a see any of b? true while not yet known
		Spot FindSpot(const SpotQuery &q, std::vector<Spot> *all = nullptr);	// at once: looks at no more than SPOT_CELLS cells and SPOT_RAYS rays. all: every one it found, the best first
		int AskFlank(const V3 &self, const V3 &target, const V3 &front, const Body &b, int team, int who, const std::vector<V3> &eyes = {});	// a ticket. eyes: those besides the target he keeps out of the sight of. A way to target's area by another gate than the one `front` (the player, the squad) comes by
		const FlankPlan *GetFlank(int ticket) const;
		void DropFlank(int ticket);
		bool ClaimSpot(int team, int who, const V3 &at, int tics);	// false: a friend has it, or stands too near it
		void Release(int team, int who);
		int ClaimedBy(int team, const V3 &at, double within) const;	// who, 0 nobody
		void AddThreat(int team, const V3 &at, double reach, int amount, int tics);
		void AddHurt(int team, const V3 &at, int amount);
		int ThreatAt(int team, int cell) const;		// 0 to 1000: threats that see it, fading with distance; hurt, fading with time
		void SpotTick(int tic);
		void SightChanged(double minx, double miny, double maxx, double maxy);	// this ground has another shape: what was hidden across it is looked at again, even if nobody can walk there
		void NowRefresh();					// claims and hurts by the numbers the cells have now
		std::vector<Claim> claims; std::vector<Threat> threats; std::vector<Hurt> hurts;	// the Now layer: this, and nothing else, is saved

		Costs costs;
		int tic = 0;

		// what each file keeps for itself
		struct Build; struct Paths; struct Spots;
		Build *build = nullptr; Paths *paths = nullptr; Spots *spots = nullptr;
	};

	// ------------------------------------------------------------------ how much of it a tic. The same on every machine
	constexpr int PIECES_CHUNKS = 48;		// chunks built, at first: no more than this
	constexpr int PIECES_WORK = 260;		// ...and no more than this of their work, a line near a chunk being one (always at least one chunk). It depends on the
											// map alone, never on the machine. Small enough for one slow core on an ordinary map: a few seconds, and no tic of it is felt
	constexpr int WORK_TICS = 200;			// ...but on a huge map as much more as it takes to go over all of it in this many tics, three times over (floor, links, cover)
	constexpr int PIECES_REBUILD = 8;		// ...and once it stands, when a floor has moved
	constexpr int PIECES_FLOOD = 40000;		// cells looked at for areas and gates
	constexpr int PIECES_POPS = 3000;		// cells taken off the open lists, all searches together
	constexpr int PIECES_RAYS = 256;		// rays for what area sees what
	constexpr int WAYS_MOST = 64;
	constexpr int SPOT_CELLS = 1200;
	constexpr int SPOT_RAYS = 64;

	constexpr int DX[8] = { 1, 1, 0, -1, -1, -1, 0, 1 }, DY[8] = { 0, 1, 1, 1, 0, -1, -1, -1 };

	// each file makes and unmakes its own part (called by Map's constructor, destructor and Begin, which are in p_tacmap.cpp)
	void PathsNew(Map *m); void PathsDelete(Map *m); void PathsReset(Map *m);
	void SpotsNew(Map *m); void SpotsDelete(Map *m); void SpotsReset(Map *m);
}
