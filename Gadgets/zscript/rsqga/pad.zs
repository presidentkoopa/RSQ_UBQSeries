// RSQ Gadgets -- THE TELEPORT PAD (DeVloek's Portable Teleport Device). Its ring is green while there is room to stand on it, red while there is not. A
// friend on it shuts it: nobody is telefragged by a friend. A monster on it is another matter.
class RSQGA_PadOut : RSQGA_Out
{
	bool shut;
	Default { Radius 20; Height 8; }
	override class<RSQGA_Tool> Tool() { return "RSQGA_Teleporter"; }
	override void Landed()
	{
		A_StartSound("rsqga/clank", CHAN_BODY);
		Ring(0x50FF60, 24, 3);
		RSQGA_FakeLights.Attach(self, 'rsqgapad', DynamicLight.PointLight, Color(255, 50, 190, 60), 56, 0, DynamicLight.LF_NOSHADOWMAP, (0, 0, 10));
	}
	override void Work()
	{
		if (ceilingz - floorz < 10) { RSQGA_Boom.Go(self, pos + (0, 0, 4), target, 0, 0, 0.6); Destroy(); return; }		// a door or a crusher came down on it
		if (age % 9 != 0) return;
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
			if (!t || t == who || !t.bSolid || t.health <= 0 && t.bIsMonster) continue;
			if (abs(t.pos.x - at.x) >= t.radius + r || abs(t.pos.y - at.y) >= t.radius + r || t.pos.z >= at.z + tall || t.pos.z + t.height <= at.z) continue;
			if (t.bIsMonster && !t.bFRIENDLY && !t.bBOSS) continue;
			return false;
		}
		return true;
	}

	bool Bring(PlayerPawn pmo)
	{
		if (!Clear(pos, pmo, pmo.height, ceilingz)) { pmo.A_StartSound("rsqga/no", CHAN_AUTO, CHANF_OVERLAP, 0.8); RSQGA_Handler.Toast(pmo, "THE PAD IS BLOCKED"); return false; }
		return Move(pmo, pos);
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
	States { Spawn: QGAP A -1; Stop; Frames: QGAP AB 0; Stop; }
}
