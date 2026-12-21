// ============================================================================
// RSQ_Miniboss -- THE MAP SET SCANNER (owner 2026-12-19 05:59: "where is our pk3/wad scanner so we can adjust this
// dynamically depending on maps and monsters detected according to an extrapolated baseline and assumed monster set";
// design/ECONOMY.md 9). The series' reward sizes were worked out on Doom II (about 118 monsters a map). The owner's sets
// run from 9 to 750 monsters a map, so a level cost that pays 0.8 player levels a map on Doom II pays twice that on Maps
// of Chaos. This reads the maps the player loaded, before they are played, and says how big the set is against Doom II.
//
//   THE MAPS        the current map's SET as the game plays it (mapchain.zs RSQMB_MapOrder: its chain of next maps, a
//                   game's episodes together, its secret maps). A map on no chain (a hub's map, a single map) is a set
//                   of one. (Until 2026-12-19 07:40 it was every map of the file: a Compendium of 1,047 maps was read
//                   whole at the first map, and its megawads were averaged into one.)
//   THE MONSTERS    each map's THINGS lump, read as bytes (Wads.ReadLump: the lump after the map's marker; a pk3's
//                   maps/<name>.wad is a whole WAD whose directory is walked first). Doom format 10 bytes a thing (its
//                   number at byte 6, its flags at byte 8), Hexen format 20 (number at 10, flags at 12). Counted: the 18
//                   stock Doom monster numbers, on the skill being played (the skill's spawn filter), single player.
//                   A UDMF map (TEXTMAP: text, one "thing { type = N; skill4 = true; single = true; ... }" a thing)
//                   is read too (2026-12-19 07:40: 10 of the owner's 69 highlighted packs are UDMF).
//   WHAT IT CANNOT  a monster the pack brings under its own editor number (the engine does not give scripts the number
//   READ AHEAD      -> class table). Those maps read low, and LEARNED AS YOU PLAY makes it up: a second into each map
//                   the monsters really on it are counted, and the maps not played yet are forecast by the ratio of
//                   real to scanned over the maps played (or, with nothing readable, by the played maps' average).
//   THE MONSTER SET each stock monster's health as this load order spawns it: Actor.GetReplacement of its class; a
//                   replacement that is itself a monster gives its own health. One that is a spawner (Brutal Doom 22,
//                   XMVE) has none, so the ASSUMED SET's table is used: XMVE's expected mix when XMVE is loaded, else
//                   Brutal Doom 22's, else Doom's own (design/econ/monsters.md 3.1; kit.md).
//   THE BASELINE    Doom II MAP01-32 on Ultra-Violence: 3,733 monsters, its count of each type below. Its health is worked
//                   out with the SAME health table, so the scale compares like with like.
//   THE SCALE       what this set's whole RUN pays in gun XP against Doom II's, 0.25 to 10 (Rescale; until 2026-12-21 the
//                   set's monster health a MAP). Written to rsqmb_set_scale for any mod to read by name. 1.0 on Doom II.
//                   RSQ Gun Bonsai VR multiplies its level costs by it (Scale Costs to the Map Set), so a run of any
//                   length gives about the gun levels Doom II's does by the time its monsters are Red.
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

	int builtFilter;
	Array<String> nm;               // the set's maps, in the game's own order of LevelInfo
	Array<int> mon;                 // monsters counted (-1: not readable: UDMF or no THINGS)
	Array<double> hp;               // their health under the assumed set
	double typeHP[NTYPES];
	String setName;                 // "Doom", "Brutal Doom 22", "Brutal Doom 22 + XMVE", or "the loaded monsters"
	int ownHealth;                  // types whose replacement is a monster with its own health
	int readMaps;
	double setMon, setHP, baseHP, scale;
	// LEARNED AS YOU PLAY: the monsters really on each map played this session (counted a second in), by map name
	Array<String> liveNm;
	Array<int> liveCnt;
	Array<double> liveHp;
	private String builtKey;        // the set the scan was made for
	int setId;                      // RSQMB_MapOrder's set of the current map (-1: a map on no chain: a set of one)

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

	// ---- one map: (monsters, health) from its things; -1 when it cannot be read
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
				else if (nme == "TEXTMAP")
				{
					int c; double h;
					[c, h] = ScanUdmf(data.Mid(U32(data, e), U32(data, e + 4)), bit);
					return c, h;
				}
			}
			if (!found) return -1, 0;
		}
		else
		{
			l = Wads.CheckNumForName(m, Wads.ns_global);
			if (l < 0 || l + 1 >= Wads.GetNumLumps()) return -1, 0;
			String n1 = Wads.GetLumpName(l + 1).MakeUpper();
			if (n1 == "TEXTMAP")
			{
				int c; double h;
				[c, h] = ScanUdmf(Wads.ReadLump(l + 1), bit);
				return c, h;
			}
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

	// ---- a UDMF map's text: every "thing { ... }" block placed for this skill in single player
	static clearscope bool Blank(int c) { return c == 32 || c == 9 || c == 10 || c == 13; }
	// the value of "key = value;" in a block ("" when the key is not there)
	static clearscope String UVal(String blk, String key)
	{
		int n = blk.Length(), kl = key.Length();
		for (int p = blk.IndexOf(key); p >= 0; p = blk.IndexOf(key, p + kl))
		{
			int b = p > 0 ? blk.ByteAt(p - 1) : 10;
			if (!Blank(b) && b != 59) continue;
			int q = p + kl;
			while (q < n && Blank(blk.ByteAt(q))) q++;
			if (q >= n || blk.ByteAt(q) != 61) continue;
			int e = blk.IndexOf(";", q);
			if (e < 0) e = n;
			String v = blk.Mid(q + 1, e - q - 1);
			v.StripLeftRight();
			return v;
		}
		return "";
	}
	clearscope int, double ScanUdmf(String t, int bit)
	{
		String sk = bit == 1 ? "skill2" : (bit == 2 ? "skill3" : "skill4");
		int count = 0, n = t.Length();
		double health = 0;
		int p = t.IndexOf("thing");
		while (p >= 0)
		{
			int before = p > 0 ? t.ByteAt(p - 1) : 10, after = p + 5 < n ? t.ByteAt(p + 5) : 0;
			int a = -1;
			// the block's own word: after a blank, a "}" or a ";", and before a blank, a "{" or a comment
			if ((Blank(before) || before == 125 || before == 59) && (Blank(after) || after == 123 || after == 47)) a = t.IndexOf("{", p);
			if (a >= 0)
			{
				String gap = t.Mid(p + 5, a - p - 5);
				if (gap.IndexOf("=") >= 0 || gap.IndexOf(";") >= 0) a = -1;
			}
			if (a < 0) { p = t.IndexOf("thing", p + 5); continue; }
			int b = t.IndexOf("}", a);
			if (b < 0) break;
			String blk = t.Mid(a + 1, b - a - 1);
			p = t.IndexOf("thing", b + 1);
			if (!(UVal(blk, sk) ~== "true") || !(UVal(blk, "single") ~== "true")) continue;
			int typ = UVal(blk, "type").ToInt(10);
			for (int k = 0; k < NTYPES; k++) if (EDNUM[k] == typ) { count++; health += typeHP[k]; break; }
		}
		return count, health;
	}

	// ---- ANY MAP BY NAME (RSQ Arcade Systems' route, 2026-12-21): its monsters and their health on the skill being
	// played, (-1, 0) when the map cannot be read. The current set (nm, mon, hp, the scale) is left as it is: only the
	// type healths are read first, and those depend on the load order alone, never on the map.
	clearscope int, double ScanNamed(String m)
	{
		ReadSet();
		int c; double h;
		[c, h] = ScanMap(m.MakeUpper(), SkillBit());
		return c, h;
	}

	// BY NAME, FOR A MOD THAT DOES NOT REQUIRE US (RSQ Arcade Systems' route): GetStringData("scan", "<map>") answers
	// "<monsters>|<health>", "-1|0" for a map that cannot be read.
	override String GetStringData(String request, String stringArg, int intArg, double doubleArg, Object objectArg, Name nameArg)
	{
		if (!(request ~== "scan")) return "";
		int c; double h;
		[c, h] = ScanNamed(stringArg);
		return String.Format("%d|%d", c, int(h));
	}

	// ---- the set the current map belongs to (once a set and skill)
	clearscope void Ensure()
	{
		int bit = SkillBit();
		let mo = RSQMB_MapOrder.Get();
		int set = mo ? mo.SetOf(level.MapName) : -1;
		String key = set >= 0 ? String.Format("set %d", set) : level.MapName.MakeUpper();
		if (key == builtKey && builtFilter == bit && nm.Size() > 0) return;
		builtKey = key; builtFilter = bit; setId = set;
		nm.Clear(); mon.Clear(); hp.Clear();
		ReadSet();
		if (set >= 0) mo.SetMaps(set, nm); else nm.Push(level.MapName.MakeUpper());
		setMon = 0; setHP = 0; readMaps = 0;
		for (int i = 0; i < nm.Size(); i++)
		{
			int c; double h;
			[c, h] = ScanMap(nm[i], bit);
			mon.Push(c); hp.Push(h);
			if (c >= 0) { readMaps++; setMon += c; setHP += h; }
		}
		baseHP = 0;
		for (int t = 0; t < NTYPES; t++) baseHP += BASE_D2[t] * typeHP[t];
		baseHP /= BASE_MAPS;
		Rescale();
	}

	// ---- LEARNED AS YOU PLAY
	clearscope int LiveAt(String m) const { int k = liveNm.Find(m.MakeUpper()); return k < liveNm.Size() ? k : -1; }
	// real / scanned over the maps of this set that were both played and read: (by count, by health); 1 with none
	clearscope double, double LiveRatio() const
	{
		double rc = 0, sc = 0, rh = 0, sh = 0;
		for (int i = 0; i < nm.Size(); i++)
		{
			int k = LiveAt(nm[i]);
			if (k < 0 || mon[i] < 10 || hp[i] <= 0) continue;
			rc += liveCnt[k]; sc += mon[i]; rh += liveHp[k]; sh += hp[i];
		}
		// (not from under 300 scanned monsters: Doom II's MAP01, 27 of them, read x0.96 one run and x1.05 the next with
		// XMVE's random mix, and moved every level cost by that)
		if (sc < 300) return 1.0, 1.0;
		return clamp(rc / sc, 0.2, 20.0), sh > 0 ? clamp(rh / sh, 0.2, 20.0) : 1.0;
	}
	clearscope double Live() const { double c, h; [c, h] = LiveRatio(); return h; }
	// the best forecast of each map of the set: (monsters, health). A map played: what was really there. A map read:
	// the scan x the live ratio. Neither: the average of the maps that have one; nothing at all: the map being played.
	clearscope void Forecast(out Array<double> fc, out Array<double> fh)
	{
		Ensure();
		double rc, rh;
		[rc, rh] = LiveRatio();
		double sumC = 0, sumH = 0; int have = 0;
		fc.Clear(); fh.Clear();
		// a set whose monsters are mostly its own (a total conversion): where the maps played held five times what the
		// scan read of them, the scan says nothing about the others either, and they take the played maps' average
		double playedReal = 0, playedRead = 0;
		for (int i = 0; i < nm.Size(); i++)
		{
			int k = LiveAt(nm[i]);
			if (k >= 0 && mon[i] >= 0) { playedReal += liveCnt[k]; playedRead += mon[i]; }
		}
		bool blind = playedReal >= 10 && playedRead < 0.2 * playedReal;
		for (int i = 0; i < nm.Size(); i++)
		{
			int k = LiveAt(nm[i]);
			double c = -1, h = -1;
			if (k >= 0) { c = liveCnt[k]; h = liveHp[k]; }
			else if (mon[i] >= 0 && !blind) { c = mon[i] * rc; h = hp[i] * rh; }
			fc.Push(c); fh.Push(h);
			if (c >= 0) { sumC += c; sumH += h; have++; }
		}
		double avC = have > 0 ? sumC / have : max(level.total_monsters, 1), avH = have > 0 ? sumH / have : -1;
		for (int i = 0; i < nm.Size(); i++) if (fc[i] < 0) { fc[i] = avC; fh[i] = avH; }
	}
	// THE SCALE, BY THE RUN (2026-12-21, owner 08:41 "I like the sound of that. make those changes"; design/ECONOMY.md 12).
	// By the health a map, every set gave the same gun levels a MAP, but monsters reach Red over the RUN whatever its
	// length: a 6 to 9 map set got there with 49 to 67% of Doom II's levels, a 67 map one with 160%. A run's gun XP is its
	// maps' (it follows their health) and its miniboss fights' (each about the same on any set); on Doom II two thirds and
	// one third (tools/econmodel: 0.67). So the scale is
	//   0.67 x (the set's health / Doom II's) + 0.33 x (the set's minibosses / Doom II's 35)
	// and every run gives 86 to 128% of Doom II's levels. Minibosses off: the health alone. A set of one or two maps has
	// no climb to Red to keep pace with and is sized by its health a map, as before.
	const RUN_MAPXP = 0.67;
	const BASE_FIGHTS = 35;
	clearscope double RunFights(Array<double> fc)
	{
		if (Cv("rsqmb_enabled", 1) == 0) return 0;
		if (Cv("rsqmb_bf_dynamic", 1) == 0) return fc.Size() * max(1.0, Cv("rsqmb_bf_cap1", 1));
		double ev = FightEvery(), f = 0;
		for (int i = 0; i < fc.Size(); i++) f += FightsAt(fc[i], ev);
		return f;
	}
	// the scale, 0.25 to 10; 1 when unknown
	clearscope void Rescale()
	{
		Array<double> fc, fh;
		Forecast(fc, fh);
		double sum = 0; int n = 0;
		for (int i = 0; i < fh.Size(); i++) if (fh[i] >= 0) { sum += fh[i]; n++; }
		// (0.25 to 10 since 2026-12-19 06:55, owner: "some mappacks have several hundred per map": at 0.5 to 4 a pack of
		// 600 monsters a map read as 470)
		scale = 1.0;
		if (n <= 0 || baseHP <= 0 || sum <= 0) return;
		scale = (sum / n) / baseHP;
		if (nm.Size() >= 3)
		{
			scale = sum / (baseHP * BASE_MAPS);
			double f = RunFights(fc);
			if (f > 0) scale = RUN_MAPXP * scale + (1.0 - RUN_MAPXP) * f / BASE_FIGHTS;
		}
		scale = clamp(scale, 0.25, 10.0);
	}

	// ---- MINIBOSSES BY THE PACK (owner 2026-12-19 06:53-06:57: "i'm willing to offer a second or third chance to fight a
	// miniboss per map ... remember not all mappacks have 32 maps ... some mappacks have several hundred per map ... so it
	// needs to be dynamic"). Monster color climbs to Red over the pack's length whatever that length is, while the
	// player's power (a kiosk, a gun level, a gold fountain) comes a fight; one fight a map gives a 9-map pack 9 of them
	// against Doom II's 30. So: ONE MINIBOSS EVERY N MONSTERS, N = the pack's monsters / Fights a Map Pack (30), kept
	// between Fewest (60) and Most (250) Monsters a Fight; a map holds its own monsters / N of them, at least 1, at most
	// Most Minibosses a Map (5). The pack is the map's SET (Ensure) and its monsters are the Forecast's.
	// A SET OF ONE OR TWO MAPS (a single map, a hub's map: RAMP, a Lexicon's lobby) has no climb to Red to keep pace with
	// (rank.zs MapStep: no ceiling under 3 maps), so it takes Doom II's own pace: 3,733 monsters / the same 30 = one every 124.
	// Gold needs no change: it comes a fight (the fountain), not a monster.
	static clearscope double Cv(String n, double d) { let c = CVar.FindCVar(n); return c ? c.GetFloat() : d; }
	clearscope double PackMonsters()
	{
		Array<double> fc, fh;
		Forecast(fc, fh);
		double sum = 0;
		for (int i = 0; i < fc.Size(); i++) sum += fc[i];
		return sum;
	}
	clearscope double FightEvery()
	{
		double target = clamp(Cv("rsqmb_bf_pack_fights", 30), 5, 200);
		double lo = clamp(Cv("rsqmb_bf_space_min", 60), 10, 2000), hi = max(lo, Cv("rsqmb_bf_space_max", 250));
		Ensure();
		if (nm.Size() < 3) return clamp(BASE_MON / target, lo, hi);
		return clamp(PackMonsters() / target, lo, hi);
	}
	clearscope int FightsFor(double monsters)
	{
		return FightsAt(monsters, FightEvery());
	}
	static clearscope int FightsAt(double monsters, double every)
	{
		return clamp(int(monsters / every + 0.5), 1, clamp(int(Cv("rsqmb_bf_dyn_cap", 5)), 1, 10));
	}
	// the map being played, by its live count (what Brutal Doom, XMVE and a spawn adjuster really put there)
	// (2026-12-21: the count a second in, RSQMB_MapScanRun.mapMon, not the running one: a fight's own monsters stay in
	// level.total_monsters, rig: MAP19 208 -> 228 over five fights, so a map just under the next step earned one more)
	clearscope int MapFights() { return FightsFor(MapMonsters()); }
	static clearscope int MapMonsters()
	{
		let r = RSQMB_MapScanRun(EventHandler.Find("RSQMB_MapScanRun"));
		return r && r.mapMon > 0 ? r.mapMon : level.total_monsters;
	}
	// the whole set, by the forecast
	clearscope int PackFights()
	{
		Array<double> fc, fh;
		Forecast(fc, fh);
		int f = 0;
		for (int i = 0; i < fc.Size(); i++) f += FightsFor(fc[i]);
		return f;
	}

	clearscope int Index(String m) const { int k = nm.Find(m.MakeUpper()); return k < nm.Size() ? k : -1; }

	clearscope void Report()
	{
		Ensure();
		Array<double> fc, fh;
		Forecast(fc, fh);
		double rc, rh;
		[rc, rh] = LiveRatio();
		Console.Printf("RSQMB scan: %s: %d maps (%d read), skill bit %d, monster set: %s (%d of %d types by their own health)", setId >= 0 ? "this map's set" : "a map on no chain (a set of one)", nm.Size(), readMaps, builtFilter, setName, ownHealth, NTYPES);
		String per = "";
		for (int i = 0; i < nm.Size(); i++)
		{
			int k = LiveAt(nm[i]);
			if (nm.Size() <= 40) Console.Printf("RSQMB scan:   %-8s %s  forecast %4.0f monsters %7.0f health%s", nm[i], mon[i] < 0 ? "not read       " : String.Format("%4d read, %6.0f", mon[i], hp[i]), fc[i], fh[i], k >= 0 ? " (played: counted)" : "");
			per = per .. String.Format("%d ", FightsFor(fc[i]));
		}
		Console.Printf("RSQMB scan: this set %.0f monsters, %.0f health a map read; Doom II %.1f monsters, %.0f health a map (same health table); gun level cost, by the run, x%.2f; live / scanned x%.2f by count, x%.2f by health",
			readMaps > 0 ? setMon / readMaps : 0, readMaps > 0 ? setHP / readMaps : 0, double(BASE_MON) / BASE_MAPS, baseHP, scale, rc, rh);
		Console.Printf("RSQMB scan: minibosses: the set holds %.0f monsters, one every %.0f; this map (%d monsters) holds %d; the set %d in all", PackMonsters(), FightEvery(), MapMonsters(), MapFights(), PackFights());
		Console.Printf("RSQMB scan: minibosses a map, in the set's order: %s", per);
	}
}

// runs the scan at a map's start, writes the scale, and takes the live count a second in
class RSQMB_MapScanRun : EventHandler
{
	bool counted;
	int mapMon;                     // this map's monsters, counted a second in (saved with the game)
	static bool On() { let c = CVar.FindCVar("rsqmb_scan"); return !c || c.GetBool(); }

	override void WorldLoaded(WorldEvent e)
	{
		counted = false; mapMon = 0;
		let sc = RSQMB_MapScan.Get();
		let scv = CVar.FindCVar("rsqmb_set_scale");
		if (!sc || !On()) { if (scv) scv.SetFloat(1.0); return; }
		sc.Ensure();
		sc.Rescale();
		if (scv) scv.SetFloat(sc.scale);
	}

	override void WorldTick()
	{
		if (counted || level.maptime < 35) return;
		counted = true;
		let sc = RSQMB_MapScan.Get();
		if (!sc || !On()) return;
		// LEARNED AS YOU PLAY: what is really on this map (a pack's own monsters, a spawn multiplier, XMVE's mix)
		double real = 0; int cnt = 0;
		let it = ThinkerIterator.Create("Actor");
		Actor a;
		while (a = Actor(it.Next())) if (a.bIsMonster && a.bCOUNTKILL && a.health > 0 && !a.bFRIENDLY) { real += a.SpawnHealth(); cnt++; }
		cnt = max(cnt, level.total_monsters);
		mapMon = cnt;
		if (cnt > 0 && !(level.MapName ~== "RSQCLASS") && !(level.MapName.Left(5) ~== "RSQAR"))   // nor RSQ Arcade Systems' route room
		{
			int k = sc.LiveAt(level.MapName);
			if (k < 0) { sc.liveNm.Push(level.MapName.MakeUpper()); sc.liveCnt.Push(cnt); sc.liveHp.Push(real); }
			else { sc.liveCnt[k] = cnt; sc.liveHp[k] = real; }
			sc.Rescale();
			let scv = CVar.FindCVar("rsqmb_set_scale");
			if (scv) scv.SetFloat(sc.scale);
		}
		// told once a map, and only when it holds more than one (Minibosses by the Map Pack)
		let dyn = CVar.FindCVar("rsqmb_bf_dynamic"); let bon = CVar.FindCVar("rsqmb_enabled");
		if ((!dyn || dyn.GetBool()) && (!bon || bon.GetBool()) && !(level.MapName ~== "RSQCLASS") && !(level.MapName.Left(5) ~== "RSQAR") && sc.MapFights() > 1)
			Console.Printf("This map holds %d minibosses.", sc.MapFights());
		let dbg = CVar.FindCVar("rsqmb_scan_debug");
		if (dbg && dbg.GetBool()) sc.Report();
	}

	override void NetworkProcess(ConsoleEvent e)
	{
		if (!(e.Name ~== "rsqmb_scan")) return;
		let sc = RSQMB_MapScan.Get();
		if (sc) sc.Report();
	}
}
