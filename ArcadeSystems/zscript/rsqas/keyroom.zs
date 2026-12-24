// RSQ_ArcadeSystems -- THE KEYBOARD HE POINTS AT (owner 2026-12-24 12:59: "can we have an in game VR keyboard to enter password as part of the TITLEMAP when people select enter
// password"; 13:27: "I said keyboard on password screen to help people type the password with their controller pointers").
//
// A menu of this engine is a flat screen, and a script is given the hands only while a level runs with no menu up (gl_openvr.cpp 2343 and 2497). So with a headset the title's PASSWORD row
// leads here: the break room's own map, but he stands in a small black cell of it (mkroom.py, KEYROOM) and nothing else of the room is laid out. The keyboard hangs before him; each controller has
// a beam and a dot; the trigger or the grip presses the key the dot is on. The password first, then his three letters; then the game's own skill question,
// and the route begins as ARCADE ROUTE does, with that password on its way (handler.zs Enter). Back from that question and the keyboard hangs there again. Without a headset the title's own page stays as it is: a mouse and a keyboard.
class RSQAS_KeyRoom : EventHandler
{
	const KX = -2272.0; const KY = -480.0;                          // where he stands (mkroom.py KEYROOM)
	const AWAY = 46.0; const FOOT = 20.0;                           // the keyboard: how far before him, its lowest row's foot
	const WIDE = 76.0; const TALLK = 6.6;                           // all the keys together; one key's height
	const FLAG = "rsqas_typing";
	bool on, name1; int t, no, other, gone; String keys, typed, mine; int cols, most;
	RSQAS_ToyHands hands; RSQAS_Page pg;
	Array<Actor> face, mark, line, stay; Array<double> kl, kt, kw; Array<String> say; Array<int> flash;
	Actor beam[2], spot[2]; int over[2];

	static ui bool Headset() { let c = CVar.FindCVar("vr_mode"); return c && c.GetInt() >= 10; }              // (hw_vrmodes.h: 10 the PC's, 15 the Quest's)
	static bool Asked() { let c = CVar.FindCVar(FLAG); return c && c.GetInt() == 1; }

	override void WorldLoaded(WorldEvent e)
	{
		on = false;
		if (!RSQAS_Handler.IsRoom(level.MapName) || !Asked() || e.IsSaveGame || multiplayer) return;
		CVar.FindCVar(FLAG).SetInt(0);
		on = true; t = no = other = gone = 0; name1 = false; typed = "";
	}
	void Clear1(Array<Actor> a) { for (int i = 0; i < a.Size(); i++) if (a[i]) a[i].Destroy(); a.Clear(); }
	void Key(String s, double l, double top, double w, double h, double sc)
	{
		let g = pg.Flat("textures/rsqas/RQAC09.png", l, top, 0, w, h); if (g) stay.Push(g);
		let f = pg.Flat("textures/rsqas/RQAC10.png", l + 0.25, top - 0.25, 0.12, w - 0.5, h - 0.5); face.Push(f);
		pg.Text(s, "W", sc, l + (w - s.Length() * 16 * sc) * 0.5, top - (h - 14 * sc) * 0.5, 0.5, stay);
		kl.Push(l); kt.Push(top); kw.Push(w); say.Push(s); flash.Push(0);
	}
	void Board()
	{
		Clear1(face); Clear1(stay); Clear1(line);
		kl.Clear(); kt.Clear(); kw.Clear(); say.Clear(); flash.Clear();
		if (name1) { keys = "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789"; cols = 9; most = 3; typed = RSQAS_Pass.Signed(); }
		else { keys = RSQAS_Pass.ALPHABET; cols = 8; most = RSQAS_Pass.LETTERS; typed = ""; }
		pg = new("RSQAS_Page");
		pg.mid = (KX, KY + AWAY, FOOT); pg.right = (1, 0); pg.near = (0, -1); pg.facing = 270; pg.size = 1; pg.eye = 0; pg.stretch = level.pixelstretch;
		double w = WIDE / cols; int n = keys.Length();
		for (int k = 0; k < n; k++) Key(keys.Mid(k, 1), -WIDE * 0.5 + (k % cols) * w + 0.3, TALLK * 5 - (k / cols) * TALLK, w - 0.6, TALLK - 0.6, 0.27);
		Key("DEL", -WIDE * 0.5 + 0.3, TALLK, 18, TALLK - 0.6, 0.24); Key("QUIT", -8, TALLK, 16, TALLK - 0.6, 0.24); Key("OK", WIDE * 0.5 - 18.3, TALLK, 18, TALLK - 0.6, 0.24);
		pg.Text(name1 ? "NAME" : "PASSWORD", "A", 0.3, name1 ? -9.6 : -19.2, 53.5, 0.3, stay);
		let cv = CVar.FindCVar("rsqas_mypass"); mine = cv ? cv.GetString() : "";
		if (!name1 && mine.Length() == RSQAS_Pass.LETTERS) Key("SCREENSHOT", -17, -1.6, 34, 5, 0.18);
		Typed1();
	}
	double Col(int i) { return name1 ? (i - 1.5) * 7.0 : -WIDE * 0.5 + 1.6 + i * 3.9 + (i / 6) * 1.6; }
	void Typed1()                                                   // what is written so far, and a line under every place
	{
		Clear1(line);
		double sc = name1 ? 0.40 : 0.225, w = name1 ? 5.4 : 3.3, z = name1 ? 45.5 : 43.0;
		for (int i = 0; i < most; i++)
		{
			let g = pg.Flat(i == int(typed.Length()) ? "textures/rsqas/RQAC02.png" : "textures/rsqas/RQAC09.png", Col(i), z - 16 * sc - 0.4, 0.2, w, 0.4); if (g) line.Push(g);
			if (i < int(typed.Length())) pg.Text(typed.Mid(i, 1), no > 0 ? "R" : "Y", sc, Col(i) + (w - 16 * sc) * 0.5, z, 0.3, line);
		}
		if (other > 0) pg.Text("SAME MAPSET", "R", 0.18, -11 * 8 * 0.18, 37.4, 0.4, line);
	}
	void Snd(String s, double v = 1.0) { let mo = players[consoleplayer].mo; if (mo) mo.A_StartSound(s, CHAN_AUTO, CHANF_LOCAL, v); }
	void Pull(int k)
	{
		int n = keys.Length();
		flash[k] = 5;
		if (say[k] == "SCREENSHOT") { Snd("rsqas/pass_select"); EventHandler.SendInterfaceEvent(consoleplayer, "rsqas_passpage"); return; }
		if (k == n + 1) { Snd("rsqas/pass_select"); gone = 1; return; }                 // QUIT: back to the title
		if (k == n + 2) { Done(); return; }
		if (k == n) { if (typed.Length()) typed = typed.Left(typed.Length() - 1); }
		else if (int(typed.Length()) < most) typed = typed .. keys.Mid(k, 1);
		else { Snd("rsqas/pass_move2"); return; }
		no = other = 0; Snd("rsqas/pass_move2"); Typed1();
	}
	void Done()
	{
		if (int(typed.Length()) == most && name1)
		{
			let cv = CVar.FindCVar("rsqas_name"); if (cv) cv.SetString(typed);
			Snd("rsqas/pass_select"); gone = 2; return;
		}
		if (int(typed.Length()) == most)
		{
			let p = RSQAS_Pass.Open(typed); let cv = CVar.FindCVar("rsqas_pass");
			if (p.good && p.sameMaps && cv) { cv.SetString(typed); Snd("rsqas/pass_select"); name1 = true; Board(); return; }
			if (p.good) other = 175;
			if (p.good) Console.Printf("RSQAS password: made with other maps than are loaded here"); else Console.Printf("RSQAS password: a letter is wrong");
		}
		no = 60; Snd("rsqas/pass_move2"); Typed1();
	}
	// a beam from a to b: a thin strip, its broad side to his eye
	void Ray1(int i, Vector3 a, Vector3 b, Vector3 eye)
	{
		if (!beam[i]) { beam[i] = Actor.Spawn("RSQAS_TiltLine", a, NO_REPLACE); if (beam[i]) { beam[i].frame = 5; beam[i].alpha = 0.7; } }
		if (!beam[i]) return;
		double st = level.pixelstretch;
		Vector3 u = b - a, v = eye - a; u.z *= st; v.z *= st;
		double len = u.Length(); if (len < 1) return;
		u /= len;
		Vector3 up = v cross u; double l = up.Length(); if (l < 0.01) return;
		up /= l;
		Vector3 y = up cross u;
		double pm = asin(clamp(u.z, -1.0, 1.0)), an = atan2(u.y, u.x), w = 0.35;
		Vector3 y0 = (-sin(an), cos(an), 0), z0 = (-sin(pm) * cos(an), -sin(pm) * sin(an), cos(pm));
		a -= (up.x, up.y, up.z / st) * w * 0.5;
		beam[i].SetOrigin(a, true); beam[i].angle = an; beam[i].pitch = -pm; beam[i].roll = atan2(y dot z0, y dot y0); beam[i].scale = (len / 64.0, w / 64.0);
	}
	int Under(double x, double z)
	{
		for (int k = 0; k < kl.Size(); k++) if (x >= kl[k] - 0.3 && x < kl[k] + kw[k] + 0.3 && z <= kt[k] + 0.3 && z > kt[k] - (k < int(keys.Length()) + 3 ? TALLK - 0.3 : 5.0)) return k;
		return -1;
	}
	override void InterfaceProcess(ConsoleEvent e)
	{
		if (e.IsManual || !(e.Name ~== "rsqas_askskill")) return;
		int ep = RSQAS_NameMenu.Route();
		if (ep >= 0) Menu.SetMenu('Skillmenu', ep);
	}
	override void WorldTick()
	{
		if (!on) return;
		let mo = players[consoleplayer].mo;
		if (!mo) return;
		t++;
		if (gone < 0) { if (gone < -1 && ++gone == -1) { gone = 0; Board(); } return; }      // (the world stands while the skill question is up: it runs on only when he has gone back from it)
		if (t == 1)
		{
			RSQAS_Handler.TurnHim(mo, (KX, KY, 0), 90);
			hands = new("RSQAS_ToyHands"); over[0] = over[1] = -1; Board(); return;
		}
		if (gone)
		{
			let pw = CVar.FindCVar("rsqas_pass");
			if (gone == 1) { if (pw) pw.SetString(""); level.ExitLevel(0, false); }                 // MAPINFO: next = EndTitle
			else { CVar.SaveConfig(); EventHandler.SendInterfaceEvent(consoleplayer, "rsqas_askskill"); gone = -14; return; }
			gone = -1; return;
		}
		if (no > 0 && --no == 0) Typed1();
		if (other > 0 && --other == 0) Typed1();
		hands.Read(mo);
		bool lit[64]; for (int k = 0; k < 64; k++) lit[k] = false;
		Vector3 eye = (mo.pos.xy, mo.player.viewz);
		for (int i = 0; i < 2; i++)
		{
			int k = -1; bool hits = false;
			if (hands.good[i])
			{
				hands.Want(i);                                          // the trigger is the keyboard's: no shot
				Vector3 a = hands.palm[i], d = hands.way[i]; d.z /= level.pixelstretch;
				double far = d.y > 0.05 ? (KY + AWAY - 0.8 - a.y) / d.y : -1;
				Vector3 p = a + d * (far > 0 && far < 220 ? far : 60.0);
				hits = far > 0 && far < 220;
				if (hits) k = Under(p.x - KX, p.z - FOOT);
				if (hands.vr) Ray1(i, a, p, eye);
				if (!spot[i]) { spot[i] = Actor.Spawn("RSQAS_ToyPic", p, NO_REPLACE); if (spot[i]) { spot[i].picnum = TexMan.CheckForTexture("textures/rsqas/RQAC00.png", TexMan.Type_Any); spot[i].scale = (0.012, 0.04); } }
				if (spot[i]) spot[i].SetOrigin((p.x, p.y, p.z - 0.3), true);
			}
			if (beam[i]) beam[i].bInvisible = !hands.good[i] || !hands.vr;
			if (spot[i]) spot[i].bInvisible = !hits;
			if (k >= 0 && k < 64) lit[k] = true;
			if (k >= 0 && k != over[i]) Snd("rsqas/pass_move1");
			over[i] = k;
			if (k >= 0 && hands.press[i]) { Pull(k); if (gone || !face.Size()) return; if (k >= face.Size()) return; }
		}
		for (int k = 0; k < face.Size() && k < 64; k++)
		{
			if (flash[k] > 0) flash[k]--;
			if (face[k]) face[k].bInvisible = lit[k] || flash[k] > 0;             // (its violet shows)
		}
	}
}
