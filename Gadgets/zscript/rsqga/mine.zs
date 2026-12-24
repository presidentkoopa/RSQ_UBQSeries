// RSQ Gadgets -- THE MINES. 2026-12-24 there are four of them, each for something else (owner: "Since we can throw monsters, these can all have seperate
// uses"), and they share this: pressed to a floor, a wall or a ceiling, or thrown, it stays on the first thing it hits, A MONSTER INCLUDED. A shot at it, from
// anyone, sets it off; so does another mine's blast, a sentry's flame, and your alt fire (weapon.zs). A grip on it takes it back.
//   RSQGA_MineOut       THE WALL CHARGE. It wakes in a second, or at once with its ring pulled; it goes when they pass. On a monster it goes in a second
//   RSQGA_MineOutArms   THE CLAMP MINE. Its arms close on a monster, thrown at him or lying where he walks, and hold. It goes when you say so, when he dies,
//                       and when he HITS SOMETHING HARD: throw him (any mod that can: RSQ Distance Grab does)
//                       Its arms pulled open in the hand (cocked), it jumps at them from three metres
//   RSQGA_MineOutTrip   THE LASER MINE. (Its battery pushed in: twice as far, half as long.) A beam off what it is on, 320 units at most, for 45 seconds ("the laser mine sheouldn't go forever")
//   RSQGA_MineOutBall   THE HAZARD BALL. It rolls after them and goes off by itself
class RSQGA_MineOut : RSQGA_Out
{
	const ARM = 40;
	const NEAR = 84.0;
	const FUSE = 35;				// on a monster
	const BLAST = 130;
	const BLAST_REACH = 185.0;
	bool hot;						// the wall charge's ring was pulled: no waiting
	int offAt;						// it has been set off: this tic of the map it goes
	bool cooked;
	bool stuck;						// on a wall or a ceiling
	Vector3 away;					// ... and the way off it
	Actor rider;					// on this monster
	double rideYaw, rideOut, rideUp;
	RSQGA_SentryOut cookBy;
	Default
	{
		Radius 6; Height 6; Health 1;
		+DROPOFF +NOTAUTOAIMED +NOTARGETSWITCH +NOBLOOD +NOICEDEATH
		Obituary "%o stepped on %k's spring mine.";
	}
	override class<RSQGA_Tool> Tool() { return "RSQGA_Mine"; }
	virtual int PoseAt() { return 0; }				// its first letter in the pose it is in: unlit, and the next one lit
	virtual int WakeTics() { return hot ? 1 : ARM; }
	override String Skins() { return "4---4-"; }
	override bool MayTake() { return offAt == 0 && !rider; }
	override void Begin(int had) { away = (0, 0, 1); }
	override void Flung() { A_SetSize(3, 3); Stick(); }
	override void Landed() { flying = false; bShootable = true; A_StartSound("rsqga/arm", CHAN_BODY); }

	// where its next step ends: on something? then it stays there
	override void InAir() { Stick(); }
	bool Stick()
	{
		if (!flying) return false;
		double l = vel.Length();
		if (l < 0.01) return false;
		FLineTraceData tr;
		double yaw = VectorAngle(vel.x, vel.y), pit = -atan2(vel.z, vel.xy.Length());
		if (!RSQGA_Geo.Trace(self, pos, yaw, pit, l * 1.1 + 4, 0, tr)) return false;
		if (tr.HitType == TRACE_HitActor)
		{
			let m = tr.HitActor;
			if (Hostile(m)) { Ride(m, tr.HitLocation); return true; }
			if (m is "RSQGA_CarOut") return false;		// (the car looks for what falls on its roof: car.zs)
			if (!RSQGA_Geo.Trace(self, pos, yaw, pit, l * 1.1 + 4, TRF_THRUACTORS, tr)) return false;
		}
		int on; Vector3 n;
		[on, n] = RSQGA_Geo.Face(tr);
		if (on < 0) return false;
		// a pad that is half of a door: through it, not onto it (owner 2026-12-23: "Gadgets go through the pad door")
		let h = RSQGA_Handler.Get();
		if (h && on == 0) for (int i = 0; i < h.outs.Size(); i++)
		{
			let p = RSQGA_PadOut(h.outs[i]);
			if (p && p.Paired() && !p.Came(self) && p.Distance2D(self) < p.radius + l) { p.Pass(self); return false; }
		}
		Mount(tr.HitLocation, on, n);
		return true;
	}
	// onto a floor (0), a wall (1) or a ceiling (2): its spring points off it. The mesh lies along its own up
	void Mount(Vector3 at, int on, Vector3 n)
	{
		flying = false; age = 0; vel = (0, 0, 0); wasFlung = false; away = n; stuck = on > 0;
		bNoGravity = stuck;
		if (on == 1) { A_SetSize(6, 1); SetOrigin(at + n * 1.5, false); angle = VectorAngle(n.x, n.y); pitch = 90; }
		else if (on == 2) { A_SetSize(6, 1); SetOrigin(at + (0, 0, -1.2), false); pitch = 180; }
		else { A_SetSize(6, 6); SetOrigin(at, false); pitch = 0; }
		Landed();
		if (hot) A_StartSound("rsqga/ready", CHAN_VOICE);
	}
	virtual void Ride(Actor m, Vector3 at)
	{
		flying = false; age = 0; vel = (0, 0, 0); bNoGravity = true; rider = m;
		Vector3 d = level.Vec3Diff(m.pos, at);
		rideYaw = DeltaAngle(m.angle, VectorAngle(d.x, d.y)); rideOut = max(d.xy.Length(), 2); rideUp = clamp(d.z, 4, max(m.height, 5.0));
		pitch = 90; frame = 1 + PoseAt();
		away = (0, 0, 0);
		A_StartSound("rsqga/arm", CHAN_BODY);
		RSQGA_Buzzer.Start(target, 0, 0.3, 3); RSQGA_Buzzer.Start(target, 1, 0.3, 3);
	}

	// FLAME SETS THINGS OFF BIGGER (owner 2026-12-23): caught in a sentry's flame it goes up at once, half as much again
	void Cook(RSQGA_SentryOut by) { cooked = true; cookBy = by; SetOff(1); }
	void SetOff(int wait) { if (!spent && offAt == 0) offAt = level.maptime + max(wait, 1); }
	void Bang()
	{
		Vector3 at = pos + away * 30;
		if (!level.IsPointInLevel(at)) at = pos + away * 4;
		double k = cooked ? 1.5 : 1.0;
		RSQGA_Boom.Go(self, at, target, int(BLAST * k), BLAST_REACH * k, 1.3 * k, cookBy, cooked ? 2 : 0);		// (cooked off, it burns as an incendiary does)
		Ring(0xFFB050, 24, 9 * k, 30 * away.z, 6);
		spent = true;
		Destroy();
	}
	override int DamageMobj(Actor inflictor, Actor source, int damage, Name mod, int flags, double angle) { if (!flying && damage > 0) SetOff(2); return 0; }

	// it stays with the monster it is on
	void Carried()
	{
		double a = rider.angle + rideYaw;
		SetOrigin(rider.pos + (cos(a) * rideOut, sin(a) * rideOut, rideUp), true);
		angle = a;
	}
	virtual void Riding()
	{
		if (age > FUSE) { rider = null; Bang(); return; }
		Carried();
		frame = ((age & 7) < 4 ? 1 : 0) + PoseAt();
		if (age % 9 == 0) A_StartSound("rsqga/ping", CHAN_VOICE, 0, 0.8, ATTN_NORM, 1.0 + 0.02 * age);
	}
	virtual void Awake() { A_StartSound("rsqga/ready", CHAN_BODY); frame = 1 + PoseAt(); }
	// what it waits for, asked every 8 tics
	virtual void Watchful()
	{
		frame = ((age & 31) < 24 ? 1 : 0) + PoseAt();		// it blinks
		if (!Nearest(NEAR)) return;
		A_StartSound("rsqga/leap", CHAN_BODY);
		SetOff(5); frame = 1 + PoseAt();
	}
	virtual void EachTic() {}

	override void Work()
	{
		if (offAt > 0 && level.maptime >= offAt) { Bang(); return; }
		if (rider)
		{
			if (rider.bDestroyed || rider.health <= 0) { rider = null; Bang(); return; }
			Riding();
			return;
		}
		if (age == WakeTics()) Awake();
		if (age >= WakeTics()) { EachTic(); if (bDestroyed) return; }
		if (((age + int(pos.x)) & 7) != 0) return;
		// what it is on has moved from under it (a door): it falls
		if (stuck && !onCar)
		{
			FLineTraceData tr;
			if (!RSQGA_Geo.Trace(self, pos + away * 2, VectorAngle(-away.x, -away.y), away.z < -0.5 ? -90 : 0, 8, TRF_THRUACTORS, tr))
			{
				stuck = false; bNoGravity = false; pitch = 0; away = (0, 0, 1); bShootable = false; flying = true; vel = (0, 0, -0.1);
				return;
			}
		}
		if (age > WakeTics() && offAt == 0) Watchful();
	}
	States { Spawn: QGAM A -1; Stop; Frames: QGAM AB 0; Stop; }
}

class RSQGA_MineOutArms : RSQGA_MineOut
{
	const GRAB = 58.0;
	const JUMP = 110.0;				// cocked, it goes for them from here (three metres; Claude's number)
	bool sprung;					// its arms were pulled open in the hand
	void Spring() { sprung = true; frame = (frame & 1) + PoseAt(); }
	override int PoseAt() { return rider ? 4 : sprung ? 2 : 0; }		// A flat, C cocked, E shut on a monster
	double wasFast;					// how fast its monster went, a moment ago
	Default { Obituary "%o was wearing %k's clamp mine."; }
	override class<RSQGA_Tool> Tool() { return "RSQGA_MineArms"; }
	override String Skins() { return "5-"; }
	override void Ride(Actor m, Vector3 at)
	{
		Super.Ride(m, at);
		wasFast = 0;
		A_StartSound("rsqga/clank", CHAN_AUTO, CHANF_OVERLAP, 1.0, ATTN_NORM, 0.8);
	}
	// no clock: it holds on. He was flying and he has stopped: that was a wall, a floor or another of them
	override void Riding()
	{
		double v = rider.vel.Length();
		if (wasFast > 14 && v < wasFast * 0.45) { rider = null; cooked = true; Bang(); return; }
		wasFast = max(v, wasFast * 0.8);
		Carried();
		frame = ((age & 31) < 8 ? 1 : 0) + PoseAt();
		if (age % 70 == 0) A_StartSound("rsqga/ping", CHAN_VOICE, 0, 0.4, ATTN_IDLE);
	}
	override void Watchful()
	{
		frame = ((age & 63) < 8 ? 1 : 0) + PoseAt();
		let m = Nearest(sprung ? JUMP : GRAB);
		if (!m) return;
		A_StartSound("rsqga/leap", CHAN_BODY);
		stuck = false;
		Ride(m, m.pos + (cos(m.AngleTo(self)) * m.radius * 0.8, sin(m.AngleTo(self)) * m.radius * 0.8, m.height * 0.6));
	}
	States { Spawn: QGM2 A -1; Stop; Frames: QGM2 ABCDEF 0; Stop; }
}

class RSQGA_MineOutTrip : RSQGA_MineOut
{
	const FAR = 320.0;				// nine metres
	const FULL_FAR = 640.0;			// its battery pushed home: twice that, and it drains twice as fast (Claude's numbers)
	bool fullOn;
	void FullPower() { fullOn = true; frame = (frame & 1) + PoseAt(); }
	override int PoseAt() { return fullOn ? 2 : 0; }		// A the battery out, C pushed in
	const LIFE = 45 * TICRATE;
	int left;						// of its battery
	Array<Actor> beam;
	Default { Obituary "%o walked into %k's laser mine."; }
	override class<RSQGA_Tool> Tool() { return "RSQGA_MineTrip"; }
	override String Skins() { return "6-66"; }
	override int Kept() { return left; }
	override void Begin(int had) { Super.Begin(had); left = had > 0 ? min(had, LIFE) : LIFE; }
	override void Awake() { Super.Awake(); A_StartSound("rsqga/beamon", CHAN_VOICE, 0, 0.5, ATTN_NORM, 1.5); A_StartSound("rsqga/beamhum", CHAN_6, CHANF_LOOPING, 0.35, ATTN_STATIC, 1.6); }
	override void Watchful() {}
	override void EachTic()
	{
		if (left <= 0 || offAt > 0) return;
		left -= fullOn ? 2 : 1;
		if (left <= 0)
		{
			// the battery is flat: it lies there, and a shot or the detonator still sets it off
			left = 0; Dark(); frame = PoseAt();
			A_StopSound(CHAN_6); A_StartSound("rsqga/beamoff", CHAN_VOICE, 0, 0.5, ATTN_NORM, 1.5);
			return;
		}
		if ((age & 1) != 0) return;
		FLineTraceData tr;
		double yaw = VectorAngle(away.x, away.y), pit = away.z > 0.5 ? -90 : away.z < -0.5 ? 90 : 0;
		Vector3 at = pos + away * 5;
		double most = fullOn ? FULL_FAR : FAR;
		int pieces = fullOn ? 20 : 10;
		bool hit = RSQGA_Geo.Trace(self, at, yaw, pit, most, 0, tr);
		if (hit && tr.HitType == TRACE_HitActor && Hostile(tr.HitActor))
		{
			A_StartSound("rsqga/leap", CHAN_BODY);
			SetOff(2);
			return;
		}
		// one of yours, or a barrel, stands in it: it shines on past him
		if (hit && tr.HitType == TRACE_HitActor) hit = RSQGA_Geo.Trace(self, at, yaw, pit, most, TRF_THRUACTORS, tr);
		double l = hit ? tr.Distance : most;
		bool on = left > 5 * TICRATE || (left & 7) < 5;		// its last five seconds it flickers
		int n = on ? clamp(int(ceil(l / 32)), 1, pieces) : 0;
		for (int i = 0; i < pieces; i++)
		{
			let b = i < beam.Size() ? beam[i] : null;
			if (i >= n) { if (b) b.bInvisible = true; continue; }
			if (!b) { b = Spawn("RSQGA_Beam", at, NO_REPLACE); if (i < beam.Size()) beam[i] = b; else beam.Push(b); if (!b) continue; }
			Vector3 w = at + away * min(i * 32.0, max(l - 32, 0.0));
			b.bInvisible = false;
			if (b.pos != w) b.SetOrigin(w, false);
			b.angle = yaw; b.pitch = pit;
		}
		if ((age & 31) == 0) frame = 1 + PoseAt();
	}
	void Dark() { for (int i = 0; i < beam.Size(); i++) if (beam[i]) beam[i].Destroy(); beam.Clear(); }
	override void OnDestroy() { Dark(); Super.OnDestroy(); }
	States { Spawn: QGM3 A -1; Stop; Frames: QGM3 ABCD 0; Stop; }
}
// 32 units of the beam
class RSQGA_Beam : Actor
{
	Default { RenderStyle "Add"; Alpha 0.7; +NOINTERACTION +NOBLOCKMAP +DONTSPLASH +BRIGHT }
	States { Spawn: QGMB A -1; Stop; }
}

class RSQGA_MineOutBall : RSQGA_MineOut
{
	const LIVES = 9 * TICRATE;
	const EYES = 900.0;
	const PACE = 11.0;
	Actor prey;
	double rolled;
	Default
	{
		Radius 5; Height 8;
		+MISSILE +BOUNCEONACTORS +ALLOWBOUNCEONACTORS +CANBOUNCEWATER;
		BounceType "Doom"; BounceFactor 0.55; WallBounceFactor 0.6; BounceSound "rsqga/clank";
		Obituary "%o was run down by %k's hazard ball.";
	}
	override class<RSQGA_Tool> Tool() { return "RSQGA_MineBall"; }
	override String Skins() { return "77-"; }
	override int WakeTics() { return 12; }
	override void Flung() { A_SetSize(5, 8); }
	override void InAir() { Roll(); if (age > 10 && Nearest(44)) { flying = false; bMissile = false; Bang(); } }
	override void Awake() { Super.Awake(); bShootable = true; }
	override void Watchful()
	{
		if (!prey || !Hostile(prey) || !Sees(prey, EYES)) prey = Nearest(EYES);
		if (Nearest(46)) { SetOff(1); return; }
	}
	override void EachTic()
	{
		frame = (age & (age > LIVES - 70 ? 3 : 15)) < (age > LIVES - 70 ? 2 : 10) ? 1 : 0;
		if (age % (age > LIVES - 70 ? 8 : 35) == 0) A_StartSound("rsqga/ping", CHAN_VOICE, 0, 0.7, ATTN_NORM, 1.3);
		if (age > LIVES) { SetOff(1); return; }
		if (onCar) return;
		if (prey && pos.z <= floorz + 1)
		{
			// its own weight thrown towards them: it gathers way, and overshoots
			Vector2 d = level.Vec2Diff(pos.xy, prey.pos.xy);
			double l = d.Length();
			if (l > 1) vel.xy += d / l * 0.9;
		}
		double v = vel.xy.Length();
		if (v > PACE) vel.xy = vel.xy * (PACE / v);
		Roll();
	}
	void Roll()
	{
		double v = vel.xy.Length();
		if (v < 0.1) return;
		angle = VectorAngle(vel.x, vel.y);
		rolled += v * 11.5;				// 5 across: 360 degrees in 31 units
		pitch = rolled % 360.0;
	}
	States { Spawn: QGM4 A -1; Stop; Frames: QGM4 AB 0; Stop; }
}
