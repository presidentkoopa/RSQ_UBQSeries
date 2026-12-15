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
		let f = RSQGN_FireBloom(Actor.Spawn("RSQGN_FireBloom", nade.pos + (0, 0, 3)));
		if (!f) return;
		double a = frandom[RSQGN_Bloom](0, 360);
		double v = frandom[RSQGN_Bloom](0.8, 2.0);
		f.vel = (cos(a) * v, sin(a) * v, frandom[RSQGN_Bloom](1.0, 2.5));
		f.Start(0.12, 0.0, 2);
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
		QGVF AB 1 Bright;
		QGVF CDEF 2 Bright;
		QGVF GH 1 Bright;
		Stop;
	}
}
