// THE FIRE BLOOM (owner 2026-12-15 15:30: "bd22 flamethrower has a cool glow effect to it i'd like to see used in our grenade
// explosions"; 15:33: "dont put it in the options"). Part of every fireball blast (frag, impact, incendiary), on both blast
// styles, with Brutal Doom 22 loaded; without it, nothing (its fire is Brutal Doom's own art).
//
// WHAT THE FLAMETHROWER'S GLOW IS (brutal22test6 actors/Weapons/Flamethrower.dec, FlamethrowerProjectileNew): no light at
// all. Each flame is the FLXB fire animation drawn Add at alpha 0.9, growing +0.05 scale a tic from 0.15, throwing
// Shotgunparticles2 sparks; where the flames overlap, the colours add toward white. That is the glow.
// HERE: a burst of those flames thrown out from the blast in every direction and slowing to a stop (friction), a few
// bigger slow ones in the middle for the white-hot core, all growing as the flamethrower's do and fading over their last
// tics, plus the flamethrower's sparks. A look only: no damage, no collision (+NOINTERACTION), nothing that thinks past
// its ~20 tics. 18 flames and 6 sparks a blast.
// SIZE: FLXB is 128 x 128, so a scale of 1 is a 128-unit flame. The flamethrower's grow to ~1.0 while flying 50 units a tic;
// a blast's stay near it, so they stay smaller: the ring's end near 0.45 (~58 units), the core's near 0.8 (~100).
// ONLY THE HOT FRAMES (owner 15:39: "three or four crimson plumes ... i do not care for those"): BD's flame burns down to
// dark crimson smoke from frame M on (FLXBM-T); these stop at L, fading out over their last 5 tics, and grow faster to
// reach the same size in 12 tics.
class RSQGN_FireBloom : Actor
{
	double grow;
	int life;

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

	static bool On()
	{
		// Brutal Doom 22's flamethrower flame, by name at run time (a class written as a literal is checked when the
		// script compiles, and without Brutal Doom it does not exist): its art is the bloom's
		Name n = 'FlamethrowerProjectileNew';
		class<Actor> bd = n;
		return bd != null;
	}

	// a blast at `at`: the bloom, sized by BIG BANG's radius factor (rk). shade: 0 the flame's own colours (the fireball
	// kinds), else the kind's colour (owner 2026-12-15 15:41 "spice up the grenades": freeze, stun, flash, charm and infight
	// burst in their own colour -- AddShaded: the flame's shape in that colour, adding toward white where they overlap)
	static void Burst(Actor at, double rk = 1.0, int shade = 0)
	{
		if (!at || !On()) return;
		Vector3 c = at.pos + (0, 0, 12);
		// the core: four big slow flames on the blast itself
		for (int i = 0; i < 4; i++)
		{
			let f = RSQGN_FireBloom(Actor.Spawn("RSQGN_FireBloom", c + (frandom[RSQGN_Bloom](-6, 6), frandom[RSQGN_Bloom](-6, 6), frandom[RSQGN_Bloom](0, 10))));
			if (!f) continue;
			double a = frandom[RSQGN_Bloom](0, 360);
			f.vel = (cos(a), sin(a), frandom[RSQGN_Bloom](0.6, 1.6)) * frandom[RSQGN_Bloom](0.5, 1.5);
			f.Start(0.3 * rk, 0.04 * rk, random[RSQGN_Bloom](0, 3));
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
			f.Start(0.12 * rk, 0.028 * rk, random[RSQGN_Bloom](0, 2));
			f.Tint(shade);
		}
		// the flamethrower's own sparks, by name
		Name spn = 'Shotgunparticles2';
		class<Actor> sp = spn;
		if (sp) for (int i = 0; i < 6; i++)
		{
			let s = Actor.Spawn(sp, c);
			if (!s) continue;
			double a = frandom[RSQGN_Bloom](0, 360);
			double v = frandom[RSQGN_Bloom](4, 10);
			s.vel = (cos(a) * v, sin(a) * v, frandom[RSQGN_Bloom](2, 8));
		}
	}

	void Tint(int shade)
	{
		if (shade == 0) return;
		A_SetRenderStyle(alpha, STYLE_AddShaded);
		SetShade(shade);
	}

	// THE FUSE'S LAST SECOND (owner 15:41 "spice up the grenades"): a lit grenade spits the flamethrower's sparks, faster as
	// it runs out -- every 4 tics in its last second, every 2 in its last half second. Brutal Doom 22 only.
	static void FuseSparks(Actor nade, int fuse)
	{
		if (!nade || fuse > TICRATE || !On()) return;
		int every = fuse > TICRATE / 2 ? 4 : 2;
		if (level.maptime % every) return;
		Name spn = 'Shotgunparticles2';
		class<Actor> sp = spn;
		if (!sp) return;
		let s = Actor.Spawn(sp, nade.pos + (0, 0, 3));
		if (!s) return;
		double a = frandom[RSQGN_Bloom](0, 360);
		double v = frandom[RSQGN_Bloom](1.5, 4.0);
		s.vel = (cos(a) * v, sin(a) * v, frandom[RSQGN_Bloom](2.0, 5.0));
		s.A_SetScale(0.06);
	}

	void Start(double s, double g, int skip)
	{
		A_SetScale(s, s);
		grow = g;
		life = 12 - skip;
		// a few start a frame or two in, so the flames are not in step
		for (int i = 0; i < skip && CurState; i++) SetState(CurState.NextState);
		if (random[RSQGN_Bloom](0, 1)) scale.x = -scale.x;   // mirrored half the time, as BD's impact flames are
	}

	override void Tick()
	{
		if (isFrozen()) return;
		// fly and slow (the flamethrower's flames keep their speed; a blast's are thrown and stop)
		SetOrigin(pos + vel, true);
		vel *= 0.86;
		vel.z += 0.06;   // heat rises
		double sx = abs(scale.x) + grow;
		scale.x = scale.x < 0 ? -sx : sx;
		scale.y += grow;
		life--;
		if (life < 5) alpha = max(0.0, 0.9 * life / 5.0);
		if (life <= 0) { Destroy(); return; }
		if (tics != -1 && --tics <= 0) { if (!SetState(CurState.NextState)) return; }
	}

	States
	{
	Spawn:
		FLXB ABCDEFGHIJKL 1 Bright;
		Stop;
	}
}
