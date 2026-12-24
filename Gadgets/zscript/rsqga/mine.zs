// RSQ Gadgets -- THE SPRING MINE (Mor'ladim's). 2026-12-24, THE REBUILD (owner: "Mines stick where pressed", "Thrown mines stick too"): press it to a
// floor, a wall or a ceiling, or throw it and it stays on the first thing it hits, A MONSTER INCLUDED (a second, and the monster is the bomb). It lies
// still a second, then its light goes red and it waits. A monster within reach and it jumps off its spring, away from what it is on, and goes off. A shot
// at it, from anyone, sets it off; so does another mine's blast, a sentry's flame, and your alt fire (weapon.zs). A grip on it takes it back.
class RSQGA_MineOut : RSQGA_Out
{
	const ARM = 40;
	const NEAR = 84.0;
	const FUSE = 35;				// on a monster
	const BLAST = 130;
	const BLAST_REACH = 185.0;
	int leap;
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
	override String Skins() { return "III-"; }
	override bool MayTake() { return leap == 0 && offAt == 0 && !rider; }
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
	// onto a floor (0), a wall (1) or a ceiling (2): its spring points off it. The mesh lies along its own up, so its pitch is 90 less the way's height
	void Mount(Vector3 at, int on, Vector3 n)
	{
		flying = false; age = 0; vel = (0, 0, 0); wasFlung = false; away = n; stuck = on > 0;
		bNoGravity = stuck;
		if (on == 1) { A_SetSize(6, 1); SetOrigin(at + n * 1.5, false); angle = VectorAngle(n.x, n.y); pitch = 90; }
		else if (on == 2) { A_SetSize(6, 1); SetOrigin(at + (0, 0, -1.2), false); pitch = 180; }
		else { A_SetSize(6, 6); SetOrigin(at, false); pitch = 0; }
		Landed();
	}
	void Ride(Actor m, Vector3 at)
	{
		flying = false; age = 0; vel = (0, 0, 0); bNoGravity = true; rider = m;
		Vector3 d = level.Vec3Diff(m.pos, at);
		rideYaw = DeltaAngle(m.angle, VectorAngle(d.x, d.y)); rideOut = max(d.xy.Length(), 2); rideUp = clamp(d.z, 4, max(m.height, 5.0));
		pitch = 90; frame = 1;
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

	override void Work()
	{
		if (rider)
		{
			if (rider.bDestroyed || rider.health <= 0 || age > FUSE) { rider = null; Bang(); return; }
			double a = rider.angle + rideYaw;
			SetOrigin(rider.pos + (cos(a) * rideOut, sin(a) * rideOut, rideUp), true);
			angle = a;
			frame = (age & 7) < 4 ? 1 : 0;
			if (age % 9 == 0) A_StartSound("rsqga/ping", CHAN_VOICE, 0, 0.8, ATTN_NORM, 1.0 + 0.02 * age);
			return;
		}
		if (offAt > 0 && level.maptime >= offAt) { Bang(); return; }
		if (leap > 0)			// C-H: its dome is on the way up (one model; gadgets.py `mine`)
		{
			leap++;
			frame = min(2 + leap / 2, 7);
			if (leap >= 13) Bang();
			return;
		}
		if (age == ARM) { A_StartSound("rsqga/ready", CHAN_BODY); frame = 1; }
		if (((age + int(pos.x)) & 7) != 0) return;
		// what it is on has moved from under it (a door): it falls
		if (stuck)
		{
			FLineTraceData tr;
			if (!RSQGA_Geo.Trace(self, pos + away * 2, VectorAngle(-away.x, -away.y), away.z < -0.5 ? -90 : 0, 8, TRF_THRUACTORS, tr))
			{
				stuck = false; bNoGravity = false; pitch = 0; away = (0, 0, 1); bShootable = false; flying = true; vel = (0, 0, -0.1);
				return;
			}
		}
		if (age <= ARM) return;
		frame = (age & 31) < 24 ? 1 : 0;		// it blinks
		if (!Nearest(NEAR)) return;
		leap = 1; frame = 2;
		A_StartSound("rsqga/leap", CHAN_BODY);
	}
	States { Spawn: QGAM A -1; Stop; Frames: QGAM ABCDEFGH 0; Stop; }
}
