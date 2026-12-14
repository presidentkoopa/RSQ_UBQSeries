// RSQ Score -- THE LIFE CRATE (owner 2026-11-07, design/NEAR_DEATH.md "v3 getting up, and the life crate"; the Boss's 1UP,
// owner 2026-11-16, design/BANNERS_AND_HUD.md 6). Score owns it; other mods spawn it BY NAME only when Score is loaded
// (RSQ Miniboss: a Boss win drops it where the miniboss died). Touching it is +1 Score life, with an earned life's cue and
// the +1UP banner (handler.zs RunRewardCue).
//   LOOK      the Berserk pack (PSTR; Brutal Doom's voxel when BD_VoxelPack is loaded) in Score's gold (TRNSLATE
//             RSQSC_LifeGold), full-bright, a gold light, spinning (a voxel turns; the sprite turns as a coin does), and a
//             LOOT BEAM (2026-12-14, a legendary drop): a solid gold column from the crate to the ceiling (1024 up under
//             sky) -- a bright narrow core with bands rising up it, a softer wider glow round it that fades toward the
//             top, both on a slow pulse -- and a ring on the floor that pulses outward about once a second. Four model
//             actors (RSQ_ScoreLifeBeam, below; models and MODELDEF from tools/lifebeam/gen_lifebeam.py), additive and
//             full-bright: no particles, no light beyond the crate's own. The crate moves them every tic (it can be
//             pulled by Distance Grab and floats home), reads its ceiling every tic, and they go when it goes.
//   STAYS     until it is picked up (2026-11-16: no 10 s timer, no red fade). Gold all its life. RSQ Distance Grab can pull
//             it (its rule service, "grab.rule", by name, as RSQ SlowMo's v2 crate was).
//   FLOATS    BACK UP if it falls where the player cannot reach it (2026-11-16). The test (my choice, kept simple): HOME is
//             where it was spawned (the miniboss's death spot) and the floor there; once its own z is more than FALL_MAX
//             (64) units below that floor -- a pit, the foot of a ledge, a lift that went down -- or it is outside the
//             level, it floats straight back up to HOME at FLOAT_SPEED a tic (through anything: a pickup has no business
//             colliding on the way) and hovers there, gravity off, until it is taken. A boss that dies in the air over a
//             pit gives a HOME floor that is the pit's own: then nothing floats (said, not solved).
class RSQ_ScoreLifeCrate : Inventory
{
	int born;
	Vector3 home;              // where it was spawned (the miniboss's death spot)
	double homeFloor;          // the floor there
	bool floating, hovering;
	Array<RSQ_ScoreLifeBeam> beam;   // core, glow, two floor rings
	int clock;                 // its own tics, for the spin, the scroll and the pulses
	bool voxel;                // drawn as a voxel (turns by angle) or as the sprite (turns as a coin, by Scale.X)
	double baseScaleX;
	SpriteID coreSpr[16], ringSpr;   // the core's sprite names (one a skin of its scrolled bands), the ring's
	const FALL_MAX = 64.0;     // this far below HOME's floor counts as out of reach
	const FLOAT_SPEED = 6.0;   // units a tic on the way back up
	Default
	{
		Inventory.PickupMessage "";
		Inventory.PickupSound "misc/p_pkup";
		Tag "Score Life";
		Radius 16;
		Height 24;
		+DONTGIB
		+BRIGHT
		+INVENTORY.NEVERRESPAWN
		+INVENTORY.ALWAYSPICKUP
		+NOTIMEFREEZE
		+INTERPOLATEANGLES
	}
	States
	{
	Spawn:
		PSTR A -1;
		Stop;
	}
	override void PostBeginPlay()
	{
		Super.PostBeginPlay();
		born = level.maptime;
		home = pos;
		homeFloor = floorz;
		A_SetTranslation('RSQSC_LifeGold');
		RSSC_FakeLights.Attach(self, 'RSQSC_Life', DynamicLight.PointLight, Color(255, 255, 200, 48), 96, 0, 0, (0, 0, 20));
		voxel = Wads.CheckNumForName("PSTRA", Wads.ns_voxels) >= 0 || Wads.CheckNumForName("PSTRA0", Wads.ns_voxels) >= 0;
		baseScaleX = Scale.X;
		for (int i = 0; i < 16; i++) coreSpr[i] = GetSpriteIndex(String.Format("QLB%c", 65 + i));   // QLBA..QLBP
		ringSpr = GetSpriteIndex('QLRG');
		for (int i = 0; i < 4; i++)
		{
			let b = RSQ_ScoreLifeBeam(Spawn("RSQ_ScoreLifeBeam", pos, NO_REPLACE));
			if (b) { b.part = i; b.crate = self; beam.Push(b); }
		}
		BeamStep();
		GrabRule();
		if (RS_ScoreHandler.DebugOn()) Console.Printf("RS_Score: the life crate at %.0f %.0f %.0f (floor %.0f): stays until taken, floats back up from more than %.0f below", pos.x, pos.y, pos.z, homeFloor, FALL_MAX);
	}
	static void GrabRule()
	{
		let it = RSSC_Lookup.Find("RSQDG_GrabRuleService");
		Service s;
		while (s = it.Next())
		{
			if (s.GetInt("grab.hello", "", 0, 0, null, '') != 1) continue;
			s.GetInt("grab.rule", "RSQ_ScoreLifeCrate", 0, 0, null, 'RSQ_Score');
			s.GetInt("grab.weight", "RSQ_ScoreLifeCrate", 0, 2.0, null, '');
			return;
		}
	}
	override void Tick()
	{
		Super.Tick();
		if (Owner || bDestroyed) return;
		// OUT OF REACH: back up to where the miniboss died
		if (!floating && !hovering && (pos.z < homeFloor - FALL_MAX || !level.IsPointInLevel(pos)))
		{
			floating = true;
			bNOGRAVITY = true;
			vel = (0, 0, 0);
			if (RS_ScoreHandler.DebugOn()) Console.Printf("RS_Score: the life crate fell out of reach (z %.0f, its home's floor %.0f): floating back up", pos.z, homeFloor);
		}
		if (floating)
		{
			Vector3 to = (home.xy, max(home.z, homeFloor));
			Vector3 d = level.Vec3Diff(pos, to);
			double l = d.Length();
			vel = (0, 0, 0);
			if (l <= FLOAT_SPEED) { SetOrigin(to, true); floating = false; hovering = true;
				if (RS_ScoreHandler.DebugOn()) Console.Printf("RS_Score: the life crate is back where the miniboss died (%.0f %.0f %.0f), hovering", pos.x, pos.y, pos.z); }
			else SetOrigin(pos + d / l * FLOAT_SPEED, true);
		}
		else if (hovering) vel = (0, 0, 0);
		clock++;
		// THE SPIN: a voxel turns; the sprite turns as a coin does (its back is the mirror of its face)
		if (voxel) Angle += SPIN;
		else Scale.X = baseScaleX * cos(clock * SPIN);
		BeamStep();
	}
	const SPIN = 4.0;          // degrees a tic: a turn in 2.6 s
	const BEAM_CAP = 1024.0;   // the column's height under sky, and its most anywhere
	const PULSE = 70.0;        // tics a pulse (2 s)
	const RING_T = 36;         // tics a floor ring (two, half a ring apart)

	// THE BEAM, every tic: on the crate (where it is now, and where it was a tic ago, so it is drawn where the crate is
	// drawn), as tall as the room over it -- the engine's own ceilingz for the crate, which every move refreshes -- or
	// BEAM_CAP up into the sky.
	void BeamStep()
	{
		bool sky = CurSector && CurSector.GetTexture(Sector.ceiling) == skyflatnum && ceilingz >= CurSector.ceilingplane.ZAtPoint(pos.xy) - 1;
		double h = sky ? BEAM_CAP : clamp(ceilingz - pos.z, 4.0, BEAM_CAP);
		double p = sin(clock * 360.0 / PULSE);
		for (int i = 0; i < beam.Size(); i++)
		{
			let b = beam[i];
			if (!b || b.bDestroyed) continue;
			b.SetOrigin(pos + (0, 0, i >= 2 ? 0.6 : 0), true);
			b.Prev = Prev + (0, 0, i >= 2 ? 0.6 : 0);
			if (i == 0)
			{
				// the core: one skin a tic (the bands rise 4 units a tic), the frame by height in 64s, Scale.Y the rest
				int k = clamp(int(ceil(h / 64.0)), 1, 16);
				b.sprite = coreSpr[clock % 16];
				b.frame = k - 1;
				b.Scale = (1.0 + 0.06 * p, h / (64.0 * k));
				b.Alpha = 0.85 + 0.15 * p;
			}
			else if (i == 1)
			{
				// the glow: wider and softer, the pulse's swell a little behind the core's
				double q = sin(clock * 360.0 / PULSE - 40);
				b.Scale = (1.0 + 0.12 * q, h / 64.0);
				b.Alpha = 0.55 + 0.25 * q;
			}
			else
			{
				// a floor ring: out from the crate (64 * Scale.X units), in quickly and fading as it goes -- from nothing
				// (alpha 0 the tic it starts again small)
				double f = ((clock + (i - 2) * RING_T / 2) % RING_T) / double(RING_T);
				double r = 0.15 + 1.1 * (1.0 - (1.0 - f) * (1.0 - f));
				b.sprite = ringSpr;
				b.Scale = (r, 1.0);
				b.Alpha = 0.9 * (1.0 - f) ** 1.5 * min(1.0, f * 6.0);
			}
		}
	}
	void BeamOff()
	{
		for (int i = 0; i < beam.Size(); i++) if (beam[i]) beam[i].Destroy();
		beam.Clear();
	}
	override void OnDestroy()
	{
		BeamOff();
		Super.OnDestroy();
	}
	override bool TryPickup(in out Actor toucher)
	{
		if (!toucher || !toucher.player) return false;
		let tr = RS_ScoreTracker(toucher.FindInventory("RS_ScoreTracker"));
		if (!tr) return false;
		// +1 life, given as an earned life is (RS_ScoreService "givelife": the cue, the pips' pop, the +1UP banner; no slow
		// motion: that is for a life Score's own target pays)
		tr.extraLives    += 1;
		RS_ScoreHandler.RankLife(true);   // lives feed Rank (handler.zs)
		tr.rewardTic      = level.maptime;
		tr.rewardKind     = 1;
		tr.pendingLives  += 1;
		tr.rewardLifeTic  = max(1, level.maptime);
		tr.lifeFrom       = Pos + (0, 0, Height * 0.5);    // the 1UP world word rises from here (handler.zs RunRewardCue)
		tr.lifeFromTic    = max(1, level.maptime);
		if (RS_ScoreHandler.DebugOn()) Console.Printf("RS_Score: the life crate taken by player %d after %d tics: +1 life -> %d", toucher.PlayerNumber(), level.maptime - born, tr.extraLives);
		BeamOff();
		Scale.X = baseScaleX;
		GoAwayAndDie();
		return true;
	}
}

// RSQ_ScoreLifeCrate's loot beam: one piece of it (part 0 the core, 1 the glow, 2 and 3 the floor rings), a model
// (Score/MODELDEF.txt). The crate moves and shapes it every tic; on its own it only leaves when the crate is gone or taken.
class RSQ_ScoreLifeBeam : Actor
{
	int part;
	RSQ_ScoreLifeCrate crate;
	Default
	{
		RenderStyle "Add";
		Alpha 0.9;
		Radius 1;
		Height 1;
		+NOINTERACTION
		+NOBLOCKMAP
		+NOGRAVITY
		+NOTELEPORT
		+DONTSPLASH
		+NOTONAUTOMAP
		+BRIGHT
		+NOTIMEFREEZE
	}
	States
	{
	Spawn:
		QLGW A -1;
		Stop;
	Names:     // never entered: the core's sprite names, one a skin, so they exist
		QLBA A 0; QLBB A 0; QLBC A 0; QLBD A 0; QLBE A 0; QLBF A 0; QLBG A 0; QLBH A 0;
		QLBI A 0; QLBJ A 0; QLBK A 0; QLBL A 0; QLBM A 0; QLBN A 0; QLBO A 0; QLBP A 0;
		QLRG A 0;
		Stop;
	}
	override void Tick()
	{
		// no movement of its own; gone with the crate (taken, destroyed, or picked up into an inventory)
		if (!crate || crate.bDestroyed || crate.Owner || !crate.bSpecial) { Destroy(); return; }
	}
}
