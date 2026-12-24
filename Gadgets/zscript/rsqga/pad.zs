// RSQ Gadgets -- THE TELEPORT PAD (DeVloek's Portable Teleport Device). Its ring is green while there is room to stand on it, red while there is not. A
// friend on it shuts it: nobody is telefragged by a friend. A monster on it is another matter.
//
// 2026-12-23 (owner: "Throw and jump, and two pads"):
//   THROWN  it flies as the mine does, and the trigger takes you to it while it is still in the air (Bring: the engine puts a teleported player at the
//           height asked for, src/playsim/p_teleport.cpp:115-120; only "on the floor" is worked out for him).
//   A DOOR  two pads out, both at rest: a player, a monster or a missile that comes onto one comes out of the other (Door). Whoever has just arrived on
//           a pad is let be until he has stepped off it (came), or he would go back and forth for ever.
// 2026-12-24, THE REBUILD (owner: "one-use item"; a pad is gone "After one jump"): the pad a PLAYER arrives on is used up, by the trigger or through
//           the door. What is not a player wears a door out: after CARRIES of them both pads burn away (the number is Claude's).
//   MISSILES are in no block of the map (Projectile is +NOBLOCKMAP), so a search of the blocks never finds one. But a missile asks every SOLID thing
//           in its way whether it may pass (src/playsim/p_map.cpp:1511-1514): RSQGA_PadCatch stands over the pad to be asked, always answers
//           "pass", and tells the pad who asked (Seen). It is not SHOOTABLE, so no bullet and no blast ever meets it.
class RSQGA_PadOut : RSQGA_Out
{
	const CARRIES = 8;					// monsters, missiles and gadgets a door passes
	int carried;
	const COLUMN = 56.0;				// what is this far over a pad is on it
	bool shut;
	RSQGA_PadOut twin;				// the other pad of the same teleporter (weapon.zs Pair)
	Array<Actor> cameIn;				// who arrived here and has not stepped off yet
	Array<Actor> askers;				// the missiles that asked to pass over it since the last tic
	RSQGA_PadCatch catch_;
	Default
	{
		Radius 20; Height 8;
		+MISSILE +DROPOFF +BOUNCEONACTORS +ALLOWBOUNCEONACTORS +CANBOUNCEWATER;
		BounceType "Doom"; BounceFactor 0.3; WallBounceFactor 0.3; BounceSound "rsqga/clank";
	}
	override class<RSQGA_Tool> Tool() { return "RSQGA_Teleporter"; }
	override String Skins() { return "P--"; }
	override bool Green() { return true; }
	bool Paired() { return !spent && !flying && twin && !twin.bDestroyed && !twin.spent && !twin.flying; }
	void UsedUp()
	{
		RSQGA_FakeLights.Remove(self, 'rsqgapad');
		if (catch_) catch_.Destroy();
		// jumped to in the air: he falls past it, so it does not hang there burning. It goes out in sparks
		if (flying) { spent = true; Ring(0x50FF60, 16, 4); Destroy(); return; }
		BurnAway();
	}
	override void Flung() { A_SetSize(9, 8); }		// small in the air: a disc 40 across would catch on every door frame
	override void Landed()
	{
		if (wasFlung) { wasFlung = false; A_SetSize(Default.radius, Default.height); }
		if (!catch_) { catch_ = RSQGA_PadCatch(Spawn("RSQGA_PadCatch", pos, NO_REPLACE)); if (catch_) catch_.pad = self; }
		A_StartSound("rsqga/clank", CHAN_BODY);
		Ring(0x50FF60, 24, 3);
		RSQGA_FakeLights.Attach(self, 'rsqgapad', DynamicLight.PointLight, Color(255, 50, 190, 60), 56, 0, DynamicLight.LF_NOSHADOWMAP, (0, 0, 10));
	}
	override void Work()
	{
		if (ceilingz - floorz < 10) { RSQGA_Boom.Go(self, pos + (0, 0, 4), target, 0, 0, 0.6); Destroy(); return; }		// a door or a crusher came down on it
		Door();
		if (bDestroyed || age % 9 != 0) return;
		bool was = shut;
		shut = !Clear(pos, target, 56, ceilingz);
		if (was != shut) frame = shut ? 1 : 0;
	}

	// room for `who` at a spot: headroom, and nobody solid there but a monster to be telefragged
	static bool Clear(Vector3 at, Actor who, double tall, double top)
	{
		if (top - at.z < tall) return false;
		double r = who ? who.radius : 16;
		let it = BlockThingsIterator.CreateFromPos(at.x, at.y, at.z, tall, r + 64, false);
		while (it.Next())
		{
			let t = it.thing;
			if (!t || t == who || !t.bSolid || t.health <= 0 && t.bIsMonster || t is "RSQGA_PadCatch") continue;
			if (abs(t.pos.x - at.x) >= t.radius + r || abs(t.pos.y - at.y) >= t.radius + r || t.pos.z >= at.z + tall || t.pos.z + t.height <= at.z) continue;
			if (t.bIsMonster && !t.bFRIENDLY && !t.bBOSS) continue;
			return false;
		}
		return true;
	}

	// the trigger: to this pad, on the floor or in the air
	bool Bring(PlayerPawn pmo)
	{
		Vector3 to = pos;
		if (flying) to.z = max(floorz, min(pos.z, ceilingz - pmo.height));		// in the air: no higher than he has headroom for
		if (!Clear(to, pmo, pmo.height, ceilingz)) { pmo.A_StartSound("rsqga/no", CHAN_AUTO, CHANF_OVERLAP, 0.8); RSQGA_Handler.Toast(pmo, "THE PAD IS BLOCKED"); return false; }
		if (!Move(pmo, to)) return false;
		UsedUp();
		return true;
	}
	// there at once, looking the way you look
	static bool Move(PlayerPawn pmo, Vector3 to)
	{
		if (!pmo.Teleport(to, pmo.angle, TELF_SOURCEFOG | TELF_DESTFOG | TELF_KEEPORIENTATION)) return false;
		pmo.vel = (0, 0, 0);
		pmo.A_StartSound("rsqga/go", CHAN_AUTO, CHANF_OVERLAP);
		RSQGA_Buzzer.Start(pmo, 0, 0.7, 8); RSQGA_Buzzer.Start(pmo, 1, 0.7, 8);
		for (int h = 0; h < 2; h++) RSQGA_Throw.Forget(pmo, h);			// the jump is no throw
		return true;
	}

	// ---- THE DOOR -------------------------------------------------------------------------------------------------------------------------------------
	bool Came(Actor t) { int i = cameIn.Find(t); return i < cameIn.Size(); }
	void Arrived(Actor t) { if (t && !Came(t)) cameIn.Push(t); }
	void Seen(Actor m) { int i = askers.Find(m); if (i >= askers.Size()) askers.Push(m); }
	// on the pad: a walker's middle over it and his feet near it; a missile anywhere in the column over it
	bool On(Actor t)
	{
		if (!t) return false;
		double dz = t.pos.z - pos.z;
		if (t.bMissile) return Distance2D(t) < radius + t.radius && dz > -t.height && dz < COLUMN;
		return Distance2D(t) < radius + 4 && dz > -8 && dz < 24;
	}
	void Door()
	{
		for (int i = cameIn.Size() - 1; i >= 0; i--) { let t = cameIn[i]; if (!t || t.bDestroyed || !On(t)) cameIn.Delete(i); }
		if (catch_ && catch_.pos != pos) catch_.SetOrigin(pos, false);		// (a lift took the pad along)
		if (!Paired()) { askers.Clear(); return; }
		// asked first, moved after: a move changes what stands in the blocks under the iterator
		Array<Actor> go;
		let it = BlockThingsIterator.Create(self, radius + 40);
		while (it.Next())
		{
			let t = it.thing;
			if (!t || t == self) continue;
			// GADGETS GO THROUGH THE PAD DOOR (owner 2026-12-23): a tool of ours in flight, any but a pad
			let o = RSQGA_Out(t);
			if (o) { if (o.flying && !(o is "RSQGA_PadOut") && On(o) && !Came(o)) go.Push(o); continue; }
			if (t.bNOTELEPORT || !On(t)) continue;
			if (t.bMissile || t.health <= 0 || !(t.player || t.bIsMonster) || Came(t)) continue;
			go.Push(t);
		}
		// the missiles that asked to pass: they overlapped the pad then; now only their height is looked at
		for (int i = 0; i < askers.Size(); i++)
		{
			let m = askers[i];
			if (!m || m.bDestroyed || !m.bMissile || m.bNOTELEPORT || Came(m)) continue;
			double dz = m.pos.z - pos.z;
			if (dz > -m.height && dz < COLUMN) go.Push(m);
		}
		askers.Clear();
		for (int i = 0; i < go.Size(); i++) if (go[i] && !go[i].bDestroyed && Paired()) Pass(go[i]);
	}
	// through: out of the other pad, as it came in
	void Pass(Actor t)
	{
		if (!Paired()) return;
		Vector3 to = twin.pos;
		if (t.bMissile || t is "RSQGA_Out")
		{
			// a missile keeps its place over the pad, its height and its way: it flies on out of the other as it flew into this one
			Vector3 off = level.Vec3Diff(pos, t.pos);
			to = twin.pos + (off.x, off.y, max(off.z, 0));
			to.z = min(to.z, twin.ceilingz - t.height);
			twin.Arrived(t);
			t.SetOrigin(to, false);
			Spark(); twin.Spark();
			Worn();
			return;
		}
		let pmo = PlayerPawn(t);
		if (pmo)
		{
			if (twin.shut || !Clear(to, pmo, pmo.height, twin.ceilingz)) return;
			twin.Arrived(pmo);
			if (!Move(pmo, to)) twin.NotCome(pmo);
			else twin.UsedUp();
			return;
		}
		twin.Arrived(t);
		if (!t.Teleport(to, t.angle, TELF_SOURCEFOG | TELF_DESTFOG | TELF_KEEPORIENTATION)) twin.NotCome(t);
		else Worn();
	}
	// one more through the door, by either pad
	void Worn()
	{
		let o = twin;
		carried++; if (o) o.carried = carried;
		if (carried < CARRIES) return;
		if (o) o.UsedUp();
		UsedUp();
	}
	void NotCome(Actor t) { int i = cameIn.Find(t); if (i < cameIn.Size()) cameIn.Delete(i); }
	override void OnDestroy() { if (catch_) catch_.Destroy(); Super.OnDestroy(); }
	void Spark() { Ring(0x50FF60, 10, 2, 6, 3); A_StartSound("rsqga/go", CHAN_AUTO, CHANF_OVERLAP, 0.5); }

	States { Spawn: QGAP A -1; Stop; Frames: QGAP AB 0; Stop; }
}

// asked by every solid thing and every missile that moves over a pad whether it may pass: always yes, and a missile is made known to the pad
class RSQGA_PadCatch : Actor
{
	RSQGA_PadOut pad;
	Default { Radius 20; Height 56; +SOLID +NOGRAVITY +NOTELEPORT +DONTSPLASH +NOTAUTOAIMED +NOBLOOD +DONTTHRUST +NOTONAUTOMAP; }
	States { Spawn: TNT1 A -1; Stop; }
	override void Tick() {}			// it stands there
	override bool CanCollideWith(Actor other, bool passive)
	{
		if (passive && pad && other && other.bMissile && !other.bNOTELEPORT) pad.Seen(other);
		return false;
	}
}
