// RSQ Gadgets -- THE SENTRY GUN (Captain Toenail's, after Modern Warfare 2's) AND ITS HEADS. It stands there as its case; the lid falls open, the folded
// tripod comes up out of it with the gun lying along the case, the legs go out, the gun turns to the front. Then it looks for a monster every 8 tics and
// follows it smoothly. 250 health; the kills are yours; Use on it takes it back with the health and the head it has.
//
// THE HEADS (owner 2026-12-23 00:50: "go on the sentry expansion"), out of Mor'ladim's three pods. Same case, tripod, yoke, tracking and health:
//   0 gun      spins up, a shot every 4 tics        1 missile  three homing missiles, then 3.5 s
//   2 flame    a short cone swept side to side; what it touches burns on      3 shock  jumps from the first to two more near it and stops them short
//
// 2026-12-24, THE REBUILD (one use, no more): A SENTRY IS ONE MAGAZINE (MAG, by head). Its last quarter it glitches, worse and worse (FX Lab's low ammo on
// our own mesh); empty, it stands dead a moment and burns away. A head put on it brings a magazine of its own. Taken back it keeps what it had left.
// SMACK IT (hand.zs Smacks), or alt fire with a sentry or a head in the hand: OVERDRIVE, fire in its veins, twice the rate until it is empty, and it
// cannot be taken back any more.
//
// Three actors: this one (the case and the tripod, one model of 17 frames), the yoke that turns, the head that nods (tools/gadgets.py).
// WHO DID IT: every hit is DamageMobj with the owner as the source, so the score, the obituary and every mod that asks get the player. A friend in the
// line of fire: the gun does not shoot. The player's own shots go through it (hand.zs THE GATE).
class RSQGA_SentryOut : RSQGA_Out
{
	const PIVOT = 36.67;		// the head turns about this height
	const OPEN0 = 10;			// tics as a closed case; then two tics a frame
	const READY = 46;			// the feet are down and the gun is to the front
	// what is kept of one taken back, in one number: 8 bits its health, 2 its head, 8 its rounds, the rest its kills (owner 2026-12-23: "The sentry shows
	// its kills"; it keeps the count when taken back)
	static int Pack(int hp, int k, int shots, int killed) { return clamp(hp, 0, 255) | (clamp(k, 0, 3) << 8) | (clamp(shots, 0, 255) << 10) | (clamp(killed, 0, 8191) << 18); }
	static int KeptHead(int had) { return (had >> 8) & 3; }
	static int KeptShots(int had) { return (had >> 10) & 255; }
	static int KeptKills(int had) { return (had >> 18) & 8191; }
	static const int MAG[] = { 150, 12, 200, 14 };		// rounds, by head: 17 s of the gun, 4 volleys, 11 s of flame, 14 arcs (the numbers are Claude's)
	int shots;					// ... left
	bool driven;				// OVERDRIVE
	int dryAge;					// tics it has stood empty
	String wears;				// the look on its head now
	// how far the tripod stands below (or above) its place in each of the 17 frames, printed by gadgets.py into: the head rides on it
	static const double RISE[] = { -47.5, -47.5, -47.5, -47.5, -47.5, -43.63, -33.96, -21.4, -8.83, 0.84, 4.71, 4.63, 4.24, 3.32, 1.95, 0.61, 0 };
	static const double REACH[] = { 1500, 1800, 250, 420 };		// by head

	RSQGA_SentryYoke yoke;
	RSQGA_SentryHead head;
	Actor foe;
	int kind;					// the head on it
	bool loaner;				// it came with a head, on a tripod of its own: taken back it is that head again
	int kills, killsShown;		// what it has killed; the number RSQ VisualRewards holds over it (Count)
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
	override int Kept() { return Pack(health, kind, shots, kills); }
	override bool MayTake() { return health > 0 && age >= READY && shots > 0 && !driven; }
	override Vector3 HoldAt() { return pos + (0, 0, PIVOT); }
	override String Skins() { return "CCSSSS"; }
	static String HeadSkins(int k) { return k == 0 ? "S-" : k == 1 ? "M-" : k == 2 ? "F-" : "K-"; }
	// a look on its head; on all of it when it burns
	void DressHead(String look)
	{
		if (!head || (look == wears)) return;
		wears = look;
		RSQGA_Looks.Wear(head, 0, HeadSkins(kind), look);
		if (kind == 0) RSQGA_Looks.Wear(head, 1, "S", look);
	}
	override void Dress(String look) { Super.Dress(look); if (yoke) RSQGA_Looks.Wear(yoke, 0, "S", look); DressHead(look); }
	void Overdrive()
	{
		if (driven || !Standing() || shots <= 0) return;
		driven = true; spin = 1;
		A_StartSound("rsqga/ready", CHAN_VOICE, 0, 1.0, ATTN_NORM, 1.5); A_StartSound("rsqga/clank", CHAN_AUTO, CHANF_OVERLAP);
		RSQGA_Looks.Embers(self, 14, 10, PIVOT + 12, false);
	}
	static void DriveAll(PlayerPawn by)
	{
		let h = RSQGA_Handler.Get();
		if (h) for (int i = 0; i < h.outs.Size(); i++) { let s = RSQGA_SentryOut(h.outs[i]); if (s && s.target == by) s.Overdrive(); }
	}
	// a shot gone; how long until the next
	int Wait(int t) { shots = max(shots - 1, 0); return level.maptime + (driven ? max(t / 2, 1) : t); }
	override void Begin(int had)
	{
		if (had <= 0) { shots = MAG[kind]; return; }
		kind = KeptHead(had); shots = KeptShots(had); kills = KeptKills(had);
		health = clamp(had & 255, 1, Default.health);
	}
	bool Standing() { return health > 0 && age >= READY && !spent; }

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

	// another head on the same tripod, with n rounds of its own
	void Swap(int k, int n)
	{
		DressHead("");
		kind = k; shots = n; dryAge = 0; driven = false; foe = null; spin = 0; volley = 0; fireAt = level.maptime + 20; flashTill = 0;
		A_StartSound("rsqga/arm", CHAN_BODY); A_StartSound("rsqga/clank", CHAN_AUTO, CHANF_OVERLAP, 0.8);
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
		else if (kind == 1) { head.sprite = sprPod; head.frame = (foe ? 1 : 0) + (volley == 0 && level.maptime < fireAt - 12 || shots <= 0 ? 2 : 0); }
		else { if (kind == 2) head.sprite = sprFlame; else head.sprite = sprShock; head.frame = hot ? 2 : foe ? 1 : 0; }
	}

	override void Work()
	{
		if (health <= 0) return;
		if (age == OPEN0) A_StartSound("rsqga/arm", CHAN_BODY);
		if (age == OPEN0 + 20) A_StartSound("rsqga/ready", CHAN_BODY);
		if (tracer) { Struck(tracer); tracer = null; }		// what its round hit, told back by RSQ Ballistics (RSQGA_Handler.TrueBullet)
		if (kills != killsShown) Count();
		if (age >= READY)
		{
			if (shots > 0) Think();
			else
			{
				// empty: its head drops, it clicks, and it burns away
				foe = null; spin = max(0, spin - 0.02); turned += spin * 1.5; aimPitch = min(aimPitch + 1.5, 35);
				if (dryAge++ == 0) A_StartSound("rsqga/die", CHAN_VOICE, 0, 0.6, ATTN_NORM, 0.8);
				if (dryAge < 40 && dryAge % 10 == 5) A_StartSound("rsqga/no", CHAN_WEAPON, 0, 0.4);
				if (dryAge > 70) { Parts(); BurnAway(); return; }
			}
			int full = MAG[kind];
			DressHead(driven ? "H0" : shots * 4 > full ? "" : shots * 8 > full ? "L1" : shots * 20 > full ? "L2" : "L3");
			if (driven && shots > 0 && (level.maptime & 3) == 0) RSQGA_Looks.Embers(head ? Actor(head) : Actor(self), 1, 8, 10, false);
		}
		Parts();
		if (health < 90 && (level.maptime & 7) == 0)
			A_SpawnParticle(0x303030, 0, 34, 7, 0, frandom[RSQGA_Fx](-5, 5), frandom[RSQGA_Fx](-5, 5), PIVOT + 8, 0, 0, 1.1, 0, 0, 0, 0.7, -1, 0.25);
	}

	void Think()
	{
		if (((level.maptime + id) & 7) == 0)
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
		if (kind == 0) Shoot();
		else if (kind == 1) Missile();
		else if (kind == 2) { fireAt = Wait(2); Flame(); }
		else { fireAt = Wait(40); Shock(); }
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
	// something of this sentry's has just struck v: a kill is counted, or it may turn on the sentry
	void Struck(Actor v) { if (!v) return; if (v.health <= 0) { if (v.bIsMonster) kills++; } else Aggro(v); }
	// THE NUMBER OVER IT: its kills, held there by RSQ VisualRewards (its "word.hold", asked by name; without that mod nothing is shown)
	void Count()
	{
		let it = RSQGA_Lookup.Find("RSQVR_Service");
		Service sv = null;
		Service s;
		while (s = it.Next()) if (s.GetClassName() == 'RSQVR_Service') { sv = s; break; }
		if (sv)
		{
			if (killsShown > 0) sv.GetInt("word.clear", String.Format("%d", killsShown), 0, 0, self);
			if (kills > 0) sv.GetInt("word.hold", String.Format("%d", kills), 0xFFD040, 0.6, self);
		}
		killsShown = kills;
	}
	// it was hit from here: two in three turn on the sentry instead of on you (owner 2026-12-23: "2 in 3 go for the sentry"; it was one in three)
	void Aggro(Actor v) { if (v && v.bIsMonster && v.health > 0 && !v.bNOTARGETSWITCH && random[RSQGA_Shot](0, 2) != 0) v.target = self; }

	// THE GUN HEAD'S SHOT. TRUE BULLETS HAVE ONE HOME, RSQ BALLISTICS (owner 2026-12-23: "we have one home for TrueBullet and it lives in ballistics,
	// it covers every shot fired by the player or their turret or companion or gadet or whaterver."): the shot is ASKED of it (RSQGA_Handler.TrueBullet),
	// and with its True Bullets on it flies as a round whose hit, hole and dust are that mod's doing and whose kill is the owner's. Told no (RSQ
	// Ballistics not loaded, or its True Bullets Off), the hit is made here at once, as it was. The line is looked along first either way: a friend or a
	// thing of ours in it, and it does not fire.
	void Shoot()
	{
		double yaw = aimYaw + frandom[RSQGA_Shot](-1.4, 1.4), pit = aimPitch + frandom[RSQGA_Shot](-0.9, 0.9);
		Vector3 dr = Dir(yaw, pit), at = pos + (0, 0, PIVOT);
		FLineTraceData tr;
		bool hit = Line(yaw, pit, 2400, tr);
		Actor v = null;
		if (hit && tr.HitType == TRACE_HitActor) v = tr.HitActor;
		if (v && (Friend(v) || v is "RSQGA_Out")) { fireAt = level.maptime + 4; return; }		// (a round not fired is not spent)
		fireAt = Wait(4);
		flashTill = level.maptime + 2;
		A_StartSound("rsqga/fire", CHAN_WEAPON, CHANF_OVERLAP, 0.8);
		RSQGA_Casing.Toss(at, aimYaw);
		double far = hit ? tr.Distance : 2400.0;
		int dmg = 3 * random[RSQGA_Shot](1, 5);
		if (RSQGA_Handler.TrueBullet(self, Whose(), at + dr * min(24.0, max(0.0, far - 4)), yaw, pit, dmg)) return;
		RSQGA_Tracer.Fly(at + dr * 24, dr, far - 24, yaw, pit);
		if (hit) RSQGA_Tracer.Strike(self, Whose(), v, tr.HitLocation, dr, yaw, dmg, true);
	}

	void Missile()
	{
		if (volley <= 0) volley = 3;
		volley--;
		fireAt = Wait(volley > 0 ? 7 : 122);
		flashTill = level.maptime + 3;
		double yaw = aimYaw + (volley - 1) * 9;
		Vector3 dr = Dir(yaw, aimPitch - 9);
		let m = Spawn("RSQGA_Rocket", pos + (0, 0, PIVOT) + dr * 22, ALLOW_REPLACE);
		if (!m) return;
		m.target = Whose(); m.master = self; m.tracer = foe; m.angle = yaw; m.pitch = aimPitch - 9; m.vel = dr * m.speed;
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
		if (level.maptime % 6 > (driven ? 0 : 1) && !(driven && level.maptime % 6 == 3)) return;
		// everything in the cone, six times a second, twelve in overdrive. FLAME SETS THINGS OFF BIGGER (owner 2026-12-23): a mine of ours or a barrel in it goes up
		// with half as much again (COOK; the number is Claude's)
		Array<Actor> hit, toCook;
		let it = BlockThingsIterator.Create(self, REACH[2]);
		while (it.Next())
		{
			let m = it.thing;
			if (!m || abs(DeltaAngle(aimYaw, AngleTo(m))) > 17) continue;
			if (m is "RSQGA_MineOut" || (m is "ExplosiveBarrel" && m.health > 0)) { if (Sees(m, REACH[2])) toCook.Push(m); continue; }
			if (!Hostile(m) || !Sees(m, REACH[2])) continue;
			hit.Push(m);
		}
		for (int i = 0; i < toCook.Size(); i++)
		{
			let c = toCook[i];
			if (!c) continue;
			let mine = RSQGA_MineOut(c);
			if (mine) { mine.Cook(self); continue; }
			// a barrel: its own blast, by its own death, and one of ours on top of it
			Vector3 at = c.pos + (0, 0, c.height * 0.5);
			c.DamageMobj(self, Whose(), c.health + 10, 'Fire', DMG_THRUSTLESS, aimYaw);
			RSQGA_Boom.Go(self, at, Whose(), 64, 96, 1.0, self);
		}
		for (int i = 0; i < hit.Size(); i++)
		{
			let m = hit[i];
			if (!m) continue;
			m.DamageMobj(self, Whose(), random[RSQGA_Shot](4, 8), 'Fire', DMG_THRUSTLESS, aimYaw);
			if (m && m.health > 0) RSQGA_Burn.Light(m, Whose(), self);
			Struck(m);
		}
	}

	// SHOCK. It jumps from the first to two more near it and stops them short. And (owner 2026-12-23):
	//   SHOCK RUNS ACROSS WATER   one of them standing in water or slime: every monster standing in liquid within POOL_REACH of it takes the last jump's
	//                             hit too (Wet: the floor's own terrain says it is a liquid)
	//   MITES CARRY THE SHOCK     a swarm's mites near any of the arcs are charged for a while (RSQGA_Handler.Charge; swarm.zs)
	const POOL_REACH = 320.0;			// (Claude's number)
	const POOL_MOST = 12;
	static bool Wet(Actor m)
	{
		if (!m || m.pos.z > m.floorz + 1) return false;
		let td = m.GetFloorTerrain();
		return td && td.IsLiquid;
	}
	// stopped short: its own pain, held most of a second
	static void Stun(Actor m)
	{
		if (!m || m.health <= 0 || m.bBOSS) return;
		State p = m.FindState("Pain");
		if (p) { m.SetState(p); if (m && m.tics >= 0) m.tics = max(m.tics, 24); }
	}
	void Shock()
	{
		flashTill = level.maptime + 6;
		A_StartSound("rsqga/shock", CHAN_WEAPON, CHANF_OVERLAP);
		Vector3 from = pos + (0, 0, PIVOT) + Dir(aimYaw, aimPitch) * 16;
		Array<Actor> had;
		Actor m = foe;
		Actor inWater = null;
		for (int i = 0; i < 3 && m; i++)
		{
			had.Push(m);
			Vector3 to = m.pos + (0, 0, m.height * 0.6);
			Arc(from, to);
			RSQGA_Handler.Charge(from, to);
			from = to;
			if (!inWater && Wet(m)) inWater = m;
			// the next: the nearest within 190 of this one that it has not had
			Actor nx = null;
			double best = 190;
			if (i < 2)
			{
				let it = BlockThingsIterator.Create(m, 190);
				while (it.Next())
				{
					let q = it.thing;
					if (!Hostile(q)) continue;
					int k = had.Find(q);
					if (k < had.Size()) continue;
					double dd = m.Distance3D(q);
					if (dd >= best || !m.CheckSight(q, SF_IGNOREVISIBILITY)) continue;
					best = dd; nx = q;
				}
			}
			m.DamageMobj(self, Whose(), 26 - i * 6, 'Electric', DMG_THRUSTLESS, aimYaw);
			Stun(m);
			Struck(m);
			m = nx;
		}
		if (!inWater) return;
		// the pool: asked first, hurt after
		Array<Actor> pool;
		let it = BlockThingsIterator.Create(inWater, POOL_REACH);
		while (it.Next() && pool.Size() < POOL_MOST)
		{
			let q = it.thing;
			if (!Hostile(q) || !Wet(q) || inWater.Distance2D(q) > POOL_REACH) continue;
			int k = had.Find(q);
			if (k < had.Size()) continue;
			pool.Push(q);
		}
		Vector3 wp = inWater.pos + (0, 0, 6);
		for (int i = 0; i < pool.Size(); i++)
		{
			let q = pool[i];
			if (!q) continue;
			Arc(wp, q.pos + (0, 0, 6));
			q.DamageMobj(self, Whose(), 14, 'Electric', DMG_THRUSTLESS, aimYaw);
			Stun(q);
			Struck(q);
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
		DressHead("");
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
		QGAS Q 70;
		QGAS Q -1 { BurnAway(); }
		Stop;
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

// THE STREAK OF LIGHT down the line of a hit made at once (the shot when RSQ Ballistics' True Bullets does not take it), and what that hit does.
class RSQGA_Tracer : Actor
{
	Default { RenderStyle "Add"; +NOINTERACTION +NOBLOCKMAP +BRIGHT +DONTSPLASH }
	States { Spawn: QGAT A 9; Stop; }
	static void Fly(Vector3 at, Vector3 dr, double far, double yaw, double pit)
	{
		if (far < 90) return;
		let t = Actor.Spawn("RSQGA_Tracer", at, NO_REPLACE);
		if (!t) return;
		int n = clamp(int(far / 190), 1, 8);
		t.angle = yaw; t.pitch = pit; t.vel = dr * (far / n); t.tics = n;
	}
	// where it ends: blood or a puff, the hit with the owner as its source, and the turn of what was hit
	static void Strike(Actor by, Actor owner, Actor v, Vector3 at, Vector3 dr, double yaw, int dmg, bool puff)
	{
		if (v && !v.bNOBLOOD && !v.bINVULNERABLE && !v.bDORMANT) v.SpawnBlood(at, yaw + 180, dmg);
		else if (puff) { let p = Actor.Spawn("BulletPuff", at - dr * 3, ALLOW_REPLACE); if (p) p.target = owner; }
		if (!v) return;
		v.DamageMobj(by, owner, dmg, 'Bullet', 0, yaw);
		let s = RSQGA_SentryOut(by);
		if (s) { s.Struck(v); return; }
		let c = RSQGA_Companion(by);
		if (c) c.Drawn(v);
	}
}

// the card a shot is asked of RSQ Ballistics with (RSQGA_Handler.TrueBullet): it stands where the shot starts, turned the way it goes
class RSQGA_ShotCard : Actor
{
	Default { +NOINTERACTION +NOBLOCKMAP +NOSECTOR +DONTSPLASH }
	States { Spawn: TNT1 A 1; Stop; }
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
		TNT1 A 0 { RSQGA_Boom.Go(self, pos, target, 62, 120, 0.8, RSQGA_SentryOut(master)); }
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
	RSQGA_SentryOut lit;		// the sentry whose flame it is: a monster that burns to death is its kill
	Default { RenderStyle "Add"; Alpha 0.8; Scale 1.2; +NOINTERACTION +NOBLOCKMAP +BRIGHT +DONTSPLASH +FORCEXYBILLBOARD }
	States { Spawn: QGAU ABCD 3; Loop; }
	static void Light(Actor who, Actor by, RSQGA_SentryOut from = null)
	{
		let h = RSQGA_Handler.Get();
		if (!h || !who) return;
		for (int i = h.burns.Size() - 1; i >= 0; i--)
		{
			let b = h.burns[i];
			if (!b || b.bDestroyed) { h.burns.Delete(i); continue; }
			if (b.master == who) { b.left = 105; if (from) b.lit = from; return; }
		}
		let b = RSQGA_Burn(Actor.Spawn("RSQGA_Burn", who.pos, NO_REPLACE));
		if (!b) return;
		b.master = who; b.target = by; b.lit = from; b.left = 105; h.burns.Push(b);
	}
	override void Tick()
	{
		Super.Tick();
		if (bDestroyed || IsFrozen()) return;
		if (!master || master.health <= 0 || --left <= 0) { Destroy(); return; }
		SetOrigin(master.pos + (0, 0, master.height * 0.35), true);
		if (left % 15 == 0)
		{
			master.DamageMobj(self, target, 4, 'Fire', DMG_THRUSTLESS | DMG_NO_PAIN);
			if (lit && master && master.health <= 0 && master.bIsMonster) lit.kills++;
		}
	}
}
