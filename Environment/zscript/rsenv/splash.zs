// RSQ Environment: LIQUIDS THAT SPLASH (owner 2026-12-22: "rewrite all three mods to better benefit the project, integrate them
// into RSQ Environment"; this was MTO Liquids). TERRAIN.rsenv says which floors are liquid and names the class here that the
// engine puts where a thing falls in. That one actor is the ring on the surface; the drops are engine particles, in the
// liquid's own color, with a part of the room's glow in it. How big, how loud: by how heavy the thing was and how far it fell.
// An actor, so every machine in a net game makes the same one; the drops are this machine's own (cfrandom).
// SLOW MOTION: RSQ SlowMo stretches the ring's drawings itself (it is no "RSQ" class: an actor of the world); the drops are
// thrown at the world's speed as it is now (RSEnv_Handler.pitch, which it asks SlowMo for).
class RSEnv_SplashRing : Actor
{
	int kind;
	property Kind : kind;           // 0 water, 1 nukage, 2 blood, 3 slime, 4 sludge, 5 lava, 6 hot rock, 7 milk, 8 purple, 9 tar, 10 yellow water
	Default
	{
		Radius 2; Height 2;
		+NOBLOCKMAP
		+NOGRAVITY
		+NOINTERACTION
		+DONTSPLASH
		+DONTBLAST
		+NOTELEPORT
		+NOTONAUTOMAP
		+FLATSPRITE
		RSEnv_SplashRing.Kind 0;
	}

	const TIC_MAX = 4;              // splashes drawn in one tic, and in one second (a magazine of casings into a pool)
	const SEC_MAX = 40;

	static Color ColorOf(int k)
	{
		static const int C[] = { 0x5C88C8, 0x54C840, 0xA41C14, 0x7A5C38, 0x5E6630, 0xFF9028, 0xFF9028, 0xDCDCD0, 0x9048B0, 0x38383C, 0xC8B048 };
		return C[clamp(k, 0, 10)];
	}

	override void PostBeginPlay()
	{
		Super.PostBeginPlay();
		bool small = floorclip > 0;           // (TERRAIN.rsenv: smallclip)
		floorclip = 0; vel = (0, 0, 0);
		let h = RSEnv_Handler(RSENV_CvKeep.Handler("RSEnv_Handler"));
		if (!rsenv_splash || !h || !h.SplashRoom(TIC_MAX, SEC_MAX)) { Destroy(); return; }
		Actor who = target;
		double k = 0.45;
		if (!small)
		{
			k = 0.75;
			if (who && (who.bIsMonster || who.player)) k = clamp(0.5 + 0.35 * sqrt(max(who.mass, 1) / 100.0) + 0.03 * max(0.0, who.prev.z - who.pos.z), 0.6, 1.9);
		}
		SetOrigin((pos.xy, floorz + 0.4), false);
		angle = frandom[RSEnvSplash](0, 360);
		scale = (k, k);
		if (kind == 5 || kind == 6) bBright = true;
		static const String S[] = { "water", "muck", "muck", "muck", "muck", "lava", "lava", "water", "muck", "muck", "water" };
		double slow = h.pitch > 0 ? h.pitch : 1.0;
		A_StartSound("rsenv/splash/" .. S[kind], CHAN_ITEM, 0, clamp(k * 0.75, 0.2, 1.0), ATTN_IDLE, clamp((1.25 - 0.25 * k) * frandom[RSEnvSplash](0.93, 1.07) * slow, 0.4, 1.5));
		Drops(h, k, slow, small);
		target = null;
	}

	// the crown of drops, and what a hot liquid adds
	void Drops(RSEnv_Handler h, double k, double slow, bool small)
	{
		let cam = players[consoleplayer].camera;
		if (!cam || Distance2D(cam) > 1500) return;
		bool hot = kind == 5 || kind == 6;
		Color c = ColorOf(kind);
		Color g = CurSector.GetGlowColor(Sector.floor);
		if (!hot && CurSector.GetGlowHeight(Sector.floor) > 0 && (g.r | g.g | g.b))
			c = Color(int(c.r * 0.7 + g.r * 0.3), int(c.g * 0.7 + g.g * 0.3), int(c.b * 0.7 + g.b * 0.3));
		int n = small ? 2 : int(5 + 6 * k);
		for (int i = 0; i < n; i++)
		{
			FSpawnParticleParams p;
			p.texture = h.SplashTex(crandom[RSEnvSplash](0, 2));
			double b = cfrandom[RSEnvSplash](0.8, 1.2);
			p.color1 = Color(min(255, int(c.r * b)), min(255, int(c.g * b)), min(255, int(c.b * b)));
			p.style = hot ? STYLE_Add : STYLE_Normal;
			p.flags = SPF_ROLL | (hot ? SPF_FULLBRIGHT : 0);
			double a = i * 360.0 / n + cfrandom[RSEnvSplash](-20, 20), sp = cfrandom[RSEnvSplash](0.8, 1.9) * k * slow, up = cfrandom[RSEnvSplash](2.0, 4.2) * sqrt(k) * slow, fall = 0.32 * slow * slow;
			if (i % 4 == 3) { sp *= 0.25; up *= 1.35; }      // the jet in the middle
			p.pos = pos + (cos(a) * 5 * k, sin(a) * 5 * k, 1);
			p.vel = (cos(a) * sp, sin(a) * sp, up);
			p.accel = (0, 0, -fall);
			p.lifetime = int(2.0 * up / fall);                // up, down again, and gone in the liquid
			p.size = cfrandom[RSEnvSplash](2.0, 3.6) * (0.7 + 0.3 * k);
			p.startalpha = 1.0;
			p.fadestep = 0;
			p.startroll = cfrandom[RSEnvSplash](0, 360);
			p.rollvel = cfrandom[RSEnvSplash](-12, 12) * slow;
			level.SpawnParticle(p);
		}
		if (!hot) return;
		for (int i = 0; i < (small ? 1 : 3); i++)
		{
			FSpawnParticleParams p;
			p.texture = h.SplashTex(3);
			p.color1 = 0xFFFFFF;
			p.style = STYLE_Translucent;
			p.flags = SPF_ROLL;
			p.pos = pos + (cfrandom[RSEnvSplash](-6, 6), cfrandom[RSEnvSplash](-6, 6), 4);
			p.vel = (cfrandom[RSEnvSplash](-0.2, 0.2), cfrandom[RSEnvSplash](-0.2, 0.2), cfrandom[RSEnvSplash](0.5, 1.0)) * slow;
			p.lifetime = int(crandom[RSEnvSplash](24, 40) / slow);
			p.size = 6 * k + 3; p.sizestep = 0.25 * slow;
			p.startalpha = 0.5; p.fadestep = 0.5 / p.lifetime;
			p.startroll = cfrandom[RSEnvSplash](0, 360);
			level.SpawnParticle(p);
		}
	}
	States { Spawn: RSWA ABCDEFGH 3; Stop; }
}
class RSEnv_SplashWater : RSEnv_SplashRing {}
class RSEnv_SplashNukage : RSEnv_SplashRing { Default { RSEnv_SplashRing.Kind 1; } States { Spawn: RSWB ABCDEFGH 3; Stop; } }
class RSEnv_SplashBlood : RSEnv_SplashRing { Default { RSEnv_SplashRing.Kind 2; } States { Spawn: RSWC ABCDEFGH 3; Stop; } }
class RSEnv_SplashSlime : RSEnv_SplashRing { Default { RSEnv_SplashRing.Kind 3; } States { Spawn: RSWE ABCDEFGH 3; Stop; } }
class RSEnv_SplashSludge : RSEnv_SplashRing { Default { RSEnv_SplashRing.Kind 4; } States { Spawn: RSWF ABCDEFGH 3; Stop; } }
class RSEnv_SplashLava : RSEnv_SplashRing { Default { RSEnv_SplashRing.Kind 5; } States { Spawn: RSWG ABCDEFGH 4; Stop; } }
class RSEnv_SplashHotRock : RSEnv_SplashRing { Default { RSEnv_SplashRing.Kind 6; } States { Spawn: RSWG ABC 2; Stop; } }
class RSEnv_SplashMilk : RSEnv_SplashRing { Default { RSEnv_SplashRing.Kind 7; } States { Spawn: RSWH ABCDEFGH 3; Stop; } }
class RSEnv_SplashPurple : RSEnv_SplashRing { Default { RSEnv_SplashRing.Kind 8; } States { Spawn: RSWI ABCDEFGH 3; Stop; } }
class RSEnv_SplashTar : RSEnv_SplashRing { Default { RSEnv_SplashRing.Kind 9; } States { Spawn: RSWJ ABCDEFGH 4; Stop; } }
class RSEnv_SplashYellow : RSEnv_SplashRing { Default { RSEnv_SplashRing.Kind 10; } States { Spawn: RSWK ABCDEFGH 3; Stop; } }

extend class RSEnv_Handler
{
	transient int splTic, splN, splSec, splSecN;
	transient TextureID splTex[4];
	bool SplashRoom(int aTic, int aSec)
	{
		if (splTic != level.maptime) { splTic = level.maptime; splN = 0; }
		if (splSec != level.maptime / 35) { splSec = level.maptime / 35; splSecN = 0; }
		if (splN >= aTic || splSecN >= aSec) return false;
		splN++; splSecN++;
		return true;
	}
	TextureID SplashTex(int i)
	{
		static const String N[] = { "RSWDA0", "RSWDB0", "RSWDC0", "RSWSA0" };
		if (!splTex[i].IsValid()) splTex[i] = TexMan.CheckForTexture(N[i], TexMan.Type_Any);
		return splTex[i];
	}
}
