// RSQ Saber -- THE THROWN SABER: its flight out and home, and the lock-on marks.
// (work order item 16, 2026-12-23, codereads/QuestSaber.md section 8: zscript.txt was one file of 7,900 lines. It is
// split into five parts by job, MOVED and not rewritten; zscript.txt keeps the shared small things and the handlers.)


// ==========================================================================================================
// THE THROWN SABER: a real model in the room. Hold fire to paint up to ubqs_locks enemies in front of your
// hand, let go with the hand snapping forward to throw -- it flies to each in turn, Captain America style, cutting them, then comes home.
// Nothing painted: it flies straight out to ubqs_throw_range. It spins in the plane your wrist gives it (flat
// like a disc, or end over end), lights its second blade as it leaves your hand, turns shots it passes, and
// burns a trail into any wall or floor its blades touch. Then it comes back to your hand; a saber that cannot get
// home falls, lies flat and SHUTS OFF. Fire or alt fire calls it back -- a Force pull: it lights, lifts and flies to you. Walk over it to take it.
//
// IT MOVES ITSELF, with TryMove and +THRUACTORS: monsters do not stop it (the spinning blade cuts them),
// walls do. The engine's own Tick still runs every tic with no speed, so the renderer has last tic's position
// and angles and slides the model between them -- a 90 Hz spin, not a 35 Hz one.
// ==========================================================================================================
class UBQS_Thrown : Actor
{
	enum EPhase { PH_OUT, PH_ROUTE, PH_HOME, PH_FALL, PH_REST, PH_PULL }

	UBQS_SaberBase launcher;
	int    col;
	bool   dbl;
	double bladeLen;
	int    phase;
	int    age, phaseAge;
	Array<Actor> route;
	int    leg;
	bool   legHit;
	Vector3 dir;              // where it is flying, unit
	double flown;
	double fallV;
	double range;
	Vector3 drift;            // a lob's sideways motion, as it falls
	bool   vertical;          // spin end over end (else flat, like a disc)
	double spinPhase;
	int    burnQuiet;
	private Array<Actor> cutWho;
	private Array<int>   cutWhen;
	int    extraHops;         // SABER THROW (Gun Bonsai): enemies it still finds on its own when the route is done
	int    barrage;           // SABER BARRAGE: -1 no patch (it cuts on the way home as always), 0 it does not, 1+ its level
	int    passes;            // RETURNING BLADE: times it flies its marks again before it comes home
	double cutDmg;            // a cut's base damage, for Barrage's share
	private int    litRgb;
	private int    litRad;

	Default
	{
		Radius 6;
		Height 6;
		Speed 26;
		+NOGRAVITY
		+THRUACTORS
		+DONTSPLASH
		+NOTELEPORT
		+NOTRIGGER
		+DROPOFF
		+NOBLOCKMONST
		+INTERPOLATEANGLES
		DamageType "Saber";
		Obituary "%o was cut down by %k's thrown lightsaber.";
	}

	void Launch(Vector3 d, bool vert)
	{
		dir = d;
		vertical = vert;
		angle = VectorAngle(d.x, d.y);
		spinPhase = angle;
		leg = 0;
		SetPhase(route.Size() > 0 ? PH_ROUTE : PH_OUT);
		if (phase == PH_ROUTE) NextLeg(false);
	}

	bool IsLit() { return phase != PH_REST && !(phase == PH_FALL && phaseAge >= 6); }
	private void SetPhase(int p) { phase = p; phaseAge = 0; }

	// THE FORCE PULL (fire or alt fire with the saber out of your hand)
	void Recall()
	{
		if (phase == PH_PULL || phase == PH_HOME) return;
		if (phase == PH_REST) A_StartSound(UBQS_Font.On(), CHAN_BODY, 0, 0.7);     // a dark saber relighting
		ClearRoute();
		SetPhase(PH_PULL);
	}

	private void ClearRoute()
	{
		route.Clear();
		UBQS_LockMark.ClearAll(launcher);
	}

	// THE NEXT LIVING TARGET ON THE ROUTE, or the way home when there are none left
	private void NextLeg(bool advance)
	{
		if (advance) leg++;
		legHit = false;
		// THE CUT CLOCK RUNS ACROSS LEGS (rig check 2026-11-27 QuestSaber #24): clearing cutWho here let the monster
		// just cut on this leg be cut again the very next tic, as the saber turned for the next leg still within a
		// blade of it -- every marked throw cut each mark on two tics in a row. "Each at most every 10 tics" holds now;
		// reaching a mark still ends its leg without a cut (the d < radius + 10 test in PH_ROUTE).
		while (leg < route.Size())
		{
			Actor t = route[leg];
			if (t && t.health > 0 && t.bShootable) return;
			leg++;
		}
		// RETURNING BLADE: round the marks again while any is still standing
		if (passes > 0 && RouteAlive())
		{
			passes--;
			leg = 0;
			NextLeg(false);
			return;
		}
		if (ExtraHop()) return;
		ClearRoute();
		Done();
	}
	private bool RouteAlive()
	{
		for (int i = 0; i < route.Size(); i++) if (route[i] && route[i].health > 0 && route[i].bShootable) return true;
		return false;
	}
	// SABER THROW: the route is done (or a free throw ran out of range) -- fly on to the nearest
	// enemy it can see that it has not already visited, while it has hops left
	private bool ExtraHop()
	{
		if (extraHops <= 0 || !master) return false;
		Actor best = null;
		double bd = 512.0;
		let it = BlockThingsIterator.Create(self, 512.0);
		while (it.Next())
		{
			Actor mo = it.thing;
			if (!mo || mo == master || !mo.bIsMonster || !mo.bShootable || mo.health <= 0 || mo.bFriendly) continue;
			if (route.Find(mo) < route.Size()) continue;
			double d = Distance3D(mo);
			if (d >= bd) continue;
			if (!CheckSight(mo, SF_IGNOREVISIBILITY)) continue;
			bd = d;
			best = mo;
		}
		if (!best) return false;
		extraHops--;
		route.Push(best);
		leg = route.Size() - 1;
		legHit = false;
		if (phase != PH_ROUTE) SetPhase(PH_ROUTE);
		if (launcher) UBQS_LockMark.MarkFor(launcher, best);
		return true;
	}
	// THE THROW IS OVER: home (a throw that falls where it is went with ubqs_throw; the Lob went 2026-12-07)
	private void Done()
	{
		SetPhase(PH_HOME);
	}

	override void Tick()
	{
		if (!launcher || !master || master.health <= 0 || launcher.owner != master)
		{
			// NOT ClearAll(null) -- a null launcher is one of the reasons we are in here, and ClearAll
			// reads null as every mark of every saber of every player.
			if (launcher) UBQS_LockMark.ClearAll(launcher);
			if (launcher && launcher.thrown == self) launcher.thrown = null;
			Destroy();
			return;
		}
		Super.Tick();
		if (bDestroyed) return;
		age++;
		phaseAge++;
		if (burnQuiet > 0) burnQuiet--;
		if (age > 35 * 12 && phase < PH_HOME) { ClearRoute(); Done(); }
		double sp = Speed;
		switch (phase)
		{
		case PH_OUT:
			if (!Fly(dir * sp)) { Bang(); ClearRoute(); Done(); break; }
			flown += sp;
			if (flown >= (range > 0 ? range : 512.0 /* fixed: was ubqs_throw_range, never a setting */)) { if (!ExtraHop()) Done(); }
			break;
		case PH_ROUTE:
		{
			Actor t = (leg < route.Size()) ? route[leg] : null;
			if (!t || t.health <= 0 || legHit) { NextLeg(true); break; }
			Vector3 to = level.Vec3Diff(pos, (t.pos.xy, t.pos.z + t.height * 0.5));
			double d = to.Length();
			if (d < t.radius + 10.0) { legHit = true; break; }
			// IT CURVES IN (2026-11-25): the first leg turns from the line it was thrown on, TURN_DEG a tic; later legs
			// (it is already flying the route) and the last 96 units go straight
			dir = leg == 0 ? UBQS_Throw.Turn(dir, to / max(d, 0.001), d, 96.0) : to / max(d, 0.001);
			// a wall in the way: it slips past (the Force), rather than drop the route
			bNoClip = false;
			if (!Fly(dir * min(sp * 1.15, d)))
			{
				Bang();
				bNoClip = true;
				Fly(dir * min(sp, d));
			}
			else bNoClip = false;
			break;
		}
		case PH_HOME:
		case PH_PULL:
		{
			// HOME, to the hand wherever it has gone. Through walls if it must: the Force does not path-find.
			Vector3 to = level.Vec3Diff(pos, launcher.HandPos());
			// NEVER DIVIDE BY IT. Once the step is min(hs, d) == d the saber lands exactly on the hand
			// point, so d really does reach 0 whenever two tics read the same pose (a hitch) -- and to / d
			// then poisons dir, step and the actor's own position with NaN, with no PH_PULL timeout to
			// recover from it: the hilt is gone for the rest of the level. PH_ROUTE already guards this.
			double d = max(to.Length(), 0.001);
			// IT HAS TO HAVE LEFT BEFORE IT CAN COME BACK. Catch() fires inside 26 units and the saber is
			// SPAWNED at the hand, so a throw that ends at once is already inside its own catch radius:
			// catch, destroy, return to hand, thrown again next release -- a hilt flickering at the hand.
			// ONLY THE CATCH WAITS. An earlier build put this test above the movement, which stopped the
			// saber flying at all for its first 17 tics and left it hanging in the air.
			if (d < 26.0 && age >= 17) { Catch(); return; }
			double hs = (phase == PH_PULL) ? min(10.0 + phaseAge * 2.0, 34.0) : 30.0;
			Vector3 step = to / d * min(hs, d);
			if (phase == PH_PULL && phaseAge < 8) step = (0, 0, 3.0);        // it lifts off the floor first
			else dir = to / d;
			bNoClip = true;
			Fly(step);
			if (phase == PH_HOME && phaseAge > 140) { fallV = 0; bNoClip = false; SetPhase(PH_FALL); }
			break;
		}
		case PH_FALL:
		{
			bNoClip = false;
			if (drift.Length() > 0.05)
			{
				if (!TryMove(pos.xy + drift.xy, true)) drift = (0, 0, 0);
				drift *= 0.92;
			}
			fallV = min(fallV + 1.0, 20.0);
			double z = pos.z - fallV;
			if (z <= floorz)
			{
				z = floorz;
				SetPhase(PH_REST);
				A_StartSound("ubqs/drop", CHAN_BODY);
				A_StartSound(UBQS_Font.Off(), CHAN_AUTO);
			}
			SetOrigin((pos.xy, z), true);
			break;
		}
		case PH_REST:
			// lying flat and dark; walk over it to take it back
			if (Distance2D(master) < master.radius + 24 && abs(master.pos.z - pos.z) < 48) { Catch(); return; }
			if (pos.z > floorz + 0.5) { fallV = 0; SetPhase(PH_FALL); }
			break;
		}
		if (bDestroyed) return;
		Look();
		if (!IsLit()) return;
		if (age % 9 == 1) A_StartSound("ubqs/spin", CHAN_BODY, 0, 0.8);
		SpinCut();
		SpinDeflect();
		BurnTrail();
	}

	// ONE STEP: up or down first (clamped to the room), then across with TryMove, which walls stop and
	// monsters (+THRUACTORS) do not. False when a wall stopped it.
	private bool Fly(Vector3 step)
	{
		double z = clamp(pos.z + step.z, floorz, max(floorz, ceilingz - height));
		bool hitFlat = !bNoClip && abs((pos.z + step.z) - z) > 0.5;
		SetZ(z);
		if (!TryMove(pos.xy + step.xy, true)) return false;
		if (hitFlat) { Bang(); return false; }
		return true;
	}
	// A WALL OR THE FLOOR IN THE WAY: a clang, at most every few tics (no sparks -- the owner, 10-01)
	private int bangQuiet;
	private void Bang()
	{
		if (level.maptime - bangQuiet < 6) return;
		bangQuiet = level.maptime;
		A_StartSound("ubqs/wall", CHAN_AUTO, 0, 0.7);
	}

	private void Catch()
	{
		Glow(false);
		ClearRoute();
		if (launcher) launcher.Caught();
		Destroy();
	}

	// THE BLADE'S DIRECTION as it is drawn this tic (the model's +X), from its angle and pitch
	Vector3 BladeVec() { return (cos(pitch) * cos(angle), cos(pitch) * sin(angle), -sin(pitch)); }

	// THE LOOK: lit and spinning in the air, still and dark at rest.
	private void Look()
	{
		double spin = 14.0 /* fixed: was ubqs_throw_spin, never a setting */;
		if (phase == PH_REST) { pitch = 0; roll = 0; }
		else
		{
			double rate = (phase == PH_FALL) ? spin * max(0.0, 1.0 - phaseAge / 25.0) : spin;
			spinPhase += rate;
			if (vertical) { angle = VectorAngle(dir.x, dir.y); pitch = spinPhase; }
			else { angle = spinPhase; pitch = (phase == PH_FALL) ? pitch * 0.85 : -6.0; }
		}
		String sn = String.Format("U%s%sT", UBQS_Data.Col(col), dbl ? "D" : "S");
		sprite = GetSpriteIndex(sn);
		frame = IsLit() ? 0 : 1;
		Glow(IsLit());
	}

	// ONE ATTACHED LIGHT while lit (none when ubqs_lights is 0), re-attached only when it changes
	private void Glow(bool on)
	{
		int rgb = 0, rad = 0;
		if (on && UBQS_Data.I(master, "ubqs_lights", 1) > 0) { rgb = UBQS_Data.Rgb(col); rad = int(24.0 + bladeLen * 0.9) / 4 * 4; }
		if (rgb == litRgb && rad == litRad) return;
		litRgb = rgb;
		litRad = rad;
		UBQS_FakeLights.Remove(self, 'UBQS');
		if (rad > 0) UBQS_FakeLights.Attach(self, 'UBQS', DynamicLight.PointLight, rgb, rad, 0, DynamicLight.LF_ATTENUATE);
	}

	// THE TRAIL: a blade that reaches a wall, the floor or the ceiling as it spins scorches it (no sparks --
	// the owner, 10-01). One trace per blade per tic; one scorch every three tics at most (decals are not free).
	private void BurnTrail()
	{
		if (!1 /* fixed: was ubqs_burn, never a setting */) return;
		Vector3 b = BladeVec();
		BurnAlong(b);
		if (dbl) BurnAlong(-b);
	}
	private transient UBQS_Tracer burnTr;
	private void BurnAlong(Vector3 d)
	{
		// 2026-12-12 code read: the cooldown first (nothing before it had a side effect), and one tracer kept, not two new
		// ones a tic
		if (burnQuiet > 0) return;
		if (!burnTr) burnTr = new("UBQS_Tracer");
		let tr = burnTr;
		if (!tr.Trace(pos, CurSector, d, bladeLen, 0, 0xFFFFFFFF, true)) return;
		int ht = tr.Results.HitType;
		if (ht == TRACE_HitNone || ht == TRACE_HitActor) return;
		burnQuiet = 3;
		A_StartSound("ubqs/burn", CHAN_AUTO, 0, 0.6);
		A_SprayDecal("UBQS_Burn", bladeLen + 8.0, (0, 0, 0), d);
		if (ht == TRACE_HitWall) UBQS_FX.Fx(tr.Results.HitPos - d * 1.5, 'UXEM', 1, 18, 0.14, 0.8, -1, 0.97);
	}

	// THE SPINNING BLADE: a disc as wide as the blade is long, around wherever it is
	private void SpinCut()
	{
		// SABER BARRAGE (Gun Bonsai VR): on the way home it cuts only once learned, for its share of a cut
		bool homeward = phase == PH_HOME || phase == PH_PULL;
		if (homeward && barrage == 0) return;
		double reach = bladeLen;
		let it = BlockThingsIterator.Create(self, reach + 32.0);
		while (it.Next())
		{
			Actor mo = it.thing;
			if (!mo || mo == master || mo == self || !mo.bShootable || mo.health <= 0) continue;
			if (mo.bFriendly && master.player) continue;
			if (mo.player && !deathmatch) continue;
			if (Distance2D(mo) > reach + mo.radius) continue;
			// NOT THROUGH THE WALL -- and the HILT is the eye here, not the thrower, which is right for a
			// blade flying down a corridor away from you.
			if (1 /* fixed: was ubqs_cut_los, never a setting */ && !CheckSight(mo, SF_IGNOREVISIBILITY)) continue;
			double mz = mo.pos.z + mo.height * 0.5;
			if (abs(mz - pos.z) > mo.height * 0.5 + reach * (vertical ? 1.0 : 0.3)) continue;
			int i = cutWho.Find(mo);
			if (i < cutWho.Size() && level.maptime - cutWhen[i] < 10) continue;
			// UBQS_Thrown is an Actor, not Inventory: there is no UF()/UInt() here, only UBQS_Data.F(master,
			// ...). ubqs_dmg_thrown was a bare 1.5 -- the hardest-hitting attack in the mod, against the
			// swing's 0.5-2.0, with ubqs_damage moving both together.
			int dmg = int(ubqs_damage * 1.5 /* fixed: was ubqs_dmg_thrown, never a setting */);
			if (homeward && barrage > 0) { dmg = int(cutDmg * UBQS_Upg.Num("SaberBarrage.share", barrage, 0.65)); UBQS_Upg.Touch("barrage", master, mo); }
			if (!mo.bNoBlood) mo.SpawnBlood((mo.pos.xy, mz), angle, dmg);
			mo.DamageMobj(self, master, dmg, 'Saber', DMG_THRUSTLESS);
			A_StartSound(mo.bNoBlood ? "ubqs/wall" : "ubqs/hit", CHAN_AUTO, 0, 1.0 /* fixed: was ubqs_vol_hit, never a setting */);
			if (phase == PH_ROUTE && leg < route.Size() && route[leg] == mo) legHit = true;
			if (i < cutWho.Size()) cutWhen[i] = level.maptime;
			else { cutWho.Push(mo); cutWhen.Push(level.maptime); }
		}
		for (int k = cutWho.Size() - 1; k >= 0; k--)
			if (!cutWho[k] || cutWho[k].health <= 0) { cutWho.Delete(k); cutWhen.Delete(k); }
	}
	private void SpinDeflect()
	{
		if (!1 /* fixed: was ubqs_deflect, never a setting */) return;
		// the missiles in flight, as in Deflect (a projectile is never in the blockmap)
		let mem = UBQS_Memory.Get();
		int mn = mem ? mem.missiles.Size() : 0;
		for (int mi = mn - 1; mi >= 0; mi--)
		{
			Actor mo = mem.missiles[mi];
			if (!mo || !mo.bMissile || mo == self || mo.target == master || mo is "UBQS_Thrown") continue;
			if (mo.target && mo.target.bFriendly && !mo.target.player && !deathmatch) continue;	// 2026-12-12 code read: an ally's shot is not turned back on it
			if (Distance3D(mo) > bladeLen + 64.0 + mo.radius) continue;
			// ...and a flying blade does not turn shots on the far side of a wall
			if (1 /* fixed: was ubqs_cut_los, never a setting */ && !CheckSight(mo, SF_IGNOREVISIBILITY)) continue;
			if (Distance3D(mo) < bladeLen + mo.radius) launcher.BatBack(mo, BladeVec());
		}
	}

	States
	{
	Spawn:
		UBST A -1;
		Stop;
	}
}

// ---- THE LOCK MARK: a diamond over each enemy you painted ------------------------------------------------
// The series' lock diamond (owner-approved mock-up, 2026-11-02): an outer RING in the CHOSEN BLADE COLOUR round a
// WHITE CENTRE, 48x48, four frames. Sprites UBLR (the ring) and UBLC (the centre) are the saber's own lumps, so no
// two mods share one and neither cares which loads first. The ring is white art drawn AddShaded and shaded every
// tic with the colour of the saber that painted it (UBQS_SaberBase.RgbNow: ubqs_color for the main hand,
// ubqs_color_off for the off hand), so a blade recoloured in the menu recolours its marks at once. The centre is a
// second actor (UBQS_LockCentre), drawn Add and unshaded, that copies the ring's place, size, alpha, frame and
// visibility every tic (ShieldSaw's SSQ_LockCentre pattern). Size: 0.35. The blade colour is the player's own pick, as
// the blade is: the same 4-frame, 3-tic loop it always had.
class UBQS_LockMark : Actor
{
	Actor who;          // the saber it was painted for
	Actor centre;       // its white centre (UBQS_LockCentre)
	Default
	{
		Scale 0.35;
		Alpha 0.95;
		RenderStyle "AddShaded";
		+NOINTERACTION
		+NOBLOCKMAP
		+BRIGHT
		+NOGRAVITY
		+NOTONAUTOMAP
		+FORCEXYBILLBOARD
	}
	static void MarkFor(Actor saber, Actor target)
	{
		if (!target) return;
		let m = UBQS_LockMark(Actor.Spawn("UBQS_LockMark", (target.pos.xy, target.pos.z + target.height + 8)));
		if (m) { m.tracer = target; m.who = saber; m.Follow(); }
	}
	// Gather first, destroy after: a mark's OnDestroy destroys its centre, which is usually the very next thinker
	// in the list, and destroying it under a running ThinkerIterator ended the walk after the first mark (rig check
	// 2026-11-27 QuestSaber #20: one of five marks cleared, four stayed and the next paint stacked on them).
	static void ClearAll(Actor saber)
	{
		let it = ThinkerIterator.Create("UBQS_LockMark");
		UBQS_LockMark m;
		Array<UBQS_LockMark> gone;
		while (m = UBQS_LockMark(it.Next()))
			if (!saber || m.who == saber) gone.Push(m);
		for (int i = 0; i < gone.Size(); i++)
			if (gone[i] && !gone[i].bDestroyed) gone[i].Destroy();
	}
	// the ring in its saber's blade colour, and the centre on it
	void Follow()
	{
		let sb = UBQS_SaberBase(who);
		SetShade(sb ? sb.RgbNow() : UBQS_Data.Rgb(0));
		if (!centre) centre = Spawn("UBQS_LockCentre", pos);
		if (!centre) return;
		if (centre.pos != pos) centre.SetOrigin(pos, true);
		centre.scale = scale;
		centre.alpha = alpha;
		centre.frame = frame;
		centre.bInvisible = bInvisible;
	}
	override void Tick()
	{
		Super.Tick();
		if (bDestroyed) return;
		if (!who || !tracer || tracer.health <= 0) { Destroy(); return; }
		SetOrigin((tracer.pos.xy, tracer.pos.z + tracer.height + 8), true);
		Follow();
	}
	override void OnDestroy()
	{
		if (centre) centre.Destroy();
		Super.OnDestroy();
	}
	States
	{
	Spawn:
		UBLR ABCD 3 Bright;
		Loop;
	}
}

// the white centre of the saber's lock diamond: posed by its UBQS_LockMark every tic, never on its own
class UBQS_LockCentre : Actor
{
	Default
	{
		Scale 0.35;
		Alpha 0.95;
		RenderStyle "Add";
		+NOINTERACTION
		+NOBLOCKMAP
		+BRIGHT
		+NOGRAVITY
		+NOTONAUTOMAP
		+FORCEXYBILLBOARD
	}
	States
	{
	Spawn:
		UBLC A -1 Bright;	// the frame letter is copied from the ring every tic
		Stop;
	}
}
