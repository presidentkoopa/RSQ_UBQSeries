// RSQ_ArcadeSystems -- THE RADIO (owner 2026-12-22 09:14): "choose Synth of Yamaha or OG Map Music for next map. maybe support up to six
// music mods? or is there no limit ... we can use the tune knob to select station or just touch it. the meter at the top can be an
// oscilloscope ... when we load into the map, we always hear our PSIV music unless the player goes to the radio and makes a change,
// then their selection takes over and that music mod continues on the next map, but when we load into our map it is always ours at first."
//
// It hangs on the break room's east wall at arm's height, across from the route map. A STATION is a music mod that is loaded: every
// file that brings songs and no maps is one, by its own file's name, as many as there are. The first is the maps' own music.
//   TOUCH a station: it plays, now, and on the maps from then on. Touch it again: another of its songs.
//   THE KNOB: take hold of it (the grip) and turn it: the next station, and the next. With more than six the list moves along.
//   Without a headset: look at a station, or the knob, from close by and press USE.
// Nothing picked, it does nothing at all: every map and every music mod is as it was. It works on the maps of a route only, not in a net game.
// The first song heard is the one picked here; each map after it draws another of the station's.
class RSQAS_Station { String title, box; Array<String> songs; }

class RSQAS_Radio : EventHandler
{
	const CARD = "rsqas_radio";                 // "<file>|<song>|<1 while the song has not been on a map>"; the maps' own music is file "*"
	const X = 444.0; const Y = -16.0; const FOOT = 12.0; const SIZE = 0.27;
	const SEEN = 6; const TOPROW = 158.0; const HIGH = 21.5; const LEFTX = -124.0; const WIDE = 172.0;
	const KX = 87.0; const KZ = 96.0;
	const BARS = 58;
	Array<RSQAS_Station> st;
	int scan;                                   // the next lump to look at, -1 done
	Array<int> boxNo, boxSt;                    // each file met, and its station (-1 none)
	RSQAS_Page page; Vector2 face;
	Array<Actor> all, rowBits, bar; Actor plate[SEEN], knob;
	int first, on, knobAt;                        // the row at the top; the station picked, -1 none; the knob's step
	double push[SEEN];
	bool freed[2], held[2]; double heldAt[2]; bool usedDown;
	String loud; int songAt, tall; bool ours;
	bool inRoom, onMap, mine; String want;

	static bool Song(String f, int ns)
	{
		f = f.MakeLower();
		if (f.Length() < 3 || f.Left(7) == "sounds/" || f.Left(1) == ".") return false;
		if (ns == Wads.ns_music || f.Left(6) == "music/" || f.IndexOf("/music/") >= 0) return f.Mid(f.Length() - 1) != "/" && f.Mid(max(0, f.Length() - 4)) != ".txt";
		int pt = f.RightIndexOf(".");
		if (pt >= 0)
		{
			String e = f.Mid(pt + 1);
			return e == "ogg" || e == "mp3" || e == "mid" || e == "flac" || e == "vgm" || e == "vgz" || e == "it" || e == "xm" || e == "mod" || e == "s3m" || e == "mus" || e == "opus" || e == "spc";
		}
		return f.IndexOf("/") < 0 && (f.Left(2) == "d_" || (f.Left(4) == "song" && f.ByteAt(4) >= 48 && f.ByteAt(4) <= 57) || f.Left(5) == "soch_");
	}
	// a file's own name, as it can be read: no folder, no ending, no version's dashes
	static String Named(String s)
	{
		s.Replace(String.Format("%c", 92), "/");
		int k = s.RightIndexOf("/"); if (k >= 0) s = s.Mid(k + 1);
		k = s.RightIndexOf("."); if (k > 0) s = s.Left(k);
		s.Replace("_", " "); s.Replace("-", " ");
		return s.MakeUpper().Left(36);
	}

	void Look()                                 // some of the files' lumps, every tic, so that nothing halts for it
	{
		int n = Wads.GetNumLumps(), end = min(n, scan + 5000);
		for (int i = scan; i < end; i++)
		{
			int c = Wads.GetLumpContainer(i), b = boxNo.Find(c);
			if (b == boxNo.Size())
			{
				String nm = Wads.GetContainerName(c).MakeLower();
				boxNo.Push(c);
				// the engine's own, the game's, and this series' are no stations
				bool skip = c < 1 || nm.IndexOf("rsq_") >= 0 || nm.IndexOf("qzdoom") >= 0 || nm.IndexOf("gzdoom") >= 0 || nm.IndexOf("game_support") >= 0 || nm.IndexOf("lights.pk3") >= 0 || nm.IndexOf("brightmaps") >= 0 || nm.IndexOf("game_widescreen") >= 0;
				if (skip) boxSt.Push(-1);
				else { let s = new("RSQAS_Station"); s.box = Named(nm); s.title = s.box; st.Push(s); boxSt.Push(st.Size() - 1); }
			}
			int k = boxSt[b];
			if (k < 0) continue;
			String f = Wads.GetLumpFullName(i);
			String l = f.MakeLower();
			if (l.Left(5) == "maps/" || (l.IndexOf("/") < 0 && ((l.Left(3) == "map" && l.Length() == 5) || (l.Length() == 4 && l.Left(1) == "e" && l.Mid(2, 1) == "m")))) { boxSt[b] = -1; st[k].songs.Clear(); continue; }   // maps: their music is the maps' own
			if (Song(f, Wads.GetLumpNamespace(i))) st[k].songs.Push(f);
		}
		scan = end;
		if (scan < n) return;
		scan = -1;
		for (int i = st.Size() - 1; i > 0; i--) if (st[i].songs.Size() < 2) st.Delete(i);
		for (int i = 0; i < st.Size(); i++) Console.Printf("RSQAS radio %d: %s, %d songs", i, st[i].title, st[i].songs.Size());
	}
	void Begin()
	{
		st.Clear(); boxNo.Clear(); boxSt.Clear(); scan = 0;
		let s = new("RSQAS_Station"); s.title = "OG MAP MUSIC"; s.box = "*"; st.Push(s);
	}

	void Read()                                 // what is picked
	{
		on = -1;
		Array<String> f; CVar.FindCVar(CARD).GetString().Split(f, "|");
		if (f.Size() != 3) return;
		for (int i = 0; i < st.Size(); i++) if (st[i].box ~== f[0]) on = i;
	}
	void Pick(int i)
	{
		if (i < 0 || i >= st.Size()) return;
		let s = st[i];
		String song = "*";
		if (s.songs.Size())
		{
			String was = musplaying.name;
			for (int k = 0; k < 8; k++) { song = s.songs[Random[rsqasradio](0, s.songs.Size() - 1)]; if (!(song ~== was)) break; }
		}
		on = i; mine = true;
		CVar.FindCVar(CARD).SetString(String.Format("%s|%s|1", s.box, song));
		S_ChangeMusic(song, 0, true, true);
		ours = song == "*"; songAt = level.maptime;
		if (i < first) first = i; else if (i >= first + SEEN) first = i - SEEN + 1;
		Rows();
		if (knob) knob.A_StartSound("rsqas/boardtouch", CHAN_AUTO);
		Console.Printf("RSQAS radio: %s, %s", s.title, song);
	}

	// ---- on the wall
	Actor Put(String tex, double x, double z, double t, double w, double h) { let g = page.Flat("graphics/rsqas/radio/" .. tex .. ".png", x, z, t, w, h); if (g) all.Push(g); return g; }
	void Hang()
	{
		page = new("RSQAS_Page");
		face = (-1, 0);
		page.mid = (X, Y, FOOT); page.near = face; page.right = (-face.y, face.x); page.facing = atan2(face.y, face.x); page.size = SIZE; page.eye = 0; page.stretch = level.pixelstretch;
		let p = Put("RQRDP", -134, 230, 0, 268, 238);
		for (int i = 0; i < BARS; i++) bar.Push(page.Flat("graphics/rsqas/RQSC08.png", -116 + i * 4, 192, 1.5, 4.1, 1));
		for (int i = 0; i < BARS; i++) if (bar[i]) all.Push(bar[i]);
		int bw; [bw, tall] = TexMan.GetSize(TexMan.CheckForTexture("graphics/rsqas/RQSC08.png", TexMan.Type_Any));
		knob = Put("RQRDK00", KX - 37, KZ + 37 / page.stretch, 2.5, 74, 74 / page.stretch);
		Read(); first = max(0, on - SEEN + 1);
		Rows();
		loud = Wads.ReadLump(Wads.CheckNumForFullName("zscript/rsqas/RSQASRM.txt"));
		ours = true; songAt = 0;
	}
	void Rows()
	{
		static const String WHO[] = { "DoomImp", "Cacodemon", "Cyberdemon", "Revenant", "HellKnight", "Fatso", "LostSoul", "Arachnotron" };
		for (int i = 0; i < rowBits.Size(); i++) if (rowBits[i]) rowBits[i].Destroy();
		rowBits.Clear();
		for (int r = 0; r < SEEN; r++)
		{
			plate[r] = null;
			int i = first + r;
			if (i >= st.Size()) continue;
			double z = TOPROW - r * HIGH;
			plate[r] = page.Flat(i == on ? "graphics/rsqas/radio/RQRDL.png" : "graphics/rsqas/radio/RQRDS.png", LEFTX, z, 1.2, WIDE, 20);
			if (plate[r]) rowBits.Push(plate[r]);
			let d = GetDefaultByType((class<Actor>)(WHO[i % 8]));
			TextureID x; if (d && d.SpawnState) x = RSQAS_Look.Of(d.SpawnState, 0);
			if (x.IsValid())
			{
				int w, h; [w, h] = TexMan.GetSize(x); double k = min(22.0 / w, 21.0 / h); Vector2 o = TexMan.GetScaledOffset(x);
				let g = Actor.Spawn("RSQAS_CardGlyph", page.At(LEFTX + 14 - w * k * 0.5 + o.x * k, z - 20 + h * k - o.y * k, 3.0), NO_REPLACE);
				if (g) { g.angle = page.facing; g.picnum = x; g.scale = (k * SIZE, k * SIZE); if (i != on) g.alpha = 0.55; rowBits.Push(g); }
			}
			String s = st[i].title; double sc = min(0.5, 138.0 / (16 * max(1, int(s.Length()))));
			page.Text(s, i == on ? "W" : "A", sc, LEFTX + 30, z - 10 + 8 * sc, 2.0, rowBits);
		}
	}

	// ---- the hands
	Vector3 Spot(Vector3 p) { Vector2 d = p.xy - (X, Y); return ((d dot page.right) / SIZE, (p.z - FOOT) / SIZE, d dot face); }
	int Row(double x, double z) { if (x < LEFTX || x > LEFTX + WIDE || z > TOPROW) return -1; int r = int((TOPROW - z) / HIGH); return r < SEEN && first + r < st.Size() ? r : -1; }
	void Turn(int by) { int n = st.Size(); if (n < 1) return; knobAt = (knobAt + by * 2 + 24) % 24; Pick(on < 0 ? (by > 0 ? 0 : n - 1) : (on + by + n) % n); }

	void Feel(int i, Vector3 where, double ang, double pit)
	{
		Vector3 tip = where + (cos(ang) * cos(pit), sin(ang) * cos(pit), -sin(pit)) * 7;
		Vector3 a = Spot(tip), b = Spot(where);
		if (Row(a.x, a.y) < 0 && b.z < a.z) a = b;
		// the knob
		double kx = a.x - KX, kz = a.y - KZ;
		bool near = held[i] ? abs(a.z) < 22 && kx * kx + kz * kz < 80 * 80 : abs(a.z) < 9 && kx * kx + kz * kz < 44 * 44;
		if (near) RSQAS_Grips.Ready(i, true);
		if (near && RSQAS_Grips.Down(i))
		{
			double at = kx * kx + kz * kz > 36 ? atan2(kx, kz) : heldAt[i];        // clockwise from the top
			if (!held[i]) { held[i] = true; heldAt[i] = at; if (knob) knob.A_StartSound("rsqas/boardtouch", CHAN_AUTO); return; }
			double d = Actor.DeltaAngle(heldAt[i], at);
			if (abs(d) >= 32) { heldAt[i] = at; Turn(d > 0 ? 1 : -1); }
			return;
		}
		held[i] = false;
		int r = abs(a.z) < 11 ? Row(a.x, a.y) : -1;
		if (r < 0 || a.z > 5) { freed[i] = true; if (r >= 0) push[r] = max(push[r], 1.5); return; }
		if (!freed[i] || a.z > 3) return;
		freed[i] = false; push[r] = -1.0;
		Pick(first + r);
	}
	void Eye(PlayerPawn mo)
	{
		bool down = players[consoleplayer].cmd.buttons & BT_USE, press = down && !usedDown;
		usedDown = down;
		Vector3 e = (mo.pos.xy, players[consoleplayer].viewz); Vector2 d = (cos(mo.angle), sin(mo.angle));
		double toward = -(d dot face), away = (e.xy - (X, Y)) dot face;
		if (toward < 0.2 || away < 0 || away > 100) return;
		double far = away / toward;
		Vector3 p = Spot((e.xy + d * far, e.z - tan(mo.pitch) * far));
		int r = Row(p.x, p.y);
		if (r >= 0) { push[r] = max(push[r], 1.5); if (press) Pick(first + r); }
		else if (press && abs(p.x - KX) < 44 && abs(p.y - KZ) < 44) Turn(1);
	}

	// how loud our own song was q tics into it, 0..1 (a script cannot hear: tools/arcade/radio_art.py measured the song beforehand)
	double Volume(int q) { int n = loud.Length(); return q < 0 || n < 9 ? 0 : (loud.ByteAt((q / 3) % n) - 48) / 9.0; }
	// the halls' light goes with the song (halls.zs): `late` tics behind it, and softened so that nothing flashes. Under 0: not our song
	double Beat(int late) { if (!page || !ours) return -1; int q = level.maptime - songAt - late; return (Volume(q) + Volume(q - 3) * 2 + Volume(q - 6) * 2 + Volume(q - 9)) / 6; }

	void Wave()                                 // the oscilloscope: one bright line, a piece of it to each step across
	{
		int t = level.maptime - songAt; double y0;
		for (int i = 0; i <= BARS; i++)
		{
			double a, m = i - BARS * 0.5, wide = 0.35 + 0.65 * cos(m * 180 / BARS);
			if (ours) a = 0.08 + 0.92 * Volume(t - int(abs(m)) / 6 * 3);                       // our own song: as loud as it is
			else a = 0.45 + 0.20 * sin(t * 13.0) + 0.15 * sin(t * 5.1 + 40);                // another's cannot be known: only a wave
			double y = 19 * a * wide * (0.62 * sin(i * 47.0 + t * 23) + 0.38 * sin(i * 101.0 - t * 37));
			if (i && bar[i - 1])
			{
				double lo = min(y, y0) - 0.9, h = abs(y - y0) + 1.8;
				bar[i - 1].scale.y = h * SIZE / tall; bar[i - 1].SetOrigin(page.At(-116 + (i - 1) * 4, 192 + lo + h, 1.5), true);
			}
			y0 = y;
		}
	}

	override void WorldLoaded(WorldEvent e)
	{
		inRoom = false; onMap = false;
		if (multiplayer) return;
		let c = RSQAS_Continue(EventHandler.Find("RSQAS_Continue"));
		inRoom = level.MapName.Left(5) ~== "RSQAR";
		onMap = !inRoom && c && c.OnRoute();
		if (e.IsSaveGame) return;
		all.Clear(); bar.Clear(); rowBits.Clear(); page = null; on = -1; first = 0; want = ""; mine = false;
		if (inRoom || (onMap && CVar.FindCVar(CARD).GetString() != "")) Begin(); else scan = -1;
	}
	// a room loaded from a save: hung again
	void Again()
	{
		if (!page) return;
		for (int i = 0; i < all.Size(); i++) if (all[i]) all[i].Destroy();
		for (int i = 0; i < rowBits.Size(); i++) if (rowBits[i]) rowBits[i].Destroy();
		all.Clear(); bar.Clear(); rowBits.Clear();
		Hang();
	}

	override void WorldTick()
	{
		if (scan >= 0) { Look(); if (scan >= 0) return; if (inRoom) Hang(); }
		if (onMap) { Sing(); return; }
		if (!inRoom) return;
		// "when we load into our map it is always ours at first": also when a music mod starts its own there
		if (!mine && level.maptime < 175 && !(musplaying.name.Left(11) ~== "music/RSQAS")) S_ChangeMusic("*", 0, true);
		if (!page) return;
		Wave();
		let mo = players[consoleplayer].mo;
		if (mo && mo.health > 0)
		{
			if (!mo.OverrideAttackPosDir) Eye(mo);
			else { Feel(0, mo.AttackPos, mo.AttackAngle, mo.AttackPitch); Feel(1, mo.OffhandPos, mo.OffhandAngle, mo.OffhandPitch); }
		}
		for (int r = 0; r < SEEN; r++)
		{
			if (plate[r]) { Vector3 q = page.At(LEFTX, TOPROW - r * HIGH, 1.2 + push[r] * 1.6); plate[r].SetOrigin(q, true); }
			push[r] *= 0.8;
		}
		if (knob) knob.picnum = TexMan.CheckForTexture(String.Format("graphics/rsqas/radio/RQRDK%02d.png", knobAt), TexMan.Type_Any);
	}

	// ---- on a map: the station's song, and for its first seconds nobody else's (the music mods start their own as a map begins)
	void Sing()
	{
		if (want == "")
		{
			Read();
			if (on < 0) { onMap = false; return; }
			Array<String> f; CVar.FindCVar(CARD).GetString().Split(f, "|");
			let s = st[on];
			want = "*";
			if (s.songs.Size())
			{
				want = f[1];
				if (f[2] != "1") want = s.songs[Random[rsqasradio](0, s.songs.Size() - 1)];
			}
			CVar.FindCVar(CARD).SetString(String.Format("%s|%s|0", s.box, want));
			Console.Printf("RSQAS radio on %s: %s, %s", level.MapName, s.title, want);
		}
		S_ChangeMusic(want, 0, true);             // (the song that already plays goes on)
		if (level.maptime > 175) onMap = false;
	}
}
