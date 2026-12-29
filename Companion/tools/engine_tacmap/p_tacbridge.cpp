//==========================================================================
//
// [TACMAP] The engine's side of the map of the level (p_tacmap.h): what the map looks like, a share of every tic, what
// scripts and C++ may ask, saving, and something to look at.
//
// WHEN IT RUNS. Once a tic, from P_Ticker (TacMap_Tick), for the primary level, before WorldTick. Not in a pause (P_Ticker
// has returned by then) and never in prediction: that calls P_PlayerThink and the client side thinkers, not P_Ticker. A
// script CAN be run by prediction (a pawn's Tick), and prediction happens as often as this machine likes: so everything
// here that would leave a trace (a claim, a ticket, a question put together) does nothing then. See Predicting().
//
// SAVING, AND A NETGAME. Only claims, threats and hurts are saved, as places and numbers. The rest is built again, and how
// far that has come decides what scripts are told (Ready), so every machine has to begin at the same tic. It does:
//   - a loaded game: every machine loads it, on one tic. Loading clears the level (ClearLevelData: nothing is left of the
//     map), then reads this. Nothing is built until a script says Want, and scripts run alike everywhere.
//   - somebody joins late (net_latejoin, i_net.cpp): the host's snapshot is not loaded by him alone. DEM_NETLOADSTATE makes
//     EVERYBODY load it on one tic, for just this kind of reason. So those who had it ready lose it too and all build together.
//   - a hub: leaving a map writes it, coming back is a load.
//   - a save while playing on changes nothing here: writing only reads.
// What comes back from the save is given to the map the tic it is ready, because a claim is a cell and cells are not saved.
//
// WHAT IT DOES NOT KNOW. Portals (a linked one is a wall or an edge to it), 3D middle textures as a floor to stand on (as a
// wall they count), animated doors (their lines block until they are open, that is noticed), decorations that turn up later.
//
//==========================================================================

#include <algorithm>
#include <cmath>
#include <cstring>
#include <map>
#include <memory>
#include <unordered_map>
#include <vector>

#include "p_tacbridge.h"
#include "actor.h"
#include "actorinlines.h"
#include "a_keys.h"
#include "a_doors.h"
#include "a_plats.h"
#include "c_cvars.h"
#include "c_dispatch.h"
#include "d_player.h"
#include "doomdata.h"
#include "doomstat.h"
#include "g_levellocals.h"
#include "jobsystem.h"
#include "p_3dfloors.h"
#include "p_3dmidtex.h"
#include "p_checkposition.h"
#include "p_effect.h"
#include "p_lnspec.h"
#include "p_local.h"
#include "po_man.h"
#include "printf.h"
#include "serializer.h"
#include "stats.h"
#include "vm.h"

// To look at it: 1 areas in colours, 2 gates, 3 cover. As particles round the camera.
CVAR(Int, tacmap_show, 0, CVAR_NOSAVE)

using namespace Tac;

namespace
{

constexpr int WANT_TICS = 35;				// Want keeps it awake this long
constexpr int TICKET_TICS = 350;			// a ticket nobody has looked at for this long is thrown away
// How much is looked over a tic for changes nobody announces. What moves with a thinker (all doors, lifts, floors) is seen at once.
constexpr int SECTORS_A_TIC = 256;
constexpr int LINES_A_TIC = 1024;
constexpr int PROPS_A_TIC = 256;
constexpr double REMOTE = 256;				// a line that works a door or a lift from further off than this is not known to whoever stands before it
constexpr int PLAYER_ACTS = SPAC_Cross | SPAC_Use | SPAC_Push | SPAC_AnyCross | SPAC_UseThrough | SPAC_UseBack;	// not by a shot

// ---------------------------------------------------------------- small things

V3 ToV3(const DVector3 &v) { return { v.X, v.Y, v.Z }; }
DVector3 ToD(const V3 &v) { return DVector3(v.x, v.y, v.z); }
double Sane(double v, double most = 1000000) { return std::isfinite(v) ? std::clamp(v, -most, most) : 0.; }	// scripts can hand over anything
V3 Sane3(double x, double y, double z) { return { Sane(x), Sane(y), Sane(z) }; }

bool Predicting() { return NetworkEntityManager::IsPredicting(); }

void Mix(uint64_t &h, uint64_t v) { h = (h ^ v) * 0x100000001b3ull; h ^= h >> 32; }
void Mix(uint64_t &h, double v) { uint64_t u; memcpy(&u, &v, sizeof(u)); Mix(h, u); }

Tac::Plane ToPlane(const secplane_t &p)
{
	if (p.fC() == 0) return { 0, 0, 1, 0 };		// a broken map
	return { p.Normal().X, p.Normal().Y, p.fC(), p.fD() };
}

double ZWith(const secplane_t &p, double dist, const DVector2 &at)	// how high the plane is there when its distance is this
{
	return p.fC() == 0 ? 0 : -(p.Normal().X * at.X + p.Normal().Y * at.Y + dist) / p.fC();
}

bool Solid3D(const F3DFloor *f) { return (f->flags & (FF_EXISTS | FF_SOLID)) == (FF_EXISTS | FF_SOLID); }

double PointToSeg(const DVector2 &p, const DVector2 &a, const DVector2 &b)
{
	const DVector2 d = b - a;
	const double len = d.LengthSquared();
	const double t = len > 0 ? std::clamp(((p - a) | d) / len, 0., 1.) : 0.;
	return (p - (a + d * t)).Length();
}

void RunRanges(uint32_t count, uint32_t grain, RangeBody body, void *ctx)
{
	JobSystem::ParallelFor(JobSystem::LANE_Sim, count, grain, [=](uint32_t b, uint32_t e, unsigned) { body(ctx, b, e); });
}

// The sector a point is in. The nodes give one for the ground outside the map as well (whichever is next to it), which would
// make floor of it. Out there the point is behind a one-sided wall of the piece of floor the nodes found: that is asked too.
// Called by many threads: it only reads.
int SectorAtPoint(const void *self, double x, double y)
{
	FLevelLocals *Level = (FLevelLocals *)self;
	if (!(fabs(x) < 32767 && fabs(y) < 32767)) return NONE;	// what does not fit the nodes' numbers
	const subsector_t *sub = Level->PointInRenderSubsector(DVector2(x, y));
	if (sub == nullptr) return NONE;
	for (uint32_t i = 0; i < sub->numlines; i++)
	{
		const seg_t &seg = sub->firstline[i];
		if (seg.linedef == nullptr || seg.linedef->backsector != nullptr || seg.sidedef == nullptr || (seg.sidedef->Flags & WALLF_POLYOBJ)) continue;
		const DVector2 a = seg.v1->fPos(), d = seg.v2->fPos() - a;
		if ((y - a.Y) * d.X - (x - a.X) * d.Y > 0.5 * d.Length()) return NONE;
	}
	const sector_t *sec = Level->PointInSector(x, y);
	return sec != nullptr ? sec->sectornum : NONE;
}

// ---------------------------------------------------------------- who somebody is
//
// NOT his place in memory, NOT AActor::SpawnOrder and NOT his network id: the second also counts things only one machine
// has, the third is given out again and may change at a load. Numbers are given in the order the playsim first speaks of
// somebody, which is the same everywhere. A player is his number in the game, whatever body he is in.

struct WhoRow { uint32_t order = 0, net = 0; bool gone = false; };
std::vector<WhoRow> WhoRows;
std::unordered_map<uint32_t, std::vector<int>> WhoByOrder;	// only ever looked up, never gone through. Mostly one row each: somebody who has
															// come along from another map keeps the order he had there, and one born here may have the same

int PlayerOf(const AActor *who)
{
	return who->player != nullptr && who->player->mo == who ? int(who->player - players) : -1;
}

// His row, or -1. Two with one order are told apart by the network id. A row without one is from a saved game: it is whoever asks first.
int RowOf(uint32_t order, uint32_t net)
{
	auto it = WhoByOrder.find(order);
	if (it == WhoByOrder.end()) return -1;
	for (int i : it->second) if (WhoRows[i].net == net) return i;
	for (int i : it->second) if (WhoRows[i].net == 0 || net == 0) return i;
	return -1;
}

int RowNumber(uint32_t order, uint32_t net)
{
	const int have = RowOf(order, net);
	if (have >= 0)
	{
		if (net != 0) { WhoRows[have].net = net; WhoRows[have].gone = false; }
		return SMAXPLAYERS + 1 + have;
	}
	WhoRow row; row.order = order; row.net = net;
	WhoRows.push_back(row);
	WhoByOrder[order].push_back((int)WhoRows.size() - 1);
	return SMAXPLAYERS + (int)WhoRows.size();
}

AActor *ActorOf(FLevelLocals *Level, int number)
{
	if (number <= 0) return nullptr;
	if (number <= SMAXPLAYERS) return Level->PlayerInGame(number - 1) ? Level->Players[number - 1]->mo : nullptr;
	const size_t i = number - SMAXPLAYERS - 1;
	if (i >= WhoRows.size() || WhoRows[i].gone) return nullptr;
	WhoRow &row = WhoRows[i];
	auto is = [&](DObject *o) { return o != nullptr && !(o->ObjectFlags & OF_EuthanizeMe) && o->IsKindOf(RUNTIME_CLASS(AActor)) && static_cast<AActor *>(o)->SpawnOrder == row.order; };
	DObject *o = row.net != 0 ? NetworkEntityManager::GetNetworkEntity(row.net) : nullptr;
	if (is(o)) return static_cast<AActor *>(o);
	// from a saved game (his network id is another one now), or gone. All things are looked through once, then it is known
	auto it = Level->GetThinkerIterator<AActor>();
	while (AActor *a = it.Next()) if (is(a)) { const uint32_t net = a->GetNetworkID(); if (net == 0) break; if (!Predicting()) row.net = net; return a; }	// (prediction leaves no trace)
	if (!Predicting()) row.gone = true;
	return nullptr;
}

int64_t WhoToSave(int number)
{
	if (number <= 0) return 0;
	if (number <= SMAXPLAYERS) return -number;
	const size_t i = number - SMAXPLAYERS - 1;
	return i < WhoRows.size() ? int64_t(WhoRows[i].order) + 1 : 0;
}

int WhoFromSave(int64_t who)
{
	if (who < 0) return who >= -SMAXPLAYERS ? int(-who) : 0;
	return who > 0 ? RowNumber(uint32_t(who - 1), 0) : 0;
}

// ---------------------------------------------------------------- what a line does to a floor or a ceiling

enum EWork : uint8_t { WK_DOOR, WK_LOWEST, WK_DOWNBY, WK_NEXTLOWEST, WK_LOWESTCEIL, WK_HIGHEST, WK_NEXTHIGHEST, WK_UPBY };
struct Work { uint8_t how = WK_DOOR; int tag = 0; double by = 0; int lock = 0; bool once = false; };

// Does this line open a door or work a lift, for somebody who walks up to it? By the specials' numbers, which are the
// same whatever format the map was made in. Not: what only closes, what moves for ever, what goes one way.
bool WorkOf(const line_t *l, Work &w)
{
	if (l->special == 0 || !(l->activation & PLAYER_ACTS)) return false;
	const int *a = l->args;
	int lock = 0;
	w = Work();
	w.tag = a[0];
	switch (l->special)
	{
	case Door_Open: case Door_Raise:	break;
	case Door_LockedRaise:				lock = a[3]; break;
	case Generic_Door:
		if ((a[2] & 63) > 1) return false;		// 0 opens and closes, 1 opens
		if (a[2] & 128) w.tag = 0;
		lock = a[4];
		break;
	case Plat_DownWaitUpStay:			w.how = WK_LOWEST; w.by = 8; break;
	case Plat_DownWaitUpStayLip:		w.how = WK_LOWEST; w.by = a[3]; break;
	case Plat_DownByValue:				w.how = WK_DOWNBY; w.by = a[3] * 8; break;
	case Plat_UpByValue:				w.how = WK_UPBY; w.by = a[3] * 8; break;
	case Plat_UpWaitDownStay:			w.how = WK_HIGHEST; break;
	case Plat_UpNearestWaitDownStay:	w.how = WK_NEXTHIGHEST; break;
	case Generic_Lift:
		switch (a[3])
		{
		case 1:		w.how = WK_LOWEST; break;
		case 2:		w.how = WK_NEXTLOWEST; break;
		case 3:		w.how = WK_LOWESTCEIL; break;
		case 4:		return false;
		default:	w.how = WK_UPBY; w.by = a[4] * 8; break;
		}
		break;
	default: return false;
	}
	w.once = !(l->flags & ML_REPEAT_SPECIAL);
	if (w.once && w.how != WK_DOOR) return false;		// a lift that goes once is no way
	w.lock = lock > 0 ? lock : std::max(l->locknumber, 0);
	return true;
}

// ---------------------------------------------------------------- the whole of it, for one map

struct Track								// one sector: what the map was told of it
{
	uint64_t now = 0, built = 0;			// its planes as they are in World, and as they were when its ground was last built
	int still = 0;							// tics since it moved
	bool hot = false;						// it is looked at every tic
	bool worked = false;					// there is, or was, a door's or a lift's line that works it
};
struct LineTrack { uint64_t sig = 0; bool poly = false, tele = false, away = false; };	// away: a polyobject's, and that is not where it was
struct PropTrack { uint32_t net = 0, order = 0; double x = 0, y = 0, z = 0; };
struct PolyTrack { DVector2 at, home; double yaw = 0, homeYaw = 0; int still = 0; bool away = false; };	// home: where it was when the map was read
struct Dest { int sector; int tid; DVector3 at; bool keepz; };

struct Bridge
{
	FLevelLocals *Level = nullptr;
	Tac::World world;
	Tac::Map map;

	std::vector<Track> track;
	std::vector<int> hot;
	std::vector<LineTrack> lines;
	std::vector<int> movers;				// lines that work something, rising
	std::vector<PropTrack> props;
	std::vector<PolyTrack> polys;
	std::vector<int> locks;					// Sector::lock n is the engine's lock number locks[n-1]: Body::keys has 32 bits and the engine's numbers go to 255
	size_t nextSector = 0, nextLine = 0, nextProp = 0;

	int lastTic = -1;
	std::map<int, int> ways;				// ticket: when it was last looked at
	struct FlankUse { int core, seen; };
	std::map<int, FlankUse> flanks;			// a script's ticket: the map's own, and when it was last looked at
	int lastFlank = 0;

	// for show
	int tics = 0; bool built = false; double snapshotMS = 0, buildMS = 0, worstMS = 0, runMS = 0, runWorst = 0; int runTics = 0;

	// ---- reading the engine's map

	uint64_t SignOf(sector_t *s) const
	{
		uint64_t h = 0xcbf29ce484222325ull;
		auto plane = [&](const secplane_t &p) { Mix(h, p.Normal().X); Mix(h, p.Normal().Y); Mix(h, p.Normal().Z); Mix(h, p.fD()); };
		plane(s->floorplane); plane(s->ceilingplane);
		Mix(h, uint64_t(s->damageamount > 0));
		for (F3DFloor *f : s->e->XFloor.ffloors)
		{
			if (!Solid3D(f)) continue;
			plane(*f->bottom.plane); plane(*f->top.plane);
			Mix(h, uint64_t(f->flags & FF_SEETHROUGH));
		}
		return h;
	}

	void ReadSector(int i)
	{
		sector_t *s = &Level->sectors[i];
		Tac::Sector &o = world.sectors[i];
		o.floor = ToPlane(s->floorplane);
		o.ceil = ToPlane(s->ceilingplane);
		o.hurts = s->damageamount > 0;
		o.sky = s->GetTexture(sector_t::ceiling) == skyflatnum;
		o.slabs.clear();
		for (F3DFloor *f : s->e->XFloor.ffloors)
			if (Solid3D(f)) o.slabs.push_back({ ToPlane(*f->bottom.plane), ToPlane(*f->top.plane), !!(f->flags & FF_SEETHROUGH) });
		const DVector2 c = s->centerspot;
		std::stable_sort(o.slabs.begin(), o.slabs.end(), [&](const Slab &a, const Slab &b) { return a.bottom.Z(c.X, c.Y) < b.bottom.Z(c.X, c.Y); });
		track[i].now = SignOf(s);
	}

	uint64_t SignOf(const line_t *l) const
	{
		uint64_t h = 0xcbf29ce484222325ull;
		Mix(h, uint64_t(uint32_t(l->special)));
		for (int a : l->args) Mix(h, uint64_t(uint32_t(a)));
		Mix(h, uint64_t(l->activation)); Mix(h, uint64_t(uint32_t(l->locknumber))); Mix(h, uint64_t(l->flags & ML_REPEAT_SPECIAL));
		return h;
	}

	// All but LF_TELE. A line that stops players only stops everybody here: better a way too few than one that ends at it.
	// A railing is 32 units to step over, more than anybody does. A 3D middle texture is a wall where it is in a body's way;
	// that one can also stand on some of them is not known here.
	uint8_t FlagsOf(const line_t *l) const
	{
		uint8_t f = 0;
		if (lines[l->Index()].away) return 0;
		if (l->backsector == nullptr || l->sidedef[1] == nullptr) f |= LF_SOLID;
		if (l->flags & (ML_BLOCKING | ML_BLOCKEVERYTHING | ML_BLOCK_PLAYERS | ML_RAILING)) f |= LF_BLOCKBODY;
		if ((l->flags & ML_BLOCKMONSTERS) || (l->flags2 & ML2_BLOCKLANDMONSTERS)) f |= LF_MONSTERS;
		if ((l->flags & (ML_BLOCKSIGHT | ML_BLOCKEVERYTHING)) || !(l->flags & ML_TWOSIDED)) f |= LF_BLOCKSIGHT;
		if ((l->flags & (ML_BLOCKHITSCAN | ML_BLOCKPROJECTILE | ML_BLOCKEVERYTHING)) || !(l->flags & ML_TWOSIDED)) f |= LF_BLOCKSHOT;
		if ((l->flags & ML_3DMIDTEX) && !(f & LF_SOLID))
		{
			double top, bottom;
			const DVector2 mid = l->v1->fPos() + l->Delta() * 0.5;
			const double floor = std::max(l->frontsector->floorplane.ZatPoint(mid), l->backsector->floorplane.ZatPoint(mid));
			if (P_GetMidTexturePosition(l, 0, &top, &bottom) && bottom < floor + BODY_H && top > floor + STEP) f |= LF_BLOCKBODY;
		}
		return f;
	}

	void ReadLinePlace(int i)
	{
		const line_t *l = &Level->lines[i];
		Tac::Line &o = world.lines[i];
		o.x1 = l->v1->fX(); o.y1 = l->v1->fY(); o.x2 = l->v2->fX(); o.y2 = l->v2->fY();
		o.front = l->frontsector != nullptr ? l->frontsector->sectornum : NONE;
		o.back = l->backsector != nullptr ? l->backsector->sectornum : NONE;
		if (lines[i].poly)
		{	// its sectors are where the mapper drew it, not where it is
			const sector_t *in = Level->PointInSector((o.x1 + o.x2) / 2, (o.y1 + o.y2) / 2);
			o.front = in != nullptr ? in->sectornum : NONE;
			if (o.back != NONE) o.back = o.front;
		}
	}

	// ---- teleporters: only those that go on working and always lead to the same place

	std::vector<Dest> dests;				// all teleport destinations, in the order the engine goes through them
	std::vector<int> teles;					// lines, rising

	void ReadDests()
	{
		dests.clear();
		auto it = Level->GetThinkerIterator<AActor>(NAME_TeleportDest);
		while (AActor *a = it.Next())
			if (a->Sector != nullptr) dests.push_back({ a->Sector->sectornum, a->tid, a->Pos(), a->IsKindOf(NAME_TeleportDest2) });
	}

	bool TeleOf(const line_t *l, V3 &to)
	{
		if (l->special == 0 || !(l->flags & ML_REPEAT_SPECIAL) || !(l->activation & (SPAC_Cross | SPAC_AnyCross)) || l->backsector == nullptr) return false;
		int tid = l->args[0], tag;
		switch (l->special)
		{
		case Teleport: case Teleport_NoStop:	tag = l->args[1]; break;
		case Teleport_NoFog:					tag = l->args[2]; break;
		case Teleport_Line:
		{
			// EV_SilentLineTeleport: the first other two-sided line of that id. One comes out at the same place along it as one went in: its
			// middle is told, just past it on the side one walks out to
			auto it = Level->GetLineIdIterator(l->args[1]);
			for (int i; (i = it.Next()) >= 0;)
			{
				const line_t *o = &Level->lines[i];
				if (o == l || o->backsector == nullptr) continue;
				const DVector2 d = o->Delta();
				const double len = d.Length();
				if (len <= 0) return false;
				const DVector2 right(d.Y / len, -d.X / len);	// the front
				const DVector2 p = o->v1->fPos() + d * 0.5 + right * ((BODY_R + 1) * (l->args[2] ? -1 : 1));
				const sector_t *s = Level->PointInSector(p);
				to = { p.X, p.Y, s->floorplane.ZatPoint(p) };
				return true;
			}
			return false;
		}
		default: return false;
		}

		// FLevelLocals::SelectTeleDest, without its dice: where they would be thrown there is no telling
		if (Level->ib_compatflags & BCOMPATF_BADTELEPORTERS) tag = 0;
		const Dest *d = nullptr;
		Dest other;
		if (tid != 0)
		{
			int count = 0;
			for (const Dest &c : dests)
				if (c.tid == tid && (tag == 0 || Level->SectorHasTag(c.sector, tag))) { count++; d = &c; }
			if (count > 1) return false;
			if (count == 0)
			{
				if (tag != 0) return false;
				auto it = Level->GetActorIterator(NAME_MapSpot, tid);
				AActor *a = it.Next();
				if (a == nullptr)
				{
					auto any = Level->GetActorIterator(tid);
					while ((a = any.Next()) != nullptr && (a->flags & MF_SOLID)) {}
				}
				if (a == nullptr || a->Sector == nullptr) return false;
				other = { a->Sector->sectornum, tid, a->Pos(), false };
				d = &other;
			}
		}
		else if (tag != 0)
		{
			auto it = Level->GetSectorTagIterator(tag);
			for (int s; d == nullptr && (s = it.Next()) >= 0;)
				for (const Dest &c : dests) if (c.sector == s) { d = &c; break; }
		}
		if (d == nullptr) return false;
		to = { d->at.X, d->at.Y, d->keepz ? d->at.Z : Level->sectors[d->sector].floorplane.ZatPoint(d->at) };
		return true;
	}

	// Returns whether it is another teleporter than it was
	bool ReadTele(int i)
	{
		Tac::Line &o = world.lines[i];
		V3 to;
		const bool is = TeleOf(&Level->lines[i], to);
		const bool was = !!(o.flags & LF_TELE);
		const bool other = is != was || (is && (to.x != o.teleTo.x || to.y != o.teleTo.y || to.z != o.teleTo.z));
		o.flags = is ? o.flags | LF_TELE : o.flags & ~LF_TELE;
		if (is) o.teleTo = to;
		if (is && !lines[i].tele) { lines[i].tele = true; teles.insert(std::lower_bound(teles.begin(), teles.end(), i), i); }
		return other;
	}

	// ---- doors and lifts

	struct Best { int score = 99, line = NONE; Work w; };

	// Which of the lines that work a sector is THE line? One of its own before one that works it from afar, one that goes on working
	// before one that works once, a door's before a lift's, the lower number. One that is out of sight is left out: whoever stands
	// before such a door cannot open it. When somebody has, the door is seen to be open and the ground is built again.
	void Consider(Best &b, int sector, int line, const Work &w)
	{
		const line_t *l = &Level->lines[line];
		const sector_t *s = &Level->sectors[sector];
		track[sector].worked = true;
		int score = (w.once ? 2 : 0) + (w.how != WK_DOOR ? 1 : 0);
		if (l->frontsector != s && l->backsector != s)
		{
			score += 4;
			if (score > b.score || (score == b.score && line >= b.line)) return;
			bool near_ = false;
			for (const line_t *o : s->Lines)
			{
				if (PointToSeg(l->v1->fPos(), o->v1->fPos(), o->v2->fPos()) <= REMOTE || PointToSeg(l->v2->fPos(), o->v1->fPos(), o->v2->fPos()) <= REMOTE
					|| PointToSeg(o->v1->fPos(), l->v1->fPos(), l->v2->fPos()) <= REMOTE) { near_ = true; break; }
			}
			if (!near_) return;
		}
		if (score > b.score || (score == b.score && line >= b.line)) return;
		b.score = score; b.line = line; b.w = w;
	}

	bool WorksOn(const line_t *l, const Work &w, const sector_t *s) const
	{
		return w.tag == 0 ? l->backsector == s : Level->SectorHasTag(s->sectornum, w.tag);
	}

	int LockNumber(int lock)
	{
		if (lock <= 0) return 0;
		for (size_t i = 0; i < locks.size(); i++) if (locks[i] == lock) return std::min<int>((int)i + 1, 32);
		locks.push_back(lock);
		return std::min<int>((int)locks.size(), 32);
	}

	// Where it goes to, as the engine will work it out when somebody uses it (DDoor's constructor, EV_DoPlat). While it moves,
	// what it is doing is asked instead: the floor of a lift on its way is not where it rests.
	void Heights(int i, const Work &w)
	{
		sector_t *s = &Level->sectors[i];
		Tac::Sector &o = world.sectors[i];
		const DVector2 c = s->centerspot;
		vertex_t *spot = nullptr;
		if (o.mover == MV_DOOR)
		{
			o.restZ = s->floorplane.ZatPoint(c);
			DSectorEffect *busy = s->ceilingdata;
			if (busy != nullptr && busy->IsKindOf(RUNTIME_CLASS(DDoor)))
			{
				o.openZ = ZWith(s->ceilingplane, static_cast<DDoor *>(busy)->m_TopDist, c);
				return;
			}
			const double h = FindLowestCeilingSurrounding(s, &spot);
			o.openZ = spot != nullptr && h < 32768 ? ZWith(s->ceilingplane, s->ceilingplane.PointToDist(spot, h - 4), c) : s->ceilingplane.ZatPoint(c);
			return;
		}
		DSectorEffect *busy = s->floordata;
		if (busy != nullptr && busy->IsKindOf(RUNTIME_CLASS(DPlat)))
		{
			o.restZ = ZWith(s->floorplane, static_cast<DPlat *>(busy)->m_High, c);
			o.openZ = ZWith(s->floorplane, static_cast<DPlat *>(busy)->m_Low, c);
			return;
		}
		const double now = s->floorplane.ZatPoint(c);
		auto at = [&](double h) { return spot != nullptr ? ZWith(s->floorplane, s->floorplane.PointToDist(spot, h), c) : now; };
		double to = now;
		switch (w.how)
		{
		case WK_LOWEST:			to = FindLowestFloorSurrounding(s, &spot); to = std::min(at(to + w.by), now); break;
		case WK_DOWNBY:			to = now - w.by; break;
		case WK_NEXTLOWEST:		to = FindNextLowestFloor(s, &spot); to = at(to); break;
		case WK_LOWESTCEIL:		to = FindLowestCeilingSurrounding(s, &spot); to = to < 32768 ? std::min(at(to), now) : now; break;
		case WK_HIGHEST:		to = FindHighestFloorSurrounding(s, &spot); to = std::max(at(to), now); break;
		case WK_NEXTHIGHEST:	to = FindNextHighestFloor(s, &spot); to = std::max(at(to), now); break;
		case WK_UPBY:			to = now + w.by; break;
		default: break;
		}
		// the lower stand and the upper one, whichever of them it waits at
		o.openZ = std::min(to, now); o.restZ = std::max(to, now);
	}

	// Returns whether anything about it is new
	bool SetMover(int i, const Best &b)
	{
		Tac::Sector &o = world.sectors[i];
		const uint8_t mover = o.mover; const int line = o.moverLine, lock = o.lock; const bool once = o.once; const double openZ = o.openZ, restZ = o.restZ;
		if (b.line == NONE) { o.mover = MV_NONE; o.moverLine = NONE; o.lock = 0; o.once = false; o.openZ = o.restZ = 0; }
		else
		{
			o.mover = b.w.how == WK_DOOR ? MV_DOOR : MV_LIFT;
			o.moverLine = b.line;
			o.lock = LockNumber(b.w.lock);
			o.once = b.w.once;
			Heights(i, b.w);
		}
		return mover != o.mover || line != o.moverLine || lock != o.lock || once != o.once || fabs(openZ - o.openZ) > 0.01 || fabs(restZ - o.restZ) > 0.01;
	}

	bool FindMover(int i)
	{
		Best b;
		for (int n : movers)
		{
			Work w;
			if (WorkOf(&Level->lines[n], w) && WorksOn(&Level->lines[n], w, &Level->sectors[i])) Consider(b, i, n, w);
		}
		return SetMover(i, b);
	}

	// ---- the snapshot, once a map

	void Snapshot(FLevelLocals *L)
	{
		Level = L;
		const int ns = (int)L->sectors.Size(), nl = (int)L->lines.Size();
		track.resize(ns); world.sectors.resize(ns);
		for (int i = 0; i < ns; i++) { ReadSector(i); track[i].built = track[i].now; }

		lines.resize(nl); world.lines.resize(nl);
		for (FPolyObj &p : L->Polyobjects)
		{
			for (line_t *l : p.Linedefs) if (l != nullptr && l->Index() >= 0 && l->Index() < nl) lines[l->Index()].poly = true;
			PolyTrack t; t.at = t.home = p.CenterSpot.pos; t.yaw = t.homeYaw = p.Angle.Degrees(); t.still = 1000;
			polys.push_back(t);
		}
		ReadDests();
		bool first = true;
		std::vector<Best> best(ns);
		for (int i = 0; i < nl; i++)
		{
			const line_t *l = &L->lines[i];
			ReadLinePlace(i);
			Tac::Line &o = world.lines[i];
			o.flags = FlagsOf(l);
			lines[i].sig = SignOf(l);
			ReadTele(i);
			if (first) { world.minx = world.maxx = o.x1; world.miny = world.maxy = o.y1; first = false; }
			world.minx = std::min({ world.minx, o.x1, o.x2 }); world.maxx = std::max({ world.maxx, o.x1, o.x2 });
			world.miny = std::min({ world.miny, o.y1, o.y2 }); world.maxy = std::max({ world.maxy, o.y1, o.y2 });
			Work w;
			if (!WorkOf(l, w)) continue;
			movers.push_back(i);
			if (w.tag == 0) { if (l->backsector != nullptr) Consider(best[l->backsector->sectornum], l->backsector->sectornum, i, w); }
			else
			{
				auto it = L->GetSectorTagIterator(w.tag);
				for (int s; (s = it.Next()) >= 0;) if (s < ns) Consider(best[s], s, i, w);
			}
		}
		for (int i = 0; i < ns; i++) if (best[i].line != NONE) SetMover(i, best[i]);

		// What stands in the way and does not walk: pillars, lamps, barrels. Not what is alive, picked up, pushed about or flying
		auto it = L->GetThinkerIterator<AActor>();
		while (AActor *a = it.Next())
		{
			if (!IsProp(a)) continue;
			world.props.push_back({ a->X(), a->Y(), a->Z(), a->radius, a->Height });
			props.push_back({ a->GetNetworkID(), a->SpawnOrder, a->X(), a->Y(), a->Z() });
		}
		world.sectorAt = SectorAtPoint;
		world.self = L;
	}

	static bool IsProp(AActor *a)
	{
		return (a->flags & MF_SOLID) && !(a->flags & (MF_MISSILE | MF_SPECIAL | MF_COUNTKILL)) && !(a->flags2 & MF2_PUSHABLE) && !(a->flags3 & MF3_ISMONSTER)
			&& a->player == nullptr && !a->IsKindOf(NAME_PlayerPawn) && a->Speed == 0 && a->radius > 0 && a->Height > 0 && a->GetNetworkID() != 0
			&& !(a->ObjectFlags & OF_EuthanizeMe);
	}

	// ---- keeping it right

	void Heat(int i) { if (!track[i].hot) { track[i].hot = true; track[i].still = 0; hot.push_back(i); } }

	void AroundLine(int i)
	{
		const Tac::Line &l = world.lines[i];
		const double dx = l.x2 - l.x1, dy = l.y2 - l.y1;
		map.PropsChanged((l.x1 + l.x2) / 2, (l.y1 + l.y2) / 2, std::sqrt(dx * dx + dy * dy) / 2);
	}

	// Has a line become something else? A switch that is used up, a door a script has locked, a wall that lets one through now.
	void CheckLine(int i)
	{
		const line_t *l = &Level->lines[i];
		const uint64_t sig = SignOf(l);
		if (sig != lines[i].sig)
		{
			lines[i].sig = sig;
			Work w;
			const bool works = WorkOf(l, w);
			auto at = std::lower_bound(movers.begin(), movers.end(), i);
			const bool did = at != movers.end() && *at == i;
			if (works && !did) movers.insert(at, i);
			if (!works && did) movers.erase(at);
			if (works || did)
				for (int s = 0; s < (int)world.sectors.size(); s++)
					if ((world.sectors[s].moverLine == i || (works && WorksOn(l, w, &Level->sectors[s]))) && FindMover(s)) map.SectorChanged(s);
			if (ReadTele(i)) AroundLine(i);
		}
		const uint8_t flags = FlagsOf(l) | (world.lines[i].flags & LF_TELE);
		if (flags != world.lines[i].flags) { world.lines[i].flags = flags; AroundLine(i); }
	}

	bool Busy(const sector_t *s) const { return s->floordata != nullptr || s->ceilingdata != nullptr; }

	// Its planes as they are now. True: it has no further business and need not be looked at every tic
	bool CheckSector(int i)
	{
		sector_t *s = &Level->sectors[i];
		Track &t = track[i];
		Tac::Sector &o = world.sectors[i];
		if (SignOf(s) != t.now) { ReadSector(i); o.moving = true; t.still = 0; return false; }
		o.moving = false;
		t.still++;
		// Somebody works on it still: a door that waits to close, a lift that waits to go up. For a door and a lift that is what they always
		// do and their ground is built for it. Anything else that has not stirred for ten seconds is taken to stay (a crusher that is stopped).
		bool busy = Busy(s);
		for (F3DFloor *f : s->e->XFloor.ffloors) busy |= f->model != nullptr && Busy(f->model);
		if (busy && (o.mover != MV_NONE || t.still < 350)) return false;
		if (o.moverLine != NONE) CheckLine(o.moverLine);
		if (t.now != t.built)
		{
			t.built = t.now;
			if (t.worked) FindMover(i);
			map.SectorChanged(i);
			// doors and lifts beside it go by its floor and its ceiling
			for (const line_t *l : s->Lines)
			{
				const sector_t *n = l->frontsector == s ? l->backsector : l->frontsector;
				if (n == nullptr || n == s || Busy(n) || world.sectors[n->sectornum].mover == MV_NONE) continue;
				if (FindMover(n->sectornum)) map.SectorChanged(n->sectornum);
			}
			for (int n : teles) if (ReadTele(n)) AroundLine(n);
		}
		return !busy;
	}

	void CheckProp(size_t i)
	{
		Prop &p = world.props[i];
		if (p.r <= 0) return;
		DObject *o = NetworkEntityManager::GetNetworkEntity(props[i].net);
		if (o != nullptr && o->IsKindOf(RUNTIME_CLASS(AActor)))
		{
			AActor *a = static_cast<AActor *>(o);
			if (a->SpawnOrder == props[i].order && (a->flags & MF_SOLID) && !(a->ObjectFlags & OF_EuthanizeMe)
				&& fabs(a->X() - props[i].x) < 1 && fabs(a->Y() - props[i].y) < 1 && fabs(a->Z() - props[i].z) < 1) return;
		}
		// Its entry stays, so nobody's index is wrong, and touches nothing any more.
		const double r = p.r;
		p.r = -4096; p.h = 0;
		map.PropsChanged(p.x, p.y, r);
	}

	// The map keeps its walls where they were when it was read. So a polyobject is a wall where it was then, and no wall there while it
	// rests somewhere else: a door of that kind that has swung open lets one through. That it is a wall where it is now is not known.
	void CheckPolys()
	{
		for (size_t n = 0; n < polys.size() && n < Level->Polyobjects.Size(); n++)
		{
			const FPolyObj &p = Level->Polyobjects[(unsigned)n];
			PolyTrack &t = polys[n];
			const DVector2 at = p.CenterSpot.pos; const double yaw = p.Angle.Degrees();
			if (at != t.at || yaw != t.yaw) { t.at = at; t.yaw = yaw; t.still = 0; continue; }
			if (t.still >= 35 || ++t.still < 35) continue;		// where it rests, not where it passes
			const bool away = (at - t.home).Length() > 1 || fabs(deltaangle(DAngle::fromDeg(yaw), DAngle::fromDeg(t.homeYaw)).Degrees()) > 1;
			if (away == t.away) continue;
			t.away = away;
			for (const line_t *l : p.Linedefs)
			{
				if (l == nullptr || l->Index() < 0 || l->Index() >= (int)world.lines.size()) continue;
				Tac::Line &o = world.lines[l->Index()];
				lines[l->Index()].away = away;
				o.flags = FlagsOf(l);
				o.back = away || l->backsector != nullptr ? o.front : NONE;
				AroundLine(l->Index());
			}
		}
	}

	void Watch(int tic)
	{
		const bool slept = lastTic < tic - 1;	// nobody has watched for a while: everything is looked over once
		if (slept)
		{
			for (int i = 0; i < (int)track.size(); i++) if (SignOf(&Level->sectors[i]) != track[i].now) Heat(i);
			for (int i = 0; i < (int)lines.size(); i++) CheckLine(i);
			for (size_t i = 0; i < props.size(); i++) CheckProp(i);
		}
		// Every floor and ceiling that moves has one of these, and there are seldom more than a few
		auto it = Level->GetThinkerIterator<DSectorEffect>(NAME_None, STAT_SECTOREFFECT);
		while (DSectorEffect *e = it.Next())
		{
			sector_t *s = e->GetSector();
			if (s == nullptr) continue;
			Heat(s->sectornum);
			for (const sector_t *a : s->e->XFloor.attached) if (a != nullptr) Heat(a->sectornum);	// its 3D floors go with it
		}
		// ...and a script can also put one somewhere without
		for (int n = std::min<int>(SECTORS_A_TIC, (int)track.size()); n > 0; n--)
		{
			if (nextSector >= track.size()) nextSector = 0;
			if (!track[nextSector].hot && SignOf(&Level->sectors[(unsigned)nextSector]) != track[nextSector].now) Heat((int)nextSector);
			nextSector++;
		}
		size_t keep = 0;
		for (size_t n = 0; n < hot.size(); n++)
		{
			const int i = hot[n];
			if (CheckSector(i)) track[i].hot = false;
			else hot[keep++] = i;
		}
		hot.resize(keep);

		for (int n = std::min<int>(LINES_A_TIC, (int)lines.size()); n > 0; n--)
		{
			if (nextLine >= lines.size()) nextLine = 0;
			CheckLine((int)nextLine++);
		}
		for (int n = std::min<int>(PROPS_A_TIC, (int)props.size()); n > 0; n--)
		{
			if (nextProp >= props.size()) nextProp = 0;
			CheckProp(nextProp++);
		}
		CheckPolys();
	}

	void DropOldTickets(int tic)
	{
		for (auto it = ways.begin(); it != ways.end();)
			if (tic - it->second > TICKET_TICS) { map.DropWay(it->first); it = ways.erase(it); } else ++it;
		for (auto it = flanks.begin(); it != flanks.end();)
			if (tic - it->second.seen > TICKET_TICS) { map.DropFlank(it->second.core); it = flanks.erase(it); } else ++it;
	}
};

std::unique_ptr<Bridge> TheMap;
int WantUntil = -1;						// maptime

// What a saved game brought back and the map has not been given yet
enum { NOW_CLAIM, NOW_THREAT, NOW_HURT };
struct SavedNow { int what = NOW_CLAIM, team = 0, tic = 0, amount = 0; int64_t who = 0; V3 at; double reach = 0; };
std::vector<SavedNow> Waiting;

void GiveSaved(Tac::Map &m)
{
	for (const SavedNow &s : Waiting)
	{
		if (s.what == NOW_THREAT) { m.AddThreat(s.team, s.at, s.reach, s.amount, s.tic - m.tic); continue; }
		const int cell = m.CellAt(s.at);
		if (cell == NONE) continue;
		if (s.what == NOW_CLAIM) { Claim c; c.team = s.team; c.who = WhoFromSave(s.who); c.cell = cell; c.until = s.tic; if (c.who != 0) m.claims.push_back(c); }
		else if (s.what == NOW_HURT) { Hurt h; h.team = s.team; h.cell = cell; h.tic = s.tic; h.amount = s.amount; m.hurts.push_back(h); }
	}
	Waiting.clear();
}

// The map, when it may be asked: it stands, and it was kept right this tic or the last (in the same tic for whatever thinks,
// one later for what comes after the tic).
Bridge *Live(FLevelLocals *Level = primaryLevel)
{
	return TheMap && Level != nullptr && TheMap->Level == Level && TheMap->map.Ready() && TheMap->lastTic >= Level->maptime - 1 ? TheMap.get() : nullptr;
}

// ---------------------------------------------------------------- questions that are put together over several calls

struct Asked
{
	std::vector<V3> eyes, foes;
	uint32_t keys = 0; bool once = true;	// WayRules
	void WayDone() { eyes.clear(); keys = 0; once = true; }
	void Rules(Body &b) const { b.keys |= keys; b.once = once; }
	std::vector<double> foeEyes; int bare = 0; double laneClear = 0;
	bool lane = false; V3 laneFrom; double laneWide = 0;
	double angleFrom = 0, angleLo = -1, angleHi = 181; int side = 0;
	void SpotDone() { foes.clear(); foeEyes.clear(); bare = 0; laneClear = 0; lane = false; laneWide = 0; angleFrom = 0; angleLo = -1; angleHi = 181; side = 0; }
} Asking;
std::vector<Spot> Found;					// what the last FindSpot of a script found, the best first (SpotGet)

// ---------------------------------------------------------------- to look at

PalEntry AreaColor(int area)
{
	static const PalEntry colors[12] = {
		PalEntry(255, 80, 80), PalEntry(80, 255, 80), PalEntry(90, 130, 255), PalEntry(255, 255, 80), PalEntry(255, 80, 255), PalEntry(80, 255, 255),
		PalEntry(255, 160, 60), PalEntry(160, 80, 255), PalEntry(180, 255, 140), PalEntry(255, 170, 200), PalEntry(140, 140, 140), PalEntry(255, 255, 255) };
	return area < 0 ? PalEntry(60, 60, 60) : colors[unsigned(area) * 5u % 12u];
}

// Particles are this machine's own and nothing in the game looks at them.
void Overlay(Bridge &b, int tic)
{
	const int show = tacmap_show;
	AActor *cam = players[consoleplayer].camera;
	if (show <= 0 || cam == nullptr || cam->Level != b.Level || tic % 8 != 0) return;
	auto dot = [&](const V3 &at, double up, PalEntry color, double size)
	{
		P_SpawnParticle(b.Level, DVector3(at.x, at.y, at.z + up), DVector3(0, 0, 0), DVector3(0, 0, 0), color, 1., 9, size, 0, 0, SPF_FULLBRIGHT);
	};
	const V3 me = ToV3(cam->Pos());
	if (show == 2)
	{
		for (const Gate &g : b.map.gates)
		{
			if (fabs(g.at.x - me.x) > 2048 || fabs(g.at.y - me.y) > 2048) continue;
			const double a = (g.yaw + 90) * M_PI / 180, w = std::clamp(g.width / 2, 8., 512.);
			const PalEntry c = g.kind == LK_WALK ? PalEntry(80, 255, 80) : g.kind == LK_DOOR ? PalEntry(255, 200, 60) : g.kind == LK_LIFT ? PalEntry(80, 160, 255) : PalEntry(255, 80, 80);
			for (int k = 0; k < 5; k++) dot(g.at, 8 + k * 12, c, 6);
			for (int k = 1; k <= 4; k++) for (int s : { -1, 1 }) dot({ g.at.x + cos(a) * w * s * k / 4, g.at.y + sin(a) * w * s * k / 4, g.at.z }, 8, c, 4);
		}
		return;
	}
	const int reach = show == 1 ? 20 : 10;		// cells
	int last = NONE;
	for (int y = -reach; y <= reach; y++) for (int x = -reach; x <= reach; x++)
	{
		const int c = b.map.CellAt({ me.x + x * CELL, me.y + y * CELL, me.z }, CELL * 0.75);
		if (c < 0 || c >= (int)b.map.cells.size() || c == last) continue;
		last = c;
		const V3 at = b.map.At(c);
		if (show == 1) { dot(at, 3, AreaColor(b.map.cells[c].area), 6); continue; }
		if (c >= (int)b.map.cover.size()) continue;
		const Cover &cv = b.map.cover[c];
		for (int k = 0; k < 8; k++)
		{
			const V3 p = { at.x + DX[k] * (k & 1 ? 7 : 10), at.y + DY[k] * (k & 1 ? 7 : 10), at.z };
			if (cv.low >> k & 1) dot(p, 6, PalEntry(255, 255, 80), 3);
			if (cv.corner >> k & 1) dot(p, 18, PalEntry(80, 160, 255), 3);
			if (cv.full >> k & 1) dot(p, 30, PalEntry(255, 80, 80), 3);
		}
	}
}

bool OnMyOwn() { return !netgame && !demoplayback && !demorecording; }	// what one machine's console does must not reach a shared game

} // namespace

//==========================================================================
//
// What the engine calls
//
//==========================================================================

// the level's data is about to go (FLevelLocals::ClearLevelData): the snapshot belongs to it
void TacMap_Reset()
{
	TheMap.reset();
	WantUntil = -1;
	Waiting.clear();
	WhoRows.clear(); WhoByOrder.clear();
	Asking = Asked();
	Found.clear();
}

void TacMap_Tick(FLevelLocals *Level)
{
	if (Level == nullptr || Level != primaryLevel || Level->sectors.Size() == 0 || Level->lines.Size() == 0) return;
	const int tic = Level->maptime;
	if (tacmap_show > 0 && OnMyOwn()) WantUntil = std::max(WantUntil, tic + 1);
	if (WantUntil < tic) return;

	cycle_t clock;
	clock.Reset(); clock.Clock();
	if (!TheMap || TheMap->Level != Level)
	{
		TheMap = std::make_unique<Bridge>();
		TheMap->Snapshot(Level);
		TheMap->map.Begin(&TheMap->world, RunRanges);
		TheMap->lastTic = tic - 1;
		clock.Unclock();
		TheMap->snapshotMS = clock.TimeMS();
		clock.Reset(); clock.Clock();
	}
	Bridge &b = *TheMap;
	if (b.lastTic == tic) return;
	b.Watch(tic);
	b.lastTic = tic;
	b.map.Tick(tic);
	const bool ready = b.map.Ready();
	if (ready && !Waiting.empty()) GiveSaved(b.map);
	if (tic % 35 == 0) b.DropOldTickets(tic);
	clock.Unclock();
	const double ms = clock.TimeMS();
	if (!b.built) { b.tics++; b.buildMS += ms; b.worstMS = std::max(b.worstMS, ms); b.built = ready; }
	else { b.runTics++; b.runMS += ms; b.runWorst = std::max(b.runWorst, ms); }
	if (ready) Overlay(b, tic);
}

// A new key in a save, and none when there is nothing to keep: older saves load and need no new version.
void TacMap_Serialize(FSerializer &arc, FLevelLocals *Level)
{
	if (Level != primaryLevel) return;
	std::vector<SavedNow> list;
	if (arc.isWriting())
	{
		list = Waiting;
		if (TheMap && TheMap->Level == Level)
		{
			const Tac::Map &m = TheMap->map;
			auto alive = [&](int c) { return c >= 0 && c < (int)m.cells.size() && m.cells[c].gx != INT16_MIN; };
			for (const Claim &c : m.claims)
				if (alive(c.cell)) { SavedNow s; s.what = NOW_CLAIM; s.team = c.team; s.tic = c.until; s.who = WhoToSave(c.who); s.at = m.At(c.cell); list.push_back(s); }
			for (const Threat &t : m.threats) { SavedNow s; s.what = NOW_THREAT; s.team = t.team; s.tic = t.until; s.amount = t.amount; s.at = t.at; s.reach = t.reach; list.push_back(s); }
			for (const Hurt &h : m.hurts)
				if (alive(h.cell)) { SavedNow s; s.what = NOW_HURT; s.team = h.team; s.tic = h.tic; s.amount = h.amount; s.at = m.At(h.cell); list.push_back(s); }
		}
		if (list.empty()) return;
	}
	else TacMap_Reset();	// whatever this machine had: everybody begins from what is read now

	if (!arc.BeginArray("tacmap")) return;
	if (arc.isReading()) list.resize(std::min(arc.ArraySize(), 65536u));
	for (SavedNow &s : list)
	{
		if (!arc.BeginObject(nullptr)) continue;
		arc("what", s.what)("team", s.team)("tic", s.tic)("amount", s.amount)("who", s.who)("x", s.at.x)("y", s.at.y)("z", s.at.z)("reach", s.reach);
		arc.EndObject();
	}
	arc.EndArray();
	if (arc.isReading())
	{
		for (SavedNow &s : list) { s.at = Sane3(s.at.x, s.at.y, s.at.z); s.reach = Sane(s.reach); }
		Waiting = std::move(list);
	}
}

//==========================================================================
//
// For C++ (p_tacbridge.h)
//
//==========================================================================

Tac::Map *TacMap_Get(FLevelLocals *Level)
{
	Bridge *b = Predicting() ? nullptr : Live(Level);
	return b != nullptr ? &b->map : nullptr;
}

void TacMap_Want(FLevelLocals *Level)
{
	if (Level != nullptr && Level == primaryLevel && !Predicting()) WantUntil = std::max(WantUntil, Level->maptime + WANT_TICS);
}

Tac::Body TacMap_BodyOf(AActor *who)
{
	Body b;
	if (who == nullptr) return b;
	b.radius = std::max(who->radius, 1.);
	b.height = std::max(who->Height, 1.);
	const bool player = PlayerOf(who) >= 0;
	if (player) b.height = std::max(b.height, who->GetDefault()->Height);	// he may be ducking
	b.step = std::max(who->MaxStepHeight, 0.);
	b.drop = player || (who->flags & (MF_DROPOFF | MF_FLOAT)) ? 100000. : std::max(who->MaxDropOffHeight, 0.);
	// as P_IsBlockedByLine asks it
	b.monster = !((who->flags3 & MF3_NOBLOCKMONST) || ((who->Level->i_compatflags & COMPATF_NOBLOCKFRIENDS) && (who->flags & MF_FRIENDLY)));
	b.doors = player || !(who->flags3 & MF3_ISMONSTER) || (who->flags4 & MF4_CANUSEWALLS);
	b.teleports = !(who->flags2 & MF2_NOTELEPORT);
	if (TheMap && TheMap->Level == who->Level)
	{
		// The engine's own check, for each of the locks on this map. Should there be more than 32 kinds, the last bit is all the others together.
		uint32_t keys = 0; bool rest = TheMap->locks.size() >= 32;
		for (size_t i = 0; i < TheMap->locks.size(); i++)
		{
			const bool has = !!P_CheckKeys(who, TheMap->locks[i], false, true);
			if (i < 31) keys |= has ? 1u << i : 0; else rest = rest && has;
		}
		b.keys = keys | (rest ? 1u << 31 : 0);
	}
	return b;
}

int TacMap_NumberOf(AActor *who)
{
	if (who == nullptr) return 0;
	const int player = PlayerOf(who);
	if (player >= 0) return player + 1;
	if (Predicting() || who->IsClientSide())
	{	// a number given now would be given on this machine only
		const int have = RowOf(who->SpawnOrder, who->GetNetworkID());
		return have >= 0 ? SMAXPLAYERS + 1 + have : 0;
	}
	return RowNumber(who->SpawnOrder, who->GetNetworkID());
}

//==========================================================================
//
// For scripts: wadsrc/static/zscript/tacmap.zs
//
// TICKETS. A way's is the map's own. A flank's is counted here, by the tic, so that one a script remembers from before a load
// is never somebody else's. A flank has its way inside it, not a ticket of its own: FlankInfo hands out the flank's ticket
// with FLANK_WAY added, and everything that takes a way's ticket takes that too. (A way's own are below that bit: they grow
// with the tic, and would reach it after five days on one map.) DropWay of such a one drops the flank.
//
//==========================================================================

static constexpr int FLANK_WAY = 0x40000000;

#define PARAM_V3(v) \
	PARAM_FLOAT(v##_x); PARAM_FLOAT(v##_y); PARAM_FLOAT(v##_z); \
	const V3 v = Sane3(v##_x, v##_y, v##_z)

static const FlankPlan *LookFlank(Bridge *b, int ticket)
{
	if (b == nullptr || Predicting()) return nullptr;	// (looking keeps it, and prediction looks as often as it likes)
	auto it = b->flanks.find(ticket);
	if (it == b->flanks.end()) return nullptr;
	it->second.seen = b->Level->maptime;
	return b->map.GetFlank(it->second.core);
}

static const Way *LookWay(int ticket)
{
	Bridge *b = Live();
	if (b == nullptr || ticket < 0 || Predicting()) return nullptr;
	if (ticket & FLANK_WAY)
	{
		const FlankPlan *f = LookFlank(b, ticket & ~FLANK_WAY);
		return f != nullptr ? &f->way : nullptr;
	}
	auto it = b->ways.find(ticket);
	if (it == b->ways.end()) return nullptr;	// not a script's: what C++ callers ask they drop themselves
	it->second = b->Level->maptime;
	return b->map.GetWay(ticket);
}

DEFINE_ACTION_FUNCTION(_TacMap, Want)
{
	PARAM_PROLOGUE;
	TacMap_Want(primaryLevel);
	return 0;
}

DEFINE_ACTION_FUNCTION(_TacMap, Ready)
{
	PARAM_PROLOGUE;
	ACTION_RETURN_BOOL(Live() != nullptr);
}

DEFINE_ACTION_FUNCTION(_TacMap, Changes)
{
	PARAM_PROLOGUE;
	Bridge *b = Live();
	ACTION_RETURN_INT(b != nullptr ? b->map.version : 0);
}

// ---- ways

DEFINE_ACTION_FUNCTION(_TacMap, AskWay)
{
	PARAM_PROLOGUE;
	PARAM_OBJECT(who, AActor);
	PARAM_V3(to);
	PARAM_INT(mood);
	PARAM_INT(team);
	PARAM_FLOAT(climb);
	PARAM_FLOAT(gap);
	PARAM_FLOAT(nearEnough);
	int ticket = NONE;
	Bridge *b = Live();
	if (b != nullptr && who != nullptr && !Predicting())
	{
		Query q;
		q.from = ToV3(who->Pos()); q.to = to;
		q.body = TacMap_BodyOf(who);
		q.body.climb = std::clamp(Sane(climb), 0., CLIMB); q.body.jump = std::clamp(Sane(gap), 0., GAP);
		Asking.Rules(q.body);
		q.mood = (uint32_t)mood; q.team = team; q.who = TacMap_NumberOf(who);
		q.eyes = Asking.eyes;
		q.near1 = std::max(Sane(nearEnough), 0.);
		ticket = b->map.AskWay(q);
		if (ticket != NONE) b->ways[ticket] = b->Level->maptime;
	}
	if (!Predicting()) Asking.WayDone();
	ACTION_RETURN_INT(ticket);
}

DEFINE_ACTION_FUNCTION(_TacMap, WayEyes)
{
	PARAM_PROLOGUE;
	PARAM_OBJECT(eye, AActor);
	if (eye != nullptr && !Predicting() && Asking.eyes.size() < 8) Asking.eyes.push_back(ToV3(eye->Pos()));
	return 0;
}

// For the next AskWay, AskFlank or Distance: whose keys he has besides his own, and may he work what works a single time
DEFINE_ACTION_FUNCTION(_TacMap, WayRules)
{
	PARAM_PROLOGUE;
	PARAM_OBJECT(keysOf, AActor);
	PARAM_BOOL(once);
	if (Predicting()) return 0;
	Asking.keys = keysOf != nullptr ? TacMap_BodyOf(keysOf).keys : 0;
	Asking.once = once;
	return 0;
}

DEFINE_ACTION_FUNCTION(_TacMap, WayState)
{
	PARAM_PROLOGUE;
	PARAM_INT(ticket);
	const Way *w = LookWay(ticket);
	ACTION_RETURN_INT(w != nullptr ? w->state : WAY_NONE);
}

DEFINE_ACTION_FUNCTION(_TacMap, WaySteps)
{
	PARAM_PROLOGUE;
	PARAM_INT(ticket);
	const Way *w = LookWay(ticket);
	ACTION_RETURN_INT(w != nullptr ? (int)w->steps.size() : 0);
}

DEFINE_ACTION_FUNCTION(_TacMap, WayStep)
{
	PARAM_PROLOGUE;
	PARAM_INT(ticket);
	PARAM_INT(i);
	const Way *w = LookWay(ticket);
	Step s; s.kind = LK_NONE;
	if (w != nullptr && i >= 0 && i < (int)w->steps.size()) s = w->steps[i];
	if (numret > 2) ret[2].SetInt(s.line);
	if (numret > 1) ret[1].SetInt(s.kind);
	if (numret > 0) ret[0].SetVector(ToD(s.at));
	return min(numret, 3);
}

DEFINE_ACTION_FUNCTION(_TacMap, WayLength)
{
	PARAM_PROLOGUE;
	PARAM_INT(ticket);
	const Way *w = LookWay(ticket);
	ACTION_RETURN_FLOAT(w != nullptr ? w->length : 0.);
}

DEFINE_ACTION_FUNCTION(_TacMap, WayPartial)
{
	PARAM_PROLOGUE;
	PARAM_INT(ticket);
	const Way *w = LookWay(ticket);
	ACTION_RETURN_BOOL(w != nullptr && w->partial);
}

static void DropFlankTicket(int ticket)
{
	if (!TheMap || Predicting()) return;
	auto it = TheMap->flanks.find(ticket);
	if (it == TheMap->flanks.end()) return;
	TheMap->map.DropFlank(it->second.core);
	TheMap->flanks.erase(it);
}

DEFINE_ACTION_FUNCTION(_TacMap, DropWay)
{
	PARAM_PROLOGUE;
	PARAM_INT(ticket);
	if (!TheMap || ticket < 0 || Predicting()) return 0;
	if (ticket & FLANK_WAY) DropFlankTicket(ticket & ~FLANK_WAY);
	else if (TheMap->ways.erase(ticket) != 0) TheMap->map.DropWay(ticket);	// only a script's own: C++ callers have theirs in the same map
	return 0;
}

DEFINE_ACTION_FUNCTION(_TacMap, Straight)
{
	PARAM_PROLOGUE;
	PARAM_OBJECT(who, AActor);
	PARAM_V3(from);
	PARAM_V3(to);
	Bridge *b = Live();
	ACTION_RETURN_BOOL(b != nullptr && who != nullptr && b->map.Straight(from, to, TacMap_BodyOf(who), true));
}

DEFINE_ACTION_FUNCTION(_TacMap, Clear)
{
	PARAM_PROLOGUE;
	PARAM_V3(from);
	PARAM_V3(to);
	PARAM_BOOL(shot);
	Bridge *b = Live();
	ACTION_RETURN_BOOL(b != nullptr && b->map.Ray(from, to, shot));
}

DEFINE_ACTION_FUNCTION(_TacMap, Distance)
{
	PARAM_PROLOGUE;
	PARAM_OBJECT(who, AActor);
	PARAM_V3(from);
	PARAM_V3(to);
	Bridge *b = Live();
	int far_ = -1;
	if (b != nullptr && who != nullptr && !Predicting())
	{
		const int a = b->map.AreaAt(from), z = b->map.AreaAt(to);
		const double dx = to.x - from.x, dy = to.y - from.y;
		const int straight = (int)std::min(std::sqrt(dx * dx + dy * dy), double(NOWAY - 1));
		if (a != NONE && a == z) far_ = straight;
		else if (a != NONE && z != NONE)
		{
			Body body = TacMap_BodyOf(who);
			Asking.Rules(body);
			const int d = b->map.AreaDistance(a, z, body, &from, &to);
			if (d < NOWAY) far_ = std::max(d, straight);
		}
	}
	if (!Predicting()) { Asking.keys = 0; Asking.once = true; }	// (not the eyes: they wait for a way)
	ACTION_RETURN_INT(far_);
}

// ---- rooms

DEFINE_ACTION_FUNCTION(_TacMap, AreaAt)
{
	PARAM_PROLOGUE;
	PARAM_V3(p);
	Bridge *b = Live();
	ACTION_RETURN_INT(b != nullptr ? b->map.AreaAt(p) : NONE);
}

DEFINE_ACTION_FUNCTION(_TacMap, AreaInfo)
{
	PARAM_PROLOGUE;
	PARAM_INT(area);
	Bridge *b = Live();
	const bool ok = b != nullptr && area >= 0 && area < (int)b->map.areas.size();
	if (numret > 1) ret[1].SetInt(ok ? (int)b->map.areas[area].gates.size() : 0);
	// a place in it one can stand on: the middle of a ring is not in it
	const int c = ok ? b->map.areas[area].midCell : NONE;
	const bool stands = c >= 0 && c < (int)b->map.cells.size() && b->map.cells[c].gx != INT16_MIN;
	if (numret > 0) ret[0].SetVector(stands ? ToD(b->map.At(c)) : ok ? ToD(b->map.areas[area].mid) : DVector3(0, 0, 0));
	return min(numret, 2);
}

DEFINE_ACTION_FUNCTION(_TacMap, AreaGate)
{
	PARAM_PROLOGUE;
	PARAM_INT(area);
	PARAM_INT(i);
	Bridge *b = Live();
	int gate = NONE;
	if (b != nullptr && area >= 0 && area < (int)b->map.areas.size() && i >= 0 && i < (int)b->map.areas[area].gates.size()) gate = b->map.areas[area].gates[i];
	ACTION_RETURN_INT(gate);
}

DEFINE_ACTION_FUNCTION(_TacMap, GateInfo)
{
	PARAM_PROLOGUE;
	PARAM_INT(gate);
	Bridge *b = Live();
	Gate g; g.kind = LK_NONE;
	if (b != nullptr && gate >= 0 && gate < (int)b->map.gates.size()) g = b->map.gates[gate];
	if (numret > 5) ret[5].SetInt(g.b);
	if (numret > 4) ret[4].SetInt(g.a);
	if (numret > 3) ret[3].SetInt(g.kind);
	if (numret > 2) ret[2].SetFloat(g.width);
	if (numret > 1) ret[1].SetFloat(g.yaw);
	if (numret > 0) ret[0].SetVector(ToD(g.at));
	return min(numret, 6);
}

DEFINE_ACTION_FUNCTION(_TacMap, AreaSees)
{
	PARAM_PROLOGUE;
	PARAM_INT(a);
	PARAM_INT(z);
	Bridge *b = Live();
	const int n = b != nullptr ? (int)b->map.areas.size() : 0;
	ACTION_RETURN_BOOL(a >= 0 && z >= 0 && a < n && z < n && b->map.AreaSees(a, z));
}

// ---- spots

DEFINE_ACTION_FUNCTION(_TacMap, SpotFoe)
{
	PARAM_PROLOGUE;
	PARAM_OBJECT(foe, AActor);
	if (foe != nullptr && !Predicting() && Asking.foes.size() < 8) { Asking.foes.push_back(ToV3(foe->Pos())); Asking.foeEyes.push_back(std::max(foe->Height * 0.75, 8.)); }
	return 0;
}

// ...or a place where nobody is yet
DEFINE_ACTION_FUNCTION(_TacMap, SpotEye)
{
	PARAM_PROLOGUE;
	PARAM_V3(at);
	PARAM_FLOAT(up);
	if (!Predicting() && Asking.foes.size() < 8) { Asking.foes.push_back(at); Asking.foeEyes.push_back(std::clamp(Sane(up), 0., 1024.)); }
	return 0;
}

DEFINE_ACTION_FUNCTION(_TacMap, SpotBare)
{
	PARAM_PROLOGUE;
	PARAM_INT(most);
	if (!Predicting()) Asking.bare = clamp(most, 0, 7);
	return 0;
}

DEFINE_ACTION_FUNCTION(_TacMap, SpotOff)
{
	PARAM_PROLOGUE;
	if (!Predicting()) Asking.SpotDone();
	return 0;
}

DEFINE_ACTION_FUNCTION(_TacMap, SpotLane)
{
	PARAM_PROLOGUE;
	PARAM_V3(from);
	PARAM_FLOAT(wide);
	PARAM_FLOAT(clear);
	if (Predicting()) return 0;
	Asking.lane = true; Asking.laneFrom = from; Asking.laneWide = std::max(Sane(wide), 0.); Asking.laneClear = std::max(Sane(clear), 0.);
	return 0;
}

DEFINE_ACTION_FUNCTION(_TacMap, SpotAngle)
{
	PARAM_PROLOGUE;
	PARAM_FLOAT(from);
	PARAM_FLOAT(lo);
	PARAM_FLOAT(hi);
	PARAM_INT(side);
	if (Predicting()) return 0;
	Asking.angleFrom = std::fmod(Sane(from), 360.); Asking.angleLo = Sane(lo); Asking.angleHi = Sane(hi); Asking.side = clamp(side, -1, 1);
	return 0;
}

DEFINE_ACTION_FUNCTION(_TacMap, FindSpot)
{
	PARAM_PROLOGUE;
	PARAM_OBJECT(who, AActor);
	PARAM_V3(around);
	PARAM_FLOAT(furthest);
	PARAM_INT(want);
	PARAM_V3(aim);
	PARAM_FLOAT(aimLo);
	PARAM_FLOAT(aimHi);
	PARAM_INT(team);
	PARAM_FLOAT(nearest);
	Spot s;
	if (!Predicting())
	{
		Bridge *b = Live();
		Found.clear();
		if (b != nullptr && who != nullptr)
		{
			SpotQuery q;
			q.around = around; q.nearest = std::max(Sane(nearest), 0.); q.furthest = std::max(Sane(furthest), 0.);
			q.body = TacMap_BodyOf(who); q.self = ToV3(who->Pos());
			q.want = (uint32_t)want;
			q.foes = Asking.foes; q.foeEyes = Asking.foeEyes; q.bareMost = Asking.bare;
			q.aim = aim; q.aimLo = Sane(aimLo); q.aimHi = Sane(aimHi);
			q.hasYou = Asking.lane; q.you = Asking.laneFrom; q.fromYou = Asking.laneWide; q.youClear = Asking.laneClear;
			q.angleFrom = Asking.angleFrom; q.angleLo = Asking.angleLo; q.angleHi = Asking.angleHi; q.side = Asking.side;
			q.team = team; q.who = TacMap_NumberOf(who);
			s = b->map.FindSpot(q, &Found);
		}
		Asking.SpotDone();
	}
	if (numret > 3) ret[3].SetVector(ToD(s.ok ? s.peek : V3()));
	if (numret > 2) ret[2].SetInt(s.ok ? s.cover : CV_NONE);
	if (numret > 1) ret[1].SetVector(ToD(s.ok ? s.at : V3()));
	if (numret > 0) ret[0].SetInt(s.ok);
	return min(numret, 4);
}

DEFINE_ACTION_FUNCTION(_TacMap, SpotCount)
{
	PARAM_PROLOGUE;
	ACTION_RETURN_INT((int)Found.size());
}

DEFINE_ACTION_FUNCTION(_TacMap, SpotGet)
{
	PARAM_PROLOGUE;
	PARAM_INT(i);
	const Spot s = i >= 0 && i < (int)Found.size() ? Found[i] : Spot();
	if (numret > 4) ret[4].SetInt(s.sides);
	if (numret > 3) ret[3].SetInt(s.bare);
	if (numret > 2) ret[2].SetVector(ToD(s.peek));
	if (numret > 1) ret[1].SetInt(s.cover);
	if (numret > 0) ret[0].SetVector(ToD(s.at));
	return min(numret, 5);
}

DEFINE_ACTION_FUNCTION(_TacMap, CoverAt)
{
	PARAM_PROLOGUE;
	PARAM_V3(p);
	PARAM_V3(from);
	Bridge *b = Live();
	int cover = CV_NONE;
	const int cell = b != nullptr ? b->map.CellAt(p) : NONE;
	if (cell >= 0 && cell < (int)b->map.cover.size())
	{
		// which of the eight directions, without an arctangent: that one is not the same to the last bit on every machine
		const double dx = from.x - p.x, dy = from.y - p.y, ax = fabs(dx), ay = fabs(dy);
		constexpr double T = 0.41421356237309503;	// tan 22.5
		int k;
		if (ay <= ax * T) k = dx >= 0 ? 0 : 4;
		else if (ax <= ay * T) k = dy >= 0 ? 2 : 6;
		else k = dy >= 0 ? (dx >= 0 ? 1 : 3) : (dx >= 0 ? 7 : 5);
		const Cover &c = b->map.cover[cell];
		cover = (c.low >> k & 1 ? CV_LOW : 0) | (c.corner >> k & 1 ? CV_CORNER : 0) | (c.full >> k & 1 ? CV_FULL : 0);
	}
	ACTION_RETURN_INT(cover);
}

// ---- in by another door

DEFINE_ACTION_FUNCTION(_TacMap, AskFlank)
{
	PARAM_PROLOGUE;
	PARAM_OBJECT(who, AActor);
	PARAM_V3(target);
	PARAM_V3(front);
	PARAM_INT(team);
	PARAM_FLOAT(climb);
	PARAM_FLOAT(gap);
	int ticket = NONE;
	Bridge *b = Live();
	if (b != nullptr && who != nullptr && !Predicting())
	{
		Body body = TacMap_BodyOf(who);
		body.climb = std::clamp(Sane(climb), 0., CLIMB); body.jump = std::clamp(Sane(gap), 0., GAP);
		Asking.Rules(body);
		const int core = b->map.AskFlank(ToV3(who->Pos()), target, front, body, team, TacMap_NumberOf(who), Asking.eyes);
		if (core != NONE)
		{
			ticket = b->lastFlank = std::max(b->lastFlank + 1, (b->Level->maptime & 0xffffff) * 32 + 1);
			b->flanks[ticket] = { core, b->Level->maptime };
		}
	}
	if (!Predicting()) Asking.WayDone();
	ACTION_RETURN_INT(ticket);
}

DEFINE_ACTION_FUNCTION(_TacMap, FlankState)
{
	PARAM_PROLOGUE;
	PARAM_INT(ticket);
	const FlankPlan *f = LookFlank(Live(), ticket);
	ACTION_RETURN_INT(f != nullptr ? f->state : WAY_NONE);
}

DEFINE_ACTION_FUNCTION(_TacMap, FlankInfo)
{
	PARAM_PROLOGUE;
	PARAM_INT(ticket);
	const FlankPlan *f = LookFlank(Live(), ticket);
	const bool ok = f != nullptr && f->ok;
	if (numret > 2) ret[2].SetVector(ok ? ToD(f->at) : DVector3(0, 0, 0));
	if (numret > 1) ret[1].SetInt(ok ? f->gate : NONE);
	if (numret > 0) ret[0].SetInt(ok ? ticket | FLANK_WAY : NONE);
	return min(numret, 3);
}

DEFINE_ACTION_FUNCTION(_TacMap, DropFlank)
{
	PARAM_PROLOGUE;
	PARAM_INT(ticket);
	DropFlankTicket(ticket);
	return 0;
}

// ---- between friends

DEFINE_ACTION_FUNCTION(_TacMap, Claim)
{
	PARAM_PROLOGUE;
	PARAM_OBJECT(who, AActor);
	PARAM_V3(at);
	PARAM_INT(tics);
	PARAM_INT(team);
	Bridge *b = Live();
	ACTION_RETURN_BOOL(b != nullptr && who != nullptr && tics > 0 && !Predicting() && b->map.ClaimSpot(team, TacMap_NumberOf(who), at, tics));
}

DEFINE_ACTION_FUNCTION(_TacMap, Release)
{
	PARAM_PROLOGUE;
	PARAM_OBJECT(who, AActor);
	PARAM_INT(team);
	Bridge *b = Live();
	if (b != nullptr && who != nullptr && !Predicting()) b->map.Release(team, TacMap_NumberOf(who));
	return 0;
}

DEFINE_ACTION_FUNCTION(_TacMap, ClaimedBy)
{
	PARAM_PROLOGUE;
	PARAM_V3(at);
	PARAM_FLOAT(within);
	PARAM_INT(team);
	Bridge *b = Live();
	AActor *who = b != nullptr ? ActorOf(b->Level, b->map.ClaimedBy(team, at, std::max(Sane(within), 0.))) : nullptr;
	ACTION_RETURN_OBJECT(who);
}

DEFINE_ACTION_FUNCTION(_TacMap, Threat)
{
	PARAM_PROLOGUE;
	PARAM_INT(team);
	PARAM_V3(at);
	PARAM_FLOAT(reach);
	PARAM_INT(amount);
	PARAM_INT(tics);
	Bridge *b = Live();
	if (b != nullptr && !Predicting() && amount > 0 && tics > 0) b->map.AddThreat(team, at, std::max(Sane(reach), 0.), std::min(amount, 1000), tics);
	return 0;
}

DEFINE_ACTION_FUNCTION(_TacMap, Hurt)
{
	PARAM_PROLOGUE;
	PARAM_INT(team);
	PARAM_V3(at);
	PARAM_INT(amount);
	Bridge *b = Live();
	if (b != nullptr && !Predicting() && amount > 0) b->map.AddHurt(team, at, std::min(amount, 1000));
	return 0;
}

DEFINE_ACTION_FUNCTION(_TacMap, ThreatAt)
{
	PARAM_PROLOGUE;
	PARAM_INT(team);
	PARAM_V3(p);
	Bridge *b = Live();
	// (not in prediction: it draws on a share of rays a tic that must run out on the same question everywhere)
	const int cell = b != nullptr && !Predicting() ? b->map.CellAt(p) : NONE;
	ACTION_RETURN_INT(cell != NONE ? b->map.ThreatAt(team, cell) : 0);
}

//==========================================================================
//
// Console
//
//==========================================================================

// For trying it without a mod that wants it: awake until the map ends. Alone only (it would be built on this machine and no other).
CCMD(tacmap_want)
{
	if (!OnMyOwn()) { Printf("tacmap_want: not in a netgame or a demo\n"); return; }
	if (gamestate != GS_LEVEL) { Printf("tacmap_want: no map\n"); return; }
	WantUntil = INT_MAX;
}

CCMD(tacmap_info)
{
	if (!TheMap) { Printf("tacmap: nobody wants it, nothing is built (tacmap_want builds it)\n"); return; }
	Bridge &b = *TheMap;
	Tac::Map &m = b.map;
	size_t bytes = m.cells.capacity() * sizeof(Cell) + m.cover.capacity() * sizeof(Cover) + m.fars.capacity() * sizeof(Far1)
		+ (m.farFirst.capacity() + m.farNext.capacity()) * sizeof(int) + m.areas.capacity() * sizeof(Area) + m.gates.capacity() * sizeof(Gate)
		+ b.world.sectors.capacity() * sizeof(Tac::Sector) + b.world.lines.capacity() * sizeof(Tac::Line) + b.world.props.capacity() * sizeof(Prop)
		+ b.track.capacity() * sizeof(Track) + b.lines.capacity() * sizeof(LineTrack);
	for (const Area &a : m.areas) bytes += a.gates.capacity() * sizeof(int);
	int cells = 0, doors = 0, lifts = 0;
	for (const Cell &c : m.cells) cells += c.gx != INT16_MIN;
	for (const Tac::Sector &s : b.world.sectors) { doors += s.mover == MV_DOOR; lifts += s.mover == MV_LIFT; }
	Printf("tacmap: %s, %.0f%%, %s, version %d\n", m.Ready() ? "ready" : "being built", m.Progress() * 100, Live() ? "awake" : "asleep", m.version);
	Printf("tacmap: %d cells, %d links that are no step, %d areas, %d gates, %.1f MB and what the searches keep\n", cells, (int)m.fars.size(), (int)m.areas.size(), (int)m.gates.size(), bytes / 1048576.);
	Printf("tacmap: map of %d sectors, %d lines, %d decorations; %d doors, %d lifts, %d teleporters, %d locks\n", (int)b.world.sectors.size(), (int)b.world.lines.size(), (int)b.world.props.size(), doors, lifts, (int)b.teles.size(), (int)b.locks.size());
	Printf("tacmap: the snapshot %.2f ms, then %d tics, %.2f ms in all, %.2f ms the longest\n", b.snapshotMS, b.tics, b.buildMS, b.worstMS);
	Printf("tacmap: since the last tacmap_info: %d tics, %.3f ms each, %.2f ms the longest; %d chunks, %d links, %d pops, %d rays\n", b.runTics, b.runTics ? b.runMS / b.runTics : 0., b.runWorst, m.costs.chunks, m.costs.links, m.costs.pops, m.costs.rays);
	Printf("tacmap: %d ways and %d flanks asked by scripts, %d claims, %d threats, %d hurts\n", (int)b.ways.size(), (int)b.flanks.size(), (int)m.claims.size(), (int)m.threats.size(), (int)m.hurts.size());
	b.runTics = 0; b.runMS = b.runWorst = 0;
	m.costs = Costs();
}

CCMD(tacmap_hash)
{
	if (!TheMap) { Printf("tacmap: nothing is built\n"); return; }
	Printf("tacmap: tic %d version %d hash %016llx\n", TheMap->lastTic, TheMap->map.version, (unsigned long long)TheMap->map.Hash());
}

// tacmap_check [cells]: is the floor the engine's? A real thing of a player's size is put at that many cells spread over the map, and
// a little beside every other one so that walls and ledges are met too, and the engine's own collision check is asked.
CCMD(tacmap_check)
{
	if (!OnMyOwn()) { Printf("tacmap_check: not in a netgame or a demo, it spawns a thing\n"); return; }
	Bridge *b = Live();
	if (b == nullptr) { Printf("tacmap_check: the map is not ready (tacmap_want, then tacmap_info)\n"); return; }
	const int total = (int)b->map.cells.size();
	const int n = std::min(argv.argc() > 1 ? std::max(atoi(argv[1]), 1) : 2000, total);
	if (n <= 0) { Printf("tacmap_check: no cells\n"); return; }
	FLevelLocals *Level = b->Level;
	const uint32_t spawnindex = Level->spawnindex;
	AActor *mo = Spawn(Level, NAME_MapSpot, DVector3(b->world.minx, b->world.miny, 0), NO_REPLACE);
	if (mo == nullptr) return;
	mo->radius = BODY_R; mo->Height = BODY_H; mo->MaxStepHeight = STEP;
	mo->flags = (mo->flags | MF_SOLID | MF_DROPOFF) & ~MF_PICKUP;
	mo->flags3 |= MF3_NOBLOCKMONST;
	mo->flags8 |= MF8_BLOCKASPLAYER;

	int asked = 0, same = 0, told = 0, skipped = 0;
	for (int i = 0; i < n; i++)
	{
		const int c = int(int64_t(i) * total / n);
		if (b->map.cells[c].gx == INT16_MIN) { skipped++; continue; }
		const V3 at = b->map.At(c);
		V3 p = at;
		if (i & 1) { p.x += DX[(i >> 1) & 7] * 20; p.y += DY[(i >> 1) & 7] * 20; }
		mo->SetOrigin(ToD(p), false);
		FCheckPosition tm;
		bool ok = P_CheckPosition(mo, DVector2(p.x, p.y), tm);
		AActor *by = mo->BlockingMobj;
		if (!ok && by != nullptr && !Bridge::IsProp(by)) { skipped++; continue; }		// a monster stands there: that is not the floor's business
		ok = ok && tm.floorz - at.z <= STEP && tm.ceilingz - tm.floorz >= BODY_H;
		const Tac::Map::Stand s = b->map.StandAt(p.x, p.y, at.z, BODY_R, BODY_H, STEP, true);
		asked++;
		if (ok == s.ok && (!ok || fabs(tm.floorz - s.z) <= 1)) { same++; continue; }
		if (told++ < 10)
			Printf("  %.0f %.0f %.0f (cell %d%s): the engine says %s, floor %.1f ceiling %.1f; the map says %s, floor %.1f ceiling %.1f\n", p.x, p.y, at.z, c, i & 1 ? ", beside it" : "",
				ok ? "yes" : "no", tm.floorz, tm.ceilingz, s.ok ? "yes" : "no", s.z, s.ceil);
	}
	mo->Destroy();
	Level->spawnindex = spawnindex;
	Printf("tacmap_check: %d of %d agree, %.2f%% (%d left out)\n", same, asked, asked ? 100. * same / asked : 0., skipped);
}
