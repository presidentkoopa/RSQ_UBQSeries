// RSEnv_Doors -- the owner's todo item 3: "Soundsequences to sectors based on line textures, so that wooden doors actually
// sound like wooden doors". Stock QZD 17.3 already has every piece:
//   * A door's sound is chosen when it moves (a_doors.cpp:247-341, DDoor::DoorSound): the sector's seqType if >= 0, else
//     its SeqName if set, else "DoorNormal". Doom-format maps load with seqType -1 and SeqName None (maploader.cpp:1078-1110),
//     so a SeqName written here is what every door of that sector plays. The engine itself does exactly this for Strife,
//     from the door's front top texture (a_doors.cpp:294-335): this is the same idea for Doom's textures.
//   * Sector.SeqName and seqType are writable from play code (mapdata.zs:361, :364) and saved with the level
//     (p_saveg.cpp:294-295), so this runs once per map and survives saves.
//   * The selector picks by mode: 0 open, 1 close, 2 open fast, 3 close fast (a_doors.cpp:251-264; SNDSEQ [ ] selector,
//     s_sndseq.cpp:634-658, :1315-1326).
// A map's own choice wins: a sector with seqType >= 0 or a SeqName already set (UDMF soundsequence, SoundSequence things,
// MAPINFO noautosequences) is left alone. CAVEAT: SeqName is the sector's, not the door's: a floor or lift in the same sector
// (a_floor.cpp:56-66, a_plats.cpp:87-97) would play the door's mode-0 sound. Door sectors that also move their floor are rare.
class RSEnv_Doors play
{
	enum EMat { M_NONE, M_WOOD, M_STONE, M_HEAVY }

	// a door face's material by its name: a starting list for the owner to tune by ear (Doom, Doom II and Freedoom share these
	// names). Unknown names say nothing, so the stock DoorNormal stays.
	static int MatOf(String n)
	{
		n = n.MakeUpper();
		if (n == "BIGDOOR5" || n == "BIGDOOR6" || n == "BIGDOOR7" || n.IndexOf("WOOD") >= 0) return M_WOOD;
		if (n.IndexOf("STON") >= 0 || n.IndexOf("MARB") >= 0 || n.IndexOf("ROCK") >= 0 || n.IndexOf("BRICK") >= 0) return M_STONE;
		if (n.Left(7) == "BIGDOOR" || n.Left(7) == "SPCDOOR" || n.Left(8) == "DOORTRAK") return M_HEAVY;
		return M_NONE;
	}

	static const Name SEQ[] = { 'None', 'RSEnv_DoorWood', 'RSEnv_DoorStone', 'RSEnv_DoorHeavy' };
	Map<int, int> mat;          // int(TextureID) -> material + 1: each distinct texture is named once
	Array<int> done;            // sectors already decided
	int given;

	// answers how many door sectors got a material
	static int Assign()
	{
		let d = new("RSEnv_Doors");
		for (int i = 0; i < level.Lines.Size(); i++)
		{
			Line l = level.Lines[i];
			int sp = l.special;
			// Door_Close 10, Door_Open 11, Door_Raise 12, Door_LockedRaise 13, Door_WaitRaise 105, Door_WaitClose 106,
			// Generic_Door 202, Door_CloseWaitOpen 249 (actionspecials.h:11-14, :106-107, :192, :239). Door_Animated has
			// its own sounds and is skipped.
			if (sp != 10 && sp != 11 && sp != 12 && sp != 13 && sp != 105 && sp != 106 && sp != 202 && sp != 249) continue;
			int tag = l.args[0];
			if (tag == 0)
			{
				if (l.backsector) d.Classify(l.backsector);
				continue;
			}
			let it = level.CreateSectorTagIterator(tag);
			int si;
			while ((si = it.Next()) >= 0) d.Classify(level.Sectors[si]);
		}
		return d.given;
	}

	// the door sector's faces: the outer side of each two-sided line around it, its top texture; the most common material wins
	void Classify(Sector sec)
	{
		int si = sec.Index();
		if (done.Find(si) < done.Size()) return;
		done.Push(si);
		if (sec.seqType >= 0 || sec.SeqName != 'None') return;
		int votes[4];
		for (int m = 0; m < 4; m++) votes[m] = 0;
		for (int j = 0; j < sec.lines.Size(); j++)
		{
			Line l = sec.lines[j];
			if (!l.sidedef[0] || !l.sidedef[1]) continue;
			Side outer = (l.frontsector == sec) ? l.sidedef[1] : l.sidedef[0];
			TextureID t = outer.GetTexture(Side.top);
			if (!t.IsValid()) continue;
			int m = mat.GetIfExists(int(t)) - 1;
			if (m < 0) { m = MatOf(TexMan.GetName(t)); mat.Insert(int(t), m + 1); }
			votes[m]++;
		}
		int best = 0;
		for (int m = 1; m < 4; m++) if (votes[m] > votes[best] || (best == 0 && votes[m] > 0)) best = m;
		if (best > 0) { sec.SeqName = SEQ[best]; given++; }
	}
}

// RSEnv_Service -- for other mods, found by name (nothing links). RSQ Melee's door lift (Melee/zscript/rsqml/door.zs:782)
// plays doors/dr1_open or dr2_open for every door; it can ask this instead, so a wooden door it lifts sounds wooden:
//   GetString("door.sound", "open" | "close", sectorIndex) -> the sound to play, "" = keep your own
//   GetInt("scene", "earth" | "hell" | "", tag, storm) -> 1: weather in the sectors of that tag (weather.zs Scene)
//   GetInt("version") -> 6
class RSEnv_Service : Service
{
	override String GetString(String request, String stringArg, int intArg, double doubleArg, Object objectArg, Name nameArg)
	{
		if (request ~== "door.sound")
		{
			if (intArg < 0 || intArg >= level.Sectors.Size()) return "";
			Name n = level.Sectors[intArg].SeqName;
			String m = n == 'RSEnv_DoorWood' ? "wood" : n == 'RSEnv_DoorStone' ? "stone" : n == 'RSEnv_DoorHeavy' ? "heavy" : "";
			if (m == "") return "";
			return "rsenv/door/" .. m .. (stringArg ~== "close" ? "close" : "open");
		}
		return "";
	}

	override int GetInt(String request, String stringArg, int intArg, double doubleArg, Object objectArg, Name nameArg)
	{
		if (request ~== "version") return 6;
		if (request ~== "scene") { let w = RSEnv_WeatherHandler(StaticEventHandler.Find("RSEnv_WeatherHandler")); return w ? w.Scene(stringArg, intArg, doubleArg) : 0; }
		return Outside(request);
	}

	override int GetIntUI(String request, String stringArg, int intArg, double doubleArg, Object objectArg, Name nameArg)
	{
		if (request ~== "version") return 5;
		return Outside(request);
	}

	// THE OUTSIDE (weather.zs Outside(), owner 2026-12-17 01:10-01:13): what the open sky is doing, for RSQ Glow In The
	// Dark (it darkens the open rooms by "sky.light") and RSQ Texture Lights (it paints the sun and the sky's spill in
	// through windows). -1: no weather. Every value is a whole number:
	//   "outside"        1 while the weather is lighting the day, 0 not
	//   "sky.light"      the open rooms' brightness, permille (1000 = the map's own)
	//   "sky.color"      the open rooms' light colour, 0xRRGGBB
	//   "sun.color"      the sun's (or moon's) colour, 0xRRGGBB
	//   "sun.yaw"        where it is, map degrees x 10;   "sun.pitch"  how high, degrees x 10
	//   "sun.strength"   how hard it shines through a window, permille (0 overcast)
	//   "spill.strength" how much the sky's light spills in at a window, permille
	//   "sky.key"        changes whenever painted light should be painted again
	//   "flash"          tics left of a lightning or strike flash (0 none)
	//   "day.time"       0 dawn, 1 day, 2 dusk, 3 night; -1 with the map's own time (RSQ Glow In The Dark's Each Dawn)
	clearscope static int Outside(String request)
	{
		let h = RSEnv_WeatherHandler(StaticEventHandler.Find("RSEnv_WeatherHandler"));
		if (!h || !h.def) return -1;
		// "now" (version 5): what the lighting asks every tic, in one answer: 1 outside, + 2 x flash (0 to 127), + 256 x tear
		if (request ~== "now") return (h.oOn ? 1 : 0) | (clamp(h.flashT, 0, 127) << 1) | (clamp(h.tearT, 0, 0xFFFF) << 8);
		if (request ~== "outside") return h.oOn ? 1 : 0;
		if (request ~== "sky.light") return int(h.oLight * 1000);
		if (request ~== "sky.color") return h.oSkyCol;
		if (request ~== "sun.color") return h.oSunCol;
		if (request ~== "sun.yaw") return int(h.oSunYaw * 10);
		if (request ~== "sun.pitch") return int(h.oSunPitch * 10);
		if (request ~== "sun.strength") return int(h.oSunStr * 1000);
		if (request ~== "spill.strength") return int(h.oSpill * 1000);
		if (request ~== "sky.key") return h.oKey;
		if (request ~== "flash") return h.flashT;
		if (request ~== "day.time") return h.TimeShown();
		// "haze": the dust, ash or mist in the air, 0 to 1000 of the veil's own strength; "haze.color": its color
		if (request ~== "haze") return int(h.hazeAmt * 1000);
		if (request ~== "haze.color") return int(h.def.haze) & 0xFFFFFF;
		// "wet": how wet the open ground is, 0 to 1000 (owner 2026-12-18 20:25, the weather plan's 2: RSQ Texture Lights
		// makes the floors under open sky shine): Earth's rain by the storm's strength, Hell's blood rain at its peak
		if (request ~== "wet")
		{
			if (!h.oOn) return 0;
			if (h.def.id == RSEnv_Profile.P_EARTH) return int(clamp((h.sEff - 0.12) / 0.45, 0.0, 1.0) * 1000);
			if (h.def.id == RSEnv_Profile.P_HELL) return int(clamp((h.sEff - 0.7) / 0.3, 0.0, 1.0) * 600);
			return 0;
		}
		// "tear": tics left of Deimos' sky tear (0 none): for that long the sky is Hell's and its light is red (the
		// lighting turns the light through every window red for it). "snow": how much has SETTLED on the open ground,
		// 0 to 1000: it builds while it snows and melts after (DayLight's own count), so the ground is not white the
		// moment the first flake falls. (The weather plan's 5; owner's worklist 2026-12-19 07:33.)
		if (request ~== "tear") return h.tearT;
		if (request ~== "snow") return h.oOn ? int(clamp(h.snowAmt, 0.0, 1.0) * 1000) : 0;
		// "fall": WHAT FALLS under the open sky right now, and "fall.amount" how much of it, 0 to 1000 (owner 2026-12-19
		// 01:17: what should each liquid do in each kind of weather; RSQ Texture Lights' surfaces answer by kind).
		// 0 nothing, 1 rain, 2 snow, 3 ash, 4 blood rain, 5 dust.
		if (request ~== "fall" || request ~== "fall.amount")
		{
			if (!h.oOn) return 0;
			int kind = 0;
			double amt = 0;
			bool snow = h.dayKind == RSEnv_Day.D_SNOW;
			switch (h.def.id)
			{
			case RSEnv_Profile.P_EARTH:
				if (snow) { kind = 2; amt = 0.35 + 0.65 * h.sEff; }
				else { kind = 1; amt = clamp((h.sEff - 0.12) / 0.45, 0.0, 1.0); }
				break;
			case RSEnv_Profile.P_MARS:
				if (snow) { kind = 2; amt = 0.35 + 0.65 * h.sEff; }
				else { kind = 5; amt = h.sEff; }
				break;
			case RSEnv_Profile.P_HELL:
				if (h.sEff > 0.7) { kind = 4; amt = clamp((h.sEff - 0.7) / 0.3, 0.0, 1.0); }
				else { kind = 3; amt = 0.3 + 0.7 * h.sEff; }
				break;
			case RSEnv_Profile.P_DEIMOS: kind = 3; amt = 0.2 + 0.6 * h.sEff; break;
			case RSEnv_Profile.P_PHOBOS: kind = 5; amt = 0.5 * h.sEff; break;
			}
			if (amt <= 0.01) return 0;
			return request ~== "fall" ? kind : int(clamp(amt, 0.0, 1.0) * 1000);
		}
		return -1;
	}
}
