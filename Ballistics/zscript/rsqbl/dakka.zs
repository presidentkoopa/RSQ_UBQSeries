// RSQ Ballistics: THE DAKKA LOOK of True Bullets (owner 2026-12-28: "my bullets better be beautiful, like the mod i refrernced"; "optmized DakkaDoom").
//
// DakkaDoom by ijon, to the number: acs/dakka_tracers.h ("Dakka_Tracer_Client") and decorate/main/puffs.dec, read from the mod itself, not from the
// weapon sets' earlier port (shotfx.zs), which threw the floor's and the ceiling's sparks back at the shooter. The pictures are DakkaDoom's own,
// DPUF A to E, renamed RBDK so that both can be loaded.
//
//   THE TRAIL   dots 12 units apart, 256 units a tic, added light. A dot starts at scale and alpha 0.4 + a * 0.1, where a is how far along its
//               tic's 256 units it lies, and loses 0.1 of both every tic until it is gone. The first 256 units start at scale 0.5 throughout: that
//               is not in its code, but it is how it looks in the game (filmed 2026-12-28). The row is set in by half of what is left over when the
//               flight is divided by 12, so it sits evenly between gun and hit.
//   THE HEAVY   DakkaBigTracer, Dakka's pistols (24 damage a shot; its other guns do 6 to 14): the red picture, scale 0.8 + a * 0.2 (the first 256 units 1.0), losing 0.2.
//               Here: any shot of HEAVY damage or more.
//   THE HIT     DakkaPuff: within 8 of the floor, within 8 of the ceiling, or a wall. One DakkaBulletSpark and three DakkaBulletSpark2 each, thrown
//               onward along the shot from a floor or a ceiling and back from a wall (Dakka turns them 180 degrees on the first two; a puff faces
//               the shooter). Then the puff's own four pictures. Also on a monster, as Dakka's (+PUFFONACTORS), beside its blood.
//
// WHAT IS NOT DAKKA'S, all of it:
//   * where the trail starts: Dakka's is 12 units in front of the eye and 6 under it. Here it is 12 in front of where the shot starts (on a flat
//     screen one unit higher than Dakka's; in VR your hand), or, when a weapon set, a sentry or a companion says where its muzzle is, exactly there;
//   * the trail grows behind a round that really flies, where Dakka's shot has already hit;
//   * the puff: the shot's own is hidden, so that there is one, not two. DakkaDoom's guns, if it is loaded, are left alone;
//   * what it costs: a dot is an engine particle, not an actor. No script runs for it after it is made. The sparks stay real, for their bounce.
//
// NETPLAY. The sparks and the puff are actors, made from the round's own delivery on every machine alike, with a stream of dice of their own.

class RSQBL_Dakka abstract play
{
	const SPEED = 256.0;		// dakka_cl_tracerspeed's default
	const GAP = 12.0;			// dakka_cl_tracerdensity 0
	const LEAD = 12.0;			// pointX: the trail starts this far in front
	const HEAVY = 20;			// a shot of this damage or more is a heavy one. Dakka's own guns leave it open: its pistols do 24, all others 14 or less.
								// At 20 Brutal Doom's rifles, minigun, revolver, MG42 and sniper are heavy; its pistols, SMGs and shotguns are not
	// A textured particle is drawn 2 * size * 2.5 / 7 / sqrt(1.2) units wide (hw_sprites.cpp ProcessParticle, the same on 17.3 and RS_Engine); the
	// picture is 5 wide, but the engine puts an empty border of one round a sprite's picture and draws all 7. So this size is the sprite at scale 1.
	const FULL = 10.7353;

	static bool On() { return rsqbl_bullet_look == 0; }

	// a puff of DakkaDoom itself
	static bool Theirs(class<Actor> puff)
	{
		for (class<Object> c = puff; c; c = c.GetParentClass()) if (c.GetClassName() == 'DakkaPuff') return true;
		return false;
	}

	// how far in the first dot lies
	static double First(double dist, double lead)
	{
		double left = dist - lead;
		return left > 0 ? lead + (left % GAP) * 0.5 : dist;
	}

	// the dots over this tic's stretch of flight. next: how far from `at` the next dot lies; run: how far into the trail that is
	static double, double Lay(Vector3 at, Vector3 dir, double len, double next, double run, bool big)
	{
		FSpawnParticleParams p;
		p.texture = TexMan.CheckForTexture(big ? "RBDKE0" : "RBDKA0", TexMan.Type_Sprite);
		if (!p.texture.IsValid()) return next, run;
		p.color1 = 0xFFFFFFFF;
		p.style = STYLE_Add;
		p.flags = SPF_FULLBRIGHT;
		p.lifetime = 5;
		p.vel = (0, 0, 0);
		p.accel = (0, 0, 0);
		p.fadestep = 0.1;
		p.sizestep = big ? -0.2 * FULL : -0.1 * FULL;
		p.startroll = 0;
		p.rollvel = 0;
		p.rollacc = 0;
		while (next < len)
		{
			double a = (run % SPEED) / SPEED;
			p.pos = level.Vec3Offset(at, dir * next);
			p.startalpha = 0.4 + a * 0.1;
			p.size = (big ? 2 : 1) * (run < SPEED ? 0.5 : p.startalpha) * FULL;
			level.SpawnParticle(p);
			next += GAP;
			run += GAP;
		}
		return next - len, run;
	}

	static double Tenths(int low, int high) { return random[rsqbldk](low, high) / 10.0; }

	// A_SpawnItemEx: x forward along the angle, y to its side
	static void Spark(class<Actor> what, Vector3 at, double zofs, double x, double y, double z, double ang)
	{
		let s = Actor.Spawn(what, at + (0, 0, zofs), ALLOW_REPLACE);
		if (!s) return;
		s.angle = ang;
		s.vel = (x * cos(ang) + y * sin(ang), x * sin(ang) - y * cos(ang), z);
	}

	// at: where the shot's puff is. ang: the way the shot flew
	static void Hit(Vector3 at, double ang)
	{
		let p = Actor.Spawn('RSQBL_DakkaPuff', at, ALLOW_REPLACE);
		if (!p) return;
		p.angle = ang + 180;
		if (p.pos.z - p.floorz < 8)
		{
			Spark('RSQBL_DakkaSpark', at, 0, Tenths(100, 160), Tenths(-50, 50), Tenths(25, 100), ang + random[rsqbldk](-30, 30));
			for (int i = 0; i < 3; i++)
				Spark('RSQBL_DakkaSpark2', at, 0, Tenths(40, 140), Tenths(-30, 30), Tenths(5, 40), ang + random[rsqbldk](-15, 15));
		}
		else if (p.ceilingz - p.pos.z < 8)
		{
			Spark('RSQBL_DakkaSpark', at, -4, Tenths(100, 320), Tenths(-50, 50), -Tenths(15, 120), ang + random[rsqbldk](-30, 30));
			for (int i = 0; i < 3; i++)
				Spark('RSQBL_DakkaSpark2', at, -4, Tenths(40, 240), Tenths(-30, 30), -Tenths(5, 80), ang + random[rsqbldk](-15, 15));
		}
		else
		{
			Spark('RSQBL_DakkaSpark', at, -4, Tenths(30, 80), Tenths(-30, 30), -Tenths(-60, 60), ang + 180 + random[rsqbldk](-30, 30));
			for (int i = 0; i < 3; i++)
				Spark('RSQBL_DakkaSpark2', at, -4, Tenths(20, 60), Tenths(-20, 20), -Tenths(-40, 40), ang + 180 + random[rsqbldk](-15, 15));
		}
	}
}

// DakkaBulletSpark
class RSQBL_DakkaSpark : Actor
{
	Default
	{
		Radius 1;
		Height 1;
		Projectile;
		-NOGRAVITY;
		+THRUACTORS;
		BounceType "Doom";
		+FORCEXYBILLBOARD;
		+DONTSPLASH;
		+NOTRIGGER;
		Gravity 0.5;
		BounceFactor 0.1;
		RenderStyle "Add";
		Scale 0.25;
	}
	States
	{
	Spawn:
		RBDK A 105 Bright;
		Stop;
	Death:
		TNT1 A 0;
		Stop;
	}
}

// DakkaBulletSpark2
class RSQBL_DakkaSpark2 : RSQBL_DakkaSpark
{
	Default { Scale 0.5; }
}

// DakkaPuff's own pictures, on what it has of Doom's BulletPuff: half see-through, rising one unit a tic
class RSQBL_DakkaPuff : Actor
{
	Default
	{
		Radius 0;
		Height 0;
		+NOBLOCKMAP;
		+NOGRAVITY;
		+NOINTERACTION;
		+FORCEXYBILLBOARD;
		RenderStyle "Translucent";
		Alpha 0.5;
		VSpeed 1;
	}
	States
	{
	Spawn:
		RBDK AB 4 Bright;
		RBDK CD 2;
		Stop;
	}
}
