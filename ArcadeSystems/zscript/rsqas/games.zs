// RSQ_ArcadeSystems -- WHICH GAME IS IT (owner 2026-12-24 15:06: "our arcade doom needs to load with doom 1", "missing textures n shit in break room"; 15:07: he sent TNT, Plutonia, Heretic and Hexen too).
// The room was made on Doom 2. What another game has not is asked for here, and nowhere else:
//   Here()       a guest, by Doom's name for it: in Heretic and Hexen one of their own monsters sits in its place
//   Monster()    what a thing's number on a map stands for, and Item(), Key(), Boss()
//   Card()       the run is kept for each game by itself: a route of Doom 2's maps means nothing to Doom 1
//   RSQAS_MapPic the room's floor lamps and the title's dead, which are things on our maps: Doom 2's, where the game has their pictures
class RSQAS_Game play
{
	enum EGame { DOOM, HERETIC, HEXEN };
	static clearscope int Which() { return gameinfo.gametype & GAME_Heretic ? HERETIC : gameinfo.gametype & GAME_Hexen ? HEXEN : DOOM; }

	static clearscope String Card()
	{
		int g = Which();
		if (g) return g == HERETIC ? "rsqas_card_heretic" : "rsqas_card_hexen";
		if (Wads.CheckNumForName("E1M1", Wads.ns_global) >= 0 && Wads.CheckNumForName("MAP01", Wads.ns_global) < 0) return "rsqas_card_doom1";
		if (Wads.CheckNumForName("REDTNT2", Wads.ns_global) >= 0) return "rsqas_card_tnt";
		if (Wads.CheckNumForName("CAMO1", Wads.ns_global) >= 0) return "rsqas_card_plutonia";
		return "rsqas_card";
	}

	static clearscope String Here(String k)
	{
		int g = Which();
		if (!g) return k;
		static const String D[] = { "ZombieMan", "ShotgunGuy", "ChaingunGuy", "DoomImp", "Demon", "Spectre", "LostSoul", "Cacodemon", "PainElemental",
			"HellKnight", "BaronOfHell", "Revenant", "Fatso", "Arachnotron", "Archvile", "Cyberdemon", "SpiderMastermind", "WolfensteinSS" };
		static const String H[] = { "Mummy", "MummyLeader", "Knight", "HereticImp", "Clink", "MummyGhost", "HereticImpLeader", "Ironlich", "Wizard",
			"Knight", "Beast", "Snake", "Beast", "Clink", "Wizard", "Minotaur", "Sorcerer1", "MummyLeader" };
		static const String X[] = { "Ettin", "Centaur", "CentaurLeader", "FireDemon", "Demon1", "Demon2", "FireDemon", "Bishop", "Bishop",
			"Centaur", "CentaurLeader", "Wraith", "Ettin", "Demon2", "IceGuy", "Heresiarch", "Heresiarch", "Ettin" };
		for (int i = 0; i < D.Size(); i++) if (D[i] ~== k) return g == HERETIC ? H[i] : X[i];
		return k;
	}
	// which of Doom's eighteen a monster of another game sits in for, -1 none
	static int SitsFor(String k)
	{
		for (int i = 0; i < RSQAS_Bestiary.FAMS; i++) if (Here(RSQAS_Bestiary.Vanilla(i)) ~== k) return i;
		return -1;
	}

	// the numbers are the engine's own lists (its mapinfo/heretic.txt, hexen.txt)
	static clearscope String Monster(int num)
	{
		static const int hn[] = { 68, 45, 69, 46, 66, 5, 64, 65, 90, 92, 15, 70, 6, 9, 7 };
		static const String hc[] = { "Mummy", "MummyLeader", "MummyGhost", "MummyLeaderGhost", "HereticImp", "HereticImpLeader", "Knight", "KnightGhost", "Clink", "Snake", "Wizard", "Beast", "Ironlich", "Minotaur", "Sorcerer1" };
		static const int xn[] = { 10030, 107, 115, 31, 8080, 10060, 8020, 114, 121, 120, 34, 10011, 254, 10100, 10101, 10102, 10080, 10200 };
		static const String xc[] = { "Ettin", "Centaur", "CentaurLeader", "Demon1", "Demon2", "FireDemon", "IceGuy", "Bishop", "Serpent", "SerpentLeader", "Wraith", "WraithBuried", "Dragon", "FighterBoss", "ClericBoss", "MageBoss", "Heresiarch", "Korax" };
		if (Which() == HERETIC) { for (int i = 0; i < hn.Size(); i++) if (hn[i] == num) return hc[i]; }
		else for (int i = 0; i < xn.Size(); i++) if (xn[i] == num) return xc[i];
		return "";
	}
	static clearscope bool Item(int num)
	{
		static const int h[] = { 8, 10, 12, 13, 16, 18, 19, 20, 21, 22, 23, 30, 31, 32, 33, 34, 35, 36, 53, 54, 55, 75, 81, 82, 83, 84, 85, 86, 2001, 2002, 2003, 2004, 2005 };
		static const int x[] = { 10, 12, 13, 16, 18, 19, 20, 21, 22, 23, 30, 32, 33, 36, 53, 81, 82, 83, 84, 86, 122, 123, 124, 8000, 8002, 8003, 8004, 8005, 8006, 8007, 8008, 8009, 8010, 8040, 8041, 10040, 10110, 10120 };
		if (Which() == HERETIC) { for (int i = 0; i < h.Size(); i++) if (h[i] == num) return true; }
		else for (int i = 0; i < x.Size(); i++) if (x[i] == num) return true;
		return false;
	}
	// what is marked on a map's drawing: 0 the start, 2 a blue key, 3 a yellow, 4 a red (Heretic's green). -1 nothing
	static clearscope int Mark(int num)
	{
		if (num == 1) return 0;
		int g = Which();
		if (g == HERETIC) return num == 79 ? 2 : num == 80 ? 3 : num == 73 ? 4 : -1;
		if (g == HEXEN) return num >= 8030 && num <= 8039 || num == 8200 ? 3 : -1;
		return num == 5 || num == 40 ? 2 : num == 6 || num == 39 ? 3 : num == 13 || num == 38 ? 4 : -1;
	}
	// one of the games' last bosses: its health, 0 for anything else
	static clearscope int Boss(int num)
	{
		int g = Which();
		if (g == HERETIC) return num == 7 ? 5500 : num == 9 ? 3000 : 0;
		if (g == HEXEN) return num == 10200 || num == 10080 ? 5000 : num == 254 ? 640 : num >= 10100 && num <= 10102 ? 800 : 0;
		return num == 16 ? 4000 : num == 7 ? 3000 : 0;
	}
	static clearscope bool Brain(int num) { return !Which() && (num == 88 || num == 89); }
}

// THINGS ON OUR OWN MAPS (MAPINFO.txt gives it its number; its first argument says which)
class RSQAS_MapPic : Actor
{
	Default { Radius 1; Height 1; +NOINTERACTION +NOBLOCKMAP +DONTSPLASH }
	States { Spawn: TNT1 A -1; Stop; }
	override void PostBeginPlay()
	{
		Super.PostBeginPlay();
		static const String WHAT[] = { "TechLamp", "TechLamp2", "DeadMarine", "DeadZombieMan", "DeadShotgunGuy", "DeadDoomImp", "DeadDemon", "DeadCacodemon", "GibbedMarine", "GibbedMarineExtra", "Gibs", "ColonGibs", "SmallBloodPool", "BrainStem" };
		int k = clamp(args[0], 0, WHAT.Size() - 1);
		String c = WHAT[k];
		Actor a;
		if (!RSQAS_Game.Which() && RSQAS_Toy.ItemPic(c).IsValid()) { a = Spawn(c, pos, ALLOW_REPLACE); if (a) a.angle = angle; }
		else if (k < 2)                         // the Forge's own lamp (tools/arcade/forge/bath.py stand)
		{
			let s = Spawn("RSQAS_LampPost", pos, NO_REPLACE);
			if (s) { a = Spawn("RSQAS_LampStand", pos, NO_REPLACE); if (a) a.angle = angle + 45; a = Spawn("RSQAS_LampStandLit", pos, NO_REPLACE); }
		}
		Destroy();
	}
}
class RSQAS_LampStand : RSQAS_Prop { Default { -NOSAVEGAME } }
class RSQAS_LampStandLit : RSQAS_Prop { Default { -NOSAVEGAME } }
class RSQAS_LampPost : Actor { Default { Radius 10; Height 72; +SOLID } States { Spawn: TNT1 A -1; Stop; } }       // what he bumps into, as Doom's own

// A STATE'S PICTURE, or none when the game has it not. Asked for a sprite it lacks the engine says yes and gives a picture from the top of its list (measured 2026-12-24 on Doom 1: a hell knight
// was "TNT1A0", a tech lamp's second frame a piece of somebody else), so every one that asked was fooled. This sprite is in no game: what the engine gives for it at the same frame is that wrong one
class RSQAS_NoPic : Actor { States { Spawn: RQNP A -1; Stop; } }
class RSQAS_Pic play
{
	static clearscope TextureID, bool, Vector2 Of(State st, int rot)
	{
		TextureID x, none; bool f; Vector2 sc;
		if (!st) return none, false, (1, 1);
		[x, f, sc] = st.GetSpriteTexture(rot);
		if (!x.IsValid()) return none, false, (1, 1);
		State no = GetDefaultByType("RSQAS_NoPic").SpawnState;
		TextureID bad = no.GetSpriteTexture(rot, 0, (0, 0), no.sprite, st.Frame);
		if (x == bad) return none, false, (1, 1);
		return x, f, sc;
	}
}
