// RSQ_ArcadeSystems -- SOMEBODY ELSE'S BODY AT A GAME (the owner, 2026-12-25: his yes to RSQ Companion's Rip playing the break room's games).
//
// Every game's players have a head of their own already (hockey.zs Think, pool.zs Shooter), and a monster at the table is only a picture put where that head says. So
// a body from another mod need not know the game: it takes a SEAT, the game's head plays, and it stands where it is told and keeps its hands on what it is given.
// The monster of that place makes room as it does for the player.
//
// ASKED BY NAME (nothing links): let it = ServiceIterator.Find("RSQAS_SeatService"). stringArg is the game: "hockey" or "pool"; intArg the seat, 0 or 1.
//   GetInt "his"      which seat the player has, -1 none
//   GetInt "free"     1: a body can take that seat now
//   GetInt "sit"      objectArg = who. 1: it is his
//   GetInt "up"       he gives it back
//   GetInt "mine"     objectArg = who. 1 while he still has it (the player may take it from him, the room may be laid out again)
//   GetInt "hands"    what his hands do: 1 the right one is on something, 2 the left one too, 4 it is a stick through the right one, 8 he is bent to a shot
//   GetInt "news"     once each: 0 nothing, 1 his point, 2 the other's, 3 he has won, 4 he has lost
//   GetInt "busy"     doubleArg tics: he is about something else, no new game so long
//   GetObject "stand" an unseen thing where he should stand, its angle the way he faces; "hand0", "hand1" where his hands go, angle and pitch along a stick;
//                     "look" what he watches
// These things are the room's own and are in no savegame: after a load they are gone, and he sits down again if he likes.
class RSQAS_SeatMark : Actor { Default { +NOINTERACTION +NOBLOCKMAP +NOGRAVITY +DONTSPLASH +NOSAVEGAME Radius 1; Height 1; } States { Spawn: TNT1 A -1; Stop; } }

class RSQAS_Seat play
{
	Actor who, stand, hold[2], look;
	int hands, news, busy;
	static RSQAS_Seat Make(RSQAS_Toy t, Actor a, Vector3 at, double facing)
	{
		let s = new("RSQAS_Seat");
		s.who = a;
		s.stand = t.Put("RSQAS_SeatMark", at, facing);
		for (int i = 0; i < 2; i++) s.hold[i] = t.Put("RSQAS_SeatMark", at, facing);
		return s;
	}
	bool There() { return who && who.health > 0; }
	bool Here(double near = 16) { return who && stand && (who.pos.xy - stand.pos.xy).Length() < near; }
	void Place(Vector3 at, double facing) { if (stand) { stand.SetOrigin(at, false); stand.angle = facing; } }
	void Lead(int i, Vector3 at, double a = 0, double p = 0) { if (hold[i]) { hold[i].SetOrigin(at, false); hold[i].angle = a; hold[i].pitch = p; } }
	void Gone() { if (stand) stand.Destroy(); for (int i = 0; i < 2; i++) if (hold[i]) hold[i].Destroy(); who = null; }
}

class RSQAS_SeatService : Service
{
	static RSQAS_Toy Game1(String nm)
	{
		let r = RSQAS_Toys(EventHandler.Find("RSQAS_Toys"));
		if (!r || !r.up) return null;
		for (int i = 0; i < r.toys.Size(); i++)
		{
			if (nm ~== "hockey") { let g = RSQAS_HockeyToy(r.toys[i]); if (g) return g; }
			else if (nm ~== "pool") { let g = RSQAS_PoolToy(r.toys[i]); if (g) return g; }
		}
		return null;
	}
	override int GetInt(String request, String stringArg, int intArg, double doubleArg, Object objectArg, Name nameArg)
	{
		let t = Game1(stringArg);
		if (request == "his") return t ? t.HisSeat() : -1;
		if (!t || intArg < 0 || intArg > 1) return 0;
		if (request == "free") return t.SeatFree(intArg) ? 1 : 0;
		if (request == "sit") { let a = Actor(objectArg); return a && t.SeatFree(intArg) && t.SitDown(intArg, a) ? 1 : 0; }
		let g = t.sitter[intArg];
		if (!g) return 0;
		if (request == "mine") return g.who == objectArg ? 1 : 0;
		if (request == "up") { t.StandUp(intArg); return 1; }
		if (request == "hands") return g.hands;
		if (request == "news") { int n = g.news; g.news = 0; return n; }
		if (request == "busy") { g.busy = clamp(int(doubleArg), 0, 350); return 1; }
		return 0;
	}
	override Object GetObject(String request, String stringArg, int intArg, double doubleArg, Object objectArg, Name nameArg)
	{
		let t = Game1(stringArg);
		if (!t || intArg < 0 || intArg > 1 || !t.sitter[intArg]) return null;
		let g = t.sitter[intArg];
		if (request == "stand") return g.stand;
		if (request == "hand0") return g.hold[0];
		if (request == "hand1") return g.hold[1];
		if (request == "look") return g.look;
		return null;
	}
}
