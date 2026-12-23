// THE FIRE BLOOM (owner 2026-12-15 15:30: Brutal Doom 22's flamethrower glow in our grenade blasts; 15:33 "dont put it in
// the options"; 15:47: "i didn't say go get sgt 4s art over MINE"). The flamethrower's TECHNIQUE on the pack's OWN art: the
// incendiary's PS1 flames (QGVF, RSQGN_Flame's art through psx.fp) drawn Add, thrown out of the blast and slowing, growing as
// they go, a few bigger slow ones in the middle, so where they overlap the colours add toward white-hot. Every fireball
// blast (frag, impact, incendiary a third bigger); the other kinds in their own colour (AddShaded). No Brutal Doom art, so it
// works with or without it. A look only: no damage, no collision, nothing past ~12 tics. 18 flames a blast.
class RSQGN_FireBloom : Actor
{
	double grow;
	int life;
	double a0;   // the alpha it started with (the fade is from there)

	Default
	{
		+NOINTERACTION
		+NOBLOCKMAP
		+NOGRAVITY
		+DONTSPLASH
		+NOTONAUTOMAP
		+FORCEXYBILLBOARD
		RenderStyle "Add";
		Alpha 0.9;
		Scale 0.2;
	}

	static bool On() { return true; }   // our own art: always

	// a blast at `at`: the bloom, sized by BIG BANG's radius factor (rk). shade: 0 the flame's own colours (the fireball
	// kinds), else the kind's colour (owner 2026-12-15 15:41 "spice up the grenades": freeze, stun, flash, charm and infight
	// burst in their own colour -- AddShaded: the flame's shape in that colour, adding toward white where they overlap)
	static void Burst(Actor at, double rk = 1.0, int shade = 0)
	{
		if (!at || !On()) return;
		Vector3 c = at.pos + (0, 0, 12);
		// BLAST QUALITY, CHEAP (owner 2026-12-23; explosions.zs RSQGN_Fx.Cheap): the same eighteen flames, thrown the same
		// way, each one still picture of the flame as a particle: it slows to a stop over its life, grows and fades
		if (RSQGN_Fx.Cheap()) { CheapBurst(at, c, rk, shade); return; }
		// the core: four big slow flames on the blast itself
		for (int i = 0; i < 4; i++)
		{
			let f = RSQGN_FireBloom(Actor.Spawn("RSQGN_FireBloom", c + (frandom[RSQGN_Bloom](-6, 6), frandom[RSQGN_Bloom](-6, 6), frandom[RSQGN_Bloom](0, 10))));
			if (!f) continue;
			double a = frandom[RSQGN_Bloom](0, 360);
			f.vel = (cos(a), sin(a), frandom[RSQGN_Bloom](0.6, 1.6)) * frandom[RSQGN_Bloom](0.5, 1.5);
			f.Start(1.0 * rk, 0.09 * rk, random[RSQGN_Bloom](0, 3));
			f.Tint(shade);
		}
		// the ring: fourteen thrown out low and wide, a few up
		for (int i = 0; i < 14; i++)
		{
			let f = RSQGN_FireBloom(Actor.Spawn("RSQGN_FireBloom", c));
			if (!f) continue;
			double a = i * (360.0 / 14) + frandom[RSQGN_Bloom](-12, 12);
			double sp = frandom[RSQGN_Bloom](5.0, 9.0) * rk;
			f.vel = (cos(a) * sp, sin(a) * sp, frandom[RSQGN_Bloom](0.5, 3.5));
			f.Start(0.45 * rk, 0.07 * rk, random[RSQGN_Bloom](0, 2));
			f.Tint(shade);
		}
	}

	static void CheapFlame(Actor at, Vector3 p, Vector3 v, double s, double g, int skip, int shade)
	{
		static const int FR[] = { 2, 3, 4, 5 };            // QGVF C, D, E, F: the flame's full frames
		TextureID tex; double px;
		[tex, px] = RSQGN_Fx.TexOf(at, Actor.GetSpriteIndex('QGVF'), FR[skip & 3]);
		int life = 12 - skip;
		// thrown and slowing to a stop (the flames' own x0.86 a tic carries them about 7 tics of their first speed; a
		// steady slowing to nothing over the life carries them 6), and heat rises
		Vector3 acc = -v / life + (0, 0, 0.06);
		RSQGN_Fx.TexPix(at, tex, p, v, acc, px * s, px * g, life, 0.9, shade == 0 ? 0xFFFFFF : shade, true, true);
	}
	static void CheapBurst(Actor at, Vector3 c, double rk, int shade)
	{
		for (int i = 0; i < 4; i++)
		{
			Vector3 p = c + (frandom[RSQGN_Bloom](-6, 6), frandom[RSQGN_Bloom](-6, 6), frandom[RSQGN_Bloom](0, 10));
			double a = frandom[RSQGN_Bloom](0, 360);
			Vector3 v = (cos(a), sin(a), frandom[RSQGN_Bloom](0.6, 1.6)) * frandom[RSQGN_Bloom](0.5, 1.5);
			CheapFlame(at, p, v, 1.0 * rk, 0.09 * rk, random[RSQGN_Bloom](0, 3), shade);
		}
		for (int i = 0; i < 14; i++)
		{
			double a = i * (360.0 / 14) + frandom[RSQGN_Bloom](-12, 12);
			double sp = frandom[RSQGN_Bloom](5.0, 9.0) * rk;
			Vector3 v = (cos(a) * sp, sin(a) * sp, frandom[RSQGN_Bloom](0.5, 3.5));
			CheapFlame(at, c, v, 0.45 * rk, 0.07 * rk, random[RSQGN_Bloom](0, 2), shade);
		}
	}

	void Tint(int shade)
	{
		if (shade == 0) return;
		A_SetRenderStyle(alpha, STYLE_AddShaded);
		SetShade(shade);
	}

	// THE FUSE'S LAST SECOND (owner 15:41 "spice up the grenades"): a lit grenade spits small sparks of the incendiary's PS1
	// fire, faster as it runs out -- every 4 tics in its last second, every 2 in its last half second
	static void FuseSparks(Actor nade, int fuse)
	{
		if (!nade || fuse > TICRATE) return;
		int every = fuse > TICRATE / 2 ? 4 : 2;
		if (level.maptime % every) return;
		// NOT IN YOUR FACE (owner 2026-12-15 16:45, a screenshot: "why am i firing massive particle streams out of my
		// grenade"): a spark an arm's length from the eye fills the view, and a fast grenade leaves a stream of them. None
		// while it is within 96 units of a player or still flying fast; and they are two thirds the size
		if (nade.vel.Length() > 6.0) return;
		for (int i = 0; i < MAXPLAYERS; i++) if (playeringame[i] && players[i].mo && nade.Distance3D(players[i].mo) < 96.0) return;
		let f = RSQGN_FireBloom(Actor.Spawn("RSQGN_FireBloom", nade.pos + (0, 0, 3)));
		if (!f) return;
		double a = frandom[RSQGN_Bloom](0, 360);
		double v = frandom[RSQGN_Bloom](0.8, 2.0);
		f.vel = (cos(a) * v, sin(a) * v, frandom[RSQGN_Bloom](1.0, 2.5));
		f.Start(0.08, 0.0, 2);
	}

	void Start(double s, double g, int skip)
	{
		A_SetScale(s, s);
		grow = g;
		a0 = alpha;
		life = 12 - skip;
		// a few start a frame or two in, so the flames are not in step
		for (int i = 0; i < skip && CurState; i++) SetState(CurState.NextState);
		if (random[RSQGN_Bloom](0, 1)) scale.x = -scale.x;   // mirrored half the time, as BD's impact flames are
	}

	double clk;   // the world's time not yet stepped (RSQ SlowMo: RSQGN_Clock, as the blasts' own pieces run)

	// IN SLOW MOTION (RSQGN_Clock.W: the world's speed) each step waits for a whole tic of the world's time, so the fire
	// flies, grows and burns out as slowly as the world does; at full speed it steps every tic
	override void Tick()
	{
		if (isFrozen()) return;
		clk += RSQGN_Clock.W();
		while (clk >= 1.0)
		{
			clk -= 1.0;
			if (!StepOnce()) return;
		}
	}

	// one tic of the world: fly and slow, grow, fade at the end, the next frame. False when it is gone.
	bool StepOnce()
	{
		// fly and slow (the flamethrower's flames keep their speed; a blast's are thrown and stop)
		SetOrigin(pos + vel, true);
		vel *= 0.86;
		vel.z += 0.06;   // heat rises
		double sx = abs(scale.x) + grow;
		scale.x = scale.x < 0 ? -sx : sx;
		scale.y += grow;
		life--;
		if (life < 5) alpha = max(0.0, a0 * life / 5.0);
		if (life <= 0) { Destroy(); return false; }
		if (tics != -1 && --tics <= 0) { if (!SetState(CurState.NextState)) return false; }
		return !bDestroyed;
	}

	States
	{
	Spawn:
		QGVF AB 1 Bright;
		QGVF CDEF 2 Bright;
		QGVF GH 1 Bright;
		Stop;
	}
}

// ---------------------------------------------------------------------------------------------------------------------
// EVERY KIND ITS OWN (owner 2026-12-15 15:54: every grenade spiced up; 15:51: "all of our explosions are different right now
// and i expect that not to change"). The flamethrower's technique -- pieces thrown out of the blast and slowing, growing as
// they go, drawn so they add up where they overlap -- on EACH KIND'S OWN ART, each its own shape:
//   FREEZE:  its frost bursts (QGIC, RSQGN_FrostBurst's art) blown out low along the floor in a cold ring, a frost core.
//   STUN:    its own pixel (RSQGNPX, the stun arcs' art) as a crackling sphere of particles popping out and swelling.
//   FLASH:   its bloom flare (QGHF, RSQGN_Bloom's art) -- a white-hot core and flares flung out at eye height.
//   CHARM:   its twinkles (QE01 V, the charm twinkles' art) spiralling up and out, pink.
//   INFIGHT: its haze (QGCL, RSQGN_Haze's art) in its green, shoved out hard and fast, angry.
//   SMOKE:   its puffs (QGVS, the smoke puffs' art), not a glow: a whoomp of puffs thrown out low and swelling, see-through.
// ---------------------------------------------------------------------------------------------------------------------
class RSQGN_FrostBloom : RSQGN_FireBloom
{
	States { Spawn: QGIC AB 1 Bright; QGIC CFGHI 2 Bright; Stop; }
}
class RSQGN_FlashBloom : RSQGN_FireBloom
{
	States { Spawn: QGHF ABCDEFGHIJKL 1 Bright; Stop; }
}
class RSQGN_CharmBloom : RSQGN_FireBloom
{
	States { Spawn: QE01 V 12 Bright; Stop; }
}
class RSQGN_InfightBloom : RSQGN_FireBloom
{
	States { Spawn: QGCL ABCDEFGHIJKL 1 Bright; Stop; }
}
class RSQGN_SmokeBloom : RSQGN_FireBloom
{
	Default { RenderStyle "Translucent"; Alpha 0.7; }
	States { Spawn: QGVS ABCDEFGHIJKL 1; Stop; }
}

class RSQGN_KindBloom play
{
	static void Throw(class<RSQGN_FireBloom> cls, Vector3 c, int n, double sp0, double sp1, double up0, double up1,
		double s, double g, int shade, double turn = 0)
	{
		for (int i = 0; i < n; i++)
		{
			let f = RSQGN_FireBloom(Actor.Spawn(cls, c));
			if (!f) continue;
			double a = i * 360.0 / max(n, 1) + frandom[RSQGN_Bloom](-10, 10);
			double sp = frandom[RSQGN_Bloom](sp0, sp1);
			Vector2 d = (cos(a), sin(a));
			Vector2 t = (-d.y, d.x) * turn;   // a sideways push (the charm's spiral)
			f.vel = (d.x * sp + t.x, d.y * sp + t.y, frandom[RSQGN_Bloom](up0, up1));
			f.Start(s, g, random[RSQGN_Bloom](0, 2));
			f.Tint(shade);
		}
	}

	static void Go(Actor at, int k)
	{
		if (!at) return;
		Vector3 c = at.pos + (0, 0, 10);
		switch (k)
		{
		case RSQGN_Kind.FREEZE:
			Throw("RSQGN_FrostBloom", c, 4, 0.3, 1.2, 0.3, 1.2, 3.0, 0.22, 0);             // the frost core
			Throw("RSQGN_FrostBloom", c - (0, 0, 6), 16, 9.0, 13.0, -0.2, 0.4, 1.4, 0.14, 0);   // the cold ring, low
			break;
		case RSQGN_Kind.STUN:
			Crackle(at, 0xAA50FF);
			break;
		case RSQGN_Kind.FLASH:
			Throw("RSQGN_FlashBloom", c + (0, 0, 14), 3, 0.2, 0.8, 0.2, 0.8, 0.7, 0.06, 0);    // the white-hot core
			Throw("RSQGN_FlashBloom", c + (0, 0, 14), 10, 7.0, 11.0, 0.5, 2.0, 0.25, 0.035, 0); // flares at eye height
			break;
		case RSQGN_Kind.CHARM:
			Throw("RSQGN_CharmBloom", c, 12, 3.0, 5.0, 2.0, 4.0, 1.2, 0.12, 0xFF6EBE, 3.0);     // spiralling up and out
			break;
		case RSQGN_Kind.INFIGHT:
			Throw("RSQGN_InfightBloom", c, 3, 0.3, 1.0, 0.3, 1.0, 0.35, 0.04, 0x3CDC5A);
			Throw("RSQGN_InfightBloom", c, 10, 11.0, 15.0, 0.0, 1.5, 0.2, 0.03, 0x3CDC5A);     // shoved out hard
			break;
		case RSQGN_Kind.SMOKE:
			Throw("RSQGN_SmokeBloom", c - (0, 0, 6), 12, 6.0, 9.0, 0.0, 0.6, 0.35, 0.05, 0);    // the whoomp, low
			break;
		}
	}

	// STUN: its own pixel (RSQGNPX) as a sphere of particles popping out, swelling and adding up where they cross (the
	// engine's particles: RSQ SlowMo cannot slow them, so they are spawned slowed, as the stun ring is)
	static void Crackle(Actor at, int rgb)
	{
		double w = RSQGN_Clock.W();
		FSpawnParticleParams pp;
		pp.texture = TexMan.CheckForTexture("RSQGNPX", TexMan.Type_Any);
		pp.color1 = rgb; pp.style = STYLE_Add; pp.flags = SPF_FULLBRIGHT; pp.lifetime = RSQGN_Clock.Life(12, w);
		pp.size = 5; pp.sizestep = 0.9 * w; pp.startalpha = 0.9; pp.fadestep = -1;
		pp.startroll = 0; pp.rollvel = 0; pp.rollacc = 0;
		for (int i = 0; i < 40; i++)
		{
			double a = frandom[RSQGN_Bloom](0, 360), e = frandom[RSQGN_Bloom](-60, 70);
			double v = frandom[RSQGN_Bloom](4.0, 9.0);
			pp.pos = at.pos + (0, 0, 20);
			pp.vel = (cos(a) * cos(e) * v, sin(a) * cos(e) * v, sin(e) * v) * w;
			pp.accel = -pp.vel * 0.08 * w;
			at.Level.SpawnParticle(pp);
		}
	}
}

