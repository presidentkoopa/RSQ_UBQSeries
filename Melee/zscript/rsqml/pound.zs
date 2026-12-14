// GROUND POUND'S EYE CANDY (owner 2026-12-14: keep the ring and the rainbow wave, spice it up; his picks: glowing floor
// cracks, pixel debris and a dust wall, monsters bounce up). Pound Effects (rsqml_pound_fx): 0 Classic (the thud, the
// rainbow pixel wave, the dust, the burst and the shake, as before), 1 Full (those and everything below).
// FROM OUR REPOS (RS Combat FX, presidentkoopa's own effect library, as RSQ Monsters carries it; copied into
// sprites/rsqml/pound/ under Melee's MZ** names by Melee/tools/groundpound/gen_copy.py, so Melee needs no Monsters):
//   MZSF  the star flash (RSS1), the first frame          MZSU  the burst (RSU1)
//   MZSE  the orange swirl ground shock (RSE6), flat       MZK6-8  the dust puffs (RSK6-8), tinted dusty: the dust wall
//   MZE1  the dust explosion at the center (RSE1)          MZS2/MZS3  radial sparks (RSS2, RSS3), flat on the floor
// DRAWN BY US (Melee/tools/groundpound, nearest-neighbour pixel art, no stock art):
//   MZC1-6  the floor cracks (gen_cracks.py): A-E race out white-hot, F-M cool to plain dark cracks
//   MZR1-6  the rock debris (gen_rocks.py): our own low-poly rocks, a 16-frame tumble sheet each
// THE TIMING (pixel-art rules): the flash comes first and peaks in the first third; every decay is at least 1.5x its
// rise; drawings hold 2 tics where it fits. EVERY ONE keeps its own clock (RSQML_Clock, as the ring and the wave do),
// so RSQ SlowMo slows it with the world. All are +NOINTERACTION, no blockmap; the rocks move by hand (simple gravity),
// at most ROCK_CAP alive at once, and go early when no player is near.
class RSQML_Pound play
{
	const ROCK_CAP = 60;
	const ROCK_STAT = Thinker.STAT_USER + 23;   // the rocks' own thinker list: counting them walks only them
	const ROOM_DIRS = 8;

	// the whole show at the floor point `at` (the pound's reach in map units, the move's level)
	static void Fire(Actor src, Vector3 at, double reach, int lv)
	{
		if (!src) return;
		// how far the floor goes each way (8 traces, once): the dust wall and the rocks stop short of a wall
		Array<double> room;
		for (int k = 0; k < ROOM_DIRS; k++)
		{
			FLineTraceData d;
			double far = reach * 1.6;
			room.Push(src.LineTrace(k * 360.0 / ROOM_DIRS, far, 0, TRF_THRUACTORS, at.z - src.pos.z + 8, data: d) ? d.Distance : far);
		}

		RSQML_PoundFX.Make("RSQML_PoundFlash", at + (0, 0, 22), 0.55);
		RSQML_PoundFX.Make("RSQML_PoundBurstFX", at + (0, 0, 14), 0.8);
		RSQML_PoundFX.Make("RSQML_PoundDustX", at + (0, 0, 20), 1.0);
		// on the floor, lowest first: the cracks, the swirl (under the wave), the sparks over it
		int shape = random[RSQMLPound](0, 5);
		RSQML_PoundCrack.Put(at + (0, 0, 0.4), shape, reach * 0.78 / 68.0);
		RSQML_PoundCrack.Put(at + (0, 0, 0.5), (shape + random[RSQMLPound](1, 5)) % 6, reach * 0.42 / 68.0);
		RSQML_PoundFX.Make("RSQML_PoundSwirl", at + (0, 0, 0.8), reach * 1.15 / 82.0);
		RSQML_PoundFX.Make("RSQML_PoundSparks3", at + (0, 0, 2.6), reach * 0.95 / 80.0);
		RSQML_PoundFX.Make("RSQML_PoundSparks2", at + (0, 0, 2.8), reach * 0.6 / 80.0);

		// the dust wall: big puffs in a ring riding the wave's edge, rising a little
		int puffs = 14;
		double a0 = frandom[RSQMLPound](0, 360);
		for (int k = 0; k < puffs; k++)
		{
			double a = a0 + k * 360.0 / puffs + frandom[RSQMLPound](-8, 8);
			let p = RSQML_PoundDust(RSQML_PoundFX.Make("RSQML_PoundDust", at, frandom[RSQMLPound](0.55, 0.85)));
			if (!p) continue;
			p.Ride(at, a, reach, Room(room, a) - 10);
		}

		// the rocks
		int live = 0;
		let it = ThinkerIterator.Create("RSQML_PoundRock", ROCK_STAT);
		while (it.Next()) live++;
		int n = min(clamp(15 + 2 * lv, 15, 25), ROCK_CAP - live);
		for (int k = 0; k < n; k++)
		{
			double a = frandom[RSQMLPound](0, 360);
			double r0 = frandom[RSQMLPound](4, 14);
			let r = RSQML_PoundRock(Actor.Spawn("RSQML_PoundRock", at + (cos(a) * r0, sin(a) * r0, 6), NO_REPLACE));
			if (r) r.Launch(a, Room(room, a) - r0 - 6);
		}
	}

	// the room toward angle a, from the 8 traces (the nearer of the two traces either side)
	static double Room(Array<double> room, double a)
	{
		double s = a - 360.0 * floor(a / 360.0);
		int k0 = int(s / (360.0 / ROOM_DIRS)) % ROOM_DIRS;
		return max(0.0, min(room[k0], room[(k0 + 1) % ROOM_DIRS]));
	}
}

// the base: an effect with its own clock. Step() is one tic of the world's time (RSQML_Clock); age counts from 0.
class RSQML_PoundFX : Actor
{
	int age;
	double clk, a0;
	transient Service sm;
	transient bool smLooked;
	Default
	{
		RenderStyle "Translucent"; Radius 1; Height 1;
		+NOINTERACTION +NOBLOCKMAP +NOGRAVITY +NOTONAUTOMAP +DONTSPLASH +NOTELEPORT
	}

	static Actor Make(Class<Actor> cls, Vector3 at, double sc)
	{
		let a = RSQML_PoundFX(Actor.Spawn(cls, at, NO_REPLACE));
		if (!a) return null;
		a.scale = (sc, sc);
		a.a0 = a.alpha;
		a.Begin();
		return a;
	}
	virtual void Begin() {}
	virtual void Step() {}
	override void Tick()
	{
		if (isFrozen()) return;
		if (!smLooked) { smLooked = true; sm = RSQML_Clock.Find(); }
		clk += RSQML_Clock.W(sm);
		while (clk >= 1.0)
		{
			clk -= 1.0;
			Step();
			if (bDestroyed) return;
			age++;
		}
	}
	// a flat on the floor at a random turn and flip
	void LayFlat()
	{
		bFlatSprite = true; bRollSprite = true; bRollCenter = true;
		angle = frandom[RSQMLPound](0, 360);
		roll = frandom[RSQMLPound](0, 360);
		bXFlip = random[RSQMLPound](0, 1) == 1;
	}
	States { Spawn: TNT1 A -1; Stop; }
}

// the star flash: at full on the first tic, held 2, gone over the next 5 (decay 2.5x the rise)
class RSQML_PoundFlash : RSQML_PoundFX
{
	Default { RenderStyle "Add"; +BRIGHT +FORCEXYBILLBOARD }
	override void Step()
	{
		if (age >= 7) { Destroy(); return; }
		alpha = age < 2 ? 1.0 : 1.0 - (age - 1) / 6.0;
		double s = scale.x * (age < 2 ? 1.0 : 1.04);
		scale = (s, s);
	}
	States { Spawn: MZSF A -1 Bright; Stop; }
}

// the burst: 4 drawings, 2 tics each
class RSQML_PoundBurstFX : RSQML_PoundFX
{
	Default { +BRIGHT +FORCEXYBILLBOARD }
	override void Begin() { bXFlip = random[RSQMLPound](0, 1) == 1; }
	override void Step()
	{
		if (age >= 8) { Destroy(); return; }
		frame = age / 2;
	}
	States { Spawn: MZSU A -1 Bright; Stop; }
}

// the dust explosion at the center: every other drawing of its 25, 2 tics each (26 tics)
class RSQML_PoundDustX : RSQML_PoundFX
{
	Default { +BRIGHT +FORCEXYBILLBOARD Alpha 0.95; }
	override void Begin() { bXFlip = random[RSQMLPound](0, 1) == 1; }
	override void Step()
	{
		if (age >= 26) { Destroy(); return; }
		frame = min(24, (age / 2) * 2);
		if (age > 16) alpha = a0 * (26 - age) / 10.0;
	}
	States { Spawn: MZE1 A -1 Bright; Stop; }
}

// the orange swirl ground shock, flat under the wave: 3 drawings, 3 tics each, turning, then gone over 9 tics
class RSQML_PoundSwirl : RSQML_PoundFX
{
	Default { RenderStyle "Add"; Alpha 0.9; +BRIGHT }
	override void Begin() { LayFlat(); alpha = a0 * 0.6; }
	override void Step()
	{
		if (age >= 15) { Destroy(); return; }
		frame = min(2, age / 3);
		roll += 4;
		alpha = age < 2 ? a0 * (0.6 + 0.2 * age) : age < 6 ? a0 : a0 * (15 - age) / 9.0;
	}
	States { Spawn: MZSE A -1 Bright; Stop; }
}

// radial sparks skittering out along the floor: RSS3's 7 drawings (2 tics each) and RSS2's 2 (3 tics each)
class RSQML_PoundSparks3 : RSQML_PoundFX
{
	Default { RenderStyle "Add"; +BRIGHT }
	override void Begin() { LayFlat(); }
	override void Step()
	{
		if (age >= 14) { Destroy(); return; }
		frame = age / 2;
		if (age >= 9) alpha = a0 * (14 - age) / 5.0;
	}
	States { Spawn: MZS3 A -1 Bright; Stop; }
}
class RSQML_PoundSparks2 : RSQML_PoundFX
{
	Default { RenderStyle "Add"; +BRIGHT }
	override void Begin() { LayFlat(); }
	override void Step()
	{
		if (age >= 9) { Destroy(); return; }
		frame = min(1, age / 3);
		if (age >= 6) alpha = a0 * (9 - age) / 3.0;
	}
	States { Spawn: MZS2 A -1 Bright; Stop; }
}

// THE FLOOR CRACKS: A-E race out (1 tic each), F-M cool over 52 tics (each held longer than the one before), M (the
// plain dark crack, lit by the room) held 3 seconds, then faded over one
class RSQML_PoundCrack : RSQML_PoundFX
{
	int shape;
	Default { +BRIGHT }
	static const int COOL[] = { 2, 3, 4, 5, 7, 8, 10, 13 };
	const HOLD = 105;
	const FADE = 35;

	static void Put(Vector3 at, int shape, double sc)
	{
		let c = RSQML_PoundCrack(RSQML_PoundFX.Make("RSQML_PoundCrack", at, sc));
		if (!c) return;
		c.shape = clamp(shape, 0, 5);
		c.sprite = GetSpriteIndex(String.Format("MZC%d", c.shape + 1));
		c.frame = 0;
	}
	override void Begin() { LayFlat(); }
	override void Step()
	{
		if (age < 5) { frame = age; return; }
		int t = age - 5;
		for (int k = 0; k < 8; k++)
		{
			if (t < COOL[k]) { frame = 5 + k; return; }
			t -= COOL[k];
		}
		frame = 12;
		bBright = false;
		if (t >= HOLD + FADE) { Destroy(); return; }
		if (t >= HOLD) alpha = a0 * (HOLD + FADE - t) / double(FADE);
	}
	States
	{
	Spawn: MZC1 A -1; Stop;
	Sprites: MZC2 A 0; MZC3 A 0; MZC4 A 0; MZC5 A 0; MZC6 A 0; Stop;
	}
}

// THE DUST WALL: one puff riding the pixel wave's edge (its radius frame by frame, as RSQML_PixelWave draws it: 21 to 89
// px of 89 over 18 tics), stopped short of a wall, rising a little; its 16 drawings 2 tics each, then gone over 10 tics
class RSQML_PoundDust : RSQML_PoundFX
{
	Vector3 center;
	double ang, reach, stopAt, rise;
	int f0;
	Name which;
	Default { Alpha 0.8; }
	void Ride(Vector3 at, double a, double r, double room)
	{
		center = at; ang = a; reach = r; stopAt = max(8.0, room);
		rise = frandom[RSQMLPound](0.25, 0.5);
		f0 = random[RSQMLPound](0, 2);
		int k = random[RSQMLPound](0, 2);
		sprite = GetSpriteIndex(k == 0 ? 'MZK6' : k == 1 ? 'MZK7' : 'MZK8');
		bXFlip = random[RSQMLPound](0, 1) == 1;
		Place();
	}
	void Place()
	{
		double f = min(age, 17) / 17.0;
		double rad = min(reach * (21.0 + 68.0 * f) / 89.0 + max(0, age - 17) * 0.5, stopAt);
		SetOrigin(center + (cos(ang) * rad, sin(ang) * rad, 24.0 * scale.y + age * rise), true);
	}
	override void Step()
	{
		int f = f0 + age / 2;
		if (f >= 16) { Destroy(); return; }
		frame = f;
		Place();
		if (age < 2) alpha = a0 * (0.5 + 0.25 * age);
		else if (f >= 11) alpha = a0 * (16 - f) / 5.0;
		else alpha = a0;
	}
	States
	{
	Spawn: MZK6 A -1; Stop;
	Sprites: MZK7 A 0; MZK8 A 0; Stop;
	}
}

// THE ROCK DEBRIS: thrown out on a ballistic arc, tumbling through its 16 drawings (2 tics a drawing), one bounce with a
// dust tick, settled, then shrunk and faded away; under 3 seconds in all. Moved by hand: no blockmap, no collision but
// the floor under it (GetZAt) and the room the pound's traces found that way.
class RSQML_PoundRock : RSQML_PoundFX
{
	Vector3 v;
	double room, went, half, s0, bottom;
	int phase, spin, settled;
	const GRAV = 0.9;
	static const int SIZE_PX[] = { 22, 19, 17, 15, 13, 11 };   // the drawn frames' width (gen_rocks.py: size + outline)

	override void Begin() {}
	void Launch(double a, double maxRoom)
	{
		ChangeStatNum(RSQML_Pound.ROCK_STAT);
		int k = random[RSQMLPound](0, 5);
		sprite = GetSpriteIndex(String.Format("MZR%d", k + 1));
		frame = random[RSQMLPound](0, 15);
		double sc = frandom[RSQMLPound](0.8, 1.15);
		scale = (sc, sc);
		s0 = sc;
		a0 = alpha;
		half = SIZE_PX[k] * 0.5 * sc;
		double hs = frandom[RSQMLPound](2.2, 6.0);
		v = (cos(a) * hs, sin(a) * hs, frandom[RSQMLPound](3.5, 7.5));
		room = max(0.0, maxRoom);
		spin = random[RSQMLPound](0, 1) ? 1 : -1;
		bXFlip = random[RSQMLPound](0, 1) == 1;
		double fz = GetZAt(pos.x, pos.y, 0, GZF_ABSOLUTEPOS);
		SetOrigin((pos.xy, max(pos.z, fz + half)), false);
	}
	override void Step()
	{
		// gone early when no player is near
		if (age % 16 == 15 && !Near()) { Destroy(); return; }
		if (phase < 2)
		{
			if (age % (phase == 0 ? 2 : 3) == 0) frame = (frame + spin + 16) % 16;   // the tumble
			v.z -= GRAV;
			Vector2 step = v.xy;
			double hs = step.Length();
			if (went + hs > room) { step = (0, 0); v.xy = (0, 0); }   // the wall: drop where it is
			went += step.Length();
			Vector3 np = (pos.x + step.x, pos.y + step.y, pos.z + v.z);
			double fz = GetZAt(np.x, np.y, 0, GZF_ABSOLUTEPOS);
			if (np.z - half <= fz && v.z < 0)
			{
				np.z = fz + half;
				if (phase == 0)
				{
					phase = 1;   // the one bounce, and its dust tick
					v.z = -v.z * 0.38;
					v.xy *= 0.45;
					let d = Actor.Spawn("RSQML_DustPuff", (np.xy, fz + 3), NO_REPLACE);
					if (d) d.scale *= 0.3;
				}
				else { phase = 2; settled = age; v = (0, 0, 0); bottom = fz; }
			}
			SetOrigin(np, true);
			if (age > 60 && phase < 2) { phase = 2; settled = age; bottom = pos.z - half; }
			return;
		}
		// settled: held, then shrunk (on the spot it lies) and faded away
		int t = age - settled;
		if (t >= 50) { Destroy(); return; }
		if (t >= 30)
		{
			double f = (50 - t) / 20.0;
			alpha = a0 * f;
			double s = s0 * (0.4 + 0.6 * f);
			scale = (s, s);
			SetOrigin((pos.xy, bottom + half * s / s0), true);
		}
	}
	bool Near()
	{
		for (int pn = 0; pn < MAXPLAYERS; pn++)
		{
			if (playeringame[pn] && players[pn].mo && Distance3D(players[pn].mo) < 1600) return true;
		}
		return false;
	}
	States
	{
	Spawn: MZR1 A -1; Stop;
	Sprites: MZR2 A 0; MZR3 A 0; MZR4 A 0; MZR5 A 0; MZR6 A 0; Stop;
	}
}

// for the console and the load check: `summon RSQML_PoundFXTest` plays the whole show where it lands (level 3, reach 2.5 m)
class RSQML_PoundFXTest : Actor
{
	Default { +NOINTERACTION +NOBLOCKMAP +NOGRAVITY Radius 1; Height 1; }
	override void PostBeginPlay()
	{
		Super.PostBeginPlay();
		RSQML_Pound.Fire(self, (pos.xy, floorz), 2.5 * RSQML.UnitsPerMetre(), 3);
		RSQML_PixelWave.At((pos.xy, floorz), 2.5 * RSQML.UnitsPerMetre());
		Destroy();
	}
	States { Spawn: TNT1 A -1; Stop; }
}
