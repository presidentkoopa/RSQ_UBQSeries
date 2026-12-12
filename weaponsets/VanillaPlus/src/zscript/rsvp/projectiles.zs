// What Vanilla+'s guns throw that Doom has no actor for: RS_VR_Weapons' own (WM_BolterBolt, WM_FlameShot,
// WM_NapalmShot, WM_UnmakerBolt, WM_LauncherGrenade, RS_Ballistics' heavy BFG ball), as stock QZD actors.
// The flame and the Unmaker are drawn with RS Ballistics' own flipbooks rendered for QZD (tools/fxsprites.py).

// the Bolter's bolt (RS: RSB_PlasmaBall with Damage 20)
class RSVP_BolterBolt : PlasmaBall
{
	Default
	{
		Damage 20;
		Speed 28;
	}
}

// the BFG 10000's ball (RS: RSB_BFGBallHeavy): heavier than Doom's
class RSVP_BFGBallHeavy : BFGBall
{
	Default
	{
		Damage 140;
		Speed 22;
	}
}

// THE FLAME CANNON'S STREAM, in BD22 VR's way (its Flamethrower2 / FlameCannon: a fast run of flame projectiles that grow
// and slow as they burn out, sparks round them, fire left where they land, BD22's own red flares; brutal22test6 Flamethrower.dec
// as rsq/flamespout.zs reads it), drawn with RS Ballistics' own fire: its volumetric fireball and smoke flipbooks (RS
// Ballistics tools/gen_flipbooks.py, rendered for QZD by tools/fxsprites.py: RVFB / RVFC fireballs, RVSM smoke).
// The flame is the fireball's hot third only, drawn ADDITIVE so it glows, with a soft glow halo riding with every other one
// (RVGW A) and an orange light on one in three. RS_VR_Weapons' numbers: WM_FlameShot radius 6, height 8, speed 26, fire,
// 11-17 a hit.
class RSVP_FlameShot : Actor
{
	int life;
	bool second, lit;
	Default
	{
		Projectile;
		Radius 6;
		Height 8;
		Speed 26;
		DamageType "Fire";
		DamageFunction (random(11, 17));
		RenderStyle "Add";
		Alpha 1.0;
		Scale 0.10;
		+DONTSPLASH
		+FORCEXYBILLBOARD
		+ROLLSPRITE
		+NODAMAGETHRUST
		SeeSound "";
		DeathSound "";
	}
	const BURN = 24;		// tics before it has burnt out
	override void PostBeginPlay()
	{
		Super.PostBeginPlay();
		second = random(0, 1) == 1;
		roll = frandom(0, 360);
		lit = random(0, 2) == 0;	// one in three carries the stream's light (Quest: few lights)
		if (lit)
			A_AttachLight('flame', DynamicLight.PointLight, Color(255, 150, 60), 64, 0);
		if (second)
		{
			let g = Spawn('RSVP_FlameGlow', pos);
			if (g)
				g.vel = vel;
		}
	}
	override void Tick()
	{
		Super.Tick();
		if (isFrozen() || !InStateSequence(CurState, ResolveState("Spawn")))
			return;
		life++;
		// it grows, slows and rises as it burns (BD22's flames: bigger and lazier down the stream)
		scale = (0.10 + life * 0.032, 0.10 + life * 0.032) * (bMISSILE ? 1.0 : 1.1);
		vel *= 0.955;
		vel.z += 0.10;
		roll += second ? 6 : -6;
		frame = clamp(life * 12 / BURN, 0, 11);
		alpha = life < BURN - 6 ? 1.0 : (BURN - life) / 6.0;
		if (lit && life % 2 == 0 && life < 10)
			A_AttachLight('flame', DynamicLight.PointLight, Color(255, random(130, 170), 50), random(56, 72), 0, DynamicLight.LF_DONTLIGHTSELF);
		if (life % 3 == 0)		// embers
			A_SpawnParticle(Color(255, random(120, 200), 40), SPF_FULLBRIGHT | SPF_RELATIVE, random(10, 18), frandom(1.5, 3.0), 0,
				frandom(-4, 4), frandom(-4, 4), frandom(-2, 6), frandom(-1, 1), frandom(-1, 1), frandom(0.5, 2.0), accelz: -0.08);
		if (life % 6 == 5)
			Spawn('RSVP_FlameSmoke', pos + (0, 0, 6));
		if (life == 10)
			A_RemoveLight('flame');
		if (life >= BURN)
			Destroy();
	}
	States
	{
	Spawn:
		RVFB A -1 Bright NoDelay { if (second) sprite = GetSpriteIndex('RVFC'); }
		Stop;
	Death:
		TNT1 A 0
		{
			A_RemoveLight('flame');
			// 2026-12-12 code read: was XF_NOTMISSILE, which made the flame itself the source (RADF_SOURCEISSPOT): the
			// shooter was burnt by his own flames dying near him and got no credit for the kills. With no flags the
			// source is the shooter (target), and without XF_HURTSOURCE he is spared. The floor fire carries him too.
			A_Explode(6, 40, 0, false, 40, damagetype: 'Fire');
			if (random(0, 2) == 0)
			{
				let b = Spawn('RSVP_FlameBurn', pos);
				if (b) b.target = target;
			}
			for (int k = 0; k < 6; k++)
				A_SpawnParticle(Color(255, random(110, 190), 30), SPF_FULLBRIGHT, random(12, 22), frandom(2, 4), 0,
					0, 0, 2, frandom(-3, 3), frandom(-3, 3), frandom(1, 4), accelz: -0.25);
		}
		RVFB IJKL 2 Bright { alpha *= 0.7; }
		Stop;
	}
}

// the glow round the stream: a soft orange halo that rides with a flame, larger than it, and fades as it does
class RSVP_FlameGlow : Actor
{
	int life;
	Default
	{
		+NOINTERACTION
		+FORCEXYBILLBOARD
		RenderStyle "Add";
		Alpha 0.55;
		Scale 0.3;
	}
	override void Tick()
	{
		Super.Tick();
		if (isFrozen())
			return;
		life++;
		vel *= 0.955;
		vel.z += 0.10;
		scale = (0.3 + life * 0.06, 0.3 + life * 0.06);
		alpha = 0.55 * (1.0 - life / 22.0);
		if (life >= 22)
			Destroy();
	}
	States
	{
	Spawn:
		RVGW A -1 Bright;
		Stop;
	}
}

// fire left where a flame lands (BD22's flames set the floor alight): it burns a while and hurts what stands in it
class RSVP_FlameBurn : Actor
{
	int life;
	Default
	{
		+NOBLOCKMAP
		+NOGRAVITY
		+DONTSPLASH
		+FORCEXYBILLBOARD
		+NOINTERACTION
		RenderStyle "Add";
		Alpha 1.0;
		Scale 0.35;
	}
	override void PostBeginPlay()
	{
		Super.PostBeginPlay();
		A_AttachLight('burn', DynamicLight.RandomFlickerLight, Color(255, 120, 40), 40, 56);
	}
	override void Tick()
	{
		Super.Tick();
		if (isFrozen())
			return;
		life++;
		frame = 3 + (life / 3) % 6;		// the fireball's burning frames, over and over
		scale = (0.35, 0.45) * (1.0 + 0.08 * sin(life * 37.0));
		// 2026-12-12 code read: the source is the shooter (target, set by the flame that lit it), who is spared and gets
		// the credit; was XF_NOTMISSILE with no target, which burnt the player standing in it and credited nobody
		if (life % 7 == 0)
			A_Explode(3, 40, 0, false, 40, damagetype: 'Fire');
		if (life % 9 == 0)
			Spawn('RSVP_FlameSmoke', pos + (frandom(-6, 6), frandom(-6, 6), 14));
		if (life % 4 == 0)
			A_SpawnParticle(Color(255, random(120, 200), 40), SPF_FULLBRIGHT, random(14, 24), frandom(1.5, 2.5), 0,
				frandom(-8, 8), frandom(-8, 8), 4, 0, 0, frandom(1, 2.5));
		if (life > 70)
		{
			alpha -= 0.05;
			if (alpha <= 0)
				Destroy();
		}
	}
	States
	{
	Spawn:
		RVFC D -1 Bright;
		Stop;
	}
}

// the smoke the stream leaves (RS Ballistics' smoke flipbook): rises, spreads, thins
class RSVP_FlameSmoke : Actor
{
	Default
	{
		+NOINTERACTION
		+FORCEXYBILLBOARD
		RenderStyle "Translucent";
		Alpha 0.25;
		Scale 0.5;
	}
	States
	{
	Spawn:
		RVSM ABCDEFGHIJKL 3
		{
			vel.z = 0.8;
			scale *= 1.06;
			alpha *= 0.93;
		}
		Stop;
	}
}

// the napalm (RS WM_NapalmShot: the flame at speed 19): it drops, and always burns where it lands, longer and wider
class RSVP_NapalmShot : RSVP_FlameShot
{
	Default
	{
		Speed 19;
		-NOGRAVITY
		Gravity 0.35;
	}
	States
	{
	Death:
		TNT1 A 0
		{
			A_RemoveLight('flame');
			A_Explode(8, 48, 0, false, 48, damagetype: 'Fire');	// 2026-12-12 code read: the shooter's, as the flame's
			let b = Spawn('RSVP_FlameBurn', pos);
			if (b)
			{
				b.scale *= 1.4;
				b.target = target;
			}
		}
		RVFB HJLN 2;
		Stop;
	}
}

// THE UNMAKER'S BOLT (RS WM_UnmakerBolt: a fast round, 101 on the hit and 51 out to 151; a cell a tic). Its glow is RS
// Ballistics' fireball turned blood red over a white-hot core (tools/fxsprites.py RVUM): a red streak behind it, a burst
// and a red light where it lands.
class RSVP_UnmakerBolt : FastProjectile
{
	Default
	{
		Radius 2;
		Height 2;
		Speed 500;
		DamageFunction 101;
		MissileType "RSVP_UnmakerTrail";
		MissileHeight 8;
		RenderStyle "Add";
		Scale 0.22;
		+DONTSPLASH
		+NOEXTREMEDEATH
		+FORCEXYBILLBOARD
	}
	States
	{
	Spawn:
		RVGW B 1 Bright;
		Loop;
	Death:
		TNT1 A 0
		{
			A_Explode(51, 151, 0);
			if (random(0, 1) == 0)	// a burst every other bolt: the gun fires one a tic
				Spawn('RSVP_UnmakerBurst', pos);
			for (int k = 0; k < 4; k++)
				A_SpawnParticle(Color(255, random(20, 80), 20), SPF_FULLBRIGHT, random(8, 14), frandom(2, 4), 0,
					0, 0, 0, frandom(-4, 4), frandom(-4, 4), frandom(-2, 4), accelz: -0.3);
		}
		TNT1 A 1;
		Stop;
	}
}

class RSVP_UnmakerTrail : Actor
{
	Default
	{
		+NOINTERACTION
		+NOBLOCKMAP
		+FORCEXYBILLBOARD
		RenderStyle "Add";
		Alpha 0.8;
		Scale 0.16;
	}
	States
	{
	Spawn:
		RVGW B 1 Bright NoDelay
		{
			A_SpawnParticle(Color(255, 40, 20), SPF_FULLBRIGHT, 8, 5, sizestep: -0.5);
			A_SpawnParticle(Color(255, 230, 210), SPF_FULLBRIGHT, 4, 2);
		}
		RVGW BBB 1 Bright { alpha *= 0.6; scale *= 0.8; }
		Stop;
	}
}

// where a bolt lands: the white-hot core blooming to blood red, a short red light
class RSVP_UnmakerBurst : Actor
{
	Default
	{
		+NOINTERACTION
		+FORCEXYBILLBOARD
		+ROLLSPRITE
		RenderStyle "Add";
		Alpha 1.0;
		Scale 0.25;
	}
	States
	{
	Spawn:
		RVUM A 1 Bright NoDelay
		{
			roll = frandom(0, 360);
			A_AttachLight('hit', DynamicLight.PointLight, Color(255, 30, 20), 80, 0);
			let g = Spawn('RSVP_UnmakerFlash', pos);
		}
		RVUM BCDEFGHIJ 1 Bright { scale *= 1.18; }
		RVUM J 1 Bright { A_RemoveLight('hit'); alpha = 0.6; }
		RVUM J 1 Bright { alpha = 0.3; }
		Stop;
	}
}

// the white-hot flash under a bolt's burst (RVGW C, then blood red)
class RSVP_UnmakerFlash : Actor
{
	Default
	{
		+NOINTERACTION
		+FORCEXYBILLBOARD
		RenderStyle "Add";
		Alpha 0.9;
		Scale 0.6;
	}
	States
	{
	Spawn:
		RVGW CC 1 Bright { scale *= 1.3; }
		RVGW BBBB 1 Bright { scale *= 1.1; alpha *= 0.7; }
		Stop;
	}
}

// a spent shell out of a pump gun's side port (RS_VR_Weapons' shell, the cards' roundmodel; MODELDEF.rsvprsr), and its
// bounce (RS Ballistics' shell casing sounds)
class RSVP_SpentShell : Actor
{
	Default
	{
		Radius 2;
		Height 2;
		+MISSILE
		+DROPOFF
		+NOBLOCKMAP
		+NOTELEPORT
		+DONTSPLASH
		+CANNOTPUSH
		+THRUACTORS
		-NOGRAVITY
		Gravity 0.7;
		BounceType "Doom";
		BounceFactor 0.35;
		WallBounceFactor 0.35;
		BounceCount 3;
		BounceSound "rsvp/shellcase";
	}
	States
	{
	Spawn:
		RVSS A 2 { angle += 25; pitch += 30; }
		Loop;
	Death:
		RVSS A 160;
		RVSS A 1 A_FadeOut(0.05);
		Wait;
	}
}

// the Machine Gun's underbarrel round (RS WM_LauncherGrenade): a 40 mm grenade that bursts on contact
class RSVP_LauncherGrenade : Actor
{
	Default
	{
		Projectile;
		Radius 4;
		Height 6;
		Speed 34;
		Damage 20;
		-NOGRAVITY
		Gravity 0.25;
		SeeSound "rsvp/ubl/fire";
		DeathSound "weapons/rocklx";
		+DONTSPLASH
	}
	States
	{
	Spawn:
		RVGL A 1;
		Loop;
	Death:
		MISL B 8 Bright A_Explode(128, 128);
		MISL C 6 Bright;
		MISL D 4 Bright;
		Stop;
	}
}
