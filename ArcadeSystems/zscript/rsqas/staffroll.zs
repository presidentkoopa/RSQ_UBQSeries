// RSQ_ArcadeSystems -- THE STAFF ROLL (owner 2026-12-22, 09:10 and 09:11, of the picture he was shown: "get rid of the sloppy jargon at
// the bottom AND THE GAMES THAT RAISED US"; "the staff roll hasn't started yet we can get an agent on it ... a chance to have fun
// with a cool art project, and i like that visual style there").
//
// It plays by itself after a finished route's ranking (tally.zs), in the room, where the tally stood: a black screen comes down over
// the pit, STAFF ROLL is written over it, and the credits rise out of the pit's floor, two to a row, each a band in one of the
// monster tiers' colors.
//   HOW A NAME ARRIVES   its monster marches in. On the left it comes in from the left and the name is typed beside it; on the right it
//                        comes in from the right and hauls the name in behind it. At its place it turns to face us and goes on walking.
//   HOW IT LEAVES        near the top the monster is shot: it bleeds, falls the way it falls in the game, and rides out on its line.
//   THE END              the dead lie on three shelves. The white Arch-vile (Claude's own monster) walks to the middle, raises his arms,
//                        and they get up again from the middle outward, walk a while all together, and march off. Then the title.
// Any button ends it at once (RSQAS_Tally.InputProcess); the sticks, a thumb resting on a pad and the console key do not.
//
// THE LIST IS STAFFROLL.txt, at the top of the pack, and only there. Pictures: graphics/rsqas/roll (tools/arcade/staffroll.py).
// Nothing here blinks and nothing moves the camera. Whatever music plays goes on. What it says is names and what they did.
class RSQAS_RollPiece : RSQAS_CardGlyph {}
class RSQAS_RollVeil : RSQAS_CardGlyph { Default { RenderStyle "Translucent"; } }

// one kind of monster, from STAFFROLL.txt
class RSQAS_RollKind
{
	String kind, sprite, walk, hurt, die, cry;
	bool air;
}

// one credit
class RSQAS_RollCredit
{
	String what, color;
	Array<String> who;
	RSQAS_RollKind mon;
	bool whole;                 // a row to itself, the page's whole width
	int row, side;              // where it stands: -1 left, 1 right, 0 alone
}

// A MONSTER ON THE SCREEN: where it stands on the page, which picture it shows
class RSQAS_RollMonster play
{
	Actor mo;
	String dir, face;           // its pictures' folder; the last picture shown
	RSQAS_RollKind kind;
	double size, sx;            // its scale; sx is the same, square to the letters
	double x, lift;
	bool flip;
	int seed;

	static RSQAS_RollMonster Make(RSQAS_RollKind k, String color, int seed)
	{
		let m = new("RSQAS_RollMonster");
		m.kind = k; m.seed = seed;
		m.dir = String.Format("graphics/rsqas/roll/%s_%s/", k.sprite.MakeLower(), color.MakeLower());
		m.mo = Actor.Spawn("RSQAS_RollPiece", (0, RSQAS_Roll.PY - 6, -60), NO_REPLACE);
		if (m.mo) { m.mo.angle = 270; m.mo.bInvisible = true; }
		m.Show("f", 0, k.walk);
		int w, h; [w, h] = TexMan.GetSize(m.mo.picnum);
		m.size = min(20.5 / max(1, h), 27.0 / max(1, w));
		m.lift = k.air ? 2.5 : 0;
		return m;
	}
	// picture `n` of `frames`, of the pictures called `set` (tools/arcade/staffroll.py)
	void Show(String set, int n, String frames)
	{
		if (!mo) return;
		String f = set .. frames.Mid(n % int(frames.Length()), 1).MakeLower();
		if (f == face) return;
		face = f;
		TextureID t = TexMan.CheckForTexture(dir .. f .. ".png", TexMan.Type_Any);
		if (t.IsValid()) mo.picnum = t;
	}
	void Walk(int t) { Show("f", t / 4, kind.walk); }
	void March(int t, bool toRight) { flip = toRight; Show("s", t / 3, kind.walk); }
	void Turn(bool toRight) { flip = toRight; Show("t", 0, kind.walk); }
	double Bob(int t) { return kind.air ? 1.2 * sin((t + seed * 37) * 6) : 0; }
	int DieTics() { return kind.die.Length() * 4; }

	void Put(double z, double near = 6)
	{
		if (!mo) return;
		mo.bXFlip = flip;
		mo.scale = (size, size);
		mo.SetOrigin((x, RSQAS_Roll.PY - near, z + lift), !mo.bInvisible);
		mo.bInvisible = false;
	}
	void Cry() { if (mo && kind.cry != "") mo.A_StartSound(kind.cry, CHAN_BODY, CHANF_DEFAULT, RSQAS_Roll.CRY); }
}

// ONE BAND: its color, its words, its monster
class RSQAS_RollBand play
{
	Array<Actor> pc;            // the band and its letters...
	Array<double> px, pz;       // ...and where each is: right of the page's middle, and over the band's line
	Array<int> at;              // the band's age at which it is shown
	int pull;                   // from this piece on, they come in behind the monster (-1: none do)
	RSQAS_RollMonster mon;
	Actor blood;
	double left, home, wide, start, chest;
	int row, age, dead, seed;
	bool right;

	Actor Piece(String tex, double x, double z, double sx, double sz, double near, int when)
	{
		TextureID t = TexMan.CheckForTexture(tex, TexMan.Type_Any);
		if (!t.IsValid()) return null;
		let g = Actor.Spawn("RSQAS_RollPiece", (x, RSQAS_Roll.PY - near, -80), NO_REPLACE);
		if (!g) return null;
		g.angle = 270; g.picnum = t; g.scale = (sx, sz); g.bInvisible = true;
		pc.Push(g); px.Push(x); pz.Push(z); at.Push(when);
		return g;
	}

	// a line of letters, `adv` wide each, its top at z; one letter every `every` tics from `when`
	void Line(String s, String color, double x, double z, double adv, double when, double every)
	{
		s = s.MakeUpper();
		double k = adv / 16.0;
		for (int i = 0; i < int(s.Length()); i++)
		{
			int ch = s.ByteAt(i);
			if (ch <= 32) continue;
			String t = String.Format("graphics/rsqas/roll/word_%s/%03d.png", color == "" ? "plain" : color.MakeLower(), ch);
			if (!TexMan.CheckForTexture(t, TexMan.Type_Any).IsValid()) t = String.Format("graphics/rsqas/RQCW%03d.png", ch);
			Piece(t, x + i * adv, z, k, k / RSQAS_Roll.TALL, 1.5, int(when + i * every));
		}
	}

	// the names in at most `most` lines, broken between names, as narrow as they go. Answers the longest line's length.
	static clearscope int Wrap(Array<String> who, int most, out Array<String> lines)
	{
		int w = 0;
		for (int i = 0; i < who.Size(); i++) w = max(w, int(who[i].Length()));
		for (; w < 200; w++)
		{
			lines.Clear();
			String cur = "";
			for (int i = 0; i < who.Size(); i++)
			{
				if (cur != "" && int(cur.Length()) + 2 + int(who[i].Length()) > w) { lines.Push(cur); cur = ""; }
				cur = cur .. (cur == "" ? "" : "  ") .. who[i];
			}
			lines.Push(cur);
			if (lines.Size() <= most) break;
		}
		int n = 0;
		for (int i = 0; i < lines.Size(); i++) n = max(n, int(lines[i].Length()));
		return n;
	}

	static RSQAS_RollBand Make(RSQAS_RollCredit c, int n, int row, int side)       // side -1 left, 1 right, 0 alone in the middle
	{
		let b = new("RSQAS_RollBand");
		b.row = row; b.seed = n; b.right = side > 0; b.pull = -1;
		b.wide = c.whole ? RSQAS_Roll.HALF * 2 : RSQAS_Roll.BAND_W;
		b.left = side < 0 ? -RSQAS_Roll.HALF : side > 0 ? RSQAS_Roll.HALF - b.wide : -b.wide * 0.5;
		b.Piece(String.Format("graphics/rsqas/roll/band_%s.png", c.color.MakeLower()), b.left, RSQAS_Roll.BAND_H, b.wide / 4.0, RSQAS_Roll.BAND_H / 89.0, 0, 0);
		b.home = b.left + 14;
		double x = b.left + 30, room = b.wide - 33;
		int come = b.right ? RSQAS_Roll.HAUL : RSQAS_Roll.STEPIN;
		b.Line(c.what, c.color, x, RSQAS_Roll.BAND_H - 2.6, min(4.5, room / c.what.Length()), come, 1);
		Array<String> best;
		double adv = 0;
		for (int l = 1; l <= 3; l++)
		{
			Array<String> t;
			int most = Wrap(c.who, l, t);
			double a = min(l == 1 ? 8.4 : l == 2 ? 5.8 : 4.6, room / most);
			if (a > adv + 0.01) { adv = a; best.Copy(t); }
		}
		double tall = adv / RSQAS_Roll.TALL, gap = best.Size() > 2 ? 0.7 : 1.2;
		double z = 8.6 + (tall * best.Size() + gap * (best.Size() - 1)) * 0.5;
		if (b.right) b.pull = b.pc.Size();
		for (int i = 0; i < best.Size(); i++) b.Line(best[i], "", x, z - i * (tall + gap), adv, b.right ? 0 : come + 8 + i * 10, 1);
		b.mon = RSQAS_RollMonster.Make(c.mon, c.color, n);
		b.start = b.right ? RSQAS_Roll.HALF + 16 : -RSQAS_Roll.HALF - 16;
		if (side == 0) b.start = -RSQAS_Roll.HALF - 16;
		b.mon.x = b.start;
		return b;
	}

	// a tic, the band's line standing at z
	void Step(double z, int t)
	{
		if (z > RSQAS_Roll.BOT + 1) age++;          // (it starts when its line is clear of the floor)
		double dx = 0;
		if (mon)
		{
			if (mon.x != home)
			{
				if (age > 0)
				{
					double go = home - mon.x;
					bool on = abs(go) <= RSQAS_Roll.MARCH;
					mon.x = on ? home : mon.x + (go > 0 ? RSQAS_Roll.MARCH : -RSQAS_Roll.MARCH);
					mon.March(t, go > 0);
					if (on) turned = t;
				}
			}
			else if (dead == 0)
			{
				if (t - turned < 7) mon.Turn(start < home);
				else { mon.flip = false; mon.Walk(t + seed * 3); }
				if (z > RSQAS_Roll.SHOT + (seed * 7) % 12) { dead = t; Shoot(); }
			}
			else
			{
				int d = t - dead - 6;
				if (d >= 0) mon.Show("d", min(d / 4, int(mon.kind.die.Length()) - 1), mon.kind.die);
				if (d >= 0) mon.lift = max(0, mon.lift - 0.35);
				if (d == 0) mon.Cry();
			}
			dx = mon.x - home;
			if (age > 0) mon.Put(z + (dead ? 0 : mon.Bob(t)));
		}
		for (int i = 0; i < pc.Size(); i++)
		{
			let g = pc[i];
			if (!g) continue;
			double x = px[i] + (pull >= 0 && i >= pull ? dx : 0);
			bool hid = age < at[i] || (i > 0 && x > RSQAS_Roll.HALF - 6);         // (a letter not yet over its band is not seen)
			g.SetOrigin((x, g.pos.y, z + pz[i]), !g.bInvisible && !hid);
			g.bInvisible = hid;
		}
		if (blood)
		{
			int d = t - dead;
			if (d >= 12) { blood.Destroy(); blood = null; return; }
			blood.picnum = TexMan.CheckForTexture(d < 4 ? "BLUDC0" : d < 8 ? "BLUDB0" : "BLUDA0", TexMan.Type_Any);
			blood.SetOrigin((mon.x + 1, RSQAS_Roll.PY - 8, z + mon.lift + chest - d * 0.4), d > 0);
		}
	}
	int turned;

	void Shoot()
	{
		mon.flip = false;
		mon.Show("d", 0, mon.kind.hurt);
		chest = 13;
		blood = Actor.Spawn("RSQAS_RollPiece", (mon.x, RSQAS_Roll.PY - 8, -80), NO_REPLACE);
		if (blood) { blood.angle = 270; blood.scale = (0.55, 0.55); }
	}

	void Wipe()
	{
		for (int i = 0; i < pc.Size(); i++) if (pc[i]) pc[i].Destroy();
		pc.Clear();
		if (blood) blood.Destroy();
		if (mon && mon.mo) mon.mo.Destroy();
	}
}

class RSQAS_Roll play
{
	const PY = 74.0;            // the page stands here, over the room's pit (tools/arcade/mkroom.py PIT), facing the stand
	const HALF = 132.0;         // half its width
	const BOT = -40.0;          // the pit's floor: everything comes up out of it
	const TOP = 133.0;          // and goes behind the title here
	const TALL = 1.2;           // the engine draws heights this much taller than widths: letters are made shorter by it
	const PITCH = 26.0;         // from one row to the next
	const BAND_H = 23.0;
	const BAND_W = 129.0;
	const SPEED = 0.33;         // map units a tic: a row every 2.3 seconds
	const MARCH = 2.0;          // a monster's walk, map units a tic
	const HAUL = 40;            // tics before the words of a band on the right are typed: its monster is on the way
	const STEPIN = 12;           // on the left
	const SHOT = 80.0;          // a band this high up loses its monster (each a little later than the last)
	const CRY = 0.35;           // how loud it says so
	const SONG = "music/RSQASMNU.ogg";      // the menu's song (owner 2026-12-22 09:25: on the menu, "including the staff roll")
	const DARK = 30;            // tics the screen takes to go black
	const FADE = 14;            // strips the bands fade out behind, 1.5 high each
	const SHELF = 41.0;         // the finale's shelves: this far apart, SLOTS monsters on each
	const SLOTS = 9;
	const SLOT_W = 29.3;

	Array<RSQAS_RollCredit> cred;
	Array<RSQAS_RollKind> kinds;
	Array<RSQAS_RollBand> bands;
	Array<Actor> still;         // the black, the title
	Array<Actor> title;
	Array<Actor> tiles;         // the shelves
	Array<double> tileX; Array<int> tileRow;
	Array<RSQAS_RollMonster> cast; Array<int> castRow, castSlot;
	RSQAS_RollMonster vile;
	Actor back;
	int t, nextRow, rows, stopped, vileHome;
	double scroll, last;
	bool over;

	static RSQAS_Roll Begin()
	{
		let r = new("RSQAS_Roll");
		if (!r.Read()) return null;
		r.rows = r.cred[r.cred.Size() - 1].row + 1;
		r.last = r.rows * PITCH + 71 + 2 * SHELF;       // how far everything has come up when the lowest shelf is in its place
		r.back = r.Sheet("RSQAS_RollVeil", "textures/rsqas/RQAC10.png", -444, 224, 888, 270, -14);
		if (r.back) r.back.alpha = 0;
		S_ChangeMusic(SONG, 0, true);                   // (the title asks for the same song, which then goes on without starting over)
		Console.Printf("RSQAS staff roll: %d credits, %d rows", r.cred.Size(), r.rows);
		return r;
	}

	// ---- THE LIST
	static clearscope String Trim(String s)
	{
		int a = 0, b = s.Length();
		while (a < b && s.ByteAt(a) <= 32) a++;
		while (b > a && s.ByteAt(b - 1) <= 32) b--;
		return s.Mid(a, b - a);
	}

	bool Read() { return ReadList(cred, kinds); }
	static clearscope bool ReadList(Array<RSQAS_RollCredit> cred, Array<RSQAS_RollKind> kinds)
	{
		int lump = Wads.CheckNumForFullName("STAFFROLL.txt");
		if (lump < 0) { Console.Printf("RSQAS staff roll: no STAFFROLL.txt"); return false; }
		String all = Wads.ReadLump(lump);
		all.Replace("\r", "");
		Array<String> rowsIn; all.Split(rowsIn, "\n");
		for (int pass = 0; pass < 2; pass++)            // the monsters stand at the file's foot: they are read first
			for (int i = 0; i < rowsIn.Size(); i++)
			{
				if (rowsIn[i].Left(2) == "//") continue;
				Array<String> f; rowsIn[i].Split(f, "|");
				if (f.Size() < 4) continue;
				for (int k = 0; k < f.Size(); k++) f[k] = Trim(f[k]);
				bool isMon = f[0] == "monster";
				if (pass == 0 && isMon && f.Size() >= 8)
				{
					let m = new("RSQAS_RollKind");
					m.kind = f[1]; m.sprite = f[2]; m.walk = f[3]; m.hurt = f[4]; m.die = f[5]; m.air = f[6] == "air"; m.cry = f[7];
					kinds.Push(m);
				}
				else if (pass == 1 && !isMon)
				{
					let c = new("RSQAS_RollCredit");
					c.what = f[0]; c.color = f[3];
					if (c.what.Left(1) == "=") { c.whole = true; c.what = Trim(c.what.Mid(1)); }
					Array<String> w; f[1].Split(w, ",");
					for (int k = 0; k < w.Size(); k++) c.who.Push(Trim(w[k]));
					for (int k = 0; k < kinds.Size(); k++) if (kinds[k].kind == f[2]) c.mon = kinds[k];
					if (!c.mon) { Console.Printf("RSQAS staff roll: no monster called %s", f[2]); c.mon = kinds[0]; }
					cred.Push(c);
				}
			}
		// two to a row; one that has a row to itself leaves the one before it alone too, if that had no other beside it
		int at = 0; bool half = false;
		for (int i = 0; i < cred.Size(); i++)
		{
			let c = cred[i];
			if (c.whole) { if (half) at++; half = false; c.side = 0; c.row = at++; continue; }
			c.row = at;
			if (half) { c.side = 1; at++; half = false; }
			else if (i + 1 < cred.Size() && !cred[i + 1].whole) { c.side = -1; half = true; }
			else { c.side = 0; at++; }
		}
		return cred.Size() > 0;
	}

	// ---- WHAT STANDS STILL
	Actor Sheet(class<Actor> cls, String tex, double x, double z, double w, double h, double near)
	{
		TextureID id = TexMan.CheckForTexture(tex, TexMan.Type_Any);
		let g = Actor.Spawn(cls, (x, PY - near, z), NO_REPLACE);
		if (!g) return null;
		int tw, th; [tw, th] = TexMan.GetSize(id);
		g.angle = 270; g.picnum = id; g.scale = (w / max(1, tw), h / max(1, th));
		still.Push(g);
		return g;
	}

	// THE TITLE'S LETTERS GO ROUND, one after another, as the training hall's do (RSQ Controls, show.zs RSQCT_Letter; the row Arcade Letters: 1 is the light alone). The picture for letter i at tic t
	static clearscope String TitlePic(int i, int t)
	{
		let c = CVar.FindCVar("rsqct_letters");
		int u = (t + 520 - i * 4) % 130;
		if (u <= 0 || u >= 24 || (c && c.GetInt() == 1)) return String.Format("graphics/rsqas/roll/title_%02d.png", i);
		return String.Format("graphics/rsqas/roll/title_%02d_%02d.png", i, u);
	}
	// the black over the bands' way out and beside the screen, the title before it
	void Frame()
	{
		String black = "textures/rsqas/RQAC10.png";
		Sheet("RSQAS_RollPiece", black, -444, 224, 888, 270, -13);
		Sheet("RSQAS_RollPiece", black, -444, 224, 888, 224 - TOP, 12);
		Sheet("RSQAS_RollPiece", black, -444, TOP + 1, 444 - HALF - 0.5, TOP - BOT + 1, 12);
		Sheet("RSQAS_RollPiece", black, HALF + 0.5, TOP + 1, 444 - HALF - 0.5, TOP - BOT + 1, 12);
		for (int i = 0; i < FADE; i++)          // the bands go out into it. In strips: this engine cuts a picture's own half clear parts out hard
		{
			let g = Sheet("RSQAS_RollVeil", black, -HALF - 8, TOP + 0.02 - i * 1.5, HALF * 2 + 16, 1.5, 12);
			if (g) g.alpha = 1 - (i + 1.0) / (FADE + 1);
		}
		double k = 0.66;
		Sheet("RSQAS_RollPiece", "graphics/rsqas/roll/title_glow.png", -200 * k, 150 + 32 * k / TALL, 400 * k, 64 * k / TALL, 12.6);
		for (int i = 0; i < 10; i++)
		{
			if (i == 5) continue;
			let g = Sheet("RSQAS_RollPiece", String.Format("graphics/rsqas/roll/title_%02d.png", i), (-160 + i * 32 - 4) * k, 150 + 20 * k / TALL, 40 * k, 40 * k / TALL, 13.5);
			if (g) { g.bInvisible = true; title.Push(g); }
		}
		still[still.Size() - title.Size() - 1].bInvisible = true;       // (the light comes on with the last letter)
	}

	// ---- THE END: the dead on their shelves
	void Shelves()
	{
		Array<int> pick;
		for (int i = 0; i < cred.Size(); i++)
		{
			let m = cred[i].mon;
			if (m.kind == "soul" || m.kind == "pain" || m.kind == "vile" || m.cry == "misc/gibbed") continue;      // (nothing is left of those to raise)
			pick.Push(i);
		}
		int n = 0, want = SLOTS * 3 - 1;
		for (int r = 0; r < 3; r++)
			for (int s = 0; s < SLOTS; s++)
			{
				bool his = r == 2 && s == SLOTS / 2;
				let c = cred[his ? 0 : pick[(n * pick.Size() / want) % pick.Size()]];
				let g = Actor.Spawn("RSQAS_RollPiece", (0, PY, -80), NO_REPLACE);
				if (g)
				{
					g.angle = 270; g.picnum = TexMan.CheckForTexture(String.Format("graphics/rsqas/roll/band_%s.png", his ? "white" : c.color.MakeLower()), TexMan.Type_Any);
					g.scale = (SLOT_W / 4.0, BAND_H / 89.0);
					tiles.Push(g); tileX.Push(-HALF + s * SLOT_W); tileRow.Push(r);
				}
				if (his) continue;
				let m = RSQAS_RollMonster.Make(c.mon, c.color, n);
				m.x = -HALF + (s + 0.5) * SLOT_W; m.lift = 0;
				m.Show("d", m.kind.die.Length() - 1, m.kind.die);
				cast.Push(m); castRow.Push(r); castSlot.Push(s);
				n++;
			}
		for (int k = 0; k < kinds.Size() && !vile; k++)
			if (kinds[k].kind == "vile") { vile = RSQAS_RollMonster.Make(kinds[k], "White", 0); vile.x = HALF + 18; }
	}
	double ShelfZ(int r) { return scroll - last + BOT + 18 + (2 - r) * SHELF; }

	const RAISE = 44;           // tics from his arms going up to the last frame of it
	const TOGETHER = 35 * 5;    // tics they all walk together
	void Finale()
	{
		for (int i = 0; i < tiles.Size(); i++) if (tiles[i]) tiles[i].SetOrigin((tileX[i], PY, ShelfZ(tileRow[i]) + BAND_H), true);
		int u = stopped ? t - stopped : -1;
		// he walks in from the right to the middle of the lowest shelf, turns, raises his arms
		int there = int((HALF + 18) / 1.7);             // tics of his walk
		int up = there + 12;                            // his arms go up
		int off = up + RAISE + 60 + TOGETHER;           // they turn and go
		if (vile && u >= 0)
		{
			if (u < there) { vile.x = max(0.0, HALF + 18 - u * 1.7); vile.March(t, false); }
			else if (u < up) { vile.x = 0; vile.Turn(false); }
			else if (u < off)
			{
				vile.flip = false;
				int k = (u - up) / 5;
				if (k < 10) vile.Show("r", k, "GHIJKLMNOP"); else vile.Walk(t);
			}
			else { int go = u - off; if (go < 6) vile.Turn(false); else { vile.x -= MARCH; vile.March(t, false); } }
			vile.Put(ShelfZ(2), 8);
		}
		// a shelf goes dark behind the last one to leave it
		for (int i = 0; i < tiles.Size() && u > off; i++)
		{
			double way = tileRow[i] == 1 ? tileX[i] + HALF : HALF - SLOT_W - tileX[i];
			if (tiles[i] && u > off + 14 + int(way / MARCH)) tiles[i].bInvisible = true;
		}
		bool gone = u > off + 6 + int((HALF * 2 + 40) / MARCH);
		for (int i = 0; i < cast.Size(); i++)
		{
			let m = cast[i];
			int wake = up + 18 + abs(castSlot[i] - SLOTS / 2) * 9 + (2 - castRow[i]) * 5;     // from the middle outward, and up
			int d = u - wake, nd = m.kind.die.Length();
			bool toRight = castRow[i] == 1;
			if (u < 0 || d < 0) {}
			else if (d < nd * 4) { m.Show("d", nd - 1 - d / 4, m.kind.die); if (m.kind.air) m.lift = 2.5 * d / (nd * 4.0); }
			else if (u < off) m.Walk(t + m.seed * 3);
			else if (u < off + 6) m.Turn(toRight);
			else { m.x += toRight ? MARCH : -MARCH; m.March(t + m.seed, toRight); }
			m.Put(ShelfZ(castRow[i]) + (d > nd * 4 ? m.Bob(t) : 0), 5);
		}
		if (gone) over = true;
	}

	// ---- A TIC. True while it goes on.
	bool Step()
	{
		t++;
		if (t <= DARK) { if (back) back.alpha = double(t) / DARK; return true; }
		if (t == DARK + 1) Frame();
		int w = t - DARK - 8;
		for (int i = 0; w >= 60 && i < title.Size(); i++) if (title[i]) title[i].picnum = TexMan.CheckForTexture(TitlePic(i < 5 ? i : i + 1, t), TexMan.Type_Any);
		if (w >= 0 && w % 3 == 0 && w / 3 < title.Size() && title[w / 3]) title[w / 3].bInvisible = false;
		if (w == title.Size() * 3 && still.Size() > title.Size()) still[still.Size() - title.Size() - 1].bInvisible = false;
		if (w < title.Size() * 3 + 6) return true;
		// everything comes up, and slows to a stop when the last shelf stands
		if (!stopped)
		{
			scroll += min(SPEED, (last - scroll) * 0.03 + 0.012);
			if (scroll >= last - 0.02) { scroll = last; stopped = t; }
		}
		while (nextRow < rows && scroll - nextRow * PITCH + BAND_H > 0)
		{
			for (int a = 0; a < cred.Size(); a++) if (cred[a].row == nextRow) bands.Push(RSQAS_RollBand.Make(cred[a], a, nextRow, cred[a].side));
			nextRow++;
		}
		for (int i = bands.Size() - 1; i >= 0; i--)
		{
			double z = BOT + scroll - bands[i].row * PITCH;
			if (z > TOP + 2) { bands[i].Wipe(); bands.Delete(i); continue; }
			bands[i].Step(z, t);
		}
		if (tiles.Size() == 0 && last - scroll < 2 * SHELF + BAND_H + 20) Shelves();
		if (tiles.Size() > 0) Finale();
		return !over;
	}

	void Wipe()
	{
		for (int i = 0; i < bands.Size(); i++) bands[i].Wipe();
		bands.Clear();
		for (int i = 0; i < still.Size(); i++) if (still[i]) still[i].Destroy();
		for (int i = 0; i < tiles.Size(); i++) if (tiles[i]) tiles[i].Destroy();
		for (int i = 0; i < cast.Size(); i++) if (cast[i].mo) cast[i].mo.Destroy();
		if (vile && vile.mo) vile.mo.Destroy();
	}
}
