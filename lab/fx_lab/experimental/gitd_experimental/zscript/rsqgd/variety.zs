// RSQ Glow In The Dark -- VARIETY (EXPERIMENTAL, branch gitd-variety; owner 2026-12-07 09:00: "build all on an experimental
// branch"). Six decoration-only features. GITD "should be just decoration, it's an environmental mod" (owner 08:57): nothing
// here reads monsters, health, danger, cleared rooms or rank; every choice comes from the map's own data (texture names, the
// sky, sector positions) and the colour seed, so the look says nothing about gameplay.
//
//   1 ROOM COLOURS     a room's colour from its floor, ceiling and wall texture NAMES (as liquid.zs guesses liquids by name)
//   2 COLOUR HARMONY   one colour scheme per map (analogous, complementary, triad, split, mono), re-rolled with the seed
//   3 AMBIENT DRIFT    the whole palette's hue sways slowly; written in a rolling slice, never the whole map in a tic
//   4 MIXED PULSES     rooms get different pulse shapes, weighted toward the profile's own
//   5 NEW SHAPES       Shimmer, Sweep, Sparkle, Neon Buzz (6..9), held to the harshness guard (Guard below)
//   6 SKY TINT         sky-ceiling rooms take the sky texture's colour (from a table: QZD 17.3's TexMan has no pixel access)
//
// SETTINGS. rsqgd_variety 0 Off (the old look exactly), 1 Experimental (the set below, this build's default), 2 My Settings
// (the rows on the main page, each default Off). Drift Minutes and Drift Range tune both 1 and 2.
// Every per-sector value is worked out when the look is (re)built (map start, a re-roll, a setting moved), never per tic.

extend class RSQGD_Handler
{
	// ---- per sector (index = sector index) ----
	Array<int> fam;                 // texture family (FAM_*), worked out at map start
	Array<int> skyRoom;             // 1 when its ceiling is the sky
	Array<int> roomOf;              // its room: the lowest sector joined to it by open lines with the same ceiling and light
	Array<int> shp;                 // its pulse shape (the look's, or its own with Mixed Pulses)
	Array<double> srate, sdepth;    // and that shape's rate (a minute) and depth, after the guard
	Array<int> dbase0, dbase1;      // base0/base1 turned by the drift (each refreshed by the drift's rolling slice)
	bool driftOn;                   // the drift is drawn (ComputePlane reads dbase0/dbase1)
	bool anyShape;                  // some room pulses (the map animates)

	// ---- per map ----
	int vScheme;                    // the harmony scheme in use (0 off)
	double vRoot;                   // its root hue
	int skyTint;                    // the sky's colour (-1: unknown sky, the profile's colour stays)
	String skyName;
	double driftT, driftDeg;        // drift clock (tics, held during a sequence) and today's hue offset
	int driftCursor;
	bool driftHeld;
	double msSum; int msN;          // the per-second debug line's average

	// ---- the settings in force (VarietySettings, once a second with the rest) ----
	int vRoom, vHarm, vDriftMin, vDriftRange;
	bool vDrift, vMixShapes, vSky;

	enum EFam { FAM_NONE, FAM_WARM, FAM_TECH, FAM_FLESH, FAM_METAL, FAM_NATURE, FAM_COUNT }
	enum EShape { SH_STEADY, SH_BREATHE, SH_HEART, SH_CANDLE, SH_HUEDRIFT, SH_RIPPLE, SH_SHIMMER, SH_SWEEP, SH_SPARKLE, SH_NEON, SH_COUNT }

	void VarietySettings()
	{
		int v = I("rsqgd_variety", 1);
		vDriftMin = clamp(I("rsqgd_drift_min", 6), 1, 60);
		vDriftRange = clamp(I("rsqgd_drift_range", 90), 10, 360);
		if (v == 1)
		{
			// EXPERIMENTAL: random room colours (owner 2026-12-15: texture-matched rooms made Doom 2 maps all brown, since
			// brick, stone and wood are all "warm"), eased toward a random scheme, drift, mixed pulses, sky tint
			vRoom = 0; vHarm = 6; vDrift = true; vMixShapes = true; vSky = true;
		}
		else if (v == 2)
		{
			vRoom = I("rsqgd_roomcol", 0); vHarm = I("rsqgd_harmony", 0); vDrift = B("rsqgd_drift", false);
			vMixShapes = B("rsqgd_mixpulse", false); vSky = B("rsqgd_skytint", false);
		}
		else { vRoom = 0; vHarm = 0; vDrift = false; vMixShapes = false; vSky = false; }
	}

	// ---- colour space ----------------------------------------------------------------------------------
	clearscope static void ToHSV(int c, out double h, out double s, out double v)
	{
		double r = ((c >> 16) & 255) / 255., g = ((c >> 8) & 255) / 255., b = (c & 255) / 255.;
		double mx = max(r, max(g, b)), mn = min(r, min(g, b)), d = mx - mn;
		h = 0;
		if (d > 0)
		{
			if (mx == r) h = 60 * ((g - b) / d);
			else if (mx == g) h = 60 * ((b - r) / d + 2);
			else h = 60 * ((r - g) / d + 4);
		}
		h -= 360 * floor(h / 360);
		s = mx > 0 ? d / mx : 0;
		v = mx;
	}
	clearscope static int FromHSV(double h, double s, double v)
	{
		h -= 360 * floor(h / 360);
		s = clamp(s, 0.0, 1.0); v = clamp(v, 0.0, 1.0);
		double hp = h / 60;
		int seg = int(hp) % 6;
		double f = hp - floor(hp), p = v * (1 - s), q = v * (1 - s * f), t = v * (1 - s * (1 - f)), r, g, b;
		if (seg == 0) { r = v; g = t; b = p; }
		else if (seg == 1) { r = q; g = v; b = p; }
		else if (seg == 2) { r = p; g = v; b = t; }
		else if (seg == 3) { r = p; g = q; b = v; }
		else if (seg == 4) { r = t; g = p; b = v; }
		else { r = v; g = p; b = q; }
		return Pack(int(r * 255 + 0.5), int(g * 255 + 0.5), int(b * 255 + 0.5));
	}
	// the shortest way from hue a to hue b, -180..180
	clearscope static double HueDelta(double a, double b) { double d = b - a; d -= 360 * floor((d + 180) / 360); return d; }
	clearscope static double U01(int h) { return (h & 0xFFFF) / 65535.0; }

	// ---- 1: TEXTURE FAMILIES ---------------------------------------------------------------------------
	// The owner's list (brief 2026-12-07): BRICK/WOOD/STONE warm; TECH/COMP/PANEL cyan-teal; MARB/SKIN/FLESH/GSTONE deep red
	// and purple; METAL/STEEL/SUPPORT steel blue; GRASS/ROCK green and olive. A few of Doom's own names are added to the
	// family they look like (STARTAN tech, CRATE wood, SHAWN metal, VINE nature). The fleshy names are tested first
	// (GSTONE holds STONE), then tech (SW1COMP holds COMP), then the rest. Unknown: FAM_NONE (the profile's colour stays).
	clearscope static int FamilyOf(String n)
	{
		n = n.MakeUpper();
		if (n == "" || n == "-") return FAM_NONE;
		if (n.IndexOf("GSTONE") >= 0 || n.IndexOf("MARB") >= 0 || n.IndexOf("SKIN") >= 0 || n.IndexOf("FLESH") >= 0
			|| n.IndexOf("SKSNAKE") >= 0 || n.IndexOf("SP_FACE") >= 0 || n.IndexOf("SKULL") >= 0 || n.IndexOf("GOTH") >= 0) return FAM_FLESH;
		if (n.IndexOf("TECH") >= 0 || n.IndexOf("COMP") >= 0 || n.IndexOf("PANEL") >= 0 || n.IndexOf("STARTAN") >= 0
			|| n.IndexOf("STARG") >= 0 || n.IndexOf("STARBR") >= 0 || n.IndexOf("SPACEW") >= 0 || n.IndexOf("SILVER") >= 0
			|| n.IndexOf("TLITE") >= 0 || n.IndexOf("LITE") == 0) return FAM_TECH;
		if (n.IndexOf("METAL") >= 0 || n.IndexOf("STEEL") >= 0 || n.IndexOf("SUPPORT") >= 0 || n.IndexOf("SHAWN") >= 0
			|| n.IndexOf("PIPE") >= 0 || n.IndexOf("GRAY") >= 0 || n.IndexOf("GREY") >= 0) return FAM_METAL;
		if (n.IndexOf("GRASS") >= 0 || n.IndexOf("ROCK") >= 0 || n.IndexOf("VINE") >= 0 || n.IndexOf("MOSS") >= 0
			|| n.IndexOf("ZIMMER") >= 0 || n.IndexOf("TREE") >= 0 || n.IndexOf("ASHWALL") >= 0 || n.IndexOf("GRNLITE") >= 0) return FAM_NATURE;
		if (n.IndexOf("BRICK") >= 0 || n.IndexOf("BRIK") >= 0 || n.IndexOf("WOOD") >= 0 || n.IndexOf("STONE") >= 0
			|| n.IndexOf("STON") >= 0 || n.IndexOf("BROWN") >= 0 || n.IndexOf("BRN") >= 0 || n.IndexOf("CRATE") >= 0
			|| n.IndexOf("CRATOP") >= 0 || n.IndexOf("CEMENT") >= 0) return FAM_WARM;
		return FAM_NONE;
	}
	clearscope static String FamName(int f)
	{
		static const String N[] = { "unknown", "warm", "tech", "flesh", "metal", "nature" };
		return N[clamp(f, 0, FAM_COUNT - 1)];
	}
	// each family's colours (a room draws one)
	clearscope static int FamColour(int f, int h)
	{
		static const int C[] = {
			0x000000, 0x000000, 0x000000, 0x000000,
			0xFF8030, 0xE06A28, 0xFFA048, 0xD05020,    // warm: orange, amber
			0x20D0E0, 0x10B0C8, 0x30E8C0, 0x1890E0,    // tech: cyan, teal
			0xA01030, 0x8010A0, 0xC02050, 0x601080,    // flesh: deep red, purple
			0x5080C0, 0x4070A8, 0x6898D0, 0x3860A0,    // metal: steel blue
			0x70A030, 0x588828, 0x90A838, 0x408840 };  // nature: green, olive
		return C[clamp(f, 0, FAM_COUNT - 1) * 4 + ((h >>> 3) & 3)];
	}

	// one family per sector: its flats count twice, each wall texture facing it once (at most 16 sides). Map start only.
	int TexFamily(TextureID t, Array<int> ids, Array<int> fams)
	{
		if (!t.IsValid()) return FAM_NONE;
		int id = int(t);
		int at = ids.Find(id);
		if (at < ids.Size()) return fams[at];
		int f = FamilyOf(TexMan.GetName(t));
		ids.Push(id); fams.Push(f);
		return f;
	}
	void ClassifyRooms()
	{
		fam.Clear(); skyRoom.Clear();
		Array<int> ids, fams;
		int n = Level.Sectors.Size();
		for (int i = 0; i < n; i++)
		{
			Sector s = Level.Sectors[i];
			int votes[FAM_COUNT];
			for (int f = 0; f < FAM_COUNT; f++) votes[f] = 0;
			bool sky = s.GetTexture(Sector.ceiling) == skyflatnum;
			skyRoom.Push(sky ? 1 : 0);
			votes[TexFamily(s.GetTexture(Sector.floor), ids, fams)] += 2;
			if (!sky) votes[TexFamily(s.GetTexture(Sector.ceiling), ids, fams)] += 2;
			int nl = min(s.lines.Size(), 16);
			for (int l = 0; l < nl; l++)
			{
				Line ln = s.lines[l];
				Side sd = ln.frontsector == s ? ln.sidedef[Line.front] : ln.sidedef[Line.back];
				if (!sd) continue;
				for (int p = 0; p < 3; p++) votes[TexFamily(sd.GetTexture(p), ids, fams)]++;
			}
			int best = FAM_NONE, bv = 0;      // one wall is enough (a room of unknown flats and one brick wall is brick)
			for (int f = 1; f < FAM_COUNT; f++) if (votes[f] > bv) { bv = votes[f]; best = f; }
			fam.Push(best);
		}
		// ROOMS for the pulses (a room of several sectors, stairs or a lit border, should pulse as one): sectors joined by a
		// two-sided line with the same ceiling flat and the same light are one room. One pass over the lines (union-find).
		roomOf.Clear();
		for (int i = 0; i < n; i++) roomOf.Push(i);
		for (int l = 0; l < Level.Lines.Size(); l++)
		{
			Line ln = Level.Lines[l];
			if (!ln.frontsector || !ln.backsector) continue;
			Sector a = ln.frontsector, b = ln.backsector;
			if (a == b || a.GetTexture(Sector.ceiling) != b.GetTexture(Sector.ceiling) || a.lightlevel != b.lightlevel) continue;
			int ra = RoomRoot(a.Index()), rb = RoomRoot(b.Index());
			if (ra != rb) roomOf[max(ra, rb)] = min(ra, rb);
		}
		for (int i = 0; i < n; i++) roomOf[i] = RoomRoot(i);
	}
	int RoomRoot(int i)
	{
		while (roomOf[i] != i) { roomOf[i] = roomOf[roomOf[i]]; i = roomOf[i]; }
		return i;
	}

	// ---- 6: THE SKY ------------------------------------------------------------------------------------
	// QZD 17.3's TexMan (engine/base.zs) has CheckForTexture, GetName, GetSize, GetScaledSize and the rest, but nothing that
	// reads a pixel or an average colour, so the known skies are a table. Doom II's three are the averages of their patches
	// (RSKY1..3 over PLAYPAL, worked out from doom2.wad offline 2026-12-07: 423220, 5F5348, 7A1B16); Doom's are told apart by
	// the RSKY1 patch (Doom II only). Any other sky goes by words in its name, else it is unknown (the profile's colour).
	int SkyColourOf(String n)
	{
		n = n.MakeUpper();
		bool d2 = TexMan.CheckForTexture("RSKY1", TexMan.Type_Any).IsValid();
		if (n == "SKY1" || n == "RSKY1") return d2 ? 0x423220 : 0x6A6460;     // Doom II brown hills; Doom E1 grey-brown peaks (ASSUMED)
		if (n == "SKY2" || n == "RSKY2") return d2 ? 0x5F5348 : 0x6E6A64;     // Doom II grey city; Doom E2 grey (ASSUMED)
		if (n == "SKY3" || n == "RSKY3") return d2 ? 0x7A1B16 : 0x8C3020;     // Doom II hell red; Doom E3 fire (ASSUMED)
		if (n == "SKY4" || n == "RSKY4") return 0xA06030;                    // Doom E4 orange clouds (ASSUMED)
		if (n.IndexOf("HELL") >= 0 || n.IndexOf("FIRE") >= 0 || n.IndexOf("RED") >= 0 || n.IndexOf("BLOOD") >= 0) return 0x8A2018;
		if (n.IndexOf("NIGHT") >= 0 || n.IndexOf("STAR") >= 0 || n.IndexOf("SPACE") >= 0) return 0x202850;
		if (n.IndexOf("SUN") >= 0 || n.IndexOf("DUSK") >= 0 || n.IndexOf("DAWN") >= 0) return 0xB06030;
		if (n.IndexOf("BLUE") >= 0 || n.IndexOf("DAY") >= 0) return 0x4070C0;
		if (n.IndexOf("GREEN") >= 0 || n.IndexOf("TOXIC") >= 0) return 0x40803A;
		if (n.IndexOf("CLOUD") >= 0 || n.IndexOf("GREY") >= 0 || n.IndexOf("GRAY") >= 0 || n.IndexOf("STORM") >= 0) return 0x707478;
		return -1;
	}

	// ---- 2: HARMONY ------------------------------------------------------------------------------------
	clearscope static String SchemeName(int s)
	{
		static const String N[] = { "Off", "Analogous", "Complementary", "Triad", "Split", "Mono", "Random" };
		return N[clamp(s, 0, 6)];
	}
	clearscope static int SchemeCount(int s)
	{
		static const int N[] = { 1, 5, 2, 3, 3, 1 };
		return N[clamp(s, 0, 5)];
	}
	clearscope static double SchemeHue(int s, int k)
	{
		if (s == 1) { static const double A[] = { -30, -15, 0, 15, 30 }; return A[k % 5]; }
		if (s == 2) return k % 2 ? 180 : 0;
		if (s == 3) return (k % 3) * 120;
		if (s == 4) { static const double S[] = { 0, 150, 210 }; return S[k % 3]; }
		return 0;
	}

	// the scheme and its root, from the seed (so Reroll Colours' rules re-roll them): a palette profile's root is one of its
	// own colours (Hellfire's analogous scheme stays fiery), an any-colour profile's root is any hue
	void PickScheme()
	{
		vScheme = vHarm;
		if (vScheme >= 6) vScheme = 1 + (Hash(seed ^ 0x4A12) & 0x7FFFFFFF) % 5;
		int h = Hash(seed ^ 0x3C07);
		vRoot = (h & 0x7FFFFFFF) % 360;
		if (!look.floorAny && look.floorPal.Size() > 0)
		{
			double hh, ss, vv;
			ToHSV(look.floorPal[(h >>> 9) % look.floorPal.Size()], hh, ss, vv);
			if (ss > 0.15) vRoot = hh;
		}
	}

	// a plane's colour in the map's scheme: the hue from the scheme, saturation and brightness from the profile's own pick
	// (an any-colour profile's pick is any saturation, so there it is kept lively). Greys stay grey (Monochrome stays itself).
	int Harmonize(int c, int key, int plane)
	{
		if (c < 0 || vScheme <= 0) return c;
		double h, s, v;
		ToHSV(c, h, s, v);
		int r = Hash(Hash(key * 131 + plane * 17) ^ seed ^ 0x6B1D);
		bool anyc = plane == 1 ? look.floorAny : look.ceilAny;
		if (anyc) { s = 0.55 + 0.45 * U01(r >>> 5); v = 0.75 + 0.25 * U01(r >>> 11); }
		double hue = vRoot + SchemeHue(vScheme, (r >>> 1) % SchemeCount(vScheme)) + (U01(r >>> 15) - 0.5) * 12;
		if (vScheme == 5) { s *= 0.45 + 0.55 * U01(r >>> 7); v *= 0.6 + 0.4 * U01(r >>> 13); }
		return FromHSV(hue, s, v);
	}
	// the scheme hue nearest h
	double NearestSchemeHue(double h)
	{
		double best = vRoot, bd = 999;
		for (int k = 0; k < SchemeCount(vScheme); k++)
		{
			double sh = vRoot + SchemeHue(vScheme, k), d = abs(HueDelta(h, sh));
			if (d < bd) { bd = d; best = sh; }
		}
		return best;
	}

	// 1: By Texture: the family's own colour. Mixed: the family's hue with the profile's brightness (Abyss stays dark), and
	// with a scheme on, that hue eased toward the scheme's nearest hue (the map stays one design).
	int TextureColour(int c, int f, int key, int plane)
	{
		if (c < 0 || f <= FAM_NONE) return c;
		int fc = FamColour(f, Hash(Hash(key * 37 + plane * 5) ^ seed ^ 0x2F1));
		if (vRoom == 1) return fc;
		double h, s, v, fh, fs, fv;
		ToHSV(c, h, s, v);
		ToHSV(fc, fh, fs, fv);
		// eased half way, by 25 degrees at most: a scheme hue across the wheel would land on a third colour, neither one
		if (vScheme > 0) fh += clamp(0.5 * HueDelta(fh, NearestSchemeHue(fh)), -25.0, 25.0);
		bool anyc = plane == 1 ? look.floorAny : look.ceilAny;
		return FromHSV(fh, max(s, fs * 0.7), anyc ? max(v, 0.7) : v);
	}

	// 6: the sky's hue and saturation with the profile's brightness; the ceiling takes it, the floor leans a third toward it
	int SkyColour(int c, double lean)
	{
		if (c < 0 || skyTint < 0) return c;
		double h, s, v, sh, ss, sv;
		ToHSV(c, h, s, v);
		ToHSV(skyTint, sh, ss, sv);
		int t = FromHSV(sh, min(1.0, ss * 1.1), max(v, 0.55));
		return lean >= 1 ? t : Mix(c, t, lean);
	}

	// ---- 4: MIXED PULSES, 5: THE NEW SHAPES ------------------------------------------------------------
	// THE HARSHNESS GUARD (GD9's rule, "never harsher than the named profiles", carried to the new shapes): the most each
	// shape may do, rate (a minute) and depth. The six old shapes keep their own limits (a Custom look from before is not
	// changed): only Hue Drift's 6 turns a minute. The new ones: Shimmer at most 30 a minute and 0.35 deep; Sweep 8 a minute;
	// Sparkle 40 slots a minute (a twinkle is a 1.5 s swell, never a flash); Neon Buzz at most 12 bursts a minute, each burst
	// one or two dips of about 4 tics at most 0.35 deep, 0.38 s apart: under 3 changes a second (Photosensitive guidance;
	// the life flash's own guard, LifeFlash) and never a strobe. rsqgd_test_shapes measures each shape against this.
	clearscope static double RateMax(int sh) { static const double M[] = { 0, 90, 90, 90, 6, 90, 30, 8, 40, 12 }; return M[clamp(sh, 0, SH_COUNT - 1)]; }
	clearscope static double DepthMax(int sh) { static const double M[] = { 1, 1, 1, 1, 1, 1, 0.35, 0.6, 0.6, 0.35 }; return M[clamp(sh, 0, SH_COUNT - 1)]; }
	clearscope static void Guard(int sh, out double rate, out double depth)
	{
		rate = clamp(rate, 0.0, RateMax(sh));
		depth = clamp(depth, 0.0, DepthMax(sh));
	}

	// The pulse as two multipliers, brightness km and height hm, at time t (seconds). Shapes 1, 2, 3 and 5 are the old ones
	// exactly as ComputePlane wrote them; 4 (Hue Drift) turns the hue instead (ComputePlane).
	clearscope static void ShapeMul(int sh, double t, double rate, double depth, int hs, double cd, out double km, out double hm)
	{
		km = 1; hm = 1;
		if (sh <= 0 || sh == SH_HUEDRIFT) return;
		double x = t * rate / 60.0 + (hs & 255) / 1024.0;
		if (sh <= SH_RIPPLE)
		{
			if (sh == SH_RIPPLE) x = t * rate / 60.0 - cd / 1024.0;
			double w = Wave01(sh == SH_RIPPLE ? 1 : sh, x);
			km = 1 - depth + depth * w;
			hm = 1 - depth * 0.3 + depth * 0.3 * w;
			return;
		}
		if (sh == SH_SHIMMER)
		{
			// light off moving water: three slow sines at odd ratios, a shallow ripple of brightness
			double p = ((hs >> 8) & 255) * 1.4;
			double w = 0.5 + 0.5 * (0.55 * sin(x * 360) + 0.3 * sin(x * 360 * 1.7 + p) + 0.15 * sin(x * 360 * 3.1 + 77));
			km = 1 - depth + depth * w;
			hm = 1 - depth * 0.15 + depth * 0.15 * w;
			return;
		}
		double f = x - floor(x);
		if (sh == SH_SWEEP)
		{
			// the glow climbs the walls over three quarters of the cycle and sinks back over the last quarter (no jump)
			double u = f < 0.75 ? f / 0.75 : 1 - (f - 0.75) / 0.25;
			double s = u * u * (3 - 2 * u);
			hm = 1 + depth * (2.0 * s - 0.8);
			km = 1 - depth * 0.25 + depth * 0.25 * s;
			return;
		}
		int slot = int(floor(x));
		int r = Hash(slot * 977 + hs);
		if (sh == SH_SPARKLE)
		{
			// one slot in four, a room swells a little brighter and settles (a raised cosine over the slot: no edge)
			double bump = (r & 3) == 0 ? (0.5 - 0.5 * cos(f * 360)) * (0.6 + 0.4 * U01(r >>> 4)) : 0;
			km = 1 - depth * 0.25 + depth * 0.85 * bump;
			hm = 1 + depth * 0.3 * bump;
			return;
		}
		if (sh == SH_NEON)
		{
			// a neon tube: steady, and one slot in three a quick dip (or two, 0.38 s apart) somewhere in its middle
			if ((r & 0x7FFFFFFF) % 3 != 0) return;
			double slotSecs = 60.0 / max(rate, 1.0);
			double dt = (f - (0.2 + 0.5 * U01(r >>> 8))) * slotSecs;
			double a = dt / 0.05, b = (dt - 0.38) / 0.05;
			double dip = exp(-a * a) + ((r & 16) ? 0.6 * exp(-b * b) : 0);
			dip = min(dip, 1.0);
			km = 1 - depth * dip;
			hm = 1 - 0.1 * depth * dip;
		}
	}

	// the rate range each shape is given in a mixed room or by Randomize Look: the named profiles' own ranges for the old
	// ones (handler.zs RandomizeLook), the guard's for the new
	clearscope static double RateLo(int sh) { static const double R[] = { 0, 3, 40, 20, 1, 5, 10, 2, 12, 6 }; return R[clamp(sh, 0, SH_COUNT - 1)]; }
	clearscope static double RateHi(int sh) { static const double R[] = { 0, 30, 60, 90, 6, 20, 30, 8, 40, 12 }; return R[clamp(sh, 0, SH_COUNT - 1)]; }

	// each room's shape: the profile's own most often (weight 6 on top of the table), the calm ones next, never a draw that
	// the profile's own pulse would not allow (rates and depths in range, then the guard)
	void AssignShapes()
	{
		int n = group.Size();
		shp.Clear(); srate.Clear(); sdepth.Clear();
		anyShape = false;
		int gb = I("rsqgd_groupby", 0);
		bool byTag = gb == 1 || (gb == 0 && (activeProfile == 2 || activeProfile == 0));
		bool rooms = roomOf.Size() == n;
		// (Hue Drift only as the profile's own: a room turning through every colour would undo the texture colours and the scheme)
		static const int W[] = { 3, 3, 1, 1, 0, 1, 2, 2, 2, 1 };
		int own = clamp(look.shape, 0, SH_COUNT - 1);
		int total = 0;
		for (int s = 0; s < SH_COUNT; s++) total += W[s] + (s == own ? 6 : 0);
		for (int i = 0; i < n; i++)
		{
			int sh = own; double rt = look.rate, dp = look.depth;
			if (vMixShapes)
			{
				// a tag group pulses as one (as it is coloured as one); untagged sectors by their room (all untagged sectors
				// share one colour under Tag Group, but one pulse for the whole map would be no mix at all)
				int key = (byTag && group[i] > 0) ? group[i] : (rooms ? roomOf[i] : i) + 100000;
				int r = Hash(Hash(key * 53 + 7) ^ seed ^ 0x5EED);
				int pick = (r & 0x7FFFFFFF) % total;
				for (sh = 0; sh < SH_COUNT - 1; sh++) { pick -= W[sh] + (sh == own ? 6 : 0); if (pick < 0) break; }
				if (sh != own)
				{
					rt = RateLo(sh) + (RateHi(sh) - RateLo(sh)) * U01(r >>> 9);
					// Heartbeat and Candle no deeper than Blood Moon's and Inferno's (0.35, 0.3): never harsher than a named one
					dp = 0.2 + (sh == SH_HEART || sh == SH_CANDLE ? 0.1 : 0.25) * U01(r >>> 13);
				}
			}
			if (sh >= SH_SHIMMER || sh == SH_HUEDRIFT) Guard(sh, rt, dp);
			shp.Push(sh); srate.Push(rt); sdepth.Push(dp);
			if (sh > 0) anyShape = true;
		}
	}

	// ---- the look, coloured (called by RebuildLook for each sector after the profile's pick) ----------
	void VarietyColour(int i, int key)
	{
		if (vRoom > 0 && fam[i] > FAM_NONE)
		{
			base0[i] = TextureColour(base0[i], fam[i], key, 1);
			base1[i] = TextureColour(base1[i], fam[i], key, 2);
		}
		else if (vScheme > 0)
		{
			base0[i] = Harmonize(base0[i], key, 1);
			base1[i] = Harmonize(base1[i], key, 2);
		}
		if (vSky && skyRoom[i] && skyTint >= 0)
		{
			base1[i] = SkyColour(base1[i], 1.0);
			base0[i] = SkyColour(base0[i], 0.35);
		}
	}

	// ---- 3: AMBIENT DRIFT (WorldTick) --------------------------------------------------------------------
	// One hue offset for the whole map: a sway of +-Range/2 over Drift Minutes (or a full turn when Range is 360). It moves
	// under a degree a second, so the map is written in a rolling slice of about a seventieth of its sectors a tic (the whole
	// map every 2 s; each write a step too small to see) on top of whatever else is written. The clock stops while a Boss
	// tint or another sequence owns the glow (driftHeld, from SequenceBusySynced once a second).
	// COST: the turned colours are kept per sector (dbase0/dbase1) and refreshed only for the slice, so a pulse rewriting the
	// rooms near the players every tic costs no colour-wheel maths for the drift (rig 2026-12-07: RotHue on every write
	// cost about 0.1 ms a tic on MAP14).
	void DriftTick()
	{
		int n = group.Size();
		if (!vDrift || !cOn || !cPlanes || n == 0 || dbase0.Size() != n)
		{
			if (driftOn) { driftOn = false; driftDeg = 0; dirty = true; }
			return;
		}
		if (!driftOn) { driftOn = true; DriftAll(); dirty = true; }
		if (!driftHeld) driftT += 1;
		double per = vDriftMin * 60.0 * 35.0;
		driftDeg = vDriftRange >= 360 ? driftT * 360.0 / per : vDriftRange * 0.5 * sin(driftT * 360.0 / per);
		int m = clamp(n / 70 + 1, 2, 48);
		for (int k = 0; k < m; k++)
		{
			driftCursor = (driftCursor + 1) % n;
			int i = driftCursor;
			dbase0[i] = base0[i] >= 0 ? RotHue(base0[i], driftDeg) : base0[i];
			dbase1[i] = base1[i] >= 0 ? RotHue(base1[i], driftDeg) : base1[i];
			WriteSector(i);
		}
	}
	// every sector's turned colours at once (the look rebuilt, or the drift switched on)
	void DriftAll()
	{
		int n = group.Size();
		dbase0.Resize(n); dbase1.Resize(n);
		for (int i = 0; i < n; i++)
		{
			dbase0[i] = base0[i] >= 0 && driftDeg != 0 ? RotHue(base0[i], driftDeg) : base0[i];
			dbase1[i] = base1[i] >= 0 && driftDeg != 0 ? RotHue(base1[i], driftDeg) : base1[i];
		}
	}

	// RSQ Environment's sky colour (its "sky.color": the open rooms' light at this hour and in this kind of day), -1 without
	// its weather (2026-12-17): Sky Tint follows the weather's skies, which this mod's sky table cannot know by name
	int WeatherSky()
	{
		let it = ServiceIterator.Find("RSEnv_Service");
		Service sv;
		while (sv = it.Next()) if (sv.GetClassName() == 'RSEnv_Service') break;
		if (!sv || sv.GetInt("outside") != 1) return -1;
		int c = sv.GetInt("sky.color");
		return c >= 0 ? c & 0xFFFFFF : -1;
	}

	// ---- map start ---------------------------------------------------------------------------------------
	void VarietyMapStart()
	{
		ClassifyRooms();
		skyName = TexMan.GetName(Level.skytexture1);
		skyTint = SkyColourOf(skyName);
		if (skyTint < 0) skyTint = WeatherSky();   // RSQ Environment's own skies: its sky colour
		driftT = 0; driftDeg = 0; driftCursor = 0; driftHeld = false;
	}

	// the proof lines (Debug Log Per Map): the scheme, the families, the sky and a sample of rooms
	void VarietyLog()
	{
		if (I("rsqgd_debug", 0) <= 0) return;
		int n = group.Size();
		int fc[FAM_COUNT];
		for (int f = 0; f < FAM_COUNT; f++) fc[f] = 0;
		int nsky = 0;
		int sc[SH_COUNT];
		for (int s = 0; s < SH_COUNT; s++) sc[s] = 0;
		for (int i = 0; i < n; i++) { fc[fam[i]]++; nsky += skyRoom[i]; sc[shp[i]]++; }
		String hues = "";
		for (int k = 0; vScheme > 0 && k < SchemeCount(vScheme); k++)
		{
			double hh = vRoot + SchemeHue(vScheme, k);
			hues = hues .. String.Format("%s%.0f", k ? "/" : "", hh - 360 * floor(hh / 360));
		}
		Console.Printf("[RSQGD] variety %d: rooms %s, harmony %s (scheme %s, hues %s), drift %s (%d min, range %d), mixed pulses %s, sky %s",
			I("rsqgd_variety", 1), vRoom == 0 ? "Random" : (vRoom == 1 ? "By Texture" : "Mixed"), SchemeName(vHarm), SchemeName(vScheme),
			hues == "" ? "-" : hues, vDrift ? "on" : "off", vDriftMin, vDriftRange, vMixShapes ? "on" : "off", vSky ? "on" : "off");
		Console.Printf("[RSQGD] families: warm %d tech %d flesh %d metal %d nature %d unknown %d; sky %s colour %06X, %d sky rooms",
			fc[1], fc[2], fc[3], fc[4], fc[5], fc[0], skyName, skyTint & 0xFFFFFF, nsky);
		static const String SN[] = { "Steady", "Breathe", "Heartbeat", "Candle", "Hue Drift", "Ripple", "Shimmer", "Sweep", "Sparkle", "Neon Buzz" };
		String sl = "";
		for (int s = 0; s < SH_COUNT; s++) if (sc[s]) sl = sl .. String.Format("%s %d, ", SN[s], sc[s]);
		Console.Printf("[RSQGD] shapes (sectors): %s", sl);
		for (int k = 0; k < 10 && n > 0; k++)
		{
			int i = (k * 7919 + 3) % n;
			Sector s = Level.Sectors[i];
			String wall = "-";
			for (int l = 0; l < s.lines.Size() && wall == "-"; l++)
			{
				Line ln = s.lines[l];
				Side sd = ln.frontsector == s ? ln.sidedef[Line.front] : ln.sidedef[Line.back];
				if (!sd) continue;
				for (int p = 0; p < 3 && wall == "-"; p++) { TextureID t = sd.GetTexture(p); if (t.IsValid() && !t.IsNull()) wall = TexMan.GetName(t); }
			}
			Console.Printf("[RSQGD]  sector %d floor %s ceil %s wall %s -> %s%s: floor %06X ceil %06X, %s %.0f/min depth %.2f",
				i, TexMan.GetName(s.GetTexture(Sector.floor)), TexMan.GetName(s.GetTexture(Sector.ceiling)), wall, FamName(fam[i]),
				skyRoom[i] ? " +sky" : "", base0[i] & 0xFFFFFF, base1[i] & 0xFFFFFF, SN[shp[i]], srate[i], sdepth[i]);
		}
	}

	// netevent rsqgd_test_shapes: every shape at its guard's harshest (its top rate and depth), sampled every tic over 60 s:
	// the range of its brightness, the biggest step in a tic, and the most dips (falls of 10% or more) in any one second
	void TestShapes()
	{
		static const String SN[] = { "Steady", "Breathe", "Heartbeat", "Candle", "Hue Drift", "Ripple", "Shimmer", "Sweep", "Sparkle", "Neon Buzz" };
		for (int sh = 0; sh < SH_COUNT; sh++)
		{
			double rt = RateMax(sh), dp = DepthMax(sh);
			// the old ones as the harshest named profile has them: Radioactive's Breathe 30/0.45, Blood Moon's Heartbeat 50/0.35,
			// Inferno's Candle 90/0.3, Matrix Green's Ripple 20/0.5 (profiles.zs)
			static const double ORT[] = { 0, 30, 50, 90, 6, 20 };
			static const double ODP[] = { 0, 0.45, 0.35, 0.3, 0, 0.5 };
			if (sh < SH_SHIMMER) { rt = ORT[sh]; dp = ODP[sh]; }
			double kmin = 9, kmax = -9, hmin = 9, hmax = -9, step = 0, prev = 1, peak = 1;
			Array<int> dips;
			bool inDip = false;
			for (int tic = 0; tic < 35 * 60; tic++)
			{
				double km, hm;
				ShapeMul(sh, tic / 35.0, rt, dp, 0x5A3C1 * 7, 512, km, hm);
				kmin = min(kmin, km); kmax = max(kmax, km); hmin = min(hmin, hm); hmax = max(hmax, hm);
				if (tic > 0) step = max(step, abs(km - prev));
				peak = max(peak * 0.97, km);
				if (!inDip && km < peak * 0.9) { inDip = true; dips.Push(tic); }
				else if (inDip && km > peak * 0.95) inDip = false;
				prev = km;
			}
			int worst = 0;
			for (int a = 0; a < dips.Size(); a++)
			{
				int c = 0;
				for (int b = a; b < dips.Size() && dips[b] - dips[a] < 35; b++) c++;
				worst = max(worst, c);
			}
			Console.Printf("[RSQGD] shape %d %s at rate %.0f depth %.2f: brightness x%.2f..x%.2f, height x%.2f..x%.2f, biggest step a tic %.3f, dips in 60 s %d, most in one second %d",
				sh, SN[sh], rt, dp, kmin, kmax, hmin, hmax, step, dips.Size(), worst);
		}
	}
}
