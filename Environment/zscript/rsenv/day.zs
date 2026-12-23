// =====================================================================================================================
// RSQ ENVIRONMENT: WEATHER, THE DAY (owner 2026-12-17 00:28-00:30: "they don't all have to be doom and gloom, we can have
// nice weather too, snowy weather, overcast, stormy ... there are nice days on mars you know ... scary bad days too ... and
// nighttime sometimes as well ... twilight, dusk"; "gitd has a random profile button").
//
// A DAY is a kind (Nice, Overcast, Snow, Storm, Dread) at a time (dawn, day, dusk, night), in a place. Time of Day: the
// map's own (nothing changes), Random (a new one every map), or Next Each Map (one time a map, the next one each map:
// dawn, day, dusk, night and round again). Random Day (the menu's button, netevent RSEnvRandomDay) rolls a new kind and time now, and it all eases in.
//
// WHAT IT CHANGES, LIVE (RSQ_EngineSurvey 20_MAPS_LEVELS 8.2): the sky (Level.ChangeSky, the animated skies of
// gen_weather_skies.py), the LIGHT COLOUR of every open-sky room (Sector.SetColor: night blue, golden hour, Mars' blue dusk;
// it multiplies the light, so night is darker without touching the light LEVEL), and SNOW SETTLING on open floors (the
// floor's additive colour). Monsters and models in those rooms take the colour with them.
//
// WHAT IT LEAVES ALONE, ON PURPOSE (owner 00:38: "we use RSQ GITD extensively, so if it wants to fight with sector light
// level we might have an issue"): the light LEVEL and the fog DENSITY (DarkDoomZ's, inside RSQ Glow In The Dark), the glow
// colours and heights and the walls' additive colours (Glow In The Dark's). Nothing here writes them.
//
// SHARING THE LIGHT COLOUR WITH RSQ SLOWMO (its DOWN grey world writes it too, downlook.zs): while anyone is DOWN the day
// holds still, and both sides keep the same rule: a colour found changed since we wrote it is someone else's (the map's
// script, the grey world's) and becomes the one we build on and give back. Nothing is ever overwritten with a stale copy.
//
// SAVES (the engine survey's trick): sector colours are saved with the game, so a load could lose the map's own. The
// originals live in RSEnv_DayKeeper, a NON-static event handler: its fields are saved with the game too, so after a load
// it still knows what each room looked like before the weather.
// =====================================================================================================================

class RSEnv_DayKeeper : EventHandler
{
	Array<int> col, des, lastCol;       // each sector: its own light colour and desaturation, what we wrote last
	Array<int> add, lastAdd;            // its floor's own additive colour, what we wrote last
	Array<int> lvl, lastLvl;            // its own light level, what we wrote last (only without Glow In The Dark)
	double lvlNow;
	bool have;
	double tintR, tintG, tintB, snow;   // what is on the map now (eased), saved with it
	int dayKind;                        // the day itself, so a loaded game keeps its day
	double dayP;
	bool dayKept;

	static RSEnv_DayKeeper Get() { return RSEnv_DayKeeper(EventHandler.Find("RSEnv_DayKeeper")); }

	void Capture()
	{
		int n = level.Sectors.Size();
		col.Resize(n); des.Resize(n); lastCol.Resize(n); add.Resize(n); lastAdd.Resize(n);
		for (int i = 0; i < n; i++)
		{
			Sector s = level.Sectors[i];
			col[i] = s.ColorMap.LightColor; des[i] = s.ColorMap.Desaturation; lastCol[i] = col[i];
			add[i] = s.AdditiveColors[Sector.floor]; lastAdd[i] = add[i];
		}
		tintR = tintG = tintB = 255; snow = 0;
		lvl.Resize(n); lastLvl.Resize(n);
		for (int i = 0; i < n; i++) { lvl[i] = level.Sectors[i].lightlevel; lastLvl[i] = lvl[i]; }
		lvlNow = 1;
		have = true;
	}

	// the open rooms' light LEVEL times the daylight (only when no Glow In The Dark is loaded to do it); a level someone
	// else changed since we wrote it is theirs (a map's light special)
	// THE OPEN SECTORS, KEPT (2026-12-22; design/codereads/Environment.md step 3): Levels and Apply looked at every sector
	// of the map every 8th tic to pass over the closed ones. Their numbers are kept in a list, made again when the count
	// changes, when weather.zs finds a sector's kind changed, and every 64th call (about 15 seconds), so a big map costs what its open sky costs. The same sectors get
	// the same values; only the order they are visited in differs.
	transient Array<int> openIdx;
	transient int openFor, openAge;
	void OpenList(Array<int> secKind)
	{
		int n = min(secKind.Size(), level.Sectors.Size());
		if (openFor == n && ++openAge < 64) return;
		openFor = n; openAge = 0;
		openIdx.Clear();
		for (int i = 0; i < n; i++) if (secKind[i] != 0) openIdx.Push(i);
	}

	void Levels(Array<int> secKind, double f)
	{
		if (!have) Capture();
		if (f == lvlNow) return;
		lvlNow = f;
		int n = min(lvl.Size(), level.Sectors.Size());
		OpenList(secKind);
		for (int k = openIdx.Size() - 1; k >= 0; k--)
		{
			int i = openIdx[k];
			if (i >= n) continue;
			Sector s = level.Sectors[i];
			if (s.lightlevel != lastLvl[i]) lvl[i] = s.lightlevel;
			int v = f >= 1.0 ? lvl[i] : max(24, int(lvl[i] * f));
			if (v != s.lightlevel) s.SetLightLevel(v);
			lastLvl[i] = v;
		}
	}

	// the open-sky rooms take the tint (and the snow on their floors); a room someone else recoloured keeps theirs as its own
	void Apply(Array<int> secKind, Color tint, double snowAmt)
	{
		if (!have) Capture();
		int n = min(col.Size(), level.Sectors.Size());
		int sn = int(clamp(snowAmt, 0.0, 1.0) * 88);
		OpenList(secKind);
		for (int k = openIdx.Size() - 1; k >= 0; k--)
		{
			int i = openIdx[k];
			if (i >= n) continue;
			Sector s = level.Sectors[i];
			int cc = s.ColorMap.LightColor;
			if (cc != lastCol[i]) { col[i] = cc; des[i] = s.ColorMap.Desaturation; }
			Color o = col[i];
			int c = Color(255, o.r * tint.r / 255, o.g * tint.g / 255, o.b * tint.b / 255);
			if (c != cc) s.SetColor(c, des[i]);
			lastCol[i] = c;
			int ca = s.AdditiveColors[Sector.floor];
			if (ca != lastAdd[i]) add[i] = ca;
			Color oa = add[i];
			int a = Color(255, min(255, oa.r + sn), min(255, oa.g + sn), min(255, oa.b + sn + sn / 8));
			if (sn == 0) a = add[i];
			if (a != ca) s.SetAdditiveColor(Sector.floor, a);
			lastAdd[i] = a;
		}
	}

	// every room its own colour back (Time of Day back to the map's own, the weather off, the map ending into a hub)
	void Release()
	{
		if (!have) return;
		int n = min(col.Size(), level.Sectors.Size());
		for (int i = 0; i < n; i++)
		{
			Sector s = level.Sectors[i];
			if (s.ColorMap.LightColor == lastCol[i] && lastCol[i] != col[i]) s.SetColor(col[i], des[i]);
			if (s.AdditiveColors[Sector.floor] == lastAdd[i] && lastAdd[i] != add[i]) s.SetAdditiveColor(Sector.floor, add[i]);
			lastCol[i] = col[i]; lastAdd[i] = add[i];
			if (i < lvl.Size() && s.lightlevel == lastLvl[i] && lastLvl[i] != lvl[i]) s.SetLightLevel(lvl[i]);
			if (i < lvl.Size()) lastLvl[i] = lvl[i];
		}
		lvlNow = 1;
		tintR = tintG = tintB = 255; snow = 0;
	}

	override void WorldUnloaded(WorldEvent e) { Release(); }
}

// The kinds of day, the times, and what each place makes of them
class RSEnv_Day
{
	enum EKind { D_NICE, D_OVERCAST, D_SNOW, D_STORM, D_DREAD, D_COUNT }
	enum ETime { T_DAWN, T_DAY, T_DUSK, T_NIGHT }

	// the kinds a place has (others fall back to the nearest it has)
	static int Allowed(int place, int kind)
	{
		switch (place)
		{
		case RSEnv_Profile.P_PHOBOS:
		case RSEnv_Profile.P_DEIMOS:
			if (kind == D_OVERCAST || kind == D_SNOW) return D_NICE;
			return kind;
		case RSEnv_Profile.P_HELL:
			if (kind == D_SNOW) return D_OVERCAST;   // Hell's "snow" is the ashfall
			return kind;
		}
		return kind;
	}

	static String KindName(int place, int kind)
	{
		switch (place)
		{
		case RSEnv_Profile.P_MARS:
			{ static const String m[] = { "a clear day", "a hazy day", "frost", "a dust storm", "a bad day" }; return m[kind]; }
		case RSEnv_Profile.P_EARTH:
			{ static const String e[] = { "a clear day", "overcast", "snow", "a thunderstorm", "a bad day" }; return e[kind]; }
		case RSEnv_Profile.P_HELL:
			{ static const String h[] = { "smoldering", "ashfall", "ashfall", "a firestorm", "dread" }; return h[kind]; }
		default:
			{ static const String p[] = { "calm", "calm", "calm", "a meteor shower", "a meteor storm" }; return p[kind]; }
		}
		return "";
	}

	static String TimeName(int t)
	{
		static const String n[] = { "dawn", "day", "dusk", "night" };
		return n[clamp(t, 0, 3)];
	}

	// the storm's range for a kind: the front moves inside it
	static double Lo(int kind) { static const double v[] = { 0.0, 0.2, 0.15, 0.0, 0.55 }; return v[kind]; }
	static double Hi(int kind) { static const double v[] = { 0.28, 0.55, 0.7, 1.0, 1.0 }; return v[kind]; }

	// the day's position 0..1: dawn 0-.08, day .08-.55, dusk .55-.65, night .65-1
	static int TimeAt(double p)
	{
		p = p - floor(p);
		if (p < 0.08) return T_DAWN;
		if (p < 0.55) return T_DAY;
		if (p < 0.65) return T_DUSK;
		return T_NIGHT;
	}
	static double TimeCentre(int t) { static const double c[] = { 0.04, 0.3, 0.6, 0.82 }; return c[clamp(t, 0, 3)]; }

	// the light colour a place's open rooms take at a time (before the kind)
	static Color Light(int place, int t)
	{
		switch (place)
		{
		case RSEnv_Profile.P_MARS:
			{ static const int m[] = { 0xC8D0FF, 0xFFEEDD, 0xA8B8FF, 0x8C7896 }; return m[t]; }   // Mars: blue dawn and dusk
		case RSEnv_Profile.P_EARTH:
			{ static const int e[] = { 0xFFD2BE, 0xFFFFFF, 0xFFAF78, 0x7887C8 }; return e[t]; }
		case RSEnv_Profile.P_PHOBOS:
		case RSEnv_Profile.P_DEIMOS:
			{ static const int p[] = { 0xE6E6FF, 0xF4F4FF, 0xD2C8F0, 0x9696BE }; return p[t]; }
		case RSEnv_Profile.P_HELL:
			{ static const int h[] = { 0xFFE6DC, 0xFFFFFF, 0xFFD2C8, 0xC8A0A0 }; return h[t]; }
		}
		return Color(255, 255, 255);
	}

	// the sky for a place, kind and time: one of ours always (owner 01:13: our skies are the default, so the outside's
	// light and colour are always known)
	static String Sky(int place, int kind, int t)
	{
		bool night = t == T_NIGHT, low = t == T_DAWN || t == T_DUSK;
		switch (place)
		{
		case RSEnv_Profile.P_MARS:
			if (kind == D_DREAD || kind == D_STORM) return "RSKMS01";
			if (kind == D_OVERCAST) return night ? "RSKMQ01" : "RSKMR01";
			return night ? "RSKMV01" : (low ? "RSKMU01" : "RSKMD01");
		case RSEnv_Profile.P_EARTH:
			if (kind == D_DREAD) return "RSKES01";
			if (night) return "RSKEV01";
			if (kind == D_SNOW) return "RSKEW01";
			if (kind == D_OVERCAST || kind == D_STORM) return "RSKEO01";
			return low ? "RSKEU01" : "RSKED01";
		case RSEnv_Profile.P_PHOBOS:
			return "RSKMN01";
		case RSEnv_Profile.P_DEIMOS:
			return kind == D_DREAD ? "RSKHM01" : "RSKMN01";
		case RSEnv_Profile.P_HELL:
			return "RSKHM01";
		}
		return "";
	}
}
