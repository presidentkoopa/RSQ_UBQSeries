// RSQ Environment: ROOMS THAT ECHO (this was LiveReverb). The engine can put a room's echo on every sound (its reverbs, one a
// sound zone); hardly a map sets one. Here the room you stand in is measured and the reverb it would have is set: a hall
// rings, a cave booms, a wooden room is dry, a corridor is a corridor, outside there is hardly any.
// HOW IT IS MEASURED: eight looks out from your eyes to the walls, when you have changed rooms or walked 96 units, and once
// every two seconds for doors that moved. No actor is made. (The old mod fired eight invisible missiles from you twice a
// second: every mod that watches what is spawned had to look at each.) What the walls and the floor are made of counts too.
// A room whose map set an echo of its own keeps it. This machine's sound only: nothing of it reaches the game.
// NOTHING IS HEARD while the engine's own switch is off (snd_efx, "Sound Engine Reverb" on the page).
// RSQ SLOWMO: "Echo Only When Down" there (rsqsm_down_reverb) holds it off until you are DOWN: asked by name, "echo.hold".
class RSEnv_RoomEcho : EventHandler
{
	enum EEnv { E_OFF = 0, E_ROOM = 0x200, E_BATH = 0x300, E_LIVING = 0x400, E_STONE = 0x500, E_AUDIT = 0x600, E_CAVE = 0x800, E_ARENA = 0x900, E_HANGAR = 0xA00,
		E_CARPET = 0xB00, E_HALL = 0xC00, E_STONEHALL = 0xD00, E_ALLEY = 0xE00, E_CITY = 0x1000, E_QUARRY = 0x1200, E_PLAIN = 0x1300, E_PARKING = 0x1400, E_SEWER = 0x1500,
		E_DIZZY = 0x1800, E_MUFFLE = 0xFFFF };      // (the engine's own numbers, read out of QuestZDoom 17.3's table)
	enum EMat { M_PLAIN, M_STONE, M_ROCK, M_WOOD, M_METAL, M_LIQUID }
	const FAR = 2048.0;

	transient Map<int, int> matOf;          // int(TextureID) -> EMat + 1
	transient Array<int> own;               // a zone's number -> the echo the map gave it (0: none)
	transient Vector3 lastAt;
	transient int lastSec, lastTic, room, shown, shownZone;
	transient bool begun;
	transient Service sm;
	transient bool smAsked;

	override void WorldTick()
	{
		let cam = players[consoleplayer].camera;
		if (!cam || !cam.CurSector) return;
		if (!rsenv_reverb) { if (begun) { Give(cam, -1); begun = false; } return; }
		int t = level.maptime, si = cam.CurSector.Index();
		if (!begun) FindOwn();
		if (aside) return;
		if (!begun || si != lastSec || t - lastTic >= 70 || level.Vec3Diff(lastAt, cam.pos).Length() > 96) { begun = true; lastSec = si; lastAt = cam.pos; lastTic = t; room = Measure(cam); }
		int want = room;
		if (!smAsked) { smAsked = true; let it = ServiceIterator.Find("RSQSM_Service"); Service s; while (s = it.Next()) if (s.GetClassName() == 'RSQSM_Service') sm = s; }
		int hold = sm ? sm.GetInt("echo.hold", "", consoleplayer) : 0;      // 0 as always, 1 held off (standing), 2 DOWN: the room, never the muffle
		if (hold == 1) want = E_OFF;
		else if (hold <= 0)
		{
			let p = players[consoleplayer];
			if (rsenv_reverb_low && p.mo == cam && p.health > 0 && p.health <= 25) want = E_MUFFLE;
			else if (rsenv_reverb_inv && p.mo == cam && p.mo.FindInventory("PowerInvulnerable", true)) want = E_DIZZY;
		}
		Give(cam, want);
	}

	// The echoes the map's maker set (its SoundEnvironment things; the engine does not tell what a zone has now). And LiveReverb
	// itself, still in somebody's load order: it writes its own every tic, so this one stands aside.
	transient bool aside;
	void FindOwn()
	{
		String cn = "DistanceCheckerCeiling"; class<Actor> old = cn;
		aside = old != null;
		own.Clear();
		let it = ThinkerIterator.Create("SoundEnvironment"); Actor a;
		while (a = Actor(it.Next()))
		{
			if (!a.CurSector || a.bDORMANT) continue;
			int z = a.CurSector.ZoneNumber;
			while (own.Size() <= z) own.Push(0);
			own[z] = (a.args[0] << 8) | a.args[1];
		}
	}

	// env -1: the map's own back
	void Give(Actor cam, int env)
	{
		Sector s = cam.CurSector;
		int z = s.ZoneNumber;
		if (z < 0) return;
		while (own.Size() <= z) own.Push(0);
		int mine = own[z];
		if (env < 0 || (mine > 0 && env != E_MUFFLE && env != E_DIZZY)) env = mine;
		if (z == shownZone && env == shown) return;
		shownZone = z; shown = env;
		s.SetEnvironmentID(env);
		if (rsenv_debug) Console.Printf("RSEnv: echo 0x%x in zone %d (sector %d)", env, z, s.Index());
	}

	int Mat(TextureID t)
	{
		if (!t.IsValid()) return M_PLAIN;
		int k = matOf.GetIfExists(int(t));
		if (k) return k - 1;
		String n = TexMan.GetName(t);
		n = n.MakeUpper();
		static const String W[] = { "WOOD", "PANEL", "CRATE", "BOOK", "CARPET", "FLAT5_1", "FLAT5_2", "CEIL1_1", "FLOOR4_", "FLOOR5_",
			"ROCK", "ASH", "ZIMMER", "MFLR8_", "FLAT5_7", "FLAT5_8", "FLAT10", "GRASS", "MUD",
			"STON", "MARB", "GST", "BRICK", "SP_", "BSTONE", "CEMENT", "BIGBRIK", "FLAT5_4", "FLAT1", "DEM1_", "TILE",
			"SHAWN", "METAL", "SUPPORT", "PIP", "COMP", "SILVER", "SW1COMP", "TEK", "BROWNPIP", "BFALL", "STEP", "SLIME14", "SLIME15", "SLIME16",
			"WATER", "NUKAGE", "BLOOD", "SLIME0", "LAVA", "SLUDGE" };
		static const int WM[] = { M_WOOD, M_WOOD, M_WOOD, M_WOOD, M_WOOD, M_WOOD, M_WOOD, M_WOOD, M_PLAIN, M_PLAIN,
			M_ROCK, M_ROCK, M_ROCK, M_ROCK, M_ROCK, M_ROCK, M_ROCK, M_ROCK, M_ROCK,
			M_STONE, M_STONE, M_STONE, M_STONE, M_STONE, M_STONE, M_STONE, M_STONE, M_STONE, M_STONE, M_STONE, M_STONE,
			M_METAL, M_METAL, M_METAL, M_METAL, M_METAL, M_METAL, M_METAL, M_METAL, M_METAL, M_METAL, M_METAL, M_METAL, M_METAL, M_METAL,
			M_LIQUID, M_LIQUID, M_LIQUID, M_LIQUID, M_LIQUID, M_LIQUID };
		k = M_PLAIN;
		for (int i = 0; i < W.Size(); i++) if (n.IndexOf(W[i]) >= 0) { k = WM[i]; break; }
		matOf.Insert(int(t), k + 1);
		return k;
	}

	int Measure(Actor cam)
	{
		double d[8], sum = 0; int cnt[6], open = 0;
		double eye = cam.player ? cam.player.viewz - cam.pos.z : cam.height * 0.75;
		for (int i = 0; i < 8; i++)
		{
			FLineTraceData tr;
			cam.LineTrace(i * 45.0, FAR, 0, TRF_THRUACTORS | TRF_ABSOFFSET, eye, data: tr);
			d[i] = tr.HitType == TRACE_HitNone ? FAR : tr.Distance;
			sum += d[i];
			if (tr.HitSector && tr.HitSector.GetTexture(Sector.ceiling) == skyflatnum) open++;
			if (tr.HitType == TRACE_HitWall) cnt[Mat(tr.HitTexture)]++;
		}
		Sector s = cam.CurSector;
		bool sky = s.GetTexture(Sector.ceiling) == skyflatnum;
		int fm = Mat(s.GetTexture(Sector.floor));
		cnt[fm] += 2;
		if (!sky) cnt[Mat(s.GetTexture(Sector.ceiling))]++;
		int m = M_PLAIN;
		for (int i = 1; i < 5; i++) if (cnt[i] >= 3 && (m == M_PLAIN || cnt[i] > cnt[m])) m = i;
		double size = sum / 8, h = s.ceilingplane.ZAtPoint(cam.pos.xy) - s.floorplane.ZAtPoint(cam.pos.xy);
		int e;
		if (sky && open >= 5) e = size > 900 ? E_PLAIN : m == M_ROCK || m == M_STONE ? E_QUARRY : size < 260 ? E_ALLEY : E_CITY;
		else
		{
			// the narrowest way through and the longest: a corridor
			double lo = 1e9, hi = 0;
			for (int i = 0; i < 4; i++) { double w = d[i] + d[i + 4]; lo = min(lo, w); hi = max(hi, w); }
			if (lo < 200 && hi > lo * 3) e = fm == M_LIQUID ? E_SEWER : m == M_STONE || m == M_ROCK ? E_STONEHALL : m == M_WOOD ? E_CARPET : E_HALL;
			else if (m == M_ROCK && size > 110) e = E_CAVE;
			else if (size < 130) e = m == M_WOOD ? E_LIVING : m == M_STONE ? E_BATH : E_ROOM;
			else if (size < 380) e = m == M_WOOD ? E_LIVING : m == M_STONE ? E_STONE : E_ROOM;
			else if (h < 144) e = E_PARKING;
			else if (size < 800) e = E_AUDIT;
			else e = h > 320 ? E_ARENA : E_HANGAR;
		}
		if (rsenv_debug) Console.Printf("RSEnv: room %.0f across, %.0f high, material %d, sky %d of 8: echo 0x%x", size * 2, h, m, open, e);
		return e;
	}
}
