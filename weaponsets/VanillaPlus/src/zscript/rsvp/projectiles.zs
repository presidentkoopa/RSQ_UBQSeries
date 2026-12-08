// What Vanilla+'s guns throw that Doom has no actor for: RS_VR_Weapons' own (WM_BolterBolt, WM_FlameShot,
// WM_NapalmShot, WM_UnmakerBolt, WM_LauncherGrenade, RS_Ballistics' heavy BFG ball), as stock QZD actors.
// Their looks are Doom's own sprites; RS_Ballistics' REMA looks are not on QZD.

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

// the Flame Cannon's flame (RS WM_FlameShot: radius 6, height 8, speed 26, fire, 11-17)
class RSVP_FlameShot : Actor
{
	Default
	{
		Projectile;
		Radius 6;
		Height 8;
		Speed 26;
		DamageType "Fire";
		DamageFunction (random(11, 17));
		RenderStyle "Add";
		Alpha 0.9;
		Scale 0.5;
		+DONTSPLASH
		+FORCEXYBILLBOARD
		SeeSound "";
		DeathSound "";
	}
	States
	{
	Spawn:
		FIRE ABCDEFGH 2 Bright { if (GetAge() > 18) return ResolveState("Death"); scale *= 1.07; return ResolveState(null); }
		Loop;
	Death:
		FIRE EFGH 2 Bright A_FadeOut(0.2);
		Stop;
	}
}

// the Flamethrower's napalm (RS WM_NapalmShot: the flame at speed 19); it drops, and burns where it lands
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
		FIRE A 0 A_Explode(8, 48, XF_NOTMISSILE);
		FIRE ABCDEFGH 3 Bright;
		FIRE ABCDEFGH 3 Bright A_Explode(4, 48, XF_NOTMISSILE);
		FIRE EFGH 3 Bright A_FadeOut(0.25);
		Stop;
	}
}

// the Unmaker's bolt (RS WM_UnmakerBolt: a fast round, 101 on the hit and 51 out to 151; a cell a tic)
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
		+DONTSPLASH
		+NOEXTREMEDEATH
	}
	States
	{
	Spawn:
		TNT1 A 1;
		Loop;
	Death:
		TNT1 A 0 A_Explode(51, 151, 0);
		TNT1 A 0 A_SpawnParticle(0xFF2010, SPF_FULLBRIGHT, 18, 12, sizestep: -0.5);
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
	}
	States
	{
	Spawn:
		TNT1 A 1 NoDelay
		{
			A_SpawnParticle(0xFF3020, SPF_FULLBRIGHT, 8, 5, sizestep: -0.5);
			A_SpawnParticle(0xFFE0C0, SPF_FULLBRIGHT, 4, 2);
		}
		Stop;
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
