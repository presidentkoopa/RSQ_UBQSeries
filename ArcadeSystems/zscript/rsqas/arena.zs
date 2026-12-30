// RSQ_ArcadeSystems -- PLACE YOUR BETS (owner 2026-12-23 00:36: "i was thinking maybe an arena where we can use our Gold to bet on a monster 1 on 1, just for a
// few bucks not to break the economy"; and his picture of the board, sent with it).
//
// Across from the bar, behind its window, is a ring: half an octagon, a gate each side, the crowd going up into the dark (tools/arcade/room_arena.py). Two monsters come
// out of the gates, red and blue, and face off in the middle. The board on the bar's north wall is his picture: who they are, their health, what each pays, how long
// the bets are open. THE BETS ARE LAID WITH THE BARTENDER (owner 01:46: "and we place bets with the bartender?"): two coasters glow on the counter; a palm on one puts
// 25 on it, then 50, then 100, then takes it back, and the coins stand there. The bell; the coins are swept up; they fight; the winnings come over the counter in
// coins, and are his when he touches them, or by themselves a little later.
//
// THE FIGHT IS REAL. Two real monsters, in their tiers when RSQ Monsters is loaded, each made to hate the other and nothing else (Thing_Hate 6: it never looks for
// a player). NOBODY DIES IN IT: a fighter cannot go under 1 health (BUDDHA), and at 1 it has lost; it is taken away and its picture falls down the way that
// monster dies. So there is no death for another mod to see: RSQ Score pays every player for one monster killing another, Visual Rewards bursts any dead
// monster into bits, and neither hears of this one. They are off the map's count as well, and nothing that falls or is called in there stays.
//
// THE MONEY. "PAYS 3 TO 1" is what comes back for the stake, the stake in it: 100 put down gets 300. (Paid ON TOP of the stake, a bet on both sides of his
// picture's 2 TO 1 and 5 TO 1 would always win.) The house keeps EDGE of a fair price; a side takes MOST at most; a
// visit wins CAP at most, then HOUSE LIMIT. Stakes are taken at the bell, so a touch costs nothing. Left or loaded in the middle of a fight, the stake comes back.
// Without RSQ Score there is no gold and the bets are free.
//
// ANOTHER TOY ASKS: let a = RSQAS_ArenaToy.Find(); a.Live() 0 resting, 1 taking bets, 2 fighting, 3 just over; a.Won() -1 none, 0 red, 1 blue.
// THE BARTENDER'S PART: a.tend, what he should be at: 0 nothing, 1 a hand is on a coaster, 2 sweeping the coins up, 3 paying out; a.tendAt, where on the counter.
//
// AROUND IT: the stands, two purple lost souls with cameras, their two screens over the bottles, and the neon over the ring (THE REST OF THE PLACE, below).
//
// It fights only while he is in the bar room, bets or not. A few seconds after his coins are down the gates open. The winner stays, THE RETURNING CHAMP in the red
// corner, and a CHALLENGER comes for him. Both fight at twice their strength, lit up (Legend).

// a flat page of the board's own dots: his picture is 640 by 480 of them
class RSQAS_ArenaSheet play
{
	RSQAS_Page pg;
	double k, hx, top;                  // units a dot; the dot over the page's middle; the height of the first row

	static RSQAS_ArenaSheet Hang(Vector3 mid, double wide, double dots, double top, double facing = 180)
	{
		let s = new("RSQAS_ArenaSheet");
		let p = new("RSQAS_Page");
		p.mid = mid; p.facing = facing;
		p.near = (cos(facing), sin(facing)); p.right = (-sin(facing), cos(facing));          // 180: it faces west, into the room, and his right is south
		p.size = 1; p.eye = 0; p.stretch = level.pixelstretch;
		s.pg = p; s.k = wide / dots; s.hx = dots * 0.5; s.top = top;
		return s;
	}
	Vector3 At(double px, double py, double t) { return pg.At((px - hx) * k, top - py * k / pg.stretch, t); }
	// a picture of graphics/rsqas/arena, w by h dots
	Actor Pic(String tex, double px, double py, double t, double w, double h)
	{
		TextureID x = TexMan.CheckForTexture(String.Format("graphics/rsqas/arena/%s.png", tex), TexMan.Type_Any);
		if (!x.IsValid()) return null;
		int tw, th; [tw, th] = TexMan.GetSize(x);
		let g = Actor.Spawn("RSQAS_CardGlyph", At(px, py, t), NO_REPLACE);
		if (!g) return null;
		g.angle = pg.facing; g.picnum = x; g.scale = (w * k / tw, h * k / pg.stretch / th);
		return g;
	}
	// a line of letters (tools/arcade/arena_art.py lists the sets). side: -1 it begins at px, 0 its middle is there, 1 it ends there
	void Text(String s, String fnt, double px, double py, int side, Array<Actor> into, double many = 1, double t = 1.4)
	{
		s = s.MakeUpper();
		bool title = fnt == "T";
		double cell = title ? 34 : (fnt == "N" || fnt == "M" || fnt == "S" || fnt == "D") ? 16 : 8, step = title ? 32 : cell;
		double w = step * many * int(s.Length());
		px -= side < 0 ? 0 : side > 0 ? w : w * 0.5;
		if (title) { px -= 3 * many; py -= 3 * many; }                          // (the title's edge stands out over its cell)
		for (int i = 0; i < s.Length(); i++)
		{
			int ch = s.ByteAt(i);
			if (ch <= 32) continue;
			let g = Pic(String.Format("RQB%s%03d", fnt, ch), px + i * step * many, py, t, cell * many, cell * many);
			if (g) into.Push(g);
		}
	}
}

// A FIGHTER'S PICTURE going through that monster's own frames: on the board, flat, with his picture's black edge; or lying in the pit
class RSQAS_ArenaPic play
{
	Actor mo;
	Array<Actor> edge;
	class<Actor> kind;
	State cur;
	int left, tier;
	bool ended;
	TranslationID tr;                   // the live one's own colors, where no painted frame is worn

	State Of(StateLabel l) { return kind ? GetDefaultByType(kind).FindState(l) : null; }
	bool Go(State s)
	{
		if (!s) return false;
		State old = cur;
		cur = s; ended = false;
		if (Frame()) return true;
		cur = old;
		return false;
	}
	bool Frame()
	{
		for (int i = 0; i < 16 && cur; i++)
		{
			TextureID x, plain; bool fl;
			[plain, fl] = RSQAS_Look.Of(cur, 0);
			[x, fl] = RSQAS_Look.Of(cur, tier);
			int w = 0, h = 0;
			if (x.IsValid()) [w, h] = TexMan.GetSize(x);
			if (cur.Tics != 0 && w > 4)
			{
				if (mo)
				{
					mo.picnum = x; mo.bXFlip = fl;
					if (x == plain) mo.Translation = tr; else mo.Translation = GetDefaultByType("RSQAS_ToyPic").Translation;
				}
				for (int e = 0; e < edge.Size(); e++) if (edge[e]) { edge[e].picnum = x; edge[e].bXFlip = fl; }
				left = cur.Tics < 0 ? 100000 : clamp(cur.Tics, 2, 20);
				return true;
			}
			cur = cur.NextState;
		}
		return false;
	}
	void Step()
	{
		if (ended || !cur || --left > 0) return;
		cur = cur.NextState;
		if (!cur || !Frame()) ended = true;
	}
	void Wipe() { if (mo) mo.Destroy(); for (int e = 0; e < edge.Size(); e++) if (edge[e]) edge[e].Destroy(); edge.Clear(); }

	// on a sheet: its middle at dot cx, its feet at dot foot, as big as fits in wide by tall; what flies hangs in the middle. edge: how thick its black edge is
	static RSQAS_ArenaPic OnSheet(RSQAS_ArenaSheet b, class<Actor> what, int tier, TranslationID look, double cx, double foot, double wide, double tall, double edge, double t = 1.2, String pose = "See")
	{
		let p = new("RSQAS_ArenaPic");
		p.kind = what; p.tier = tier; p.tr = look;
		p.mo = Actor.Spawn("RSQAS_CardGlyph", b.At(cx, foot, t), NO_REPLACE);
		if (!p.mo) return p;
		if (!p.Go(p.Of("See"))) p.Go(p.Of("Spawn"));                            // (its size is its standing one's)
		if (!p.mo.picnum.IsValid()) return p;
		let d = GetDefaultByType(what);
		Vector2 sz = TexMan.GetScaledSize(p.mo.picnum), ofs = TexMan.GetScaledOffset(p.mo.picnum);
		double s = min(wide / max(1.0, sz.x), tall / max(1.0, sz.y));
		foot -= d.bFloat || d.bNoGravity ? (tall - sz.y * s) * 0.5 : 0;
		double x = cx - sz.x * s * 0.5 + ofs.x * s, y = foot - sz.y * s + ofs.y * s;
		p.mo.angle = b.pg.facing;
		p.mo.scale = (s * b.k, s * b.k / b.pg.stretch);
		p.mo.SetOrigin(b.At(x, y, t), false);
		for (int i = 0; i < 4 && edge > 0; i++)
		{
			let g = Actor.Spawn("RSQAS_CardGlyph", b.At(x + (i == 0 ? -edge : i == 1 ? edge : 0), y + (i == 2 ? -edge : i == 3 ? edge : 0), t - 0.3), NO_REPLACE);
			if (!g) continue;
			g.angle = b.pg.facing; g.scale = p.mo.scale; g.picnum = p.mo.picnum; g.bXFlip = p.mo.bXFlip;
			g.A_SetRenderStyle(0.99, STYLE_TranslucentStencil); g.SetShade(0xFF000000);        // (never solid: RSQAS_ContGlyph, continue.zs)
			p.edge.Push(g);
		}
		if (pose == "Death") p.Go(p.Of("Death"));
		return p;
	}
	void Hide(bool h) { if (mo) mo.bInvisible = h; for (int e = 0; e < edge.Size(); e++) if (edge[e]) edge[e].bInvisible = h; }
	// in the pit: where the loser stood, as it stood
	static RSQAS_ArenaPic Fall(Actor who, int tier)
	{
		let p = new("RSQAS_ArenaPic");
		p.kind = who.GetClass(); p.tier = tier; p.tr = who.Translation;
		p.mo = Actor.Spawn("RSQAS_ToyPic", who.pos, NO_REPLACE);
		if (!p.mo) return p;
		p.mo.scale = who.scale;
		if (!p.Go(p.Of("Death"))) p.ended = true;
		return p;
	}
}

// ================================================================================================ THE REST OF THE PLACE
// (owner 2026-12-23 01:18: "maybe some big screens on opposing walls, some floating purple lost souls in the arena as camera 1 and camera 2, some rows of seating that
// fade into the darkness as they rise? this would be on the other side of the arena, inaccessible to the player, some benches with our colorful mosnters watchin the
// fight ... have fun, consider it an neon arcade art project")
class RSQAS_ArenaBit : RSQAS_ToyPic { Default { RenderStyle "Add"; } }                       // a light that turns to him
class RSQAS_ArenaFlat : RSQAS_CardGlyph { Default { -WALLSPRITE +FLATSPRITE RenderStyle "Add"; } }    // a light that lies flat in the air
class RSQAS_ArenaFanPic : RSQAS_ToyPic { Default { -BRIGHT } }                             // one of the crowd: as dark as the row it sits in
class RSQAS_ArenaCoaster : RSQAS_CardGlyph { Default { -WALLSPRITE +FLATSPRITE RenderStyle "Translucent"; } }
class RSQAS_ArenaCam : Actor                                                               // where a soul's camera looks from
{
	Default { Radius 1; Height 1; +NOINTERACTION +NOBLOCKMAP +NOGRAVITY +NOCLIP +NOTONAUTOMAP +DONTSPLASH +NOSAVEGAME RenderStyle "None"; }
	States { Spawn: TNT1 A -1; Stop; }
}

class RSQAS_ArenaLook play
{
	// a state's picture from a side (0 the front, 2 an eighth round, 4 a quarter ...), in its tier's own painting where RSQ Monsters' art has one (as RSQAS_Look.Of)
	static TextureID, bool Of(State st, int tier, int rot)
	{
		static const String COLOUR[] = { "", "", "green", "blue", "purple", "cyan", "brown", "yellow", "fireblu", "gray", "red", "abyss", "black", "white" };
		TextureID x; bool flip; Vector2 sc;
		if (!st) return x, false;
		[x, flip, sc] = RSQAS_Pic.Of(st, rot);
		if (!x.IsValid() || tier < 2) return x, flip;
		String nm = TexMan.GetName(x);
		nm.Replace(String.Format("%c", 92), "^");
		TextureID p = TexMan.CheckForTexture(String.Format("rsrecolour/%s/%s.png", COLOUR[clamp(tier, 0, 13)], nm), TexMan.Type_Any);
		if (!p.IsValid()) p = TexMan.CheckForTexture(String.Format("rsrecolour/%s/%s0.png", COLOUR[clamp(tier, 0, 13)], nm.Left(5)), TexMan.Type_Any);
		return p.IsValid() ? p : x, flip;
	}
	static TextureID Art(String nm) { return TexMan.CheckForTexture(String.Format("graphics/rsqas/arena/%s.png", nm), TexMan.Type_Any); }
	static Actor Hang(class<Actor> c, String nm, Vector3 at, double sc)
	{
		let g = Actor.Spawn(c, at, NO_REPLACE);
		if (g) { g.picnum = Art(nm); g.scale = (sc, sc); }
		return g;
	}
}

// ---- ONE OF THE CROWD. It has no thinking of its own: the stands step a few of them a tic.
class RSQAS_ArenaFan play
{
	Actor mo;
	class<Actor> kind;
	State cur;
	int left, tier, fav, rot, mood, hold;       // mood: 0 it watches, 1 up on its feet, 2 it does not like it
	double hop;
	Vector3 seat;

	bool Go(StateLabel l)
	{
		State s = GetDefaultByType(kind).FindState(l), old = cur;
		if (!s) return false;
		cur = s;
		if (Frame()) return true;
		cur = old;
		return false;
	}
	bool Frame()
	{
		for (int i = 0; i < 16 && cur; i++)
		{
			TextureID x; bool fl;
			[x, fl] = RSQAS_ArenaLook.Of(cur, tier, rot);
			int w = 0, h = 0;
			if (x.IsValid()) [w, h] = TexMan.GetSize(x);
			if (cur.Tics != 0 && w > 4)
			{
				if (mo) { mo.picnum = x; mo.bXFlip = fl; }
				left = cur.Tics < 0 ? 35 : clamp(cur.Tics, 5, 20);
				return true;
			}
			cur = cur.NextState;
		}
		return false;
	}
	void Feel(int m, int tics)
	{
		mood = m; hold = tics; hop = frandom[rsqastoy](0, 180);
		if (m == 1) { if (!Go("Missile")) Go("Melee"); }
		else if (m == 2) Go("Pain");
	}
	void Step(int past, Vector2 deed, Vector3 eye)
	{
		if (!cur) return;
		left -= past;
		// it faces where the fight is, and is drawn from the side he sees of it
		double face = atan2(deed.y - seat.y, deed.x - seat.x), from = atan2(seat.y - eye.y, seat.x - eye.x);
		int r = clamp(int(((from - face + 202.5 + 720) % 360) / 45) * 2, 0, 14);
		bool turn = r != rot;
		rot = r;
		if (left <= 0) { cur = cur.NextState; if (!cur || !Frame()) { if (!mood) Go("Spawn"); else if (mood == 1) Go("See"); else Go("Spawn"); } }
		else if (turn) Frame();
	}
}

// ---- THE STANDS: tools/arcade/room_arena.py's rows, on the ring's two southern sides. Every kind, every tier, all of them with money on it.
class RSQAS_ArenaStands play
{
	const ROWS = 20; const ROWR = 542.0; const ROWD = 28.0; const ROWH = 14.0;
	const SEATED = 120; const HANDFUL = 8; const DARK = 8; const EYES = 130; const EASTMOST = 1536.0;                   // DARK: the rows from here up are mostly eyes
	Array<RSQAS_ArenaFan> fan;
	Array<Actor> eye, thrown; Array<double> tx, ty, tz; Array<int> tAge;
	Actor throat;
	int next; double loud;

	// a place on a side (0 the southwestern one, 1 the southeastern), `part` of the way along it, r out from the window's middle
	static Vector2 Place(int half, double part, double r)
	{
		double a = 225 + 45 * half;
		Vector2 p = (cos(a), sin(a)) * r, q = (cos(a + 45), sin(a + 45)) * r;
		return (RSQAS_ArenaToy.CX, RSQAS_ArenaToy.CY) + p + (q - p) * part;
	}
	void Lay()
	{
		static const String KINDS[] = { "ZombieMan", "ShotgunGuy", "ChaingunGuy", "DoomImp", "Demon", "Cacodemon", "HellKnight", "BaronOfHell", "Revenant", "Fatso", "Arachnotron", "LostSoul", "PainElemental", "Archvile" };
		Array<double> sx, sy; Array<int> row;
		for (int k = 0; k < ROWS; k++)
			for (int half = 0; half < 2; half++)
			{
				double r = ROWR + ROWD * k + 17, wide = 0.7654 * r;             // (a side is that long)
				for (double w = 16; w < wide - 14; w += 25)
				{
					if (w > wide * 0.46 - 12 && w < wide * 0.54 + 12) continue;     // the aisle
					Vector2 p = Place(half, w / wide, r);
					if (p.x > EASTMOST) continue;                                   // (the road outside the lounge's window is there)
					sx.Push(p.x); sy.Push(p.y); row.Push(k);
				}
			}
		for (int i = sx.Size() - 1; i > 0; i--)                             // the seats, shuffled
		{
			int j = Random[rsqastoy](0, i); double d = sx[i]; sx[i] = sx[j]; sx[j] = d; d = sy[i]; sy[i] = sy[j]; sy[j] = d; int r = row[i]; row[i] = row[j]; row[j] = r;
		}
		int n = 0, asked = 0;
		for (int i = 0; i < sx.Size(); i++)
		{
			int k = row[i];
			double z = ROWH * k;
			if (k >= DARK && (eye.Size() >= EYES || Random[rsqastoy](0, 9) < 8))                         // the last rows: eyes
			{
				if (eye.Size() >= EYES) continue;
				let e = RSQAS_ArenaLook.Hang("RSQAS_ArenaBit", String.Format("RQBEYE%d", Random[rsqastoy](0, 3)), (sx[i], sy[i] + 3, z + frandom[rsqastoy](34, 44)), frandom[rsqastoy](0.30, 0.42));
				if (e) eye.Push(e);
				continue;
			}
			if (n >= SEATED || (k < DARK && Random[rsqastoy](0, 9) > 6)) continue;
			let f = new("RSQAS_ArenaFan");
			int ft = 0;
			String what = RSQAS_Cast.Fan(asked, ft);                        // who comes to the fights tonight (cast.zs)
			if (what == "") { what = KINDS[asked < 14 ? asked : Random[rsqastoy](0, 13)]; ft = Random[rsqastoy](1, 13); }                            // (one of each at least)
			asked++;
			class<Actor> c = what;
			if (!c) continue;
			TextureID have = RSQAS_Toy.ItemPic(what);
			if (!have.IsValid()) continue;                                  // (Doom 1 has no pictures of Doom 2's)
			f.kind = c; f.tier = ft;
			f.fav = Random[rsqastoy](0, 1);
			f.mo = Actor.Spawn("RSQAS_ArenaFanPic", (sx[i], sy[i], z), NO_REPLACE);
			if (!f.mo) continue;
			let d = GetDefaultByType(c);
			double s = min(0.86, 50.0 / max(1.0, d.height));
			if (d.radius > 40) s *= 0.72;                                   // (a Spider takes two seats as it is)
			f.mo.scale = (d.scale.x * s, d.scale.y * s);
			f.seat = (sx[i], sy[i], z + (d.bFloat || d.bNoGravity ? 12 : 0));
			f.mo.SetOrigin(f.seat, false);
			if (!f.Go("Spawn")) f.Go("See");
			fan.Push(f); n++;
		}
		throat = Actor.Spawn("RSQAS_ArenaThroat", (RSQAS_ArenaToy.CX, RSQAS_ArenaToy.CY - 450, 80), NO_REPLACE);
		loud = -1;
	}
	// new fighters: everyone picks one
	void Choose() { for (int i = 0; i < fan.Size(); i++) { fan[i].fav = Random[rsqastoy](0, 1); fan[i].mood = 0; fan[i].hold = 0; } }
	// side w did something: of its own, this many in a hundred get up; of the other's, half as many moan
	void Roar(int w, int much, int tics)
	{
		for (int i = 0; i < fan.Size(); i++)
		{
			let f = fan[i];
			int r = Random[rsqastoy](0, 99);
			if (f.fav == w) { if (r < much) f.Feel(1, tics + Random[rsqastoy](0, 24)); }
			else if (r * 2 < much) f.Feel(2, 14 + Random[rsqastoy](0, 14));
		}
		if (!throat) return;
		throat.A_StartSound(much > 60 ? "rsqas/crowd_cheer" : "rsqas/crowd_groan", CHAN_AUTO, 0, clamp(much / 100.0, 0.3, 1.0));
		if (Random[rsqastoy](0, 99) < much) Throw();
	}
	void Throw()
	{
		if (thrown.Size() >= 5 || fan.Size() < 1) return;
		let f = fan[Random[rsqastoy](0, fan.Size() - 1)];
		let g = RSQAS_ArenaLook.Hang("RSQAS_ToyPic", "RQBCUP", f.seat + (0, 0, 40), 0.36);
		if (!g) return;
		thrown.Push(g); tAge.Push(0);
		Vector2 to = (RSQAS_ArenaToy.MIDX + frandom[rsqastoy](-240, 240), RSQAS_ArenaToy.MIDY + frandom[rsqastoy](-100, 140));
		tx.Push((to.x - f.seat.x) / 46.0); ty.Push((to.y - f.seat.y) / 46.0); tz.Push(4.6);
	}
	void Step(int live, Vector2 deed, Vector3 from)
	{
		int n = fan.Size();
		for (int i = 0; i < min(HANDFUL, n); i++) { next = (next + 1) % n; fan[next].Step(max(1, n / HANDFUL), deed, from); }
		for (int i = 0; i < n; i++)                                         // those on their feet jump, every tic
		{
			let f = fan[i];
			if (f.hold <= 0 || !f.mo) continue;
			f.hold--;
			f.hop += 14;
			double up = f.mood == 1 ? 9 + abs(sin(f.hop)) * 8 : 0;
			f.mo.SetOrigin(f.seat + (f.mood == 2 ? sin(f.hop * 2) * 0.8 : 0, 0, up), true);
			if (f.hold == 0) { f.mood = 0; f.mo.SetOrigin(f.seat, true); f.Go("Spawn"); }
		}
		if (n && level.maptime % 5 == 0)                                    // and one of the others leans
		{
			let f = fan[Random[rsqastoy](0, n - 1)];
			if (f.hold <= 0 && f.mo) f.mo.SetOrigin(f.seat + (0, frandom[rsqastoy](-1.2, 1.2), 0), true);
		}
		if (eye.Size() && level.maptime % 4 == 0)                           // a blink
		{
			let e = eye[(level.maptime / 4) % eye.Size()];
			if (e) e.bInvisible = Random[rsqastoy](0, 4) == 0;
		}
		for (int i = thrown.Size() - 1; i >= 0; i--)
		{
			let g = thrown[i];
			int a = tAge[i] + 1;
			tAge[i] = a;
			if (!g || a > 35 * 9) { if (g) g.Destroy(); thrown.Delete(i); tAge.Delete(i); tx.Delete(i); ty.Delete(i); tz.Delete(i); continue; }
			if (tz[i] == 0 && tx[i] == 0) continue;
			Vector3 p = g.pos + (tx[i], ty[i], tz[i]);
			tz[i] = tz[i] - 0.26;
			if (p.z <= RSQAS_ArenaToy.PITZ + 1.5) { p.z = RSQAS_ArenaToy.PITZ + 1.5; tx[i] = 0; tz[i] = 0; }
			g.SetOrigin(p, true);
		}
		// their noise: low while they wait, louder at the fight
		double want = live == 2 ? 0.75 : live == 3 ? 0.9 : live == 1 ? 0.45 : 0.25;
		if (!throat) return;
		if (loud < 0) { loud = want; throat.A_StartSound("rsqas/crowd_low", CHAN_BODY, CHANF_LOOPING, loud); }
		else if (abs(want - loud) > 0.02 && level.maptime % 4 == 0) { loud += clamp(want - loud, -0.03, 0.05); throat.A_SoundVolume(CHAN_BODY, loud); }
	}
	void Hush() { if (throat) throat.A_StopSound(CHAN_BODY); loud = -1; }          // he has gone away
	void Wipe()
	{
		for (int i = 0; i < fan.Size(); i++) if (fan[i].mo) fan[i].mo.Destroy();
		for (int i = 0; i < eye.Size(); i++) if (eye[i]) eye[i].Destroy();
		for (int i = 0; i < thrown.Size(); i++) if (thrown[i]) thrown[i].Destroy();
		if (throat) throat.Destroy();
		fan.Clear(); eye.Clear(); thrown.Clear(); tx.Clear(); ty.Clear(); tz.Clear(); tAge.Clear();
	}
}
class RSQAS_ArenaThroat : Actor { Default { +NOINTERACTION +NOBLOCKMAP +NOGRAVITY +NOSAVEGAME } States { Spawn: TNT1 A -1; Stop; } }

// ---- A SOUL WITH A CAMERA. 0 is camera 1: it keeps both of them in the picture, from the side. 1 is camera 2: it goes round the one that is hurting.
// It keeps out of the way of the two, and nothing in the pit can touch it or see it.
class RSQAS_ArenaSoul play
{
	int no;
	Actor body, halo, box, tally;
	RSQAS_ArenaCam cam;
	State cur; int left;
	Vector3 pos, vel;
	double ang, pit, fov, turn, flank;

	static RSQAS_ArenaSoul Make(int n)
	{
		let s = new("RSQAS_ArenaSoul");
		s.no = n; s.pos = (RSQAS_ArenaToy.MIDX + (n ? 190 : -145), RSQAS_ArenaToy.MIDY + (n ? -95 : 170), 70); s.ang = 270; s.fov = 80; s.flank = 1;
		s.body = Actor.Spawn("RSQAS_ToyPic", s.pos, NO_REPLACE);
		s.halo = RSQAS_ArenaLook.Hang("RSQAS_ArenaBit", "RQBHALO", s.pos, 0.8);
		s.box = RSQAS_ArenaLook.Hang("RSQAS_ToyPic", n ? "RQBCAM2" : "RQBCAM1", s.pos, 0.17);
		s.tally = RSQAS_ArenaLook.Hang("RSQAS_ArenaBit", "", s.pos, 0.24);
		if (s.tally) s.tally.picnum = TexMan.CheckForTexture("graphics/rsqas/RQHDR.png", TexMan.Type_Any);
		s.cam = RSQAS_ArenaCam(Actor.Spawn("RSQAS_ArenaCam", s.pos, NO_REPLACE));
		return s;
	}
	void Wipe() { if (body) body.Destroy(); if (halo) halo.Destroy(); if (box) box.Destroy(); if (tally) tally.Destroy(); if (cam) cam.Destroy(); }

	void Step(RSQAS_ArenaToy t, int hurt, bool live)
	{
		if (!body || !cam || !t.who) return;
		Actor a = t.mon[0], b = t.mon[1];
		Vector3 mid = (RSQAS_ArenaToy.MIDX, RSQAS_ArenaToy.MIDY, -8), look = mid, goal;
		double apart = 150;
		if (a && b) { mid = (a.pos + b.pos) * 0.5 + (0, 0, 28); apart = (a.pos.xy - b.pos.xy).Length(); look = mid; }
		else if (a || b) { Actor one = a ? a : b; look = one.pos + (0, 0, 32); mid = look; apart = 60; }
		turn += no ? 0.55 : 0.32;
		double wantFov;
		if (!no)
		{
			// beside the line between them, on the side it is on already, and drifting along it
			Vector2 l = (0, 1);
			if (a && b && apart > 1) l = (b.pos.xy - a.pos.xy) / apart;
			Vector2 p = (-l.y, l.x);
			double s = (pos.xy - mid.xy) dot p;
			if (abs(s) > 24) flank = s > 0 ? 1 : -1;
			goal = (mid.xy + p * flank * 165 + l * 70 * sin(turn), 84 + 16 * sin(turn * 1.7));
			wantFov = clamp(2 * atan((apart * 0.5 + 44) / max(60.0, (pos.xy - mid.xy).Length())), 62.0, 102.0);
		}
		else
		{
			let h = t.mon[hurt];
			if (h) look = h.pos + (0, 0, h.height * 0.62);
			goal = (look.xy + (cos(turn), sin(turn)) * 100, clamp(look.z + 30 + 18 * sin(turn * 1.3), 0.0, 150.0));
			wantFov = 58;
		}
		// out of the way of both, and of the other camera
		for (int s = 0; s < 3; s++)
		{
			Vector3 q; double room = 58;
			if (s < 2) { let m = t.mon[s]; if (!m) continue; q = m.pos; room = m.radius + 34; if (m.pos.z + m.height + 14 < pos.z) continue; }
			else { let o = t.soul[1 - no]; if (!o) continue; q = o.pos; }
			Vector2 d = pos.xy - q.xy;
			double n = d.Length();
			if (n >= room) continue;
			if (n < 1) { d = (1, 0); n = 1; }
			goal = (goal.xy + d / n * (room - n) * 3, goal.z + 30);
		}
		for (int i = 0; i < 12 && !RSQAS_ArenaToy.InRing(goal.xy, 465); i++) goal = (mid.xy + (goal.xy - mid.xy) * 0.88, goal.z);         // it stays over the ring
		goal.z = clamp(goal.z, 0.0, 170.0);
		vel = vel * 0.90 + (goal - pos) * 0.011;
		double v = vel.Length();
		if (v > 4.4) vel *= 4.4 / v;
		pos += vel;
		pos.y = min(pos.y, 4.0);
		Vector3 at = pos + (0, 0, 2.2 * sin(level.maptime * 5.0 + no * 90));
		Vector3 to = look - at;
		double flat = max(1.0, to.xy.Length());
		ang += Actor.DeltaAngle(ang, atan2(to.y, to.x)) * 0.14;
		pit += (clamp(-atan2(to.z, flat), -60.0, 75.0) - pit) * 0.14;
		fov += (wantFov - fov) * 0.06;
		Vector3 ahead = (cos(ang) * cos(pit), sin(ang) * cos(pit), -sin(pit));
		cam.SetOrigin(at + ahead * 13, true);
		cam.A_SetAngle(ang, SPF_INTERPOLATE); cam.A_SetPitch(pit, SPF_INTERPOLATE);

		// what he sees of it: a lost soul of the purple tiers from the side it is seen from, its light, its camera and the red lamp on it
		if (--left <= 0)
		{
			if (cur) cur = cur.NextState;
			if (!cur) { class<Actor> c = "LostSoul"; cur = GetDefaultByType(c).FindState("Spawn"); }
			left = cur ? clamp(cur.Tics, 3, 12) : 12;
		}
		double from = atan2(at.y - t.who.pos.y, at.x - t.who.pos.x);
		int rot = int((((from - ang + 202.5) % 360 + 360) % 360) / 45) * 2;       // (ang has gone round many times)
		TextureID x; bool fl;
		[x, fl] = RSQAS_ArenaLook.Of(cur, no ? 11 : 4, clamp(rot, 0, 14));
		if (x.IsValid())
		{
			Vector2 sz = TexMan.GetScaledSize(x), ofs = TexMan.GetScaledOffset(x);
			body.picnum = x; body.bXFlip = fl; body.scale = (0.62, 0.62);
			body.SetOrigin(at + (0, 0, (sz.y * 0.5 - ofs.y) * 0.62), true);
		}
		if (halo) halo.SetOrigin(at, true);
		if (box) box.SetOrigin(at + ahead * 9 - (0, 0, 1.5), true);
		if (tally) { tally.SetOrigin(at + ahead * 9.6 + (0, 0, 2.2), true); tally.bInvisible = !live; }
	}
}

// ---- THE SCREENS: what the two souls see, over the bottles (owner 01:46, of the ones in the ring: "it's not like these fighters are watching themselves?"): for those
// who are not at the glass. Owner 2026-12-24 07:02: "the tvs cannot be seen behind the bar lights, they should be more spread out so people not in the room can watch the fight":
// camera 1 in the lounge, on the wall to the bar, camera 2 in the bowling room, over the lounge end (his plan; tools/arcade/room_lounge.py makes the holes they are in).
// A camera's picture costs the engine the ring drawn once more, so: only while there is a fight, only on a screen he can see (RSQACM1 and 2, ANIMDEFS.txt; the engine
// draws one only when a wall that wears it is drawn), none with rsqas_screens off. Then, and between fights, a screen is static, and on it what we draw ourselves:
// the two and their health, or the last one that went down, frame by frame.
class RSQAS_ArenaScreens play
{
	const WIDE = 96.0; const HIGH = 56.0; const TOPZ = 136.0;       // (tools/arcade/room_lounge.py SCREENS)
	// a screen's middle on its wall, and the way it looks
	static Vector2, double Hung(int k) { if (k) return (760, 540), 270; return (1136, 310), 0; }
	int wall[2];                        // the lines they hang on
	RSQAS_ArenaSheet sheet[2];
	Actor frame[2], tally[2], bar[4];
	Array<Actor> bit; Array<int> bitOf;     // the letters on them, and whose
	RSQAS_ArenaPic pic[4];
	TextureID cam[2], noise[4];
	int shows[2], drawn[2];             // shows: 1 its camera, 0 static; drawn: what is on the static, 0 nothing, 1 the two, 2 the last one down
	class<Actor> down; int downTier; TranslationID downLook;

	static int Find(double x0, double y0, double x1, double y1)
	{
		for (int i = 0; i < level.Lines.Size(); i++)
		{
			Line l = level.Lines[i];
			Vector2 a = l.v1.p, b = l.v2.p;
			if (abs(min(a.x, b.x) - x0) < 0.5 && abs(max(a.x, b.x) - x1) < 0.5 && abs(min(a.y, b.y) - y0) < 0.5 && abs(max(a.y, b.y) - y1) < 0.5) return i;
		}
		return -1;
	}
	void Lay()
	{
		cam[0] = TexMan.CheckForTexture("RSQACM1", TexMan.Type_Any); cam[1] = TexMan.CheckForTexture("RSQACM2", TexMan.Type_Any);
		for (int i = 0; i < 4; i++) noise[i] = RSQAS_ArenaLook.Art(String.Format("RQBSTA%d", i));
		for (int k = 0; k < 2; k++)
		{
			Vector2 at; double f; [at, f] = Hung(k);
			Vector2 back = at - (cos(f), sin(f)) * 2, half = (abs(sin(f)), abs(cos(f))) * (WIDE * 0.5);
			wall[k] = Find(back.x - half.x, back.y - half.y, back.x + half.x, back.y + half.y);
			if (wall[k] >= 0)
			{
				Line l = level.Lines[wall[k]];
				l.sidedef[0].SetTextureXScale(Side.mid, 256 / WIDE); l.sidedef[0].SetTextureYScale(Side.mid, 144 / HIGH);
			}
			sheet[k] = RSQAS_ArenaSheet.Hang((at, 0), WIDE, 256, TOPZ, f);
			frame[k] = sheet[k].Pic(k ? "RQBFRM2" : "RQBFRM1", -12, -12, 0.8, 280, 168);
			if (frame[k]) frame[k].A_SetRenderStyle(1.0, STYLE_Translucent);
			tally[k] = sheet[k].Pic("RQBDOT", 6, 8, 1.1, 16, 16);
			if (tally[k]) tally[k].A_SetRenderStyle(1.0, STYLE_Translucent);
			shows[k] = 0; drawn[k] = 0;
		}
	}
	void Rid(int k)
	{
		for (int i = bit.Size() - 1; i >= 0; i--) if (bitOf[i] == k) { if (bit[i]) bit[i].Destroy(); bit.Delete(i); bitOf.Delete(i); }
		for (int i = k * 2; i < k * 2 + 2; i++) { if (pic[i]) pic[i].Wipe(); pic[i] = null; if (bar[i]) bar[i].Destroy(); }
		drawn[k] = 0;
	}
	void Wipe() { for (int k = 0; k < 2; k++) { Rid(k); Wear(k, noise[0]); if (frame[k]) frame[k].Destroy(); if (tally[k]) tally[k].Destroy(); } }
	bool Sees(RSQAS_ArenaToy t, int k)              // he is in the bar room and it is before him
	{
		Vector3 e = t.who.pos;
		Vector2 at; double f; [at, f] = Hung(k);
		Vector2 d = at - e.xy;
		if ((-d.x) * cos(f) + (-d.y) * sin(f) < 8 || d.Length() > 620) return false;                 // (behind it, or too far off to tell)
		if (d.Length() > 90 && abs(Actor.DeltaAngle(t.who.angle, atan2(d.y, d.x))) > 74) return false;
		return k ? e.y > 262 : e.x > 1100;
	}
	void Wear(int k, TextureID x)
	{
		if (!x.IsValid() || wall[k] < 0) return;
		Line l = level.Lines[wall[k]];
		l.sidedef[0].SetTexture(Side.mid, x);
	}
	void Slate(RSQAS_ArenaToy t, int k, int what)
	{
		if (what == drawn[k]) return;
		Rid(k);
		drawn[k] = what;
		double e = 0.35;
		if (what == 2 && down) pic[k * 2] = RSQAS_ArenaPic.OnSheet(sheet[k], down, downTier, downLook, 128, 134, 150, 112, 2, e, "Death");
		if (what != 1) return;
		for (int s = 0; s < 2; s++)
		{
			let m = t.mon[s];
			if (!m) continue;
			double cx = s ? 188 : 68;
			pic[k * 2 + s] = RSQAS_ArenaPic.OnSheet(sheet[k], m.GetClass(), t.tier[s], m.Translation, cx, 122, 96, 92, 2, e);
			sheet[k].Text(RSQAS_ArenaToy.Called(t.fam[s], t.tier[s]), s ? "L" : "P", cx, 14, 0, bit, 0.9, e + 0.2);
			let g = sheet[k].Pic("RQBBARK", cx - 50, 128, e + 0.1, 100, 7); if (g) bit.Push(g);
			while (bitOf.Size() < bit.Size()) bitOf.Push(k);
			bar[k * 2 + s] = sheet[k].Pic(s ? "RQBBARB" : "RQBBARR", cx - 50, 128, e + 0.2, 100, 7);
		}
	}
	void Step(RSQAS_ArenaToy t)
	{
		int live = t.Live(), now = level.maptime;
		let cv = CVar.FindCVar("rsqas_screens");
		bool on = live >= 1 && (!cv || cv.GetBool());
		for (int k = 0; k < 2; k++)
		{
			if (now % 4 == k || !on)
			{
				int got = on && cam[k].IsValid() && Sees(t, k) ? 1 : 0;
				if (got != shows[k]) { shows[k] = got; if (got) { Rid(k); Wear(k, cam[k]); } }
			}
			if (tally[k]) tally[k].bInvisible = live < 1;
			if (shows[k]) continue;
			if (now % 3 == 0) Wear(k, noise[(now / 3 + k) % 4]);
			Slate(t, k, live >= 1 && t.mon[0] && t.mon[1] ? 1 : down ? 2 : 0);
			for (int i = k * 2; i < k * 2 + 2; i++)
			{
				if (drawn[k] == 1 && bar[i])
				{
					double f = clamp(double(t.Now(i % 2)) / max(1, t.full[i % 2]), 0.0, 1.0);
					bar[i].bInvisible = f <= 0; bar[i].scale.x = max(0.001, 100 * f * sheet[k].k / 8);
				}
				if (!pic[i]) continue;
				if (drawn[k] == 1) pic[i].Step();
				else if (now % 6 == 0) { pic[i].Step(); if (pic[i].ended && now % 150 == 0) pic[i].Go(pic[i].Of("Death")); }        // the fall again, slowly, a still at a time
			}
		}
	}
	// RENDER-X1 (code read 2026-12-24): he has left the three rooms. A wall that still wore a camera's picture had the whole pit drawn again each frame, for nobody
	void Rest() { for (int k = 0; k < 2; k++) if (shows[k]) { shows[k] = 0; Wear(k, noise[k]); } }
	void Feed(RSQAS_ArenaSoul s, int n)                 // the camera's own part, only when its screen wears it
	{
		if (s && s.cam && shows[n]) TexMan.SetCameraToTexture(s.cam, n ? "RSQACM2" : "RSQACM1", s.fov);
	}
}

// ---- THE NEON OVER THE RING (and a star in its floor, and an arch round each gate): a ring of the thirteen tiers' colors turning one way, a star in it turning the other, and a light a tier going round under it. The
// brown one's tube has been out for years. It burns up when somebody is hit hard, and dies down again.
class RSQAS_ArenaNeon play
{
	Actor ring, star, mark, arch[2]; Actor orb[13];
	double flare;
	void Lay()
	{
		double x = RSQAS_ArenaToy.MIDX, y = RSQAS_ArenaToy.MIDY;
		ring = RSQAS_ArenaLook.Hang("RSQAS_ArenaFlat", "RQBRING", (x, y, 250), 1.05);
		star = RSQAS_ArenaLook.Hang("RSQAS_ArenaFlat", "RQBSTAR", (x, y, 260), 0.96);
		mark = RSQAS_ArenaLook.Hang("RSQAS_ArenaFlat", "RQBMARK", (x, y, RSQAS_ArenaToy.PITZ + 0.5), 0.83);
		for (int i = 0; i < 13; i++) orb[i] = RSQAS_ArenaLook.Hang("RSQAS_ArenaBit", String.Format("RQBORB%02d", i), (x, y, 200), i == 5 ? 0.12 : 0.34);
		for (int s = 0; s < 2; s++)                 // 384 by 300 dots, half a unit each; its opening is the gate's
		{
			double f = RSQAS_ArenaToy.Inward(s);
			Vector2 at = RSQAS_ArenaToy.GateAt(s) + (cos(f), sin(f)) * 1.5 - (-sin(f), cos(f)) * 96;
			arch[s] = RSQAS_ArenaLook.Hang("RSQAS_CardGlyph", s ? "RQBGATB" : "RQBGATR", (at, RSQAS_ArenaToy.PITZ + 133), 0.5);
			if (arch[s]) { arch[s].angle = f; arch[s].scale.y = 0.444; arch[s].A_SetRenderStyle(1.0, STYLE_Add); }
		}
	}
	void Step()
	{
		flare *= 0.96;
		double a = 0.62 + 0.38 * min(1.0, flare);
		if (ring) { ring.angle += 0.28; ring.alpha = a; }
		if (star) { star.angle -= 0.17; star.alpha = a * 0.9; }
		for (int i = 0; i < 13; i++)
		{
			if (!orb[i]) continue;
			double g = level.maptime * 0.6 + i * 360.0 / 13;
			orb[i].SetOrigin((RSQAS_ArenaToy.MIDX + cos(g) * 265, RSQAS_ArenaToy.MIDY + sin(g) * 205, 230 + 8 * sin(g * 3)), true);
		}
	}
	void Wipe() { if (ring) ring.Destroy(); if (star) star.Destroy(); if (mark) mark.Destroy(); for (int s = 0; s < 2; s++) if (arch[s]) arch[s].Destroy(); for (int i = 0; i < 13; i++) if (orb[i]) orb[i].Destroy(); }
}

class RSQAS_ArenaToy : RSQAS_Toy
{
	// (tools/arcade/room_arena.py: the window's middle, the ring's radius from there, its floor; and the place in it where they face off)
	const CX = 996.0; const CY = 20.0; const RINGR = 536.0; const PITZ = -40.0; const GATEDEEP = 30.0;
	const MIDX = 996.0; const MIDY = -215.0;
	const BOARDX = 522.0; const BOARDY = 37.0; const WIDE = 112.0; const BOARDTOP = 118.0;         // the board, on the bar's south wall, west of the window (his plan, 2026-12-24): 112 wide, and his 4 by 3
	const REDX = 608.0; const BLUEX = 632.0; const COASTY = 162.0; const COASTZ = 31.3; const HISY = 180.0;       // the coasters; HISY: the bartender's side of the counter

	const OPEN = 35 * 15; const SOON = 35 * 4; const LONGEST = 35 * 75; const REST = 35 * 8; const READOUT = 35 * 5;
	const MOST = 100; const CAP = 500;
	const EDGE = 0.08;                              // the house's part of a fair price
	const FAIR = 0.83;                              // a pair whose better one wins more often than this is not offered
	const TOOLONG = 45.0;                           // nor one that would take this many seconds
	const TOPTIER = 11;                             // Black and White are bosses: they call help, and there is none in there
	const FAMS = 11;
	const HOTFROM = 35 * 40; const HOTWIDE = 343.0; const HOTLEAST = 90.0;         // the ring of fire: when it lights, how wide, and how far in it comes
	const WALKS = 5.2;                              // units a tic, out of the gate

	enum EPhase { OVER, SETUP, BETS, WALK, FIGHT }
	int phase, clock, sub, tries;
	bool swapped, was[4];
	RSQAS_ArenaSheet sheet;
	Array<Actor> tPair, tHp, tStake, tGold, tLine, tBig;
	Actor bar[2], barBack[2];
	// the counter: the coasters, the coins on them, the winnings
	Actor pile[2], purseOut;
	int sweep, owed, owedT; double owedX;
	int tend, tendTill; Vector3 tendAt;         // for the bartender (bar.zs): 0 nothing, 1 a hand is on a coaster, 2 he sweeps the coins up, 3 he pays out; and where
	// the walk out, the cheer, the fire
	State stride[2]; int strides, quiet;
	Actor hot;
	RSQAS_ArenaPic face[2], fell;
	PlayerPawn who;
	Actor mon[2];
	int fam[2], want[2], tier[2], full[2], shownHp[2], num[2], den[2];
	int stake[2], staked, winnings, victor;
	int goldShown; String lineShown;
	Array<Actor> stray;
	RSQAS_ArenaStands stands; RSQAS_ArenaSoul soul[2]; RSQAS_ArenaScreens screens; RSQAS_ArenaNeon neon;
	int hurting, was10[2]; bool withHim;
	int champF, champT, champMan; Vector2 champB;                // the last winner: he is in the red corner until he is beaten (-1 nobody)
	Actor aura[2]; bool lit;                 // the two of them, lit up
	int man[2]; Vector2 build[2]; bool asked;   // who they are (cast.zs), -1 a stranger; how he is built; the evening's first pair has been taken

	// ---- FOR THE OTHER TOYS
	static RSQAS_ArenaToy Find()
	{
		let r = RSQAS_Toys(EventHandler.Find("RSQAS_Toys"));
		if (!r || !r.up) return null;
		for (int i = 0; i < r.toys.Size(); i++) { let a = RSQAS_ArenaToy(r.toys[i]); if (a) return a; }
		return null;
	}
	int Live() { return phase == BETS ? 1 : phase == WALK || phase == FIGHT ? 2 : phase == OVER && clock > REST - READOUT ? 3 : 0; }
	int Won() { return victor; }                // the last fight's; none once the next pair comes in

	// ---- THE RING
	static clearscope String ColorName(int t)
	{
		static const String C[] = { "", "COMMON", "GREEN", "BLUE", "PURPLE", "CYAN", "BROWN", "YELLOW", "FIREBLU", "GRAY", "RED", "ABYSS", "BLACK", "WHITE" };
		return C[clamp(t, 0, 13)];
	}
	static bool InRing(Vector2 p, double r)         // inside a half octagon this big, laid as the ring is
	{
		if (p.y > CY) return false;
		for (int i = 0; i < 4; i++) { double a = 202.5 + 45 * i; if ((p.x - CX) * cos(a) + (p.y - CY) * sin(a) > r * 0.92388) return false; }
		return true;
	}
	static double Inward(int s) { return s ? 157.5 : 22.5; }        // the way out of gate s, 0 red in the west, 1 blue in the east
	static Vector2 GateAt(int s) { double a = Inward(s); return (CX, CY) - (cos(a), sin(a)) * (RINGR * 0.92388); }

	// ---- THE FIGHTERS
	static String Kind(int f)
	{
		static const String K[] = { "ZombieMan", "ShotgunGuy", "ChaingunGuy", "DoomImp", "Demon", "Cacodemon", "HellKnight", "BaronOfHell", "Revenant", "Fatso", "Arachnotron" };
		return K[clamp(f, 0, FAMS - 1)];
	}
	static String Called(int f, int t)
	{
		static const String NAMES[] = { "TROOPER", "SERGEANT", "GUNNER", "IMP", "PINKY", "CACO", "KNIGHT", "BARON", "REVENANT", "MANCUBUS", "SPIDER" };
		static const String COLOUR[] = { "", "COMMON", "GREEN", "BLUE", "PURPLE", "CYAN", "BROWN", "YELLOW", "FIREBLU", "GRAY", "RED", "ABYSS", "BLACK", "WHITE" };
		t = clamp(t, 0, 13);
		f = clamp(f, 0, FAMS - 1);
		if (t < 1) return NAMES[f];
		return String.Format("%s %s", COLOUR[t], NAMES[f]);
	}
	// ---- HOW GOOD IS IT: about how much it does to the other in a second in a pit this size, by kind, and the tier's more (RSQ Monsters' own curve, RS_BDTierData.Dmg)
	static double Hurts(int f, int t)
	{
		static const double D[] = { 3.0, 12.0, 22.0, 7.0, 14.0, 14.0, 16.0, 16.0, 20.0, 30.0, 40.0 };
		static const double M[] = { 1.0, 1.0, 1.11, 1.32, 1.36, 1.47, 1.51, 1.56, 1.61, 1.65, 1.83, 2.35, 2.7, 3.06 };
		return D[clamp(f, 0, FAMS - 1)] * M[clamp(t, 0, 13)];
	}
	static double Has(int f, int t)             // its health before it stands there, to pick by
	{
		static const double M[] = { 1.0, 1.0, 1.2, 1.4, 1.65, 1.75, 2.1, 2.25, 2.4, 2.7, 2.9, 3.6, 4.5, 5.4 };
		String k = Kind(f);
		class<Actor> c = k;
		return (c ? GetDefaultByType(c).health : 100) * M[clamp(t, 0, 13)];
	}
	// how often the first beats the second
	static double Beats(double hpA, double hurtA, double hpB, double hurtB)
	{
		double r = (hpA * hurtA) / max(1.0, hpB * hurtB);
		return r / (1.0 + r);
	}
	static double Seconds(double hpA, double hurtA, double hpB, double hurtB) { return min(hpB / hurtA, hpA / hurtB); }
	// what is paid, 6 TO 5 to 8 TO 1: the best that leaves the house its part
	static int, int Odds(double p)
	{
		static const int N[] = { 6, 4, 3, 5, 2, 7, 5, 3, 7, 4, 9, 5, 6, 7, 8 };
		static const int D[] = { 5, 3, 2, 3, 1, 3, 2, 1, 2, 1, 2, 1, 1, 1, 1 };
		int best = 0;
		for (int i = 1; i < N.Size(); i++) if (double(N[i]) / D[i] <= (1.0 - EDGE) / max(0.01, p)) best = i;
		return N[best], D[best];
	}

	static Service Ask(String nm) { return RSQAS_Toy.Svc(nm); }
	static Service Tiers() { return Ask("RSQMN_RosterService"); }
	// his gold; -1 without RSQ Score
	int Gold() { let s = Ask("RS_ScoreService"); return s && who ? s.GetInt("gold", "", 0, 0, who) : -1; }
	// exactly so much: RSQ Score adds Rank's part to all gold that comes in, and here that would turn the house's edge round, so what is over goes back
	void Give(int n)
	{
		let s = Ask("RS_ScoreService");
		int had = Gold();
		if (n < 1 || !s || had < 0) return;
		int now = s.GetInt("gold.add", "PLACE YOUR BETS", n, 0, who);
		if (now > had + n) s.GetInt("gold.spend", "PLACE YOUR BETS", now - had - n, 0, who);
	}
	static String Comma(int n) { return n < 1000 ? String.Format("%d", n) : String.Format("%d,%03d", n / 1000, n % 1000); }

	// two that make a fight. Never two of a kind; no Pinky under a Caco, which it cannot always reach
	bool Suits()
	{
		if (fam[0] == fam[1] || (fam[0] == 4 && fam[1] == 5) || (fam[0] == 5 && fam[1] == 4)) return false;
		double a = Has(fam[0], want[0]), b = Has(fam[1], want[1]), da = Hurts(fam[0], want[0]), db = Hurts(fam[1], want[1]);
		double p = Beats(a, da, b, db);
		return max(p, 1 - p) <= FAIR - 0.01 && Seconds(a, da, b, db) <= TOOLONG;
	}
	void Pick()
	{
		bool tiered = Tiers() != null;
		Array<int> there;
		for (int f = 0; f < FAMS; f++) { TextureID x = RSQAS_Toy.ItemPic(Kind(f)); if (x.IsValid()) there.Push(f); }       // (Doom 1 has no pictures of Doom 2's)
		if (there.Size() < 2) { there.Clear(); there.Push(0); there.Push(3); }
		// THE RETURNING CHAMP (owner 02:29): who won the last one stands in the red corner, and somebody new comes for him. A visit's first is whoever won last time
		if (champF < 0 && !asked)
		{
			let c = RSQAS_Cast.Tonight();
			let p = c ? RSQAS_Cast.Him(c.wasUp) : null;
			for (int f = 0; p && f < there.Size(); f++)
				if (Kind(there[f]) ~== p.kind && p.tier <= TOPTIER) { champF = there[f]; champT = p.tier; champMan = p.id; champB = (p.wide, p.high); }
		}
		if (champF >= 0)
		{
			fam[0] = champF; want[0] = tiered ? clamp(champT, 1, TOPTIER) : 0; man[0] = champMan; build[0] = champB;
			for (int n = 0; n < 40; n++)
			{
				RSQAS_Cast.NextFight();
				asked = true;
				let me = RSQAS_Cast.Him(champMan); if (me) me.place = RSQAS_Cast.RING;          // (nobody else calls him away)
				for (int s = 0; s < 2; s++)
				{
					let p = RSQAS_Cast.Who(RSQAS_Cast.RING, s);
					int f = 0;
					while (p && f < FAMS && !(Kind(f) ~== p.kind)) f++;
					if (!p || f >= FAMS || p.id == champMan) continue;
					man[1] = p.id; fam[1] = f; want[1] = tiered ? clamp(p.tier, 1, TOPTIER) : 0; build[1] = (p.wide, p.high);
					if (Suits()) return;
				}
			}
			man[1] = -1; build[1] = (1, 1);
			for (int n = 0; n < 100; n++)
			{
				fam[1] = there[Random[rsqastoy](0, there.Size() - 1)]; want[1] = tiered ? Random[rsqastoy](1, TOPTIER) : 0;
				if (Suits()) return;
			}
			champF = -1;                            // nobody is a match for him: he is done, and two new ones come
		}
		// THE REGULARS FIRST (owner 01:52: "we will need a way to randomize the crowd, the fights ... maybe out of a set combination or something"): two of tonight's
		// people (cast.zs), another two until they suit each other
		for (int n = 0; n < 40; n++)
		{
			if (asked) RSQAS_Cast.NextFight();
			asked = true;
			bool both = true;
			for (int s = 0; s < 2; s++)
			{
				man[s] = -1; build[s] = (1, 1);
				let p = RSQAS_Cast.Who(RSQAS_Cast.RING, s);
				int f = 0;
				while (p && f < FAMS && !(Kind(f) ~== p.kind)) f++;
				if (!p || f >= FAMS) { both = false; continue; }
				man[s] = p.id; fam[s] = f; want[s] = tiered ? clamp(p.tier, 1, TOPTIER) : 0; build[s] = (p.wide, p.high);
			}
			if (both && Suits()) return;
		}
		man[0] = -1; man[1] = -1; build[0] = (1, 1); build[1] = (1, 1);          // nobody: strangers
		for (int n = 0; n < 200; n++)
		{
			for (int s = 0; s < 2; s++) { fam[s] = there[Random[rsqastoy](0, there.Size() - 1)]; want[s] = tiered ? Random[rsqastoy](1, TOPTIER) : 0; }
			if (Suits()) return;
		}
		fam[0] = there[0]; fam[1] = there[1]; want[0] = want[1] = tiered ? 1 : 0;
	}

	// where it waits: as far back in its gate as it fits; and where it stands to face the other
	Vector3 Corner(int s, double r) { double a = Inward(s); return (GateAt(s) + (cos(a), sin(a)) * (r * 1.31 + 2 - GATEDEEP), PITZ); }
	Vector3 Mark(int s, Actor a) { return (MIDX + (s ? 1 : -1) * (62 + a.radius), MIDY, PITZ + (a.bFloat || a.bNoGravity ? 18 : 0)); }
	Actor Enter(int s, String what)
	{
		class<Actor> c = what;
		if (!c) return null;
		let a = Actor.Spawn(c, Corner(s, GetDefaultByType(c).radius), NO_REPLACE);
		if (!a) return null;
		a.ClearCounters();                          // off the map's count
		a.bBUDDHA = true;                           // it loses; it does not die
		a.Species = s ? 'RSQAS_Blue' : 'RSQAS_Red'; // two of the game's kinds may be of one species, and would not hurt each other
		a.bNOINFIGHTING = false; a.bNOTARGET = false; a.bNEVERTARGET = false; a.bFRIENDLY = false;
		a.angle = Inward(s);
		return a;
	}
	// RSQ Monsters gives a tier in one of two ways: Colorful Hell's set has a class for each; any other set's monster is given it where it stands
	void Bring()
	{
		let sv = Tiers();
		let cv = CVar.FindCVar("rsq_monster_set");
		bool own = sv && cv && cv.GetInt() == 3;
		swapped = own;
		for (int s = 0; s < 2; s++)
		{
			String k = Kind(fam[s]), n = "";
			if (own) n = sv.GetString("set.class", k, 3, want[s]);
			if (n == "")
			{
				class<Actor> c = k, r;
				if (c) r = Actor.GetReplacement(c);         // what the loaded monster mod makes of it, when that is a monster and no draw of lots
				class<RandomSpawner> lots;
				if (r) lots = (class<RandomSpawner>)(r);
				if (r && !lots && GetDefaultByType(r).bIsMonster) k = r.GetClassName();
				n = k;
			}
			mon[s] = Enter(s, n);
		}
	}
	int TierNow(int s) { let sv = Tiers(); return sv && mon[s] ? sv.GetInt("tier", "", 0, 0, mon[s]) : 0; }

	void Ready()
	{
		sub++;
		let sv = Tiers();
		if (sub == 1) { Bring(); return; }
		if (sub == 4 && sv && !swapped)             // (its kit comes with its first tic)
			for (int s = 0; s < 2; s++) for (int i = 0; i < 10 && mon[s] && TierNow(s) > 0 && TierNow(s) != want[s]; i++) sv.GetInt("retier", "", want[s], 1.0, mon[s]);
		if (sub == 6 && sv && !swapped)             // the tiers of the other sets are switched off: Colorful Hell's body then
		{
			bool again = false;
			for (int s = 0; s < 2; s++)
			{
				if (!mon[s] || TierNow(s) > 0) continue;
				let a = Enter(s, sv.GetString("set.class", Kind(fam[s]), 3, want[s]));
				if (!a) continue;
				mon[s].Destroy(); mon[s] = a; again = true;
			}
			swapped = true;
			if (again) { sub = 2; return; }
		}
		if (sub < 9) return;
		if (!mon[0] || !mon[1] || mon[0].health < 2 || mon[1].health < 2) { Clear(); phase = OVER; clock = 35 * 3; return; }
		for (int s = 0; s < 2; s++) { tier[s] = max(0, TierNow(s)); full[s] = mon[s].health; }
		double da = Hurts(fam[0], tier[0]), db = Hurts(fam[1], tier[1]), p = Beats(full[0], da, full[1], db);
		if (tries < 10 && (max(p, 1 - p) > FAIR || Seconds(full[0], da, full[1], db) > TOOLONG * 1.3)) { tries++; Clear(); sub = 0; Pick(); return; }
		int up, under;
		[up, under] = Odds(p); num[0] = up; den[0] = under;
		[up, under] = Odds(1 - p); num[1] = up; den[1] = under;
		for (int s = 0; s < 2; s++) { mon[s].target = null; mon[s].SetOrigin(Corner(s, mon[s].radius), false); mon[s].angle = Inward(s); mon[s].vel = (0, 0, 0); mon[s].Deactivate(null); }
		for (int s = 0; s < 2; s++) mon[s].scale = (mon[s].scale.x * build[s].x, mon[s].scale.y * build[s].y);
		// both of them are twice themselves tonight (owner 02:29: "maybe both monsters go boosed legendary champion to make it spicy"): the odds stay what they were
		for (int s = 0; s < 2; s++)
		{
			mon[s].health *= 2; mon[s].StartHealth = mon[s].health; full[s] = mon[s].health;
			mon[s].DamageMultiply *= 2.0; mon[s].Speed *= 1.2;
		}
		lit = false;
		stake[0] = stake[1] = staked = 0;
		phase = BETS; clock = OPEN;
		Show(); Stakes();
	}

	// ---- THE BOARD
	double BoxX(int s) { return s ? 340 : 26; }
	double Middle(int s) { return s ? 486 : 149; }
	void Rid(Array<Actor> a) { for (int i = 0; i < a.Size(); i++) if (a[i]) a[i].Destroy(); a.Clear(); }
	void Show()
	{
		Rid(tPair); Rid(tBig);
		for (int s = 0; s < 2; s++)
		{
			sheet.Text(Called(fam[s], tier[s]), s ? "M" : "N", BoxX(s), 373, -1, tPair);
			sheet.Text(s ? "CHALLENGER" : "RETURNING CHAMP", s ? "L" : "P", BoxX(s), 394, -1, tPair);
			if (face[s]) face[s].Wipe();
			face[s] = RSQAS_ArenaPic.OnSheet(sheet, mon[s].GetClass(), tier[s], mon[s].Translation, Middle(s), 348, 215, 245, 3);
			shownHp[s] = -1;
		}
		Health(); Pays(); Fill();
		if (stands) stands.Choose();
	}
	void Health()
	{
		int a = Now(0), b = Now(1);
		if (a == shownHp[0] && b == shownHp[1]) return;
		shownHp[0] = a; shownHp[1] = b;
		Rid(tHp);
		for (int s = 0; s < 2; s++) sheet.Text(String.Format("%s HP", Comma(shownHp[s])), "W", BoxX(s), 410, -1, tHp);
	}
	int Now(int s) { return mon[s] && mon[s].health > 1 ? mon[s].health : 0; }
	Array<Actor> tPays;
	void Pays()
	{
		Rid(tPays);
		for (int s = 0; s < 2; s++) sheet.Text(stake[s] > 0 && phase == BETS ? String.Format("PAYS %dG", Pay(s)) : String.Format("PAYS %d TO %d", num[s], den[s]), "Y", BoxX(s), 422, -1, tPays);
	}
	void Bars()                                 // where PAYS stood, while they fight
	{
		Rid(tPays);
		for (int s = 0; s < 2; s++)
		{
			barBack[s] = sheet.Pic("RQBBARK", BoxX(s), 421, 1.2, 200, 9);
			bar[s] = sheet.Pic(s ? "RQBBARB" : "RQBBARR", BoxX(s), 421, 1.5, 200, 9);
		}
		Fill();
	}
	void Fill()
	{
		for (int i = 0; i < 2; i++)
		{
			if (!bar[i]) continue;
			double f = clamp(double(Now(i)) / max(1, full[i]), 0.0, 1.0);
			bar[i].bInvisible = f <= 0;
			bar[i].scale.x = max(0.001, 200 * sheet.k * f / 8);
		}
	}
	void NoBars() { for (int i = 0; i < 2; i++) { if (bar[i]) bar[i].Destroy(); if (barBack[i]) barBack[i].Destroy(); } }
	void Tell(String l)                         // the last line, at the right
	{
		if (l == lineShown) return;
		lineShown = l;
		Rid(tLine);
		sheet.Text(l, "R", 624, 464, 1, tLine);
	}
	void Purse(bool now = false)
	{
		int g = Gold();
		int left = g < 0 ? -1 : max(0, g - (phase == BETS ? stake[0] + stake[1] : 0));
		if (left == goldShown && !now) return;
		goldShown = left;
		Rid(tGold);
		String g2 = left < 0 ? "FREE BETS" : String.Format("GOLD %s", Comma(left));
		sheet.Text(g2, "D", 16, 446, -1, tGold);
	}
	void Stakes()
	{
		Rid(tStake);
		for (int s = 0; s < 2; s++)
		{
			sheet.Text(String.Format("%dG", stake[s]), "S", BoxX(s) + 238, 406, 0, tStake);
			if (phase == BETS) pile[s] = Coins(pile[s], stake[s], (s ? BLUEX : REDX, COASTY, COASTZ));
		}
		Purse();
	}
	// coins on the counter, more for more gold; none for none
	Actor Coins(Actor p, int gold, Vector3 at)
	{
		if (gold < 1) { if (p) p.Destroy(); return null; }
		int n = gold <= 25 ? 1 : gold <= 50 ? 2 : gold <= 120 ? 3 : gold <= 250 ? 4 : 5;
		if (!p) p = Actor.Spawn("RSQAS_ToyPic", at, NO_REPLACE);
		if (p) { p.picnum = RSQAS_ArenaLook.Art(String.Format("RQBPIL%d", n)); p.scale = (0.105, 0.105 / level.pixelstretch); p.SetOrigin(at, false); }
		return p;
	}
	void Attend(int what, Vector3 at, int tics) { tend = what; tendAt = at; tendTill = level.maptime + tics; }
	// the counter's own things, every tic: the coins swept up, the winnings pushed over and taken
	void Counter(RSQAS_ToyHands h)
	{
		if (tend && level.maptime > tendTill) tend = 0;
		if (sweep > 0)
		{
			sweep--;
			Vector3 his = ((REDX + BLUEX) * 0.5, HISY, COASTZ);
			for (int s = 0; s < 2; s++)
			{
				if (!pile[s]) continue;
				if (sweep < 38) pile[s].SetOrigin(pile[s].pos + (his - pile[s].pos) * 0.12, true);
				if (sweep == 0) { pile[s].Destroy(); pile[s] = null; }
			}
		}
		if (owed < 1) return;
		owedT++;
		Vector3 to = (owedX, COASTY, COASTZ);
		if (owedT == 30) { purseOut = Coins(purseOut, owed, (owedX, HISY, COASTZ)); if (purseOut) Say("rsqas/register_ching", purseOut); }
		if (purseOut && owedT > 30) purseOut.SetOrigin(purseOut.pos + (to - purseOut.pos) * 0.14, true);
		if (owedT < 60) return;
		bool taken = owedT > 35 * 6;
		for (int i = 0; i < 2; i++)
		{
			if (h.Off(i, to + (0, 0, 1.5)) > (h.vr ? 5.5 : 4.5)) continue;
			if (h.vr || h.press[i]) taken = true;
		}
		if (taken) Collect();
	}
	void Collect()
	{
		if (owed > 0) { Give(owed); if (purseOut) Say("rsqas/claw_win", purseOut); }
		owed = 0;
		if (purseOut) purseOut.Destroy();
		purseOut = null;
		if (tend == 3) tend = 0;
	}
	int Pay(int s) { return stake[s] * num[s] / max(1, den[s]); }
	bool Shut() { return winnings >= CAP; }

	// ---- THE BETS
	void Bet(int s)
	{
		if (Shut()) return;
		int next = stake[s] == 0 ? 25 : stake[s] == 25 ? 50 : stake[s] == 50 ? MOST : 0;
		int g = Gold();
		if (g >= 0 && next + stake[1 - s] > g) next = 0;                        // no more than he has
		if (next == stake[s]) return;
		stake[s] = next;
		if (stake[0] + stake[1] > 0) clock = SOON + 34; else clock = max(clock, 35 * 8);          // money is down: they come out a few seconds after the last touch
		Say("rsqas/coin_drop");
		Stakes(); Pays();
	}
	void Close()
	{
		staked = 0;
		int laid = stake[0] + stake[1];
		if (laid > 0 && Gold() >= 0)
		{
			if (Ask("RS_ScoreService").GetInt("gold.spend", "PLACE YOUR BETS", laid, 0, who) < 0) laid = stake[0] = stake[1] = 0;
			staked = laid;
		}
		if (laid > 0) { sweep = 45; Attend(2, ((REDX + BLUEX) * 0.5, COASTY, COASTZ), 60); }
		phase = WALK; sub = 0; strides = 0; stride[0] = null; stride[1] = null;
		Stakes(); Bars();
		Tell("");
		for (int s = 0; s < 2; s++) mon[s].A_StartSound(mon[s].SeeSound, CHAN_VOICE);
		if (stands) { stands.Roar(0, 45, 20); stands.Roar(1, 45, 20); }
	}

	// ---- THE WALK OUT: they come out of their gates and face each other over the star. They are asleep still (dormant); it is we who move them and turn their pages
	void TurnPage(int s, bool cheer)
	{
		let a = mon[s];
		if (!a) return;
		State first;
		if (cheer) { first = a.FindState("Missile"); if (!first) first = a.FindState("Melee"); }
		if (!first) first = a.FindState("See");
		State n = first;
		if (stride[s]) n = stride[s].NextState;
		for (int i = 0; i < 8 && n && n.Tics == 0; i++) n = n.NextState;
		if (!n) n = first;
		if (!n) return;
		stride[s] = n;
		a.SetState(n, true);                        // (the picture only: nothing it does in that frame is done)
		a.tics = -1;
	}
	void WalkOut()
	{
		sub++;
		if (!mon[0] || !mon[1]) { Leave(); phase = OVER; clock = 35 * 3; Stakes(); return; }
		bool there = true;
		for (int s = 0; s < 2; s++)
		{
			let a = mon[s];
			Vector3 to = Mark(s, a), d = to - a.pos;
			double l = d.Length(), looks = s ? 180 : 0;
			if (l > WALKS) { there = false; looks = atan2(d.y, d.x); a.SetOrigin(a.pos + d * (WALKS / l), true); }
			else a.SetOrigin(to, true);
			a.angle += clamp(Actor.DeltaAngle(a.angle, looks), -9, 9);
			if (sub % 5 == s * 2 && l > WALKS) TurnPage(s, false);
		}
		if (there) strides++;
		if ((strides > 14 || sub > 35 * 9) && !lit) Legend();
		if (lit) Auras();
		if (strides > 58 || sub > 35 * 11) Begin();         // a breath, eye to eye
	}
	// THEY LIGHT UP: eye to eye over the star, both go legendary, and the place goes with them
	void Legend()
	{
		lit = true;
		for (int s = 0; s < 2; s++)
		{
			let a = mon[s];
			if (!a) continue;
			a.scale *= 1.15;
			a.A_AttachLight('RSQAS_Legend', DynamicLight.PulseLight, s ? color(90, 170, 255) : color(255, 150, 40), 72, 112, 0, (0, 0, 30), 0.6);
			aura[s] = RSQAS_ArenaLook.Hang("RSQAS_ArenaFlat", "RQBHOT", (a.pos.xy, PITZ + 1.5), 1);
			if (aura[s]) aura[s].scale = ((a.radius + 14) / 214, (a.radius + 14) / 214);
			a.A_StartSound(a.SeeSound, CHAN_VOICE, 0, 1.0, 0.5);
			TurnPage(s, true);
			for (int i = 0; i < 36; i++)
				a.A_SpawnParticle(i % 2 ? 0xFFF0A0 : s ? 0x50A0FF : 0xFF7020, SPF_FULLBRIGHT, 30, 7, i * 10, 6, 0, frandom[rsqasfx](4, 30), cos(i * 10.0) * 5, sin(i * 10.0) * 5, frandom[rsqasfx](0, 2));
		}
		if (neon) neon.flare = 3;
		if (stands) { stands.Roar(0, 100, 50); stands.Roar(1, 100, 50); }
	}
	void Auras()
	{
		for (int s = 0; s < 2; s++)
		{
			let a = mon[s];
			if (!a) { if (aura[s]) aura[s].Destroy(); aura[s] = null; continue; }
			if (aura[s]) { aura[s].SetOrigin((a.pos.xy, PITZ + 1.5), true); aura[s].angle += s ? -4 : 4; }
			for (int i = 0; i < 2; i++)
				a.A_SpawnParticle(random[rsqasfx](0, 2) ? (s ? 0x50A0FF : 0xFF8A28) : 0xFFF0A0, SPF_FULLBRIGHT, 24, 5, 0, frandom[rsqasfx](-a.radius, a.radius), frandom[rsqasfx](-a.radius, a.radius), frandom[rsqasfx](0, a.height * 0.6), 0, 0, 1.8);
		}
	}
	void Begin()
	{
		phase = FIGHT; clock = LONGEST; quiet = 0;
		int id[2];
		for (int s = 0; s < 2; s++) { id[s] = level.FindUniqueTid(31400); mon[s].ChangeTid(id[s]); }
		for (int s = 0; s < 2; s++)
		{
			mon[s].vel = (0, 0, 0);
			mon[s].Activate(null);
			mon[s].A_CallSpecial(177, id[s], id[1 - s], 6);                     // Thing_Hate: that one only, and no player whatever he does
			mon[s].target = mon[1 - s];
			mon[s].SetStateLabel("See");
		}
		was10[0] = full[0]; was10[1] = full[1]; hurting = 0;
		sheet.Text("FIGHT!", "T", 320, 292, 0, tBig, 1, 2.2);
		Bell();
	}
	void Bell() { Say("rsqas/bell", neon ? neon.star : null); }

	// ---- THE FIGHT
	void Fighting()
	{
		int t = LONGEST - clock;
		Auras();
		if (t == 50) Rid(tBig);
		if (t == 9 || t == 18) Bell();
		bool out0 = !mon[0] || mon[0].health <= 1, out1 = !mon[1] || mon[1].health <= 1;
		if (t % 3 == 0 || out0 || out1) Fill();
		if (t % 7 == 0 || out0 || out1) Health();
		if (t % 10 == 0 && stands)                  // what was done in the last third of a second, and who feels it
			for (int s = 0; s < 2; s++)
			{
				int lost = was10[s] - Now(s);
				was10[s] = Now(s);
				if (lost <= 0) continue;
				quiet = 0;
				if (lost * 40 > full[s]) hurting = s;
				if (lost * 9 < full[s]) continue;
				stands.Roar(1 - s, clamp(30 + lost * 200 / max(1, full[s]), 30, 90), 24);
				if (neon) neon.flare = 1.4;
			}
		if (out0 || out1) { End(out0 && out1 ? -1 : out0 ? 1 : 0, true); return; }
		for (int s = 0; s < 2; s++)
		{
			let a = mon[s], b = mon[1 - s];
			if (a.target != b) a.target = b;
			if (a.bFRIENDLY) a.bFRIENDLY = false;
			if (t % 35 == 0 && a.InStateSequence(a.CurState, a.SpawnState)) a.SetStateLabel("See");
			// one that stepped through the wall, as some tiers do, is put back in the middle
			if (!InRing(a.pos.xy, RINGR + 6)) { a.SetOrigin(Mark(s, a), false); a.vel = (0, 0, 0); }
			// eight seconds without a scratch: the ring is wide, so they are sent at each other
			if (quiet > 280)
			{
				Vector2 d = b.pos.xy - a.pos.xy;
				double far = d.Length();
				if (far > a.radius + b.radius + 30) { a.vel.x += d.x * 1.1 / far; a.vel.y += d.y * 1.1 / far; }
				if (quiet % 35 == 0) a.SetStateLabel("See");
			}
		}
		if (++quiet > 480) quiet = 0;
		Fire(t);
		if (--clock > 0) return;
		double l = double(mon[0].health) / full[0], r = double(mon[1].health) / full[1];          // the bell again: who has more of itself left
		End(l == r ? -1 : l > r ? 0 : 1, false);
	}
	// THE RING OF FIRE: after 40 seconds it lights on the floor and comes in, and burns whoever is outside of it
	void Fire(int t)
	{
		if (t < HOTFROM) return;
		if (!hot)
		{
			hot = RSQAS_ArenaLook.Hang("RSQAS_ArenaFlat", "RQBHOT", (MIDX, MIDY, PITZ + 1), 1);
			if (hot) hot.alpha = 0;
			Bell();
		}
		double across = max(HOTLEAST, HOTWIDE - (t - HOTFROM) * 0.36);
		if (hot) { hot.scale = (across / 214, across / 214); hot.alpha = min(0.95, hot.alpha + 0.03); hot.angle += 0.8; }
		if (t % 18) return;
		for (int s = 0; s < 2; s++)
		{
			let a = mon[s];
			if (!a || (a.pos.xy - (MIDX, MIDY)).Length() - a.radius * 0.5 < across) continue;
			a.DamageMobj(null, null, max(1, full[s] / 45), 'Fire', DMG_NO_PAIN);
			for (int i = 0; i < 6; i++) a.A_SpawnParticle(0xFF7828, SPF_FULLBRIGHT, 20, 5, 0, frandom[rsqasfx](-a.radius, a.radius), frandom[rsqasfx](-a.radius, a.radius), 2, 0, 0, 1.4);
		}
	}
	// w: 0 red, 1 blue, -1 neither
	void End(int w, bool down)
	{
		int laid = stake[0] + stake[1], back = w < 0 ? laid : Pay(w);
		if (staked > 0)
		{
			if (back > laid) back = min(back, laid + max(0, CAP - winnings));
			winnings += max(0, back - laid);
			// it comes over the counter (Counter)
			owed = back; owedT = 0; owedX = w < 0 ? (REDX + BLUEX) * 0.5 : w ? BLUEX : REDX;
			if (owed > 0) Attend(3, (owedX, COASTY, COASTZ), 35 * 6);
		}
		staked = 0;
		Rid(tBig);
		victor = w;
		if (w == 1) { let was1 = RSQAS_Cast.Him(champMan); if (was1) was1.place = -1; }
		if (w >= 0) { champF = fam[w]; champT = want[w]; champMan = man[w]; champB = build[w]; }          // he stays for the next one
		for (int s = 0; s < 2 && w >= 0; s++) if (man[s] >= 0) RSQAS_Cast.Result(man[s], s == w ? RSQAS_Cast.FIGHT_WON : RSQAS_Cast.FIGHT_LOST);
		if (stands) { if (w >= 0) stands.Roar(w, 100, 35 * 4); else { stands.Roar(0, 40, 35); stands.Roar(1, 40, 35); } }
		if (neon) neon.flare = 3;
		if (w >= 0) sheet.Text("WINNER", "T", Middle(w), 300, 0, tBig, 1, 2.2);
		else sheet.Text("DRAW", "T", 320, 292, 0, tBig, 1, 2.2);
		for (int s = 0; s < 2; s++)
		{
			let a = mon[s];
			if (!a) continue;
			a.target = null; a.vel = (0, 0, 0);
			if (down && s != w && a.health > 0)             // it goes down
			{
				if (fell) fell.Wipe();
				if (screens) { screens.down = a.GetClass(); screens.downTier = tier[s]; screens.downLook = a.Translation; for (int k = 0; k < 2; k++) screens.Rid(k); }
				fell = RSQAS_ArenaPic.Fall(a, tier[s]);
				if (fell.mo) fell.mo.A_StartSound(a.DeathSound, CHAN_VOICE);
				if (face[s]) face[s].Go(face[s].Of("Death"));
				a.Destroy(); mon[s] = null;
			}
			else if (a.health > 0) { a.Deactivate(null); stride[s] = null; }      // the winner stays, for his cheer (Step)
		}
		Bell();
		if (hot) hot.Destroy();
		hot = null; strides = 0;
		phase = OVER; clock = REST;
		told = back > 0 && Gold() >= 0 ? String.Format("PAID %dG", back) : "";
		if (Shut()) told = told == "" ? "HOUSE LIMIT" : told .. "  HOUSE LIMIT";
		Purse();
	}
	String told;

	// ---- NOTHING STAYS
	static bool Inside(Vector3 p) { return p.y < CY && p.z < 420 && InRing(p.xy, RINGR + 36); }          // the ring and its gates
	// something new in there (RSQAS_ArenaGuard): what a fighter calls in or drops goes at once, off the map's count
	void Newborn(Actor a)
	{
		if (phase == OVER || !a || a == mon[0] || a == mon[1] || a is "RSQAS_Glyph" || !Inside(a.pos)) return;
		let v = Inventory(a);
		if (v ? v.Owner != null : !(a.bIsMonster && a.bCountKill)) return;
		a.ClearCounters();
		stray.Push(a);
	}
	void Clear()
	{
		for (int s = 0; s < 2; s++) { if (mon[s]) mon[s].Destroy(); mon[s] = null; if (face[s]) face[s].Wipe(); face[s] = null; }
		if (fell) fell.Wipe(); fell = null;
		if (hot) hot.Destroy();
		hot = null;
		for (int s = 0; s < 2; s++) { if (aura[s]) aura[s].Destroy(); aura[s] = null; }
		lit = false;
		NoBars();
		Rid(tPair); Rid(tHp); Rid(tPays); Rid(tBig); Rid(stray);
		stake[0] = stake[1] = staked = 0;
		victor = -1;
		// and every shot, body and thing left in the pit
		Array<Actor> gone;
		let it = ThinkerIterator.Create("Actor");
		Actor a;
		while (a = Actor(it.Next()))
		{
			if (a.player || a is "RSQAS_Glyph" || !Inside(a.pos)) continue;
			let v = Inventory(a);
			if (v ? v.Owner == null : (a.bMissile || a.bIsMonster)) gone.Push(a);
		}
		for (int i = 0; i < gone.Size(); i++) if (gone[i]) { gone[i].ClearCounters(); gone[i].Destroy(); }
	}
	// he leaves in the middle of it, or a game saved in the middle of it is loaded: his stake comes back
	void Leave()
	{
		if (staked > 0) Give(staked);
		staked = 0; sweep = 0;
		for (int s = 0; s < 2; s++) { if (pile[s]) pile[s].Destroy(); pile[s] = null; }
		Collect();
		Clear();
	}

	override void Lay()
	{
		// (the first thing laid is where the sounds come from)
		sheet = RSQAS_ArenaSheet.Hang((BOARDX, BOARDY, 0), WIDE, 640, BOARDTOP, 90);
		let g = sheet.Pic("RQBOARD", 0, 0, 0.3, 640, 480); if (g) all.Push(g);
		g = sheet.Pic("RQBVS", 316 - 65.5, 170, 1.8, 131, 66); if (g) all.Push(g);
		for (int s = 0; s < 2; s++)
		{
			g = RSQAS_ArenaLook.Hang("RSQAS_ArenaCoaster", s ? "RQBCOAB" : "RQBCOAR", (s ? BLUEX : REDX, COASTY, COASTZ), 0.138);
			if (g) all.Push(g);
			was[s * 2] = true; was[s * 2 + 1] = true;
		}
		g = sheet.Pic("RQBDIRT", 0, 0, 2.6, 640, 480);              // the years on it (owner 00:30: "they've been in a dirty pocket dimension arcade for untold time")
		if (g) { g.A_SetRenderStyle(1.0, STYLE_Translucent); g.bBright = false; all.Push(g); }
		stands = new("RSQAS_ArenaStands"); stands.Lay();
		screens = new("RSQAS_ArenaScreens"); screens.Lay();
		neon = new("RSQAS_ArenaNeon"); neon.Lay();
		soul[0] = RSQAS_ArenaSoul.Make(0); soul[1] = RSQAS_ArenaSoul.Make(1);
		phase = OVER; clock = 35 * 2; victor = -1; champF = champMan = -1; asked = false; told = ""; lineShown = "-"; goldShown = -2;
		stake[0] = stake[1] = staked = 0; sweep = owed = tend = 0;
		Stakes();
	}
	bool AtBar() { return who && who.pos.x > 446 && (who.pos.y > 34 && who.pos.y < 252 || who.pos.x > 638 && who.pos.y > 34 && who.pos.y < 562); }          // (the bar, the lounge and the bowling room: each has a glass or a screen)

	override void Step(RSQAS_ToyHands h)
	{
		who = h.mo;
		if (!sheet) return;
		Rid(stray);
		for (int s = 0; s < 2; s++) if (face[s]) face[s].Step();
		if (fell)
		{
			fell.Step();
			if (fell.mo && fell.mo.pos.z > PITZ) fell.mo.SetOrigin((fell.mo.pos.xy, max(PITZ, fell.mo.pos.z - 4)), true);
		}
		if (level.maptime % 12 == 0) Purse();
		Counter(h);
		bool atIt = AtBar();                        // he is with it anywhere in the three rooms
		if (atIt)
		{
			int live = Live();
			Vector2 mid = (MIDX, MIDY);
			if (mon[0] && mon[1]) mid = (mon[0].pos.xy + mon[1].pos.xy) * 0.5;
			stands.Step(live, mid, (who.pos.xy, who.player.viewz)); neon.Step();
			if (live == 3) Auras();
			if (live == 3)                          // the winner's cheer: up and down in the middle of it all
				for (int s = 0; s < 2; s++)
				{
					let a = mon[s];
					if (!a || a.health <= 0 || (victor >= 0 && s != victor)) continue;
					if (level.maptime % 6 == 0) { if (++strides % 9 == 0) stride[s] = null; TurnPage(s, true); }
					double z = a.bFloat || a.bNoGravity ? a.pos.z : PITZ + 10 * abs(sin(level.maptime * 11.0));
					a.SetOrigin((a.pos.xy, z), true);
				}
			for (int i = 0; i < 2; i++) if (soul[i]) { soul[i].Step(self, hurting, live > 0); screens.Feed(soul[i], i); }
			screens.Step(self);
		}
		else if (withHim) { stands.Hush(); screens.Rest(); }
		withHim = atIt;
		if (phase == FIGHT) { Tell(String.Format("TIME %02d", (clock + 34) / 35)); Fighting(); return; }        // (one that has begun is fought to its end)
		if (phase == WALK) { WalkOut(); return; }
		if (!atIt) return;
		if (phase == SETUP) { Ready(); return; }
		if (phase == OVER)
		{
			if (clock > REST - READOUT && told != "") Tell(told);
			else Tell(String.Format("NEXT FIGHT IN %02d", (clock + 34) / 35));
			if (--clock > 0) return;
			Collect(); Clear(); told = "";
			phase = SETUP; sub = 0; tries = 0;
			Stakes(); Pick();
			return;
		}
		// the bets are open
		if (!mon[0] || !mon[1]) { Clear(); phase = OVER; clock = 35 * 3; Stakes(); return; }
		if (Shut()) Tell("HOUSE LIMIT"); else Tell(String.Format("BETTING CLOSES IN %02d", (clock + 34) / 35));
		for (int i = 0; i < 2; i++)
			for (int p = 0; p < 2; p++)
			{
				Vector3 at = (p ? BLUEX : REDX, COASTY, COASTZ + 1);
				double d = h.Off(i, at);
				if (d < 10 && !Shut()) Attend(1, at, 40);
				if (d < 8) h.Hold(i, "open");
				bool on = d < (h.vr ? 5.0 : 4.0), fresh = on && !was[p * 2 + i];
				was[p * 2 + i] = on;
				if (h.vr ? fresh : on && h.press[i]) Bet(p);
			}
		if (--clock <= 0) Close();
	}
	override void Wipe()
	{
		Leave();
		if (stands) stands.Wipe(); if (screens) screens.Wipe(); if (neon) neon.Wipe();
		for (int i = 0; i < 2; i++) if (soul[i]) soul[i].Wipe();
		Rid(tStake); Rid(tGold); Rid(tLine);
		Super.Wipe();
	}
}

// what the toy cannot see for itself: what is born in the pit, and that he leaves
class RSQAS_ArenaGuard : EventHandler
{
	override void WorldThingSpawned(WorldEvent e)
	{
		if (!e.Thing || !RSQAS_ArenaToy.Inside(e.Thing.pos)) return;
		let a = RSQAS_ArenaToy.Find();
		if (a) a.Newborn(e.Thing);
	}
	override void WorldUnloaded(WorldEvent e) { let a = RSQAS_ArenaToy.Find(); if (a) a.Leave(); }
}
