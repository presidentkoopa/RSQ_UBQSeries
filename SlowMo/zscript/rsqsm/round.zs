// DODGEABLE BULLETS (on by default; rsqsm_rounds).
//
// In slow motion an enemy's hitscan does not land instantly: it becomes a visible
// round leaving the same muzzle along the same line (the spread already rolled in),
// carrying the same damage, damage type and puff. It flies at rsqsm_round_speed
// at the set depth and speeds up as the world comes back. Step out of its way and
// it misses; the ShieldSaw and the saber stop it like any projectile; when it hits
// it hurts exactly as the shot would have, credited to the shooter (so monsters
// still fight each other over it).
//
// The engine lets a script take a hitscan before it is traced: WorldHitscanPreFired
// returning true cancels it (checked in qzd17.3 p_map.cpp, P_LineAttack).
// Melee (LAF_ISMELEEATTACK, or a reach of 128 or less) is never converted, and
// neither are players' shots: yours leave a fading trail instead (rsqsm_trails).
//
// Near misses whiz and crack (RS_Ballistics' recordings), and buzz your hands.

class RSQSM_Shots : EventHandler
{
	override bool WorldHitscanPreFired(WorldEvent e)
	{
		let clock = RSQSM_Clock.Get();
		if (!clock || clock.StoodDown() || !clock.Active()) return false;
		Actor t = e.Thing;
		if (!t || t.player) return false;
		if (RSQSM_Clock.Cv("rsqsm_rounds", 1) == 0) return false;
		if ((e.AttackLineFlags & LAF_ISMELEEATTACK) || e.AttackDistance <= 128) return false;
		// A test trace (no damage, or no interaction: A_CustomBulletAttack aiming its
		// tracer, for one) is not a bullet. Absolute positions are left to the engine.
		if (e.Damage <= 0 || (e.AttackLineFlags & (LAF_NOINTERACT | LAF_ABSPOSITION | LAF_ABSOFFSET))) return false;
		// Only a shooter inside the slowed range: far away the world runs at full speed.
		double f = clock.FactorFor(t, t.Speed);
		if (f >= 0.9999) return false;

		double a = e.AttackAngle, p = e.AttackPitch;     // p: Doom's sign, positive down
		Vector3 dir = (cos(p) * cos(a), cos(p) * sin(a), -sin(p));
		// Where the engine would have traced from: P_LineAttack's shootz.
		Vector3 from = t.pos;
		if (e.AttackLineFlags & LAF_OVERRIDEZ) from.z = t.pos.z + e.AttackZ;
		else from.z = t.pos.z + t.height * 0.5 - t.Floorclip + 8 + e.AttackZ;
		from.xy += (cos(a), sin(a)) * e.AttackOffsetForward + (cos(a - 90), sin(a - 90)) * e.AttackOffsetSide;

		let r = RSQSM_Round(Actor.Spawn("RSQSM_Round", from));
		if (!r) return false;
		r.target = t;
		r.angle = a;
		r.pitch = p;
		r.dmg = e.Damage;
		r.puff = e.AttackPuffType;
		r.maxDist = e.AttackDistance;
		// What the puff would have brought to the hit, as P_LineAttack applies it.
		Name dt = e.DamageType;
		if (r.puff)
		{
			let pd = GetDefaultByType(r.puff);
			if (pd.DamageType != 'None') dt = pd.DamageType;
			r.bTHRUGHOST = pd.bTHRUGHOST;
			r.bSPECTRAL = pd.bSPECTRAL;
			r.bFOILINVUL = pd.bFOILINVUL;
			r.bPAINLESS = pd.bPAINLESS;
			r.bFORCEPAIN = pd.bFORCEPAIN;
		}
		r.DamageType = dt;
		// Already slowed when it leaves the muzzle: the clock is told the factor it was
		// made at (the spawn event comes later, just before its first tic).
		r.baseSpeed = clock.RoundBase();
		r.preFactor = f;
		r.Speed = r.baseSpeed * f;
		r.vel = dir * r.Speed;
		r.CheckMissileSpawn(t.radius);
		return true;
	}

	// Your own shots: a fading trail from the muzzle to where it landed.
	override void WorldHitscanFired(WorldEvent e)
	{
		let clock = RSQSM_Clock.Get();
		if (!clock || clock.StoodDown() || !clock.Active()) return;
		if (!e.Thing || !e.Thing.player) return;
		if (RSQSM_Clock.Cv("rsqsm_trails", 1) == 0) return;	// the Shot Trails row decides, Matrix or not (owner 11-04)
		if (e.AttackLineFlags & LAF_ISMELEEATTACK) return;
		Vector3 a = e.AttackPos, b = e.DamagePosition;
		Vector3 d = level.Vec3Diff(a, b);
		double len = d.Length();
		if (len < 32) return;
		int n = clamp(int(len / 16), 2, 64);
		// Drawn with RS_Ballistics' soot puffs (textures/rsqsm RSMVP1-8), never blank particles: a particle
		// with no texture draws as a flat square. Two layers: a warm glow running down the line that dies
		// fast, and grey vapour that hangs, swells and drifts up. Each puff picks a random shape and turn.
		if (!TexMan.CheckForTexture("RSMVP1", TexMan.Type_Any).IsValid()) return;
		FSpawnParticleParams hot;
		hot.color1 = 0xFFE0A0;
		hot.style = STYLE_Add;
		hot.flags = SPF_FULLBRIGHT | SPF_ROLL;
		hot.lifetime = 14;
		hot.size = 7;
		hot.sizestep = -0.3;
		hot.startalpha = 0.6;
		hot.fadestep = -1;
		FSpawnParticleParams vap;
		vap.color1 = 0xD8D4CC;
		vap.style = STYLE_Translucent;
		vap.flags = SPF_ROLL;
		vap.lifetime = 40;
		vap.size = 6;
		vap.sizestep = 0.35;
		vap.startalpha = 0.45;
		vap.fadestep = -1;
		vap.vel = (0, 0, 0.08);
		for (int i = 1; i < n; i++)
		{
			Vector3 at = a + d * (i / double(n));
			hot.pos = at;
			hot.texture = TexMan.CheckForTexture(String.Format("RSMVP%d", random[RSQSMtr](1, 8)), TexMan.Type_Any);
			hot.startroll = random[RSQSMtr](0, 3) * 90;
			level.SpawnParticle(hot);
			vap.pos = at;
			vap.texture = TexMan.CheckForTexture(String.Format("RSMVP%d", random[RSQSMtr](1, 8)), TexMan.Type_Any);
			vap.startroll = frandom[RSQSMtr](0, 360);
			vap.rollvel = frandom[RSQSMtr](-2, 2);
			level.SpawnParticle(vap);
		}
	}
}

class RSQSM_Round : Actor
{
	int dmg;
	double baseSpeed, preFactor;
	class<Actor> puff;
	double maxDist, flown;
	Actor hit;
	double nearD[MAXPLAYERS];
	bool passed[MAXPLAYERS];

	Default
	{
		Projectile;
		Radius 2;
		Height 2;
		Speed 56;
		Damage 0;
		RenderStyle "Add";
		+NOTELEPORT
		+DONTSPLASH
		-ACTIVATEPCROSS
		-ACTIVATEIMPACT
	}

	override void BeginPlay()
	{
		Super.BeginPlay();
		for (int i = 0; i < MAXPLAYERS; i++) nearD[i] = 1e9;
	}

	// It hurts exactly as the hitscan would have, and like a hitscan (not like a
	// projectile) it hurts the shooter's own kind: a zombieman's round that finds
	// another zombieman wounds him, and he turns on the shooter. So the hit is dealt
	// here and the engine's projectile rules (same species, no infighting) are
	// skipped: 0 = explode now, 1 = pass through.
	override int SpecialMissileHit(Actor victim)
	{
		if (victim == target) return 1;
		// A hitscan passes everything that is not shootable (columns, lamps, trees).
		if (!victim.bSHOOTABLE) return 1;
		if ((victim.bSPECTRAL && !bSPECTRAL) || (victim.bGHOST && bTHRUGHOST)) return 1;
		// A player leaning out of its path (rsqsm_lean, body.zs): the gate says it passes him.
		if (victim.player)
		{
			let body = RSQSM_Body.Get();
			if (body && body.LeanDodges(self, victim)) return 1;
		}
		hit = victim;
		int done = victim.DamageMobj(self, target, dmg, DamageType, DMG_USEANGLE, angle);
		if (done > 0 && !victim.bNOBLOOD && !victim.bINVULNERABLE && !victim.bDORMANT)
		{
			victim.SpawnBlood(pos, angle + 180, done);
			victim.TraceBleed(done, self);
		}
		return 0;
	}

	override void Tick()
	{
		Vector3 was = pos;
		Super.Tick();
		if (bDestroyed) return;
		if (InStateSequence(CurState, FindState("Death"))) return;
		flown += level.Vec3Diff(was, pos).Length();
		if (flown > maxDist) { Destroy(); return; }
		NearMisses();
		TailFrame();
	}

	// THE SLOW-MOTION TAIL (owner 2026-12-16): a long exposure. The round's own speed against its full speed says how slow
	// the world is; the tail shows about what it would cover at full speed in that time, never longer than it has flown
	// (no tail poking out of the muzzle). The six lengths are baked meshes (tools/bullet/gen_bullet.py, MODELDEF frames
	// RSQR A-F): one frame pick a tic, still one model, no particles and no wake (clock.zs Wake skips the round).
	static const int TAILS[] = { 14, 27, 48, 68, 95, 136 };
	private void TailFrame()
	{
		double s = baseSpeed > 0 ? vel.Length() / baseSpeed : 1.0;
		double want = min(20.0 / max(s, 0.1), flown + 4.0);
		int k = 0;
		while (k < 5 && TAILS[k + 1] <= want) k++;
		frame = k;
	}

	// The closest approach to each player's head: a whiz past, a crack close by.
	private void NearMisses()
	{
		if (target && target.player) return;
		for (int i = 0; i < MAXPLAYERS; i++)
		{
			if (!playeringame[i] || passed[i]) continue;
			let mo = players[i].mo;
			if (!mo || mo == target) continue;
			Vector3 head = (mo.pos.xy, players[i].viewz);
			Vector3 d = level.Vec3Diff(pos, head);
			double dist = (d.x, d.y, d.z * 1.2).Length();
			if (dist < nearD[i]) { nearD[i] = dist; continue; }
			if (nearD[i] > 64) continue;
			// It has passed this player's head.
			passed[i] = true;
			let dv = RSQSM_CvKeep.Find("developer"); if (dv && dv.GetInt() >= 1) Console.Printf("RSQ_SlowMo: round passed player %d at %.0f units", i, nearD[i]);
			int pick = (int(flown) + i) % 4;
			if (nearD[i] < 22) A_StartSound(pick % 2 ? "rsqsm/crack2" : "rsqsm/crack1", CHAN_AUTO, 0, 1.0, ATTN_STATIC);
			else A_StartSound(String.Format("rsqsm/whiz%d", pick + 1), CHAN_AUTO, 0, 1.0, ATTN_STATIC);
			RSQSM_Buzz.Start(mo, 0, 0.30, 4);
			RSQSM_Buzz.Start(mo, 1, 0.30, 4);
			let clock = RSQSM_Clock.Get();
			if (clock) clock.AddAdrenaline(RSQSM_Clock.Cv("rsqsm_adr_near", 4));
		}
	}

	// Where it lands: on a wall, or on a thing that does not bleed, the shot's own
	// puff (Brutal Doom's sparks and all) and a chip in the wall. A bleeding thing
	// bled in SpecialMissileHit, as a hitscan's victim does.
	void Impact()
	{
		if (!hit || hit.bNOBLOOD || hit.bINVULNERABLE || hit.bDORMANT)
		{
			if (puff) SpawnPuff(puff, pos, angle + 180, angle - 90, 2, 0, hit);
			if (!hit) A_SprayDecal("BulletChip", 12);
		}
	}

	States
	{
	Spawn:
		RSQR A -1 Bright;
		Stop;
	Death:
		TNT1 A 1 Impact();
		Stop;
	}
}

// THE TAIL RIDER (owner 2026-12-16: the bullet's own tracer tail stretched in slow motion, "performance is always a concern").
// Brutal Doom fires its bullets as projectiles (ZombieManTracer and kin), drawn by BD22 VR Reloaded's True Bullets with this
// mod's bullet mesh, so they are not this mod's rounds and their model is not ours to change. While one is slowed, a rider
// sits on it carrying the same tail stretched (MODELDEF RSQSM_TailRider, frames A-E = 2x to 10x): one model, no particles,
// gone the moment its bullet is gone or back at full speed. clock.zs Wake attaches it, once per bullet.
class RSQSM_TailRider : Actor
{
	double fullSpeed;
	Vector3 from;
	static const int LENS[] = { 27, 48, 68, 95, 136 };

	Default
	{
		Radius 1;
		Height 1;
		RenderStyle "Add";
		+NOINTERACTION
		+NOBLOCKMAP
		+NOGRAVITY
		+NOTELEPORT
		+DONTSPLASH
		+INVISIBLE
	}

	static void Attach(Actor bullet, double full)
	{
		let r = RSQSM_TailRider(Actor.Spawn("RSQSM_TailRider", bullet.pos, NO_REPLACE));
		if (!r) return;
		r.master = bullet;
		r.fullSpeed = full > 0 ? full : bullet.vel.Length();
		r.from = bullet.pos;
	}

	override void Tick()
	{
		let b = master;
		if (!b || !b.bMISSILE || b.vel.Length() < 0.5) { Destroy(); return; }
		double s = fullSpeed > 0 ? b.vel.Length() / fullSpeed : 1.0;
		if (s > 0.9) { Destroy(); return; }
		// the tail: about what the bullet covers at full speed in that time, never longer than it has flown
		double want = min(20.0 / max(s, 0.1), level.Vec3Diff(from, b.pos).Length() + 14.0);
		bINVISIBLE = want < LENS[0];
		int k = 0;
		while (k < 4 && LENS[k + 1] <= want) k++;
		frame = k;
		SetOrigin(b.pos, true);
		angle = VectorAngle(b.vel.x, b.vel.y);
		pitch = -VectorAngle(b.vel.xy.Length(), b.vel.z);
	}

	States
	{
	Spawn:
		RSQT A -1 Bright;
		Stop;
	}
}
