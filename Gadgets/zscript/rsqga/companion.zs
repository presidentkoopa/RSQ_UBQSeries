// RSQ Gadgets -- THE BEACON AND ITS MARINE (owner 2026-12-23 00:50: "beacon is an okay idea (look at bd22testv6 for ideas on companion and behavior, do not
// lift anything, i am confident we can make our own, better, with our avatars)"). The original beacon brought five marines who wandered off. This one brings
// ONE, and he stays with you: RSQ Avatar's own body, with a mind made here.
//
//   CALL HIM        the beacon's trigger. Again while he lives: he comes to where you are. When he dies the beacon is red until enough monsters are dead or
//                   you leave the map.
//   A FIST UP       in front of you, over your eyes, grip shut: he holds that place.        AN ARM OUT, grip shut, held still on a monster or a place: he goes.
//   HIS SHOULDER    a hand on it: he takes a stimpack or medikit of yours, or the one in your hand, and comes along again.      Use on him does the same,
//                   and with nothing to give turns HOLD and FOLLOW over.
//
// HIS BODY is four models (tools/companion_bake.py): the legs, which are the actor himself, and the torso, head and arms he carries along (Pose). The legs go
// the way he walks, the arms the way he aims, the head where he looks. His limbs are frames, for he has no hands to follow.
// HIS MIND: one heavy think every 4 tics (Think: where to, at whom), one plain step every tic (Step).
// WHO DID IT, as with the sentry: the owner is the source of every hit, so score, gold and the bestiary see your kill (rsqga_comp_credit).
// YOUR SHOTS hit him and hurt him (friendly fire, owner 2026-12-23; they went through him); you walk through him (CanCollideWith).

// ---- THE BEACON ---------------------------------------------------------------------------------------------------------------------------------------
class RSQGA_Beacon : RSQGA_Tool
{
	RSQGA_Companion him;
	bool alive;				// he is with you, on this map or on his way into it
	int charge;				// monsters dead since he was
	bool flat;				// he died: no call until it has charged
	int hp;					// his health, carried over the maps (0: all of it)
	int maps;				// how many he has been through with you: he learns
	int comeAt;				// the tic he comes in after a map change

	Default
	{
		-WEAPON.CHEATNOTWEAPON;
		Weapon.AmmoUse 0; Weapon.AmmoGive 0;
		Inventory.Icon "QGAICBEA";
		Inventory.PickupMessage "BEACON";
		Tag "Beacon - calls a marine who stays with you";
	}
	override int GhostNo() { return -1; }
	override bool Acts() { return true; }
	override int HeldFrame() { return flat ? 6 : alive ? 4 : 5; }		// its lamp red: it charges. Dark: he is out. Green: it is ready

	static int Need() { let c = RSQGA_CvKeep.Find("rsqga_comp_kills"); return c ? max(c.GetInt(), 1) : 15; }
	void Charged() { flat = false; charge = 0; if (owner) owner.A_StartSound("rsqga/comp/yes", CHAN_AUTO, CHANF_OVERLAP, 0.6); }

	override void Act(PlayerPawn pmo)
	{
		if (!pmo || pmo.health <= 0) return;
		if (flat) { pmo.A_StartSound("rsqga/no", CHAN_AUTO, CHANF_OVERLAP, 0.7); return; }
		if (him && !him.bDestroyed && him.health > 0) { him.Come(pmo, true); return; }
		hp = 0;
		Bring(pmo);
	}

	void Bring(PlayerPawn pmo)
	{
		int n = pmo.PlayerNumber(), w = 0;
		let c = RSQGA_CvKeep.Find("rsqga_comp_body");
		if (c) w = c.GetInt();
		if (w <= 0)
		{
			let v = CVar.GetCVar("rsqav_body", players[n]);			// RSQ Avatar's Marine: he is the other one
			w = (v && v.GetInt() == 1) ? 1 : 2;
		}
		class<Actor> k = w == 1 ? "RSQGA_Companion" : "RSQGA_CompanionDG";
		let a = RSQGA_Companion(Actor.Spawn(k, pmo.pos, NO_REPLACE));
		if (!a) return;
		him = a; alive = true; flat = false;
		a.Join(pmo, self);
	}

	override void Travelled()
	{
		Super.Travelled();
		him = null;
		if (alive) maps++;
		flat = false; charge = 0;
		comeAt = 0;
	}
	override void DetachFromOwner() { if (him && !him.bDestroyed && him.health > 0) him.Leave(); alive = false; Super.DetachFromOwner(); }
	// into somebody's pockets: the handler is told at once (it looks for itself only once a second)
	override void AttachToOwner(Actor other)
	{
		Super.AttachToOwner(other);
		let h = RSQGA_CompanionHandler(RSQGA_CvKeep.Handler("RSQGA_CompanionHandler"));
		if (h && other && other.player) h.Told(other.PlayerNumber(), self);
	}

	States { Spawn: QGAI L -1; Stop; }
}

// ---- HIM ----------------------------------------------------------------------------------------------------------------------------------------------
class RSQGA_Companion : Actor
{
	static Vector2 Flat2(Vector3 v) { return v.xy; }
	enum EMode { M_FOLLOW, M_HOLD, M_SENT }
	enum EAnim { A_STAND, A_WALK, A_BACK, A_RUN, A_DASH, A_KNEEL, A_AIR }

	// the body's measures, map units, height as drawn (companion_bake.py prints them): 0 the Slayer, 1 Doomguy
	const BLADE = 20.0;				// his chest stands this far to the right of his aim
	const HIPS = 33.9;
	const DROP_STAND = 1.1;			// how far his hips are down in each way of standing
	const DROP_WALK = 1.6;
	const DROP_RUN = 3.0;
	const DROP_KNEEL = 14.2;
	const MUZZLE_X = 25.6;			// from between his shoulders: his gun hand and a rifle's barrel on from it
	const MUZZLE_Y = -3.4;

	const NEAR_IN = 66.0;			// 2 to 5 m: inside it he stands as he is
	const NEAR_OUT = 168.0;
	const SIGHT = 950.0;
	const MAG_FULL = 24;
	const HURT = 0.35;				// under this share of his health he looks for cover

	Actor boss;						// whose he is, and his beacon
	RSQGA_Beacon beacon;
	int pn, seed, body, levels, full;
	int mode;
	RSQGA_CompanionPart torso, skull;
	RSQGA_CompanionArms arms;
	RSQGA_CompanionTick tick_;

	// where to
	bool going;						// he has somewhere to be
	Vector2 dest; double pace;
	Vector3 post;					// where he holds, or was sent
	int sentTill, dodgeTill, coverTill, coverNext, still;
	Vector3 coverAt;
	int side;						// which side of you is his: 1 left, -1 right
	Array<double> tx, ty, tz;		// your trail, a point every 40 units
	int lost, stuck, blocked; Vector3 stuckAt; Vector3 bossWas;
	Vector2 stride;					// how he moves now, a tic
	int strollAt;

	// at whom
	Actor foe, sentFoe;
	bool sees;
	double aimA, aimP, headA, headP, wantA, wantP, lookA;
	int upTill, shotAt, burst, mag, reloadTill, foeTic, hurtTic, shownTic, regen;
	double jolt, drop, sway;
	int anim, pic, arrive;
	bool jumped;

	Default
	{
		Health 140;
		Radius 14;
		Height 54;
		Mass 1000;
		MaxStepHeight 24;
		Speed 11;
		PainChance 0;
		BloodColor "80 00 00";
		+SHOOTABLE
		+SOLID
		+FRIENDLY
		+SLIDESONWALLS
		+DROPOFF
		+CANPASS
		+CANUSEWALLS
		+ACTIVATEMCROSS
		+DONTTHRUST
		+DONTGIB
		+NOICEDEATH
		+NOTAUTOAIMED
		+DONTMORPH
		+INTERPOLATEANGLES
	}

	// ---- comings and goings
	void Join(PlayerPawn p, RSQGA_Beacon b)
	{
		boss = p; beacon = b; pn = p.PlayerNumber(); seed = random[RSQGA_Comp](0, 3); body = self is "RSQGA_CompanionDG" ? 1 : 0;
		target = null;
		levels = min(b.maps, 12);
		full = 140 + 12 * levels;						// he levels with you a little, and no further than twelve maps
		health = b.hp > 0 ? clamp(b.hp, full / 4, full) : full;
		mag = MAG_FULL; side = 1; mode = M_FOLLOW; drop = DROP_STAND;
		Credit();
		torso = RSQGA_CompanionPart(Spawn(body ? "RSQGA_CompanionTorsoDG" : "RSQGA_CompanionTorso", p.pos, NO_REPLACE));
		skull = RSQGA_CompanionPart(Spawn(body ? "RSQGA_CompanionHeadDG" : "RSQGA_CompanionHead", p.pos, NO_REPLACE));
		arms = RSQGA_CompanionArms(Spawn(body ? "RSQGA_CompanionArmsDG" : "RSQGA_CompanionArms", p.pos, NO_REPLACE));
		RSQGA_Handler.Watch(self);
		Come(p, false);
	}
	// the usual way to say whose he is
	void Credit()
	{
		let c = RSQGA_CvKeep.Find("rsqga_comp_credit");
		bool yours = !c || c.GetBool();
		FriendPlayer = yours ? pn + 1 : 0;
		master = yours ? boss : null;
	}
	Actor By() { return (FriendPlayer > 0 && boss) ? boss : Actor(self); }

	// CALLED: in front of you to one side, facing the way you face
	void Come(PlayerPawn p, bool was)
	{
		static const int WAYS[] = { 40, -40, 75, -75, 110, -110, 180 };
		bool done = false;
		if (was) RSQGA_CompanionBeam.Go(pos, self);
		for (int i = 0; i < 7 && !done; i++) done = Land(p, p.angle + WAYS[i], 84);
		if (!done) done = Land(p, p.angle + 180, 40);
		if (!done) { SetOrigin(p.pos, false); jumped = true; }		// (you pass through one another)
		Arrived(p);
		A_StartSound("rsqga/comp/here", CHAN_VOICE);
	}
	void Arrived(Actor p)
	{
		mode = M_FOLLOW; sentFoe = null; foe = null; going = false; vel = (0, 0, 0); stride = (0, 0);
		lost = stuck = blocked = 0; stuckAt = pos; bossWas = p.pos;
		tx.Clear(); ty.Clear(); tz.Clear();
		angle = aimA = headA = wantA = lookA = p.angle; aimP = headP = wantP = 0;
		arrive = 16;
		RSQGA_CompanionBeam.Go(pos, self);
		Pose();
	}
	// LEFT BEHIND: he comes in behind you, where you are not looking
	void Rejoin(Actor p)
	{
		static const int WAYS[] = { 180, 150, -150, 120, -120 };
		bool done = false;
		for (int i = 0; i < 5 && !done; i++) done = Land(p, p.angle + WAYS[i], 90);
		for (int i = 0; i < 3 && !done; i++) done = Land(p, p.angle + WAYS[i], 45);
		if (!done) { lost = 60; stuck = 0; return; }				// no room: again in a moment
		Arrived(p);
	}
	// put him this far from p, that way, if there is a clear line to it and room for him
	bool Land(Actor p, double yaw, double far)
	{
		FLineTraceData tr;
		if (RSQGA_Geo.Trace(p, p.pos + (0, 0, 32), yaw, 0, far + 18, TRF_THRUACTORS, tr) && tr.HitType != TRACE_HitNone) far = tr.Distance - 18;
		if (far < 26) return false;
		Vector3 at = p.Vec3Offset(cos(yaw) * far, sin(yaw) * far, 0);
		double z = p.GetZAt(at.x, at.y, 0, GZF_ABSOLUTEPOS);
		if (abs(z - p.pos.z) > 56 && p.pos.z <= p.floorz + 1) return false;
		if (level.PointInSector(at.xy).damageamount > 0) return false;
		Vector3 was = pos;
		SetOrigin((at.xy, z), false);
		if (!TestMobjLocation()) { SetOrigin(was, false); return false; }
		jumped = true;
		return true;
	}
	// the beacon left your pockets
	void Leave()
	{
		RSQGA_CompanionBeam.Go(pos, self);
		Destroy();
	}

	override void OnDestroy()
	{
		if (torso) torso.Destroy();
		if (skull) skull.Destroy();
		if (arms) arms.Destroy();
		if (tick_) tick_.Destroy();
		Super.OnDestroy();
	}

	// ---- blows
	override bool CanCollideWith(Actor other, bool passive)
	{
		// (friendly fire, 2026-12-23: a player's missile meets him; any other friend's passes)
		if (other && (other.player || other is "RSQGA_Out" || other is "RSQGA_Companion" || (other.bMissile && other.target && !other.target.player && RSQGA_Handler.Friend(other.target)))) return false;
		return Super.CanCollideWith(other, passive);
	}
	override int DamageMobj(Actor inflictor, Actor source, int damage, Name mod, int flags, double angle)
	{
		if (health > 0)
		{
			// a player's own shot hurts him (hand.zs FRIENDLY FIRE); what our own things strike in a player's name, and other friends, do not
			if (!RSQGA_Handler.OwnShot(inflictor, source) && (RSQGA_Handler.Friend(source) || (inflictor && RSQGA_Handler.Friend(inflictor.target)))) return 0;
			if (mod == 'Falling') return 0;
			if (!source && (mod == 'Crush' || mod == 'Slime' || mod == 'Fire')) { lost = 999; return 0; }		// a crusher or a bad floor: he is out of there at the next think
			if (arrive > 0) return 0;
		}
		int done = Super.DamageMobj(inflictor, source, damage, mod, flags, angle);
		if (done > 0 && health > 0)
		{
			jolt = min(1, jolt + done / 25.0); shownTic = level.maptime + 105;
			if (level.maptime > hurtTic + 50) A_StartSound("rsqga/comp/hurt", CHAN_VOICE, 0, 0.7);
			hurtTic = level.maptime;
			if (source && source.bIsMonster && source.health > 0 && !foe) foe = source;
		}
		return done;
	}
	override void Die(Actor source, Actor inflictor, int dmgflags, Name MeansOfDeath)
	{
		Super.Die(source, inflictor, dmgflags, MeansOfDeath);
		if (torso) torso.Destroy();
		if (skull) skull.Destroy();
		if (arms) arms.Destroy();
		if (tick_) tick_.Destroy();
		angle = aimA; vel.xy = (0, 0);
		A_StartSound("rsqga/comp/lost", CHAN_VOICE);
		if (beacon) { beacon.alive = false; beacon.flat = true; beacon.charge = 0; beacon.hp = 0; beacon.him = null; }
	}

	// ---- told
	void Hold() { if (health <= 0) return; mode = M_HOLD; post = pos; sentFoe = null; dodgeTill = 0; coverTill = 0; Yes("rsqga/comp/hold"); }
	void Follow() { if (health <= 0) return; mode = M_FOLLOW; sentFoe = null; Yes("rsqga/comp/yes"); }
	void Send(Vector3 at)
	{
		if (health <= 0) return;
		sentFoe = null;
		double best = 72;
		let it = BlockThingsIterator.CreateFromPos(at.x, at.y, at.z, 0, 96, false);
		while (it.Next())
		{
			let m = it.thing;
			if (!Hostile(m)) continue;
			double d = level.Vec3Diff(at, m.pos + (0, 0, m.height * 0.5)).Length() - m.radius;
			if (d < best) { best = d; sentFoe = m; }
		}
		mode = M_SENT; post = at; sentTill = level.maptime + 350; coverTill = 0;
		if (sentFoe) foe = sentFoe;
		Yes("rsqga/comp/go");
	}
	void Yes(Sound s) { A_StartSound(s, CHAN_VOICE, 0, 0.8); headP = 16; }		// a word on the radio and a nod
	// a hand on his shoulder, or Use: true when it healed him
	bool Heal(Actor p)
	{
		if (health <= 0 || !p || health >= full * 0.85) return false;
		int by = 0;
		// one held against him (RSQ Distance Grab): off the floor and near
		let it = BlockThingsIterator.Create(self, 64);
		while (it.Next() && by <= 0)
		{
			let h = Inventory(it.thing);
			if (!h || !(h is "Health") || h.owner || h.bDestroyed || h.Amount < 5 || h.pos.z < h.floorz + 14 || level.Vec3Diff(pos + (0, 0, 36), h.pos).Length() > 44) continue;
			by = h.Amount; h.Destroy();
		}
		// one you carry: a set's portable medikit or stimpack, by what it is or by its name
		for (Inventory i = p.Inv; i && by <= 0; i = i.Inv)
		{
			if (i.Amount <= 0) continue;
			String nm = i.GetClassName(); nm = nm.MakeLower();
			bool med = nm.IndexOf("medikit") >= 0 || nm.IndexOf("medkit") >= 0;
			if (!(i is "HealthPickup") && !med && nm.IndexOf("stimpack") < 0) continue;
			if (i is "Weapon" || i is "Ammo") continue;
			by = med ? 50 : 25;
			p.TakeInventory(i.GetClass(), 1);
			break;
		}
		if (by <= 0) return false;
		health = min(full, health + by); shownTic = level.maptime + 105;
		A_StartSound("rsqga/get", CHAN_ITEM);
		return true;
	}
	void Touched(Actor p) { if (health <= 0) return; if (Heal(p)) { mode = M_FOLLOW; Yes("rsqga/comp/yes"); } else Follow(); }
	override bool Used(Actor user)
	{
		if (health <= 0 || !user || user != boss) return false;
		if (Heal(user)) { Yes("rsqga/comp/yes"); return true; }
		if (mode == M_FOLLOW) Hold(); else Follow();
		return true;
	}

	// ---- THE TIC
	override void Tick()
	{
		if (bDestroyed) return;
		if (health <= 0 || IsFrozen()) { Super.Tick(); return; }
		if (((level.maptime + seed) & 3) == 0) Think();
		if (bDestroyed) return;
		Step();
		Super.Tick();
		if (bDestroyed || health <= 0) return;
		Door();
		Aim();
		Pose();
	}

	bool Hostile(Actor m) { return m && m.bIsMonster && m.bShootable && m.health > 0 && !m.bFRIENDLY && !m.bDORMANT; }
	// RSQ Arcade Systems' break room and halls: nobody shoots, he stands about. Asked once: he never leaves the map he came into (it was the map's
	// name cut up two or three times a tic)
	int calmIs;				// 0 not asked yet, 1 no, 2 yes
	bool Calm() { if (calmIs == 0) { if (level.MapName.Left(5) ~== "RSQAR") calmIs = 2; else calmIs = 1; } return calmIs == 2; }

	// ---- THE HEAVY THINK, every 4 tics
	void Think()
	{
		if (playeringame[pn] && players[pn].mo) boss = players[pn].mo;
		if (!boss) { going = false; return; }
		let p = PlayerPawn(boss);
		int now = level.maptime;
		Credit();
		if (beacon) beacon.hp = health;
		if (now % 32 < 4) Picture();

		Vector3 d3 = level.Vec3Diff(pos, p.pos);
		double dist = d3.xy.Length();
		sees = CheckSight(p, SF_IGNOREVISIBILITY | SF_IGNOREWATERBOUNDARY);

		// your trail, for the ways he cannot see
		int n = tx.Size();
		if (n == 0 || (p.pos - (tx[n - 1], ty[n - 1], tz[n - 1])).Length() > 40)
		{
			tx.Push(p.pos.x); ty.Push(p.pos.y); tz.Push(p.pos.z);
			if (n >= 48) { tx.Delete(0); ty.Delete(0); tz.Delete(0); }
		}

		// too far, out of sight too long, or not getting on
		if (mode == M_FOLLOW)
		{
			bool jumpedAway = (p.pos - bossWas).Length() > 300;			// you went through a teleporter
			if (sees || dist < 200) { if (lost < 900) lost = max(0, lost - 8); }
			else lost += 4;
			if (jumpedAway && !sees) lost = max(lost, 90);
			if (going && level.Vec3Diff(stuckAt, pos).Length() < 10) stuck += 4; else { stuck = 0; stuckAt = pos; }
			if (p.health > 0 && ((lost > 120 && dist > 260) || lost > 260 || lost >= 900 || dist > 1800 || (stuck > 80 && dist > 220))) { bossWas = p.pos; Rejoin(p); if (jumped) return; }
		}
		else if (lost >= 900) { lost = 0; Rejoin(p); if (jumped) return; }
		bossWas = p.pos;

		// (owner 2026-12-23: "Yes") with nobody to shoot and no fight in the last two seconds he looks round every 8 tics, as he does with a target; it
		// was every 4. In a fight, between two targets, it is every 4 as before.
		if (((now + seed) & 7) < 4 || (!foe && now <= foeTic + 70)) Pick(p);
		// slowly better: to the half while there is a fight, to the whole when it is over
		if (now > hurtTic + 175 && health < (foe ? full / 2 : full) && ++regen >= (foe ? 8 : 5)) { regen = 0; health++; }

		going = false;
		if (mode == M_SENT) Sent(p);
		else if (mode == M_HOLD) { if (Flat2(level.Vec3Diff(pos, post)).Length() > 24) Head(post, 5); }
		else if (Aside(p, d3, dist)) {}
		else if (Cover(p)) {}
		else if (Calm()) Stroll(p, dist);
		else Keep(p, d3, dist);
	}

	// ---- where to
	void Head(Vector3 at, double sp)
	{
		Vector2 d = level.Vec2Diff(pos.xy, at.xy);
		double l = d.Length();
		if (l < 5) { going = false; return; }
		if (!Walk(at))
		{
			// not straight there: the newest point of your trail that he can walk to
			for (int i = tx.Size() - 1; i >= 0 && i >= tx.Size() - 24; i--)
			{
				Vector3 c = (tx[i], ty[i], tz[i]);
				Vector2 e = level.Vec2Diff(pos.xy, c.xy);
				if (e.Length() < 20) break;							// he is on it: on toward the next
				if (Walk(c)) { d = e; l = e.Length(); at = c; break; }
			}
		}
		// a ledge you did not go down
		Vector2 u = d / max(l, 0.01);
		double z = GetZAt(pos.x + u.x * 30, pos.y + u.y * 30, 0, GZF_ABSOLUTEPOS);
		if (boss && pos.z - z > 56 && boss.pos.z > z + 40) { going = false; return; }
		dest = pos.xy + d; pace = min(sp, max(2.2, l * 0.2)); going = true;
	}
	// nothing of the map in the way at knee height
	bool Walk(Vector3 at)
	{
		Vector3 d = level.Vec3Diff(pos, at);
		double l = d.Length();
		if (l < 8) return true;
		FLineTraceData tr;
		return !RSQGA_Geo.Trace(self, pos + (0, 0, 28), VectorAngle(d.x, d.y), -atan2(d.z, d.xy.Length()), l, TRF_THRUACTORS, tr) || tr.HitType == TRACE_HitNone || tr.Distance >= l - 12;
	}
	bool Narrow(Vector3 at, double yaw)
	{
		FLineTraceData tr;
		double w = 0;
		for (int i = -1; i <= 1; i += 2) w += RSQGA_Geo.Trace(self, at + (0, 0, 32), yaw + 90 * i, 0, 90, TRF_THRUACTORS, tr) ? tr.Distance : 90;
		return w < 84;
	}
	int Quick(Actor p) { double v = p.vel.xy.Length(); return v > 8 ? 2 : v > 2 ? 1 : 0; }

	// HIS PLACE BY YOU: behind your shoulder, 2 to 5 m, and he leaves it alone while he is anywhere like it
	void Keep(PlayerPawn p, Vector3 d3, double dist)
	{
		double rel = DeltaAngle(p.angle, VectorAngle(-d3.x, -d3.y));		// where he is, seen from you: 0 ahead, 90 left
		bool front = abs(rel) < 40 && dist < NEAR_OUT;
		if (sees && dist > NEAR_IN && dist < NEAR_OUT && !front && abs(d3.z) < 80) { if (abs(rel) > 20 && abs(rel) < 165) side = rel > 0 ? 1 : -1; return; }
		if (sees && dist > NEAR_IN && dist < NEAR_OUT && foe && abs(rel) > 24) return;		// in a fight he does not fuss
		double sp = dist > 420 ? 14 : dist > 250 ? 11 : dist > NEAR_OUT || Quick(p) == 2 ? 7.5 : 3.2;
		sp = min(16, max(sp, dist > 140 ? p.vel.xy.Length() * 1.15 : 0));
		for (int i = 0; i < 2; i++)
		{
			double yaw = p.angle + 132 * side;
			FLineTraceData tr;
			double far = 98;
			if (RSQGA_Geo.Trace(p, p.pos + (0, 0, 32), yaw, 0, far + 18, TRF_THRUACTORS, tr) && tr.HitType != TRACE_HitNone) far = tr.Distance - 18;
			Vector3 at = p.Vec3Offset(cos(yaw) * far, sin(yaw) * far, 0);
			if (far > 60 && level.PointInSector(at.xy).damageamount <= 0) { if (sees || dist < 300) Head(at, sp); else Head(p.pos, sp); return; }
			side = -side;
		}
		// a passage: in file, on your trail
		int k = tx.Size() - 3;
		if (dist > NEAR_IN && k >= 0) Head(sees && dist > NEAR_OUT ? p.pos : (tx[k], ty[k], tz[k]), sp);
		else if (front) { Vector3 b = p.Vec3Offset(-cos(p.angle) * 72, -sin(p.angle) * 72, 0); Head(b, 5); }
	}

	// OUT OF YOUR WAY: you walk at him, you shoot past him, or he fills the doorway you look through. Standing still you can look at him all you like,
	// or you could never put a hand on his shoulder.
	bool Aside(PlayerPawn p, Vector3 d3, double dist)
	{
		int now = level.maptime;
		if (now < dodgeTill) { Head(post, 7.5); return true; }
		double c = cos(p.angle), s = sin(p.angle), ahead = -(d3.x * c + d3.y * s), off = -(d3.y * c - d3.x * s);		// him, in your frame: ahead, and to the left
		if (ahead < 0 || abs(d3.z) > 70) return false;
		bool shoots = (p.player.cmd.buttons & (BT_ATTACK | BT_OFFHANDATTACK)) != 0 && !(p.player.ReadyWeapon is "RSQGA_Tool");
		bool walks = dist > 1 && -(p.vel.x * d3.x + p.vel.y * d3.y) / dist > 2.5 && ahead < 120;
		bool lane = abs(off) < 32 && ahead < 520;
		bool door = ahead < 120 && abs(off) < 30 && Narrow(pos, p.angle);
		if (!(lane && (shoots || walks)) && !door) return false;
		if (!door)
		{
			int w = off >= 0 ? 1 : -1;
			for (int i = 0; i < 2; i++)
			{
				Vector3 at = Vec3Offset(-s * w * 58, c * w * 58, 0);
				if (Walk(at) && abs(GetZAt(at.x, at.y, 0, GZF_ABSOLUTEPOS) - pos.z) < 40) { post = at; dodgeTill = now + 16; Head(at, 7.5); return true; }
				w = -w;
			}
		}
		// no room to the side: past you, to behind you
		post = p.Vec3Offset(-c * 78, -s * 78, 0); dodgeTill = now + 20; Head(post, 9);
		return true;
	}

	// HURT: a corner the monster cannot see, else behind you; there on one knee till he is better
	bool Cover(PlayerPawn p)
	{
		int now = level.maptime;
		if (now < coverTill && foe) { if (Flat2(level.Vec3Diff(pos, coverAt)).Length() > 14) Head(coverAt, 10); return true; }
		if (!foe || health > full * HURT || now < coverNext) return false;
		coverNext = now + 210;
		Vector3 eye = foe.pos + (0, 0, foe.height * 0.75);
		double best = 9999;
		for (int i = 0; i < 8; i++)
		{
			Vector3 at = Vec3Offset(cos(i * 45) * 110, sin(i * 45) * 110, 0);
			if (!Walk(at)) continue;
			Vector3 d = level.Vec3Diff(eye, at + (0, 0, 34));
			FLineTraceData tr;
			if (!RSQGA_Geo.Trace(foe, eye, VectorAngle(d.x, d.y), -atan2(d.z, d.xy.Length()), d.Length(), TRF_THRUACTORS, tr) || tr.HitType == TRACE_HitNone || tr.Distance > d.Length() - 20) continue;
			double far = level.Vec3Diff(p.pos, at).Length();
			if (far < best && far < 380) { best = far; coverAt = at; }
		}
		if (best > 9000)
		{
			Vector2 b = level.Vec2Diff(foe.pos.xy, p.pos.xy);
			double l = max(b.Length(), 1);
			coverAt = p.Vec3Offset(b.x / l * 76, b.y / l * 76, 0);
		}
		coverTill = now + 175;
		Head(coverAt, 10);
		return true;
	}

	void Sent(PlayerPawn p)
	{
		if (sentFoe && !Hostile(sentFoe)) { sentFoe = null; if (level.maptime > sentTill - 300) sentTill = min(sentTill, level.maptime + 70); }
		if (level.maptime > sentTill || level.Vec3Diff(pos, p.pos).Length() > 1500) { mode = M_FOLLOW; return; }
		if (sentFoe)
		{
			// near enough to hit it, no nearer
			double d = Distance2D(sentFoe);
			if (d > 260 || !CheckSight(sentFoe, SF_IGNOREVISIBILITY)) Head(sentFoe.pos, 10);
			else if (d < 110) { Vector2 a = level.Vec2Diff(sentFoe.pos.xy, pos.xy); Head(Vec3Offset(a.x, a.y, 0), 6); }
			sentTill = max(sentTill, level.maptime + 105);
			if (going && level.Vec3Diff(stuckAt, pos).Length() < 10) { stuck += 4; if (stuck > 105) mode = M_FOLLOW; } else { stuck = 0; stuckAt = pos; }
			return;
		}
		if (Flat2(level.Vec3Diff(pos, post)).Length() > 30) Head(post, 8);
	}

	// the break room: a few steps now and then, a look round
	void Stroll(PlayerPawn p, double dist)
	{
		if (dist > 420) { Keep(p, level.Vec3Diff(pos, p.pos), dist); return; }
		int now = level.maptime;
		if (now >= strollAt)
		{
			strollAt = now + random[RSQGA_Comp](220, 480);
			lookA = angle + random[RSQGA_Comp](-120, 120);
			double yaw = random[RSQGA_Comp](0, 359), far = random[RSQGA_Comp](40, 130);
			post = Vec3Offset(cos(yaw) * far, sin(yaw) * far, 0);
			if (!Walk(post)) post = pos;
		}
		if (now < strollAt - 100 && Flat2(level.Vec3Diff(pos, post)).Length() > 12) Head(post, 2.4);
	}

	// ---- AT WHOM: what threatens you first. Only what is awake, so he never gives you away
	void Pick(PlayerPawn p)
	{
		if (Hostile(sentFoe) && CheckSight(sentFoe, SF_IGNOREVISIBILITY)) { foe = sentFoe; foeTic = level.maptime; return; }
		Actor who[3]; double pts[3];
		for (int i = 0; i < 3; i++) pts[i] = 1e9;
		let it = BlockThingsIterator.Create(self, SIGHT);
		while (it.Next())
		{
			let m = it.thing;
			if (!Hostile(m) || (!m.target && m != sentFoe)) continue;
			double d = Distance3D(m), q = p.Distance3D(m);
			if (d > SIGHT) continue;
			double v = q + d * 0.4;
			if (m.target == p) v -= 260;
			else if (m.target == self) v -= 160;
			if (q < 200) v -= 260;
			if (m == p.player.attacker) v -= 300;
			if (m == foe) v -= 120;
			for (int i = 0; i < 3; i++) if (v < pts[i])
			{
				for (int j = 2; j > i; j--) { pts[j] = pts[j - 1]; who[j] = who[j - 1]; }
				pts[i] = v; who[i] = m;
				break;
			}
		}
		for (int i = 0; i < 3; i++) if (who[i] && CheckSight(who[i], SF_IGNOREVISIBILITY | SF_IGNOREWATERBOUNDARY)) { foe = who[i]; foeTic = level.maptime; return; }
		if (!Hostile(foe) || level.maptime > foeTic + 70) foe = null;		// gone round a corner: he keeps his gun on it for two seconds
	}

	// ---- THE PLAIN STEP, every tic
	void Step()
	{
		Vector2 want = (0, 0);
		if (going)
		{
			Vector2 d = dest - pos.xy;
			double l = d.Length();
			if (l > 4) want = d / l * min(pace, l);
		}
		// you and he in one place: he gives way
		if (boss && boss.health > 0 && arrive <= 0)
		{
			Vector2 a = level.Vec2Diff(boss.pos.xy, pos.xy);
			double l = a.Length();
			if (l < 32 && abs(boss.pos.z - pos.z) < 50) want += (l > 1 ? a / l : (-sin(boss.angle), cos(boss.angle))) * (32 - l) * 0.25;
		}
		Vector2 e = want - stride;
		double k = e.Length(), acc = 1.4;
		stride = k > acc ? stride + e / k * acc : want;
		bool down = pos.z <= floorz + 1 || bOnMobj;
		if (down) { vel.x = stride.x; vel.y = stride.y; }

		double sp = down ? stride.Length() : 0;
		int a = A_STAND;
		if (!down && pos.z > floorz + 20) { a = A_AIR; still = 0; }
		else if (sp > 0.6)
		{
			still = 0;
			double go = VectorAngle(stride.x, stride.y), rel = DeltaAngle(aimA, go);
			bool rear = abs(rel) > 105;
			if (rear) rel = DeltaAngle(aimA, go + 180);
			angle += clamp(DeltaAngle(angle, aimA + clamp(rel, -70, 70)), -16, 16);
			a = rear ? A_BACK : sp > 9 ? A_DASH : sp > 4.6 ? A_RUN : A_WALK;
		}
		else
		{
			still++;
			if (abs(DeltaAngle(angle, aimA)) > 35) angle += clamp(DeltaAngle(angle, aimA), -9, 9);		// his feet come round after him
			bool low = level.maptime < coverTill || (still > 30 && (foe || health < full * HURT) && (mode != M_FOLLOW || health < full * HURT));
			if (low && still > 8) a = A_KNEEL;
		}
		Legs(a);
		double dz = a == A_KNEEL ? DROP_KNEEL : a == A_DASH || a == A_RUN ? DROP_RUN : a == A_WALK || a == A_BACK ? DROP_WALK : a == A_AIR ? 0 : DROP_STAND;
		drop += clamp(dz - drop, -1.1, 1.1);
		sway = a == A_RUN || a == A_DASH ? sway + 1 : 0;
	}
	void Legs(int a)
	{
		if (a == anim) return;
		if (anim == A_KNEEL && a == A_STAND) SetStateLabel("Rise");
		else switch (a)
		{
		case A_STAND: SetStateLabel("Spawn"); break;
		case A_WALK: SetStateLabel("Walk"); break;
		case A_BACK: SetStateLabel("Back"); break;
		case A_RUN: SetStateLabel("Run"); break;
		case A_DASH: SetStateLabel("Dash"); break;
		case A_KNEEL: SetStateLabel("Kneel"); break;
		case A_AIR: SetStateLabel("Air"); break;
		}
		anim = a;
	}
	// a door in his way: he opens it, as any monster would
	void Door()
	{
		if (BlockingLine && going) { if (blocked++ % 18 == 0) { Vector2 bd = level.Vec2Diff(BlockingLine.v1.p, pos.xy); BlockingLine.Activate(self, bd.x * BlockingLine.delta.y - bd.y * BlockingLine.delta.x > 0 ? 0 : 1, SPAC_Use); } }
		else blocked = 0;
	}

	// ---- THE GUN
	Vector3 Chest() { return pos + (0, 0, (HIPS - drop + 17.0) / Ps()); }
	double Ps() { double v = level.pixelstretch; return v > 0.1 ? v : 1.2; }

	void Aim()
	{
		int now = level.maptime;
		bool fight = foe && foe.health > 0 && !Calm() && now >= coverTill;
		Vector3 from = Chest(), d;
		if (fight)
		{
			d = level.Vec3Diff(from, foe.pos + (0, 0, foe.height * 0.55));
			wantA = VectorAngle(d.x, d.y); wantP = clamp(-atan2(d.z, d.xy.Length()), -65, 60);
			upTill = now + 50;
		}
		else
		{
			// nobody: the way he goes, or the way you look; now and then over his shoulder
			wantP = 0;
			if (stride.Length() > 1.5) lookA = VectorAngle(stride.x, stride.y);
			else if (boss && !Calm() && mode == M_FOLLOW && still > 20) lookA = boss.angle + 45 * sin(now * 0.9 + seed * 60) * side;
			wantA = foe ? aimA : lookA;
		}
		double r = fight ? 14 : 7;
		aimA += clamp(DeltaAngle(aimA, wantA) * 0.4, -r, r);
		aimP += clamp((wantP - aimP) * 0.4, -r, r);
		// the head: at what he fights; else at you when you stand by him
		double ha = aimA, hp = aimP;
		if (!fight && boss && Distance2D(boss) < 130 && still > 10)
		{
			Vector3 e = level.Vec3Diff(pos + (0, 0, 46), boss.pos + (0, 0, boss.player ? boss.player.viewz - boss.pos.z : 41));
			ha = VectorAngle(e.x, e.y); hp = -atan2(e.z, e.xy.Length());
		}
		ha = aimA + clamp(DeltaAngle(aimA, ha), -75, 65);
		headA += clamp(DeltaAngle(headA, ha) * 0.25, -11, 11); headP += clamp((hp - headP) * 0.25, -6, 6);
		jolt *= 0.86;

		if (!arms) return;
		if (now < reloadTill) return;
		if (reloadTill > 0) { reloadTill = 0; mag = MAG_FULL; }
		bool up = fight || now < upTill;
		arms.Hold(up, anim == A_RUN || anim == A_DASH);
		if (mag <= 0 || (!fight && mag < MAG_FULL - 6 && now > upTill && still > 20)) { Reload(); return; }
		if (!fight || !arms.Ready() || now < shotAt || arrive > 0) return;
		if (abs(DeltaAngle(aimA, wantA)) > 5 || abs(aimP - wantP) > 6) return;
		if (burst <= 0) burst = random[RSQGA_Comp](3, 5);
		if (!Shoot(from)) { burst = 0; shotAt = now + 8; return; }
		burst--; mag--;
		shotAt = now + (burst > 0 ? 3 : random[RSQGA_Comp](20, 32));
	}
	void Reload()
	{
		reloadTill = level.maptime + 48; burst = 0;
		arms.SetStateLabel("Reload");
		arms.up = true;
		A_StartSound("rsqga/comp/magout", CHAN_WEAPON);
	}

	// one round. False: it would have gone through you or a friend, and he does not fire
	bool Shoot(Vector3 from)
	{
		double yaw = aimA + frandom[RSQGA_Comp](-1.8, 1.8), pit = aimP + frandom[RSQGA_Comp](-1.2, 1.2);
		Vector3 dr = (cos(pit) * cos(yaw), cos(pit) * sin(yaw), -sin(pit));
		FLineTraceData tr;
		RSQGA_Handler.Open(false);
		bool hit = RSQGA_Geo.Trace(self, from, yaw, pit, 2400, 0, tr);
		RSQGA_Handler.Open(true);
		double far = hit ? tr.Distance : 2400;
		for (int i = 0; i < MAXPLAYERS; i++)
		{
			if (!playeringame[i] || !players[i].mo || players[i].mo.health <= 0) continue;
			Vector3 q = level.Vec3Diff(from, players[i].mo.pos + (0, 0, players[i].mo.height * 0.5));
			double t = q dot dr;
			if (t < 0 || t > far + 24) continue;
			Vector3 o = q - dr * t;
			if (o.xy.Length() < 30 && abs(o.z) < 42) { if (players[i].mo == boss && mode == M_FOLLOW && sees && level.maptime > dodgeTill + 20) SideStep(yaw, q); return false; }
		}
		Actor v = hit && tr.HitType == TRACE_HitActor ? tr.HitActor : null;
		if (v && (RSQGA_Handler.Friend(v) || v is "RSQGA_Out")) return false;
		arms.Kick();
		jolt = max(jolt, 0.12);
		A_StartSound("rsqga/comp/fire", CHAN_WEAPON, CHANF_OVERLAP, 0.75, ATTN_NORM, frandom[RSQGA_Fx](0.94, 1.06));
		RSQGA_Casing.Toss(from + dr * 10, yaw);
		// some 20 a second, 30 at his best: a third of yours with a chaingun. Three ways, as the sentry's gun (sentry.zs Shoot; rsqga_bullets)
		int dmg = int(random[RSQGA_Comp](4, 8) * (1 + 0.04 * levels) + 0.5);
		int way = RSQGA_Handler.Bullets();
		if (way >= 2) { RSQGA_BulletRound.Fire(self, By(), from + dr * min(MUZZLE_X, max(0.0, far - 4)), yaw, pit, dmg); return true; }
		Vector3 endAt = from + dr * far;
		if (hit) endAt = tr.HitLocation;
		bool puff = hit && tr.HitType != TRACE_HasHitSky;
		if (way == 1) { RSQGA_Tracer.Lite(self, By(), Muzzle(), dr, max(0.0, far - MUZZLE_X), yaw, pit, dmg, v, endAt, hit, puff); return true; }
		RSQGA_Tracer.Fly(Muzzle(), dr, far - MUZZLE_X, yaw, pit);
		if (hit) RSQGA_Tracer.Strike(self, By(), v, endAt, dr, yaw, dmg, puff);
		return true;
	}
	// his round hit it: one in four turns on him, not on you
	void Drawn(Actor v) { if (v && v.bIsMonster && v.health > 0 && !v.bNOTARGETSWITCH && random[RSQGA_Comp](0, 3) == 0) v.target = self; }
	// a step to the side he already leans to, so the line is clear of you
	void SideStep(double yaw, Vector3 q)
	{
		int w = (cos(yaw) * q.y - sin(yaw) * q.x) > 0 ? -1 : 1;
		Vector3 at = Vec3Offset(-sin(yaw) * w * 60, cos(yaw) * w * 60, 0);
		if (!Walk(at)) return;
		post = at; dodgeTill = level.maptime + 14; side = -side;
	}

	// ---- THE BODY: each part where the one under it ends. Heights are as drawn, so they go down by the engine's stretch
	static Vector3 Turned(Vector3 v, double a, double p, double r)
	{
		// the axes an actor's model is drawn with (RSQ Avatar math.zs: checked there)
		Vector3 x = (cos(p) * cos(a), cos(p) * sin(a), -sin(p)), y0 = (-sin(a), cos(a), 0), z0 = (sin(p) * cos(a), sin(p) * sin(a), cos(p));
		return x * v.x + (y0 * cos(r) + z0 * sin(r)) * v.y + (z0 * cos(r) - y0 * sin(r)) * v.z;
	}
	Vector3 midAt, neckAt, hipsAt;		// from his feet, as drawn
	double Lean() { return aimP * 0.3 + (sway > 0 ? 9 : 0) - jolt * 9; }
	void Joints()
	{
		double lean = Lean(), roll = jolt * 5 * ((seed & 1) ? 1 : -1), a = aimA - BLADE;
		Vector3 neck = (-2.22, 0.0, 19.97), mid = (-0.29, 0.0, -3.38);
		if (body) { neck = (-1.52, -0.22, 19.77); mid = (-0.47, -0.17, -2.50); }
		hipsAt = (0, 0, HIPS - drop + (sway > 0 ? 0.7 * sin(sway * 45) : 0));
		neckAt = hipsAt + Turned(neck, a, lean, roll);
		midAt = neckAt + Turned(mid, a, lean, roll);
	}
	// an aim in the map's own units as it is drawn, 1.2 times taller
	double Seen(double pit) { return atan2(sin(pit) * Ps(), cos(pit)); }
	Vector3 Muzzle() { Joints(); Vector3 v = midAt + Turned((MUZZLE_X, MUZZLE_Y, 0), aimA, Seen(aimP), 0); return pos + (v.xy, v.z / Ps()); }

	void Pose()
	{
		Joints();
		double lean = Lean(), roll = jolt * 5 * ((seed & 1) ? 1 : -1), ps = Ps();
		if (torso) torso.Put(pos + (hipsAt.xy, hipsAt.z / ps), aimA - BLADE, lean, roll, !jumped);
		if (skull) skull.Put(pos + (neckAt.xy, neckAt.z / ps), headA, clamp(Seen(headP) + lean * 0.3 - jolt * 12, -50, 45), roll, !jumped);
		if (arms) arms.Put(pos + (midAt.xy, midAt.z / ps), aimA, arms.up ? Seen(aimP) - jolt * 2 : lean + (still > 40 ? sin(level.maptime * 3.0) : 0), 0, !jumped);
		jumped = false;

		if (arrive > 0)
		{
			arrive--;
			Fade(self); Fade(torso); Fade(skull); Fade(arms);
		}
		// THE HEALTH TICK: ten little blocks over his shoulder, when he has just been hit or healed, or is badly off. No name, no words
		bool show = level.maptime < shownTic || health < full * HURT;
		if (show && !tick_) tick_ = RSQGA_CompanionTick(Spawn("RSQGA_CompanionTick", pos, NO_REPLACE));
		if (!show && tick_) tick_.Destroy();
		if (tick_ && boss)
		{
			Vector3 v = midAt + (0, 0, 13) + Turned((-2, -9, 0), aimA, 0, 0);
			tick_.SetOrigin(pos + (v.xy, v.z / ps), true);
			tick_.angle = AngleTo(boss);
			tick_.frame = clamp((health * 10 + full - 1) / full, 1, 10) - 1;
		}
	}
	void Fade(Actor a)
	{
		if (!a) return;
		if (arrive <= 0) a.A_SetRenderStyle(1.0, STYLE_Normal);
		else a.A_SetRenderStyle(1.0 - arrive / 17.0, STYLE_Translucent);
	}

	// blood and cuts as his health drops (RSQ Avatar's own pictures of both, skins.zs)
	void Picture()
	{
		int k = health > full * 0.66 ? 0 : health > full * 0.33 ? 1 : 2;
		if (k == pic) return;
		pic = k;
		Wear(self); Wear(torso); Wear(skull); Wear(arms);
	}
	void Wear(Actor a)
	{
		if (!a) return;
		String s = body ? "companion_doomguy" : "companion_slayer";
		if (pic) a.A_ChangeModel('None', 0, "", 'None', 0, "models/rsqga/", Name(String.Format("%s_d%d.png", s, pic)));
		else a.A_ChangeModel('None', 0, "", 'None', 0, "", 'None');
	}

	States	// QGCL: A stands, B-I walks, J-Q runs, R-T down on a knee, U in the air. QGCD: he falls
	{
	Spawn:
		QGCL A -1;
		Stop;
	Walk:
		QGCL BCDEFGHI 2;
		Loop;
	Back:
		QGCL IHGFEDCB 2;
		Loop;
	Run:
		QGCL JKLMNOPQ 2;
		Loop;
	Dash:
		QGCL J 1; QGCL K 2; QGCL L 1; QGCL M 2; QGCL N 1; QGCL O 2; QGCL P 1; QGCL Q 2;
		Loop;
	Kneel:
		QGCL ARS 4;
		QGCL T -1;
		Stop;
	Rise:
		QGCL TSR 4;
		Goto Spawn;
	Air:
		QGCL U -1;
		Stop;
	Death:
		QGCD AB 4;
		QGCD C 4 A_NoBlocking;
		QGCD D 5;
		QGCD E 7;
		QGCD FG 4;
		QGCD H 3;
		QGCD I 210;
		QGCD I 1 { RSQGA_CompanionBeam.Go(pos, self); }
	Gone:
		QGCD I 1 A_FadeOut(0.06);
		Loop;
	}
}

// Doomguy: the same man in the other body (a MODELDEF block belongs to one class, and a frame glides to its next STATE's sprite)
class RSQGA_CompanionDG : RSQGA_Companion
{
	States
	{
	Spawn:
		QGCM A -1;
		Stop;
	Walk:
		QGCM BCDEFGHI 2;
		Loop;
	Back:
		QGCM IHGFEDCB 2;
		Loop;
	Run:
		QGCM JKLMNOPQ 2;
		Loop;
	Dash:
		QGCM J 1; QGCM K 2; QGCM L 1; QGCM M 2; QGCM N 1; QGCM O 2; QGCM P 1; QGCM Q 2;
		Loop;
	Kneel:
		QGCM ARS 4;
		QGCM T -1;
		Stop;
	Rise:
		QGCM TSR 4;
		Goto Spawn;
	Air:
		QGCM U -1;
		Stop;
	Death:
		QGCF AB 4;
		QGCF C 4 A_NoBlocking;
		QGCF D 5;
		QGCF E 7;
		QGCF FG 4;
		QGCF H 3;
		QGCF I 210;
		QGCF I 1 { RSQGA_CompanionBeam.Go(pos, self); }
	Gone:
		QGCF I 1 A_FadeOut(0.06);
		Loop;
	}
}

// ---- WHAT HE CARRIES ALONG ------------------------------------------------------------------------------------------------------------------------------
class RSQGA_CompanionPart : Actor
{
	Default { Radius 1; Height 1; RenderRadius 24; +NOINTERACTION +NOBLOCKMAP +NOTELEPORT +DONTSPLASH +NOTONAUTOMAP +INTERPOLATEANGLES }
	void Put(Vector3 at, double a, double p, double r, bool glide)
	{
		SetOrigin(at, glide);
		angle = a; pitch = p; roll = r;
		if (!glide) ClearInterpolation();
	}
	States { Spawn: QGCT A -1; Stop; }
}
class RSQGA_CompanionTorso : RSQGA_CompanionPart { States { Spawn: QGCT A -1; Stop; } }
class RSQGA_CompanionTorsoDG : RSQGA_CompanionPart { States { Spawn: QGCU A -1; Stop; } }
class RSQGA_CompanionHead : RSQGA_CompanionPart { States { Spawn: QGCH A -1; Stop; } }
class RSQGA_CompanionHeadDG : RSQGA_CompanionPart { States { Spawn: QGCE A -1; Stop; } }

// the arms, and the gun in them: A aims, B C the kick, D E coming up, F G low, H-P a new magazine, Q R at a run
class RSQGA_CompanionArms : RSQGA_CompanionPart
{
	bool up, runs;
	int upAt;
	bool Ready() { return up && level.maptime >= upAt; }
	void Hold(bool u, bool r)
	{
		if (u != up) { up = u; runs = false; upAt = level.maptime + 7; if (u) SetStateLabel("Raise"); else SetStateLabel("Lower"); return; }
		if (!up && r != runs) { runs = r; if (r) SetStateLabel("Run"); else SetStateLabel("Spawn"); }
	}
	void Kick() { SetStateLabel("Kick"); }
	action void A_RSQGAMagIn() { A_StartSound("rsqga/comp/magin", CHAN_WEAPON); }
	States
	{
	Spawn:
		QGCA FG 34;
		Loop;
	Raise:
		QGCA FDE 2;
	Aim:
		QGCA A -1;
		Stop;
	Lower:
		QGCA AED 3;
		Goto Spawn;
	Kick:
		QGCA BC 1;
		Goto Aim;
	Reload:
		QGCA AHI 4;
		QGCA JKLM 5;
		QGCA N 4 A_RSQGAMagIn;
		QGCA OP 5;
		Goto Aim;
	Run:
		QGCA QR 6;
		Loop;
	}
}
class RSQGA_CompanionArmsDG : RSQGA_CompanionArms
{
	States
	{
	Spawn:
		QGCB FG 34;
		Loop;
	Raise:
		QGCB FDE 2;
	Aim:
		QGCB A -1;
		Stop;
	Lower:
		QGCB AED 3;
		Goto Spawn;
	Kick:
		QGCB BC 1;
		Goto Aim;
	Reload:
		QGCB AHI 4;
		QGCB JKLM 5;
		QGCB N 4 A_RSQGAMagIn;
		QGCB OP 5;
		Goto Aim;
	Run:
		QGCB QR 6;
		Loop;
	}
}

class RSQGA_CompanionTick : Actor
{
	Default { +NOINTERACTION +NOBLOCKMAP +DONTSPLASH +BRIGHT +NOTONAUTOMAP +INTERPOLATEANGLES }
	States { Spawn: QGCK A -1; Stop; Frames: QGCK ABCDEFGHIJ 0; Stop; }
}

// THE WAY IN: a column of light that shoots up and thins, a ring that runs out over the floor
class RSQGA_CompanionBeam : Actor
{
	Default { RenderStyle "Add"; Alpha 0.9; +NOINTERACTION +NOBLOCKMAP +DONTSPLASH +BRIGHT +NOTONAUTOMAP }
	States { Spawn: QGCO ABCD 3; QGCO EFGH 3 A_FadeOut(0.18, 0); Stop; }
	static void Go(Vector3 at, Actor who)
	{
		let b = Actor.Spawn("RSQGA_CompanionBeam", at, NO_REPLACE);
		if (!b) return;
		b.A_StartSound("rsqga/comp/beam", CHAN_BODY, 0, 0.8);
		for (int i = 0; i < 14; i++)
			b.A_SpawnParticle(0x7CFFA0, SPF_FULLBRIGHT, 22, 3, 0, frandom[RSQGA_Fx](-14, 14), frandom[RSQGA_Fx](-14, 14), frandom[RSQGA_Fx](0, 40), 0, 0, frandom[RSQGA_Fx](0.6, 2.2));
	}
}

// ---- YOUR HANDS, AND THE BEACON'S OWN BUSINESS ------------------------------------------------------------------------------------------------------------
// The hands are read on the console player's machine only; what they say travels as events (hand.zs NETPLAY). The grips are the keys RSQ Distance Grab calls
// grips (rsqdg_keys_main, rsqdg_keys_off), heard and never eaten.
class RSQGA_CompanionHandler : EventHandler
{
	const HOLDFOR = 13;				// tics a sign is held before he takes it
	bool shut[2];					// the grips, this machine's player
	private transient int raised[2], pointed[2];
	private transient bool spent[2], on[2];
	private transient double wasYaw[2], wasPit[2];
	ui bool sentDown[2];

	// EACH PLAYER'S BEACON, KEPT (2026-12-23: his whole pocket list was walked for it twice a tic, beacon or none). The beacon says so when it is picked
	// up (Told); once a second the pockets are looked through all the same (Look), which is what finds it after a load of an older save.
	RSQGA_Beacon kept[MAXPLAYERS];
	void Told(int n, RSQGA_Beacon b) { if (n >= 0 && n < MAXPLAYERS) kept[n] = b; }
	void Look(int n) { kept[n] = RSQGA_Beacon(players[n].mo.FindInventory("RSQGA_Beacon")); }
	clearscope RSQGA_Beacon Of(int n)
	{
		if (n < 0 || n >= MAXPLAYERS || !playeringame[n] || !players[n].mo) return null;
		let b = kept[n];
		if (b && b.owner == players[n].mo) return b;
		return null;
	}
	clearscope RSQGA_Companion Him(int n)
	{
		let b = Of(n);
		if (b && b.him && !b.him.bDestroyed && b.him.health > 0) return b.him;
		return null;
	}

	override void WorldLoaded(WorldEvent e)
	{
		shut[0] = shut[1] = false;
		if (e.IsSaveGame || !e.IsReopen) return;
		// a map you come back to: whoever stood in it when you left is with you now
		let it = ThinkerIterator.Create("RSQGA_Companion");
		Actor a;
		while (a = Actor(it.Next())) if (a.health > 0) a.Destroy();
	}

	override void WorldTick()
	{
		for (int n = 0; n < MAXPLAYERS; n++)
		{
			if (!playeringame[n] || !players[n].mo) continue;
			if ((level.maptime + n) % 35 == 0 || level.maptime < 3) Look(n);
			let b = Of(n);
			if (!b || !b.alive || (b.him && !b.him.bDestroyed)) continue;
			let pmo = players[n].mo;
			if (pmo.health <= 0) continue;
			if (b.comeAt <= 0 || b.comeAt > level.maptime + 60) { b.comeAt = level.maptime + 40; continue; }		// a moment after you
			if (level.maptime >= b.comeAt) { b.comeAt = 0; b.Bring(pmo); }
		}
		if (playeringame[consoleplayer] && players[consoleplayer].mo) Signs(players[consoleplayer].mo);
	}

	override void WorldThingDied(WorldEvent e)
	{
		let m = e.Thing;
		if (!m || !m.bIsMonster || m.bFRIENDLY) return;
		for (int n = 0; n < MAXPLAYERS; n++)
		{
			let b = Of(n);
			if (b && b.flat && ++b.charge >= RSQGA_Beacon.Need()) b.Charged();
		}
	}

	private ui bool Key(Name cv, String plain, int code)
	{
		let c = CVar.FindCVar(cv);
		String s = c ? c.GetString() : plain;
		Array<String> f; s.Split(f, " ");
		for (int i = 0; i < f.Size(); i++) if (f[i] != "" && f[i].ToInt(10) == code) return true;
		return false;
	}
	override bool InputProcess(InputEvent e)
	{
		if (e.Type != InputEvent.Type_KeyDown && e.Type != InputEvent.Type_KeyUp) return false;
		bool d = e.Type == InputEvent.Type_KeyDown;
		for (int h = 0; h < 2; h++)
		{
			if (!Key(h ? 'rsqdg_keys_off' : 'rsqdg_keys_main', h ? "443 436" : "446", e.KeyScan)) continue;
			if (d ? Him(consoleplayer) != null : sentDown[h]) { sentDown[h] = d; EventHandler.SendNetworkEvent("rsqgacomp_grip", h, d); }
		}
		return false;
	}

	// a hand with no gun in it
	private bool Bare(PlayerInfo p, int h)
	{
		let w = h ? p.OffhandWeapon : p.ReadyWeapon;
		if (!w || w is "RSQGA_Beacon" || w is "Fist") return true;
		String n = w.GetClassName(); n = n.MakeLower();
		return n.IndexOf("fist") >= 0 || n.IndexOf("hands") >= 0 || n.IndexOf("unarmed") >= 0;
	}

	private void Signs(PlayerPawn pmo)
	{
		let him = Him(consoleplayer);
		if (!him || !RSQGA_Geo.InVR(pmo) || pmo.health <= 0 || pmo.AttackPos == pmo.OffhandPos) return;
		let cv = RSQGA_CvKeep.Get("rsqga_comp_hands", pmo.player);
		if (cv && !cv.GetBool()) return;
		double ps = him.Ps();
		Vector3 chest = him.pos + (0, 0, him.midAt.z / ps);
		for (int h = 0; h < 2; h++)
		{
			Vector3 at = RSQGA_Geo.Pos(pmo, h);
			// HIS SHOULDER: a palm of room round the top of his chest, any hand, each time it comes there
			Vector3 t = level.Vec3Diff(chest, at);
			double off = (t.x, t.y, t.z * ps).Length();
			if (off < 12.5 && !on[h]) { on[h] = true; RSQGA_Buzzer.Start(pmo, h, 0.5, 4); EventHandler.SendNetworkEvent("rsqgacomp_touch"); }
			else if (off > 19) on[h] = false;

			if (!shut[h]) { raised[h] = pointed[h] = 0; spent[h] = false; continue; }
			if (spent[h] || on[h] || !Bare(pmo.player, h)) continue;
			Vector3 r = at - (pmo.pos.xy, pmo.player.viewz);
			double ahead = r.x * cos(pmo.angle) + r.y * sin(pmo.angle), flat = r.xy.Length(), tall = r.z * ps;
			double yaw, pit;
			[yaw, pit] = RSQGA_Geo.Aim(pmo, h);
			bool steady = abs(Actor.DeltaAngle(yaw, wasYaw[h])) < 2.5 && abs(pit - wasPit[h]) < 2.5;
			wasYaw[h] = yaw; wasPit[h] = pit;
			// A FIST UP: over the eyes and before them, so it is no reach over the shoulder
			raised[h] = (tall > 3.5 && ahead > 3 && flat < 18) ? raised[h] + 1 : 0;
			if (raised[h] >= HOLDFOR) { spent[h] = true; RSQGA_Buzzer.Start(pmo, h, 0.6, 5); EventHandler.SendNetworkEvent("rsqgacomp_hold"); continue; }
			// AN ARM OUT, and still
			pointed[h] = (steady && ahead > 15 && flat > 18 && tall < 5 && tall > -18) ? pointed[h] + 1 : 0;
			if (pointed[h] < HOLDFOR) continue;
			FLineTraceData tr;
			if (!RSQGA_Geo.Trace(pmo, at, yaw, pit, 1600, 0, tr) || tr.HitType == TRACE_HitNone || tr.Distance < 60) { pointed[h] = 0; continue; }
			spent[h] = true;
			Vector3 to = tr.HitLocation;
			if (tr.HitType == TRACE_HitActor && tr.HitActor) to = tr.HitActor.pos + (0, 0, tr.HitActor.height * 0.5);
			RSQGA_Buzzer.Start(pmo, h, 0.6, 5);
			EventHandler.SendNetworkEvent("rsqgacomp_go", int(to.x * 8), int(to.y * 8), int(to.z * 8));
		}
	}

	override void NetworkProcess(ConsoleEvent e)
	{
		if (e.IsManual || e.Name.IndexOf("rsqgacomp_") != 0) return;
		int n = e.Player;
		if (n < 0 || n >= MAXPLAYERS || !playeringame[n]) return;
		if (e.Name == "rsqgacomp_grip") { if (n == consoleplayer && e.Args[0] >= 0 && e.Args[0] < 2) shut[e.Args[0]] = e.Args[1] != 0; return; }
		let him = Him(n);
		let pmo = players[n].mo;
		if (!him || !pmo || pmo.health <= 0) return;
		if (e.Name == "rsqgacomp_hold") him.Hold();
		else if (e.Name == "rsqgacomp_touch") { if (him.Distance3D(pmo) < 160) him.Touched(pmo); }
		else if (e.Name == "rsqgacomp_go") him.Send((e.Args[0], e.Args[1], e.Args[2]) / 8.0);
	}
}
