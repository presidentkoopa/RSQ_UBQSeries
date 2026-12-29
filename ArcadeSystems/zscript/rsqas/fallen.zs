// RSQ_ArcadeSystems -- THE THIRD HALL (owner 2026-12-22 12:56, of the neon hall: "i like how you made this ... you can't just settle on a
// theme. that was the whole point of this lane"). The neon hall is the theme. Ahead of him two of them, green and red, and nobody
// in them (09:25 on 12-23). Behind the stand a third, built just the same in the room's violet, and in it lies everyone he
// killed on the map he has just left, in the picture and the color each died in: a few by its mouth, or a hall full, away into the
// dark. No numbers and no words (owner 11:51). He can walk in among them.
//
// The hall is the map's (tools/arcade/mkroom.py, sector tag 9), its light halls.zs's. stats.zs calls Take() as the map is left; it goes
// to rsqas_fallen, a nosave cvar beside the card. It took the place of the stat wall (statwall.zs, out: its last version is in 5e92c08c6).
class RSQAS_Dead : Actor
{
	Default { +NOBLOCKMAP +NOGRAVITY +NOINTERACTION +DONTSPLASH Radius 1; Height 1; }
	States { Spawn: TNT1 A -1; Stop; }
}

class RSQAS_Fallen : EventHandler
{
	const CARD = "rsqas_fallen";
	const TAG = 9;
	const REACH = 640.0;         // how much of the hall they can fill
	const MOST = 96;            // bodies drawn, whatever the count (it was 180; 68 fill the hall end to end. Owner 2026-12-26, of the count of the room: "Build it")
	const STEP = 9.5;           // the hall's length one body takes
	Array<Actor> all;
	String told;                // a savegame carries it
	bool up;

	// as a map is left: every body, "picture:how wide:how high:flipped:alpha:how many"
	static play void Take()
	{
		let cv = CVar.FindCVar(CARD);
		if (!cv) return;
		Array<String> n; Array<int> k; int total = 0;
		let it = ThinkerIterator.Create("Actor");
		Actor a;
		while (a = Actor(it.Next()))
		{
			if (!a.bIsMonster || a.bFriendly || a.health > 0 || !a.CurState || a.bInvisible || a.alpha < 0.1) continue;
			TextureID x; bool flip;
			if (a.picnum.IsValid()) x = a.picnum;
			else [x, flip] = RSQAS_Pic.Of(a.CurState, 0);
			if (!x.IsValid()) continue;
			int w, h; [w, h] = TexMan.GetSize(x);
			String nm = TexMan.GetName(x);
			if (w < 3 || h < 3 || nm.IndexOf(",") >= 0 || nm.IndexOf(":") >= 0) continue;
			String s = String.Format("%s:%.2f:%.2f:%d:%.2f", nm, a.scale.x, a.scale.y, flip != a.bXFlip, a.alpha);
			int i = n.Find(s);
			if (i == n.Size()) { n.Push(s); k.Push(0); }
			k[i] = k[i] + 1; total++;
		}
		String o = "";
		for (int i = 0; i < n.Size(); i++) o = o .. (i ? "," : "") .. n[i] .. ":" .. k[i];
		cv.SetString(o);
		Console.Printf("RSQAS fallen: %s, %d bodies, %d looks", level.MapName, total, n.Size());
	}

	// THE RAINBOW HALL (owner 2026-12-23 06:51: "with corpses leading INTO it"; 06:56: "i dont want a pile of corpses in my room just in the hallway leading in and
	// the secret one leading out"): when its wall is down the same dead lie in it too (secret.zs)
	const OUTTAG = 10;
	Array<Actor> out2;
	void Lead() { if (told != "") LayIn(OUTTAG, out2, 44); }
	void Lay()
	{
		LayIn(TAG, all, 22);
		if (all.Size()) up = true;
		let h = RSQAS_Handler(EventHandler.Find("RSQAS_Handler"));
		if (h && h.run && h.run.open) Lead();
	}
	private void LayIn(int tag, out Array<Actor> lie, double first)
	{
		for (int i = 0; i < lie.Size(); i++) if (lie[i]) lie[i].Destroy();
		lie.Clear();
		let si = level.CreateSectorTagIterator(tag);
		int n = si.Next();
		if (n < 0) return;
		double way = level.sectors[n].centerspot.y > 0 ? 1 : -1, mouth = 256 * way;
		Array<String> b, who;
		told.Split(b, ",");
		int total = 0;
		for (int i = 0; i < b.Size(); i++) { Array<String> g; b[i].Split(g, ":"); if (g.Size() == 6) total += g[5].ToInt(10); }
		if (total < 1) return;
		double keep = min(1.0, double(MOST) / total);
		for (int i = 0; i < b.Size(); i++)
		{
			Array<String> g; b[i].Split(g, ":");
			if (g.Size() != 6) continue;
			for (int k = max(1, int(g[5].ToInt(10) * keep + 0.5)); k > 0; k--) who.Push(b[i]);
		}
		for (int i = who.Size() - 1; i > 0; i--) { int j = Random[rsqasfallen](0, i); String s = who[i]; who[i] = who[j]; who[j] = s; }
		double each = min(STEP, REACH / who.Size());
		int side = 1;
		for (int i = 0; i < who.Size(); i++)
		{
			Array<String> g; who[i].Split(g, ":");
			let x = TexMan.CheckForTexture(g[0], TexMan.Type_Any);
			if (!x.IsValid()) continue;
			int w, h; [w, h] = TexMan.GetSize(x);
			double room = max(4.0, 60 - w * g[1].ToDouble() * 0.4);     // nobody lies over the walk's edge
			side = -side;
			double px = side * frandom[rsqasfallen](0.08, 1.0) * room, py = first + (i + frandom[rsqasfallen](0, 0.9)) * each;
			let m = Actor.Spawn("RSQAS_Dead", (px, mouth + way * py, 0), NO_REPLACE);
			if (!m) continue;
			m.SetZ(0);                                  // on the grate (its solid is not the hall's floor, that is far under it)
			m.picnum = x; m.scale = (g[1].ToDouble(), g[2].ToDouble()); m.bXFlip = (g[3].ToInt(10) != 0) != (Random[rsqasfallen](0, 1) == 1);
			double al = g[4].ToDouble();
			if (al < 0.99) m.A_SetRenderStyle(al, STYLE_Translucent);
			lie.Push(m);
			RSQAS_Hologram.Rest(m);                      // it lies still for good: no tic of its own
		}
		Console.Printf("RSQAS hall %d: %d lie in it", tag, lie.Size());
	}
	void Again() { up = false; Lay(); }

	override void WorldLoaded(WorldEvent e) { if (!e.IsSaveGame) { up = false; all.Clear(); out2.Clear(); } }
	override void WorldTick()
	{
		if (level.maptime != 2 || multiplayer) return;
		let h = RSQAS_Handler(EventHandler.Find("RSQAS_Handler"));
		if (!h || !h.inRoom || h.leaving || !h.run || !h.run.valid || h.run.state != RSQAS_Run.CHOOSING && h.run.state != RSQAS_Run.NEXT || h.run.Beaten() == 0) return;
		let cv = CVar.FindCVar(CARD);
		if (!cv) return;
		told = cv.GetString();
		if (told == "") return;
		Lay();
		let mo = players[consoleplayer].mo;             // he comes in facing it
		if (up && mo && !h.run.woke) RSQAS_Handler.TurnHim(mo, mo.pos, 270);
	}
}
