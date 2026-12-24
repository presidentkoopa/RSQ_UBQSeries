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
// BIGGER, CHUNKIER, FIVE SHAPES (owner 2026-12-15 15:13: "our revive fire could be more extravagant ... could be more
// fire and variety and psx chunkiness to it"). What changed from the paragraph above:
//   MORE FIRE: 4 tongues an arm (were 3), up to 8 arms, each tongue about half again as big (so each fire pixel is about
//   a map unit: the PSX look, chunkier), and the finale is two rings of tall tongues, 4 at 36 units and 4 taller ones at
//   64, the outer ring a beat later; the fire lasts 108 tics (was 98).
//   CHUNKS: 24 square embers (RVF9 / RVB9, 3 shapes x 4 heats, big pixels) thrown up and out from the feet in three
//   bursts (the start, the second wave, the finale), falling under their own gravity and cooling white to red.
//   FIVE SHAPES, one picked each revival: SPIRAL (the one above), STAR (8 straight spokes, longer), VORTEX (5 arms wound
//   tight, 300 degrees), CROSSFIRE (every other arm turns the other way, so they cross), PULSE (every arm's tongues
//   leave together: rings of fire rolling out).
//
// COST: one controller and a fixed pool spawned on the first tic and never again: 3 tongues an arm (15 to 21), 4 column
// tongues, 1 ember ring, 1 scorch mark an arm (5 to 7): 26 to 34 actors (the 8-spoke ring it replaces was 33); since
// 12-15: 4 tongues an arm, 8 column tongues, 24 chunks: 58 to 73 actors, none of which thinks (their Tick is empty). One
// dynamic light, the same one as before (orange; pale blue for soul fire), easing out over the finale.
//
// IN VR the arms start at the feet and stay low while they are near (a newborn tongue is about 13 units tall); a tongue
// is full height (30 to 50 units) only some 40 units out, and the finale's column stands 36 units round the player, never
// on him. Everything follows the player while it burns, as before; the scorch marks stay where they fell.
// ============================================================================

class RS_ScoreReviveFire : Actor
{
	const ARM_MAX   = 8;
	const PER_ARM   = 4;
	const TONGUE_N  = 32;        // ARM_MAX * PER_ARM
	const COLUMN_N  = 8;         // 4 at COL_R, 4 taller at COL_R2
	const CHUNK_N   = 24;
	const CHUNK_G   = 0.9;       // a chunk's gravity, units a tic a tic
	enum EShape { SH_SPIRAL, SH_STAR, SH_VORTEX, SH_CROSS, SH_PULSE, SH_N };
	const ARM_TICS  = 64;        // tongues are born at the feet until this tic
	const ARM_R0    = 12.0;      // where a tongue is born
	const ARM_R     = 96.0;      // where it dies
	const ARM_LONG  = 128.0;     // the long arm, when there is one
	const SPIRAL    = 140.0;     // how far an arm turns from the feet to its end, degrees
	const COL_START = 56;
	const COL_R     = 36.0;
	const COL_R2    = 64.0;
	const SWEEP     = 32;        // the ember ring's sweep, tics (one a wave)
	const RING_PX   = 54.0;      // the ember ring sprite's radius, pixels
	const FIRE_END  = 108;       // the last column tongue is out by 107

	Actor tongF[TONGUE_N];
	Actor colF[COLUMN_N];
	Actor ring;
	Actor scorch[ARM_MAX];
	int tStart[TONGUE_N], tLife[TONGUE_N], tFrame[TONGUE_N], tSpeed[TONGUE_N];
	double tPeak[TONGUE_N], tWide[TONGUE_N], tTwist[TONGUE_N];
	int cStart[COLUMN_N], cLife[COLUMN_N], cFrame[COLUMN_N];
	double cPeak[COLUMN_N], cAng[COLUMN_N];
	bool laid[ARM_MAX];
	double armDir[ARM_MAX];
	Actor chunk[CHUNK_N];
	int kStart[CHUNK_N], kLife[CHUNK_N], kShape[CHUNK_N];
	Vector3 kVel[CHUNK_N], kFrom[CHUNK_N];
	bool kOut[CHUNK_N];
	int shape, sprChunk;
	double turn, reach;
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
	// around: whom it goes off round, when that is not the player it belongs to (a friend of his: awards.zs "revivefire.friend").
	Actor burnsAt;
	static RS_ScoreReviveFire Begin(Actor who, bool withFire, int livesLeft = -1, Actor around = null)
	{
		if (!who) return null;
		if (!around) around = who;
		let c = RS_ScoreReviveFire(Actor.Spawn("RS_ScoreReviveFire", around.pos + (0, 0, 32), ALLOW_REPLACE));
		if (!c) return null;
		c.target = who;            // the blast's source: the player, who it never hurts (no XF_HURTSOURCE, as the original)
		c.burnsAt = around;
		c.angle  = around.angle;
		// DAKKA'S FIRE (owner 2026-12-16, dakkafire.zs) unless this player picked the flame tongues below (Revival Fire Look)
		if (withFire && RS_ScoreDakkaFire.Wanted(who))
		{
			RS_ScoreDakkaFire.Start(who, livesLeft, around);
			withFire = false;          // this controller keeps only the blast, and goes the next tic
		}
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
		shape   = random(0, SH_N - 1);
		arms    = random(0, 3) == 0 ? (random(0, 1) ? 5 : 7) : 6;
		turn  = SPIRAL;
		reach   = ARM_R + 8.0;
		if (shape == SH_STAR)        { arms = 8; turn = frandom(0.0, 20.0); reach = ARM_LONG; }
		else if (shape == SH_VORTEX) { arms = 5; turn = 300.0; }
		else if (shape == SH_CROSS)  { arms = random(0, 1) ? 6 : 8; turn = 110.0; }
		else if (shape == SH_PULSE)  { arms = 8; turn = 40.0; }
		dir     = random(0, 1) ? 1.0 : -1.0;
		for (int k = 0; k < ARM_MAX; k++) armDir[k] = (shape == SH_CROSS && (k & 1)) ? -dir : dir;
		base    = angle + frandom(-30.0, 30.0);
		longArm = (shape != SH_PULSE && random(1, 3) == 1) ? random(0, arms - 1) : -1;
		sprChunk = GetSpriteIndex(soul ? 'RVB9' : 'RVF9');
		if (RS_ScoreHandler.DebugOn()) Console.Printf("RS_Score: Revival Fire shape %d (0 spiral, 1 star, 2 vortex, 3 crossfire, 4 pulse), %d arms, %s", shape, arms, soul ? "soul fire" : "fire");

		for (int k = 0; k < arms; k++)
		{
			for (int j = 0; j < PER_ARM; j++)
			{
				int i = k * PER_ARM + j;
				tongF[i] = Actor.Spawn("RS_ScoreReviveFlame", pos, NO_REPLACE);
				if (!tongF[i]) continue;
				tongF[i].bInvisible = true;
				// the first wave leaves the feet arm by arm; PULSE: every arm at once, a ring of fire a wave
				if (shape == SH_PULSE) Launch(i, 1 + j * 8);
				else Launch(i, 1 + j * 8 + k + random(0, 2));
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
			bool outer = c >= 4;
			cStart[c] = COL_START + (outer ? 10 : 0) + (c & 3) * 2 + random(0, 1);
			cLife[c]  = random(32, 38);
			cFrame[c] = random(0, 15);
			cPeak[c]  = outer ? frandom(1.3, 1.6) : frandom(1.0, 1.25);
			cAng[c]   = base + (c & 3) * 90.0 + (outer ? 45.0 : 0.0) + frandom(-20.0, 20.0);
		}
		// the chunks: 9 with the start, 6 with the second wave, 9 with the finale
		for (int q = 0; q < CHUNK_N; q++)
		{
			chunk[q] = Actor.Spawn("RS_ScoreReviveChunk", pos, NO_REPLACE);
			if (!chunk[q]) continue;
			chunk[q].bInvisible = true;
			chunk[q].sprite = sprChunk;
			kStart[q] = (q < 9 ? 1 : (q < 15 ? SWEEP + 1 : COL_START + 4)) + random(0, 4);
		}
		ring = Actor.Spawn("RS_ScoreReviveRing", pos, NO_REPLACE);
		if (ring)
		{
			ring.bInvisible = true;
			ring.sprite = GetSpriteIndex(soul ? 'RVB7' : 'RVF7');
		}

		// one light for the whole fire, steady (no flicker)
		lightCol = soul ? 0x60A0FF : 0xFF7A30;
		RSSC_FakeLights.Attach(self, 'RSScoreRevive', 0, lightCol, 200, 0, 8, (0, 0, 8));   // point light, LF_ATTENUATE
	}

	// chunk q thrown from the feet: up and out, any way round
	private void Throw(int q, bool finale)
	{
		let f = chunk[q];
		if (!f) return;
		double a = frandom(0.0, 360.0), sp = finale ? frandom(3.0, 6.5) : frandom(2.0, 5.0);
		kFrom[q]  = (pos.x + cos(a) * 10.0, pos.y + sin(a) * 10.0, pos.z - 28.0);
		kVel[q]   = (cos(a) * sp, sin(a) * sp, finale ? frandom(9.0, 14.0) : frandom(6.0, 11.0));
		kLife[q]  = random(24, 36);
		kShape[q] = random(0, 2);
		double sc = frandom(1.2, 2.4);
		f.Scale   = (sc, sc);
		f.bXFlip  = random(0, 1);
		kOut[q]   = true;
	}

	// a tongue born at the feet at tic t0, with a new build, size and timing
	private void Launch(int i, int t0)
	{
		let f = tongF[i];
		if (!f) return;
		int v = random(0, 9) == 0 ? 5 : random(0, 4);      // one in ten the tall build
		f.sprite  = sprTongue[v];
		f.bXFlip  = random(0, 1);
		tStart[i] = t0;
		tLife[i]  = shape == SH_PULSE ? 32 : (shape == SH_STAR ? random(20, 28) : random(26, 34));
		tFrame[i] = random(0, 15);
		tSpeed[i] = random(0, 3) == 0 ? 1 : 2;            // tics a frame: now and then a quicker, angrier tongue
		tPeak[i]  = frandom(0.75, 1.15) * (v == 2 ? 1.25 : (v == 5 ? 0.7 : 1.0));
		tWide[i]  = frandom(0.85, 1.15);
		tTwist[i] = frandom(-10.0, 10.0);
	}

	override void OnDestroy()
	{
		for (int i = 0; i < TONGUE_N; i++) if (tongF[i]) tongF[i].Destroy();
		for (int c = 0; c < COLUMN_N; c++) if (colF[c]) colF[c].Destroy();
		for (int q = 0; q < CHUNK_N; q++) if (chunk[q]) chunk[q].Destroy();
		if (ring) ring.Destroy();
		for (int k = 0; k < ARM_MAX; k++) if (scorch[k] && scorch[k].bInvisible) scorch[k].Destroy();   // laid ones fade on their own
		Super.OnDestroy();
	}

	override void Tick()
	{
		if (IsFrozen()) return;
		step++;

		// the fire stays round the player
		if (burnsAt) SetOrigin(burnsAt.pos + (0, 0, 32), true);
		double floor = burnsAt ? burnsAt.floorz : pos.z - 32;

		if (!fire || step > FIRE_END)
		{
			if (step > 8) Destroy();   // the original held its explosion 8 tics past the last flame launch
			return;
		}

		// BRUTAL DOOM 22'S FLAMETHROWER FIRE in three beats (firebloom.zs, owner 2026-12-15 15:41): the blast, the second wave,
		// the finale. Thrown from the feet; they do not follow the player
		if (step == 1 || step == SWEEP + 1 || step == COL_START)
		{
			Vector3 feet = burnsAt ? burnsAt.pos : pos - (0, 0, 32);
			RS_ScoreFireBloom.Beat(feet, step == 1 ? 0 : (step == COL_START ? 2 : 1), soul, base, arms, dir);
		}

		// the arms
		for (int k = 0; k < arms; k++)
		{
			double len = reach + (k == longArm ? 32.0 : 0.0);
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
					if (j == 0 && !laid[k]) LayScorch(k, armAng + armDir[k] * turn + tTwist[i], len);
					if (step >= ARM_TICS) { f.bInvisible = true; continue; }
					Launch(i, step);
					age = 0;
				}
				double u = double(age) / tLife[i];
				double g = u < 0.4 ? 0.35 + 0.65 * u / 0.4 : 1.0 - 0.6 * (u - 0.4) / 0.6;   // grows, then shrinks
				f.Scale = (tPeak[i] * g * tWide[i], tPeak[i] * g);
				f.Alpha = u < 0.7 ? 1.0 : max(0.0, (1.0 - u) / 0.3);                      // and fades by the end
				f.frame = (tFrame[i] + age / tSpeed[i]) % 16;
				Place(f, armAng + armDir[k] * turn * u + tTwist[i], ARM_R0 + (len - ARM_R0) * u, 0, age == 0);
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
			Place(f, cAng[c] + (c >= 4 ? -dir : dir) * 90.0 * u, c >= 4 ? COL_R2 : COL_R, 20.0 * u, age == 0);
		}

		// the chunks: thrown, falling, cooling (frame = shape * 4 + heat), gone at the floor or at their time
		for (int q = 0; q < CHUNK_N; q++)
		{
			let f = chunk[q];
			if (!f) continue;
			int age = step - kStart[q];
			if (age < 0) continue;
			if (age == 0) Throw(q, kStart[q] >= COL_START);
			if (!kOut[q]) continue;
			Vector3 at = kFrom[q] + (kVel[q].x * age, kVel[q].y * age, kVel[q].z * age - 0.5 * CHUNK_G * age * age);
			if (age >= kLife[q] || (age > 3 && at.z <= GetZAt(at.x, at.y, 0, GZF_ABSOLUTEPOS))) { kOut[q] = false; f.bInvisible = true; continue; }
			double u = double(age) / kLife[q];
			f.frame = kShape[q] * 4 + min(3, int(u * 4.0));
			f.Alpha = u < 0.75 ? 1.0 : max(0.0, (1.0 - u) / 0.25);
			f.SetOrigin(at, age != 0);
			if (age == 0) f.ClearInterpolation();
			f.bInvisible = false;
		}

		// the ember ring, sweeping out with each wave
		if (ring)
		{
			if (step <= ARM_TICS)
			{
				double u = double((step - 1) % SWEEP) / SWEEP;
				double r = ARM_R0 + (reach - ARM_R0) * u;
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
			int rad = int(200 * (1.0 - double(step - (FIRE_END - 24)) / 25.0));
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
		RVF9 ABCDEFGHIJKL 0 Bright;
		RVB9 ABCDEFGHIJKL 0 Bright;
		Stop;
	}

	override void Tick() {}   // no movement, no states: the controller does everything (a pooled sprite costs nothing to think)
}

// A chunk: a square ember of big pixels, thrown and cooled by the controller (frames A-L: 3 shapes x 4 heats).
class RS_ScoreReviveChunk : RS_ScoreReviveFlame
{
	Default { Scale 1.5; }

	States
	{
	Spawn:
		RVF9 A -1 Bright;
		Stop;
	}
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
