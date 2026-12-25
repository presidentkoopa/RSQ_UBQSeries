// RSQ Glow In The Dark -- the core: the map-start pass, the look (profile + colour seed), and the writer.
//
// WHERE IT COMES FROM. The owner's Glow In The Dark 1.1 (October 2021, original/ keeps it):
//  * acs/colorfulmaps.acs (from NightFright's ColorfulMaps "Lite", after Solid_Head's ColorfulMaps) walked sector
//    TAGS 0..99998 calling ACS SetSectorGlow(tag, ceiling/floor, r, g, b, 64): each channel random 25..255 (or the
//    menu's fixed colour), height 64. SetSectorGlow writes planes[pos].GlowColor/GlowHeight of every sector with
//    that tag (p_acs.cpp ACSF_SetSectorGlow); tag 0 is every UNTAGGED sector (FSectorTagIterator::Next), so all of
//    them shared one colour pair and each tag group got its own. The engine draws a plane's glow on the WALLS next
//    to it (sector_t::GetWallGlow): a band up from the floor, a band down from the ceiling. Its throttle waited a
//    tic on every tag but each 2500th, so tag N got its colour N tics in; here every group is coloured at once.
//  * gldefs.bm (after Finder153's GlowingLiquids, extended by the owner) is a GLDEFS Glow block, shipped unchanged
//    as GLDEFS.txt: every listed flat glows in its own average colour, used by the engine only when the plane's
//    GlowColor is 0 (GetWallGlow). 1.1 gave every untagged room a colour, so its liquids wore the room's colour.
//    Profiles now decide ("Liquids keep their own colour"); Liquid Colour "Room Colour" is 1.1 exactly.
//
// WHAT THE ENGINE ALLOWS (QuestZDoom 17.3, read from its source): per plane a glow colour and height (walls only:
// a floor cannot glow on its own face, that needs UZDXREMA), per sidedef tier an additive colour (doors, switches,
// exits), sector light levels, dynamic lights. Everything here is the first two; dynamic lights are capped extras.
//
// COST (Quest first). One pass over the sectors at map start (classify, keep the map's own glow, pick colours).
// After that nothing walks the whole map per tic: a still look writes nothing; an animated look or a reaction
// re-writes the sectors near the players (cycling through them, some every tic) and a rolling slice of the rest (Budget per tic); the
// liquids (a short list) every 3 tics; flares and the wave touch only the sectors they cover. A plane is written
// only when its colour or height changed.
//
// 2026-12-15 (experimental): LIVE MENU and look.serial. The menu pages no longer pause the game while open (alone),
// the world freezes instead and every change is written to the whole map in the same tic (UiTick, SetPreview, WriteNow);
// RSQGD_Service answers "look.serial" and "seed" so RSQ GITD Neon can follow a re-roll live.

class RSQGD_Handler : RSTL_Watcher
{
	const NOWRITE = 0x7FFFFFF0;            // "never written" in the last-written tables
	const NEAR_R = 1280.0;                 // the rooms re-written first while something moves
	const FLARE_TICS = 18;
	const WAVE_SPEED = 30.0;               // map units per tic (~1050/s)
	const WAVE_W = 224.0;                  // half width of the level-up wave's band
	const BUCKET = 64.0;

	// ---- per sector (index = sector index) ----
	Array<int> origCol0, origCol1;         // the glow the map had (0 = the flat's own, -1 = off)
	Array<double> origH0, origH1;
	Array<int> liq0, liq1;                 // RSQGD_Liquid codes: 0 none, 1..N class, +100 name-heuristic only, -1 listed
	Array<int> group;                      // the 1.1 group: highest tag, 0 untagged
	Array<int> base0, base1;               // the look's colour for each plane, -1 = no glow on it
	Array<int> hsh;                        // per-sector hash (phases)
	Array<double> cdist;                   // distance from the map's middle (ripple)
	Array<int> last0, last1, lastH0, lastH1;
	Array<int> flareUntil, flareCol;
	Array<int> flares;                     // sectors with a live flare
	Array<int> liquids;                    // sectors with a liquid plane (the living list)
	Array<int> special;                    // 1 damaging floor, 2 secret (not yet found)
	Array<int> specials;
	Array<int> watch, watchF, watchC;      // tagged sectors, for flat changes
	Array<int> nearSet;
	int nearCursor;

	// ---- the wave ----
	Array<double> wdist;
	Array<int> wbStart, wbItems;
	bool waveOn;
	int waveT0, waveCol;
	double waveMax, waveR, waveRPrev;

	// ---- the look ----
	RSQGD_Look look;
	int activeProfile;
	bool preview;        // LIVE MENU (2026-12-15): this mod's menu page is open, the world held still under it
	int previewWasFrozen; //   the level's own freeze before the page froze it (put back after)
	ui bool uiPreview;   //   the page as the menu side last told the play side
	int lookSerial;      // bumped every time the look is rebuilt (new profile, new colours, a setting): RSQGD_Service "look.serial" (2026-12-15)
	int seed;
	String sig;
	int cursor;
	bool dirty;
	bool ready;
	double mapCx, mapCy;
	int lastRollTic;
	int dawnSeen;     // Each Dawn: the time of day at the last check (0 dawn or not known yet)
	int randomizeAt;    // Randomize Current Look: the tic its new settings are read (a cvar set here lands a tic later)
	int shuffleAt;      // Shuffle Profile Now: the tic the new profile is read and re-rolled (GD8)
	int deathsSeen;
	int lightSig;
	transient bool live;                   // false straight after a savegame load

	// ---- reactions ----
	double mbMix;  int mbColour, mbLive, mbN;   // miniboss tint (mbN: RSQ Miniboss's own count)
	int tintUntil, tintColour;             // another mod's tint (service "event.tint")
	int darkUntil;                         // another mod's blackest-darkness window (service "event.dark", react.zs DropDark)
	int lfStart, lfEnd;                    // a Score life spent: the life flash (service "event.lifeflash", LifeFlash below)
	int ddzModeSaved; bool ddzModeHeld;    // DarkDoomZ's own ddz_mode while that window holds it at DarkDoom Black
	double smMix;                          // slow motion
	const DOWN_RED = 0x8A0000;             // deep blood red
	double dnMix;                          // RSQ SlowMo's DOWN: the map deep blood red (react.zs PollSlowMo)
	double combo; int comboN, comboTic; Array<int> lastSerial;
	Array<String> gbWeap; Array<int> gbLvl; // per player*2 + hand
	bool darkened; int ddzSaved, restoreAt;
	int keysMask;
	int testMb, testSm;

	// ---- settings cached once a second (a cvar lookup per plane would cost more than the glow) ----
	bool cOn, cPlanes, cLiquids, cLiving, cHazards, cSecrets, cThings, cDark, cSplash;
	int cOwn, cHeight, cBudget;
	double cStrength;                      // the Strength slider alone (rsqgd_strength), for the glows a profile does not set (GD12)
	int guessUsed;                         // Guess Liquids by Name as the sectors were last classified: 1 on, 2 off, 0 unknown (GD4)

	void CacheSettings()
	{
		cOn = rsqgd_enabled; cPlanes = rsqgd_planes; cLiquids = rsqgd_liquids;
		cLiving = rsqgd_living; cHazards = rsqgd_hazards; cSecrets = rsqgd_secrets;
		cThings = rsqgd_things; cDark = rsqgd_darkboost; cSplash = rsqgd_splash;
		cOwn = rsqgd_liquid_own; cHeight = rsqgd_height; cBudget = max(16, rsqgd_budget);
		cStrength = rsqgd_strength;
		VarietySettings();
		tlMode = ReadTLMode();
		if (tlMode == 1) cPlanes = false;      // Lamps Light The Rooms: no bands, the lamps are the light
	}

	// ---- counters (debug line) ----
	int writes, writesTic;
	double msTic, msPeak;

	// ---- settings --------------------------------------------------------------------------------------
	clearscope static bool B(Name n, bool def) { let c = RSQGD_CvKeep.Find(n); return c ? c.GetBool() : def; }
	clearscope static int I(Name n, int def) { let c = RSQGD_CvKeep.Find(n); return c ? c.GetInt() : def; }
	clearscope static double F(Name n, double def) { let c = RSQGD_CvKeep.Find(n); return c ? c.GetFloat() : def; }

	// every setting that changes the colours (re-written within a second when one moves)
	String Settings()
	{
		static const String NAMES[] = {
			"rsqgd_enabled", "rsqgd_planes", "rsqgd_liquids", "rsqgd_liquid_own", "rsqgd_living", "rsqgd_height",
			"rsqgd_profile", "rsqgd_groupby", "rsqgd_darkboost", "rsqgd_blend", "rsqgd_strength",
			"rsqgd_ceil_r", "rsqgd_ceil_g", "rsqgd_ceil_b", "rsqgd_floor_r", "rsqgd_floor_g", "rsqgd_floor_b",
			"rsqgd_c_floor_mode", "rsqgd_c_ceil_mode", "rsqgd_c_palette", "rsqgd_c_jitter", "rsqgd_c_strength",
			"rsqgd_c_floor_gain", "rsqgd_c_ceil_gain", "rsqgd_c_shape", "rsqgd_c_rate", "rsqgd_c_depth",
			"rsqgd_c_liquid", "rsqgd_hazards", "rsqgd_secrets", "rsqgd_things", "rsqgd_things_doors",
			"rsqgd_things_strength", "rsqgd_reroll", "rsqgd_seed", "rsqgd_items", "rsqgd_guess",
			"rsqgd_variety", "rsqgd_roomcol", "rsqgd_harmony", "rsqgd_drift", "rsqgd_mixpulse", "rsqgd_skytint",   // variety.zs
			"rsqgd_tl_mode", "rstl_on" };   // Texture Lights Mode (below)
		// (structure lane 2026-12-21: two sums over the values, the settings found once a map. It built one long text of all 45,
		// each found by name, once a second: the largest single hitch of the series' scripts, on the same step of every second)
		if (sigCv.Size() != NAMES.Size())
		{
			sigCv.Clear();
			for (int i = 0; i < NAMES.Size(); i++) sigCv.Push(CVar.FindCVar(NAMES[i]));
		}
		int h1 = 17, h2 = 29;
		for (int i = 0; i < sigCv.Size(); i++)
		{
			let c = sigCv[i];
			int v = 0x7FFFFFF;      // (a setting that is not there)
			if (c) { v = c.GetInt(); v = v * 8191 + int((c.GetFloat() - v) * 4096.0); }      // the whole part and the rest: a seed is too large for one number of both
			h1 = h1 * 31 + v; h2 = (h2 ^ v) * 16777619 + i;
		}
		return String.Format("%d %d", h1, h2);
	}
	private transient Array<CVar> sigCv;

	// ---- colour helpers --------------------------------------------------------------------------------
	clearscope static int Pack(int r, int g, int b) { return (clamp(r, 0, 255) << 16) | (clamp(g, 0, 255) << 8) | clamp(b, 0, 255); }
	clearscope static int Scale(int c, double k)
	{
		return Pack(int(((c >> 16) & 255) * k + 0.5), int(((c >> 8) & 255) * k + 0.5), int((c & 255) * k + 0.5));
	}
	clearscope static int Mix(int a, int b, double t)
	{
		t = clamp(t, 0.0, 1.0);
		int ar = (a >> 16) & 255, ag = (a >> 8) & 255, ab = a & 255;
		return Pack(int(ar + (((b >> 16) & 255) - ar) * t + 0.5), int(ag + (((b >> 8) & 255) - ag) * t + 0.5), int(ab + ((b & 255) - ab) * t + 0.5));
	}
	clearscope static int Add(int a, int b)
	{
		return Pack(((a >> 16) & 255) + ((b >> 16) & 255), ((a >> 8) & 255) + ((b >> 8) & 255), (a & 255) + (b & 255));
	}
	// grey of the same brightness, leaning cold: slow motion's drained look
	clearscope static int Drain(int c)
	{
		int y = (((c >> 16) & 255) * 30 + ((c >> 8) & 255) * 59 + (c & 255) * 11) / 100;
		return Pack(y * 80 / 100, y * 92 / 100, y * 115 / 100 + 10);
	}
	clearscope static int RotHue(int c, double deg)
	{
		double r = ((c >> 16) & 255) / 255., g = ((c >> 8) & 255) / 255., b = (c & 255) / 255.;
		double mx = max(r, max(g, b)), mn = min(r, min(g, b)), d = mx - mn, h = 0;
		if (d > 0)
		{
			if (mx == r) h = 60 * ((g - b) / d);
			else if (mx == g) h = 60 * ((b - r) / d + 2);
			else h = 60 * ((r - g) / d + 4);
		}
		double s = mx > 0 ? d / mx : 0, v = mx;
		h += deg;
		h -= 360 * floor(h / 360);
		double hp = h / 60;
		int seg = int(hp) % 6;
		double f = hp - floor(hp), p = v * (1 - s), q = v * (1 - s * f), t = v * (1 - s * (1 - f));
		if (seg == 0) { r = v; g = t; b = p; }
		else if (seg == 1) { r = q; g = v; b = p; }
		else if (seg == 2) { r = p; g = v; b = t; }
		else if (seg == 3) { r = p; g = q; b = v; }
		else if (seg == 4) { r = t; g = p; b = v; }
		else { r = v; g = p; b = q; }
		return Pack(int(r * 255 + 0.5), int(g * 255 + 0.5), int(b * 255 + 0.5));
	}
	clearscope static int Hash(int x)
	{
		x ^= (x >>> 16); x *= 0x7feb352d; x ^= (x >>> 15); x *= 0x846ca68b; x ^= (x >>> 16);
		return x;
	}

	const HUE_MAX = 6.0;          // Hue Drift's most turns a minute (GD9)
	// the pulse shapes, 0..1 (all slow; nothing flashes)
	clearscope static double Wave01(int shape, double x)
	{
		if (shape == 2)
		{
			double f = x - floor(x);
			double a = (f / 0.07), b = ((f - 0.28) / 0.07);
			return clamp(exp(-a * a) + 0.6 * exp(-b * b), 0.0, 1.0);
		}
		if (shape == 3)
		{
			double v = 0.5 * sin(x * 360) + 0.3 * sin(x * 360 * 2.7 + 50) + 0.2 * sin(x * 360 * 5.3 + 120);
			return 0.5 + 0.5 * v;
		}
		return 0.5 + 0.5 * sin(x * 360);
	}

	// ---- map start -------------------------------------------------------------------------------------
	// LIVE MENU: a map never starts or loads held still by the page (a save never carries the page's freeze)
	override void WorldUnloaded(WorldEvent e)
	{
		if (preview) SetPreview(false);
	}

	override void WorldLoaded(WorldEvent e)
	{
		if (preview) { Level.setFrozen(previewWasFrozen != 0); preview = false; }
		// THE NEW DEFAULT, ONCE (owner 2026-12-15 18:38: "darkdoom default change to darkdoom lite"): an install that still
		// holds the old default, Compress, moves to DarkDoom Lite one time; any other choice is the player's and stays
		let lo = RSQGD_CvKeep.Find("rsqgd_ddz_lite_once"), lm = RSQGD_CvKeep.Find("ddz_mode");
		if (lo && lm && !lo.GetBool()) { if (lm.GetInt() == 2) lm.SetInt(10); lo.SetBool(true); }
		if (e.IsSaveGame) return;
		int n = Level.Sectors.Size();
		origCol0.Clear(); origCol1.Clear(); origH0.Clear(); origH1.Clear(); liq0.Clear(); liq1.Clear(); group.Clear();
		base0.Clear(); base1.Clear(); hsh.Clear(); cdist.Clear(); last0.Clear(); last1.Clear(); lastH0.Clear(); lastH1.Clear();
		flareUntil.Clear(); flareCol.Clear(); flares.Clear(); liquids.Clear(); special.Clear(); specials.Clear();
		watch.Clear(); watchF.Clear(); watchC.Clear();

		double x0 = 1e9, x1 = -1e9, y0 = 1e9, y1 = -1e9;
		for (int i = 0; i < Level.Vertexes.Size(); i++)
		{
			Vector2 p = Level.Vertexes[i].p;
			x0 = min(x0, p.x); x1 = max(x1, p.x); y0 = min(y0, p.y); y1 = max(y1, p.y);
		}
		mapCx = (x0 + x1) / 2; mapCy = (y0 + y1) / 2;
		guessUsed = rsqgd_guess ? 1 : 2;

		for (int i = 0; i < n; i++)
		{
			Sector s = Level.Sectors[i];
			origCol0.Push(int(s.GetGlowColor(Sector.floor)));
			origCol1.Push(int(s.GetGlowColor(Sector.ceiling)));
			origH0.Push(s.GetGlowHeight(Sector.floor));
			origH1.Push(s.GetGlowHeight(Sector.ceiling));
			liq0.Push(RSQGD_Liquid.Classify(s.GetTexture(Sector.floor), s, Sector.floor));
			liq1.Push(RSQGD_Liquid.Classify(s.GetTexture(Sector.ceiling), s, Sector.ceiling));
			if (liq0[i] != 0 || liq1[i] != 0) liquids.Push(i);
			int g = 0, nt = s.CountTags();
			for (int t = 0; t < nt; t++) g = max(g, s.GetTag(t));
			group.Push(g);
			if (nt > 0)
			{
				watch.Push(i);
				watchF.Push(int(s.GetTexture(Sector.floor)));
				watchC.Push(int(s.GetTexture(Sector.ceiling)));
			}
			base0.Push(-1); base1.Push(-1);
			hsh.Push(Hash(i * 7919 + 13));
			cdist.Push((s.centerspot - (mapCx, mapCy)).Length());
			last0.Push(NOWRITE); last1.Push(NOWRITE); lastH0.Push(NOWRITE); lastH1.Push(NOWRITE);
			flareUntil.Push(0); flareCol.Push(0);
			int sp = 0;
			if (s.damageamount > 0 && liq0[i] == 0) sp = 1;
			else if (s.isSecret()) sp = 2;
			else if (TexMan.GetName(s.GetTexture(Sector.floor)).Left(4) ~== "GATE") sp = 3;   // teleporter pads
			special.Push(sp);
			if (sp) specials.Push(i);
		}

		// the colour seed (see ChooseSeed) and the look
		let ses = RSQGD_Session(StaticEventHandler.Find("RSQGD_Session"));
		seed = ChooseSeed(ses);
		deathsSeen = ses ? ses.deaths : 0;
		lastRollTic = 0;
		dawnSeen = 0;
		live = true;
		VarietyMapStart();
		CacheSettings();
		RestoreDarkDoomZ();
		RebuildLook();
		ScanThings();
		SpawnLiquidLights();
		ready = true;
		VarietyLog();
		for (int i = 0; i < n; i++) WriteSector(i);
		sig = Settings();
		lightSig = LightSample();
		if (I("rsqgd_debug", 0) > 0)
		{
			Console.Printf("[RSQGD] map %s: %d sectors, %d liquid, %d hazard/secret, %d lines glowing, profile %s, seed %d",
				Level.MapName, n, liquids.Size(), specials.Size(), lnIdx.Size(), look.title, seed);
		}
	}

	// THE COLOUR SEED. Every random colour is a hash of (seed, room, plane): the same seed gives the same map, so a
	// setting moved re-tints without reshuffling. When it changes follows Re-roll Colours:
	//   0 Never           the seed in rsqgd_seed (Shuffle Profile Now writes a new one there)
	//   1 Every Map       a new seed each map (1.1's way)
	//   2 On Each Death   a new seed after the player died (also across a reload of the map or a save)
	//   3 On Each Level-Up / 4 Every N Minutes   kept across maps (in the session), new on the event
	int ChooseSeed(RSQGD_Session ses)
	{
		int mode = rsqgd_reroll;
		if (mode == 0) return rsqgd_seed;
		bool roll = mode == 1 || mode == 5 || !ses || ses.seed == 0 || (mode == 2 && ses.deaths != ses.deathsAtRoll);
		if (roll && ses) { ses.seed = random[RSQGDSeed](1, 0x7FFFFFF); ses.deathsAtRoll = ses.deaths; }
		return ses ? ses.seed : random[RSQGDSeed](1, 0x7FFFFFF);
	}

	// (SequenceBusy, the per-machine form, was cut 2026-11-16: unused since SequenceBusySynced below)
	// THE SAME ANSWER ON EVERY MACHINE (rig/README follow-up 2026-11-09, owner: "fix color drift"): the Randomize Colours
	// key is a network event, so whether it re-rolls must not depend on anything one machine sees alone. dnMix is the
	// console player's own red map (RSQ SlowMo answers "down.redmap" per machine), so a re-roll could happen on some
	// machines and not others and the colours (and the seed) drift apart. Here DOWN counts when ANY player is down
	// (SlowMo's "down.any", synced play state); the miniboss tint and a timed tint are synced already.
	bool SequenceBusySynced()
	{
		if (mbMix > 0.001 || tintUntil > Level.maptime || (lfEnd > 0 && lfEnd + LF_SETTLE > Level.maptime) || MayhemOn()) return true;
		let s = FindSvc("RSQSM_Service");
		return s && s.GetInt("down.any") == 1;
	}

	void Reroll()
	{
		let ses = RSQGD_Session(StaticEventHandler.Find("RSQGD_Session"));
		int s = random[RSQGDSeed](1, 0x7FFFFFF);
		if (ses) { ses.seed = s; ses.deathsAtRoll = ses.deaths; }
		if (rsqgd_reroll == 0) { s = s & 0xFFFF; let c = RSQGD_CvKeep.Find("rsqgd_seed"); if (c) c.SetInt(s); }
		seed = s;
		lastRollTic = Level.maptime;
		RebuildLook();
		dirty = true;
		cursor = 0;
		sig = Settings();
	}

	// ---- the look: the profile's colours for every plane (a pass over the sectors, only when it changes) ----
	// 2026-12-15: lookSerial counts every rebuild, so other mods (RSQ GITD Neon) can follow a re-roll or a profile live.
	// ---- TEXTURE LIGHTS MODE (owner 2026-12-17: "i'd like the two to work together") ----------------------
	// RSQ Texture Lights finds the lamps drawn in the map's textures, makes them glow in the dark and paints their light
	// on the floors. Found by name (its RSTL_Service; nothing links): without it, or with it off, this row does nothing.
	//   1 Lamps Light The Rooms: the floor and ceiling bands are off (cPlanes), so a room's light is its own lamps'; the
	//     darkness, the liquids, switches, exits, Neon Walls and every reaction stay.
	//   2 Lamp Colors: each room's bands take the color of the lamps that light it (Texture Lights' "sector.colour":
	//     its own lamps, or a dimmer mix of a neighbour's); a room no lamp lights has no band. The lamps are found over
	//     the first tics of a map, and one can be shot out: Second() rebuilds the colors when "lamps.sig" moves.
	// The other way round, Texture Lights leaves the liquid floors to this mod's Liquids Glow (its service.zs).
	int tlMode;
	int tlSig;
	transient Service tlSvc;
	transient bool tlLooked;

	Service TL()
	{
		if (!tlLooked)
		{
			tlLooked = true;
			let it = RSQGD_Lookup.Find("RSTL_Service");
			Service s;
			if (it) while (s = it.Next()) if (s.GetClassName() == 'RSTL_Service') { tlSvc = s; break; }
		}
		return tlSvc;
	}

	int ReadTLMode()
	{
		int m = rsqgd_tl_mode;
		if (m <= 0) return 0;
		let s = TL();
		return s && s.GetInt("enabled") == 1 ? m : 0;
	}

	void LampColours()
	{
		let s = TL();
		if (!s) return;
		tlSig = s.GetInt("lamps.sig");
		int n = group.Size();
		for (int i = 0; i < n; i++)
		{
			int c = s.GetInt("sector.colour", "", i);
			base0[i] = c;
			base1[i] = c;
		}
	}

	void RebuildLook()
	{
		lookSerial++;
		if (!look) look = new("RSQGD_Look");
		int p = rsqgd_profile;
		if (p == 1) p = RSQGD_Profiles.FIRST_NAMED + (Hash(seed ^ 0x51ED) & 0x7FFFFFFF) % (RSQGD_Profiles.Count() - RSQGD_Profiles.FIRST_NAMED);
		activeProfile = p;
		if (p == 0) look.FromCustom(); else look.FromRow(p);
		look.strength *= rsqgd_strength;
		if (p != 0) look.height = look.height * rsqgd_height / 64.0;
		int gb = rsqgd_groupby;
		bool byTag = gb == 1 || (gb == 0 && (p == 2 || p == 0));
		int n = group.Size();
		PickScheme();                              // VARIETY (variety.zs): the map's harmony scheme, from the seed
		bool vary = fam.Size() == n && (vRoom > 0 || vScheme > 0 || vSky);
		for (int i = 0; i < n; i++)
		{
			int key = byTag ? group[i] : i + 100000;
			base0[i] = PickColour(look.floorAny, look.floorPal, key, 1);
			base1[i] = PickColour(look.ceilAny, look.ceilPal, key, 2);
			if (vary) VarietyColour(i, key);       // texture families, harmony, sky tint
		}
		if (tlMode == 2) LampColours();            // Texture Lights Mode: Lamp Colors (below)
		AssignShapes();                            // each room's pulse (the look's own unless Mixed Pulses)
		if (rsqgd_blend) BlendNeighbours();
		DriftAll();                                // the drift's turned copies (variety.zs)
	}

	int PickColour(bool any, Array<int> pal, int key, int plane)
	{
		int h = Hash(Hash(key * 31 + plane) ^ seed);
		if (any)
		{
			// 1.1: each channel random(25, 255)
			return Pack(25 + (h & 0xFF) % 231, 25 + ((h >> 8) & 0xFF) % 231, 25 + ((Hash(h) >> 4) & 0xFF) % 231);
		}
		if (pal.Size() == 0) return -1;
		int c = pal[(h >>> 1) % pal.Size()];
		if (look.jitter > 0) c = Scale(c, 1.0 + look.jitter * ((((h >> 12) & 0xFF) / 127.5) - 1.0));
		return c;
	}

	// Seamless rooms (RS Radiance's idea): each room's floor colour pulled halfway toward its neighbours' average,
	// so a room made of several sectors reads as one colour. One pass over the lines.
	void BlendNeighbours()
	{
		int n = group.Size();
		Array<int> sr0, sg0, sb0, cnt;
		for (int i = 0; i < n; i++) { sr0.Push(0); sg0.Push(0); sb0.Push(0); cnt.Push(0); }
		for (int l = 0; l < Level.Lines.Size(); l++)
		{
			Line ln = Level.Lines[l];
			if (!ln.frontsector || !ln.backsector) continue;
			int a = ln.frontsector.Index(), b = ln.backsector.Index();
			if (a == b || base0[a] < 0 || base0[b] < 0) continue;
			sr0[a] += (base0[b] >> 16) & 255; sg0[a] += (base0[b] >> 8) & 255; sb0[a] += base0[b] & 255; cnt[a]++;
			sr0[b] += (base0[a] >> 16) & 255; sg0[b] += (base0[a] >> 8) & 255; sb0[b] += base0[a] & 255; cnt[b]++;
		}
		for (int i = 0; i < n; i++)
			if (cnt[i] > 0 && base0[i] >= 0) base0[i] = Mix(base0[i], Pack(sr0[i] / cnt[i], sg0[i] / cnt[i], sb0[i] / cnt[i]), 0.5);
	}

	// ---- one plane -------------------------------------------------------------------------------------
	bool Touched(int i)
	{
		if (mbMix > 0.001 || smMix > 0.001 || dnMix > 0.001 || mayMix > 0.001 || combo > 0.001 || flareUntil[i] > Level.maptime) return true;
		// a timed tint (another mod's "event.tint": the Boss meter's heartbeat, a Big Boss due) and the life flash reach the
		// planes with no glow of their own too, as the Boss tint does (GD3, 2026-11-16)
		if (tintUntil > Level.maptime || (lfEnd > 0 && lfEnd + LF_SETTLE > Level.maptime)) return true;
		return waveOn && abs(wdist[i] - waveR) < WAVE_W;
	}

	void ComputePlane(int i, bool ceil, out int col, out double h)
	{
		int orig = ceil ? origCol1[i] : origCol0[i];
		col = orig;
		h = ceil ? origH1[i] : origH0[i];
		if (!cOn) return;
		if (ceil && NoCeiling(i)) { col = -1; h = 0; return; }   // (deep.zs: no glow from a ceiling that is not to be seen)
		double t = Level.maptime / 35.0;
		int lq = ceil ? liq1[i] : liq0[i];
		int own = cOwn;                        // 0 like 1.1, 1 the profile decides, 2 always their own colour
		bool liquidsOn = cLiquids;
		bool living = cLiving;
		int b = ceil ? base1[i] : base0[i];
		if (driftOn) b = ceil ? dbase1[i] : dbase0[i];   // AMBIENT DRIFT: the base turned by the rolling slice (variety.zs)
		int c = -2;
		double k = 1, hh = look.height;

		if (lq != 0 && liquidsOn && own != 0)
		{
			int cls = RSQGD_Liquid.ClassOf(lq);
			bool listed = RSQGD_Liquid.Listed(lq);
			int style = own == 2 ? 0 : look.liquid;
			if (cls <= 0)
			{
				// listed, class unknown: only the flat's own colour is known (the engine's)
				if (!Touched(i)) { col = 0; return; }
				c = b >= 0 ? b : 0x606060;
			}
			else
			{
				if (style == 0 && !living && listed && !Touched(i)) { col = 0; return; }
				int lc = RSQGD_Liquid.Colour(cls);
				if (style == 1 && b >= 0) lc = Mix(lc, b, 0.5);
				else if (style == 2 && b >= 0) lc = b;
				c = lc;
				hh = 128 * cHeight / 64.0;
				k *= cStrength;                // the Strength slider reaches the liquids too (GD12)
				if (living)
				{
					double w = 0.5 + 0.5 * sin((t * RSQGD_Liquid.Rate(cls) / 60.0 + (hsh[i] & 1023) / 1024.0) * 360);
					k *= 0.72 + 0.45 * w;
					hh *= 0.85 + 0.3 * w;
				}
			}
		}

		if (c == -2)
		{
			int sp = special[i];
			if (sp == 1 && cHazards && !ceil)
			{
				// a floor that hurts and is not a known liquid: a slow red warning throb
				c = 0xC02000;
				double w = 0.5 + 0.5 * sin(t * 40 / 60.0 * 360);
				k *= (0.55 + 0.6 * w) * cStrength;
				hh = 72 * (0.8 + 0.4 * w) * cHeight / 64.0;     // Strength and Glow Height reach it (GD12)
			}
			else if (sp == 2 && cSecrets && Level.Sectors[i].isSecret())
			{
				c = 0xFFD040;
				double w = 0.5 + 0.5 * sin((t * 20 / 60.0 + (hsh[i] & 255) / 256.0) * 360);
				k *= (0.3 + 0.5 * w) * cStrength;
				hh = 48 * cHeight / 64.0;
			}
			else if (sp == 3 && cThings)
			{
				// a teleporter pad: a cyan shimmer up the walls around it
				c = 0x30C8FF;
				double w = 0.5 + 0.5 * sin((t * 30 / 60.0 + (hsh[i] & 255) / 256.0) * 360);
				k *= (0.6 + 0.5 * w) * cStrength;
				hh = 96 * (0.8 + 0.4 * w) * cHeight / 64.0;
			}
			else
			{
				if (!cPlanes || b < 0)
				{
					// no floor/ceiling glow here: the map's own, or the listed flat's own switched off
					if (lq != 0 && RSQGD_Liquid.Listed(lq) && orig == 0 && !liquidsOn) col = -1;
					if (!Touched(i)) return;
					b = 0x404040;
				}
				c = b;
				k *= look.strength * (ceil ? look.ceilGain : look.floorGain);
				// rate = turns per minute; NOTHING FLASHES (GD9, 2026-11-16): the drift at most 6 turns a minute (36 degrees a
				// second, the most Randomize Current Look gives it), whatever Pulse Speed says (it allows 90: 540 a second)
				// each room's own shape (variety.zs AssignShapes: the look's, unless Mixed Pulses), the old six exactly as before
				int sh = shp[i];
				if (sh == 4) c = RotHue(c, t * clamp(srate[i], 0.0, HUE_MAX) * 6.0);
				else if (sh > 0)
				{
					double km, hm;
					ShapeMul(sh, t, srate[i], sdepth[i], hsh[i], cdist[i], km, hm);
					k *= km;
					hh *= hm;
				}
			}
		}

		if (cDark)
		{
			double dk = clamp((200 - Level.Sectors[i].lightlevel) / 200.0, 0.0, 1.0);
			k *= 1 + 0.6 * dk;
			hh *= 1 + 0.4 * dk;
		}
		if (combo > 0) { k *= 1 + combo; hh *= 1 + combo * 0.6; }
		c = Scale(c, k);
		int ownC = c;                      // the map's own colour here, before any reaction (the life flash's second part)
		if (smMix > 0) c = Mix(c, Drain(c), smMix);
		if (mbMix > 0)
		{
			double beat = Wave01(2, t * 72 / 60.0);
			c = Mix(c, Scale(mbColour, 0.5 + 0.7 * beat), mbMix);
			hh += mbMix * (24 + 64 * beat);
		}
		if (tintUntil > Level.maptime) c = Mix(c, tintColour, 0.7);
		if (dnMix > 0)
		{
			// DOWN (RSQ SlowMo, owner 11-06): every room deep blood red, beating like a slow heart, the glow climbing the walls
			double beat = Wave01(2, t * 60 / 60.0);
			c = Mix(c, Scale(DOWN_RED, 0.55 + 0.6 * beat), dnMix);
			hh += dnMix * (48 + 72 * beat);
		}
		if (mayMix > 0) MayhemPlane(c, hh, t);   // the cigarette's smoke mayhem (mayhem.zs)
		if (lfEnd > 0 && lfEnd + LF_SETTLE > Level.maptime) LifeFlash(c, hh, ownC);
		if (waveOn)
		{
			double dw = abs(wdist[i] - waveR);
			if (dw < WAVE_W)
			{
				double a = 1 - dw / WAVE_W;
				a *= a * clamp(1.2 - waveR / max(waveMax, 1.0), 0.25, 1.0);
				c = Add(Scale(c, 1 - 0.7 * a), Scale(waveCol, 1.3 * a));
				hh += 160 * a;
			}
		}
		int fu = flareUntil[i];
		if (fu > Level.maptime)
		{
			double a = (fu - Level.maptime) / double(FLARE_TICS);
			c = Add(c, Scale(flareCol[i], 1.4 * min(a, 1.0)));
			hh += 140 * min(a, 1.0);
		}
		if (c == 0) c = 0x010101;          // 0 would hand the plane to its flat; black stays black
		col = c;
		h = clamp(hh, 0.0, 2048.0);
	}

	// THE LIFE FLASH (design/DOWN_LIVES_MINIBOSS_TIERS.md 3, owner 2026-11-16 00:58-01:00: "real white"): RSQ Score asks it
	// by name when a Score life is spent (service "event.lifeflash", doubleArg its length, 5 s). The first LF_GREY tics the
	// whole map's glow is grey and white, swinging slowly between the two (once a second: well under the 3 a second
	// Photosensitive Mode guards against) and climbing the walls; then, to the end, the map's OWN colours (the profile's,
	// before slow motion's drain or any other reaction) shown strongly; then over LF_SETTLE it eases back to whatever the
	// glow is doing. Every reaction before it is drawn under it (it is the last word on the colour). Synced play state.
	const LF_GREY = 105;          // 3 s of grey and white
	const LF_SETTLE = 35;         // the settle back, 1 s after the end
	const LF_GREYCOL = 0x9AA0AA;
	void StartLifeFlash(double secs)
	{
		lfStart = Level.maptime;
		lfEnd = Level.maptime + int(max(secs, 3.5) * 35);
		BuildNear();
		dirty = true;
		if (I("rsqgd_debug", 0) > 0) Console.Printf("[RSQGD] life flash t%d: grey and white until t%d, the map's own colours strongly until t%d, settled by t%d", lfStart, lfStart + LF_GREY, lfEnd, lfEnd + LF_SETTLE);
	}
	void LifeFlash(out int c, out double hh, int ownC)
	{
		int el = Level.maptime - lfStart;
		if (el < 0) return;
		if (el < LF_GREY)
		{
			double beat = 0.5 - 0.5 * cos(el * 360.0 / 35.0);     // 0 grey .. 1 white, once a second, from grey
			c = Mix(c, Mix(LF_GREYCOL, 0xFFFFFF, beat), 0.95);
			hh = max(hh, 120 + 80 * beat);
			return;
		}
		// the map's own colours, strongly (brightened, the glow high), then eased away over the settle
		double k = Level.maptime < lfEnd ? 1.0 : clamp(1.0 - (Level.maptime - lfEnd) / double(LF_SETTLE), 0.0, 1.0);
		int strong = Scale(ownC == 0 ? 0x404040 : ownC, 1.9);
		c = Mix(c, strong, 0.9 * k);
		hh = hh + (max(hh, 160.0) - hh) * k;
	}

	// Nothing is laid over the rooms' own glow just now (every reaction ComputePlane knows; a room's own flare is asked apart).
	bool Calm()
	{
		int now = Level.maptime;
		return !(mbMix > 0) && !(smMix > 0) && !(dnMix > 0) && !(mayMix > 0) && !(combo > 0) && tintUntil <= now && !waveOn && !(lfEnd > 0 && lfEnd + LF_SETTLE > now);
	}

	// A ROOM'S GLOW, WRITTEN (rebuild 2026-12-22, blueprint step 2). Floor and ceiling were each worked out from nothing, with every
	// question and the pulse's sines asked twice. In a room with no liquid and nothing special about it, while nothing is
	// going on (nearly every write), both share one pulse and one darkness boost, worked out once here; the sums are ComputePlane's
	// own, in its order. Everything else goes to ComputePlane as before.
	// (Not moved into the shader, which the blueprint proposed: the engine draws the wall's glow from the room's own color, and Environment's
	// rain, the monsters' tint and Miniboss read it there. They would all stand still.)
	transient RSTL_Handler field;      // the painter's log (rstl/field.zs LogGlow)
	void WriteSector(int i)
	{
		Sector s = Level.Sectors[i];
		int was = writes;
		if (cOn && cPlanes && !liq0[i] && !liq1[i] && !special[i] && !NoCeiling(i) && flareUntil[i] <= Level.maptime && Calm())
		{
			int b0 = driftOn ? dbase0[i] : base0[i], b1 = driftOn ? dbase1[i] : base1[i];
			double t = Level.maptime / 35.0, km = 1, hm = 1, turn = 0, dk = 0;
			int sh = shp[i];
			if (b0 >= 0 || b1 >= 0)
			{
				if (sh == 4) turn = t * clamp(srate[i], 0.0, HUE_MAX) * 6.0;
				else if (sh > 0) ShapeMul(sh, t, srate[i], sdepth[i], hsh[i], cdist[i], km, hm);
				if (cDark) dk = clamp((200 - s.lightlevel) / 200.0, 0.0, 1.0);
			}
			for (int p = 0; p < 2; p++)
			{
				int c = p ? b1 : b0;
				double h;
				if (c < 0) { c = p ? origCol1[i] : origCol0[i]; h = p ? origH1[i] : origH0[i]; }
				else
				{
					double k = 1;
					h = look.height;
					k *= look.strength * (p ? look.ceilGain : look.floorGain);
					if (sh == 4) c = RotHue(c, turn);
					else if (sh > 0) { k *= km; h *= hm; }
					if (cDark) { k *= 1 + 0.6 * dk; h *= 1 + 0.4 * dk; }
					c = Scale(c, k);
					if (c == 0) c = 0x010101;
					h = clamp(h, 0.0, 2048.0);
				}
				PutPlane(s, i, p, c, h);
			}
		}
		else
		{
			int c; double h;
			ComputePlane(i, false, c, h);
			PutPlane(s, i, 0, c, h);
			ComputePlane(i, true, c, h);
			PutPlane(s, i, 1, c, h);
		}
		if (writes == was) return;
		if (!field) field = RSTL_Handler(EventHandler.Find("RSTL_Handler"));
		if (field) field.LogGlow(i);
	}
	void PutPlane(Sector s, int i, int p, int c, double h)
	{
		int hi = int(h);
		if (p) { if (c == last1[i] && hi == lastH1[i]) return; last1[i] = c; lastH1[i] = hi; }
		else { if (c == last0[i] && hi == lastH0[i]) return; last0[i] = c; lastH0[i] = hi; }
		s.SetGlowColor(p, c); s.SetGlowHeight(p, h);      // (Sector.floor 0, Sector.ceiling 1)
		writes++;
	}

	bool Reacting()
	{
		return mbMix > 0.001 || smMix > 0.001 || dnMix > 0.001 || combo > 0.001 || tintUntil > Level.maptime - 2
			|| (lfEnd > 0 && lfEnd + LF_SETTLE > Level.maptime - 2);
	}

	bool Animating()
	{
		return anyShape || mbMix > 0.001 || smMix > 0.001 || dnMix > 0.001 || mayMix > 0.001 || combo > 0.001 || tintUntil > Level.maptime - 2
			|| (lfEnd > 0 && lfEnd + LF_SETTLE > Level.maptime - 2);
		// (Secret Rooms Shimmer no longer keeps the whole map animating, GD16: its rooms are written with the other
		// specials, WorldTick)
	}

	int LightSample()
	{
		int n = Level.Sectors.Size(), s = 0;
		for (int k = 0; k < 16 && n > 0; k++) s = s * 31 + Level.Sectors[(k * 7919) % n].lightlevel;
		return s;
	}

	void BuildNear()
	{
		nearSet.Clear();
		int n = group.Size(), ps = 0;
		for (int p = 0; p < MAXPLAYERS; p++)
		{
			if (!playeringame[p] || !players[p].mo) continue;
			Vector2 at = players[p].mo.pos.xy;
			ps++;
			for (int i = 0; i < n; i++)
			{
				Vector2 d = Level.Sectors[i].centerspot - at;
				if (d.x * d.x + d.y * d.y >= NEAR_R * NEAR_R) continue;
				if (ps > 1 && nearSet.Find(i) != nearSet.Size()) continue;      // (a second player's rooms may be in it already)
				nearSet.Push(i);
			}
		}
	}

	// ---- the tic ---------------------------------------------------------------------------------------
	override void WorldTick()
	{
		if (!ready) return;
		double t0 = MSTimeF();
		int now = Level.maptime;
		writesTic = writes;
		if (!live) { live = true; CacheSettings(); AfterLoad(); }
		if (randomizeAt > 0 && now >= randomizeAt) { RandomizeApply(); WriteNow(); }
		if (shuffleAt > 0 && now >= shuffleAt) { shuffleAt = 0; CacheSettings(); Reroll(); WriteNow(); }
		// LIVE MENU: while the page is open a setting is read every tic and the whole map written at once
		if (preview && Settings() != sig) { CacheSettings(); SettingsMoved(); WriteNow(); }
		if (rsqgd_enabled != cOn) SwitchNow();     // the glow and the darkness switch together (SwitchNow)

		if (now % 35 == 17) Second();
		if (now % 10 == 3) { PollMiniboss(); PollBonsai(); }
		if (now % 4 == 1) { PollSlowMo(); PollScore(); }
		Darken(mbLive > 0 && rsqgd_mb_darken && rsqgd_mb);
		DropDark();
		MayhemTick();
		double mbT = (mbLive > 0 && rsqgd_mb) ? 0.85 : 0.0;
		if (mbMix != mbT) { mbMix = mbMix < mbT ? min(mbT, mbMix + 0.03) : max(mbT, mbMix - 0.02); if (mbMix < 0.001) dirty = true; }
		if (combo > 0 && now - comboTic > 35 * 4) { combo = max(0.0, combo - 0.01); if (combo == 0) dirty = true; }
		if (tintUntil == now || (lfEnd > 0 && now >= lfEnd + LF_SETTLE && now <= lfEnd + LF_SETTLE + 2)) dirty = true;

		bool anim = Animating();
		// MIXED PULSES (variety.zs): when only some rooms pulse and no reaction is running, a still room near the players
		// needs no rewrite every tic (its drift comes with the drift's own slice, a change to show with the sweep below, which
		// skips them too unless something is to show). With one shape for the whole map (Variety off) no room is skipped:
		// every room pulses, or a reaction is on.
		bool still = anim && !Reacting();
		// one budget per tic: two thirds to the rooms near the players (cycling), the rest to the map
		int left = cBudget;
		if (anim && nearSet.Size() > 0)
		{
			int m = min(nearSet.Size(), cBudget * 2 / 3);
			for (int k = 0; k < m; k++)
			{
				nearCursor = (nearCursor + 1) % nearSet.Size();
				int i = nearSet[nearCursor];
				if (still && shp[i] == 0) continue;
				WriteSector(i);
			}
			left -= m;
		}
		// (living liquids only while GITD and Liquids Glow are on, GD16; a switch turned off is written once by Second's dirty)
		if (cOn && cLiquids && cLiving && now % 3 == 0) for (int k = 0; k < liquids.Size(); k++) WriteSector(liquids[k]);
		if (now % 3 == 1) for (int k = 0; k < specials.Size(); k++) { int sp = special[specials[k]]; if (sp == 1 || sp == 3 || (sp == 2 && cSecrets)) WriteSector(specials[k]); }
		for (int k = flares.Size() - 1; k >= 0; k--)
		{
			int i = flares[k];
			WriteSector(i);
			if (flareUntil[i] <= now) flares.Delete(k);
		}
		if (waveOn) WaveTick();
		DriftTick();                               // AMBIENT DRIFT (variety.zs): a rolling slice, when it is on
		if (dirty || anim)
		{
			// still map, a change to show: the whole budget; while something moves, the near rooms carry it and
			// the rest of the map follows in sixteenths
			int n = group.Size(), budget = anim ? clamp(n / 16, 8, max(8, left)) : cBudget;
			for (int k = 0; k < budget && n > 0; k++)
			{
				if (!still || dirty || shp[cursor] != 0) WriteSector(cursor);
				cursor++;
				if (cursor >= n) { cursor = 0; if (!anim) { dirty = false; break; } }
			}
		}
		ThingsTick();
		writesTic = writes - writesTic;
		msTic = MSTimeF() - t0;
		msPeak = max(msPeak, msTic);
		msSum += msTic; msN++;
	}

	// ---- LIVE MENU (owner 2026-12-15: "i cant open menu, navigate, randomize, close menu, over and over") ----------------
	// While this mod's own page (RSQGD_LiveMenu: the main page and Test and Debug) is the current menu, in a game played
	// alone, the menu stops pausing the game: menuactive is set to Menu.OnNoPause (writable from ui, base.zs:225; the
	// ticker skips the pause for it, p_tick.cpp:61), so the map keeps drawing and every change on the page shows behind
	// it. The world is frozen meanwhile (Level.setFrozen; monsters, missiles and specials stand still, the event
	// handlers' WorldTick still runs, p_tick.cpp:91-97), so nothing attacks while you choose. Any other menu (a submenu
	// that is not ours, a message box, the main menu) pauses as before. A netgame is left alone.
	override void UiTick()
	{
		bool want = !multiplayer && gamestate == GS_LEVEL && menuactive != Menu.Off && LivePage();
		if (want && menuactive == Menu.On) menuactive = Menu.OnNoPause;
		if (want == uiPreview) return;
		if (!want && menuactive == Menu.OnNoPause) menuactive = Menu.On;
		uiPreview = want;
		EventHandler.SendNetworkEvent("rsqgd_preview", want ? 1 : 0);
	}

	// GITD's two pages, and RSQ GITD Neon's page (by name: Neon has no link to this mod). One owner for the freeze: with
	// this build of GITD loaded Neon's page is handled here and Neon stands back (RSQGD_Service "live.menu"), so two
	// mods never save and put back each other's freeze.
	static ui bool LivePage()
	{
		let m = Menu.GetCurrentMenu();
		return m && (m is "RSQGD_LiveMenu" || m.GetClassName() == 'RSQNE_LiveMenu');
	}

	void SetPreview(bool on)
	{
		if (on == preview) return;
		preview = on;
		if (on) { previewWasFrozen = Level.isFrozen() & 1; Level.setFrozen(true); }
		else Level.setFrozen(previewWasFrozen != 0);
	}

	// every plane written this tic (as SwitchNow does), for the menu's buttons and its settings: the change shows at once
	void WriteNow()
	{
		for (int i = 0; i < group.Size(); i++) WriteSector(i);
		cursor = 0;
		dirty = false;
	}

	// a setting moved: the look rebuilt and the map to be written again (Second, once a second; SwitchNow at once)
	void SettingsMoved()
	{
		sig = Settings();
		// Guess Liquids by Name moved: every plane classified again (GD4, 2026-11-16: it was read only at the map's start)
		int gu = rsqgd_guess ? 1 : 2;
		if (gu != guessUsed) { guessUsed = gu; Reclassify(); }
		if (rsqgd_reroll == 0) seed = rsqgd_seed;
		RebuildLook();
		ScanThings();
		dirty = true;
	}

	// GLOW IN THE DARK SWITCHED ON OR OFF (2026-11-27 fix, rig check line 34): the darkness and the glow change in the
	// SAME tic. Until now DarkDoomZ's darkness followed the switch within a tic or two (its UiTick event, ddz.zs) while
	// the glow waited for Second (up to 35 tics) and then a budget of planes a tic: turning the glow back on left the map
	// almost black for about a second (frame mean grey 7.2 against 21.8 with the glow, 40.1 off). Now the switch is
	// read every tic (one cvar lookup); on a change the darkness is set here (ChangeLighting does nothing more if its
	// own event already did it) and every plane is written at once, one pass over the sectors as at the map's start.
	void SwitchNow()
	{
		CacheSettings();
		SettingsMoved();
		let ddz = RSQGD_DDZ_Handler(EventHandler.Find("RSQGD_DDZ_Handler"));
		if (ddz) ddz.ChangeLighting();
		lightSig = LightSample();
		for (int i = 0; i < group.Size(); i++) WriteSector(i);
		cursor = 0;
		dirty = false;
		if (I("rsqgd_debug", 0) >= 1)
			Console.Printf("[RSQGD] tic %d: Glow In The Dark switched %s: darkness and every plane (%d sectors) written this tic", Level.maptime, cOn ? "on" : "off", group.Size());
	}

	void Second()
	{
		CacheSettings();
		if (Settings() != sig) SettingsMoved();
		else if (tlMode == 2 && TL() && TL().GetInt("lamps.sig") != tlSig) { RebuildLook(); dirty = true; }   // lamps found or shot out
		int ls = LightSample();
		if (ls != lightSig) { lightSig = ls; if (rsqgd_darkboost) dirty = true; }
		// RSQ Environment's sky changed colour (dusk to night, a storm): Sky Tint follows it, in coarse steps
		if (vSky)
		{
			int wc = WeatherSky();
			if (wc >= 0 && (skyTint < 0 || abs(((wc >> 16) & 255) - ((skyTint >> 16) & 255)) + abs(((wc >> 8) & 255) - ((skyTint >> 8) & 255)) + abs((wc & 255) - (skyTint & 255)) > 36))
			{ skyTint = wc; RebuildLook(); dirty = true; }
		}
		for (int k = 0; k < watch.Size(); k++)
		{
			Sector s = Level.Sectors[watch[k]];
			int f = int(s.GetTexture(Sector.floor)), c = int(s.GetTexture(Sector.ceiling));
			if (f == watchF[k] && c == watchC[k]) continue;
			int i = watch[k];
			watchF[k] = f; watchC[k] = c;
			liq0[i] = RSQGD_Liquid.Classify(s.GetTexture(Sector.floor), s, Sector.floor);
			liq1[i] = RSQGD_Liquid.Classify(s.GetTexture(Sector.ceiling), s, Sector.ceiling);
			if ((liq0[i] != 0 || liq1[i] != 0) && liquids.Find(i) == liquids.Size()) liquids.Push(i);
			WriteSector(i);
		}
		if (Animating() || waveOn) BuildNear();
		int mins = rsqgd_reroll_min;
		if (rsqgd_reroll == 4 && mins > 0 && Level.maptime - lastRollTic >= mins * 60 * 35) Reroll();
		// 5 Each Dawn (owner 2026-12-17 02:16, the Arcade Look): new colors each map and each time RSQ Environment's day
		// turns to dawn ("day.time" 0). Without Environment, or with the map's own time, it is Every Map.
		if (rsqgd_reroll == 5)
		{
			let env = FindSvc("RSEnv_Service");
			int t = env ? env.GetInt("day.time") : -1;
			if (t == 0 && dawnSeen > 0 && !SequenceBusySynced()) Reroll();
			if (t >= 0 && !(t == 0 && dawnSeen > 0 && SequenceBusySynced())) dawnSeen = t;
		}
		CheckKeysHeld();
		ItemLightsSecond();
		driftHeld = SequenceBusySynced();         // the drift's clock stops while a sequence owns the glow (variety.zs)
		if (I("rsqgd_debug", 0) >= 2)
		{
			Console.Printf("[RSQGD] tic %d: %.3f ms (peak %.3f, avg %.4f over %d tics), %d writes so far this tic, %d total, near %d, lights %d, mb %.2f sm %.2f combo %.2f wave %d profile %s, drift %.2f deg%s",
				Level.maptime, msTic, msPeak, msN ? msSum / msN : 0., msN, writes - writesTic, writes, nearSet.Size(), LiveLights(), mbMix, smMix, combo, waveOn, look.title, driftDeg, driftHeld ? " (held)" : "");
			// the room under each player and its written glow, for the shapes and the drift over time
			for (int p = 0; p < MAXPLAYERS; p++)
			{
				if (!playeringame[p] || !players[p].mo || !players[p].mo.CurSector) continue;
				let s = players[p].mo.CurSector;
				int i = s.Index();
				if (i < shp.Size()) Console.Printf("[RSQGD]  player %d sector %d (%s) shape %d: floor %06X h %.0f ceil %06X h %.0f", p, i, FamName(fam[i]), shp[i],
					int(s.GetGlowColor(Sector.floor)) & 0xFFFFFF, s.GetGlowHeight(Sector.floor), int(s.GetGlowColor(Sector.ceiling)) & 0xFFFFFF, s.GetGlowHeight(Sector.ceiling));
			}
		}
		msSum = 0; msN = 0;
	}

	// every plane's liquid kind again (Guess Liquids by Name changed), and the hazard floors that depend on it
	void Reclassify()
	{
		liquids.Clear(); specials.Clear();
		for (int i = 0; i < group.Size(); i++)
		{
			Sector s = Level.Sectors[i];
			liq0[i] = RSQGD_Liquid.Classify(s.GetTexture(Sector.floor), s, Sector.floor);
			liq1[i] = RSQGD_Liquid.Classify(s.GetTexture(Sector.ceiling), s, Sector.ceiling);
			if (liq0[i] != 0 || liq1[i] != 0) liquids.Push(i);
			int sp = 0;
			if (s.damageamount > 0 && liq0[i] == 0) sp = 1;
			else if (s.isSecret()) sp = 2;
			else if (TexMan.GetName(s.GetTexture(Sector.floor)).Left(4) ~== "GATE") sp = 3;
			special[i] = sp;
			if (sp) specials.Push(i);
		}
		for (int i = 0; i < last0.Size(); i++) { last0[i] = NOWRITE; last1[i] = NOWRITE; }
		cursor = 0;
		if (I("rsqgd_debug", 0) > 0) Console.Printf("[RSQGD] liquids classified again (Guess Liquids by Name %s): %d liquid, %d hazard/secret/pad", guessUsed == 1 ? "on" : "off", liquids.Size(), specials.Size());
	}

	// a savegame came back: re-roll on a death if that is the setting, and re-write the map once
	void AfterLoad()
	{
		// a save from before Variety (variety.zs) has no per-room tables: worked out now, before anything is written
		if (fam.Size() != group.Size() || shp.Size() != group.Size()) { VarietyMapStart(); CacheSettings(); RebuildLook(); }
		let ses = RSQGD_Session(StaticEventHandler.Find("RSQGD_Session"));
		if (rsqgd_reroll == 2 && ses && ses.deaths != deathsSeen) { deathsSeen = ses.deaths; Reroll(); }
		for (int i = 0; i < last0.Size(); i++) { last0[i] = NOWRITE; last1[i] = NOWRITE; }
		dirty = true;
		cursor = 0;
		LoadSquareDropDark();
		RestoreDarkDoomZ();
		darkened = false;
	}

	// THE DROP DARKNESS'S HOLD OVER A LOAD (2026-12-07). ddz_mode and rsqgd_ddz_mode_saved are nosave now (CVARINFO: a menu
	// setting survives a load) and move together, while ddzModeHeld / ddzModeSaved come back with this handler from the
	// save. A save made while the hold was on, loaded after it had ended, would part them: held, with the player's own mode
	// live and nothing kept (and a mode he chose since put back over by the saved one at the window's end). So: a hold the
	// cvars still show keeps the cvars' own kept mode; one they do not is let go (DropDark takes it again from the live
	// mode, if the window is still on). The post-gain needs nothing here: darkened = false re-takes it the same way.
	void LoadSquareDropDark()
	{
		if (!ddzModeHeld) return;
		let ds = RSQGD_CvKeep.Find("rsqgd_ddz_mode_saved");
		if (ds && ds.GetInt() != -9999) { int v = ds.GetInt(); ddzModeSaved = (v >= 0 && v <= 12) ? v : 2; return; }
		ddzModeHeld = false;
	}

	override void PlayerDied(PlayerEvent e)
	{
		// the smoker died: the smoke mayhem ends now (the darkness goes back with it, DropDark)
		if (mayUntil > 0 && (!mayWho || (e.PlayerNumber >= 0 && e.PlayerNumber < MAXPLAYERS && players[e.PlayerNumber].mo == mayWho))) StopMayhem("the smoker died");
		if (rsqgd_reroll == 2 && multiplayer) Reroll();   // single player: the reload re-rolls
	}

	// ---- flares ----------------------------------------------------------------------------------------
	void Flare(int i, int col, int tics = FLARE_TICS)
	{
		if (i < 0 || i >= flareUntil.Size()) return;
		flareUntil[i] = Level.maptime + tics;
		flareCol[i] = col;
		if (flares.Find(i) == flares.Size()) flares.Push(i);
	}

	override void WorldThingDied(WorldEvent e)
	{
		if (ready && e.thing) MayhemKill(e.thing);   // the smoke mayhem's kill flashes (mayhem.zs)
		if (!ready || !e.thing || !cSplash || !cOn) return;
		let s = e.thing.CurSector;
		if (!s || e.thing.pos.z - e.thing.floorz > 24) return;
		int i = s.Index();
		int lq = liq0[i];
		if (lq == 0) return;
		int cls = RSQGD_Liquid.ClassOf(lq);
		Flare(i, cls > 0 ? Scale(RSQGD_Liquid.Colour(cls), 0.9) : 0x909090);
	}

	// ---- the level-up wave -----------------------------------------------------------------------------
	void StartWave(Vector2 at, int col, bool mayhem = false)
	{
		if (!rsqgd_enabled || (!mayhem && !rsqgd_wave)) return;   // (the smoke mayhem's waves are its own: mayhem.zs)
		int n = group.Size();
		wdist.Clear();
		waveMax = 0;
		for (int i = 0; i < n; i++)
		{
			double d = (Level.Sectors[i].centerspot - at).Length();
			wdist.Push(d);
			waveMax = max(waveMax, d);
		}
		waveMax = min(waveMax, 6000.0);
		int nb = int(waveMax / BUCKET) + 2;
		wbStart.Clear(); wbItems.Clear();
		for (int b = 0; b <= nb; b++) wbStart.Push(0);
		for (int i = 0; i < n; i++) { int b = min(int(wdist[i] / BUCKET), nb - 1); wbStart[b + 1]++; }
		for (int b = 1; b <= nb; b++) wbStart[b] += wbStart[b - 1];
		Array<int> fill; fill.Copy(wbStart);
		for (int i = 0; i < n; i++) wbItems.Push(0);
		for (int i = 0; i < n; i++) { int b = min(int(wdist[i] / BUCKET), nb - 1); wbItems[fill[b]] = i; fill[b]++; }
		waveOn = true;
		waveT0 = Level.maptime;
		waveCol = col;
		waveR = 0; waveRPrev = 0;
		let rfIt = ServiceIterator.Find("RSTL_Service");      // RSQ Texture Lights FIELD (build_field.py)
		Service rfS = rfIt ? rfIt.Next() : null;
		if (rfS) rfS.GetInt("wave", String.Format("%.1f %.1f", at.x, at.y), col);
	}

	void WaveTick()
	{
		waveRPrev = waveR;
		waveR = (Level.maptime - waveT0) * WAVE_SPEED;
		bool done = waveR - WAVE_W > waveMax;
		int nb = wbStart.Size() - 1;
		int b0 = max(0, int((waveRPrev - WAVE_W) / BUCKET) - 1), b1 = min(nb - 1, int((waveR + WAVE_W) / BUCKET));
		if (done) { waveOn = false; b0 = max(0, int((waveRPrev - WAVE_W) / BUCKET) - 1); b1 = nb - 1; }
		for (int b = b0; b <= b1; b++) for (int k = wbStart[b]; k < wbStart[b + 1]; k++) WriteSector(wbItems[k]);
	}

	// ---- network events: the menu's Shuffle Profile Now, the Randomize Colours key and the test triggers ---------------------------------
	override void NetworkProcess(ConsoleEvent e)
	{
		if (!ready) return;
		if (e.Name == "bonsai-level-up") { BonsaiEvent(e); return; }
		if (e.Name ~== "rsqgd_preview") { if (!multiplayer) SetPreview(e.Args[0] != 0); return; }
		// SHUFFLE and RANDOMIZE stand down while a sequence owns the glow, as the Randomize Colours button does (GD7, 2026-11-16)
		if ((e.Name ~== "rsqgd_shuffle" || e.Name ~== "rsqgd_randomize") && SequenceBusySynced())
		{
			if (e.Player == consoleplayer) Console.Printf("Glow In The Dark: colors held during a Boss fight or sequence");
			return;
		}
		if (e.Name ~== "rsqgd_shuffle")
		{
			int p = rsqgd_profile;
			if (p >= RSQGD_Profiles.FIRST_NAMED)
			{
				int n = RSQGD_Profiles.Count() - RSQGD_Profiles.FIRST_NAMED;
				int np = RSQGD_Profiles.FIRST_NAMED + (p - RSQGD_Profiles.FIRST_NAMED + random[RSQGDSeed](1, n - 1)) % n;
				let c = RSQGD_CvKeep.Find("rsqgd_profile");
				if (c) c.SetInt(np);
				// THE NEW PROFILE'S COLOURS (GD8, 2026-11-16): a server cvar written here lands a tic later, so the re-roll waits
				// for it (as Randomize Current Look's does): built now it took the old profile's colours for up to a second
				shuffleAt = Level.maptime + 2;
				return;
			}
			Reroll();
			WriteNow();
			return;
		}
		// THE BUTTON ALTERNATES (owner 2026-12-15 17:19: "can the GITD button alternate between what it is now, and
		// selecting a profile? i'm doing random too much and missing our profiles"): on a named profile it makes a random
		// look, as before (that leaves the profile on Custom); on Custom it picks one of the named profiles at random. So
		// every other press is one of the profiles.
		if (e.Name ~== "rsqgd_randomize")
		{
			int cp = rsqgd_profile;
			if (cp >= RSQGD_Profiles.FIRST_NAMED) { RandomizeLook(); if (e.Player == consoleplayer) Console.Printf("Glow In The Dark: a random look"); return; }
			int nn = RSQGD_Profiles.Count() - RSQGD_Profiles.FIRST_NAMED;
			int np = RSQGD_Profiles.FIRST_NAMED + random[RSQGDSeed](0, max(0, nn - 1));
			let pc = RSQGD_CvKeep.Find("rsqgd_profile");
			if (pc) pc.SetInt(np);
			shuffleAt = Level.maptime + 2;   // the profile's own colours, once the setting has landed (as Shuffle Profile)
			if (e.Player == consoleplayer) Console.Printf("Glow In The Dark: profile %s", RSQGD_Profiles.NameOf(np));
			return;
		}
		// RANDOMIZE COLOURS KEY (owner 2026-11-09 08:44: "GITD needs a keybind to randomize current colors, but stands down
		// in favor of this sequence and maybe others"): new colours now (the same re-roll a death or level-up makes, the
		// profile kept), unless a sequence owns the glow: a miniboss's tint (RSQ Miniboss), DOWN's red map (RSQ SlowMo), or
		// another mod's timed tint (service "event.tint"). Then it does nothing and says so.
		if (e.Name ~== "rsqgd_recolour")
		{
			if (SequenceBusySynced())
			{
				if (e.Player == consoleplayer) Console.Printf("Glow In The Dark: colors held during a Boss fight or sequence");
				return;
			}
			Reroll();
			WriteNow();
			return;
		}
		// TEST TRIGGERS (console, for the rig and for trying the reactions without the other mods):
		//   netevent rsqgd_test_mb 1|0     a miniboss is alive / gone
		//   netevent rsqgd_test_wave       a level-up wave from the player
		//   netevent rsqgd_test_combo N    a kill chain of N
		//   netevent rsqgd_test_slowmo P   slow motion at P permille of full speed (1000 = off)
		//   netevent rsqgd_test_flare      a splash flare on the player's sector
		//   netevent rsqgd_test_reroll     a re-roll (as a death or level-up would)
		let mo = players[e.Player].mo;
		if (e.Name ~== "rsqgd_test_mb") { testMb = e.Args[0]; mbColour = MinibossColour(null); }
		else if (e.Name ~== "rsqgd_test_wave" && mo) LevelUp(mo, "test");
		else if (e.Name ~== "rsqgd_test_combo") { comboN = e.Args[0]; combo = min(comboN, 10) * rsqgd_combo_gain; comboTic = Level.maptime; }
		else if (e.Name ~== "rsqgd_test_slowmo") testSm = e.Args[0];
		else if (e.Name ~== "rsqgd_test_flare" && mo) Flare(mo.CurSector.Index(), 0xC0C0C0, 35);
		else if (e.Name ~== "rsqgd_test_reroll") Reroll();
		else if (e.Name ~== "rsqgd_test_shapes") TestShapes();    // variety.zs: each shape at its harshest, against the guard
	}

	// RANDOMIZE CURRENT LOOK (owner 1.0 #23, 11-06: "a truly random option"): not one of the named profiles (that is
	// Shuffle Profile Now) but a new look of its own: every Custom Profile setting drawn at random within the ranges the
	// named profiles use (so it is never harsher than they are: nothing flashes), the profile set to Custom, and the
	// colours re-rolled now. The result stays on the Custom Profile rows, where it can be kept or changed.
	void RandomizeLook()
	{
		SetI("rsqgd_c_floor_mode", random[RSQGDLook](0, 2));
		SetI("rsqgd_c_ceil_mode", random[RSQGDLook](0, 2));
		SetI("rsqgd_c_palette", random[RSQGDLook](RSQGD_Profiles.FIRST_NAMED, RSQGD_Profiles.Count() - 1));
		SetI("rsqgd_floor_r", random[RSQGDLook](25, 255)); SetI("rsqgd_floor_g", random[RSQGDLook](25, 255)); SetI("rsqgd_floor_b", random[RSQGDLook](25, 255));
		SetI("rsqgd_ceil_r", random[RSQGDLook](25, 255)); SetI("rsqgd_ceil_g", random[RSQGDLook](25, 255)); SetI("rsqgd_ceil_b", random[RSQGDLook](25, 255));
		SetF("rsqgd_c_jitter", frandom[RSQGDLook](0.0, 0.3));
		SetF("rsqgd_c_strength", frandom[RSQGDLook](0.8, 1.6));
		SetF("rsqgd_c_floor_gain", frandom[RSQGDLook](0.3, 1.5));
		SetF("rsqgd_c_ceil_gain", frandom[RSQGDLook](0.3, 1.5));
		// the four new shapes (variety.zs) are drawn only while Variety is on, so with it Off nothing changes
		int shape = random[RSQGDLook](0, rsqgd_variety > 0 ? SH_COUNT - 1 : 5);
		SetI("rsqgd_c_shape", shape);
		// each pulse shape's rate within the named profiles' own range for it (cycles a minute; variety.zs RateLo/RateHi,
		// the new shapes' within their guard), the depth within the guard's
		SetF("rsqgd_c_rate", shape == 0 ? 10.0 : double(random[RSQGDLook](int(RateLo(shape)), int(RateHi(shape)))));
		SetF("rsqgd_c_depth", shape == 0 ? 0.3 : frandom[RSQGDLook](0.2, min(0.6, DepthMax(shape))));
		SetI("rsqgd_c_liquid", random[RSQGDLook](0, 2));
		SetI("rsqgd_profile", 0);
		// the cvars written here are read back from the next tics on: the new look is built then (WorldTick)
		randomizeAt = Level.maptime + 2;
	}
	void RandomizeApply()
	{
		randomizeAt = 0;
		CacheSettings();
		Reroll();
		if (I("rsqgd_debug", 0) > 0)
			Console.Printf("[RSQGD] randomized look (tic %d): profile %d floor mode %d ceil mode %d palette %d floor %02X%02X%02X ceil %02X%02X%02X shape %d rate %.0f depth %.2f strength %.2f gains %.2f/%.2f jitter %.2f liquid %d",
				Level.maptime, rsqgd_profile, rsqgd_c_floor_mode, rsqgd_c_ceil_mode, rsqgd_c_palette,
				rsqgd_floor_r, rsqgd_floor_g, rsqgd_floor_b, rsqgd_ceil_r, rsqgd_ceil_g, rsqgd_ceil_b,
				rsqgd_c_shape, rsqgd_c_rate, rsqgd_c_depth, rsqgd_c_strength,
				rsqgd_c_floor_gain, rsqgd_c_ceil_gain, rsqgd_c_jitter, rsqgd_c_liquid);
	}
	static void SetI(Name n, int v) { let c = RSQGD_CvKeep.Find(n); if (c) c.SetInt(v); }
	static void SetF(Name n, double v) { let c = RSQGD_CvKeep.Find(n); if (c) c.SetFloat(v); }

	void LevelUp(Actor who, String from = "")
	{
		if (I("rsqgd_debug", 0) > 0) Console.Printf("[RSQGD] level-up (%s) tic %d: wave from player %d", from, Level.maptime, who && who.player ? who.PlayerNumber() : -1);
		if (who) StartWave(who.pos.xy, I("rsqgd_wave_color", 0xFFC020) & 0xFFFFFF);
		if (rsqgd_reroll == 3) Reroll();
	}

	// ---- for the service -------------------------------------------------------------------------------
	clearscope int CountLiquidSectors() const { return liquids.Size(); }
	clearscope bool IsLiquid(int i) const { return i >= 0 && i < liq0.Size() && (liq0[i] != 0 || liq1[i] != 0); }
}

// The session: what must outlive a map and a savegame load (static handlers are neither per map nor saved).
class RSQGD_Session : StaticEventHandler
{
	int deaths, deathsAtRoll, seed;
	Map<String, bool> names;
	override void PlayerDied(PlayerEvent e) { deaths++; }
}
