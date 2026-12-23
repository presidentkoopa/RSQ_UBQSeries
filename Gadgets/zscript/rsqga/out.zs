// RSQ Gadgets -- WHAT STANDS IN THE WORLD: the part they share. It was put on the floor (Set) or thrown (Fling: Doom does the falling and the bouncing,
// as with RSQ Grenade's; when it has come to rest it is Landed). Use on it takes it back into your pockets as it is.
// target: whose it is, for the kills and for whom it spares.
class RSQGA_Out : Actor
{
	int age;
	bool flying;
	bool wasFlung;		// it was thrown, and has not landed since (2026-12-23: every tool can be thrown)
	double flungYaw;	// ... the way it was thrown

	Default
	{
		Radius 16;
		Height 8;
		Mass 100000;
		+NOBLOOD
		+DONTTHRUST
		+DONTGIB
		+NOTELEPORT
		+NOTAUTOAIMED
		+MOVEWITHSECTOR
	}

	virtual class<RSQGA_Tool> Tool() { return null; }
	virtual int Kept() { return 0; }				// what the tool keeps of it (RSQGA_Tool.keep)
	virtual bool MayTake() { return true; }
	virtual void Begin(int had) {}
	virtual void Landed() {}
	virtual void InAir() {}							// every tic it flies
	virtual void Flung() {}							// it has just left the hand
	virtual void Work() {}							// every tic it stands

	void Set(PlayerPawn by, int had)
	{
		target = by; bMissile = false; flying = false;
		Begin(had); Landed();
	}
	void Fling(PlayerPawn by, int had, Vector3 v)
	{
		target = by; vel = v; flying = true; angle = VectorAngle(v.x, v.y);
		wasFlung = true; flungYaw = angle;
		Gravity = RSQGA_Throw.FALL_GRAVITY;
		Begin(had);
		Flung();
	}

	override void Tick()
	{
		Super.Tick();
		if (bDestroyed || IsFrozen()) return;
		age++;
		if (!flying) { Work(); return; }
		InAir();
		if (bDestroyed || !flying) return;
		// AT REST IT IS NO LONGER A MISSILE (Grenade's thrown.zs): once its bouncing is over it is a plain thing that slides and stops
		bool down = pos.z <= floorz + 0.5 || bOnMobj;
		if (bMissile && (!bBOUNCEONWALLS || (down && abs(vel.z) < 0.6))) bMissile = false;
		if (!down) { angle += 23; return; }
		if (bMissile) return;
		vel.x *= 0.7; vel.y *= 0.7;
		if (vel.xy.Length() > 0.2 && age < 350) return;
		vel = (0, 0, 0); flying = false; age = 0;
		Landed();
	}

	// taken back: false when the pockets are full of them
	bool Take(Actor who)
	{
		if (!who || !who.player || who.health <= 0 || !MayTake() || !Tool()) return false;
		if (!RSQGA_Handler.Give(PlayerPawn(who), Tool(), Kept(), self)) { who.A_StartSound("rsqga/no", CHAN_AUTO, CHANF_OVERLAP, 0.7); return false; }
		who.A_StartSound("rsqga/get", CHAN_AUTO, CHANF_OVERLAP, 0.8);
		Destroy();
		return true;
	}
	override bool Used(Actor user) { return Take(user); }

	// THROWN, IT FLEW SMALL (a case 36 across would catch on every door frame); landed, it is its own size again. False: there is no room for it
	// here, and it is back in its thrower's pockets as it was, or lies there to be picked up.
	bool Grow()
	{
		if (A_SetSize(Default.radius, Default.height, true)) return true;
		let p = PlayerPawn(target);
		let c = Tool();
		bool home = p && p.health > 0 && c && RSQGA_Handler.Give(p, c, Kept(), self);
		if (!home && c) Spawn(c, pos, ALLOW_REPLACE);
		if (p) p.A_StartSound("rsqga/no", CHAN_AUTO, CHANF_OVERLAP, 0.7);
		Destroy();
		return false;
	}

	bool Friend(Actor a) { return RSQGA_Handler.Friend(a); }
	bool Hostile(Actor m) { return m && m.bIsMonster && m.bShootable && m.health > 0 && !m.bFRIENDLY && !m.bDORMANT; }
	bool Sees(Actor m, double far) { return Distance3D(m) <= far && CheckSight(m, SF_IGNOREVISIBILITY | SF_IGNOREWATERBOUNDARY); }

	// the nearest monster it can see (not `but`, not those in `not`)
	Actor Nearest(double far, Actor but = null)
	{
		let it = BlockThingsIterator.Create(self, far);
		double best = far;
		Actor who = null;
		while (it.Next())
		{
			let m = it.thing;
			if (m == but || !Hostile(m)) continue;
			double d = Distance3D(m);
			if (d >= best || !Sees(m, far)) continue;
			best = d; who = m;
		}
		return who;
	}

	// a ring of sparks along the floor
	void Ring(Color c, int n, double speed, double z = 4, double size = 4)
	{
		for (int i = 0; i < n; i++)
		{
			double a = 360.0 * i / n;
			A_SpawnParticle(c, SPF_FULLBRIGHT, 14, size, 0, 0, 0, z, cos(a) * speed, sin(a) * speed, 0, -cos(a) * speed / 20, -sin(a) * speed / 20, 0);
		}
	}
}

// the ghost of what you are about to put down, at the spot your hand points at: only on your own machine, touching nothing
class RSQGA_Ghost : Actor
{
	Default { Radius 8; Height 8; RenderStyle "Add"; Alpha 0.28; +NOINTERACTION +NOBLOCKMAP +DONTSPLASH +BRIGHT }
	States { Spawn: QGAJ A -1; Stop; Frames: QGAJ ABCDEFGHIJ 0; Stop; }

	// is there room for it here? solid for the length of the question only
	bool Fits(double r, double h)
	{
		if (radius != r || height != h) A_SetSize(r, h, false);
		bSolid = true;
		bool ok = CheckPosition(pos.xy);
		bSolid = false;
		return ok && ceilingz - floorz >= h;
	}
}

// ---- WHAT GOES OFF ------------------------------------------------------------------------------------------------------------------------------
// the original sentry's explosion (Captain Toenail's pack), and one blast for the mine and the missiles: its own sweep of what stands near, so a friend
// takes a tenth of it (owner's brief: "does not hurt friends much") and the kills are the owner's
class RSQGA_Boom : Actor
{
	Default { RenderStyle "Add"; +NOINTERACTION +NOBLOCKMAP +BRIGHT +FORCEXYBILLBOARD }
	States { Spawn: QGAX ABCDEF 3; Stop; }

	static void Go(Actor from, Vector3 at, Actor by, int damage, double reach, double size = 1.0, RSQGA_SentryOut sentry = null)
	{
		let b = Actor.Spawn("RSQGA_Boom", at, NO_REPLACE);
		if (!b) return;
		b.target = by;
		b.A_SetScale(size, size);
		b.A_StartSound("rsqga/bang", CHAN_BODY, 0, 1.0, 0.7);
		RSQGA_FakeLights.Attach(b, 'rsqgaboom', DynamicLight.PointLight, Color(255, 255, 170, 70), int(110 * size) + 50, 0, DynamicLight.LF_NOSHADOWMAP);
		if (damage <= 0) return;
		// asked first, hurt after: a death can spawn and move things under the iterator
		Array<Actor> hit; Array<double> share;
		let it = BlockThingsIterator.CreateFromPos(at.x, at.y, at.z - reach, reach * 2, reach, false);
		while (it.Next())
		{
			let m = it.thing;
			if (!m || m == from || !m.bShootable || m.health <= 0 || m is "RSQGA_Out" || m is "RSQGA_ShieldPost") continue;
			Vector3 d = level.Vec3Diff(at, m.pos + (0, 0, m.height * 0.5));
			double far = max(0, d.Length() - m.radius);
			if (far >= reach || !b.CheckSight(m, SF_IGNOREVISIBILITY | SF_IGNOREWATERBOUNDARY)) continue;
			hit.Push(m); share.Push((1 - 0.75 * far / reach) * (RSQGA_Handler.Friend(m) ? 0.1 : 1.0));
		}
		for (int i = 0; i < hit.Size(); i++)
		{
			let v = hit[i];
			if (!v) continue;
			v.DamageMobj(b, by ? by : Actor(b), max(1, int(damage * share[i])), 'Explosive', DMG_EXPLOSION, VectorAngle(v.pos.x - at.x, v.pos.y - at.y));
			if (sentry && v && v.health <= 0 && v.bIsMonster && !RSQGA_Handler.Friend(v)) sentry.kills++;		// (its missile's or its cooked-off barrel's kill)
		}
	}
}
