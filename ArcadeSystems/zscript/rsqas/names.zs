// RSQ_ArcadeSystems -- MANY MAPSETS AT ONCE (owner 2026-12-24 16:01: "you said the scanner could load multiple mapsets, THAT WAS THE WHOLE POINT OF THIS").
// The engine opens a map by its name and takes the last MAP01 loaded (p_openmap.cpp), so of two mapsets that both begin at MAP01 a script can only ever reach one. tools/arcade/own_names.py
// writes a pack of his maps under names of their own (VAL01 is Valiant's MAP01) and RSQ_MAPS, which says what file each came from:
//   set|<2, 1 or 12: the game it runs on>|<file>|<another name of it>...      then a line for each map: <its own name> <the name it had>
// A map from RSQ_MAPS counts only while its file is loaded, under any number in front of it ("0.01-Valiant..."); and the MAP01 that a counted one stands for does not count twice.
// Without such a pack everything loaded counts as it did.
class RSQAS_Names : StaticEventHandler
{
	Map<String, int> own;               // a name of its own: its file's number + 1, 0 when that is not loaded
	Map<String, int> had;               // "<file number> MAP01": there is one of its own for it
	override void OnRegister() { Read(); }

	void Read()
	{
		Array<String> box; Array<int> stemLen, stemSet;
		int last = Wads.GetLumpContainer(Wads.GetNumLumps() - 1);
		for (int b = 0; b <= last; b++) { box.Push(Wads.GetContainerName(b).MakeUpper()); stemLen.Push(0); stemSet.Push(-1); }
		bool two = false;
		for (int b = 0; b <= min(last, 3); b++) if (Wads.CheckNumForName("MAP01", Wads.ns_global, b, true) >= 0) two = true;
		// which set each loaded file is: the longest name that fits, or EVITERNITY II would pass for EVITERNITY
		Array<String> line; Array<int> goes;
		for (int l = Wads.FindLump("RSQ_MAPS", 0); l >= 0; l = Wads.FindLump("RSQ_MAPS", l + 1))
		{
			Array<String> t; Wads.ReadLump(l).Split(t, "\n", TOK_SKIPEMPTY);
			for (int i = 0; i < t.Size(); i++) { t[i].StripRight(); line.Push(t[i]); }
		}
		for (int i = 0; i < line.Size(); i++)
		{
			if (line[i].Left(4) != "set|") continue;
			Array<String> f; line[i].Split(f, "|");
			for (int k = 2; k < f.Size(); k++)
			{
				String s = f[k].MakeUpper();
				for (int b = 0; b <= last; b++) if (s.Length() > stemLen[b] && box[b].IndexOf(s) >= 0) { stemLen[b] = s.Length(); stemSet[b] = i; }
			}
		}
		int sets = 0, maps = 0; bool on = false;
		for (int i = 0; i < line.Size(); i++)
		{
			if (line[i].Left(4) == "set|")
			{
				Array<String> f; line[i].Split(f, "|");
				goes.Clear(); on = false;
				for (int b = 0; b <= last; b++) if (stemSet[b] == i) goes.Push(b);
				on = goes.Size() > 0 && f[1].IndexOf(two ? "2" : "1") >= 0;
				if (on) { sets++; Console.Printf("RSQAS maps of %s", f[2]); }
				continue;
			}
			int cut = line[i].IndexOf(" "); if (cut < 1) continue;
			own.Insert(line[i].Left(cut), on ? goes[0] + 1 : 0);
			if (!on) continue;
			maps++;
			for (int k = 0; k < goes.Size(); k++) had.Insert(String.Format("%d %s", goes[k], line[i].Mid(cut + 1)), 1);
		}
		if (line.Size()) Console.Printf("RSQAS %d mapsets loaded have names of their own: %d maps", sets, maps);
	}

	// the file a map came with: for a name of its own, its mapset's and not the pack's
	static clearscope int BoxOf(String m, int b)
	{
		let o = RSQAS_Names(StaticEventHandler.Find("RSQAS_Names"));
		int k = o ? o.own.GetIfExists(m.MakeUpper()) : 0;
		return k ? k - 1 : b;
	}

	// Can a player be sent to this map: it is loaded, it is not one of ours, and it is not in the list under another name
	static clearscope bool Counts(String m)
	{
		m = m.MakeUpper();
		if (m == "" || RSQAS_Handler.IsRoom(m) || m == "RSQCLASS" || m == "TITLEMAP" || m == RSQAS_Ambush.MAP) return false;
		let o = RSQAS_Names(StaticEventHandler.Find("RSQAS_Names"));
		if (o)
		{
			if (o.own.CheckKey(m)) return o.own.GetIfExists(m) != 0;           // (asked first: opening a map to see that it is there takes the time of unpacking it)
			if (o.had.CountUsed())
			{
				int l = max(Wads.CheckNumForFullName(String.Format("maps/%s.wad", m)), Wads.CheckNumForName(m, Wads.ns_global));
				if (l >= 0 && o.had.CheckKey(String.Format("%d %s", Wads.GetLumpContainer(l), m))) return false;
			}
		}
		return LevelInfo.MapExists(m);
	}
}

// THE MUSIC MODS IN OUR ROOMS (owner 2026-12-24 16:10: "so the music doesn't fuck us at TITLEMAP and other places", "or maybe build it into Arcade"). Nothing of theirs is changed or
// shipped. Each starts a song as a map begins and has an off switch of its own: it is put to off for the first seconds of one of our maps and then back to what the player had it at. What
// gets through is put back: title.zs, radio.zs. (Corruption Cards could not be done so: a server setting reaches the game a few tics late, so its first map after the room dealt no
// cards. It has a patch of its own, RSQ_CorruptionCards_Patch.pk3: tools/arcade/corruption_cards_patch.sh.)
//   SynthDoom nomusic, Yamaha Overdrive mus_norandommusic, Soundscapes of Cosmic Horror SOCH_enabled
// What the player had is kept in rsqas_guests, in his settings: a game closed in those seconds is put right by the next map.
class RSQAS_Guests : EventHandler
{
	const SWITCHES = 3; const EARLY = 105;
	const KEPT = "rsqas_guests";
	int since; bool here;
	static String Of(int i) { static const String N[] = { "nomusic", "mus_norandommusic", "soch_enabled" }; return N[i]; }
	static int Off(int i) { return i == 2 ? 0 : 1; }
	static bool Ours(String m) { return RSQAS_Handler.IsRoom(m) || m ~== "RSQCLASS" || m ~== RSQAS_Ambush.MAP || m ~== "TITLEMAP"; }

	// before every other handler hears of the map, and before its scripts begin
	override void OnRegister() { SetOrder(-100000); here = Ours(level.MapName); Back(); if (here) Quiet(); }

	void Quiet()
	{
		String s = "";
		for (int i = 0; i < SWITCHES; i++)
		{
			let c = CVar.GetCVar(Of(i), players[consoleplayer]);
			if (!c || c.GetInt() == Off(i)) continue;
			s.AppendFormat("%s=%d;", Of(i), c.GetInt());
			c.SetInt(Off(i));
		}
		CVar.FindCVar(KEPT).SetString(s);
	}
	void Back()
	{
		let k = CVar.FindCVar(KEPT);
		Array<String> t; k.GetString().Split(t, ";", TOK_SKIPEMPTY);
		for (int i = 0; i < t.Size(); i++)
		{
			int cut = t[i].IndexOf("=");
			let c = CVar.GetCVar(t[i].Left(cut), players[consoleplayer]);
			if (c) c.SetInt(t[i].Mid(cut + 1).ToInt());
		}
		if (t.Size()) k.SetString("");
	}
	override void WorldTick() { if (here && ++since == EARLY) Back(); }
}
