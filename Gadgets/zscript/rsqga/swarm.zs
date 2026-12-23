// RSQ Gadgets -- SWARMERS (Mor'ladim's; owner 2026-12-23 00:50: "swarmers is good"). Throw the ball: it stops in the air and opens, and eight razor mites
// go for the monsters round it for six seconds. Then they fly back in, it shuts, and it comes back to you: put your hand to it to catch it, or it drops
// at your feet. Ten seconds and it can be thrown again. There is only the one ball, and it is never used up.
class RSQGA_SwarmOut : RSQGA_Out
{
	const MITES = 8;
	const HUNT = 210;
	enum EPhase { PH_AIR, PH_OPEN, PH_HOME, PH_WAIT, PH_LIE };
	int phase, since, homed;
	Array<Actor> prey;
	Array<RSQGA_Mite> mites;		// its eight, for the shock that charges them (RSQGA_Handler.Charge)

	Default
	{
		Radius 6; Height 8;
		+MISSILE +DROPOFF +BOUNCEONACTORS +ALLOWBOUNCEONACTORS +CANBOUNCEWATER;
		BounceType "Doom"; BounceFactor 0.4; WallBounceFactor 0.4; BounceSound "rsqga/clank";
	}
	override class<RSQGA_Tool> Tool() { return "RSQGA_Swarmers"; }
	override bool MayTake() { return phase >= PH_WAIT || (phase == PH_HOME && homed >= MITES); }
	void Go(int p) { phase = p; since = 0; }
	bool Coming() { return phase == PH_WAIT || (phase == PH_HOME && homed >= MITES); }

	override void InAir() { if (age >= 13) Burst(); }
	override void Landed() { if (phase == PH_AIR) { SetOrigin(pos + (0, 0, 30), true); Burst(); } }

	void Burst()
	{
		flying = false; bMissile = false; bNoGravity = true; vel = (0, 0, 0);
		if (pos.z < floorz + 24) SetOrigin((pos.x, pos.y, min(floorz + 24, ceilingz - 12)), true);
		Go(PH_OPEN);
		let hh = RSQGA_Handler.Get();
		if (hh) hh.swarms.Push(self);
		A_StartSound("rsqga/burst", CHAN_BODY);
		Ring(0xFF5040, 16, 5, 0, 5);
		GoHunt();
		for (int i = 0; i < MITES; i++)
		{
			let m = RSQGA_Mite(Spawn("RSQGA_Mite", pos, NO_REPLACE));
			if (!m) { homed++; continue; }
			m.ball = self; m.target = target; m.no = i;
			mites.Push(m);
			double a = 360.0 * i / MITES;
			m.vel = (cos(a) * 9, sin(a) * 9, frandom[RSQGA_Shot](1, 6));
		}
	}
	void GoHunt()
	{
		prey.Clear();
		let it = BlockThingsIterator.Create(self, 700);
		while (it.Next()) if (Hostile(it.thing) && Sees(it.thing, 700)) { prey.Push(it.thing); if (prey.Size() >= 16) break; }
	}

	override void Work()
	{
		since++;
		frame = phase == PH_OPEN ? min(since / 2, 3) : (phase == PH_HOME && homed < MITES) ? 3 : phase == PH_LIE ? 0 : 4;
		if (phase == PH_OPEN)
		{
			angle += 9;
			if (since % 12 == 0) GoHunt();
			if (since >= HUNT || (since > 35 && prey.Size() == 0)) { Go(PH_HOME); A_StartSound("rsqga/mites", CHAN_VOICE); }
			return;
		}
		if (phase == PH_HOME)
		{
			if (homed < MITES) { if (since > 70) homed = MITES; angle += 9; if (homed >= MITES) { since = 0; A_StartSound("rsqga/clank", CHAN_BODY); } return; }
			// shut, and home to its owner, through whatever is between
			if (!target || target.health <= 0) { Drop(); return; }
			if (since == 1) { A_StartSound("rsqga/leap", CHAN_BODY, 0, 0.6); bNoClip = true; }
			Vector3 d = level.Vec3Diff(pos, target.pos + (cos(target.angle) * 26, sin(target.angle) * 26, target.height * 0.72));
			double l = d.Length();
			if (l < 14) { vel = (0, 0, 0); Go(PH_WAIT); return; }
			vel = d / l * min(l * 0.3 + 2, 22);
			angle += 20;
			if (since > 350) Drop();
			return;
		}
		if (phase == PH_WAIT)
		{
			// before you for a second and a half: the hand that comes to it has it (hand.zs)
			if (!target || since > 52) { Drop(); return; }
			Vector3 d = level.Vec3Diff(pos, target.pos + (cos(target.angle) * 26, sin(target.angle) * 26, target.height * 0.72));
			vel = d * 0.3;
			return;
		}
		// at your feet: it is yours again as soon as you stand by it
		if (since > 25 && (since & 7) == 0 && target && target.health > 0 && Distance2D(target) < 56 && abs(target.pos.z - pos.z) < 60) Take(target);
	}
	void Drop() { bNoClip = false; bNoGravity = false; vel = (0, 0, 0); if (target) SetOrigin((pos.x, pos.y, max(pos.z, floorz)), true); Go(PH_LIE); }
	override void OnDestroy()
	{
		let w = target ? RSQGA_Swarmers(target.FindInventory("RSQGA_Swarmers")) : null;
		if (w) w.readyAt = level.maptime + RSQGA_Swarmers.RECHARGE;
		Super.OnDestroy();
	}
	States { Spawn: QGAB A -1; Stop; Frames: QGAB ABCDE 0; Stop; }
}

// a razor mite: it flies itself, touching nothing but what it bites
class RSQGA_Mite : Actor
{
	RSQGA_SwarmOut ball;
	int no, biteAt, turnAt;
	int chargedTill;			// MITES CARRY THE SHOCK (owner 2026-12-23): it flew by a shock head's arc, and until this tic its bite shocks too
	Actor prey;
	Default { Radius 3; Height 4; +NOINTERACTION +NOBLOCKMAP +DONTSPLASH +BRIGHT +INTERPOLATEANGLES; Obituary "%o was cut to ribbons by %k's swarmers."; }
	States { Spawn: QGAO A -1; Stop; }
	override void Tick()
	{
		Super.Tick();
		if (bDestroyed || IsFrozen()) return;
		if (!ball || ball.bDestroyed || GetAge() > 420) { Destroy(); return; }
		roll += 47;
		if (level.maptime < chargedTill && ((level.maptime + no) & 3) == 0) A_SpawnParticle(0xBFE8FF, SPF_FULLBRIGHT, 5, 3, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1.0, -1, -0.4);
		bool home = ball.phase != RSQGA_SwarmOut.PH_OPEN;
		if (home) prey = null;
		else if (!prey || prey.health <= 0 || level.maptime >= turnAt)
		{
			turnAt = level.maptime + 20 + no;
			prey = ball.prey.Size() ? ball.prey[(no + GetAge() / 20) % ball.prey.Size()] : null;
		}
		Vector3 to = ball.pos + (0, 0, 4);
		if (prey) to = prey.pos + (0, 0, prey.height * (0.35 + 0.06 * no));
		else if (!home) to = ball.pos + (cos(GetAge() * 11 + no * 45) * 34, sin(GetAge() * 11 + no * 45) * 34, 10);
		Vector3 d = level.Vec3Diff(pos, to);
		double l = max(d.Length(), 0.1);
		vel = vel * 0.82 + d / l * (home ? 5.0 : 3.6) + (frandom[RSQGA_Shot](-1, 1), frandom[RSQGA_Shot](-1, 1), frandom[RSQGA_Shot](-1, 1));
		if (home && l < 20) { ball.homed++; Destroy(); return; }
		angle = VectorAngle(vel.x, vel.y); pitch = -atan2(vel.z, max(vel.xy.Length(), 0.1));
		if ((GetAge() + no * 5) % 40 == 0) A_StartSound("rsqga/mites", CHAN_BODY, 0, 0.25, ATTN_IDLE);
		if (!prey || l > prey.radius + 10 || level.maptime < biteAt) return;
		biteAt = level.maptime + 12;
		let m = prey;
		int dmg = random[RSQGA_Shot](2, 5);
		if (!m.bNOBLOOD && !m.bINVULNERABLE) m.SpawnBlood(pos, angle + 180, dmg);
		A_StartSound("rsqga/slice", CHAN_BODY, 0, 0.5);
		m.DamageMobj(self, target, dmg, 'None', DMG_THRUSTLESS, angle);
		if (level.maptime < chargedTill && m && m.health > 0)
		{
			// the shock's last jump (14) and its stop, and a spark where it bit
			m.DamageMobj(self, target, 14, 'Electric', DMG_THRUSTLESS, angle);
			RSQGA_SentryOut.Stun(m);
			for (int k = 0; k < 6; k++) A_SpawnParticle((k & 1) ? 0xBFE8FF : 0x5AA0FF, SPF_FULLBRIGHT, 7, 5, 0, frandom[RSQGA_Fx](-6, 6), frandom[RSQGA_Fx](-6, 6), frandom[RSQGA_Fx](-6, 6), 0, 0, 0, 0, 0, 0, 1.0, -1, -0.5);
		}
		vel = (cos(angle + 150 + no * 8) * 8, sin(angle + 150 + no * 8) * 8, 3);		// off it, and round again
	}
}
