// RSQ BlastFX -- THE FIRE: a blast drawn as Doom fire done bigger, out of the blast's OWN frames.
//
// The art is read from the game, never drawn here: the frames of the explosion actor that went off (Brutal Doom 22's own
// explosion classes, our BD22 weapons' blasts, the RSBXDATA "art" classes), else the exploding missile's Death frames,
// else Doom's MISL / BEXP frames (which BD22 replaces with its own art where it does).
//
// BIGGER FIRE: a core copy and 3-8 layered copies round it, each playing the blast's frames at Doom's own pace (3 tics a
//   frame), staggered so the fire rolls on for half a second instead of popping once. Each copy keeps one size for its
//   whole life (no zoom): bigger comes from layering, as in Doom's own BFG and rocket splashes. Additive, fullbright.
// EMBERS AND SPARKS: a spray of embers that arc and fall in Doom's fire colours, and a few fast white-hot sparks.
// SMOKE: dark smoke rising from the blast after the fire, slow, translucent, not fullbright.
// HEAT SHIMMER: our copies mark themselves (scolor 255,255,254, a 1/255 step nobody sees) for shaders/rsbx/heat.fp, which
//   shifts their pixel rows sideways; Brutal Doom's own explosions on the same textures draw exactly as stock.
// VR comfort: a copy within 48 units of any player's eyes is removed at once.

class RSBX_Frames play
{
	Array<TextureID> tex;
	Vector2 scale;

	int Count() { return tex.Size(); }

	void AddTex(TextureID t)
	{
		if (!t.IsValid()) return;
		for (int i = 0; i < tex.Size(); i++) if (tex[i] == t) return;
		tex.Push(t);
	}

	// The visible frames from st onward (at most 12 states, stops at a loop).
	static RSBX_Frames FromState(State st, Vector2 sc)
	{
		let f = new("RSBX_Frames");
		f.scale = (abs(sc.x) > 0.01 ? abs(sc.x) : 1.0, abs(sc.y) > 0.01 ? abs(sc.y) : 1.0);
		int tnt = Actor.GetSpriteIndex('TNT1');
		for (int n = 0; st && n < 12; n++)
		{
			if (st.sprite != tnt)
			{
				TextureID t;
				bool mir;
				Vector2 s2;
				[t, mir, s2] = st.GetSpriteTexture(0);
				f.AddTex(t);
			}
			let nx = st.NextState;
			if (!nx || nx == st) break;
			st = nx;
		}
		return f.Count() > 0 ? f : null;
	}

	// Doom's own frame names: spr "MISL", letters "BCD" -> MISLB0, MISLC0, MISLD0 (the ones that exist).
	static RSBX_Frames FromNames(String spr, String letters, double sc = 1.0)
	{
		let f = new("RSBX_Frames");
		f.scale = (sc, sc);
		for (int i = 0; i < int(letters.Length()); i++)
			f.AddTex(TexMan.CheckForTexture(spr .. letters.Mid(i, 1) .. "0", TexMan.Type_Sprite));
		return f.Count() > 0 ? f : null;
	}
}

// One fire copy: plays the frames at a fixed size, drifts, then burns out.
class RSBX_FireCopy : VisualThinker
{
	RSBX_Frames fr;
	int age, delay, perFrame;
	double k;

	static RSBX_FireCopy Make(RSBX_Frames fr, Vector3 pos, Vector3 vel, double k, int delay, int perFrame = 3,
		double alpha = 0.95)
	{
		if (!fr || fr.Count() == 0) return null;
		let c = RSBX_FireCopy(VisualThinker.Spawn("RSBX_FireCopy", fr.tex[0], pos, vel, 0.0,
			SPF_FULLBRIGHT | SPF_ALLOWSHADERS, frandom[RSBXFire](0, 360), (fr.scale.x * k, fr.scale.y * k), (0, 0), STYLE_Add));
		if (!c) return null;
		c.fr = fr;
		c.k = alpha;
		c.delay = delay;
		c.perFrame = max(perFrame, 1);
		c.scolor = rsbx_heat ? Color(255, 255, 255, 254) : Color(255, 255, 255, 255);
		return c;
	}

	override void Tick()
	{
		Super.Tick();
		if (bDestroyed) return;
		age++;
		if (age <= delay) { Alpha = 0.0; return; }
		int a = age - delay - 1;
		int fi = a / perFrame;
		int n = fr.Count();
		// the frames play once; the last one holds a few tics more while it burns out
		if (fi >= n + 2) { Destroy(); return; }
		Texture = fr.tex[min(fi, n - 1)];
		Alpha = fi < n - 1 ? k : k * (1.0 - (a - (n - 1) * perFrame) / double(perFrame * 3));
		Vel *= 0.85;
		if (RSBX_Handler.NearEye(Pos, 48.0)) Destroy();
	}
}

class RSBX_FireFX play
{
	static double R(double a, double b) { return frandom[RSBXFire](a, b); }

	// FX particles (no texture: the engine's own particle), shared by the fire, the gore and the revive.
	static void Part(Vector3 p, int rgb, Vector3 vel, Vector3 acc, double size, int life, double alpha = 1.0,
		bool bright = true, int style = STYLE_Add, double sizestep = 0)
	{
		FSpawnParticleParams pp;
		TextureID none;
		none.SetInvalid();
		pp.color1 = Color(255, (rgb >> 16) & 255, (rgb >> 8) & 255, rgb & 255);
		pp.texture = none;
		pp.style = style;
		pp.flags = bright ? SPF_FULLBRIGHT : 0;
		pp.lifetime = life;
		pp.size = size;
		pp.sizestep = sizestep;
		pp.pos = p;
		pp.vel = vel;
		pp.accel = acc;
		pp.startalpha = alpha;
		pp.fadestep = -1;
		pp.startroll = 0;
		pp.rollvel = 0;
		pp.rollacc = 0;
		Level.SpawnParticle(pp);
	}

	// One blast at 'at': size 0.5 (a chain pop) .. 1.6 (a nuke).
	static void Go(Vector3 at, RSBX_Frames fr, double size)
	{
		// Doom's fire ramp, hottest first
		static const int RAMP[] = { 0xFFFFE0, 0xFFF0A0, 0xFFC040, 0xFF8010, 0xE04000, 0xA01800 };
		if (rsbx_fire && fr)
		{
			RSBX_FireCopy.Make(fr, at, (0, 0, 0.4), 1.25 * size, 0, 3);
			int n = clamp(int(3 + size * 3), 3, 8);
			for (int i = 0; i < n; i++)
			{
				double ang = R(0, 360);
				double up = R(-10, 50);
				double d = R(10, 26) * size;
				Vector3 dir = (cos(ang) * cos(up), sin(ang) * cos(up), sin(up));
				RSBX_FireCopy.Make(fr, at + dir * d, dir * R(0.6, 1.6) * size + (0, 0, 0.5), R(0.6, 0.95) * size,
					random[RSBXFire](1, 7), random[RSBXFire](3, 4), 0.85);
			}
		}
		if (rsbx_embers)
		{
			int ne = int(18 + 14 * size);
			for (int i = 0; i < ne; i++)
			{
				double ang = R(0, 360), up = R(10, 75), sp = R(2.0, 6.5) * size;
				Vector3 v = (cos(ang) * cos(up) * sp, sin(ang) * cos(up) * sp, sin(up) * sp);
				Part(at + v * 2, RAMP[random[RSBXFire](1, 4)], v, (0, 0, -0.22), R(2, 4), random[RSBXFire](22, 44));
			}
			for (int i = 0; i < int(6 + 4 * size); i++)
			{
				double ang = R(0, 360), up = R(-10, 60), sp = R(7, 12) * size;
				Vector3 v = (cos(ang) * cos(up) * sp, sin(ang) * cos(up) * sp, sin(up) * sp);
				Part(at, RAMP[random[RSBXFire](0, 1)], v, (0, 0, -0.35), 2, random[RSBXFire](6, 10));
			}
		}
		if (rsbx_smoke) RSBX_SmokeFX.Go(at, size);
	}
}

// Smoke after the fire: puffs from tic 5 to tic 20, rising and spreading, dark and translucent.
class RSBX_SmokeFX : Thinker
{
	Vector3 at;
	double size;
	int age;

	static void Go(Vector3 at, double size)
	{
		let s = new("RSBX_SmokeFX");
		s.at = at;
		s.size = size;
	}

	override void Tick()
	{
		age++;
		if (age >= 5 && age <= 20 && (age & 1) == 0)
		{
			for (int i = 0; i < 2; i++)
			{
				int g = random[RSBXFire](0x20, 0x3A);
				RSBX_FireFX.Part(at + (RSBX_FireFX.R(-16, 16) * size, RSBX_FireFX.R(-16, 16) * size, RSBX_FireFX.R(0, 14) * size),
					(g << 16) | (g << 8) | (g + 4), (RSBX_FireFX.R(-0.4, 0.4), RSBX_FireFX.R(-0.4, 0.4), RSBX_FireFX.R(0.5, 1.1)),
					(0, 0, 0.01), RSBX_FireFX.R(10, 18) * size, random[RSBXFire](50, 75), 0.55, false, STYLE_Translucent, 0.25);
			}
		}
		if (age > 20) Destroy();
	}
}

// CHAIN DEATH: a high-tier or Boss kill (handler.zs decides) goes up in 7 small blasts walking up and across the body,
// one every 3 tics, each with a puff of the tier's power when the monster has a tier.
class RSBX_ChainDeath : Thinker
{
	Actor body;
	Vector3 spot;
	double r, h;
	RSBX_Frames fr;
	int age, pops, tier;

	static void Go(Actor body, RSBX_Frames fr, int tier)
	{
		if (!body || !fr) return;
		let c = new("RSBX_ChainDeath");
		c.body = body;
		c.spot = body.pos;
		c.r = max(body.radius, 16.0);
		c.h = max(body.height, 32.0);
		c.fr = fr;
		c.tier = tier;
	}

	static void At(Vector3 at, double r, double h, RSBX_Frames fr, int tier)
	{
		if (!fr) return;
		let c = new("RSBX_ChainDeath");
		c.spot = at;
		c.r = r;
		c.h = h;
		c.fr = fr;
		c.tier = tier;
	}

	override void Tick()
	{
		age++;
		if (body) spot = body.pos;
		if ((age % 3) == 1 && pops < 7)
		{
			double a = frandom[RSBXChain](0, 360);
			double rr = r * frandom[RSBXChain](0.2, 1.0);
			double zz = h * (0.15 + 0.75 * (pops / 6.0)) + frandom[RSBXChain](-6, 6);
			Vector3 p = spot + (cos(a) * rr, sin(a) * rr, zz);
			RSBX_FireFX.Go(p, fr, 0.7);
			if (tier >= 2 && rsbx_tiergore) for (int i = 0; i < 4; i++) RSBX_Gore.Power(tier, p, i * 3);
			pops++;
		}
		if (age > 24) Destroy();
	}
}
