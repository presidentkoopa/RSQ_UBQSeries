// RSQ Gadgets -- THE SHIELD (David Raven's and Captain Toenail's deployable shield). The emitter stands on the floor and throws up a curved wall of
// hexagons before it: 35 seconds, green, yellow, orange, red. Their shots and their bodies stop at it; yours and your friends' go through.
//
// Ten actors in all where the original made some seventy every four tics: the emitter, one model for the wall, and seven unseen posts that do the
// stopping. How a bullet of yours gets through a post: hand.zs THE GATE.
class RSQGA_ShieldOut : RSQGA_Out
{
	const LASTS = 35 * TICRATE;
	const WALL_R = 56.0;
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
	override bool Used(Actor user) { return false; }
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
		if (up >= LASTS) { Fall(); return; }
		int st = min(up * 4 / LASTS, 3);
		if (st != stage) { stage = st; frame = st; Light(); }
		if (wall) wall.Look(stage, up, level.maptime - hitTic < 5, LASTS - up);
		// a post that came up inside a monster holds nothing until it has stepped out
		if ((up & 7) == 0) for (int i = 0; i < 7; i++) if (posts[i] && !posts[i].bSolid) posts[i].bSolid = posts[i].Empty();
	}
	void Light()
	{
		static const int COL[] = { 0x30E040, 0xE0C830, 0xF08020, 0xF03020 };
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
		SetStateLabel("Spent");
		age = -100000;				// Work() has nothing more to do
	}
	override void OnDestroy()
	{
		for (int i = 0; i < 7; i++) if (posts[i]) posts[i].Destroy();
		if (wall) wall.Destroy();
		Super.OnDestroy();
	}
	States
	{
	Spawn: QGAE A -1; Stop;
	Frames: QGAE ABCDE 0; Stop;
	Spent: QGAE E 50;
	Fade: QGAE E 1 A_FadeOut(0.06); Loop;
	}
}

// A-C it grows, then D green, E yellow, F orange, G red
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
	override void Tick() { Super.Tick(); if (!bDestroyed && gone) A_FadeOut(0.07); }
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
		if (!home || home.hitTic == level.maptime) return 0;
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
