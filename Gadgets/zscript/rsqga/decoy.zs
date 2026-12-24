// RSQ Gadgets -- THE HOLO DECOY (DeVloek's HoloDoomguy, after Duke's HoloDuke). A disc on the floor and Doomguy's hologram over it: the monsters within
// 1200 that see it leave you for it, nothing hurts it, and it has something to say. 60 seconds; taken back it keeps what is left.
// 2026-12-24, THE REBUILD: it is a BOMB THEY WALK TO. The trigger (or alt fire) blows it up, and it is used up. A monster you hurt may still come for you:
// they are asked again every two seconds, not every tic. The hologram is torn and lined by FX Lab's glitch (GLDEFS.looks).
class RSQGA_DecoyOut : RSQGA_Out
{
	const WHOLE = 60 * TICRATE;
	const REACH = 1200.0;
	const BANG = 130;				// (Claude's numbers: the mine's own, a little wider, for they come to it in a bunch)
	const BANG_REACH = 200.0;
	bool lit;
	int left, litAge;
	RSQGA_Holo holo;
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
	override String Skins() { return "D-"; }
	override bool Green() { return true; }
	override int Kept() { return left; }
	override void Begin(int had) { left = had > 0 ? min(had, WHOLE) : WHOLE; }
	override void Landed()
	{
		lit = true; litAge = 0; frame = 1;
		holo = RSQGA_Holo(Spawn("RSQGA_Holo", pos + (0, 0, 5), NO_REPLACE));
		if (holo) { holo.angle = target ? AngleTo(target) + 180 : angle; holo.target = target; }
		A_StartSound("rsqga/holoon", CHAN_BODY);
		Ring(0x40FF60, 20, 2.4);
		RSQGA_FakeLights.Attach(self, 'rsqgaholo', DynamicLight.PointLight, Color(255, 70, 210, 90), 90, 0, DynamicLight.LF_NOSHADOWMAP, (0, 0, 28));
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
		Ring(0x40FF60, 32, 11, 24, 6);
		BurnAway();
	}

	override void Work()
	{
		if (!lit) return;
		if (--left <= 0) { Dark(); A_StartSound("rsqga/holooff", CHAN_BODY); BurnAway(); return; }		// spent: the disc goes with it
		if (holo && left < 5 * TICRATE) holo.low = true;
		if (litAge % 70 == 2) Lure();
		if (asked.Size() > 0) Ask();
		if (litAge % 280 == 8 && holo) { holo.SetStateLabel("Provoke"); holo.A_StartSound("rsqga/taunt", CHAN_VOICE, CHANF_NOSTOP, 1.0, 0.5); }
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
		if (asked.Size() == 0 && nearM && holo) { holo.angle = holo.AngleTo(nearM); nearM = null; }
	}
	States { Spawn: QGAD A -1; Stop; Frames: QGAD AB 0; Stop; }
}

// what they see: SHOOTABLE so a monster keeps it for a target, NOINTERACTION so every shot goes through
class RSQGA_Holo : Actor
{
	bool low;
	Default
	{
		Radius 16; Height 56; Health 1000;
		RenderStyle "Translucent"; Alpha 0.85;
		+NOINTERACTION +NOBLOCKMAP +NOTELEPORT +NODAMAGE +NOBLOOD +DONTTHRUST +SHOOTABLE +BRIGHT +NOTAUTOAIMED
	}
	override void Tick()
	{
		Super.Tick();
		if (bDestroyed || IsFrozen()) return;
		alpha = low && (level.maptime & 7) < 3 ? 0.15 : 0.8 + 0.12 * sin(level.maptime * 21);
	}
	override int DamageMobj(Actor inflictor, Actor source, int damage, Name mod, int flags, double angle) { return 0; }
	States
	{
	Spawn:
		QGAV H -1;
		Stop;
	Provoke:
		QGAV G 35;
		QGAV F 35;
		Goto Spawn;
	}
}
