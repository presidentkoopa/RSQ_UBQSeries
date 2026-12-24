// RSQ Gadgets -- SWARMERS (Mor'ladim's; owner 2026-12-23 00:50: "swarmers is good"). 2026-12-24, THE REBUILD ("Every throw uses one"): throw the ball: it
// stops in the air and opens, and eight stingers go for the monsters round it for six seconds. POINT, and they go where you point: at a monster, all
// eight on that one; at a place, there. When their time is up each dives into the nearest thing alive and bursts, and the ball burns away.
class RSQGA_SwarmOut : RSQGA_Out
{
	const MITES = 8;
	const HUNT = 210;
	const FAR_OFF = 900.0;			// how far from the ball they will go
	enum EPhase { PH_AIR, PH_OPEN, PH_HOME, PH_WAIT };		// PH_HOME: the last dive
	int phase, since;
	Array<Actor> prey;
	Array<RSQGA_Mite> brood;		// its eight, for the shock that charges them (RSQGA_Handler.Charge)
	Vector3 leadAt; int leadTill; Actor leadOn;		// where the hand points

	Default
	{
		Radius 6; Height 8;
		+MISSILE +DROPOFF +BOUNCEONACTORS +ALLOWBOUNCEONACTORS +CANBOUNCEWATER;
		BounceType "Doom"; BounceFactor 0.4; WallBounceFactor 0.4; BounceSound "rsqga/clank";
	}
	override class<RSQGA_Tool> Tool() { return "RSQGA_Swarmers"; }
	override String Skins() { return "T-T"; }
	override bool MayTake() { return false; }
	void Go(int p) { phase = p; since = 0; }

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
		let lk = RSQGA_CvKeep.Find("rsqga_swarm_look");
		int razor = lk && lk.GetInt() == 1;
		for (int i = 0; i < MITES; i++)
		{
			let m = RSQGA_Mite(Spawn("RSQGA_Mite", pos, NO_REPLACE));
			if (!m) continue;
			m.ball = self; m.target = target; m.no = i;
			m.frame = razor;
			brood.Push(m);
			double a = 360.0 * i / MITES;
			m.vel = (cos(a) * 9, sin(a) * 9, frandom[RSQGA_Shot](1, 6));
		}
	}
	// the hand's word (hand.zs, several times a second while it points): at a monster, or at a place
	void Lead(Vector3 at)
	{
		if (phase != PH_OPEN || level.Vec3Diff(pos, at).Length() > FAR_OFF) return;
		leadAt = at; leadTill = level.maptime + 20;
		Actor was = leadOn;
		leadOn = null;
		double best = 90;
		let it = BlockThingsIterator.CreateFromPos(at.x, at.y, at.z - 64, 128, 96, false);
		while (it.Next())
		{
			let m = it.thing;
			if (!Hostile(m)) continue;
			double d = max(0, level.Vec3Diff(at, m.pos + (0, 0, m.height * 0.5)).Length() - m.radius);
			if (d < best) { best = d; leadOn = m; }
		}
		if (leadOn && leadOn != was) { A_StartSound("rsqga/mites", CHAN_VOICE); RSQGA_Buzzer.Start(target, 0, 0.25, 2); }
	}
	bool Led() { return level.maptime < leadTill; }
	void GoHunt()
	{
		prey.Clear();
		let it = BlockThingsIterator.Create(self, 700);
		while (it.Next()) if (Hostile(it.thing) && Sees(it.thing, 700)) { prey.Push(it.thing); if (prey.Size() >= 16) break; }
	}

	override void Work()
	{
		since++;
		angle += 9;
		if (phase == PH_OPEN)
		{
			if (since % 12 == 0) GoHunt();
			if (since >= HUNT) { GoHunt(); Go(PH_HOME); A_StartSound("rsqga/mites", CHAN_VOICE); }
			return;
		}
		int living = 0;
		for (int i = 0; i < brood.Size(); i++) if (brood[i]) living++;
		if (living == 0 || since > 60) BurnAway();
	}
	States { Spawn: QGAB A -1; Stop; Frames: QGAB A 0; Stop; }
}

// a razor mite: it flies itself, touching nothing but what it bites
class RSQGA_Mite : Actor
{
	const DIVE = 12;			// its last bite, over 40 units (Claude's number)
	RSQGA_SwarmOut ball;
	int no, biteAt, turnAt;
	int chargedTill;			// MITES CARRY THE SHOCK (owner 2026-12-23): it flew by a shock head's arc, and until this tic its bite shocks too
	bool looksHot;
	Actor prey;
	Default { Radius 3; Height 4; +NOINTERACTION +NOBLOCKMAP +DONTSPLASH +BRIGHT +INTERPOLATEANGLES; Obituary "%o was cut to ribbons by %k's swarmers."; }
	States { Spawn: QGAO A -1; Stop; Frames: QGAO AB 0; Stop; }		// A the stinger, B the old razor mite (rsqga_swarm_look)
	void Pop()
	{
		if (prey && prey.health > 0) prey.DamageMobj(self, target, DIVE, 'Explosive', DMG_THRUSTLESS, angle);
		for (int k = 0; k < 6; k++) A_SpawnParticle((k & 1) ? 0xFFE0A0 : 0xFF6030, SPF_FULLBRIGHT, 9, 4, 0, 0, 0, 0, frandom[RSQGA_Fx](-3, 3), frandom[RSQGA_Fx](-3, 3), frandom[RSQGA_Fx](-1, 3), 0, 0, -0.2, 1.0, -1, -0.3);
		A_StartSound("rsqga/slice", CHAN_AUTO, CHANF_OVERLAP, 0.6);
		Destroy();
	}
	override void Tick()
	{
		Super.Tick();
		if (bDestroyed || IsFrozen()) return;
		if (!ball || ball.bDestroyed || ball.spent || GetAge() > 420) { Pop(); return; }
		roll += frame == 1 ? 47 : 14;
		bool volt = level.maptime < chargedTill;
		if (volt != looksHot) { looksHot = volt; RSQGA_Looks.Wear(self, 0, frame == 1 ? "O" : "T-T", volt ? "V0" : ""); }
		if (volt && ((level.maptime + no) & 3) == 0) A_SpawnParticle(0xBFE8FF, SPF_FULLBRIGHT, 5, 3, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1.0, -1, -0.4);
		bool last = ball.phase != RSQGA_SwarmOut.PH_OPEN;
		if (!last && ball.Led())
		{
			prey = (ball.leadOn && ball.leadOn.health > 0) ? ball.leadOn : null;
			turnAt = 0;
		}
		else if (!prey || prey.health <= 0 || (!last && level.maptime >= turnAt))
		{
			turnAt = level.maptime + 20 + no;
			prey = ball.prey.Size() ? ball.prey[(no + GetAge() / 20) % ball.prey.Size()] : null;
			if (prey && prey.health <= 0) prey = null;
		}
		if (last && !prey) { Pop(); return; }
		Vector3 to = ball.Led() ? ball.leadAt : ball.pos;
		if (prey) to = prey.pos + (0, 0, prey.height * (0.35 + 0.06 * no));
		else to += (cos(GetAge() * 11 + no * 45) * 34, sin(GetAge() * 11 + no * 45) * 34, 10);
		Vector3 d = level.Vec3Diff(pos, to);
		double l = max(d.Length(), 0.1);
		vel = vel * 0.82 + d / l * (last ? 5.0 : 3.6) + (frandom[RSQGA_Shot](-1, 1), frandom[RSQGA_Shot](-1, 1), frandom[RSQGA_Shot](-1, 1));
		angle = VectorAngle(vel.x, vel.y); pitch = -atan2(vel.z, max(vel.xy.Length(), 0.1));
		if ((GetAge() + no * 5) % 40 == 0) A_StartSound("rsqga/mites", CHAN_BODY, 0, 0.25, ATTN_IDLE);
		if (!prey || l > prey.radius + 10) return;
		if (last) { Pop(); return; }
		if (level.maptime < biteAt) return;
		biteAt = level.maptime + 12;
		let m = prey;
		int dmg = random[RSQGA_Shot](2, 5);
		if (!m.bNOBLOOD && !m.bINVULNERABLE) m.SpawnBlood(pos, angle + 180, dmg);
		A_StartSound("rsqga/slice", CHAN_BODY, 0, 0.5);
		m.DamageMobj(self, target, dmg, 'None', DMG_THRUSTLESS, angle);
		if (volt && m && m.health > 0)
		{
			// the shock's last jump (14) and its stop, and a spark where it bit
			m.DamageMobj(self, target, 14, 'Electric', DMG_THRUSTLESS, angle);
			RSQGA_SentryOut.Stun(m);
			for (int k = 0; k < 6; k++) A_SpawnParticle((k & 1) ? 0xBFE8FF : 0x5AA0FF, SPF_FULLBRIGHT, 7, 5, 0, frandom[RSQGA_Fx](-6, 6), frandom[RSQGA_Fx](-6, 6), frandom[RSQGA_Fx](-6, 6), 0, 0, 0, 0, 0, 0, 1.0, -1, -0.5);
		}
		vel = (cos(angle + 150 + no * 8) * 8, sin(angle + 150 + no * 8) * 8, 3);		// off it, and round again
	}
}
