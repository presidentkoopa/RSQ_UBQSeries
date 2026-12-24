// RSQ Gadgets -- THE CAR (owner 2026-12-24: "B seems cool for a remote controlled car!!!!"; "Drive it in and blow it up, They chase it, Stick a mine on its
// roof, i could put a teleportin there, or a grenade, i dunno, it can take damage and blkow up buyt monsters don't really attack it, it's more of a curioity").
//   DRIVE     set it down or throw it; its remote is in the hand then. Put the OTHER HAND to the remote (hand.zs OTHER HAND): you stand still and the left
//             stick drives. Take that hand away and you walk again; the car rolls to a stop.
//   BLOW IT   the trigger, or alt fire. Shot to pieces, it goes up as well.
//   THE ROOF  what lands on it stays on it: any mine, the pads, the burner, a sentry, a grenade. One thing at a time. A mine of yours up there goes off with it.
//   THEM      those near who have nothing better to do come after it. They do not strike at it: they only want to know what it is.
class RSQGA_Car : RSQGA_Tool
{
	Default { -WEAPON.CHEATNOTWEAPON; Weapon.AmmoUse 0; Weapon.AmmoGive 0; RSQGA_Tool.Most 3; Inventory.Icon "QGAICCAR"; Inventory.PickupMessage "CAR BOMB"; Tag "Car Bomb - Both hands on the remote and you drive it. The trigger blows it up"; }
	override class<RSQGA_Out> OutClass() { return "RSQGA_CarOut"; }
	override int GhostNo() { return 4; }
	override double, double Room() { return 13, 12; }
	override bool Throws() { return true; }
	override bool Stays() { return true; }
	override bool Acts() { return StillOut(); }
	override void Act(PlayerPawn pmo) { let c = RSQGA_CarOut(outThing); if (c && StillOut()) { pmo.A_StartSound("rsqga/click", CHAN_AUTO, CHANF_OVERLAP); c.Blow(); } }
	override int HeldFrame() { return isOut ? 21 : 24; }
	override bool BothHands() { return isOut; }
	override void Both(PlayerPawn pmo, bool on)
	{
		let c = RSQGA_CarOut(outThing);
		if (!c || !StillOut()) return;
		if (on && !c.driven) pmo.A_StartSound("rsqga/click", CHAN_AUTO, CHANF_OVERLAP);
		c.driven = on;
	}
	// what it can still take, on the remote's own glass
	override void Draw(PlayerInfo p) { let c = RSQGA_CarOut(outThing); if (isOut && c) Lay2(p, c.health * 99 / RSQGA_CarOut.WHOLE, double(c.health) / RSQGA_CarOut.WHOLE); }
	States { Spawn: QGAI S -1; Stop; }
}

class RSQGA_CarOut : RSQGA_Out
{
	const WHOLE = 100;
	const FAST = 17.0;				// at full stick, map units a tic: some 60 km/h, and it is 80 cm long
	const ROOFTOP = 9.0;
	const CURIOUS = 800.0;
	const BLAST = 150;
	const BLAST_REACH = 210.0;
	bool driven;					// both hands are on its remote
	double pace, wheels, lean;
	bool holds;						// his feet are held still, by us
	Actor cargo;
	double cargoYaw;
	bool cargoFloats;				// (it had no gravity of its own to begin with)
	Array<Actor> nosy;				// who comes after it
	Array<Actor> dull;				// who has had enough of it
	int moved;
	bool blown;
	Default
	{
		Health 100; Radius 12; Height 10; Mass 300;
		+SHOOTABLE +NOTARGETSWITCH -NOTAUTOAIMED -DONTTHRUST
		+MISSILE +DROPOFF +BOUNCEONACTORS +ALLOWBOUNCEONACTORS +CANBOUNCEWATER;
		BounceType "Doom"; BounceFactor 0.35; WallBounceFactor 0.4; BounceSound "rsqga/clank";
	}
	override class<RSQGA_Tool> Tool() { return "RSQGA_Car"; }
	override String Skins() { return "9--9-99-9-9-"; }
	override int Kept() { return health; }
	override bool MayTake() { return !blown && !driven; }
	override void Begin(int had) { if (had > 0) health = clamp(had, 1, WHOLE); }
	override void Flung() { bShootable = false; }
	override void Landed()
	{
		if (wasFlung) { wasFlung = false; angle = flungYaw; }
		bShootable = true; pitch = 0; roll = 0;
		A_StartSound("rsqga/clank", CHAN_BODY);
		RSQGA_FakeLights.Attach(self, 'rsqgacar', DynamicLight.PointLight, Color(255, 255, 230, 170), 60, 0, DynamicLight.LF_NOSHADOWMAP, (26, 0, 8));
	}

	// ---- his feet: held while he drives, and let go whatever happens (hand.zs WorldTick asks too)
	void Hold(bool on)
	{
		if (on == holds || !target || !target.player) { if (!on) holds = false; return; }
		let p = target.player;
		if (on) { if (p.cheats & CF_FROZEN) return; p.cheats |= CF_FROZEN; }
		else p.cheats &= ~CF_FROZEN;
		holds = on;
	}

	override void Work()
	{
		if (blown) return;
		let p = target ? target.player : null;
		if (!p || target.health <= 0) driven = false;
		// the remote must still be in a hand
		if (driven && !(p.ReadyWeapon is "RSQGA_Car") && !(p.OffhandWeapon is "RSQGA_Car")) driven = false;
		Hold(driven);
		double gas = 0, turn = 0;
		if (driven) { gas = clamp(p.original_cmd.forwardmove / 10240.0, -1.0, 1.0); turn = clamp(-p.original_cmd.sidemove / 10240.0, -1.0, 1.0); }
		bool ground = pos.z <= floorz + 0.5 || bOnMobj;
		if (ground)
		{
			double want = gas * (gas < 0 ? FAST * 0.55 : FAST);
			pace += clamp(want - pace, -1.3, abs(gas) > 0.05 ? 0.8 : 1.0);
			if (abs(pace) < 0.15 && gas == 0) pace = 0;
			angle += turn * clamp(pace * 0.9, -7.0, 7.0);
			// it slides a little in the bends
			Vector2 way = (cos(angle), sin(angle)) * pace;
			vel.xy += (way - vel.xy) * 0.35;
			pitch += clamp(-pitch, -12.0, 12.0);
		}
		else pitch = clamp(-vel.z * 2.5, -35.0, 35.0);
		lean += (clamp(turn * pace * 0.9, -9.0, 9.0) - lean) * 0.3;
		roll = lean;
		wheels += pace * 0.35;
		int w = int(floor(wheels));
		frame = ((w % 8) + 8) % 8;
		// into a wall
		if (abs(pace) > 5 && blockedAt != level.maptime && vel.xy.Length() < abs(pace) * 0.3 && age > 8)
		{
			blockedAt = level.maptime;
			if (abs(pace) > 9) A_StartSound("rsqga/clank", CHAN_BODY);
			pace *= -0.25;
		}
		// the motor
		if (abs(pace) > 0.5 || abs(gas) > 0.05)
		{
			if (!hums) { hums = true; A_StartSound("rsqga/motor", CHAN_6, CHANF_LOOPING, 0.8); }
			A_SoundPitch(CHAN_6, 0.8 + 0.9 * abs(pace) / FAST);
			if ((age & 3) == 0 && ground && abs(pace) > 6) RSQGA_Smoke.Puff(pos + (-cos(angle) * 12, -sin(angle) * 12, 2), (0, 0, 0), 0.05);
		}
		else if (hums) { hums = false; A_StopSound(CHAN_6); }
		Roof();
		if (age % 18 == 5) Lure();
		Mind();
	}
	int blockedAt;
	bool hums;

	// ---- the roof ---------------------------------------------------------------------------------------------------------------------------------------
	static bool Rides(Actor a)
	{
		if (!a || a.bDestroyed) return false;
		let o = RSQGA_Out(a);
		if (o) return !o.spent && !o.onCar && !(o is "RSQGA_CarOut" || o is "RSQGA_ShieldOut" || o is "RSQGA_SwarmOut" || o is "RSQGA_DecoyOut");
		String s = "RSQGN_Thrown";		// RSQ Grenade's, asked by name
		class<Actor> g = s;
		return g && a is g;
	}
	void Roof()
	{
		if (cargo && cargo.bDestroyed) cargo = null;
		if (cargo)
		{
			let o = RSQGA_Out(cargo);
			if (o && (o.spent || o.onCar != self)) { cargo = null; return; }
			Vector3 at = pos + (0, 0, ROOFTOP);
			cargo.vel = (0, 0, 0);
			if (cargo.pos != at) cargo.SetOrigin(at, true);
			let m = RSQGA_MineOut(cargo);
			cargo.angle = angle + cargoYaw;
			if (m) { m.pitch = 0; m.away = (0, 0, 1); }
			return;
		}
		Actor on = null;
		let it = BlockThingsIterator.Create(self, 40);
		while (it.Next() && !on)
		{
			let a = it.thing;
			if (a == self || !Rides(a) || Distance2D(a) > radius + 6) continue;
			let o = RSQGA_Out(a);
			double dz = a.pos.z - pos.z;
			if (o ? (o.flying ? dz > -2 && dz < 30 && o.vel.z <= 1 : dz > 3 && dz < 16) : dz > 2 && dz < 24) on = a;
		}
		if (on) Load(on);
	}
	// up there it stays. Put there by hand (hand.zs Put) or fallen on it
	void Load(Actor a)
	{
		if (cargo || !Rides(a)) return;
		let o = RSQGA_Out(a);
		cargo = a; cargoYaw = DeltaAngle(angle, a.angle); cargoFloats = a.bNoGravity;
		a.vel = (0, 0, 0); a.bNoGravity = true;
		a.SetOrigin(pos + (0, 0, ROOFTOP), false);
		if (o)
		{
			o.onCar = self;
			if (o.flying)
			{
				o.flying = false; o.bMissile = false; o.age = 0;
				let m = RSQGA_MineOut(o);
				if (m) { m.wasFlung = false; m.stuck = false; m.pitch = 0; m.away = (0, 0, 1); }
				o.Landed();
			}
		}
		A_StartSound("rsqga/clank", CHAN_AUTO, CHANF_OVERLAP);
		RSQGA_Buzzer.Start(target, 0, 0.5, 5); RSQGA_Buzzer.Start(target, 1, 0.5, 5);
	}
	void Unload()
	{
		if (cargo && !cargo.bDestroyed)
		{
			let o = RSQGA_Out(cargo);
			if (o) o.onCar = null;
			cargo.bNoGravity = cargoFloats;
		}
		cargo = null;
	}

	// ---- them ------------------------------------------------------------------------------------------------------------------------------------------
	// those who are idle, and every other one of those after you who are not near you, come and look: while it moves
	void Lure()
	{
		if (vel.xy.Length() > 1) moved = age;
		if (age - moved > 105 || moved == 0) return;
		Array<Actor> hit;
		let it = BlockThingsIterator.Create(self, CURIOUS);
		while (it.Next())
		{
			let m = it.thing;
			if (!Hostile(m) || m.bBOSS || m.bNOTARGETSWITCH || !m.SeeState || Distance2D(m) > CURIOUS || nosy.Find(m) < nosy.Size() || dull.Find(m) < dull.Size()) continue;
			if (m.target && !m.target.player) continue;
			if (m.target && (m.Distance2D(m.target) < 250 || random[RSQGA_Shot](0, 1))) continue;
			hit.Push(m);
		}
		for (int i = 0; i < hit.Size() && nosy.Size() < 12; i++)
		{
			let m = hit[i];
			if (!m || !m.CheckSight(self, SF_IGNOREVISIBILITY)) continue;
			bool idle = !m.target;
			m.target = self;
			nosy.Push(m);
			if (idle) { if (m.SeeSound) m.A_StartSound(m.SeeSound, CHAN_VOICE); m.SetState(m.SeeState); }
		}
	}
	// they come up to it and do nothing: JUSTATTACKED makes a monster's chase pick a new way and not a blow (the engine's A_Chase asks it first)
	void Mind()
	{
		bool still = age - moved > 210;
		for (int i = nosy.Size() - 1; i >= 0; i--)
		{
			let m = nosy[i];
			if (!m || m.bDestroyed || m.health <= 0 || m.target != self) { nosy.Delete(i); continue; }
			if (still) { nosy.Delete(i); dull.Push(m); Back(m); continue; }
			m.bJUSTATTACKED = true;
		}
	}
	void Back(Actor m) { m.target = target && target.health > 0 && m.CheckSight(target) ? target : null; m.bJUSTATTACKED = false; if (!m.target) m.SetIdle(); }

	// ---- the end of it ------------------------------------------------------------------------------------------------------------------------------------
	void Blow()
	{
		if (blown || spent) return;
		blown = true; driven = false; Hold(false);
		bShootable = false;
		A_StopSound(CHAN_6);
		let m = RSQGA_MineOut(cargo);
		Unload();
		if (m) m.SetOff(3);
		for (int i = 0; i < nosy.Size(); i++) if (nosy[i] && nosy[i].health > 0 && nosy[i].target == self) nosy[i].target = target;
		nosy.Clear();
		RSQGA_Boom.Go(self, pos + (0, 0, 12), target, BLAST, BLAST_REACH, 1.4);
		Ring(0xFFB050, 24, 9, 10, 6);
		Spawn("RSQGA_Spray", pos + (0, 0, 14), NO_REPLACE);
		for (int i = 0; i < 26; i++) A_SpawnParticle(random[RSQGA_Fx](0, 1) ? 0x30343A : 0xFFB040, 0, random[RSQGA_Fx](25, 45), frandom[RSQGA_Fx](3, 6), 0, 0, 0, 8, frandom[RSQGA_Fx](-7, 7), frandom[RSQGA_Fx](-7, 7), frandom[RSQGA_Fx](3, 11), 0, 0, -0.7, 1.0, -1, 0);
		for (int i = 0; i < 4; i++) RSQGA_Smoke.Puff(pos + (frandom[RSQGA_Fx](-14, 14), frandom[RSQGA_Fx](-14, 14), 14), (0, 0, 1), 0.25);
		spent = true;
		Destroy();
	}
	override int DamageMobj(Actor inflictor, Actor source, int damage, Name mod, int flags, double ang)
	{
		if (blown || flying || damage <= 0) return 0;
		health -= damage;
		A_StartSound("rsqga/clank", CHAN_AUTO, CHANF_OVERLAP, 0.5, ATTN_NORM, 1.4);
		if (health <= 0) { health = 1; Blow(); }
		return damage;
	}
	// it drives under everybody's feet
	override bool CanCollideWith(Actor other, bool passive) { return other && (other.bMissile && !(other is "RSQGA_Out")) && !(other.target == target); }
	override void OnDestroy()
	{
		Hold(false);
		Unload();
		Super.OnDestroy();
	}
	States { Spawn: QGCR A -1; Stop; Frames: QGCR ABCDEFGH 0; Stop; }
}
