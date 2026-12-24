// RSQ Gadgets -- THE SHIELD (David Raven's and Captain Toenail's deployable shield). The emitter stands on the floor and throws up a curved wall of
// hexagons before it. Their shots and their bodies stop at it; yours and your friends' go through.
// 2026-12-24, THE REBUILD: it lasts 35 seconds or until it has taken HOLDS damage, whichever comes first, and its colour is what is left: blue, yellow,
// orange, red. And IT IS A THING TO HIT: punch the wall from behind (hand.zs Smacks), Use the emitter, or alt fire with another shield in the hand, and it
// flies off the way it faces, carries off what is before it and gives back half of what it took. Then it is used up.
//
// Ten actors in all where the original made some seventy every four tics: the emitter, one model for the wall, and seven unseen posts that do the
// stopping. How a bullet of yours gets through a post: hand.zs THE GATE.
class RSQGA_ShieldOut : RSQGA_Out
{
	const LASTS = 35 * TICRATE;
	const WALL_R = 56.0;
	const HOLDS = 700;				// (the number is Claude's)
	int took;
	RSQGA_ShieldWall wall;
	RSQGA_ShieldPost posts[7];
	int up, hitTic, stage;

	Default
	{
		Radius 8; Height 24;
		// thrown (2026-12-23), it flies and bounces as the mine does
		+MISSILE +DROPOFF +BOUNCEONACTORS +ALLOWBOUNCEONACTORS +CANBOUNCEWATER;
		BounceType "Doom"; BounceFactor 0.3; WallBounceFactor 0.3; BounceSound "rsqga/clank";
	}
	override bool MayTake() { return false; }
	override bool Used(Actor user) { return Shove(user); }
	override String Skins() { return "E-"; }
	bool Standing() { return !spent && age >= 14 && wall; }
	// off it goes
	bool Shove(Actor by)
	{
		if (!Standing()) return false;
		wall.Fly(angle, 45 + min(took / 2, 200), target);
		A_StartSound("rsqga/toss", CHAN_AUTO, CHANF_OVERLAP);
		A_StartSound("rsqga/zap", CHAN_AUTO, CHANF_OVERLAP);
		wall = null;
		Fall();
		return true;
	}
	override void Landed()
	{
		if (wasFlung) { wasFlung = false; angle = flungYaw; }		// its wall faces the way it was thrown
		A_StartSound("rsqga/clank", CHAN_BODY);
	}

	override void Work()
	{
		if (age < 14) return;
		if (age == 14) { Raise(); return; }
		up++;
		if (up >= LASTS || took >= HOLDS) { Fall(); return; }
		int st = min(max(up * 4 / LASTS, took * 4 / HOLDS), 3);
		if (st != stage) { stage = st; frame = st; Light(); }
		if (wall) wall.Look(stage, up, level.maptime - hitTic < 5, LASTS - up);
		// a post that came up inside a monster holds nothing until it has stepped out
		if ((up & 7) == 0) for (int i = 0; i < 7; i++) if (posts[i] && !posts[i].bSolid) posts[i].bSolid = posts[i].Empty();
	}
	void Light()
	{
		static const int COL[] = { 0x3090FF, 0xE0C830, 0xF08020, 0xF03020 };
		int c = COL[stage];
		RSQGA_FakeLights.Attach(self, 'rsqgashield', DynamicLight.PointLight, Color(255, (c >> 16) & 255, (c >> 8) & 255, c & 255), 100, 0, DynamicLight.LF_NOSHADOWMAP, (40, 0, 34));
	}
	void Raise()
	{
		A_StartSound("rsqga/shieldon", CHAN_BODY);
		A_StartSound("rsqga/shieldhum", CHAN_7, CHANF_LOOPING, 0.35);
		wall = RSQGA_ShieldWall(Spawn("RSQGA_ShieldWall", pos, NO_REPLACE));
		if (wall) wall.angle = angle;
		for (int i = 0; i < 7; i++)
		{
			double a = angle + (i - 3) * 20;
			let p = RSQGA_ShieldPost(Spawn("RSQGA_ShieldPost", pos + (cos(a) * WALL_R, sin(a) * WALL_R, 0), NO_REPLACE));
			if (!p) continue;
			posts[i] = p; p.target = target; p.home = self;
			p.bSolid = p.Empty();
			RSQGA_Handler.Watch(p);
		}
		frame = 0;			// its claws open
		Light();
	}
	void Fall()
	{
		A_StopSound(CHAN_7);
		A_StartSound("rsqga/shieldoff", CHAN_BODY);
		RSQGA_FakeLights.Remove(self, 'rsqgashield');
		for (int i = 0; i < 7; i++) if (posts[i]) posts[i].Destroy();
		if (wall) wall.gone = true;
		wall = null;
		frame = 4;
		BurnAway();
	}
	override void OnDestroy()
	{
		for (int i = 0; i < 7; i++) if (posts[i]) posts[i].Destroy();
		if (wall) wall.Destroy();
		Super.OnDestroy();
	}
	States
	{
	Spawn: QGAE F -1; Stop;			// its claws shut; A to D open, by what is left; E dead
	Frames: QGAE ABCDEF 0; Stop;
	}
}

// A-C it grows, then D blue, E yellow, F orange, G red
class RSQGA_ShieldWall : Actor
{
	bool gone;
	double flare;
	Default { RenderStyle "Add"; Alpha 0.6; +NOINTERACTION +NOBLOCKMAP +BRIGHT +DONTSPLASH }
	States { Spawn: QGAW ABC 3; QGAW D -1; Stop; Frames: QGAW DEFG 0; Stop; }
	void Look(int st, int up, bool hit, int left)
	{
		if (up > 9) frame = 3 + st;
		if (hit) flare = 0.4;
		flare *= 0.86;
		alpha = 0.55 + 0.08 * sin(up * 7) + flare;
		if (left < 4 * TICRATE && (left & 7) < 3) alpha *= 0.4;
	}
	// PUNCHED: it flies, the whole curve of it, for FLIES tics or until a wall stops it
	const FLIES = 18;
	const PACE = 30.0;
	bool shoved;
	int flown, hurt;
	Array<Actor> had;
	void Fly(double yaw, int dmg, Actor by) { angle = yaw; hurt = dmg; target = by; shoved = true; flown = 0; }
	void Onward()
	{
		alpha = 0.95;
		FLineTraceData tr;
		if (++flown > FLIES || (RSQGA_Geo.Trace(self, pos + (0, 0, 24), angle, 0, RSQGA_ShieldOut.WALL_R + PACE, TRF_THRUACTORS, tr) && tr.HitType == TRACE_HitWall)) { Shatter(); return; }
		SetOrigin(pos + (cos(angle) * PACE, sin(angle) * PACE, 0), true);
		// asked first, hurt after
		Array<Actor> hit;
		let it = BlockThingsIterator.CreateFromPos(pos.x, pos.y, pos.z - 16, 100, RSQGA_ShieldOut.WALL_R + 64, false);
		while (it.Next())
		{
			let m = it.thing;
			if (!m || !m.bShootable || m.health <= 0 || RSQGA_Handler.Friend(m) || m is "RSQGA_Out" || m is "RSQGA_ShieldPost") continue;
			int k = had.Find(m);
			if (k < had.Size() || abs(DeltaAngle(angle, AngleTo(m))) > 70 || Distance2D(m) > RSQGA_ShieldOut.WALL_R + m.radius + 8) continue;
			hit.Push(m);
		}
		for (int i = 0; i < hit.Size(); i++)
		{
			let m = hit[i];
			if (!m) continue;
			had.Push(m);
			m.DamageMobj(self, target ? target : Actor(self), hurt, 'Melee', DMG_THRUSTLESS, angle);
			if (!m || m.bDONTTHRUST) continue;
			double f = clamp(1600.0 / max(m.mass, 60), 1.5, 18.0);
			m.vel += (cos(angle) * f, sin(angle) * f, f * 0.35);
		}
		if (hit.Size() > 0) { A_StartSound("rsqga/zap", CHAN_AUTO, CHANF_OVERLAP); RSQGA_Buzzer.Start(target, 0, 0.6, 4); RSQGA_Buzzer.Start(target, 1, 0.6, 4); }
	}
	// into its panes
	void Shatter()
	{
		static const int COL[] = { 0x3090FF, 0xE0C830, 0xF08020, 0xF03020 };
		int c = COL[clamp(frame - 3, 0, 3)];
		double r = RSQGA_ShieldOut.WALL_R;
		for (int i = 0; i < 48; i++)
		{
			double a = angle + frandom[RSQGA_Fx](-60, 60);
			A_SpawnParticle(c, SPF_FULLBRIGHT, random[RSQGA_Fx](18, 34), frandom[RSQGA_Fx](3, 6), 0, cos(a) * r, sin(a) * r, frandom[RSQGA_Fx](4, 70),
				cos(a) * frandom[RSQGA_Fx](0, 5), sin(a) * frandom[RSQGA_Fx](0, 5), frandom[RSQGA_Fx](0, 4), 0, 0, -0.3, 1.0, -1, -0.08);
		}
		for (int i = 0; i < 9; i++)
		{
			double a = angle + frandom[RSQGA_Fx](-58, 58);
			let q = RSQGA_Pane(Spawn("RSQGA_Pane", pos + (cos(a) * r, sin(a) * r, frandom[RSQGA_Fx](10, 66)), NO_REPLACE));
			if (q) q.vel = (cos(a) * frandom[RSQGA_Fx](1, 6), sin(a) * frandom[RSQGA_Fx](1, 6), frandom[RSQGA_Fx](1, 5));
		}
		A_StartSound("rsqga/shieldoff", CHAN_BODY);
		shoved = false; gone = true;
	}
	override void Tick()
	{
		Super.Tick();
		if (bDestroyed || IsFrozen()) return;
		if (shoved) Onward();
		else if (gone) A_FadeOut(0.07);
	}
}

class RSQGA_ShieldPost : Actor
{
	RSQGA_ShieldOut home;
	Default
	{
		Radius 11; Height 74; Mass 100000; Health 1000;
		+SHOOTABLE +NOGRAVITY +NOBLOOD +NOTELEPORT +DONTTHRUST +NORADIUSDMG +DONTRIP +NOTAUTOAIMED +NOTARGETSWITCH +DONTSPLASH +DONTGIB
	}
	States { Spawn: TNT1 A -1; Stop; }
	override void Tick() {}			// it stands there

	bool Empty()
	{
		let it = BlockThingsIterator.Create(self, radius + 64);
		while (it.Next())
		{
			let m = it.thing;
			if (m && m.bIsMonster && m.bSolid && m.health > 0 && !m.bFRIENDLY && abs(m.pos.x - pos.x) < m.radius + radius && abs(m.pos.y - pos.y) < m.radius + radius) return false;
		}
		return true;
	}
	override bool CanCollideWith(Actor other, bool passive)
	{
		if (!other) return true;
		if (other.bMissile) return !RSQGA_Handler.Friend(other.target);
		return other.bIsMonster && !other.bFRIENDLY && bSolid;
	}
	override int DamageMobj(Actor inflictor, Actor source, int damage, Name mod, int flags, double ang)
	{
		if (!home) return 0;
		home.took += damage;
		if (home.hitTic == level.maptime) return 0;
		home.hitTic = level.maptime;
		// a flash where it struck, on the outer side
		double z = inflictor && inflictor != source ? clamp(inflictor.pos.z, pos.z + 8, pos.z + 68) : pos.z + 40;
		Spawn("RSQGA_ShieldHit", (pos.x + cos(AngleTo(home) + 180) * 5, pos.y + sin(AngleTo(home) + 180) * 5, z), NO_REPLACE);
		return 0;
	}
}

class RSQGA_ShieldHit : Actor
{
	Default { RenderStyle "Add"; Scale 0.6; +NOINTERACTION +NOBLOCKMAP +BRIGHT +DONTSPLASH +FORCEXYBILLBOARD }
	States { Spawn: QGAF A 1 NoDelay A_StartSound("rsqga/zap", CHAN_BODY, 0, 0.7); QGAF BCDEFGH 1; Stop; }
}

// a piece of the wall, tumbling (RSQ FX Lab Hits)
class RSQGA_Pane : Actor
{
	Default { RenderStyle "Add"; +NOINTERACTION +NOBLOCKMAP +BRIGHT +DONTSPLASH +FORCEXYBILLBOARD }
	States { Spawn: QGVP ABCDEFGHIJKLMNOPABCDEFGH 1 { vel.z -= 0.5; } Stop; }
}
