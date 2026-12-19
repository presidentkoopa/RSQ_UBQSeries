// ============================================================================
// RSQ_Miniboss -- THE MAP SET SCANNER (owner 2026-12-19 05:59: "where is our pk3/wad scanner so we can adjust this
// dynamically depending on maps and monsters detected according to an extrapolated baseline and assumed monster set";
// design/ECONOMY.md 9). The series' reward sizes were worked out on Doom II (about 118 monsters a map). The owner's sets
// run from 9 to 750 monsters a map, so a level cost that pays 0.8 player levels a map on Doom II pays twice that on Maps
// of Chaos. This reads the maps the player loaded, before they are played, and says how big the set is against Doom II.
//
//   THE MAPS        every map of the file the current map comes from (mapchain.zs RSQMB_MapOrder.FileOf: one file a set).
//   THE MONSTERS    each map's THINGS lump, read as bytes (Wads.ReadLump: the lump after the map's marker; a pk3's
//                   maps/<name>.wad is a whole WAD whose directory is walked first). Doom format 10 bytes a thing (its
//                   number at byte 6, its flags at byte 8), Hexen format 20 (number at 10, flags at 12). Counted: the 18
//                   stock Doom monster numbers, on the skill being played (the skill's spawn filter), single player.
//                   A UDMF map (TEXTMAP) is not parsed: it is left out of the averages and the report says so.
//   THE MONSTER SET each stock monster's health as this load order spawns it: Actor.GetReplacement of its class; a
//                   replacement that is itself a monster gives its own health. One that is a spawner (Brutal Doom 22,
//                   XMVE) has none, so the ASSUMED SET's table is used: XMVE's expected mix when XMVE is loaded, else
//                   Brutal Doom 22's, else Doom's own (design/econ/monsters.md 3.1; kit.md).
//   THE BASELINE    Doom II MAP01-32 on Ultra-Violence: 3,733 monsters, its count of each type below. Its health is worked
//                   out with the SAME health table, so the scale compares like with like.
//   THE SCALE       (this set's monster health a map) / (Doom II's monster health a map), 0.5 to 4. Written to
//                   rsqmb_set_scale for any mod to read by name. 1.0 on Doom II. RSQ Gun Bonsai VR multiplies its level
//                   costs by it with Expanded Gun Bonsai on (Scale Costs to the Map Set), so a set of big maps does not
//                   level a gun twice as fast as the numbers were sized for.
//   EXTRAPOLATION   a second into each map the monsters really on it are counted (what a spawn multiplier or a script
//                   added is in that count) and the ratio of real health to scanned health is kept as a running mean
//                   ("live" in the report): what the scan under- or over-reads in this load order. It multiplies the
//                   report's forecasts. It is not in the scale (both sides of the scale would carry it).
//   REPORT          netevent rsqmb_scan: the set, the table, the baseline, the scale. rsqmb_scan_debug prints it once a set.
// A Service: one object for the session, every scope (as RSQMB_MapOrder). Rig: design/ECONOMY.md 9.
// ============================================================================

class RSQMB_MapScan : Service
{
	const NTYPES = 18;
	static const int EDNUM[] = { 3004, 9, 65, 3001, 3002, 58, 3006, 3005, 71, 69, 3003, 66, 67, 68, 64, 16, 7, 84 };
	static const String CLS[] = { "ZombieMan", "ShotgunGuy", "ChaingunGuy", "DoomImp", "Demon", "Spectre", "LostSoul", "Cacodemon",
		"PainElemental", "HellKnight", "BaronOfHell", "Revenant", "Fatso", "Arachnotron", "Archvile", "Cyberdemon", "SpiderMastermind", "WolfensteinSS" };
	// spawn health by assumed set: Doom, Brutal Doom 22 (actors/Enemies), Brutal Doom 22 + XMVE's expected mix
	static const double H_DOOM[] = { 20, 30, 70, 60, 150, 150, 100, 400, 400, 500, 1000, 300, 600, 500, 700, 4000, 3000, 50 };
	static const double H_BD22[] = { 40, 40, 80, 80, 200, 200, 100, 400, 400, 500, 1200, 250, 600, 750, 700, 5000, 4000, 50 };
	static const double H_XMVE[] = { 44.5, 49.6, 101.6, 93.1, 239.6, 200, 100, 427, 423, 679, 1216, 304, 779, 709, 802, 5303, 4652, 50 };
	// Doom II MAP01-32, Ultra-Violence, single player: how many of each type (doom2.wad's THINGS, counted 2026-12-19)
	static const int BASE_D2[] = { 290, 483, 273, 1223, 331, 175, 197, 188, 64, 75, 31, 90, 66, 64, 17, 5, 5, 156 };
	const BASE_MAPS = 32;
	const BASE_MON = 3733;

	private int builtFile;          // the file the scan was made for (0: none yet; file numbers start at 0, so +1)
	private int builtFilter;
	Array<String> nm;               // the set's maps, in the game's own order of LevelInfo
	Array<int> mon;                 // monsters counted (-1: not readable: UDMF or no THINGS)
	Array<double> hp;               // their health under the assumed set
	double typeHP[NTYPES];
	String setName;                 // "Doom", "Brutal Doom 22", "Brutal Doom 22 + XMVE", or "the loaded monsters"
	int ownHealth;                  // types whose replacement is a monster with its own health
	int readMaps;
	double setMon, setHP, baseHP, scale;
	double liveSum; int liveN;      // extrapolation: real / scanned health, maps played this session
	String liveMap;

	static clearscope RSQMB_MapScan Get() { return RSQMB_MapScan(Service.Find("RSQMB_MapScan")); }

	static clearscope int U16(String d, int at) { return d.ByteAt(at) | (d.ByteAt(at + 1) << 8); }
	static clearscope int U32(String d, int at) { return d.ByteAt(at) | (d.ByteAt(at + 1) << 8) | (d.ByteAt(at + 2) << 16) | (d.ByteAt(at + 3) << 24); }

	// the Doom-format skill bit (1 easy, 2 medium, 4 hard) the skill being played spawns
	static clearscope int SkillBit()
	{
		int f = G_SkillPropertyInt(SKILLP_SpawnFilter);
		if (f & 24) return 4;
		if (f & 4) return 2;
		if (f & 3) return 1;
		return 4;
	}

	// ---- the monster set: each type's health as this load order spawns it
	clearscope void ReadSet()
	{
		String x1 = "Annihilator", b1 = "BrutalWeapon";
		class<Actor> xm = x1, bd = b1;
		String assumed = xm ? "Brutal Doom 22 + XMVE" : (bd ? "Brutal Doom 22" : "Doom");
		ownHealth = 0;
		for (int i = 0; i < NTYPES; i++)
		{
			double h = xm ? H_XMVE[i] : (bd ? H_BD22[i] : H_DOOM[i]);
			class<Actor> c = CLS[i];
			if (c)
			{
				let r = Actor.GetReplacement(c);
				if (r)
				{
					let def = GetDefaultByType(r);
					// a replacement that is a monster itself carries the health; a spawner does not (the table stands)
					if (def && def.bIsMonster && def.health > 0) { h = def.health; ownHealth++; }
				}
			}
			typeHP[i] = h;
		}
		setName = assumed;
	}

	// ---- one map: (monsters, health) from its THINGS; -1 when it cannot be read
	clearscope int, double ScanMap(String m, int bit)
	{
		String data = "";
		int at = 0, len = 0;
		bool hexen = false;
		int l = Wads.CheckNumForFullName("maps/" .. m .. ".wad");
		if (l >= 0)
		{
			// a WAD inside a pk3: its directory
			data = Wads.ReadLump(l);
			if (data.Length() < 12) return -1, 0;
			int n = U32(data, 4), dir = U32(data, 8);
			bool found = false;
			for (int i = 0; i < n && dir + 16 * i + 16 <= data.Length(); i++)
			{
				int e = dir + 16 * i;
				String nme = "";
				for (int k = 0; k < 8; k++) { int ch = data.ByteAt(e + 8 + k); if (!ch) break; nme.AppendCharacter(ch); }
				nme = nme.MakeUpper();
				if (nme == "THINGS" && !found) { at = U32(data, e); len = U32(data, e + 4); found = true; }
				else if (nme == "BEHAVIOR") hexen = true;
				else if (nme == "TEXTMAP") return -1, 0;
			}
			if (!found) return -1, 0;
		}
		else
		{
			l = Wads.CheckNumForName(m, Wads.ns_global);
			if (l < 0 || l + 1 >= Wads.GetNumLumps()) return -1, 0;
			String n1 = Wads.GetLumpName(l + 1).MakeUpper();
			if (n1 != "THINGS") return -1, 0;
			data = Wads.ReadLump(l + 1);
			len = data.Length();
			for (int k = 2; k <= 11 && l + k < Wads.GetNumLumps(); k++)
				if (Wads.GetLumpName(l + k).MakeUpper() == "BEHAVIOR") { hexen = true; break; }
		}
		int rec = hexen ? 20 : 10;
		int count = 0;
		double health = 0;
		for (int p = at; p + rec <= at + len && p + rec <= data.Length(); p += rec)
		{
			int typ = U16(data, p + (hexen ? 10 : 6)), fl = U16(data, p + (hexen ? 12 : 8));
			if (!(fl & bit)) continue;
			if (hexen ? !(fl & 256) : (fl & 16) != 0) continue;   // single player
			for (int t = 0; t < NTYPES; t++) if (EDNUM[t] == typ) { count++; health += typeHP[t]; break; }
		}
		return count, health;
	}

	// ---- the set the current map belongs to (once a file and skill)
	clearscope void Ensure()
	{
		int file = RSQMB_MapOrder.FileOf(level.MapName) + 1;
		int bit = SkillBit();
		if (builtFile == file && builtFilter == bit && nm.Size() > 0) return;
		builtFile = file; builtFilter = bit;
		nm.Clear(); mon.Clear(); hp.Clear();
		ReadSet();
		setMon = 0; setHP = 0; readMaps = 0;
		int n = LevelInfo.GetLevelInfoCount();
		for (int i = 0; i < n; i++)
		{
			let li = LevelInfo.GetLevelInfo(i);
			if (!li) continue;
			String m = li.MapName.MakeUpper();
			if (m == "" || nm.Find(m) < nm.Size() || !LevelInfo.MapExists(m)) continue;
			if (RSQMB_MapOrder.FileOf(m) + 1 != file) continue;
			int c; double h;
			[c, h] = ScanMap(m, bit);
			nm.Push(m); mon.Push(c); hp.Push(h);
			if (c >= 0) { readMaps++; setMon += c; setHP += h; }
		}
		baseHP = 0;
		for (int t = 0; t < NTYPES; t++) baseHP += BASE_D2[t] * typeHP[t];
		baseHP /= BASE_MAPS;
		// (0.25 to 10 since 2026-12-19 06:55, owner: "some mappacks have several hundred per map": at 0.5 to 4 a pack of
		// 600 monsters a map read as 470)
		scale = (readMaps > 0 && baseHP > 0) ? clamp((setHP / readMaps) / baseHP, 0.25, 10.0) : 1.0;
	}

	// ---- MINIBOSSES BY THE PACK (owner 2026-12-19 06:53-06:57: "i'm willing to offer a second or third chance to fight a
	// miniboss per map ... remember not all mappacks have 32 maps ... some mappacks have several hundred per map ... so it
	// needs to be dynamic"). Monster color climbs to Red over the pack's length whatever that length is, while the
	// player's power (a kiosk, a gun level, a gold fountain) comes a fight; one fight a map gives a 9-map pack 9 of them
	// against Doom II's 30. So: ONE MINIBOSS EVERY N MONSTERS, N = the pack's monsters / Fights a Map Pack (30), kept
	// between Fewest (60) and Most (250) Monsters a Fight; a map holds its own monsters / N of them, at least 1, at most
	// Most Minibosses a Map (5). The pack's monsters: the scan's count (an unread map counts as the average) x the
	// live / scanned ratio of the maps played; with nothing readable ahead (UDMF, custom monsters), every map of the pack
	// is taken to be like the one being played. Gold needs no change: it comes a fight (the fountain), not a monster.
	static clearscope double Cv(String n, double d) { let c = CVar.FindCVar(n); return c ? c.GetFloat() : d; }
	clearscope double PackMonsters()
	{
		Ensure();
		if (readMaps > 0) return setMon / readMaps * nm.Size() * Live();
		int maps = nm.Size();
		let mo = RSQMB_MapOrder.Get();
		if (mo) { int i, n; [i, n] = mo.Where(level.MapName); if (n > 0) maps = n; }
		if (maps <= 0) maps = BASE_MAPS;
		return double(max(level.total_monsters, 1)) * maps;
	}
	clearscope double FightEvery()
	{
		double lo = clamp(Cv("rsqmb_bf_space_min", 60), 10, 2000), hi = max(lo, Cv("rsqmb_bf_space_max", 250));
		return clamp(PackMonsters() / clamp(Cv("rsqmb_bf_pack_fights", 30), 5, 200), lo, hi);
	}
	clearscope int FightsFor(double monsters)
	{
		return clamp(int(monsters / FightEvery() + 0.5), 1, clamp(int(Cv("rsqmb_bf_dyn_cap", 5)), 1, 10));
	}
	// the map being played, by its live count (what Brutal Doom, XMVE and a spawn adjuster really put there)
	clearscope int MapFights() { return FightsFor(level.total_monsters); }
	// the whole pack, by the scan (an unread map: the average)
	clearscope int PackFights()
	{
		Ensure();
		if (readMaps <= 0) return FightsFor(level.total_monsters) * max(nm.Size(), 1);
		int f = 0;
		for (int i = 0; i < nm.Size(); i++) f += FightsFor((mon[i] >= 0 ? mon[i] : setMon / readMaps) * Live());
		return f;
	}

	clearscope double Live() const { return liveN > 0 ? liveSum / liveN : 1.0; }
	clearscope int Index(String m) const { int k = nm.Find(m.MakeUpper()); return k < nm.Size() ? k : -1; }

	clearscope void Report()
	{
		Ensure();
		Console.Printf("RSQMB scan: %d maps in this set (%d read), skill bit %d, monster set: %s (%d of %d types by their own health)", nm.Size(), readMaps, builtFilter, setName, ownHealth, NTYPES);
		for (int i = 0; i < nm.Size(); i++)
		{
			if (mon[i] < 0) Console.Printf("RSQMB scan:   %-8s not read (UDMF or no THINGS)", nm[i]);
			else Console.Printf("RSQMB scan:   %-8s %4d monsters  %7.0f health  (forecast on the map %7.0f)", nm[i], mon[i], hp[i], hp[i] * Live());
		}
		Console.Printf("RSQMB scan: this set %.0f monsters, %.0f health a map; Doom II %.1f monsters, %.0f health a map (same health table); SCALE x%.2f; live / scanned x%.2f over %d map(s)",
			readMaps > 0 ? setMon / readMaps : 0, readMaps > 0 ? setHP / readMaps : 0, double(BASE_MON) / BASE_MAPS, baseHP, scale, Live(), liveN);
		Console.Printf("RSQMB scan: minibosses: the pack holds %.0f monsters, one every %.0f; this map (%d monsters) holds %d; the pack %d in all", PackMonsters(), FightEvery(), level.total_monsters, MapFights(), PackFights());
		String per = "";
		for (int i = 0; i < nm.Size(); i++) per = per .. String.Format("%d ", FightsFor((mon[i] >= 0 ? mon[i] : (readMaps > 0 ? setMon / readMaps : level.total_monsters)) * Live()));
		Console.Printf("RSQMB scan: minibosses a map, in the pack's order: %s", per);
	}
}

// runs the scan at a map's start, writes the scale, and takes the live count a second in
class RSQMB_MapScanRun : EventHandler
{
	bool counted;
	static bool On() { let c = CVar.FindCVar("rsqmb_scan"); return !c || c.GetBool(); }

	override void WorldLoaded(WorldEvent e)
	{
		counted = false;
		let sc = RSQMB_MapScan.Get();
		let scv = CVar.FindCVar("rsqmb_set_scale");
		if (!sc || !On()) { if (scv) scv.SetFloat(1.0); return; }
		sc.Ensure();
		if (scv) scv.SetFloat(sc.scale);
		let dbg = CVar.FindCVar("rsqmb_scan_debug");
		if (dbg && dbg.GetBool()) sc.Report();
	}

	override void WorldTick()
	{
		if (counted || level.maptime < 35) return;
		counted = true;
		let sc = RSQMB_MapScan.Get();
		if (!sc || !On()) return;
		// told once a map, and only when it holds more than one (Minibosses by the Map Pack)
		let dyn = CVar.FindCVar("rsqmb_bf_dynamic"); let bon = CVar.FindCVar("rsqmb_enabled");
		if ((!dyn || dyn.GetBool()) && (!bon || bon.GetBool()) && !(level.MapName ~== "RSQCLASS") && sc.MapFights() > 1)
			Console.Printf("This map holds %d minibosses.", sc.MapFights());
		if (sc.liveMap ~== level.MapName) return;
		int k = sc.Index(level.MapName);
		if (k < 0 || sc.mon[k] <= 0 || sc.hp[k] <= 0) return;
		double real = 0;
		let it = ThinkerIterator.Create("Actor");
		Actor a;
		while (a = Actor(it.Next())) if (a.bIsMonster && a.bCOUNTKILL && a.health > 0 && !a.bFRIENDLY) real += a.SpawnHealth();
		if (real <= 0) return;
		sc.liveMap = level.MapName;
		sc.liveSum += real / sc.hp[k];
		sc.liveN++;
		let dbg = CVar.FindCVar("rsqmb_scan_debug");
		if (dbg && dbg.GetBool()) Console.Printf("RSQMB scan: %s live %.0f health against %.0f scanned (x%.2f); running x%.2f over %d map(s)", level.MapName, real, sc.hp[k], real / sc.hp[k], sc.Live(), sc.liveN);
	}

	override void NetworkProcess(ConsoleEvent e)
	{
		if (!(e.Name ~== "rsqmb_scan")) return;
		let sc = RSQMB_MapScan.Get();
		if (sc) sc.Report();
	}
}
