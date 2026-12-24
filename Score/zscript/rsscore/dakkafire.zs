// ============================================================================
// DAKKA'S REVIVAL FIRE (owner 2026-12-16 04:39: "for the revive, I'd like to revisit the OG https://github.com/0dot0repeating/
// dakka which permission is given for us to do anything with. i have always loved it but it was a performance killer.
// visually it is beautiful and leans more into the doom style than the psx style").
//
// THE ORIGINAL (Dakka, ijon: decorate/main/scorestuff.dec, DakkaReviveExplosion): for 71 tics it sends up a flame from
// each of 8 points on a ring 80 units round the player, the ring turning 2.5 degrees a tic, plus a ground flame from each
// that drifts round the ring; every flame leaves a puff of DFLM fire (additive, alpha 0.35, scale 0.15) every tic or two.
// A flame lives 49 tics rising 2.5 a tic, so each spoke leaves a helix 122 degrees long and the eight overlap into one
// spinning cylinder of fire round the player, about 120 units tall. Then 32 last flames go up and it is over. Its cost:
// about 400 rising flames alive at once, each an A_Explode every 2 tics (some 200 blockmap damage scans a tic), about 100
// ground flames, and some 2,500 additive puff actors alive, each its own draw call per eye.
//
// HERE: the same fire, baked. tools/dakkafire/bake_dakkafire.py simulates the original flame by flame and puff by puff
// and draws each puff onto the cylinder, in the frame that turns with the spokes, as the original draws it (its own DFLM
// frames, additive, alpha 0.35; nearest neighbour). The cylinder is 16 wall sprites standing on the ring, a frame a tic,
// turning 2.5 degrees a tic while the spokes would. A wall sprite is a real surface, so in the headset the fire is a true
// cylinder round you, not a set of cards turning to face you. 16 sprites and one thinker that does not think between tics
// beyond placing them; one damage pass every 2 tics in place of the ~200 scans a tic, at about the original's rate.
//
// Like the original it stays where the revival happened (the original's explosion never moved). Soul fire (the revival
// that spends the last life, as revive.zs): the blue bake. The blast and the guard are revive.zs's, unchanged.
// ============================================================================

class RS_ScoreDakkaFire : Actor
{
	const N_PANELS  = 16;           // round the whole ring; panel j shows bake panel j % RS_ScoreDakkaData.PANELS
	const FIRE_TOP  = 136.0;        // the bake's fire stays under this: a lower room presses the panels to fit
	const HURT_EVERY = 2;           // the original's flames hurt every 2 tics
	const HURT_BAND = 32.0;         // ...within 32 units of a flame (its full-damage distance)
	const HURT_DMG  = 5;            // about the original's flames within reach of a monster on the ring, per pass
	const LIGHT_R   = 220;

	Actor panel[N_PANELS];
	int sprIdx[40];                 // the palette's sprite names (RS_ScoreDakkaData.NAMES), looked up once
	int t;
	double spin0, floorZ, yScale;
	bool soul;
	int lightCol;

	Default
	{
		+NOINTERACTION
		+NOBLOCKMAP
		+NOTONAUTOMAP
		+NODAMAGETHRUST
		Radius 4;
		Height 4;
		RenderStyle "None";
		Obituary "%k basked in the glory of %o's revival.";
	}

	States
	{
	Spawn:
		TNT1 A -1;
		Stop;
	}

	// Revival Fire Look (rs_score_revivelook): 0 Dakka (the default), 1 the five shapes of flame tongues (revive.zs)
	static bool Wanted(Actor who)
	{
		if (!who || !who.player) return true;
		let cv = RSSC_CvKeep.Get("rs_score_revivelook", who.player);
		return !cv || cv.GetInt() == 0;
	}

	// who: the player revived (the fire's owner: it never hurts him). livesLeft as revive.zs: 0 is soul fire, -1 not known.
	// around: where it burns, when that is not round him (a friend of his: awards.zs "revivefire.friend").
	static RS_ScoreDakkaFire Start(Actor who, int livesLeft = -1, Actor around = null)
	{
		if (!who) return null;
		if (!around) around = who;
		let c = RS_ScoreDakkaFire(Actor.Spawn("RS_ScoreDakkaFire", (around.pos.xy, around.floorz), NO_REPLACE));
		if (!c) return null;
		c.target = who;
		c.soul = livesLeft == 0 || (livesLeft < 0 && random(1, 6) == 1);
		c.spin0 = around.angle;
		c.floorZ = around.floorz;
		// a room lower than the fire: the panels pressed to its height (the fire meets the ceiling, as the original's did)
		double room = around.ceilingz - around.floorz - 2.0;
		c.yScale = room < FIRE_TOP ? max(0.25, room / FIRE_TOP) : 1.0;
		for (int i = 0; i < RS_ScoreDakkaData.NAMES; i++)
			c.sprIdx[i] = GetSpriteIndex(c.soul ? RS_ScoreDakkaData.Soul(i) : RS_ScoreDakkaData.Fire(i));
		for (int j = 0; j < N_PANELS; j++)
		{
			c.panel[j] = Actor.Spawn("RS_ScoreDakkaPanel", c.pos, NO_REPLACE);
			if (c.panel[j]) c.panel[j].Scale = (RS_ScoreDakkaData.XSCALE, c.yScale);
		}
		c.lightCol = c.soul ? 0x60A0FF : 0xFF7A30;
		RSSC_FakeLights.Attach(c, 'RSScoreDakka', 0, c.lightCol, LIGHT_R, 0, 8, (0, 0, 48));
		if (RS_ScoreHandler.DebugOn()) Console.Printf("RS_Score: Dakka revival fire%s", c.soul ? " (soul fire)" : "");
		c.Place();
		return c;
	}

	override void OnDestroy()
	{
		for (int j = 0; j < N_PANELS; j++) if (panel[j]) panel[j].Destroy();
		RSSC_FakeLights.Remove(self, 'RSScoreDakka');
		Super.OnDestroy();
	}

	override void Tick()
	{
		if (IsFrozen()) return;
		t++;
		if (t >= RS_ScoreDakkaData.TICS) { Destroy(); return; }
		Place();
		if (t % HURT_EVERY == 0) Hurt();
		// the light: full while the spokes turn, then down with the fire
		int e = RS_ScoreDakkaData.EMIT;
		if (t > e)
		{
			int r = int(LIGHT_R * (1.0 - double(t - e) / (RS_ScoreDakkaData.TICS - e)));
			if (r > 8) RSSC_FakeLights.Attach(self, 'RSScoreDakka', 0, lightCol, r, 0, 8, (0, 0, 48));
			else RSSC_FakeLights.Remove(self, 'RSScoreDakka');
		}
	}

	// the panels on the ring at tic t: turning with the spokes, each showing its bake frame
	void Place()
	{
		int nPan = RS_ScoreDakkaData.PANELS;
		double spin = spin0 + RS_ScoreDakkaData.STEP * min(t, RS_ScoreDakkaData.EMIT - 1);
		double span = 360.0 / N_PANELS;
		double r = RS_ScoreDakkaData.RING;
		for (int j = 0; j < N_PANELS; j++)
		{
			let p = panel[j];
			if (!p) continue;
			double a = spin + (j + 0.5) * span;
			p.SetOrigin((pos.x + cos(a) * r, pos.y + sin(a) * r, floorZ), true);
			p.angle = a + 180.0;          // a wall sprite lies across its angle: its face toward the ring's centre
			int idx = (j % nPan) * RS_ScoreDakkaData.TICS + t;
			p.sprite = sprIdx[idx / 26];
			p.frame = idx % 26;
			if (t == 0) p.ClearInterpolation();
		}
	}

	// the original's flames, every 2 tics: a monster standing in the wall of fire, under its top, is burnt (painless
	// mostly, as 6 of the original's 7 flames were). The player who was revived and other players are never hurt.
	void Hurt()
	{
		double r = RS_ScoreDakkaData.RING;
		double top = floorZ + min(t, 49) * 2.5 * yScale + 16.0;
		if (t > RS_ScoreDakkaData.EMIT + 49) return;
		let it = BlockThingsIterator.CreateFromPos(pos.x, pos.y, floorZ, top - floorZ, r + HURT_BAND + 64.0, false);
		while (it.Next())
		{
			let m = it.thing;
			if (!m || !m.bShootable || m.health <= 0 || m.player || m == target || m.bFriendly) continue;
			double d = (m.pos.xy - pos.xy).Length();
			if (abs(d - r) > HURT_BAND + m.radius) continue;
			if (m.pos.z > top || m.pos.z + m.height < floorZ) continue;
			m.DamageMobj(self, target, HURT_DMG, 'Fire', random(0, 6) ? DMG_NO_PAIN : 0);
		}
	}
}

// One panel of the cylinder: a wall sprite and nothing else; the controller places it and sets its frame every tic.
class RS_ScoreDakkaPanel : Actor
{
	Default
	{
		+NOINTERACTION
		+NOBLOCKMAP
		+NOTONAUTOMAP
		+DONTSPLASH
		+WALLSPRITE
		+BRIGHT
		Radius 1;
		Height 1;
		RenderStyle "Add";
		Alpha 1.0;
	}

	States
	{
	Spawn:
		TNT1 A -1 Bright;
		Stop;
	}

	override void Tick() {}
}
