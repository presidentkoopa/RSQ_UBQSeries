// RSQ_ArcadeSystems -- THE RADIO (owner 2026-12-22 09:14): "choose Synth of Yamaha or OG Map Music for next map. maybe support up to six
// music mods? or is there no limit ... we can use the tune knob to select station or just touch it. the meter at the top can be an
// oscilloscope ... when we load into the map, we always hear our PSIV music unless the player goes to the radio and makes a change,
// then their selection takes over and that music mod continues on the next map, but when we load into our map it is always ours at first."
//
// It is his picture 32 (sent again 13:23: "NO THE FUCK IT IS NOT"), and no words on it but the stations' names (13:24, 13:25).
// It hangs on the break room's east wall at arm's height, across from the route map. A STATION is a music mod that is loaded: every
// file that brings songs and no maps is one, as many as there are; the maps' own music is one too.
//   TOUCH a station: it plays, now, and on the maps from then on. Touch it again: another of its songs.
//   THE RIGHT KNOB: take hold of it (the grip) and turn it: the next station, and the next; the needle goes along. THE LEFT KNOB: how loud.
//   Up to four stations are the picture's four; up to six stand three high; with more than six they move along.
//   Without a headset: look at a station, or a knob, from close by and press USE.
// Nothing picked, it does nothing at all: every map and every music mod is as it was. It works on the maps of a route only, not in a net game.
// The first song heard is the one picked here; each map after it draws another of the station's.
class RSQAS_Station { String title, box; int look; Array<String> songs; }

class RSQAS_Radio : EventHandler
{
	const CARD = "rsqas_radio";                 // "<file>|<song>|<1 while the song has not been on a map>"; the maps' own music is file "*"
	const X = 444.0; const Y = -16.0; const FOOT = 14.0; const SIZE = 0.048;       // the panel is 1740 by 1100 of these
	const BARS = 130; const COLS = 44;
	const KY = 999.0; const VX = 187.0; const TX = 1553.0;                          // the knobs' middles
	Array<RSQAS_Station> st;
	int scan;                                   // the next lump to look at, -1 done
	Array<int> boxNo, boxSt;                    // each file met, and its station (-1 none)
	RSQAS_Page page; Vector2 face;
	Array<Actor> all, rowBits, bar, col; Actor plate[6], knob, vknob, needle;
	int first, on, knobAt, seen;                // the station at the top left; the station picked, -1 none; the knob's step; how many show
	double push[6], needleX, vol; bool made;
	bool freed[2]; int held[2]; double heldAt[2]; bool usedDown;
	String loud; int songAt, tall; bool ours;
	bool inRoom, onMap, mine; String kept; String want;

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
		// the three of the picture first, by the names it gives them, then the maps' own music in its fourth place, then the others
		Array<RSQAS_Station> was; was.Move(st);
		static const String KEY[] = { "SYNTHDOOM", "YAMAHA", "SOUNDSCAPE" }; static const String CALLED[] = { "SYNTHDOOM", "YAMAHA", "COSMIC HORROR" };
		for (int k = 0; k < 3; k++) for (int i = 1; i < was.Size(); i++) if (was[i] && was[i].box.IndexOf(KEY[k]) >= 0) { was[i].title = CALLED[k]; was[i].look = k; st.Push(was[i]); was[i] = null; break; }
		int n4 = 4;
		for (int i = 1; i < was.Size() && st.Size() < 3; i++) if (was[i]) { was[i].look = n4++; st.Push(was[i]); was[i] = null; }
		was[0].look = 3; st.Push(was[0]); was[0] = null;
		for (int i = 1; i < was.Size(); i++) if (was[i]) { was[i].look = n4++; st.Push(was[i]); }
		for (int i = 0; i < st.Size(); i++) Console.Printf("RSQAS radio %d: %s (%s), %d songs", i, st[i].title, st[i].box, st[i].songs.Size());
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
		kept = String.Format("%s|%s|1", s.box, song);
		CVar.FindCVar(CARD).SetString(kept);
		S_ChangeMusic(song, 0, true, true);
		ours = song == "*"; songAt = level.maptime;
		Rows();
		if (knob) knob.A_StartSound("rsqas/boardtouch", CHAN_AUTO);
		Console.Printf("RSQAS radio: %s, %s", s.title, song);
	}

	// ---- on the wall: x and y as in the picture, from the panel's top left corner; t before it
	Vector3 Spot(double x, double y, double t) { return page.At(x - 870, (1100 - y) / page.stretch, t); }
	Actor Put(String tex, double x, double y, double t, double w, double h) { let g = page.Flat("graphics/rsqas/radio/" .. tex .. ".png", x - 870, (1100 - y) / page.stretch, t, w, h / page.stretch); if (g) all.Push(g); return g; }
	void Hang()
	{
		page = new("RSQAS_Page");
		face = (-1, 0);
		page.mid = (X, Y, FOOT); page.near = face; page.right = (-face.y, face.x); page.facing = atan2(face.y, face.x); page.size = SIZE; page.eye = 0; page.stretch = level.pixelstretch;
		Put("RQRDP", -30, -30, 0, 1800, 1160);
		// THE OSCILLOSCOPE AND THE METER ARE ONE SHEET (owner 2026-12-26, of the count of the room: "Build it"): they were 130 pieces of line and 44 columns, each its own
		// picture moved or changed every tic. shaders/rsqas/radio.fp draws both from the numbers Wave() sends; the sheet is the panel's 80..1660 by 40..1040
		let dial = page.Sheet("RSQAS_LiveSheet", 0, (80 - 870, 60 / page.stretch, 12), (1660 - 870, 60 / page.stretch, 12), (0, 1, 0), 1000);
		if (dial) all.Push(dial);
		needle = Put("RQRDN", 0, 55, 20, 40, 210);
		vknob = Put("RQRDK00", VX - 88, KY - 88, 14, 176, 176);
		knob = Put("RQRDK00", TX - 88, KY - 88, 14, 176, 176);
		loud = Wads.ReadLump(Wads.CheckNumForFullName("zscript/rsqas/RSQASRM.txt"));
		Read(); Rows(); needleX = NeedleAt();
		ours = true; songAt = 0; made = true;
	}
	double NeedleAt() { return on < 0 ? 100 : 100 + 1536 * (on + 0.5) / max(1, st.Size()); }      // where on the dial the needle belongs
	double RowHigh() { return seen > 4 ? 187 : 288; }
	void Rows()
	{
		static const String WHO[] = { "Cacodemon", "Cyberdemon", "DoomImp", "HellKnight", "Revenant", "Fatso", "BaronOfHell", "Arachnotron", "Demon", "Archvile", "ZombieMan", "PainElemental" };
		static const int TONE[] = { 0, 1, 2, 3, 4, 5 };
		for (int i = 0; i < rowBits.Size(); i++) if (rowBits[i]) rowBits[i].Destroy();
		rowBits.Clear();
		int n = st.Size();
		seen = n > 4 ? 6 : 4;
		if (n <= seen) first = 0;
		else if (on >= 0) { while (on < first) first -= 2; while (on >= first + seen) first += 2; }
		double high = seen > 4 ? 172 : 258;
		for (int r = 0; r < 6; r++)
		{
			plate[r] = null;
			int i = first + r;
			if (r >= seen || i >= n) continue;
			double x = r % 2 ? 882 : 55, y = 300 + (r / 2) * RowHigh();
			int c = TONE[st[i].look % 6];
			plate[r] = page.Flat(String.Format("graphics/rsqas/radio/RQRD%d%d%d.png", seen, c, i == on), x - 16 - 870, (1100 - y + 16) / page.stretch, 8, 835, (high + 32) / page.stretch);
			if (plate[r]) rowBits.Push(plate[r]);
			// the monster, in the station's color, whole in the card's left end
			TextureID q = RSQAS_Toy.ItemPic(WHO[st[i].look % 12]);
			if (q.IsValid())
			{
				int w, h; [w, h] = TexMan.GetSize(q); double k = min(216.0 / w, (high - 26) / h); Vector2 o = TexMan.GetScaledOffset(q);
				let g = Actor.Spawn("RSQAS_CardGlyph", Spot(x + 122 - w * k * 0.5 + o.x * k, y + high * 0.5 - h * k * 0.5 + o.y * k, 26), NO_REPLACE);
				if (g) { g.angle = page.facing; g.picnum = q; g.scale = (k * SIZE, k * SIZE / page.stretch); g.A_SetTranslation("rsqasrad" .. c); rowBits.Push(g); }
			}
			Lettered(st[i].title, x + 245, y + high * 0.5, 535, seen > 4 ? 2.4 : 3.0);
		}
	}
	// a station's name, middle height y, in one line or, when it is long, in two
	void Lettered(String s, double x, double y, double wide, double sc)
	{
		String b = "";
		int n = s.Length();
		if (n * 16 * 2.0 > wide)
		{
			int cut = -1;
			for (int i = 1; i < n - 1; i++) if (s.ByteAt(i) == 32 && (cut < 0 || abs(i * 2 - n) < abs(cut * 2 - n))) cut = i;
			if (cut > 0) { b = s.Mid(cut + 1); s = s.Left(cut); }
		}
		sc = min(sc, wide / (16.0 * max(1, max(int(s.Length()), int(b.Length())))));
		double top = b == "" ? y - 8 * sc : y - 19 * sc;
		for (int l = 0; l < 2; l++)
		{
			int k = rowBits.Size();
			String t = l ? b : s;
			if (t != "") page.Text(t, "W", sc, x - 870, (1100 - top - l * 22 * sc) / page.stretch, 22, rowBits);
			for (; k < rowBits.Size(); k++) rowBits[k].scale.y /= page.stretch;
		}
	}

	// ---- the hands. A point of the world on the panel: x, y, and how far before it, in map units
	Vector3 Spot3(Vector3 p) { Vector2 d = p.xy - (X, Y); return ((d dot page.right) / SIZE + 870, 1100 - (p.z - FOOT) / SIZE * page.stretch, d dot face); }
	int Row(double x, double y)
	{
		if (x < 55 || x > 1685 || (x > 858 && x < 882) || y < 300 || y > 846) return -1;
		int r = int((y - 300) / RowHigh()) * 2 + (x > 870);
		return r < seen && first + r < st.Size() ? r : -1;
	}
	void Turn(int by) { int n = st.Size(); if (n < 1) return; knobAt = (knobAt + by * 2 + 24) % 24; Pick(on < 0 ? (by > 0 ? 0 : n - 1) : (on + by + n) % n); }
	void SetVol(double v) { vol = clamp(v, 0.0, 1.0); CVar.FindCVar("rsqas_radiovol").SetFloat(vol); SetMusicVolume(vol); }
	int Which(double x, double y, double far) { if ((x - TX) ** 2 + (y - KY) ** 2 < far * far) return 1; return (x - VX) ** 2 + (y - KY) ** 2 < far * far ? 2 : 0; }

	void Feel(int i, Vector3 where, double ang, double pit)
	{
		Vector3 tip = where + (cos(ang) * cos(pit), sin(ang) * cos(pit), -sin(pit)) * 7;
		Vector3 a = Spot3(tip), b = Spot3(where);
		if (abs(b.z) < abs(a.z)) a = b;
		// a knob: 1 the stations', 2 how loud. Once taken it is held until the grip opens or the hand is well away
		int w = held[i];
		if (w) { if (abs(a.z) > 8 || abs(a.x - (w == 1 ? TX : VX)) > 320 || abs(a.y - KY) > 320) w = 0; }
		else if (abs(a.z) < 5) w = Which(a.x, a.y, 125);
		if (w) RSQAS_Grips.Ready(i, true);
		if (w && RSQAS_Grips.Down(i))
		{
			let toy = RSQAS_Toys(EventHandler.Find("RSQAS_Toys"));
			if (toy && toy.hands) toy.hands.Hold(i, "grip", Spot(w == 1 ? TX : VX, KY, 20), true);            // his fingers stay round it
			double kx = a.x - (w == 1 ? TX : VX), ky = KY - a.y;
			double at = kx * kx + ky * ky > 400 ? atan2(kx, ky) : heldAt[i];        // clockwise from the top
			if (!held[i]) { held[i] = w; heldAt[i] = at; if (knob) knob.A_StartSound("rsqas/boardtouch", CHAN_AUTO); return; }
			double d = Actor.DeltaAngle(heldAt[i], at);
			if (w == 2) { heldAt[i] = at; SetVol(vol + d / 270.0); }
			else if (abs(d) >= 32) { heldAt[i] = at; Turn(d > 0 ? 1 : -1); }
			return;
		}
		held[i] = 0;
		int r = abs(a.z) < 3 ? Row(a.x, a.y) : -1;
		if (r < 0 || a.z > 1.4) { freed[i] = true; if (r >= 0) push[r] = max(push[r], 1.0); return; }
		if (!freed[i] || a.z > 0.8) return;
		freed[i] = false; push[r] = -0.4;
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
		Vector3 p = Spot3((e.xy + d * far, e.z - tan(mo.pitch) * far));
		int r = Row(p.x, p.y);
		if (r >= 0) { push[r] = max(push[r], 1.0); if (press) Pick(first + r); return; }
		int w = press ? Which(p.x, p.y, 110) : 0;
		if (w == 1) Turn(1); else if (w == 2) SetVol(vol < 0.05 ? 1.0 : vol - 0.1);
	}

	// how loud our own song was q tics into it, 0..1 (a script cannot hear: tools/arcade/radio_art.py measured the song beforehand)
	int LoudAt(int q) { int n = loud.Length(); return q < 0 || n < 9 ? 0 : clamp(loud.ByteAt((q / 3) % n) - 48, 0, 9); }
	double Volume(int q) { return LoudAt(q) / 9.0; }
	// the halls' light goes with the song (halls.zs): `late` tics behind it, and softened so that nothing flashes. Under 0: not our song
	double Beat(int late) { if (!page || !ours) return -1; int q = level.maptime - songAt - late; return (Volume(q) + Volume(q - 3) * 2 + Volume(q - 6) * 2 + Volume(q - 9)) / 6; }

	// the meter's eleven pictures and the knobs' twenty four, found once: they were looked for by name some 25 times a tic
	transient TextureID meterPic[11], knobPic[24]; transient bool picsHad;
	void Pics()
	{
		if (picsHad) return;
		picsHad = true;
		for (int i = 0; i < 11; i++) meterPic[i] = TexMan.CheckForTexture(String.Format("graphics/rsqas/radio/RQRDM%02d.png", i), TexMan.Type_Any);
		for (int i = 0; i < 24; i++) knobPic[i] = TexMan.CheckForTexture(String.Format("graphics/rsqas/radio/RQRDK%02d.png", i), TexMan.Type_Any);
	}
	static void Wears(Actor a, TextureID x) { if (a && x.IsValid()) a.picnum = x; }
	// the oscilloscope on the dial, one bright line, and the meter below: the numbers radio.fp draws them from (it has the two sums this function had)
	int meterAt;
	void Wave()
	{
		let ink = RSQAS_PosterInk.Get();
		if (!ink) return;
		int t = level.maptime - songAt;
		if (level.maptime % 2) meterAt = t;                 // the meter changes every other tic
		let p = ink.LivePage(0);
		int a = t % 3600, b = meterAt % 3600;               // (every wave in it comes round in 3600 tics)
		p.top.Push(RSQAS_InkPage.Nibs(a >> 8, (a >> 4) & 15, a & 15));
		p.top.Push(RSQAS_InkPage.Nibs(b >> 8, (b >> 4) & 15, b & 15));
		// our own song: as loud as it is, from the middle of the line outward. Another's cannot be known: only a wave
		p.top.Push(RSQAS_InkPage.Nibs(LoudAt(t), LoudAt(t - 3), LoudAt(t - 6)));
		p.top.Push(RSQAS_InkPage.Nibs(LoudAt(t - 9), LoudAt(t - 12), LoudAt(t - 15)));
		p.top.Push(RSQAS_InkPage.Nibs(LoudAt(meterAt), LoudAt(meterAt - 1), LoudAt(meterAt - 2)));
		p.top.Push(RSQAS_InkPage.Nibs(LoudAt(meterAt - 3), LoudAt(meterAt - 4), ours ? 15 : 0));
	}

	override void WorldLoaded(WorldEvent e)
	{
		inRoom = false; onMap = false;
		if (multiplayer) return;
		let c = RSQAS_Continue(EventHandler.Find("RSQAS_Continue"));
		inRoom = level.MapName.Left(5) ~== "RSQAR";
		onMap = !inRoom && c && c.OnRoute();
		if (e.IsSaveGame) return;
		all.Clear(); bar.Clear(); col.Clear(); rowBits.Clear(); page = null; on = -1; held[0] = held[1] = 0;
		vol = clamp(CVar.FindCVar("rsqas_radiovol").GetFloat(), 0.0, 1.0); first = 0; want = ""; mine = false;
		if ((inRoom || onMap) && vol < 1) SetMusicVolume(vol);
		if (inRoom || (onMap && CVar.FindCVar(CARD).GetString() != "")) Begin(); else scan = -1;
	}
	// a room loaded from a save: hung again
	void Again()
	{
		if (!page) return;
		for (int i = 0; i < all.Size(); i++) if (all[i]) all[i].Destroy();
		for (int i = 0; i < rowBits.Size(); i++) if (rowBits[i]) rowBits[i].Destroy();
		all.Clear(); bar.Clear(); col.Clear(); rowBits.Clear();
		if (vol < 1) SetMusicVolume(vol);
		bool o = ours; int at = songAt;
		if (kept != "") CVar.FindCVar(CARD).SetString(kept);     // the save's own station
		Hang();
		ours = o; songAt = at;
	}

	override void WorldTick()
	{
		if (scan >= 0) { Look(); if (scan >= 0) return; if (inRoom) Hang(); }
		if (onMap) { Sing(); return; }
		if (!inRoom) return;
		// "when we load into our map it is always ours at first": also when a music mod starts its own there
		if (!mine && (level.maptime < 175 || level.maptime % 35 == 0) && !(musplaying.name.Left(11) ~== "music/RSQAS")) S_ChangeMusic("*", 0, true);
		if (!page) return;
		let mo = players[consoleplayer].mo;
		if (mo && mo.pos.x > X + 24) { held[0] = held[1] = 0; return; }          // LOUNGE-18 (code read 2026-12-24): he is behind the wall it hangs on. The song plays on
		Pics();
		Wave();
		if (mo && mo.health > 0)
		{
			if (!mo.OverrideAttackPosDir) Eye(mo);
			else { Feel(0, mo.AttackPos, mo.AttackAngle + 90, -mo.AttackPitch); Feel(1, mo.OffhandPos, mo.OffhandAngle + 90, -mo.OffhandPitch); }
		}
		for (int r = 0; r < 6; r++)
		{
			if (plate[r]) plate[r].SetOrigin(Spot((r % 2 ? 882 : 55) - 16, 300 + (r / 2) * RowHigh() - 16, 8 + push[r] * 8), true);
			push[r] *= 0.8;
		}
		needleX += (NeedleAt() - needleX) * 0.18;
		if (needle) needle.SetOrigin(Spot(needleX - 20, 55, 20), true);
		Wears(knob, knobPic[knobAt]);
		Wears(vknob, knobPic[(24 + int(round((vol - 0.5) * 18))) % 24]);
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
