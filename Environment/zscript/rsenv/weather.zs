// =====================================================================================================================
// RSQ ENVIRONMENT: WEATHER (owner 2026-12-16). Universal Rain and Snow v3 rebuilt (docs/reviews/Rain_and_Snow.md), then
// drawn from the owner's own picks (2026-12-16 05:34): Pokemon Mystery Dungeon Red Rescue Team's rain, splash, hail,
// blizzard and embers (Chunsoft / Nintendo, GBA rips), recoloured to Doom's palette (PLAYPAL) and sized for Doom; three
// lightning bolts from his lightning GIF, as hard pixels.
//
// THE DROPS are engine particles whose whole fall is worked out when they spawn: no drop actors, no traces, no world
// events, nothing saved (the old mod: an actor and a line trace a tic for every drop, 510 alive in heavy rain). 75% of them
// fall in a 120-degree cone ahead of the head. The sky is read from a per-sector table built once a map.
//
// SIZE: a textured particle is drawn as a square size x 0.652 map units wide (17_PARTICLES_FX 3.2: 2.5/7 of size each
// side, shrunk by the 1.2 pixel ratio), whatever the texture's pixels. Each texture's size below is its pixel width times
// PX map units a pixel: 1.5 near (a hair chunkier than Doom's own texels, so it reads in the headset), 3 for the far
// rain, whose one particle carries three streaks.
//
// RAIN slants as PMD's streaks do (down and to the right as you look): the drop drifts toward the view's right as it
// falls, so its motion follows its drawing. Its splash is PMD's four drawings, animated from the first (SPF_LOCAL_ANIM).
// THE ROOM'S COLOUR (RSQ Glow In The Dark): a drop takes half the glow colour of the sector it spawns over
// (Sector.GetGlowColor, as RSQ Grenade's Neon Crescent reads it), so rain in a cyan room is cyan, in a magenta one magenta.
// THE STORM (Heavy rain, blood rain or hail): QuestZDoom's own lightning (Level.ForceLightning: the sky sectors flash to
// light 200-231 for 8-15 tics), a bolt striking the ground in the sky ahead, thunder after it by its distance, a rumble in
// both hands (A_QuakeEx, the survey's 99 1a recipe: no damage radius, no thrust), and RSQ Glow In The Dark's flare and
// wave at the strike when it is loaded.
// Presentation only on the console player's machine: the client RNG, the camera; nothing is read back by the playsim.
// =====================================================================================================================

class RSEnv_Precip
{
	TextureID tNear1, tNear2, tFar, tSplash, tShatter, tEmber;
	double sNear, sFar, sSplash, sShatter, sEmber;
	double perTic, speed, drift, slant, radius, alpha;
	Color col, flash;
	int style, flags, kind;
	bool splash, shatter, indoorsOnly, stormy, hasLoop, tintable, embers;
	Sound loop;

	const PX     = 1.5;       // map units an art pixel, near
	const PX_FAR = 3.0;       // ... the far rain
	const SQ     = 0.652;     // a textured particle's width per unit of size

	static double ArtSize(TextureID t, double px)
	{
		if (!t.IsValid()) return 8;
		Vector2 sz = TexMan.GetScaledSize(t);
		return max(sz.x, sz.y) * px / SQ;
	}

	static TextureID Tex(String n) { return TexMan.CheckForTexture(n, TexMan.Type_Any); }

	// kind: 1 rain, 2 snow, 3 blood rain, 4 ash, 5 hail. inten: 0 light, 1 medium, 2 heavy
	static RSEnv_Precip Make(int kind, int inten)
	{
		if (kind <= 0 || kind > 5) return null;
		inten = clamp(inten, 0, 2);
		let d = new("RSEnv_Precip");
		d.kind = kind;
		d.radius = 768;
		d.alpha = 0.85;
		d.style = STYLE_Translucent;          // STYLE.md rule 9: water, ice and ash are not light
		d.flash = Color(255, 255, 255);
		d.col = Color(255, 255, 255);         // the art keeps its own (Doom palette) colours; a room's glow tints it
		d.tintable = true;
		if (kind == 1 || kind == 3)           // rain, blood rain
		{
			static const double wetRate[] = { 3, 8, 15 };
			d.tNear1 = Tex("RSERN1"); d.tNear2 = Tex("RSERN2"); d.tFar = Tex("RSERN3"); d.tSplash = Tex("RSESPA");
			d.sNear = ArtSize(d.tNear1, PX); d.sFar = ArtSize(d.tFar, PX_FAR); d.sSplash = ArtSize(d.tSplash, PX * 0.5);   // a splash is a hand across, not a doormat
			d.speed = 36;
			d.slant = 0.2;                    // PMD's streak: 3 pixels across for 15 down
			d.flags = SPF_FULLBRIGHT | SPF_NO_XY_BILLBOARD;   // upright in the world; light is baked into the colour
			d.splash = true;
			d.perTic = wetRate[inten];
			d.stormy = inten == 2;
			if (kind == 3) { d.col = Color(255, 70, 60); d.flash = Color(255, 40, 40); d.tintable = false; }
			if (inten > 0) { d.loop = "rsenv/weather/rain"; d.hasLoop = true; }
		}
		else if (kind == 5)                   // hail: PMD's stones, and their sparkle where they break
		{
			static const double hailRate[] = { 1.5, 4, 8 };
			d.tNear1 = Tex("RSEHL1"); d.tNear2 = Tex("RSEHL2"); d.tFar = d.tNear1; d.tShatter = Tex("RSEHLS");
			d.sNear = ArtSize(d.tNear1, PX); d.sFar = ArtSize(d.tFar, PX_FAR); d.sShatter = ArtSize(d.tShatter, PX * 0.6);
			d.speed = 30;
			d.flags = SPF_FULLBRIGHT;
			d.shatter = true;
			d.perTic = hailRate[inten];
			d.stormy = inten == 2;
			if (inten > 0) { d.loop = "rsenv/weather/rain"; d.hasLoop = true; }
		}
		else                                  // snow, ash
		{
			static const double dSpeed[] = { 3, 6, 10 };
			static const double dDrift[] = { 0.5, 2.0, 5.0 };
			static const double dRate[]  = { 0.8, 2.5, 7 };
			if (kind == 2) { d.tNear1 = Tex("RSESN1"); d.tNear2 = Tex("RSESN2"); d.tFar = Tex("RSESN3"); }
			else { d.tNear1 = Tex("RSEASH"); d.tNear2 = d.tNear1; d.tFar = d.tNear1; d.tEmber = Tex("RSEEMB"); d.embers = true; }
			d.sNear = ArtSize(d.tNear1, PX); d.sFar = ArtSize(d.tFar, PX * 1.5); d.sEmber = ArtSize(d.tEmber, PX);
			d.speed = dSpeed[inten];
			d.drift = dDrift[inten];
			d.perTic = dRate[inten];
			d.flags = SPF_FULLBRIGHT;
			d.indoorsOnly = (kind == 4 && inten == 0);   // the old MinAsh
			if (kind == 2 && inten == 2) { d.loop = "rsenv/weather/wind"; d.hasLoop = true; }
		}
		return d;
	}
}

// The sound loops' source: no script tick, a -1 frame.
class RSEnv_SoundSource : Actor
{
	Default
	{
		Radius 0; Height 0;
		+NOBLOCKMAP +NOSECTOR +NOINTERACTION +DONTBLAST +NOTONAUTOMAP
	}
	States { Spawn: TNT1 A -1; Stop; }
}

// A lightning bolt striking the ground: additive, fullbright, drawn from its foot up and scaled to the sky above it. Two
// drawings (the strike: white core, Doom-blue rim; the afterglow: deep blue), then gone. Not saved.
class RSEnv_Bolt : Actor
{
	int t, which;

	Default
	{
		+NOINTERACTION +NOBLOCKMAP +NOGRAVITY +BRIGHT +NOTONAUTOMAP +DONTSPLASH
		RenderStyle "Add";
		Alpha 1.0;
		Radius 1; Height 1;
	}
	States
	{
	Spawn:
		TNT1 A -1;
		Stop;
	Cache:
		RSEB ABCDEF 0;
		Stop;
	}

	override void Tick()
	{
		if (IsFrozen()) return;
		t++;
		// 1 tic up (STYLE rule 7: flash first), the strike held 3 tics, a flicker, the afterglow 5, gone
		if (t == 1) { sprite = GetSpriteIndex('RSEB'); frame = which * 2; }
		else if (t == 4) bInvisible = true;
		else if (t == 5) bInvisible = false;
		else if (t == 6) frame = which * 2 + 1;
		else if (t >= 11) Destroy();
	}
}

class RSEnv_WeatherHandler : StaticEventHandler
{
	const FRONT_SHARE = 0.75;   // share of drops put in the cone ahead of the head
	const CONE        = 60.0;   // half-angle of that cone, degrees
	const MIN_DIST    = 48.0;   // 1.4 m: no streaks at arm's length
	const LOD_DIST    = 288.0;  // past this the far texture (rain: three streaks a particle)
	const SPLASH_DIST = 384.0;
	const MAX_SPLASH  = 64;
	const VIEW_SLOPE  = 1.1;    // about 48 degrees up: the top of the headset's view
	const MAX_RISE    = 384.0;
	const BOLT_ART_H  = 160.0;  // the bolt sprites' height in pixels

	RSEnv_Precip def;
	int curKind, curInten;
	Array<int> secKind;          // 0 roof, 1 open sky, 2 open sky needing the slow floor test
	Array<double> skyBox;        // x0 y0 x1 y1 per sky sector
	int refresh;
	bool skyNear, camOut;
	Array<double> spX, spY, spZ;
	Array<int> spT;
	Array<Color> spC;
	RSEnv_SoundSource snd;
	int flashIn, flashT, thunderIn;
	double thunderVol;
	transient Service gitd;
	transient bool gitdAsked;

	override void WorldLoaded(WorldEvent e)
	{
		BuildCaches();
		spX.Clear(); spY.Clear(); spZ.Clear(); spT.Clear(); spC.Clear();
		curKind = -1;                                   // read the cvars on the first tic
		flashT = thunderIn = 0;
		flashIn = 35 * 8;
		// a saved game brings back the old source (and its loop): only one may play
		let it = ThinkerIterator.Create("RSEnv_SoundSource");
		Actor old;
		while (old = Actor(it.Next())) old.Destroy();
		snd = RSEnv_SoundSource(Actor.Spawn("RSEnv_SoundSource", (0, 0, 0)));
	}

	override void WorldTick()
	{
		if (level.isFrozen()) return;
		Actor cam = players[consoleplayer].camera;     // presentation only: nothing below is read back
		if (!cam) return;
		if (secKind.Size() != level.Sectors.Size()) BuildCaches();
		if ((level.maptime & 7) == 0) Every8(cam);
		if (flashT > 0) flashT--;
		if (!def) return;
		if (skyNear || def.indoorsOnly) SpawnDrops(cam);
		if (spT.Size() > 0) RunLandings();
		if (def.stormy) Storm(cam);
	}

	override void RenderUnderlay(RenderEvent e)
	{
		if (flashT <= 0 || automapactive || !def) return;
		double a = flashT >= 4 ? 0.10 : 0.03 * flashT;    // 1 tic up, 3 down (STYLE.md rule 7)
		Screen.Dim(def.flash, a, 0, 0, Screen.GetWidth(), Screen.GetHeight());
	}

	// ---- caches ----

	private int KindOf(Sector s)
	{
		if (s.GetTexture(Sector.ceiling) != skyflatnum) return 0;
		if (s.MoreFlags & Sector.SECMF_UNDERWATER) return 0;
		if (s.Get3DFloorCount() > 0 || s.GetHeightSec() != null || !s.PortalBlocksMovement(Sector.ceiling)) return 2;
		return 1;
	}

	private void BuildCaches()                          // once per map: one pass over sectors and their lines
	{
		int n = level.Sectors.Size();
		secKind.Resize(n);
		skyBox.Clear();
		for (int i = 0; i < n; i++)
		{
			Sector s = level.Sectors[i];
			int k = KindOf(s);
			secKind[i] = k;
			if (k == 0) continue;
			double x0 = 1e9, y0 = 1e9, x1 = -1e9, y1 = -1e9;
			for (int j = 0; j < s.lines.Size(); j++)
			{
				Vector2 a = s.lines[j].v1.p, b = s.lines[j].v2.p;
				x0 = min(x0, min(a.x, b.x)); x1 = max(x1, max(a.x, b.x));
				y0 = min(y0, min(a.y, b.y)); y1 = max(y1, max(a.y, b.y));
			}
			skyBox.Push(x0); skyBox.Push(y0); skyBox.Push(x1); skyBox.Push(y1);
		}
	}

	private bool SkyWithin(Vector2 c, double r)
	{
		for (int i = 0; i < skyBox.Size(); i += 4)
			if (c.x + r > skyBox[i] && c.x - r < skyBox[i + 2] && c.y + r > skyBox[i + 1] && c.y - r < skyBox[i + 3])
				return true;
		return false;
	}

	private bool Open(Vector2 xy)
	{
		return secKind[level.PointInSector(xy).Index()] != 0;
	}

	// the drop's colour: the art's own, half way to the room's RSQ Glow In The Dark glow, with the sector's light baked in
	// (fullbright skips per-eye light gathering; it still follows DarkDoomZ's darkening, never quite black)
	private Color Lit(Color c, Sector s)
	{
		int r = c.r, g = c.g, b = c.b;
		if (def.tintable)
		{
			int gl = int(s.GetGlowColor(Sector.floor)) & 0xFFFFFF;
			if (gl == 0) gl = int(s.GetGlowColor(Sector.ceiling)) & 0xFFFFFF;
			if (gl != 0)
			{
				r = (r + ((gl >> 16) & 255)) / 2; g = (g + ((gl >> 8) & 255)) / 2; b = (b + (gl & 255)) / 2;
			}
		}
		double f = clamp(s.lightlevel / 255.0, 0.25, 1.0);
		return Color(int(r * f), int(g * f), int(b * f));
	}

	private void Every8(Actor cam)
	{
		if (rsenv_weather != curKind || rsenv_weather_intensity != curInten)
		{
			curKind = rsenv_weather;
			curInten = rsenv_weather_intensity;
			def = RSEnv_Precip.Make(curKind, curInten);
			flashIn = 35 * 6;
			if (snd)
			{
				if (def && def.hasLoop) snd.A_StartSound(def.loop, CHAN_5, CHANF_LOOPING, 0.6 * LoopVol(), ATTN_NONE);
				else snd.A_StopSound(CHAN_5);
			}
		}
		int n = secKind.Size();
		for (int j = 0; j < 64 && n > 0; j++)           // a sky that ACS changes is picked up within n/64 x 8 tics
		{
			refresh = (refresh + 1) % n;
			secKind[refresh] = KindOf(level.Sectors[refresh]);
		}
		camOut = n > 0 && secKind[cam.CurSector.Index()] != 0;
		if (def) skyNear = SkyWithin(cam.pos.xy, def.radius);
		if (snd && def && def.hasLoop) snd.A_SoundVolume(CHAN_5, (camOut ? 0.6 : 0.25) * LoopVol());   // muffled under a roof
	}

	// ---- the hot path ----

	private void SpawnDrops(Actor cam)
	{
		int n = int(def.perTic * clamp(rsenv_weather_amount, 0.0, 2.0) + cfrandom[RSEnv](0.0, 0.999));
		if (n <= 0) return;
		double yaw = cam.Angle;                         // follows the HMD yaw (27_VR_LAYER 1.7)
		double eyeZ = cam.player ? cam.player.viewz : cam.pos.z + cam.height * 0.5;
		Vector2 right = Actor.AngleToVector(yaw - 90.0, 1.0);

		FSpawnParticleParams p;
		p.style = def.style;
		p.flags = def.flags;
		p.accel = (0, 0, 0);
		p.sizestep = 0;
		p.startalpha = def.alpha;
		p.fadestep = 0;                                 // constant alpha, gone on landing (STYLE.md rule 6)
		p.startroll = 0; p.rollvel = 0; p.rollacc = 0;

		for (int i = 0; i < n; i++)
		{
			bool front = cfrandom[RSEnv](0.0, 1.0) < FRONT_SHARE;
			double a = front ? yaw + cfrandom[RSEnv](-CONE, CONE) : cfrandom[RSEnv](0.0, 360.0);
			double d = cfrandom[RSEnv](MIN_DIST, def.radius);
			Vector2 xy = cam.pos.xy + Actor.AngleToVector(a, d);
			Sector s = level.PointInSector(xy);
			int k = secKind[s.Index()];
			if (def.indoorsOnly ? (k != 0) : (k == 0)) continue;

			double ceilZ = s.ceilingplane.ZatPoint(xy);
			double floorZ = (k == 2) ? s.NextLowestFloorAt(xy.x, xy.y, ceilZ - 1) : s.floorplane.ZatPoint(xy);
			double top = min(ceilZ - 2, eyeZ + min(MAX_RISE, 32 + d * VIEW_SLOPE));
			double fall = top - floorZ;
			if (fall < 16) continue;
			int life = int(fall / def.speed) + 1;

			Vector3 v = (0, 0, -def.speed);
			if (def.slant > 0) v.xy = right * def.speed * def.slant;      // rain: drifts as its streak leans
			else if (def.drift > 0)
			{
				double da = curInten == 2 ? 25.0 : cfrandom[RSEnv](0.0, 360.0);   // a blizzard has one wind; lighter snow wanders
				v.xy = Actor.AngleToVector(da, def.drift);
			}
			if (v.xy.Length() > 0 && !Open(xy + v.xy * life))   // would drift under a roof: shorten once, then give up
			{
				life /= 2;
				if (life < 4 || !Open(xy + v.xy * life)) continue;
			}

			bool far = d > LOD_DIST;
			bool alt = cfrandom[RSEnv](0.0, 1.0) < 0.5;
			p.texture = far ? def.tFar : (alt ? def.tNear2 : def.tNear1);
			p.size = far ? def.sFar : def.sNear;
			Color c = Lit(def.col, s);
			// ASH: one flake in twelve is an ember, burning (fullbright, untinted) and rising a little as it falls slower
			if (def.embers && cfrandom[RSEnv](0.0, 1.0) < 0.083)
			{
				p.texture = def.tEmber; p.size = def.sEmber; c = Color(255, 255, 255);
				v.z *= 0.5;
				life *= 2;
			}
			p.color1 = c;
			p.lifetime = life;
			p.pos = (xy, top);
			p.vel = v;
			level.SpawnParticle(p);                     // no SPF_REPLACE: at a full pool weather yields to everything

			if ((def.splash || def.shatter) && front && d < SPLASH_DIST && spT.Size() < MAX_SPLASH)
			{
				Vector2 land = xy + v.xy * life;
				spX.Push(land.x); spY.Push(land.y); spZ.Push(floorZ); spT.Push(level.maptime + life); spC.Push(c);
			}
		}
	}

	// where a drop lands near you: rain plays PMD's splash from its first drawing; hail breaks into its sparkle
	private void RunLandings()
	{
		int now = level.maptime;
		FSpawnParticleParams p;
		p.style = def.style;
		p.flags = SPF_FULLBRIGHT | SPF_NO_XY_BILLBOARD | SPF_LOCAL_ANIM;
		p.vel = (0, 0, 0); p.accel = (0, 0, 0);
		p.startalpha = def.alpha * 0.7; p.fadestep = 0; p.sizestep = 0;
		p.startroll = 0; p.rollvel = 0; p.rollacc = 0;
		if (def.splash) { p.texture = def.tSplash; p.size = def.sSplash; p.lifetime = 10; }   // 2 + 2 + 3 + 3 tics (ANIMDEFS.rsenv)
		else { p.texture = def.tShatter; p.size = def.sShatter; p.lifetime = 6; }
		double half = p.size * RSEnv_Precip.SQ * 0.5;   // the art stands on the floor: its square's centre half a size up
		for (int i = spT.Size() - 1; i >= 0; i--)
		{
			if (spT[i] > now) continue;
			p.pos = (spX[i], spY[i], spZ[i] + half - 1);
			p.color1 = spC[i];
			level.SpawnParticle(p);
			int last = spT.Size() - 1;                  // swap-remove; entries above i were already looked at
			spX[i] = spX[last]; spY[i] = spY[last]; spZ[i] = spZ[last]; spT[i] = spT[last]; spC[i] = spC[last];
			spX.Pop(); spY.Pop(); spZ.Pop(); spT.Pop(); spC.Pop();
		}
	}

	// THE STORM: every 15-30 s a strike in the open sky ahead; the engine's lightning lights the sky sectors, the bolt
	// stands where it hits, the thunder follows by its distance (343 m/s, 34 units a metre: about 1 tic per 330 units),
	// the hands rumble with it, and RSQ Glow In The Dark flares the room it hits and rolls a wave from it.
	private void Storm(Actor cam)
	{
		if (--flashIn <= 0)
		{
			flashIn = crandom[RSEnv](15 * TICRATE, 30 * TICRATE);
			Strike(cam);
		}
		if (thunderIn > 0 && --thunderIn == 0 && snd)
			snd.A_StartSound("rsenv/weather/thunder", CHAN_7, CHANF_OVERLAP, thunderVol * clamp(rsenv_thunder_vol, 0.0, 1.0), ATTN_NONE);
	}

	private void Strike(Actor cam)
	{
		// where: open sky ahead, 240 to 1800 units out, near tries first (none found: the flash alone)
		Vector2 hit = (0, 0);
		Sector hs = null;
		double dist = 1200;
		for (int i = 0; i < 6 && !hs; i++)
		{
			// near tries first: a small yard still gets its bolt, a big field gets it far
			double a = cam.Angle + cfrandom[RSEnv](-50.0, 50.0);
			double d = cfrandom[RSEnv](240.0 + i * 260.0, 600.0 + i * 240.0);
			Vector2 xy = cam.pos.xy + Actor.AngleToVector(a, d);
			Sector s = level.PointInSector(xy);
			if (secKind[s.Index()] == 1 && s.ceilingplane.ZatPoint(xy) - s.floorplane.ZatPoint(xy) > 96) { hit = xy; hs = s; dist = d; }
		}
		if (rsenv_debug) Console.Printf("RSQ Environment: strike %s", hs ? String.Format("at %.0f %.0f, %.0f out", hit.x, hit.y, dist) : "found no open sky ahead (flash only)");
		if (rsenv_lightning)
		{
			level.ForceLightning(1);                    // one real flash on every sky sector, then off
			if (camOut) flashT = 4;
		}
		if (hs && rsenv_lightning)
		{
			double fz = hs.floorplane.ZatPoint(hit), cz = hs.ceilingplane.ZatPoint(hit);
			let b = RSEnv_Bolt(Actor.Spawn("RSEnv_Bolt", (hit, fz)));
			if (b)
			{
				b.which = crandom[RSEnv](0, 2);
				double sc = (cz - fz) / BOLT_ART_H;     // from the ground to the sky over it
				b.Scale = (sc * (crandom[RSEnv](0, 1) ? 1 : -1), sc);
				b.angle = cam.Angle + 180;
				Glow(b, hs);
			}
		}
		thunderIn = 4 + int(dist / 330.0);
		thunderVol = camOut ? clamp(1.4 - dist / 2400.0, 0.5, 1.0) : 0.5;
		// the rumble in both hands, nearer is harder (99_OVERLOOKED 1a: damrad 0, thrust 0, no quake sound; noise is right
		// for thunder). Needs the player's vr_quake_haptic_level above 0.
		let mo = players[consoleplayer].mo;
		if (mo && camOut)
		{
			double k = clamp(2.0 - dist / 1200.0, 0.4, 1.6);
			mo.A_QuakeEx(k, k, 0, 8 + int(k * 6), 0, 64, "", 0, 1, 1, 1, 0, 0, 0, 0, 1, 0);
		}
	}

	// RSQ Glow In The Dark, by name (nothing links): the struck room flares white-blue, and a wave rolls out from the bolt
	private void Glow(Actor b, Sector s)
	{
		if (!gitdAsked)
		{
			gitdAsked = true;
			let it = ServiceIterator.Find("RSQGD_Service");
			Service sv;
			while (sv = it.Next()) if (sv.GetClassName() == 'RSQGD_Service') gitd = sv;
		}
		if (!gitd || gitd.GetInt("enabled") != 1) return;
		int fc = (def.kind == 3) ? 0xFF3030 : 0xB0C8FF;
		gitd.GetInt("event.flare", "", s.Index(), fc);
		gitd.GetInt("event.wave", "", fc, 0, b);
	}

	// netevent RSEnvStrike: a strike now (testing the storm without waiting for one)
	override void NetworkProcess(ConsoleEvent e)
	{
		if (e.Player != consoleplayer || !(e.Name ~== "RSEnvStrike") || !def) return;
		Actor cam = players[consoleplayer].camera;
		if (cam) Strike(cam);
	}

	// the loop's volume: rain or wind, as their sliders say
	private double LoopVol()
	{
		if (!def) return 1.0;
		return clamp(def.loop == "rsenv/weather/wind" ? rsenv_wind_vol : rsenv_rain_vol, 0.0, 1.0);
	}
}
