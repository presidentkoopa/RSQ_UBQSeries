// RSQ FX Lab: Guns -- FORCE LIGHTNING (NEW LOOK), rsqfxgx_flightning (off by default, its own switch).
//
// A second option on top of RSQ Saber's Force Lightning (owner: "anything you make should be a second option not
// replacing the main"): the saber's bolt (UBQS_Force.Bolt: one UBQS_LightningBeam per hop, hand -> target -> target)
// stays exactly as it is. Each hop gets:
//   THE SPRAY   RSQFXG_FLSpray, the owner's Force Lightning animation pixelized (tools/gen_flightning.py): 23 drawings
//               on a mesh of 3 crossed planes, narrow end at the hop's start (the casting fingers), fanning out to the
//               body it lands on. It follows its beam in its OWN Tick (it was spawned after the player, so it ticks
//               after the saber has laid the beam this tic: no lag at the fingers), copies the beam's angle and pitch
//               (the mesh lies along +Z like the saber's: pitch = 90 - elevation), its length from the beam's
//               Scale.Y (capped at the saber's lightning range, 1024) and a width that grows with the length up to a
//               body's width. Drawings held 2 tics each, played forth and back (the source loop has a seam), with a
//               random jump now and then (crackle). Gone the tic its beam is gone (EndLightning, KillBeams).
//   THE BODY    pixel arcs (RS Combat FX RSL2, violet: XGFA) crawling over the struck body, sparks (XGFS) and a
//               crackle (XGFB) where the bolt lands.
//   THE HAND    a violet glow (XGFH) and small arcs flickering at the fingers of the first hop.
// Cost while casting: one spray per hop (2 to 4) and a dozen short-lived pool effects (RSQFXG_Fx, the 150 cap).

class RSQFXG_FLSpray : Actor
{
	Actor beam;
	Service clock;
	double age;
	int phase;

	const NDRAW = 23;            // drawings: frames A..W (MODELDEF: skins fl00..fl22)
	const MESH_L = 128.0;        // the mesh's authored length
	const MESH_W = 58.9;         // and width (the drawings' 64 x 139)
	const BOLT_L = 256.0;        // UBQS_LightningBeam's authored length: its Scale.Y * 256 is the hop's length
	const RANGE = 1024.0;        // the saber's lightning range (UBQS_Force.LightningAim)

	Default
	{
		RenderStyle "Add";
		Radius 1;
		Height 1;
		+NOINTERACTION
		+NOBLOCKMAP
		+NOGRAVITY
		+NOTONAUTOMAP
		+DONTSPLASH
		+NOTELEPORT
		+BRIGHT
	}

	// the hop's direction and length, from its beam (the beam lies along its UP axis: pitch = 90 - elevation)
	static Vector3 BeamDir(Actor b)
	{
		double el = 90.0 - b.pitch;
		return (cos(el) * cos(b.angle), cos(el) * sin(b.angle), sin(el));
	}
	static double BeamLen(Actor b) { return min(b.scale.y * BOLT_L, RANGE); }

	override void Tick()
	{
		if (!beam || !rsqfxgx_flightning) { Destroy(); return; }
		if (beam.bInvisible) { bInvisible = true; return; }
		bInvisible = false;
		double len = BeamLen(beam) * 1.04;   // a hair past the bolt's end: the fan wraps the body
		SetOrigin(beam.pos, false);          // as the saber lays its beam (no interpolation: they stay together)
		angle = beam.angle;
		pitch = beam.pitch;
		roll = 0;                            // roll would turn the mesh off its line (it turns about the mesh's X)
		double wid = clamp(len * 0.42, 18.0, 76.0);
		scale = (wid / MESH_W, len / MESH_L);
		alpha = frandom[RSQFXG](0.8, 1.0);
		// the world's clock: RSQ SlowMo slows the crackle with everything else
		age += RSQFXG_Clock.W(clock);
		if (frandom[RSQFXG](0, 1) < 0.06) phase = random[RSQFXG](0, NDRAW * 2);
		int k = (int(age / 2.0) + phase) % (NDRAW * 2 - 2);
		frame = k < NDRAW ? k : NDRAW * 2 - 2 - k;   // forth and back
	}

	States
	{
	Spawn:
		XGFL A -1;
		Stop;
	Frames:   // every drawing, named so the engine knows them (the frame is set in Tick)
		XGFL ABCDEFGHIJKLMNOPQRSTUVW 0;
		Stop;
	}
}

extend class RSQFXG_Handler
{
	void FLOff()
	{
		for (int i = 0; i < flSpray.Size(); i++) if (flSpray[i]) flSpray[i].Destroy();
		flSpray.Clear();
		flTarget.Clear();
	}

	// the monster a hop lands on: the nearest one round its far end (none: the effects go on the end point)
	Actor FLBody(Vector3 end)
	{
		Actor best = null;
		double bd = 1e9;
		let it = BlockThingsIterator.CreateFromPos(end.x, end.y, end.z - 64, 128, 64, false);
		while (it.Next())
		{
			let mo = it.thing;
			if (!mo || !mo.bIsMonster || mo.health <= 0) continue;
			double d = level.Vec3Diff((mo.pos.xy, mo.pos.z + mo.height * 0.5), end).Length() - mo.radius;
			if (d < 40 && d < bd) { bd = d; best = mo; }
		}
		return best;
	}

	bool FLFromHand(Actor b)
	{
		for (int pn = 0; pn < MAXPLAYERS; pn++)
		{
			if (!playeringame[pn] || !players[pn].mo) continue;
			let mo = players[pn].mo;
			if (mo.Distance2D(b) < 72 && abs(b.pos.z - mo.pos.z) < mo.height + 24) return true;
		}
		return false;
	}

	void FLightning()
	{
		if (!rsqfxgx_flightning)
		{
			if (flSpray.Size()) FLOff();
			return;
		}
		// sprays whose beam is gone have removed themselves
		for (int i = 0; i < flSpray.Size(); i++)
		{
			if (!flSpray[i]) { flSpray.Delete(i); flTarget.Delete(i); i--; }
		}
		int t = level.maptime;
		for (int i = 0; i < beams.Size(); i++)
		{
			let b = beams[i];
			if (!b) { beams.Delete(i); i--; continue; }
			// its spray: made on first sight, at most 6
			int s = 0;
			for (; s < flSpray.Size(); s++) if (flSpray[s].beam == b) break;
			if (s >= flSpray.Size())
			{
				if (flSpray.Size() >= 6) continue;
				let sp = RSQFXG_FLSpray(Actor.Spawn("RSQFXG_FLSpray", b.pos, NO_REPLACE));
				if (!sp) continue;
				sp.beam = b;
				sp.clock = sm;
				sp.phase = random[RSQFXG](0, 40);
				sp.bInvisible = true;   // posed from its first Tick on
				flSpray.Push(sp);
				flTarget.Push(null);
				s = flSpray.Size() - 1;
			}
			if (b.bInvisible) continue;
			Vector3 dir = RSQFXG_FLSpray.BeamDir(b);
			double len = RSQFXG_FLSpray.BeamLen(b);
			Vector3 end = level.Vec3Offset(b.pos, dir * len);
			if (((t + i) % 8) == 0 || (flTarget[s] && flTarget[s].health <= 0)) flTarget[s] = FLBody(end);
			let mo = flTarget[s];
			// THE BODY: arcs crawling over it (two every other tic), sparks and a crackle where the bolt lands
			if (((t + i) & 1) == 0)
			{
				for (int k = 0; k < 2; k++)
				{
					Vector3 at = end + (frandom[RSQFXG](-14, 14), frandom[RSQFXG](-14, 14), frandom[RSQFXG](-24, 10));
					if (mo)
					{
						double r = mo.radius * 0.8;
						at = level.Vec3Offset(mo.pos, (frandom[RSQFXG](-r, r), frandom[RSQFXG](-r, r),
							mo.height * frandom[RSQFXG](0.1, 0.95)));
					}
					let a = Fx(at, sFArc, 6, 1, frandom[RSQFXG](0.35, 0.6), 1.0, (0, 0, frandom[RSQFXG](-0.3, 0.6)), 1.0, 2);
					if (a) a.roll = frandom[RSQFXG](0, 360);
				}
			}
			if (((t + i) % 4) == 0)
			{
				let sk = Fx(end - dir * 4, sFSpark, 7, 1, frandom[RSQFXG](0.5, 0.75), 1.0, -dir * 0.6, 1.0, 2);
				if (sk) sk.roll = frandom[RSQFXG](0, 360);
			}
			if (((t + i) % 6) == 0) Fx(end, sFBurst, 8, 1, 0.3, 0.9, (0, 0, 0), 1.0, 2);
			// THE HAND: the first hop starts at the fingers
			if (!FLFromHand(b)) continue;
			if ((t % 3) == 0) Fx(level.Vec3Offset(b.pos, dir * 3), sFGlow, 4, 1, frandom[RSQFXG](0.45, 0.65), 0.95, (0, 0, 0), 1.0, 2);
			if ((t & 1) == 0)
			{
				let a = Fx(level.Vec3Offset(b.pos, dir * frandom[RSQFXG](2, 10) + (frandom[RSQFXG](-3, 3), frandom[RSQFXG](-3, 3), frandom[RSQFXG](-3, 3))),
					sFArc, 6, 1, frandom[RSQFXG](0.18, 0.28), 1.0, (0, 0, 0), 1.0, 2);
				if (a) a.roll = frandom[RSQFXG](0, 360);
			}
		}
	}
}
