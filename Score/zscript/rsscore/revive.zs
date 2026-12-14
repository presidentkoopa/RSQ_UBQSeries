// ============================================================================
// THE REVIVAL FIRE (owner 11-05: "the score, it fires off a column of fire like in the original when we use a life,
// right? ... i wanted an optimized version of that"; 12-14: "i would expect this to fire out from us in 6 directions,
// spiraling, for a small radius, i'd love more variety to it, but i love this psx1 visual").
//
// THE BLAST AND THE GUARD are the original's, parsed from Dakka's decorate/main/scorestuff.dec and
// acs/score/score_reward.h (ijon, WTFPL): Score_CheckRevival spawns DakkaReviveExplosion 32 above the player and gives
// RevivalIntervention (all damage x0). The explosion plays dakka/revive and does A_Explode(384, 256, no self-damage).
// Here: the same blast from this controller, the same sound (the caller), and RS_ScoreReviveGuard below.
//
// THE FIRE is PSX Doom's: flame tongues pre-rendered by our own tool, tools/revivefire/gen_revivefire.py, from the PSX
// Doom fire algorithm (Fabien Sanglard's write-up), into Score/sprites/revivefire/: RVF1-RVF6 (thin, fat, short,
// medium, forked, tall; 16 frames each), RVF7 the ember ring (8 frames, a flat sprite), RVF8 the scorch marks, and
// RVB1-RVB7 the same in a blue "soul fire" palette. No fire is worked out at run time: each tongue is a sprite whose
// frame, place, size and alpha this controller sets once a tic.
//
// THE LOOK: 5 to 7 arms (6 most often) spiral out from the player's feet to 96 units (2.5 m), all turning left or all
// right (random each time), one arm in three revivals reaching 128. Three tongues ride each arm at staggered phases:
// each is born small at the feet, grows to its full size a third of the way out, then shrinks and fades by the arm's
// end, and is born again at the feet while the arms last (64 tics). Each tongue picks its build (thin, fat, short,
// medium, forked), size, width, mirror, start frame, speed and a small twist of its own every time it is born. A faint
// ember ring sweeps out along the floor with each wave. Each arm leaves a small scorch mark where it ends, fading over
// about 4 s. The finale (from tic 56): four tall tongues burst up round the player, 36 units out, twisting the arms'
// way as they climb, and fade by tic 97.
//   SOUL FIRE: the blue set burns when the revival spends the player's last life (the caller passes the lives left; 0),
// and 1 time in 6 when the caller does not know (RSQ SlowMo's DOWN, which spends no life).
//
// COST: one controller and a fixed pool spawned on the first tic and never again: 3 tongues an arm (15 to 21), 4 column
// tongues, 1 ember ring, 1 scorch mark an arm (5 to 7): 26 to 34 actors (the 8-spoke ring it replaces was 33). One
// dynamic light, the same one as before (orange; pale blue for soul fire), easing out over the finale.
//
// IN VR the arms start at the feet and stay low while they are near (a newborn tongue is about 13 units tall); a tongue
// is full height (30 to 50 units) only some 40 units out, and the finale's column stands 36 units round the player, never
// on him. Everything follows the player while it burns, as before; the scorch marks stay where they fell.
// ============================================================================

class RS_ScoreReviveFire : Actor
{
	const ARM_MAX   = 7;
	const PER_ARM   = 3;
	const TONGUE_N  = 21;        // ARM_MAX * PER_ARM
	const COLUMN_N  = 4;
	const ARM_TICS  = 64;        // tongues are born at the feet until this tic
	const ARM_R0    = 12.0;      // where a tongue is born
	const ARM_R     = 96.0;      // where it dies
	const ARM_LONG  = 128.0;     // the long arm, when there is one
	const SPIRAL    = 140.0;     // how far an arm turns from the feet to its end, degrees
	const COL_START = 56;
	const COL_R     = 36.0;
	const SWEEP     = 32;        // the ember ring's sweep, tics (one a wave)
	const RING_PX   = 54.0;      // the ember ring sprite's radius, pixels
	const FIRE_END  = 98;        // the last column tongue is out by 97

	Actor tongF[TONGUE_N];
	Actor colF[COLUMN_N];
	Actor ring;
	Actor scorch[ARM_MAX];
	int tStart[TONGUE_N], tLife[TONGUE_N], tFrame[TONGUE_N], tSpeed[TONGUE_N];
	double tPeak[TONGUE_N], tWide[TONGUE_N], tTwist[TONGUE_N];
	int cStart[COLUMN_N], cLife[COLUMN_N], cFrame[COLUMN_N];
	double cPeak[COLUMN_N], cAng[COLUMN_N];
	bool laid[ARM_MAX];
	int sprTongue[6];
	int arms, longArm, step, lightCol;
	double dir, base;
	bool fire, soul;

	Default
	{
		+NOINTERACTION
		+NOBLOCKMAP
		+NOTONAUTOMAP
		+FORCERADIUSDMG
		+NODAMAGETHRUST
		Radius 4;
		Height 4;
		RenderStyle "None";
		Obituary "%k witnessed %o's revival.";
	}

	States
	{
	Spawn:
		TNT1 A -1;
		Stop;
	}

	// The revival: the blast now, and the fire if this player has it on ("Revival Fire", rs_score_revivefire).
	// livesLeft: the Score lives the player holds after this revival (0: it spent his last, soul fire), -1 not known.
	static RS_ScoreReviveFire Begin(Actor who, bool withFire, int livesLeft = -1)
	{
		if (!who) return null;
		let c = RS_ScoreReviveFire(Actor.Spawn("RS_ScoreReviveFire", who.pos + (0, 0, 32), ALLOW_REPLACE));
		if (!c) return null;
		c.target = who;            // the blast's source: the player, who it never hurts (no XF_HURTSOURCE, as the original)
		c.angle  = who.angle;
		c.fire   = withFire;
		c.A_Explode(384, 256, 0);
		if (withFire) c.MakePool(livesLeft);
		return c;
	}

	private void MakePool(int livesLeft)
	{
		soul = livesLeft == 0 || (livesLeft < 0 && random(1, 6) == 1);
		for (int v = 0; v < 6; v++)
		{
			Name nm = String.Format("%s%d", soul ? "RVB" : "RVF", v + 1);
			sprTongue[v] = GetSpriteIndex(nm);
		}

		// this revival's own shape
		arms    = random(0, 3) == 0 ? (random(0, 1) ? 5 : 7) : 6;
		dir     = random(0, 1) ? 1.0 : -1.0;
		base    = angle + frandom(-30.0, 30.0);
		longArm = random(1, 3) == 1 ? random(0, arms - 1) : -1;

		for (int k = 0; k < arms; k++)
		{
			for (int j = 0; j < PER_ARM; j++)
			{
				int i = k * PER_ARM + j;
				tongF[i] = Actor.Spawn("RS_ScoreReviveFlame", pos, NO_REPLACE);
				if (!tongF[i]) continue;
				tongF[i].bInvisible = true;
				Launch(i, 1 + j * 10 + k + random(0, 2));   // the first wave leaves the feet arm by arm
			}
			scorch[k] = Actor.Spawn("RS_ScoreReviveScorch", pos, NO_REPLACE);
			if (scorch[k])
			{
				scorch[k].bInvisible = true;
				scorch[k].frame = random(0, 2);
				scorch[k].angle = frandom(0, 360);
				scorch[k].Scale = (frandom(0.8, 1.2), frandom(0.8, 1.2));
			}
		}
		for (int c = 0; c < COLUMN_N; c++)
		{
			colF[c] = Actor.Spawn("RS_ScoreReviveFlame", pos, NO_REPLACE);
			if (!colF[c]) continue;
			colF[c].bInvisible = true;
			colF[c].sprite = sprTongue[5];
			colF[c].bXFlip = random(0, 1);
			cStart[c] = COL_START + c * 2 + random(0, 1);
			cLife[c]  = random(30, 34);
			cFrame[c] = random(0, 15);
			cPeak[c]  = frandom(0.9, 1.15);
			cAng[c]   = base + c * 90.0 + frandom(-20.0, 20.0);
		}
		ring = Actor.Spawn("RS_ScoreReviveRing", pos, NO_REPLACE);
		if (ring)
		{
			ring.bInvisible = true;
			ring.sprite = GetSpriteIndex(soul ? 'RVB7' : 'RVF7');
		}

		// one light for the whole fire, steady (no flicker)
		lightCol = soul ? 0x60A0FF : 0xFF7A30;
		RSSC_FakeLights.Attach(self, 'RSScoreRevive', 0, lightCol, 160, 0, 8, (0, 0, 8));   // point light, LF_ATTENUATE
	}

	// a tongue born at the feet at tic t0, with a new build, size and timing
	private void Launch(int i, int t0)
	{
		let f = tongF[i];
		if (!f) return;
		int v = random(0, 4);
		f.sprite  = sprTongue[v];
		f.bXFlip  = random(0, 1);
		tStart[i] = t0;
		tLife[i]  = random(26, 34);
		tFrame[i] = random(0, 15);
		tSpeed[i] = random(0, 3) == 0 ? 1 : 2;            // tics a frame: now and then a quicker, angrier tongue
		tPeak[i]  = frandom(0.5, 0.8) * (v == 2 ? 1.25 : 1.0);
		tWide[i]  = frandom(0.85, 1.15);
		tTwist[i] = frandom(-10.0, 10.0);
	}

	override void OnDestroy()
	{
		for (int i = 0; i < TONGUE_N; i++) if (tongF[i]) tongF[i].Destroy();
		for (int c = 0; c < COLUMN_N; c++) if (colF[c]) colF[c].Destroy();
		if (ring) ring.Destroy();
		for (int k = 0; k < ARM_MAX; k++) if (scorch[k] && scorch[k].bInvisible) scorch[k].Destroy();   // laid ones fade on their own
		Super.OnDestroy();
	}

	override void Tick()
	{
		if (IsFrozen()) return;
		step++;

		// the fire stays round the player
		if (target) SetOrigin(target.pos + (0, 0, 32), true);
		double floor = target ? target.floorz : pos.z - 32;

		if (!fire || step > FIRE_END)
		{
			if (step > 8) Destroy();   // the original held its explosion 8 tics past the last flame launch
			return;
		}

		// the arms
		for (int k = 0; k < arms; k++)
		{
			double len = k == longArm ? ARM_LONG : ARM_R;
			double armAng = base + k * 360.0 / arms;
			for (int j = 0; j < PER_ARM; j++)
			{
				int i = k * PER_ARM + j;
				let f = tongF[i];
				if (!f) continue;
				int age = step - tStart[i];
				if (age < 0) continue;
				if (age >= tLife[i])
				{
					if (j == 0 && !laid[k]) LayScorch(k, armAng + dir * SPIRAL + tTwist[i], len);
					if (step >= ARM_TICS) { f.bInvisible = true; continue; }
					Launch(i, step);
					age = 0;
				}
				double u = double(age) / tLife[i];
				double g = u < 0.4 ? 0.35 + 0.65 * u / 0.4 : 1.0 - 0.6 * (u - 0.4) / 0.6;   // grows, then shrinks
				f.Scale = (tPeak[i] * g * tWide[i], tPeak[i] * g);
				f.Alpha = u < 0.7 ? 1.0 : max(0.0, (1.0 - u) / 0.3);                      // and fades by the end
				f.frame = (tFrame[i] + age / tSpeed[i]) % 16;
				Place(f, armAng + dir * SPIRAL * u + tTwist[i], ARM_R0 + (len - ARM_R0) * u, 0, age == 0);
			}
		}

		// the finale: tall tongues burst up round the player
		for (int c = 0; c < COLUMN_N; c++)
		{
			let f = colF[c];
			if (!f) continue;
			int age = step - cStart[c];
			if (age < 0) continue;
			if (age >= cLife[c]) { f.bInvisible = true; continue; }
			double u = double(age) / cLife[c];
			double g = u < 0.2 ? 0.3 + 0.7 * u / 0.2 : (u < 0.65 ? 1.0 : 1.0 - 0.5 * (u - 0.65) / 0.35);
			f.Scale = (cPeak[c] * g, cPeak[c] * g);
			f.Alpha = u < 0.65 ? 1.0 : max(0.0, (1.0 - u) / 0.35);
			f.frame = (cFrame[c] + age / 2) % 16;
			Place(f, cAng[c] + dir * 90.0 * u, COL_R, 20.0 * u, age == 0);
		}

		// the ember ring, sweeping out with each wave
		if (ring)
		{
			if (step <= ARM_TICS)
			{
				double u = double((step - 1) % SWEEP) / SWEEP;
				double r = ARM_R0 + (ARM_R - ARM_R0) * u;
				ring.Scale = (r / RING_PX, r / RING_PX);
				ring.Alpha = 0.5 * (1.0 - u);
				ring.frame = (step / 2) % 8;
				ring.angle += dir * 3.0;
				ring.SetOrigin((pos.x, pos.y, floor + 1.0), (step - 1) % SWEEP != 0);
				if ((step - 1) % SWEEP == 0) ring.ClearInterpolation();
				ring.bInvisible = false;
			}
			else ring.bInvisible = true;
		}

		// the light eases out over the finale
		if (step > FIRE_END - 24 && step % 3 == 0)
		{
			int rad = int(160 * (1.0 - double(step - (FIRE_END - 24)) / 25.0));
			if (rad > 8) RSSC_FakeLights.Attach(self, 'RSScoreRevive', 0, lightCol, rad, 0, 8, (0, 0, 8));
			else RSSC_FakeLights.Remove(self, 'RSScoreRevive');
		}
	}

	// a scorch mark where arm k ends, once; it fades on its own
	private void LayScorch(int k, double a, double r)
	{
		laid[k] = true;
		let s = scorch[k];
		if (!s) return;
		double x = pos.x + cos(a) * r, y = pos.y + sin(a) * r;
		s.SetOrigin((x, y, GetZAt(x, y, 0, GZF_ABSOLUTEPOS) + 0.5), false);
		s.ClearInterpolation();
		s.bInvisible = false;
	}

	// a tongue at angle a, r out from the center, `up` above the floor under it
	private void Place(Actor f, double a, double r, double up, bool jump)
	{
		double x = pos.x + cos(a) * r, y = pos.y + sin(a) * r;
		f.SetOrigin((x, y, GetZAt(x, y, 0, GZF_ABSOLUTEPOS) + up), !jump);
		if (jump) f.ClearInterpolation();
		f.bInvisible = false;
	}
}

// One flame tongue of the pool: a sprite and nothing else. The controller places it and picks its sprite, frame, size
// and alpha every tic. Fullbright; Translucent so the PSX palette's colors stay as drawn and the alpha can fade it.
class RS_ScoreReviveFlame : Actor
{
	Default
	{
		+NOINTERACTION
		+NOBLOCKMAP
		+NOTONAUTOMAP
		+BRIGHT
		+DONTSPLASH
		Radius 1;
		Height 1;
		RenderStyle "Translucent";
		Alpha 1.0;
		Scale 0.6;
	}

	States
	{
	Spawn:
		RVF1 A -1 Bright;
		Stop;
	// never entered: names every frame the controller sets, so the engine loads them
	Cache:
		RVF1 ABCDEFGHIJKLMNOP 0 Bright;
		RVF2 ABCDEFGHIJKLMNOP 0 Bright;
		RVF3 ABCDEFGHIJKLMNOP 0 Bright;
		RVF4 ABCDEFGHIJKLMNOP 0 Bright;
		RVF5 ABCDEFGHIJKLMNOP 0 Bright;
		RVF6 ABCDEFGHIJKLMNOP 0 Bright;
		RVF7 ABCDEFGH 0 Bright;
		RVB1 ABCDEFGHIJKLMNOP 0 Bright;
		RVB2 ABCDEFGHIJKLMNOP 0 Bright;
		RVB3 ABCDEFGHIJKLMNOP 0 Bright;
		RVB4 ABCDEFGHIJKLMNOP 0 Bright;
		RVB5 ABCDEFGHIJKLMNOP 0 Bright;
		RVB6 ABCDEFGHIJKLMNOP 0 Bright;
		RVB7 ABCDEFGH 0 Bright;
		Stop;
	}

	override void Tick() {}   // no movement, no states: the controller does everything (a pooled sprite costs nothing to think)
}

// The ember ring: one flat sprite on the floor, scaled out from the feet to the arms' end by the controller.
class RS_ScoreReviveRing : RS_ScoreReviveFlame
{
	Default
	{
		+FLATSPRITE
		RenderStyle "Add";
		Alpha 0.5;
	}

	States
	{
	Spawn:
		RVF7 A -1 Bright;
		Stop;
	}
}

// A scorch mark: flat on the floor where an arm ended, held a second, then faded out over about 3 s. Not bright.
class RS_ScoreReviveScorch : Actor
{
	int age;

	Default
	{
		+NOINTERACTION
		+NOBLOCKMAP
		+NOTONAUTOMAP
		+DONTSPLASH
		+FLATSPRITE
		Radius 1;
		Height 1;
		RenderStyle "Translucent";
		Alpha 0.6;
	}

	States
	{
	Spawn:
		RVF8 A -1;
		Stop;
	Cache:
		RVF8 ABC 0;
		Stop;
	}

	override void Tick()
	{
		if (bInvisible || IsFrozen()) return;
		if (++age < 35) return;
		Alpha -= 0.006;
		if (Alpha <= 0) Destroy();
	}
}

// The original's RevivalIntervention: no damage at all while the revival plays (70 tics there; here 95, the length of the
// 8-spoke fire it was set for, kept as it was when the fire was rebuilt). The player is in buddha too while lives are held.
class RS_ScoreReviveGuard : Powerup
{
	Default
	{
		Powerup.Duration 95;
		+INVENTORY.UNDROPPABLE
		+INVENTORY.UNTOSSABLE
	}

	override void ModifyDamage(int damage, Name damageType, out int newdamage, bool passive, Actor inflictor, Actor source, int flags)
	{
		if (passive && damage > 0) newdamage = 0;
	}
}

// A LIFE SPENT: 5 s OF INVULNERABILITY (design/DOWN_LIVES_MINIBOSS_TIERS.md 3, owner 2026-11-16) after the revival guard's
// own 95 tics, as a PowerInvulnerable: the HUD's invulnerability bar (RSQ VisualRewards, design/BANNERS_AND_HUD.md 5) reads
// the player's PowerInvulnerable-family power and its EffectTics, nothing of ours by name. Given directly, not by a sphere,
// so no blend and no inverse colormap (BlendColor 0). Its name starts RSQ: RSQ SlowMo keeps the series' own classes on real
// time (and an item a player owns is on real time anyway), so 5 s are 5 real seconds in the slow motion that comes with it.
class RSQ_ScoreLifeInvul : PowerInvulnerable
{
	Default
	{
		Powerup.Duration 175;
		Inventory.Icon "TNT1A0";
		+INVENTORY.UNDROPPABLE
		+INVENTORY.UNTOSSABLE
	}

	// tics of it from now (a longer one already running is kept)
	static void Grant(Actor who, int tics)
	{
		if (!who || tics <= 0) return;
		let pw = Powerup(who.FindInventory("RSQ_ScoreLifeInvul"));
		if (!pw) { who.GiveInventory("RSQ_ScoreLifeInvul", 1); pw = Powerup(who.FindInventory("RSQ_ScoreLifeInvul")); }
		if (pw) pw.EffectTics = max(pw.EffectTics, tics);
	}
}
