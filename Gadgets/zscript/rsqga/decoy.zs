// RSQ Gadgets -- THE HOLO DECOY (DeVloek's HoloDoomguy, after Duke's HoloDuke). A disc on the floor and YOUR hologram over it (holo.zs): the monsters within
// 1200 that see it leave you for it, nothing hurts it, and it has something to say. 60 seconds; taken back it keeps what is left.
// 2026-12-24, THE REBUILD: it is a BOMB THEY WALK TO. The trigger (or alt fire) blows it up, and it is used up. A monster you hurt may still come for you:
// they are asked again every two seconds, not every tic.
class RSQGA_DecoyOut : RSQGA_Out
{
	const WHOLE = 60 * TICRATE;
	const REACH = 1200.0;
	const BANG = 130;				// (Claude's numbers: the mine's own, a little wider, for they come to it in a bunch)
	const BANG_REACH = 200.0;
	bool lit;
	int left, litAge;
	RSQGA_Holo holo;
	double faceTo;					// the way it turns, by and by
	// 2026-12-23: Lure only LISTS the monsters near, and Ask draws the sight lines over the next eight tics.
	Array<Actor> asked;
	int askPer;
	Actor nearM; double nearD;

	Default
	{
		Radius 12; Height 6;
		+MISSILE +DROPOFF +BOUNCEONACTORS +ALLOWBOUNCEONACTORS +CANBOUNCEWATER;
		BounceType "Doom"; BounceFactor 0.4; WallBounceFactor 0.4; BounceSound "rsqga/clank";
	}
	override class<RSQGA_Tool> Tool() { return "RSQGA_Decoy"; }
	override String Skins() { return "D--D"; }
	override bool Green() { return true; }
	override int Kept() { return left; }
	override void Begin(int had) { left = had > 0 ? min(had, WHOLE) : WHOLE; }
	override void Landed()
	{
		lit = true; litAge = 0; frame = 1;
		holo = RSQGA_Holo(Spawn("RSQGA_Holo", pos + (0, 0, 5), NO_REPLACE));
		if (holo) { holo.angle = target ? AngleTo(target) + 180 : angle; holo.target = target; faceTo = holo.angle; }
		A_StartSound("rsqga/holoon", CHAN_BODY);
		Ring(0x40D8FF, 20, 2.4);
		RSQGA_FakeLights.Attach(self, 'rsqgaholo', DynamicLight.PointLight, Color(255, 60, 190, 230), 90, 0, DynamicLight.LF_NOSHADOWMAP, (0, 0, 28));
	}
	void Dark()
	{
		lit = false; frame = 0;
		asked.Clear(); nearM = null;
		if (holo) holo.Destroy();
		RSQGA_FakeLights.Remove(self, 'rsqgaholo');
	}
	override void OnDestroy() { if (holo) holo.Destroy(); Super.OnDestroy(); }

	// in their faces
	void Blow()
	{
		if (spent || flying) return;
		Dark();
		RSQGA_Boom.Go(self, pos + (0, 0, 28), target, BANG, BANG_REACH, 1.5);
		Ring(0x40D8FF, 32, 11, 24, 6);
		BurnAway();
	}

	override void Work()
	{
		if (!lit) return;
		if (holo) holo.angle += clamp(DeltaAngle(holo.angle, faceTo), -12, 12);
		if (--left <= 0) { Dark(); A_StartSound("rsqga/holooff", CHAN_BODY); BurnAway(); return; }		// spent: the disc goes with it
		if (holo && left < 5 * TICRATE) holo.low = true;
		if (litAge % 70 == 2) Lure();
		if (asked.Size() > 0) Ask();
		if (litAge % 280 == 8 && holo) { holo.Taunt(); holo.A_StartSound("rsqga/taunt", CHAN_VOICE, CHANF_NOSTOP, 1.0, 0.5); }
		litAge++;
	}

	void Lure()
	{
		if (!holo) return;
		asked.Clear(); nearM = null; nearD = REACH;
		let it = BlockThingsIterator.Create(self, REACH);
		while (it.Next())
		{
			let m = it.thing;
			if (!Hostile(m) || m.bNOTARGETSWITCH || Distance3D(m) > REACH) continue;
			if (m.target && !m.target.player && m.target != holo) continue;		// busy with one of its own
			asked.Push(m);
		}
		askPer = max(4, (asked.Size() + 7) / 8);
	}
	// some of those listed, each tic: no search of the map is going on here, so a monster may be woken as it is asked
	void Ask()
	{
		int drawn = 0;
		while (asked.Size() > 0 && drawn < askPer)
		{
			int e = asked.Size() - 1;
			let m = asked[e];
			asked.Delete(e);
			if (!holo) { asked.Clear(); nearM = null; return; }
			if (!m || !Hostile(m) || m.bNOTARGETSWITCH) continue;
			if (m.target && !m.target.player && m.target != holo) continue;
			if (m.target != holo) { drawn++; if (!m.CheckSight(holo, SF_IGNOREVISIBILITY)) continue; }
			double d = Distance3D(m);
			if (d < nearD) { nearD = d; nearM = m; }
			bool idle = !m.target && m.InStateSequence(m.CurState, m.SpawnState);
			m.target = holo;
			if (idle && m.SeeState) m.SetState(m.SeeState);
		}
		if (asked.Size() == 0 && nearM && holo) { faceTo = holo.AngleTo(nearM); nearM = null; }
	}
	States { Spawn: QGAD A -1; Stop; Frames: QGAD AB 0; Stop; }
}
