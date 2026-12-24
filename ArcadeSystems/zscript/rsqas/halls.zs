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
class RSQAS_HallThanks : RSQAS_CardGlyph { Default { RenderStyle "Add"; +INTERPOLATEANGLES } }

class RSQAS_Halls : EventHandler
{
	const BAY = 96.0;           // tools/arcade/mkroom.py
	const FIRST = 256.0;
	const RIBS = 7;
	Array<Sector> sec; Array<int> bayOf, hall;
	Array<Actor> rings;
	bool on;

	override void OnRegister() { SetOrder(30000); }

	override void WorldLoaded(WorldEvent e) { Lay(); }

	void Lay()
	{
		on = level.MapName.Left(5) ~== "RSQAR";
		if (!on) return;
		calm = false;
		if (thanks) thanks.Destroy();
		sec.Clear(); bayOf.Clear(); hall.Clear(); rings.Clear();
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
			TextureID ring = TexMan.CheckForTexture(h == 3 ? "graphics/rsqas/hall/RQHZR.png" : h == 2 ? "graphics/rsqas/hall/RQHVR.png" : h ? "graphics/rsqas/hall/RQHRR.png" : "graphics/rsqas/hall/RQHGR.png", TexMan.Type_Any);
			TextureID mouth = TexMan.CheckForTexture(h == 3 ? "graphics/rsqas/hall/RQHZM.png" : h == 2 ? "graphics/rsqas/hall/RQHVM.png" : h ? "graphics/rsqas/hall/RQHRM.png" : "graphics/rsqas/hall/RQHGM.png", TexMan.Type_Any);
			for (int k = 0; k <= RIBS; k++)
			{
				let a = Actor.Spawn(k ? "RSQAS_HallRing" : "RSQAS_HallMouth", (cx, dir * (k ? FIRST + k * BAY - 1 : h == 3 ? FIRST + 8.5 : FIRST - 1.5), 0), NO_REPLACE);
				if (!a) { rings.Push(null); continue; }
				a.angle = dir > 0 ? 270 : 90;
				a.picnum = k ? ring : mouth;
				a.scale = (1.0 / 3, 1.0 / 3);
				rings.Push(a);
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
		TextureID ring = TexMan.CheckForTexture(yes ? "graphics/rsqas/hall/RQHAR.png" : "graphics/rsqas/hall/RQHVR.png", TexMan.Type_Any), mouth = TexMan.CheckForTexture(yes ? "graphics/rsqas/hall/RQHAM.png" : "graphics/rsqas/hall/RQHVM.png", TexMan.Type_Any);
		for (int k = 0; k <= RIBS; k++) { int i = 2 * (RIBS + 1) + k; if (i < rings.Size() && rings[i]) rings[i].picnum = k ? ring : mouth; }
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

	RSQAS_Radio radio;
	// how bright bay k of a hall is now, 0..1: dimmer with each rib, and the swell on its way down
	double Swell(int k, int h)
	{
		double far = max(0.0, 1.0 - k / 7.2);
		double b = radio ? radio.Beat(k * 5) : -1;                 // our own song plays: the light goes down the hall with it (radio.zs)
		if (b >= 0) return far * (0.62 + 0.38 * b);
		return far * (0.80 + 0.20 * sin(level.maptime * (360.0 / 105) - k * 52 + h * (h == 2 ? 45 : 180)));
	}

	void Light()
	{
		if (!radio) radio = RSQAS_Radio(EventHandler.Find("RSQAS_Radio"));
		for (int i = 0; i < rings.Size(); i++)
		{
			let a = rings[i];
			int k = i % (RIBS + 1);
			if (a && k) a.alpha = Swell(k, i / (RIBS + 1));
		}
		for (int i = 0; i < sec.Size(); i++)
		{
			double w = Swell(bayOf[i], hall[i]);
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
		Light();
		Hover1();
	}
}
