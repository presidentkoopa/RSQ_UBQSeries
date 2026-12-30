// THE HALLS' LIGHT (owner 2026-12-22 09:07, of his render 15: "maybe something like this for our hallways, remember we
// have GITD and the neon shader could really kickass in this tiny room if we build enough steps and details in the walls").
// The halls themselves are the map's (tools/arcade/mkroom.py) and their painted neon the textures' (tools/arcade/
// hallart.py). Here: a frame of light round each hall's mouth and each of its ribs, and a slow swell of light that runs
// down each hall into the dark. Nothing flashes: the swell takes three seconds from rib to rib and back.
//
// RSQ GLOW IN THE DARK gives every room a color of its own drawing. In the halls the color is the hall's (green, red), so
// this handler goes last (SetOrder) and writes the glow of the halls' sectors after it, every tic; its neon line, its
// shots' and blasts' light and everything else of it stay. Without it the same glow is the engine's own.
class RSQAS_HallRing : RSQAS_HoloPiece {}
class RSQAS_HallMouth : RSQAS_CardGlyph {}
// THE FRAMES TURN (owner 2026-12-24 11:58: "can we make the floor a grated walkway and can each rectangle rotate at a slightly different rate? and could FX lab be used on the grate at all to
// give it some life or reactivity?"). Models: tools/arcade/hallframes.py; the shaft and the walk's solid: mkroom.py tube(). Each frame has a pace of its own, 4 to 10 degrees a second, and goes the
// other way from the one before it: all of them one way round would tip a man in a headset over. The walk never moves.
class RSQAS_HallPart : RSQAS_Prop { Default { +INTERPOLATEANGLES +NOSAVEGAME } }
class RSQAS_HallFrame : RSQAS_HallPart { Default { -BRIGHT } }
class RSQAS_HallGrate : RSQAS_HallPart { Default { -BRIGHT } }
class RSQAS_HallNeon : RSQAS_HallPart { Default { +BRIGHT RenderStyle "Add"; } }
class RSQAS_HallRail : RSQAS_HallNeon {}
// a ring of light that runs out through the grate from his foot
class RSQAS_HallStep : RSQAS_HoloFlat
{
	int age, life; double wide, hot;
	override void Tick()
	{
		if (++age > life) { Destroy(); return; }
		double u = double(age) / life;
		double w = 3 + (wide - 3) * (1 - (1 - u) ** 2);
		scale = (w / 82, w / 82); alpha = hot * (1 - u) ** 1.4;
	}
}
class RSQAS_HallSpark : RSQAS_HoloDot
{
	int age;
	override void Tick()
	{
		if (++age > 16) { Destroy(); return; }
		vel.z -= 0.35; SetOrigin(pos + vel, true); alpha = 1 - age / 17.0;
	}
}
class RSQAS_HallThanks : RSQAS_CardGlyph { Default { RenderStyle "Add"; +INTERPOLATEANGLES } }

class RSQAS_Halls : EventHandler
{
	const BAY = 96.0;           // tools/arcade/mkroom.py
	const FIRST = 256.0;
	Array<Sector> sec; Array<int> bayOf, hall;
	Array<Actor> rings;                                         // the four mouths
	const MANY = 11; const GAP = 72.0; const NEAREST = 40.0; const AXIS = 52.0; const PIECES = 8;       // (hallframes.py: AXIS; mkroom.py: the walk begins 12 in, the hidden hall's 22)
	Array<Actor> frames, neons, rails; Array<double> pace, spin; Array<int> frameHall, railHall; Array<Actor> grates;
	Vector2 lastStep; int foot; bool air;
	bool on;

	override void OnRegister() { SetOrder(30000); }

	override void WorldLoaded(WorldEvent e) { Lay(); }

	void Lay()
	{
		on = level.MapName.Left(5) ~== "RSQAR";
		if (!on) return;
		calm = false;
		if (thanks) thanks.Destroy();
		sec.Clear(); bayOf.Clear(); hall.Clear(); rings.Clear(); frames.Clear(); neons.Clear(); rails.Clear(); grates.Clear(); pace.Clear(); spin.Clear(); frameHall.Clear(); railHall.Clear();
		for (int i = 0; i < level.Sectors.Size(); i++)
		{
			Sector s = level.Sectors[i];
			if (s.centerspot.y < FIRST + 0.5 || abs(s.centerspot.x) < 190 || abs(s.centerspot.x) > 420) continue;
			sec.Push(s); hall.Push(s.centerspot.x < 0 ? 0 : 1);
			bayOf.Push(int((s.centerspot.y - FIRST) / BAY));
		}
		double way = 0;                                             // the third hall (fallen.zs), behind the stand
		let it = level.CreateSectorTagIterator(9);
		for (int n = it.Next(); n >= 0; n = it.Next())
		{
			Sector s = level.Sectors[n];
			way = s.centerspot.y > 0 ? 1 : -1;
			sec.Push(s); hall.Push(2); bayOf.Push(max(0, int((abs(s.centerspot.y) - FIRST) / BAY)));
		}
		it = level.CreateSectorTagIterator(10);                     // the fourth, the rainbow one, behind its wall (secret.zs)
		for (int n = it.Next(); n >= 0; n = it.Next())
		{
			Sector s = level.Sectors[n];
			sec.Push(s); hall.Push(3); bayOf.Push(max(0, int((s.centerspot.y - FIRST) / BAY)));
		}
		for (int h = 0; h < 4; h++)
		{
			if (h == 2 && way == 0) way = -1;
			double cx = h >= 2 ? 0 : h ? 304 : -304, dir = h == 2 ? way : 1;
			TextureID mouth = TexMan.CheckForTexture(h == 3 ? "graphics/rsqas/hall/RQHZM.png" : h == 2 ? "graphics/rsqas/hall/RQHVM.png" : h ? "graphics/rsqas/hall/RQHRM.png" : "graphics/rsqas/hall/RQHGM.png", TexMan.Type_Any);
			let a = Actor.Spawn("RSQAS_HallMouth", (cx, dir * (h == 3 ? FIRST + 8.5 : FIRST - 1.5), 0), NO_REPLACE);
			if (a) { a.angle = dir > 0 ? 270 : 90; a.picnum = mouth; a.scale = (1.0 / 3, 1.0 / 3); }
			rings.Push(a);
			double from = FIRST + (h == 3 ? 22 : 12); int big = h >= 2;
			for (int k = 0; k < MANY; k++)
			{
				double y = dir * (FIRST + NEAREST + (h == 3 ? 10 : 0) + k * GAP);
				let f = Actor.Spawn("RSQAS_HallFrame", (cx, y, AXIS), NO_REPLACE), n = Actor.Spawn("RSQAS_HallNeon", (cx, y, AXIS), NO_REPLACE);
				if (!f || !n) continue;
				f.angle = n.angle = dir * 90; f.frame = big; n.frame = big * COLORS + Tube(h, k);
				frames.Push(f); neons.Push(n); frameHall.Push(h * 100 + k);
				spin.Push((k % 2 ? -1 : 1) * (3 + k * 8.5)); pace.Push((k % 2 ? -1 : 1) * (4 + (k * 37 + h * 3) % 7) / 35.0);
			}
			for (int k = 0; k < PIECES; k++)
			{
				let g = Actor.Spawn("RSQAS_HallGrate", (cx, dir * (from + k * BAY), 0), NO_REPLACE), n = Actor.Spawn("RSQAS_HallRail", (cx, dir * (from + k * BAY), 0), NO_REPLACE);
				if (!g || !n) continue;
				g.angle = n.angle = dir * 90; g.frame = big; n.frame = big * COLORS + Tube(h, k + 1);
				grates.Push(g); rails.Push(n); railHall.Push(h * 100 + k);
			}
		}
		Light();
	}

	// THE WAY TO STOP (owner 2026-12-24 08:17: "white hallway seems too bright for our dark arcade room but i like where you're going. maybe a soft blue or turquiose"): when a board is won
	// the hall behind the stand, where the last map's dead lie, turns from the room's violet to a soft turquoise. Its pictures again in that color: tools/arcade/hallart.py, RQXHA*.
	bool calm;
	static TextureID Swapped(TextureID x, String from, String to)
	{
		String n = TexMan.GetName(x);
		if (!(n.Left(5) ~== from)) return x;
		let y = TexMan.CheckForTexture(to .. n.Mid(5), TexMan.Type_Any);
		return y.IsValid() ? y : x;
	}
	void Turn(bool yes)
	{
		if (!on || yes == calm) return;
		calm = yes;
		String a = yes ? "RQXHV" : "RQXHA", b = yes ? "RQXHA" : "RQXHV";
		for (int i = 0; i < level.Sectors.Size(); i++)
		{
			Sector s = level.Sectors[i];
			if (s.centerspot.y > -120 || abs(s.centerspot.x) > 110) continue;
			for (int p = 0; p < 2; p++) { let x = s.GetTexture(p), y = Swapped(x, a, b); if (x != y) s.SetTexture(p, y); }
			for (int k = 0; k < s.Lines.Size(); k++)
				for (int d = 0; d < 2; d++)
				{
					let sd = s.Lines[k].sidedef[d];
					if (!sd || s.Lines[k].v1.p.y > -120 || s.Lines[k].v2.p.y > -120) continue;
					for (int t = 0; t < 3; t++) { let x = sd.GetTexture(t), y = Swapped(x, a, b); if (x != y) sd.SetTexture(t, y); }
				}
		}
		TextureID mouth = TexMan.CheckForTexture(yes ? "graphics/rsqas/hall/RQHAM.png" : "graphics/rsqas/hall/RQHVM.png", TexMan.Type_Any);
		if (rings.Size() > 2 && rings[2]) rings[2].picnum = mouth;
		for (int i = 0; i < neons.Size(); i++) if (neons[i] && frameHall[i] / 100 == 2) neons[i].frame = COLORS + Tube(2, frameHall[i] % 100);
		for (int i = 0; i < rails.Size(); i++) if (rails[i] && railHall[i] / 100 == 2) rails[i].frame = COLORS + Tube(2, railHall[i] % 100 + 1);
		if (thanks) thanks.Destroy();
		thanks = yes ? Actor.Spawn("RSQAS_HallThanks", (0, -THANKSY, THANKSZ), NO_REPLACE) : null;
		if (thanks)
		{
			thanks.picnum = TexMan.CheckForTexture("graphics/rsqas/hall/RQHTHANK.png", TexMan.Type_Any);
			thanks.scale = (0.155, 0.155); thanks.angle = 90; thanks.alpha = 0;
		}
		Console.Printf("RSQAS halls: the one behind the stand is %s", yes ? "turquoise, he may stop" : "violet");
	}

	// HALFWAY DOWN IT, THANKS FOR PLAYING! (owner 2026-12-24 08:33: "have some floating text halfway down the blue hall that says THANKS FOR PLAYING! in our titlemap font, glowing white").
	// The title's thin letters (tools/arcade/boards.py thanks). It floats, its light breathes, and it lets him through: it goes out as he comes up to it, and he has it behind him the right way round
	const THANKSY = 408.0; const THANKSZ = 30.0;
	Actor thanks;
	void Hover1()
	{
		if (!thanks) return;
		let mo = players[consoleplayer].mo;
		double d = mo ? (mo.pos.xy - thanks.pos.xy).Length() : 999, t = level.maptime;
		thanks.alpha = clamp((d - 14) / 56, 0.0, 1.0) * (0.86 + 0.14 * sin(t * 2.6));
		thanks.angle = mo && mo.pos.y < thanks.pos.y ? 270 : 90;
		thanks.SetOrigin((0, -THANKSY, THANKSZ + 2.2 * sin(t * 1.9)), true);
	}

	// the color of a hall's k-th tube, by its number in MODELDEF.halls: two of them turn about, seven in the rainbow one
	const COLORS = 10;
	int Tube(int h, int k)
	{
		static const int T[] = { 1, 0, 2, 3, 4, 5, 2, 3, 8, 1, 6, 5, 4 };
		if (h == 3) return T[6 + k % 7];
		if (h == 2 && calm) return k % 2 ? 7 : 6;
		return T[h * 2 + k % 2];
	}
	// HIS STEPS: a ring of light runs out through the grate from each, the hall's color; when he comes down on it, a wide one and sparks
	void Steps()
	{
		let mo = players[consoleplayer].mo;
		if (!mo) return;
		double ay = abs(mo.pos.y), ax = abs(mo.pos.x);
		int h = ax < 70 ? (mo.pos.y > 0 ? 3 : 2) : ax > 260 && ax < 348 && mo.pos.y > 0 ? (mo.pos.x < 0 ? 0 : 1) : -1;
		bool down = mo.pos.z < 1.5;
		if (h < 0 || ay < FIRST + 14 || ay > FIRST + 760) { air = false; lastStep = mo.pos.xy; return; }
		if (!down) { air = true; return; }
		if (air) { air = false; Ring(mo.pos.xy, h, 46, 1.0, 24); lastStep = mo.pos.xy; for (int i = 0; i < 14; i++) Spark(mo.pos.xy, h); return; }
		Vector2 go = mo.pos.xy - lastStep; double d = go.Length();
		if (d < 26) return;
		if (d > 90) { lastStep = mo.pos.xy; return; }
		foot = !foot;
		Vector2 side = (-go.y, go.x) / d * (foot ? 5 : -5);
		Ring(mo.pos.xy + side, h, 24, 0.85, 26);
		lastStep = mo.pos.xy;
	}
	void Ring(Vector2 at, int h, double wide, double hot, int life)
	{
		static const String S[] = { "G", "R", "V", "Z", "A" };
		let r = RSQAS_HallStep(Actor.Spawn("RSQAS_HallStep", (at, 0.6), NO_REPLACE));
		if (!r) return;
		r.picnum = TexMan.CheckForTexture("graphics/rsqas/hall/RQHST" .. S[h == 2 && calm ? 4 : h] .. ".png", TexMan.Type_Any);
		r.wide = wide; r.hot = hot; r.life = life; r.scale = (0.04, 0.04);
	}
	void Spark(Vector2 at, int h)
	{
		let g = Actor.Spawn("RSQAS_HallSpark", (at, 1.5), NO_REPLACE);
		if (!g) return;
		double a = frandom[rsqasfx](0, 360), v = frandom[rsqasfx](0.8, 2.6);
		g.picnum = TexMan.CheckForTexture("graphics/rsqas/hall/RQHST" .. (h == 0 ? "G" : h == 1 ? "R" : h == 3 ? "Z" : calm ? "A" : "V") .. ".png", TexMan.Type_Any);
		g.scale = (0.012, 0.012); g.vel = (cos(a) * v, sin(a) * v, frandom[rsqasfx](1.2, 3.4));
	}

	RSQAS_Radio radio;
	// how bright bay k of a hall is now, 0..1: dimmer with each rib, and the swell on its way down
	double Swell(int k, int h)
	{
		double far = max(0.0, 1.0 - k / 7.2);
		double b = radio ? radio.Beat(k * 5) : -1;                 // our own song plays: the light goes down the hall with it (radio.zs)
		if (b >= 0) return far * (0.62 + 0.38 * b);
		return far * (0.80 + 0.20 * sin(level.maptime * (360.0 / 105) - k * 52 + h * (h == 2 ? 45 : 180)));
	}

	// RENDER-12 (code read 2026-12-24): some 370 pieces asked for a brightness each tic, and there are only 32 different ones
	double sw[32];
	void Swells() { for (int h = 0; h < 4; h++) for (int k = 0; k < 8; k++) sw[h * 8 + k] = Swell(k, h); }
	double Lit1(int k, int h) { return k < 8 ? sw[h * 8 + k] : 0; }          // (from the eighth bay on it is dark: Swell)
	// in the lounge and the bowling room the halls are out of sight
	bool OutOfSight()
	{
		let mo = players[consoleplayer].mo;
		return !multiplayer && mo && (mo.pos.x > 1180 || (mo.pos.x > 640 && mo.pos.y > 262));
	}

	void Light(int dt = 1)
	{
		if (!radio) radio = RSQAS_Radio(EventHandler.Find("RSQAS_Radio"));
		Swells();
		for (int i = 0; i < frames.Size(); i++)
		{
			spin[i] += pace[i] * dt; if (spin[i] > 360) spin[i] -= 360; else if (spin[i] < -360) spin[i] += 360;
			double w = Lit1(frameHall[i] % 100 * 3 / 4, frameHall[i] / 100);
			if (frames[i]) { frames[i].roll = spin[i]; frames[i].LightLevel = int(30 + 150 * w); }       // (the steel in the tubes' own light)
			if (neons[i]) { neons[i].roll = spin[i]; neons[i].alpha = min(1.0, 0.12 + w); }
		}
		for (int i = 0; i < rails.Size(); i++) if (rails[i]) { double w = Lit1(railHall[i] % 100, railHall[i] / 100); rails[i].alpha = 0.8 * w; if (grates[i]) grates[i].LightLevel = int(24 + 150 * w); }
		for (int i = 0; i < sec.Size(); i++)
		{
			double w = Lit1(bayOf[i], hall[i]);
			if (hall[i] == 3)
			{
				// the color the shader has there now (shaders/rsqas/rainbow.fp)
				int c = Hue((sec[i].centerspot.y) / 360.0 - level.maptime * 0.14 / 35);
				sec[i].SetGlowColor(Sector.floor, Shade(c, w * 0.55)); sec[i].SetGlowHeight(Sector.floor, 44);
				sec[i].SetGlowColor(Sector.ceiling, Shade(c, w * 0.55)); sec[i].SetGlowHeight(Sector.ceiling, 40);
				continue;
			}
			int lo = hall[i] == 2 ? Shade(calm ? 0x20D8C8 : 0x6A30FF, w * 0.5) : hall[i] ? Shade(0xFF7010, w * 0.55) : Shade(0x90FF18, w * 0.5);
			int hi = hall[i] == 2 ? Shade(calm ? 0x2090E0 : 0x3050FF, w * 0.5) : hall[i] ? Shade(0xFF2008, w * 0.6) : Shade(0x10FF60, w * 0.5);
			sec[i].SetGlowColor(Sector.floor, lo);   sec[i].SetGlowHeight(Sector.floor, 44);
			sec[i].SetGlowColor(Sector.ceiling, hi); sec[i].SetGlowHeight(Sector.ceiling, 40);
		}
	}

	static int Hue(double h)
	{
		int o = 0;
		for (int k = 0; k < 3; k++)
		{
			double q = h + (k == 0 ? 0 : k == 1 ? 0.666667 : 0.333333);
			q = clamp(abs((q - floor(q)) * 6 - 3) - 1, 0.0, 1.0);
			o = (o << 8) | int(q * 255);
		}
		return o;
	}
	static int Shade(int c, double w)
	{
		return max(1, (int(((c >> 16) & 255) * w) << 16) | (int(((c >> 8) & 255) * w) << 8) | int((c & 255) * w));
	}

	override void WorldTick()
	{
		if (!on) return;
		if (level.maptime < 700 && level.maptime % 2)
		{
			let h = RSQAS_Handler(EventHandler.Find("RSQAS_Handler"));
			if (h && h.run && h.run.valid && h.run.board > 0) Turn(h.run.state == RSQAS_Run.NEXT || h.run.MayStop());
		}
		if (!OutOfSight()) Light();
		else if (level.maptime % 8 == 0) Light(8);
		Steps();
		Hover1();
	}
}
