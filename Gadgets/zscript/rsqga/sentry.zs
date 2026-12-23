// RSQ Gadgets -- THE SENTRY GUN (Captain Toenail's, after Modern Warfare 2's) AND ITS HEADS. It stands there as its case; the lid falls open, the folded
// tripod comes up out of it with the gun lying along the case, the legs go out, the gun turns to the front. Then it looks for a monster every 8 tics and
// follows it smoothly. 250 health; the kills are yours; Use on it takes it back with the health and the head it has.
//
// THE HEADS (owner 2026-12-23 00:50: "go on the sentry expansion"), out of Mor'ladim's three pods. Same case, tripod, yoke, tracking and health:
//   0 gun      spins up, a shot every 4 tics        1 missile  three homing missiles, then 3.5 s
//   2 flame    a short cone swept side to side; what it touches burns on      3 shock  jumps from the first to two more near it and stops them short
//
// Three actors: this one (the case and the tripod, one model of 17 frames), the yoke that turns, the head that nods (tools/gadgets.py).
// WHO DID IT: every hit is DamageMobj with the owner as the source, so the score, the obituary and every mod that asks get the player. A friend in the
// line of fire: the gun does not shoot. The player's own shots go through it (hand.zs THE GATE).
class RSQGA_SentryOut : RSQGA_Out
{
	const PIVOT = 36.67;		// the head turns about this height
	const OPEN0 = 10;			// tics as a closed case; then two tics a frame
	const READY = 46;			// the feet are down and the gun is to the front
	const HEALTHY = 1000;		// Kept(): the health and this many times the head
	// how far the tripod stands below (or above) its place in each of the 17 frames, printed by gadgets.py into: the head rides on it
	static const double RISE[] = { -47.5, -47.5, -47.5, -47.5, -47.5, -43.63, -33.96, -21.4, -8.83, 0.84, 4.71, 4.63, 4.24, 3.32, 1.95, 0.61, 0 };
	static const double REACH[] = { 1500, 1800, 250, 420 };		// by head

	RSQGA_SentryYoke yoke;
	RSQGA_SentryHead head;
	Actor foe;
	int kind;					// the head on it
	bool loaner;				// it came with a head, on a tripod of its own: taken back it is that head again
	int serial;					// which sentry a hand touched (hand.zs)
	double aimYaw, aimPitch, spin, turned;
	int fireAt, flashTill, volley;
	transient SpriteID sprGun, sprPod, sprFlame, sprShock;	// the four heads' pictures, looked up once (the engine searches its whole list of names at each ask)
	transient bool sprGot;

	Default
	{
		Health 250;
		Radius 18;
		Height 46;
		+SHOOTABLE
		+SOLID
		+NOTARGETSWITCH
		// thrown (2026-12-23), it flies and bounces as the mine does; put down by hand it is never a missile (out.zs Set)
		+MISSILE +DROPOFF +BOUNCEONACTORS +ALLOWBOUNCEONACTORS +CANBOUNCEWATER;
		BounceType "Doom"; BounceFactor 0.3; WallBounceFactor 0.3; BounceSound "rsqga/clank";
	}

	override class<RSQGA_Tool> Tool() { if (loaner) return RSQGA_Head.Of(kind); return "RSQGA_SentryGun"; }
	override int Kept() { return health + (loaner ? 0 : kind * HEALTHY); }
	override bool MayTake() { return health > 0 && age >= READY; }
	override void Begin(int had)
	{
		if (had <= 0) return;
		if (had >= HEALTHY) kind = clamp(had / HEALTHY, 0, 3);
		if (had % HEALTHY > 0) health = min(had % HEALTHY, Default.health);
	}
	bool Standing() { return health > 0 && age >= READY; }

	// THROWN: a shut case, small, that nothing can shoot or bump into until it has come to rest
	override void Flung() { A_SetSize(9, 12); bSolid = false; bShootable = false; SetStateLabel("Fly"); }
	override void Landed()
	{
		if (wasFlung)
		{
			wasFlung = false;
			if (!Grow()) return;
			bSolid = true; bShootable = true;
			angle = flungYaw;
			SetStateLabel("Spawn");			// the lid opens now, not in the air
		}
		aimYaw = angle; aimPitch = 0;
		RSQGA_Handler.Watch(self);
		A_StartSound("rsqga/clank", CHAN_BODY);
		yoke = RSQGA_SentryYoke(Spawn("RSQGA_SentryYoke", pos, NO_REPLACE));
		head = RSQGA_SentryHead(Spawn("RSQGA_SentryHead", pos, NO_REPLACE));
		Parts();
	}

	// another head on the same tripod: the old one's number comes back
	int Swap(int k)
	{
		int was = kind;
		kind = k; foe = null; spin = 0; volley = 0; fireAt = level.maptime + 20; flashTill = 0;
		A_StartSound("rsqga/arm", CHAN_BODY); A_StartSound("rsqga/clank", CHAN_AUTO, CHANF_OVERLAP, 0.8);
		return was;
	}

	// the yoke and the head on the tripod, wherever it is on its way up; the gun lies along its case until it is out of it
	void Parts()
	{
		double f = clamp((age - OPEN0) / 2.0, 0.0, 16.0);
		int i = int(f), j = min(i + 1, 16);
		double z = PIVOT + RISE[i] + (RISE[j] - RISE[i]) * (f - i);
		double t = clamp((age - (OPEN0 + 20)) / 14.0, 0.0, 1.0);
		double side = 90 * (1 - t * t * (3 - 2 * t));
		Vector3 at = pos + (0, 0, z);
		// standing, they are only turned: moved again only when the sentry itself has moved (a lift)
		if (yoke) { if (yoke.pos != at) yoke.SetOrigin(at, true); yoke.angle = aimYaw + side; }
		if (!head) return;
		if (head.pos != at) head.SetOrigin(at, true);
		head.angle = aimYaw + side; head.pitch = aimPitch;
		bool hot = level.maptime < flashTill;
		if (!sprGot) { sprGot = true; sprGun = GetSpriteIndex('QGAG'); sprPod = GetSpriteIndex('QGAK'); sprFlame = GetSpriteIndex('QGAL'); sprShock = GetSpriteIndex('QGAN'); }
		if (kind == 0) { head.sprite = sprGun; head.frame = (hot ? 4 : foe ? 8 : 0) + (int(turned) & 3); }
		else if (kind == 1) { head.sprite = sprPod; head.frame = (foe ? 1 : 0) + (volley == 0 && level.maptime < fireAt - 12 ? 2 : 0); }
		else { if (kind == 2) head.sprite = sprFlame; else head.sprite = sprShock; head.frame = hot ? 2 : foe ? 1 : 0; }
	}

	override void Work()
	{
		if (health <= 0) return;
		if (age == OPEN0) A_StartSound("rsqga/arm", CHAN_BODY);
		if (age == OPEN0 + 20) A_StartSound("rsqga/ready", CHAN_BODY);
		if (age >= READY) Think();
		Parts();
		if (health < 90 && (level.maptime & 7) == 0)
			A_SpawnParticle(0x303030, 0, 34, 7, 0, frandom[RSQGA_Fx](-5, 5), frandom[RSQGA_Fx](-5, 5), PIVOT + 8, 0, 0, 1.1, 0, 0, 0, 0.7, -1, 0.25);
	}

	void Think()
	{
		if (((level.maptime + serial) & 7) == 0)
		{
			if (foe && (!Hostile(foe) || !Sees(foe, REACH[kind] * 1.1))) foe = null;
			if (!foe)
			{
				foe = Nearest(REACH[kind]);
				if (foe) A_StartSound("rsqga/ping", CHAN_VOICE, 0, 1.0, ATTN_NORM, 1.4);
			}
		}
		if (!foe || foe.health <= 0)
		{
			foe = null; volley = 0;
			spin = max(0, spin - 0.03); turned += spin * 1.5;
			// nobody: it sweeps slowly over the front
			aimYaw += clamp(DeltaAngle(aimYaw, angle + 40 * sin(level.maptime * 1.5)), -1.5, 1.5);
			aimPitch *= 0.94;
			if ((age & 127) == 0) A_StartSound("rsqga/ping", CHAN_VOICE, 0, 0.5);
			return;
		}
		Vector3 d = level.Vec3Diff(pos + (0, 0, PIVOT), foe.pos + (0, 0, foe.height * 0.55));
		double wantY = VectorAngle(d.x, d.y), wantP = clamp(-atan2(d.z, d.xy.Length()), -55.0, 45.0);
		if (kind == 2) wantY += 16 * sin(level.maptime * 14);			// the flame sweeps
		double dy = DeltaAngle(aimYaw, wantY), dp = wantP - aimPitch;
		aimYaw += clamp(dy * 0.35, -11.0, 11.0); aimPitch += clamp(dp * 0.35, -7.0, 7.0);
		bool on = abs(dy) < (kind == 0 ? 5 : 20) && abs(dp) < (kind == 0 ? 6 : 20);
		if (kind == 0) { spin = min(1, spin + 0.08); turned += spin * 1.5; on = on && spin >= 1; }		// 1.5 frames of four a tic: never standing still to the eye
		if (!on || level.maptime < fireAt) return;
		if (kind == 0) { fireAt = level.maptime + 4; Shoot(); }
		else if (kind == 1) Missile();
		else if (kind == 2) { fireAt = level.maptime + 2; Flame(); }
		else { fireAt = level.maptime + 40; Shock(); }
	}

	Vector3 Dir(double yaw, double pit) { return (cos(pit) * cos(yaw), cos(pit) * sin(yaw), -sin(pit)); }
	// what the line from the head meets; our own shields let it through
	bool Line(double yaw, double pit, double far, out FLineTraceData tr)
	{
		RSQGA_Handler.Open(false);
		bool hit = RSQGA_Geo.Trace(self, pos + (0, 0, PIVOT), yaw, pit, far, 0, tr);
		RSQGA_Handler.Open(true);
		return hit;
	}
	Actor Whose() { return target ? target : Actor(self); }
	// it was hit from here: two in three turn on the sentry instead of on you (owner 2026-12-23: "2 in 3 go for the sentry"; it was one in three)
	void Aggro(Actor v) { if (v && v.bIsMonster && v.health > 0 && !v.bNOTARGETSWITCH && random[RSQGA_Shot](0, 2) != 0) v.target = self; }

	// THE GUN HEAD'S SHOT, three ways (owner 2026-12-23: "it should be TrueBullet: On, Simple, True and our tooltip can explain. simple should be
	// your optimization of it"; rsqga_bullets, RSQGA_Handler.Bullets): 2 TRUE a real round that flies (RSQGA_BulletRound), 1 SIMPLE a streak that
	// takes a round's time to carry a hit decided here (RSQGA_Tracer.Lite), 0 OFF the hit at once, as it was. The line is looked along first in all
	// three: a friend or a thing of ours in it, and it does not fire.
	void Shoot()
	{
		double yaw = aimYaw + frandom[RSQGA_Shot](-1.4, 1.4), pit = aimPitch + frandom[RSQGA_Shot](-0.9, 0.9);
		Vector3 dr = Dir(yaw, pit), at = pos + (0, 0, PIVOT);
		FLineTraceData tr;
		bool hit = Line(yaw, pit, 2400, tr);
		Actor v = null;
		if (hit && tr.HitType == TRACE_HitActor) v = tr.HitActor;
		if (v && (Friend(v) || v is "RSQGA_Out")) return;
		flashTill = level.maptime + 2;
		A_StartSound("rsqga/fire", CHAN_WEAPON, CHANF_OVERLAP, 0.8);
		RSQGA_Casing.Toss(at, aimYaw);
		double far = hit ? tr.Distance : 2400.0;
		int dmg = 3 * random[RSQGA_Shot](1, 5);
		int way = RSQGA_Handler.Bullets();
		if (way >= 2) { RSQGA_BulletRound.Fire(self, Whose(), at + dr * min(24.0, max(0.0, far - 4)), yaw, pit, dmg); return; }
		Vector3 endAt = at + dr * far;
		if (hit) endAt = tr.HitLocation;
		if (way == 1) { RSQGA_Tracer.Lite(self, Whose(), at + dr * min(24.0, far), dr, max(0.0, far - 24), yaw, pit, dmg, v, endAt, hit, hit); return; }
		RSQGA_Tracer.Fly(at + dr * 24, dr, far - 24, yaw, pit);
		if (hit) RSQGA_Tracer.Strike(self, Whose(), v, endAt, dr, yaw, dmg, true);
	}

	void Missile()
	{
		if (volley <= 0) volley = 3;
		volley--;
		fireAt = level.maptime + (volley > 0 ? 7 : 122);
		flashTill = level.maptime + 3;
		double yaw = aimYaw + (volley - 1) * 9;
		Vector3 dr = Dir(yaw, aimPitch - 9);
		let m = Spawn("RSQGA_Rocket", pos + (0, 0, PIVOT) + dr * 22, ALLOW_REPLACE);
		if (!m) return;
		m.target = Whose(); m.tracer = foe; m.angle = yaw; m.pitch = aimPitch - 9; m.vel = dr * m.speed;
		A_StartSound("rsqga/rocket", CHAN_WEAPON, CHANF_OVERLAP, 0.8);
	}

	void Flame()
	{
		flashTill = level.maptime + 4;
		if (level.maptime % 24 < 2) A_StartSound("rsqga/flame", CHAN_WEAPON, CHANF_OVERLAP, 0.7);
		double yaw = aimYaw + frandom[RSQGA_Fx](-5, 5), pit = aimPitch + frandom[RSQGA_Fx](-3, 3);
		FLineTraceData tr;
		double far = Line(yaw, pit, REACH[2], tr) ? tr.Distance : REACH[2];
		RSQGA_Flame.Fly(pos + (0, 0, PIVOT), Dir(yaw, pit), far);
		if (level.maptime % 6 > 1) return;
		// everything in the cone, six times a second
		Array<Actor> hit;
		let it = BlockThingsIterator.Create(self, REACH[2]);
		while (it.Next())
		{
			let m = it.thing;
			if (!Hostile(m) || abs(DeltaAngle(aimYaw, AngleTo(m))) > 17 || !Sees(m, REACH[2])) continue;
			hit.Push(m);
		}
		for (int i = 0; i < hit.Size(); i++)
		{
			let m = hit[i];
			if (!m) continue;
			m.DamageMobj(self, Whose(), random[RSQGA_Shot](4, 8), 'Fire', DMG_THRUSTLESS, aimYaw);
			if (m && m.health > 0) { RSQGA_Burn.Light(m, Whose()); Aggro(m); }
		}
	}

	void Shock()
	{
		flashTill = level.maptime + 6;
		A_StartSound("rsqga/shock", CHAN_WEAPON, CHANF_OVERLAP);
		Vector3 from = pos + (0, 0, PIVOT) + Dir(aimYaw, aimPitch) * 16;
		Actor had0 = null, had1 = null;
		Actor m = foe;
		for (int i = 0; i < 3 && m; i++)
		{
			if (i == 0) had0 = m; else had1 = m;
			Vector3 to = m.pos + (0, 0, m.height * 0.6);
			Arc(from, to);
			from = to;
			// the next: the nearest within 190 of this one that it has not had
			Actor nx = null;
			double best = 190;
			if (i < 2)
			{
				let it = BlockThingsIterator.Create(m, 190);
				while (it.Next())
				{
					let q = it.thing;
					if (q == had0 || q == had1 || !Hostile(q)) continue;
					double dd = m.Distance3D(q);
					if (dd >= best || !m.CheckSight(q, SF_IGNOREVISIBILITY)) continue;
					best = dd; nx = q;
				}
			}
			m.DamageMobj(self, Whose(), 26 - i * 6, 'Electric', DMG_THRUSTLESS, aimYaw);
			if (m && m.health > 0 && !m.bBOSS)
			{
				// a short stun: its own pain, held most of a second
				State p = m.FindState("Pain");
				if (p) { m.SetState(p); if (m && m.tics >= 0) m.tics = max(m.tics, 24); }
			}
			if (m) Aggro(m);
			m = nx;
		}
	}
	// lightning between two points: sparks along a broken line
	void Arc(Vector3 a, Vector3 b)
	{
		Vector3 d = level.Vec3Diff(a, b), o = level.Vec3Diff(pos, a);
		int n = clamp(int(d.Length() / 9), 4, 34);
		Vector3 j = (0, 0, 0);
		for (int i = 0; i <= n; i++)
		{
			double k = 1 - abs(2.0 * i / n - 1);
			j = (j.x * 0.6 + frandom[RSQGA_Fx](-5, 5), j.y * 0.6 + frandom[RSQGA_Fx](-5, 5), j.z * 0.6 + frandom[RSQGA_Fx](-5, 5));
			Vector3 q = o + d * (double(i) / n) + j * min(1, k * 3);
			A_SpawnParticle((i & 1) ? 0xBFE8FF : 0x5AA0FF, SPF_FULLBRIGHT, 7, 5, 0, q.x, q.y, q.z, 0, 0, 0, 0, 0, 0, 1.0, -1, -0.5);
		}
	}

	override bool CanCollideWith(Actor other, bool passive)
	{
		// you walk through it; a friend's missile passes; a PLAYER's missile does not (friendly fire, 2026-12-23: it was "your shots too")
		if (other && (other.player || (other.bMissile && other.target && !other.target.player && Friend(other.target)))) return false;
		return Super.CanCollideWith(other, passive);
	}
	override int DamageMobj(Actor inflictor, Actor source, int damage, Name mod, int flags, double angle)
	{
		if (source == self) return 0;
		if (!RSQGA_Handler.OwnShot(inflictor, source) && Friend(source)) return 0;		// a player's own shot hurts it (hand.zs FRIENDLY FIRE)
		int done = Super.DamageMobj(inflictor, source, damage, mod, flags, angle);
		if (done > 0 && health > 0) A_StartSound("rsqga/clank", CHAN_AUTO, CHANF_OVERLAP, 0.4, ATTN_NORM, 1.5);
		return done;
	}
	override void Die(Actor source, Actor inflictor, int dmgflags, Name MeansOfDeath)
	{
		Super.Die(source, inflictor, dmgflags, MeansOfDeath);
		bSolid = false;				// the wreck is in nobody's way (it blocked monsters for the ten seconds it lay there)
		foe = null;
		A_StartSound("rsqga/die", CHAN_VOICE);
		RSQGA_Boom.Go(self, pos + (0, 0, PIVOT), target, 0, 0);
		if (yoke) yoke.Destroy();
		if (head) head.Blow();
	}
	override void OnDestroy()
	{
		if (yoke) yoke.Destroy();
		if (head && !head.blown) head.Destroy();
		Super.OnDestroy();
	}

	States
	{
	Spawn:		// A the case; B-E the lid; F-K the tripod comes up; L-Q its legs
		QGAS A 10;
		QGAS BCDEFGHIJKLMNOP 2;
		QGAS Q -1;
		Stop;
	Fly:		// thrown: the shut case, until it lands
		QGAS A -1;
		Stop;
	Death:
		QGAS Q 350;
	Fade:
		QGAS Q 1 A_FadeOut(0.05);
		Loop;
	}
}

class RSQGA_SentryYoke : Actor
{
	Default { +NOINTERACTION +NOBLOCKMAP +DONTSPLASH +INTERPOLATEANGLES }
	States { Spawn: QGAY A -1; Stop; }
}

// QGAG the gun: A-D its eye green, E-H firing, I-L somebody in its eye; four turns of the barrels each. QGAK the missile pod: A, B the same, C, D empty.
// QGAL the flame, QGAN the shock: A, B, and C at work
class RSQGA_SentryHead : Actor
{
	bool blown;
	int blownAge;
	Default { +NOINTERACTION +NOBLOCKMAP +DONTSPLASH +INTERPOLATEANGLES }
	States { Spawn: QGAG A -1; Stop; Frames: QGAG ABCDEFGHIJKL 0; QGAK ABCD 0; QGAL ABC 0; QGAN ABC 0; Stop; }

	// blown off its stand: over and over to the floor, and gone after ten seconds
	void Blow()
	{
		blown = true; frame = 0;
		vel = (frandom[RSQGA_Fx](-3, 3), frandom[RSQGA_Fx](-3, 3), 9);
	}
	override void Tick()
	{
		Super.Tick();
		if (bDestroyed || !blown || IsFrozen()) return;
		blownAge++;
		if (pos.z > floorz + 6 || vel.z > 0) { vel.z -= 0.8; roll += 21; pitch += 13; }
		else if (vel.z < -3) { vel = (vel.x * 0.5, vel.y * 0.5, -vel.z * 0.35); A_StartSound("rsqga/clank", CHAN_BODY, 0, 0.7); }
		else if (vel.Length() > 0) { vel = (0, 0, 0); SetOrigin((pos.x, pos.y, floorz + 6), true); }
		if (blownAge > 350) A_FadeOut(0.05);
	}
}

// THE STREAK OF LIGHT, and the two cheap ways of a shot (rsqga_bullets 0 and 1; the real round, 2, is RSQGA_BulletRound below and wears one of these).
//   Fly     OFF: a streak thrown down the line of a hit that has already been made (as it always was).
//   Lite    SIMPLE (owner 2026-12-23: "simple should be your optimization of it"): the shooter has looked along the line already, so what the shot
//           will meet and where is known. The streak flies there at a round's speed, moved by the engine with no script a tic (it touches nothing),
//           and the hit is made when it arrives: if what it was going to hit is still there. A monster that has stepped out of the way is missed; one
//           that steps INTO the way is not hit (True does both rightly). The cost is the instant shot's, and one small thing more in the air.
//   Strike  what either does where it ends: blood or a puff, the hit with the owner as its source, and the turn of what was hit.
class RSQGA_Tracer : Actor
{
	const LITE_UNITS = 90.0;		// a tic, as the real round flies
	Actor by, victim;
	Vector3 dr, endAt;
	int dmg;
	bool puffs, aimed;		// aimed: there was something in the line when it was fired
	Default { RenderStyle "Add"; +NOINTERACTION +NOBLOCKMAP +BRIGHT +DONTSPLASH }
	States
	{
	Spawn:
		QGAT A 9;
		Stop;
	Fly:		// Lite: as many tics as the way is long (set by Lite), then it is there
		QGAT A 1;
		QGAT A 0 { Arrive(); }
		Stop;
	}
	static void Fly(Vector3 at, Vector3 dr, double far, double yaw, double pit)
	{
		if (far < 90) return;
		let t = Actor.Spawn("RSQGA_Tracer", at, NO_REPLACE);
		if (!t) return;
		int n = clamp(int(far / 190), 1, 8);
		t.angle = yaw; t.pitch = pit; t.vel = dr * (far / n); t.tics = n;
	}
	static void Strike(Actor by, Actor owner, Actor v, Vector3 at, Vector3 dr, double yaw, int dmg, bool puff)
	{
		if (v && !v.bNOBLOOD && !v.bINVULNERABLE && !v.bDORMANT) v.SpawnBlood(at, yaw + 180, dmg);
		else if (puff) { let p = Actor.Spawn("BulletPuff", at - dr * 3, ALLOW_REPLACE); if (p) p.target = owner; }
		if (!v) return;
		v.DamageMobj(by, owner, dmg, 'Bullet', 0, yaw);
		let s = RSQGA_SentryOut(by);
		if (s) { s.Aggro(v); return; }
		let c = RSQGA_Companion(by);
		if (c) c.Drawn(v);
	}
	static void Lite(Actor by, Actor owner, Vector3 at, Vector3 dr, double far, double yaw, double pit, int dmg, Actor v, Vector3 endAt, bool hit, bool puff)
	{
		let t = RSQGA_Tracer(Actor.Spawn("RSQGA_Tracer", at, NO_REPLACE));
		if (!t) { if (hit) Strike(by, owner, v, endAt, dr, yaw, dmg, puff); return; }
		int n = max(1, int(ceil(far / LITE_UNITS)));
		t.angle = yaw; t.pitch = pit; t.vel = dr * (far / n);
		t.by = by; t.target = owner; t.victim = v; t.dr = dr; t.endAt = endAt; t.puffs = puff;
		t.aimed = v != null;
		t.dmg = 0;
		if (hit) t.dmg = dmg;
		t.SetStateLabel("Fly");
		t.tics = n;
	}
	void Arrive()
	{
		if (dmg <= 0) return;
		Actor v = victim;
		if (aimed)
		{
			if (!v || v.health <= 0) return;		// what it was going to hit is dead or gone
			Vector3 d = level.Vec3Diff(v.pos, endAt);
			if (d.xy.Length() > v.radius + 24 || d.z < -24 || d.z > v.height + 24) return;		// it is not there any more: a miss
		}
		Strike(by, target, v, endAt, dr, angle, dmg, puffs);
	}
}

// THE ROUND the gun head and the marine fire (owner 2026-12-23: "they fire truebullets right? or the enemy 3d bullet?"; "My TrueBullets from BD22 VR
// Reloaded and my weaponsets"; "Um, did you read RSQ Ballistics or no"). Their shots were a line worked out in script and a streak drawn after: no
// bullet, and nothing RSQ Ballistics could hear of. Now each shot is a REAL PROJECTILE, as RSQ Ballistics' own flying round for monsters is
// (Ballistics/zscript/rsqbl/rounds.zs: FastProjectile, 90 a tic), with the PLAYER as its owner:
//   RSQ Ballistics follows every damaging projectile whose owner is a player (flight.zs Track): where this one lands it leaves its hole and its dust,
//     with nothing asked of Ballistics and nothing changed in it. Without Ballistics it flies and hits all the same.
//   the engine does the hit: the damage, the blood, and the player as the source, so the kill is his (score, gold, bestiary).
//   "bullet" in its NAME makes RSQ SlowMo treat it as one (rounds.zs says why).
// A weapon set's True Bullets cannot be borrowed: its handler makes a round only out of a PLAYER's own hitscan, aims it through his controller, and
// his recoil and his muzzle flash answer the same event (weaponsets/WoS_Reloaded/zscript/rsq/playerrounds.zs:228-290).
// It flies through friends and through our own things (the gun does not fire with one in its line anyway), and after REACH tics it is gone.
// THE COST: the engine moves a fast projectile in steps no longer than its radius, so some 16 steps a tic for each round in the air.
class RSQGA_BulletRound : FastProjectile
{
	const REACH = 27;			// tics: 2430 units, as far as the instant shot reached (2400)
	int flatDmg;
	Actor from;					// the sentry or the marine that fired it
	Actor look;					// its streak
	Default
	{
		Radius 6;
		Height 6;
		Speed 90;
		DamageFunction (flatDmg);
		DamageType "Bullet";
		Projectile;
		+BLOODSPLATTER;
		+NOEXTREMEDEATH;
		+DONTSPLASH;
		Obituary "%o was shot down by %k's sentry.";
	}
	States
	{
	Spawn:
		TNT1 A 1;
		Loop;
	Death:		// a wall, a floor
		TNT1 A 1 { Ended(true); }
		Stop;
	Crash:		// something that does not bleed
		TNT1 A 1 { Ended(true); }
		Stop;
	XDeath:		// something that does
		TNT1 A 1 { Ended(false); }
		Stop;
	}

	static void Fire(Actor by, Actor owner, Vector3 at, double yaw, double pit, int dmg)
	{
		let r = RSQGA_BulletRound(Actor.Spawn("RSQGA_BulletRound", at, NO_REPLACE));
		if (!r) return;
		r.from = by; r.target = owner; r.flatDmg = dmg;
		r.angle = yaw; r.pitch = pit;
		double cp = cos(pit);
		r.vel = (cp * cos(yaw), cp * sin(yaw), -sin(pit)) * r.Speed;
		r.look = Actor.Spawn("RSQGA_Tracer", at, NO_REPLACE);
		if (r.look) { r.look.angle = yaw; r.look.pitch = pit; r.look.tics = -1; }
	}
	override bool CanCollideWith(Actor other, bool passive)
	{
		if (other && (other.player || other.bFRIENDLY || other is "RSQGA_Out")) return false;
		return Super.CanCollideWith(other, passive);
	}
	override void Tick()
	{
		Super.Tick();
		if (bDestroyed) return;
		if (look) look.SetOrigin(pos, true);
		if (bMissile && GetAge() > REACH) { if (look) look.Destroy(); Destroy(); }
	}
	// it has met something: the streak goes, a wall gets its puff, and what it hit may turn on whoever fired it (the engine has just made the
	// player its target, as the source of the hit)
	void Ended(bool puff)
	{
		if (look) look.Destroy();
		if (puff) { let p = Spawn("BulletPuff", pos, ALLOW_REPLACE); if (p) p.target = target; }
		let v = BlockingMobj;
		if (!v || !from) return;
		let s = RSQGA_SentryOut(from);
		if (s) { s.Aggro(v); return; }
		let c = RSQGA_Companion(from);
		if (c) c.Drawn(v);
	}
	override void OnDestroy() { if (look) look.Destroy(); Super.OnDestroy(); }
}

// A SHELL (owner 2026-12-23: "they stay, but set a max so they keep spawning out the first one spawned in as more come and make sure they rerst or
// sleep or whatever so they don't add up"). It tumbles out, lands, and LIES THERE: at rest it is moved to a thinker list the engine never runs
// (below 32: src/playsim/dthinker.cpp:147), so a lying shell costs nothing a tic and is still drawn. No more than MOST lie in a map, the sentries' and
// the marine's together: one more, and the oldest goes (RSQGA_Handler.shells). It was a model that ran its own script for 38 tics and vanished.
class RSQGA_Casing : Actor
{
	const MOST = 24;			// (the number is Claude's: his to change)
	const STAT_REST = 21;		// the series' lists that never run: 22 RSQ Grapple's links, 23 to 30 others; 21 is this one
	bool rests;
	Default { +NOINTERACTION +NOBLOCKMAP +DONTSPLASH }
	States { Spawn: QGAC A -1; Stop; }
	static void Toss(Vector3 at, double yaw)
	{
		let c = RSQGA_Casing(Actor.Spawn("RSQGA_Casing", at + (sin(yaw) * 7, cos(yaw) * -7, 2), NO_REPLACE));
		if (!c) return;
		c.angle = yaw; double s = frandom[RSQGA_Fx](2.0, 3.2);
		c.vel = (sin(yaw) * s, -cos(yaw) * s, frandom[RSQGA_Fx](2.0, 3.5));
		let h = RSQGA_Handler.Get();
		if (!h) return;
		h.shells.Push(c);
		while (h.shells.Size() > MOST)
		{
			let old = h.shells[0];
			h.shells.Delete(0);
			if (old) old.Destroy();
		}
	}
	override void Tick()
	{
		Super.Tick();
		if (bDestroyed || rests || IsFrozen()) return;
		if (pos.z + vel.z > floorz + 0.5) { vel.z -= 0.8; pitch += 31; roll += 17; return; }
		// down: flat on the floor, still (no gliding to it: nothing would ever end the glide once it sleeps), and asleep
		vel = (0, 0, 0); pitch = 0; roll = 0;
		SetOrigin((pos.x, pos.y, floorz + 0.5), false);
		rests = true;
		ChangeStatNum(STAT_REST);
	}
}

// THE MISSILE: it turns onto its monster by 9 degrees a tic, the series' own homing (RSQGA_Throw.Turn). Friends and the emitter's wall let it by.
class RSQGA_Rocket : Actor
{
	Default { Projectile; Radius 5; Height 6; Speed 17; Damage 0; +BRIGHT +NOEXTREMEDEATH; Obituary "%o was found by %k's missile pod."; }
	States
	{
	Spawn:
		QGAR A 1;
		Loop;
	Death:
		TNT1 A 0 { RSQGA_Boom.Go(self, pos, target, 62, 120, 0.8); }
		TNT1 A 1;
		Stop;
	}
	override bool CanCollideWith(Actor other, bool passive)
	{
		if (other && (other.player || other.bFRIENDLY || other is "RSQGA_Out")) return false;
		return Super.CanCollideWith(other, passive);
	}
	override void Tick()
	{
		Super.Tick();
		if (bDestroyed || IsFrozen() || !bMissile) return;
		if (GetAge() > 175) { bMissile = false; vel = (0, 0, 0); SetStateLabel("Death"); return; }
		if (GetAge() > 4 && tracer && tracer.health > 0)
		{
			Vector3 d = level.Vec3Diff(pos, tracer.pos + (0, 0, tracer.height * 0.5));
			double l = d.Length(), s = vel.Length();
			if (l > 1 && s > 0.1) { vel = RSQGA_Throw.Turn(vel / s, d / l, l, 24) * speed; angle = VectorAngle(vel.x, vel.y); pitch = -atan2(vel.z, vel.xy.Length()); }
		}
		A_SpawnParticle(0xFFB040, SPF_FULLBRIGHT, 7, 5, 0, 0, 0, 3);
		A_SpawnParticle(0x606060, 0, 20, 5, 0, 0, 0, 3, 0, 0, 0.4, 0, 0, 0, 0.5, -1, 0.2);
	}
}

// one puff of the flame, out to where the wall is
class RSQGA_Flame : Actor
{
	Default { RenderStyle "Add"; Alpha 0.8; Scale 0.35; +NOINTERACTION +NOBLOCKMAP +BRIGHT +DONTSPLASH +FORCEXYBILLBOARD }
	States { Spawn: QGAU ABCDE 3 { A_SetScale(scale.x + 0.22); A_FadeOut(0.1); } Stop; }
	static void Fly(Vector3 at, Vector3 dr, double far)
	{
		let f = Actor.Spawn("RSQGA_Flame", at + dr * min(24, far), NO_REPLACE);
		if (f) f.vel = dr * max(0, min(14, (far - 24) / 15));
	}
}

// STILL BURNING: one fire a monster, riding on it for three seconds; the kill is the sentry's owner's
class RSQGA_Burn : Actor
{
	int left;
	Default { RenderStyle "Add"; Alpha 0.8; Scale 1.2; +NOINTERACTION +NOBLOCKMAP +BRIGHT +DONTSPLASH +FORCEXYBILLBOARD }
	States { Spawn: QGAU ABCD 3; Loop; }
	static void Light(Actor who, Actor by)
	{
		let h = RSQGA_Handler.Get();
		if (!h || !who) return;
		for (int i = h.burns.Size() - 1; i >= 0; i--)
		{
			let b = h.burns[i];
			if (!b || b.bDestroyed) { h.burns.Delete(i); continue; }
			if (b.master == who) { b.left = 105; return; }
		}
		let b = RSQGA_Burn(Actor.Spawn("RSQGA_Burn", who.pos, NO_REPLACE));
		if (!b) return;
		b.master = who; b.target = by; b.left = 105; h.burns.Push(b);
	}
	override void Tick()
	{
		Super.Tick();
		if (bDestroyed || IsFrozen()) return;
		if (!master || master.health <= 0 || --left <= 0) { Destroy(); return; }
		SetOrigin(master.pos + (0, 0, master.height * 0.35), true);
		if (left % 15 == 0) master.DamageMobj(self, target, 4, 'Fire', DMG_THRUSTLESS | DMG_NO_PAIN);
	}
}
