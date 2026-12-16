// RSEnv Ambience: Universal Ambience (sector beds) + Ambient Decorations (decoration loops) +
// Cosmo Ambience (random dark stingers) as one per-map handler and a pool of K voices.

class RSEnv_AmbVoice : Actor
{
	int cand;          // candidate it plays, -1 = free
	double vol, want;  // current and target gain

	Default
	{
		+NOINTERACTION
		+NOBLOCKMAP
		+NOSECTOR
		+NOTONAUTOMAP
		+DONTSPLASH
		+NOGRAVITY
		RenderStyle "None";
	}
	States
	{
	Spawn:
		TNT1 A -1;
		Stop;
	}
}

class RSEnv_AmbienceHandler : EventHandler
{
	const SLOT = CHAN_7;
	const PICK_EVERY = 8;
	const HEAR_R = 1200.0;       // the stock $rolloff max (wadsrc/static/sndinfo.txt:51)
	const CELL_SIZE = 384.0;          // same-sound points closer than this are one point
	const MIN_AREA = 8192.0;     // two 64x64 blocks, in map units squared
	const FADE = 0.06;           // gain per tic

	// saved with the level
	Array<double> cx, cy, cz;
	Array<int> crow, ckind;      // ckind: 0 sector bed, 1 decoration
	Array<Actor> cthing;
	Array<RSEnv_AmbVoice> voices;
	int nextShot;
	bool thingsDone;

	// rebuilt when needed (not saved)
	transient Array<String> rSnd;
	transient Array<double> rVol;
	transient Array<int> rMinH;
	transient Map<String, int> floorRow, ceilRow;
	transient Map<Name, int> decoRow;
	transient Map<int, int> cell;
	transient int skyRow;
	transient double gain;

	// sound | volume | F floor, C ceiling, T thing class | min height | names.  Row order = priority (UA's).
	static void Spec(out Array<String> dst)
	{
		static const String R[] =
		{
			"rsenv/amb/water|0.2|F|64|FWATER1 FWATER2 FWATER3 FWATER4 SWATER1 SWATER2 SWATER3 SWATER4",
			"rsenv/amb/nukage|1.0|F|64|NUKAGE1 NUKAGE2 NUKAGE3 NUKAGE4",
			"rsenv/amb/lava|1.0|F|64|LAVA1 LAVA2 LAVA3 LAVA4",
			"rsenv/amb/coal|1.0|F|64|SLIME09 SLIME10 SLIME11 SLIME12 RROCK01 RROCK02",
			"rsenv/amb/flesh|1.0|F|64|BLOOD1 BLOOD2 BLOOD3 SFLR6_1 SFLR6_4 SFLR7_1 SFLR7_4 SKIN2",
			"rsenv/amb/slime|0.3|F|64|SLIME01 SLIME02 SLIME03 SLIME04 SLIME05 SLIME06 SLIME07 SLIME08",
			"rsenv/amb/grass|0.3|F|64|GRASS1 GRASS2",
			"rsenv/amb/terminal|0.3|C|64|CONS1_1 CONS1_5 CONS1_7",
			"rsenv/amb/terminal|0.3|F|64|CONS1_1 CONS1_5 CONS1_7",
			"rsenv/amb/hell|0.2|F|64|FLOOR6_1 FLOOR1_6 REDWALL REDWALL1 FLAT5_3",
			"rsenv/amb/hell|0.2|C|64|FLOOR6_1 FLOOR1_6 REDWALL REDWALL1 FLAT5_3",
			"rsenv/amb/wind|0.2|C|128|F_SKY1 F_SKY3",
			"rsenv/amb/windmed|0.1|C|128|F_SKY2",
			"rsenv/amb/windmill|0.1|C|128|F_SKY4",
			"rsenv/amb/field|0.5|F|64|FLAT14 FLOOR1_1",
			"rsenv/amb/field|0.5|C|64|CEIL4_1 CEIL4_2 CEIL4_3",
			"rsenv/amb/beam|0.5|C|64|FLAT22",
			"rsenv/amb/marble|1.0|F|64|DEM1_5 DEM1_6 FLOOR7_2",
			"rsenv/amb/buzz|1.0|F|64|CEIL1_2 CEIL1_3 CEIL3_4",
			"rsenv/amb/buzz|1.0|C|64|FLAT17 FLAT2 TLITE6_1 TLITE6_4 TLITE6_5 TLITE6_6 CEIL1_2 CEIL1_3 CEIL3_4 GRNLITE1 FLOOR1_7 CEIL3_6",
			"rsenv/amb/drip|0.3|C|64|GRNROCK RROCK03 RROCK13 RROCK04 ROCK4 ROCK5 FLAT5_7 FLAT5_8",
			"rsenv/amb/hall|0.1|C|64|CEIL1_1 CEIL3_1 CEIL3_2 CEIL3_3 CEIL3_5 CEIL5_1 CEIL5_2",
			"rsenv/amb/hall|0.1|F|64|FLAT1 FLAT1_1 FLAT1_2 FLAT1_3 FLAT3 FLAT4 FLAT5 FLAT8 FLAT0_1 FLAT0_2 FLAT0_3 FLAT0_5 FLAT0_6 FLAT0_7 FLAT5_4 MFLR8_1 MFLR8_2 FLAT4_8 FLAT5_1 FLAT5_2 FLAT5_7 FLAT5_8 GRNROCK MFLR8_3 MFLR8_4",
			// Ambient Decorations (vanilla class names; BD22/XMVE replacements are mapped back with GetReplacee)
			"rsenv/amb/buzz|1.0|T|0|Column TechLamp TechLamp2",
			"rsenv/amb/beam|0.7|T|0|TechPillar",
			"rsenv/amb/firesmall|0.2|T|0|BurningBarrel",
			"rsenv/amb/drone4|1.0|T|0|EvilEye",
			"rsenv/amb/heart|1.0|T|0|HeartColumn",
			"rsenv/amb/drone2|1.0|T|0|SkullColumn ShortRedColumn ShortGreenColumn TallRedColumn TallGreenColumn HeadCandles",
			"rsenv/amb/firesmall|0.05|T|0|RedTorch BlueTorch GreenTorch ShortRedTorch ShortBlueTorch ShortGreenTorch",
			"rsenv/amb/drone2|0.05|T|0|FloatingSkull",
			"rsenv/amb/scream|0.1|T|0|BloodyTwitch NonsolidTwitch BrainStem DeadStick LiveStick HangBNoBrain HangTNoBrain HangNoGuts HangTLookingDown HangTLookingUp HangTSkull Meat2 NonsolidMeat2 Meat3 NonsolidMeat3 Meat4 NonsolidMeat4 HeadOnAStick"
		};
		for (int i = 0; i < R.Size(); i++) dst.Push(R[i]);
	}

	bool off;
	static bool CVarOn(Name n, bool d) { let c = CVar.FindCVar(n); return c ? c.GetBool() : d; }
	static bool World() { return CVarOn('rsenv_world', true); }
	static bool Weather() { let c = CVar.FindCVar('rsenv_weather'); return c && c.GetInt() > 0; }

	void BuildTable()
	{
		rSnd.Clear(); rVol.Clear(); rMinH.Clear();
		floorRow.Clear(); ceilRow.Clear(); decoRow.Clear();
		skyRow = -1;
		Array<String> spec;
		Array<String> f;
		Array<String> names;
		Spec(spec);
		for (int r = 0; r < spec.Size(); r++)
		{
			f.Clear(); names.Clear();
			spec[r].Split(f, "|");
			// ONE SOUND PER THING (RSQ Environment): with World on, its liquid flows already loop on water, nukage, slime
			// and lava; with Weather on, its rain or wind covers the sky. Those rows stay in the table (the rows keep
			// their numbers) but name no texture, so nothing is placed for them.
			bool skip = (World() && (f[0] == "rsenv/amb/water" || f[0] == "rsenv/amb/nukage" || f[0] == "rsenv/amb/slime" || f[0] == "rsenv/amb/lava"))
				|| (Weather() && (f[0] == "rsenv/amb/wind" || f[0] == "rsenv/amb/windmed" || f[0] == "rsenv/amb/windmill"));
			if (skip) f[4] = "";
			rSnd.Push(f[0]);
			rVol.Push(f[1].ToDouble());
			rMinH.Push(f[3].ToInt());
			f[4].Split(names, " ", TOK_SKIPEMPTY);
			for (int n = 0; n < names.Size(); n++)
			{
				if (f[2] == "F") { if (!floorRow.CheckKey(names[n])) floorRow.Insert(names[n], r); }
				else if (f[2] == "C")
				{
					if (!ceilRow.CheckKey(names[n])) ceilRow.Insert(names[n], r);
					if (names[n] == "F_SKY1") skyRow = r;
				}
				else decoRow.Insert(names[n], r);
			}
		}
	}

	override void WorldLoaded(WorldEvent e)
	{
		if (e.IsReopen) return;   // hub return: points, voices and loops come back from the snapshot (23 §7.1)
		// Ambience (rsenv_ambience, on): off, no points and no voices this map
		off = !CVarOn('rsenv_ambience', true);
		if (off) return;
		BuildTable();
		cell.Clear();
		ScanSectors();
		SpawnVoices();
		nextShot = Level.maptime + Random[RSEnvAmb](350, 1050);
	}

	// ---- sectors -------------------------------------------------------------------------------
	void ScanSectors()
	{
		for (int i = 0; i < Level.Sectors.Size(); i++)
		{
			Sector s = Level.Sectors[i];
			double fz = s.floorplane.ZatPoint(s.centerspot);
			double h = s.ceilingplane.ZatPoint(s.centerspot) - fz;
			int row = 0x7FFF;
			String fl = TexMan.GetName(s.GetTexture(Sector.floor));
			String cl = TexMan.GetName(s.GetTexture(Sector.ceiling));
			if (floorRow.CheckKey(fl)) { int r = floorRow.Get(fl); if (h > rMinH[r]) row = r; }
			if (ceilRow.CheckKey(cl)) { int r = ceilRow.Get(cl); if (h > rMinH[r] && r < row) row = r; }
			else if (skyRow >= 0 && s.GetTexture(Sector.ceiling) == skyflatnum && h > rMinH[skyRow] && skyRow < row) row = skyRow;
			if (row == 0x7FFF) continue;

			double x0, y0, x1, y1;
			if (AreaBox(s, x0, y0, x1, y1) < MIN_AREA) continue;
			Vector2 c = s.centerspot;
			if (Level.PointInSector(c) != s) c = Inside(s);
			AddPoint(c.x, c.y, fz, row, 0, null);
			// big sectors (outdoor sky, lakes): extra points so the bed is heard where you stand
			for (double gx = x0 + 512; gx < x1 - 256; gx += 768)
			{
				for (double gy = y0 + 512; gy < y1 - 256; gy += 768)
				{
					if (Level.PointInSector((gx, gy)) == s) AddPoint(gx, gy, s.floorplane.ZatPoint((gx, gy)), row, 0, null);
				}
			}
		}
	}

	// signed area with each line oriented by the side this sector is on (fixes UA's polygonArea), and the bbox
	static double AreaBox(Sector s, out double x0, out double y0, out double x1, out double y1)
	{
		double a = 0;
		x0 = 1e9; y0 = 1e9; x1 = -1e9; y1 = -1e9;
		for (int i = 0; i < s.lines.Size(); i++)
		{
			Line l = s.lines[i];
			Vector2 p1 = l.v1.p;
			Vector2 p2 = l.v2.p;
			x0 = min(x0, min(p1.x, p2.x)); x1 = max(x1, max(p1.x, p2.x));
			y0 = min(y0, min(p1.y, p2.y)); y1 = max(y1, max(p1.y, p2.y));
			if (l.frontsector == l.backsector) continue;
			double t = (p1.y + p2.y) * 0.5 * (p2.x - p1.x);
			a += (l.frontsector == s) ? t : -t;
		}
		return a;
	}

	// a point just inside the sector, off the middle of its longest wall
	static Vector2 Inside(Sector s)
	{
		Vector2 best = s.centerspot;
		double bl = -1;
		for (int i = 0; i < s.lines.Size(); i++)
		{
			Line l = s.lines[i];
			Vector2 d = l.v2.p - l.v1.p;
			double len = d.Length();
			if (len < 1 || len <= bl) continue;
			Vector2 n = (d.y, -d.x) / len;            // right of v1->v2 = the front side
			if (l.frontsector != s) n = -n;
			Vector2 p = (l.v1.p + l.v2.p) * 0.5 + n * 16;
			if (Level.PointInSector(p) == s) { best = p; bl = len; }
		}
		return best;
	}

	void AddPoint(double x, double y, double z, int row, int kind, Actor thing)
	{
		int gx = int((x + 32768) / CELL_SIZE) & 255;
		int gy = int((y + 32768) / CELL_SIZE) & 255;
		int key = (row * 256 + gx) * 256 + gy;
		if (cell.CheckKey(key))
		{
			int k = cell.Get(key);
			if (ckind[k] == kind) { cx[k] = (cx[k] + x) * 0.5; cy[k] = (cy[k] + y) * 0.5; return; }
		}
		cell.Insert(key, cx.Size());
		cx.Push(x); cy.Push(y); cz.Push(z); crow.Push(row); ckind.Push(kind); cthing.Push(thing);
	}

	// ---- decorations: one pass on the first tic, after map things' PostBeginPlay ----------------
	void ScanThings()
	{
		thingsDone = true;
		let it = ThinkerIterator.Create("Actor");
		Actor a;
		while (a = Actor(it.Next()))
		{
			if (a.bISMONSTER || a.player || a is "RSEnv_AmbVoice") continue;
			Name n = Actor.GetReplacee(a.GetClass()).GetClassName();
			if (!decoRow.CheckKey(n)) continue;
			AddPoint(a.pos.x, a.pos.y, a.pos.z, decoRow.Get(n), 1, a);
		}
	}

	// ---- voices --------------------------------------------------------------------------------
	void SpawnVoices()
	{
		int np = 0;
		for (int p = 0; p < MAXPLAYERS; p++) if (playeringame[p]) np++;
		let cv = CVar.FindCVar('rsenv_amb_voices');    // server cvar: the same number on every machine
		int k = clamp(cv ? cv.GetInt() : 6, 0, 16) * max(np, 1);
		for (int i = 0; i < k; i++)
		{
			let v = RSEnv_AmbVoice(Actor.Spawn("RSEnv_AmbVoice", (0, 0, 0)));
			if (v) { v.cand = -1; voices.Push(v); }
		}
	}

	double GainOf(int c) { return clamp(rVol[crow[c]] * gain, 0.0, 1.0); }

	void Reassign()
	{
		int k = voices.Size();
		if (k == 0 || cx.Size() == 0) return;
		if (rSnd.Size() == 0) BuildTable();             // after a save load (transient tables)
		let g = CVar.FindCVar('rsenv_amb_vol');          // nosave: this machine's volume, audio only
		gain = g ? g.GetFloat() : 1.0;

		// the k nearest live points to any player, nearest first
		Array<int> pick;
		Array<double> pd;
		double r2 = HEAR_R * HEAR_R;
		for (int i = 0; i < cx.Size(); i++)
		{
			if (ckind[i] == 1 && !cthing[i]) continue;   // its decoration is gone
			double best = r2;
			for (int p = 0; p < MAXPLAYERS; p++)
			{
				if (!playeringame[p] || !players[p].mo) continue;
				Vector2 d = (cx[i], cy[i]) - players[p].mo.pos.xy;
				best = min(best, d dot d);
			}
			if (best >= r2) continue;
			int at = pd.Size();
			while (at > 0 && pd[at - 1] > best) at--;
			if (at >= k) continue;
			pick.Insert(at, i);
			pd.Insert(at, best);
			if (pick.Size() > k) { pick.Pop(); pd.Pop(); }
		}

		// voices whose point fell out fade away; the rest follow the volume setting
		for (int v = 0; v < k; v++)
		{
			let vo = voices[v];
			if (!vo || vo.cand < 0) continue;
			vo.want = pick.Find(vo.cand) == pick.Size() ? 0.0 : GainOf(vo.cand);
		}

		// free voices go to picked points that have none
		for (int j = 0; j < pick.Size(); j++)
		{
			int c = pick[j];
			bool held = false;
			for (int v = 0; v < k && !held; v++) held = voices[v] && voices[v].cand == c;
			if (held) continue;
			for (int v = 0; v < k; v++)
			{
				let vo = voices[v];
				if (!vo || vo.cand >= 0) continue;
				Sound s = rSnd[crow[c]];
				double len = S_GetLength(s);
				double ph = c * 0.618034; ph -= floor(ph);    // de-phase copies of one loop, no RNG
				vo.SetOrigin((cx[c], cy[c], cz[c]), false);
				vo.A_StartSound(s, SLOT, CHANF_LOOPING | CHANF_LISTENERZ, 0.001, ATTN_NORM, 0, ph * len);
				vo.cand = c; vo.vol = 0.001; vo.want = GainOf(c);
				break;
			}
		}
	}

	void StepFades()
	{
		for (int v = 0; v < voices.Size(); v++)
		{
			let vo = voices[v];
			if (!vo || vo.cand < 0 || vo.vol == vo.want) continue;
			vo.vol = vo.vol < vo.want ? min(vo.want, vo.vol + FADE) : max(vo.want, vo.vol - FADE);
			if (vo.vol <= 0) { vo.A_StopSound(SLOT); vo.cand = -1; continue; }
			vo.A_SoundVolume(SLOT, vo.vol);
		}
	}

	// ---- Cosmo's dark stingers: one timer, each player hears it on its own machine only ----------
	void OneShot()
	{
		// every random draw comes before the local volume test, so all machines draw the same
		nextShot = Level.maptime + Random[RSEnvAmb](350, 2100);
		String snd = String.Format("rsenv/dark/%d", Random[RSEnvAmb](0, 9));
		double v = FRandom[RSEnvAmb](0.13, 0.38);
		let cv = CVar.FindCVar('rsenv_amb_dark');          // nosave, audio only
		v *= cv ? cv.GetFloat() : 1.0;
		if (v <= 0) return;
		for (int p = 0; p < MAXPLAYERS; p++)
		{
			if (playeringame[p] && players[p].mo) players[p].mo.A_StartSound(snd, CHAN_AUTO, CHANF_LOCAL, v, ATTN_NONE);
		}
	}

	override void WorldTick()
	{
		if (off) return;
		if (!thingsDone) { if (rSnd.Size() == 0) BuildTable(); ScanThings(); }
		if (Level.maptime % PICK_EVERY == 0) Reassign();
		StepFades();
		if (nextShot > 0 && Level.maptime >= nextShot) OneShot();
	}
}
