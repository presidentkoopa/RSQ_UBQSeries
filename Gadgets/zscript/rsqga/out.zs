// RSQ Gadgets -- WHAT STANDS IN THE WORLD: the part they share. It was put on the floor (Set) or thrown (Fling: Doom does the falling and the bouncing,
// as with RSQ Grenade's; when it has come to rest it is Landed). A grip on it takes it into that hand as it is; Use puts it back on the wheel.
// SPENT, IT BURNS AWAY (BurnAway; 2026-12-24): the mesh itself goes, by FX Lab's burn-through, in 24 tics.
// target: whose it is, for the kills and for whom it spares.
class RSQGA_Out : Actor
{
	int age;
	bool flying;
	bool wasFlung;		// it was thrown, and has not landed since (2026-12-23: every tool can be thrown)
	double flungYaw;	// ... the way it was thrown
	int id;				// which one a hand is at (hand.zs OutNo)
	bool spent;			// used up: it only burns now
	RSQGA_CarOut onCar;	// it rides on this one's roof (car.zs)
	int burnt;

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
	virtual String Skins() { return ""; }			// its surfaces, for a look (looks.zs)
	virtual bool Green() { return false; }			// it burns green
	virtual void Dress(String look) { RSQGA_Looks.Wear(self, 0, Skins(), look); }
	virtual Vector3 HoldAt() { return pos + (0, 0, height * 0.5); }		// where a hand takes hold of it (from HOLD_FAR, hand.zs)

	override void PostBeginPlay() { Super.PostBeginPlay(); let h = RSQGA_Handler.Get(); if (h) h.Known(self); }

	void BurnAway()
	{
		if (spent) return;
		spent = true; bShootable = false; bSolid = false; flying = false; bMissile = false;
		A_StartSound("rsqga/holooff", CHAN_AUTO, CHANF_OVERLAP, 0.6);
	}
	void BurnStep()
	{
		if (burnt % 3 == 0) Dress(String.Format("%s%d", Green() ? "G" : "A", 1 + burnt / 3));
		RSQGA_Looks.Embers(self, 3, min(radius, 16.0), max(height, 6.0), Green());
		if (++burnt >= 24) Destroy();
	}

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
		if (spent) { BurnStep(); return; }
		if (onCar && (onCar.bDestroyed || onCar.spent)) { onCar = null; bNoGravity = Default.bNoGravity; }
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

	// taken back: false when he can carry no more of them
	bool Take(Actor who)
	{
		if (!who || !who.player || who.health <= 0 || spent || !MayTake() || !Tool()) return false;
		if (!RSQGA_Handler.Give(PlayerPawn(who), Tool(), Kept(), self)) { who.A_StartSound("rsqga/no", CHAN_AUTO, CHANF_OVERLAP, 0.7); return false; }
		who.A_StartSound("rsqga/get", CHAN_AUTO, CHANF_OVERLAP, 0.8);
		Destroy();
		return true;
	}
	override bool Used(Actor user) { return Take(user); }

	// THROWN, IT FLEW SMALL (a case 36 across would catch on every door frame); landed, it is its own size again. False: there is no room for it
	// here, and it is back with its thrower as it was, or lies there to be picked up.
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
			if (d >= best || !CheckSight(m, SF_IGNOREVISIBILITY | SF_IGNOREWATERBOUNDARY)) continue;		// (nearer than best: within `far`)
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

	// is there room for it here? solid for the length of the question only, and he who puts it down is not in its way (it stands at his feet)
	bool Fits(double r, double h, Actor by)
	{
		bool was = by && by.bSolid;
		if (by) by.bSolid = false;
		if (radius != r || height != h) A_SetSize(r, h, false);
		bSolid = true;
		bool ok = CheckPosition(pos.xy);
		bSolid = false;
		if (by) by.bSolid = was;
		return ok && ceilingz - floorz >= h;
	}
}

// ---- WHAT GOES OFF ------------------------------------------------------------------------------------------------------------------------------
// one blast for the mine and the missiles: its own sweep of what stands near, so a friend
// takes a tenth of it (owner's brief: "does not hurt friends much") and the kills are the owner's
class RSQGA_Boom : Actor
{
	Default { RenderStyle "Add"; +NOINTERACTION +NOBLOCKMAP +BRIGHT +FORCEXYBILLBOARD }
	States { Spawn: QGVX ABCDEFGHIJKLMNOPQRSTUVWXY 1; Stop; Series: TNT1 A 105; Stop; }		// (RS CombatFX's RSE1)

	// THE SERIES' OWN EXPLOSIONS (owner 2026-12-24: "explosions from RSQ Grenades, come on man you're part of a series here"): RSQ Grenade draws the blast,
	// makes its sound and its light (its service, "look": no damage of its own). Without that mod, ours. kind: Grenade's, 0 the frag, 2 the incendiary;
	// a small one (under 1.1) is its blast alone at that size.
	bool Series(int kind, double size)
	{
		let it = RSQGA_Lookup.Find("RSQGN_Service");
		Service s;
		while (s = it.Next()) if (s.GetClassName() == 'RSQGN_Service')
		{
			if (s.GetInt("look", "", kind, size < 1.1 ? size * 0.6 : 1.0, self) != 1) return false;
			SetStateLabel("Series");
			return true;
		}
		return false;
	}

	static void Go(Actor from, Vector3 at, Actor by, int damage, double reach, double size = 1.0, RSQGA_SentryOut sentry = null, int kind = 0)
	{
		let b = RSQGA_Boom(Actor.Spawn("RSQGA_Boom", at, NO_REPLACE));
		if (!b) return;
		b.target = by;
		b.A_SetScale(size, size);
		if (!b.Series(kind, size))
		{
			b.A_StartSound("rsqga/bang", CHAN_BODY, 0, 1.0, 0.7);
			RSQGA_FakeLights.Attach(b, 'rsqgaboom', DynamicLight.PointLight, Color(255, 255, 170, 70), int(110 * size) + 50, 0, DynamicLight.LF_NOSHADOWMAP);
		}
		if (damage <= 0) return;
		// asked first, hurt after: a death can spawn and move things under the iterator
		Array<Actor> hit; Array<double> share;
		let it = BlockThingsIterator.CreateFromPos(at.x, at.y, at.z - reach, reach * 2, reach, false);
		while (it.Next())
		{
			let m = it.thing;
			// one of our mines near another blast goes a moment after it: a string of them
			let mine = RSQGA_MineOut(m);
			if (mine) { if (mine != from && !mine.flying && level.Vec3Diff(at, mine.pos).Length() < reach) mine.SetOff(5); continue; }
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

// SMOKE (RS CombatFX's JSMO): one puff, growing and going
class RSQGA_Smoke : Actor
{
	Default { RenderStyle "Translucent"; Alpha 0.55; Scale 0.12; +NOINTERACTION +NOBLOCKMAP +DONTSPLASH +FORCEXYBILLBOARD }
	States { Spawn: QGVS ABCDEFGHIJKLMNOPQ 2 { A_SetScale(scale.x + 0.018); vel *= 0.9; } Stop; }
	static void Puff(Vector3 at, Vector3 v, double size)
	{
		let s = Actor.Spawn("RSQGA_Smoke", at, NO_REPLACE);
		if (!s) return;
		s.vel = v + (0, 0, 0.35); s.A_SetScale(size, size); s.roll = random[RSQGA_Fx](0, 359);
	}
}
// sparks thrown out of a point (RSQ FX Lab Hits)
class RSQGA_Spray : Actor
{
	Default { RenderStyle "Add"; Scale 0.9; +NOINTERACTION +NOBLOCKMAP +BRIGHT +DONTSPLASH +FORCEXYBILLBOARD }
	States { Spawn: QGVK ABCDEFG 2; Stop; }
}
// WHERE A SHOCK STRIKES (RSQ FX Lab Hits, out of RS CombatFX's RSL0)
class RSQGA_Zap : Actor
{
	Default { RenderStyle "Add"; Scale 0.6; +NOINTERACTION +NOBLOCKMAP +BRIGHT +DONTSPLASH +FORCEXYBILLBOARD }
	States { Spawn: QGVL ABCDEFGHI 1; Stop; }
}
