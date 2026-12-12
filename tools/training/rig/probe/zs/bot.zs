// TEST ONLY (proof/training, never ships). The Training Room's scripted player: the off hand's magazine reload (the
// weapon-set proofs' robot, RSQ BD22 VR's RSR, unchanged), an aim bot for the gallery's targets (steers qzt_rhand by the
// gun's own AttackAngle / AttackPitch, presses the trigger when on), and a Wheel bot (opens the ring, sweeps the hand until a
// card it has not taken is lit, takes it with the Wheel's own "wr_grab", the event its trigger press sends).
class TRNP_Bot : EventHandler
{
	int t, k, mode, gi, P, Y, bP, bY, last, stage, stageTic;
	double bA;
	Vector3 cmd;
	bool cmdSet;
	bool found;
	int fP, fY, foundFor;

	static void SetPose(Vector3 flu, double pit, double yaw)
	{
		double rx = 0.25, ry = 1.3, rz = -0.3;
		let rh = CVar.FindCVar('qz_rhand');
		if (rh)
		{
			Array<String> pp;
			rh.GetString().Split(pp, " ", TOK_SKIPEMPTY);
			if (pp.Size() >= 3) { rx = pp[0].ToDouble(); ry = pp[1].ToDouble(); rz = pp[2].ToDouble(); }
		}
		let c = CVar.FindCVar('qzt_lhand');
		if (c) c.SetString(String.Format("%.4f %.4f %.4f %.1f %.1f 0", rx - flu.y / 100.0, ry + flu.z / 100.0, rz - flu.x / 100.0, pit, yaw));
	}
	static void Trig(double v) { let c = CVar.FindCVar('qzt_ltrigger'); if (c) c.SetFloat(v); }
	static void Grip(double v) { let c = CVar.FindCVar('qzt_lgrip'); if (c) c.SetFloat(v); }
	static void Release() { let c = CVar.FindCVar('qzt_lhand'); if (c) c.SetString(""); Trig(-1); Grip(-1); }

	// feedback: move the commanded controller so `now` (a point the hand carries, gun frame) goes to `want`
	void Steer(Vector3 now, Vector3 want, Vector3 ctl, double gain = 0.5)
	{
		if (!cmdSet) { cmd = ctl; cmdSet = true; }
		cmd += (want - now) * gain;
		SetPose(cmd, P, Y);
	}
	void Place(Vector3 ctl) { cmd = ctl; cmdSet = true; SetPose(cmd, P, Y); }
	void SetStage(int ns) { stage = ns; stageTic = level.maptime; k = 0; cmdSet = false; }
	int Age() { return level.maptime - stageTic; }

	// orientation search: 13x13 at 15 deg then 11x11 at 2 deg, scoring ang() two tics after each pose.
	// Returns true while searching. `a` is the angle measured this tic.
	bool Search(double a, Vector3 park)
	{
		if (mode == 0) { gi = 0; bA = 999; mode = 1; }
		if (mode == 3) return false;
		bool coarse = mode == 1;
		int n = coarse ? 169 : 121, w = coarse ? 13 : 11;
		if (gi > 0 && (t % 2) == 0 && a < bA) { bA = a; bP = P; bY = Y; }
		if ((t % 2) == 0) gi++;
		if (gi > n)
		{
			if (coarse) { mode = 2; gi = 0; int cp = bP, cy = bY; bP = cp; bY = cy; return true; }
			mode = 3; P = bP; Y = bY; found = true; fP = bP; fY = bY;
			Console.Printf("BOT t%d hand turn pitch %d yaw %d (%.1f deg)", level.maptime, P, Y, bA);
			return false;
		}
		int g = max(gi - 1, 0);
		if (coarse) { P = -90 + 15 * (g / w); Y = -90 + 15 * (g % w); }
		else { P = bP - 10 + 2 * (g / w); Y = bY - 10 + 2 * (g % w); }
		if (!coarse && gi == 1) { P = bP - 10; Y = bY - 10; }
		Place(park);
		return true;
	}
	void Seed()
	{
		let sd = CVar.FindCVar('rsprobe_seed');
		if (sd && sd.GetString() != "")
		{
			Array<String> q;
			sd.GetString().Split(q, " ", TOK_SKIPEMPTY);
			if (q.Size() >= 2) { bP = q[0].ToInt(); bY = q[1].ToInt(); P = bP; Y = bY; mode = 3; gi = 0; bA = 999; return; }
		}
		if (found) { bP = fP; bY = fY; P = bP; Y = bY; mode = 3; gi = 0; bA = 999; return; }
		mode = 0;
	}

	// ---------------------------------------------------------------- magazine
	void Mag(PlayerPawn mo)
	{
		let s = RSR_ReloadHandler.StateOf(mo);
		if (!s || s.phase == RSR.IDLE || s.phase == RSR.DONE || s.phase == RSR.DROP) { Release(); stage = 0; return; }
		int i = s.gun;
		Vector3 away = RSR_Guns.Well(i) + (-10, 30, -25);
		if (s.phase == RSR.EMPTY)
		{
			if (stage != 1) { SetStage(1); Seed(); }
			Place(away);
			Trig(Age() % 8 < 4 ? 0 : 1);
			return;
		}
		if (s.phase == RSR.CARRY || s.phase == RSR.INSERT)
		{
			Trig(1);
			if (stage != 2) { SetStage(2); }
			double dd, side, ang;
			[dd, side, ang] = s.MagAtWell();
			Vector3 top = s.OffPoint(RSR_Guns.TopInHand(i));
			Vector3 park = RSR_Guns.Well(i) + RSR_Guns.Axis(i) * (RSR_Guns.Mouth(i) + 15) - (top - s.offLocal);
			if (Search(ang, park)) return;
			k++;
			double want = k < 25 ? RSR_Guns.Mouth(i) + 3 : max(RSR_Guns.Mouth(i) + 3 - (k - 25) * 0.7, -1.5);
			Steer(top, RSR_Guns.Well(i) + RSR_Guns.Axis(i) * want, s.offLocal);
			if (k % 10 == 0) Console.Printf("BOT t%d mag %.1f out %.1f off %.0f deg", level.maptime, dd, side, ang);
			return;
		}
		if (s.phase == RSR.SEATED || s.phase == RSR.CHARGE)
		{
			if (stage != 3) { SetStage(3); P = 0; Y = 0; }
			Vector3 palm = s.OffPoint(RSR.PalmGrab());
			Trig(Age() < 8 || Age() > 30 && Age() < 34 ? 0 : (Age() >= 34 ? 1 : 0));
			Steer(palm, RSR_Guns.Grab(i), s.offLocal);
			if (Age() > 60) SetStage(3);
			return;
		}
		if (s.phase == RSR.PULL)
		{
			if (stage != 4) SetStage(4);
			Trig(1);
			k++;
			Vector3 palm = s.OffPoint(RSR.PalmGrab());
			Steer(palm, RSR_Guns.Grab(i) + RSR_Guns.Pull(i) * min(k * 0.8, RSR_Guns.Travel(i) + 2), s.offLocal);
			if (k > 20) Trig(0);
			return;
		}
		if (s.phase == RSR.RELEASED) Trig(0);
	}


	// ---------------------------------------------------------------- aim
	double yawCmd, pitCmd;
	int ySign, pSign, worseY, worseP;
	double lastEY, lastEP;
	static void RHand(String s) { let c = CVar.FindCVar('qzt_rhand'); if (c) c.SetString(s); }
	static void RTrig(double v) { let c = CVar.FindCVar('qzt_rtrigger'); if (c) c.SetFloat(v); }

	bool Reloading(PlayerPawn mo)
	{
		let s = RSR_ReloadHandler.StateOf(mo);
		return s && s.phase != RSR.IDLE && s.phase != RSR.DONE;
	}

	bool IsHost(Actor a)
	{
		let h = RSQCT_Training(EventHandler.Find("RSQCT_Training"));
		if (!h) return false;
		for (int i = 0; i <= RSQCT_Training.NT; i++) if (h.host[i] == a) return true;
		return false;
	}

	Actor Target(PlayerPawn mo)
	{
		Actor best = null; double bd = 1e9;
		let it = ThinkerIterator.Create("Actor");
		Actor a;
		while (a = Actor(it.Next()))
		{
			if (!a.bISMONSTER || a.health <= 0 || a.bDORMANT || !a.bSHOOTABLE || a.bNONSHOOTABLE || a.bFRIENDLY || IsHost(a)) continue;
			double d = mo.Distance3D(a);
			if (d < bd && d < 1200) { bd = d; best = a; }
		}
		return best;
	}

	// steer the main hand so its pointing ray (QuestZDoom: yaw AttackAngle + 90, pitch AttackPitch up, from AttackPos; as
	// RSQ Wheel reads it, wr_Rig handPos / handDir) points at `to`. Returns the errors (degrees).
	double, double Point(PlayerPawn mo, Vector3 to, double basePitch)
	{
		if (ySign == 0) { ySign = 1; pSign = 1; yawCmd = 0; pitCmd = basePitch; }
		Vector3 d = to - mo.AttackPos;
		double want = atan2(d.y, d.x);
		double wantP = atan2(d.z, d.xy.Length());
		double eY = Actor.DeltaAngle(mo.AttackAngle + 90, want);
		double eP = wantP - mo.AttackPitch;
		if (abs(eY) > abs(lastEY) + 0.5 && abs(eY) > 3) { if (++worseY > 6) { ySign = -ySign; worseY = 0; } } else worseY = 0;
		if (abs(eP) > abs(lastEP) + 0.5 && abs(eP) > 3) { if (++worseP > 6) { pSign = -pSign; worseP = 0; } } else worseP = 0;
		lastEY = eY; lastEP = eP;
		yawCmd = clamp(yawCmd + ySign * eY * 0.5, -90, 90);
		pitCmd = clamp(pitCmd + pSign * eP * 0.5, -40, 80);
		RHand(String.Format("0.25 1.3 -0.3 %.1f %.1f 0", pitCmd, yawCmd));
		return eY, eP;
	}

	void Aim(PlayerPawn mo)
	{
		if (Reloading(mo)) { RHand("0.25 1.3 -0.3 0 0 0"); RTrig(0); ySign = 0; return; }
		let a = Target(mo);
		if (!a) { RTrig(0); return; }
		double eY, eP;
		[eY, eP] = Point(mo, a.Pos + (0, 0, a.Height * 0.6), 30);
		bool on = abs(eY) < 2.5 && abs(eP) < 4;
		RTrig(on && (level.maptime % 6) < 3 ? 1 : 0);
		if (level.maptime % 35 == 0) Console.Printf("TRNP t%d aim %s hp %d dist %.0f err %.1f %.1f cmd %.1f %.1f sign %d %d", level.maptime, a.GetClassName(), a.health, mo.Distance3D(a), eY, eP, pitCmd, yawCmd, ySign, pSign);
	}

	override void WorldThingDamaged(WorldEvent e)
	{
		if (e.DamageSource && e.DamageSource.player && e.Thing) Console.Printf("TRNP t%d hit %s for %d (hp %d)", level.maptime, e.Thing.GetClassName(), e.Damage, e.Thing.health);
	}

	// ---------------------------------------------------------------- wheel
	Array<Name> taken;
	int wheelCool, sweep, grabSerial, pressSerial;
	ui int grabSent, pressSent, pressPhase;
	int quadIdx, quadTics;
	Name pendTake;
	int staleTics;
	void Wheel(PlayerPawn mo)
	{
		let it = ServiceIterator.Find("wr_RigService");
		Service svc = it.Next();
		if (!svc) return;
		if (wheelCool > 0) { wheelCool--; return; }
		if (svc.GetInt("IsOpen") != 1)
		{
			pressSerial++;            // UiTick taps the Wheel button
			wheelCool = 20;
			RHand("");
			ySign = 0;
			return;
		}
		// the ring's cards are billboards (wr_BBQuad): point the main hand at each lit one in turn
		Array<Actor> quads;
		let ti = ThinkerIterator.Create("wr_BBQuad");
		Actor q;
		while (q = Actor(ti.Next())) if (!q.bINVISIBLE) quads.Push(q);
		if (quads.Size() == 0) return;
		if (++quadTics > 8) { quadTics = 0; quadIdx = (quadIdx + 1) % quads.Size(); }
		Actor tq = quads[quadIdx % quads.Size()];
		Point(mo, tq.Pos, 30);
		let hov = Weapon(svc.GetObject("HoveredWeapon", "", 0, 0, mo));
		let rw = mo.player.ReadyWeapon;
		if (level.maptime % 35 == 0) Console.Printf("TRNP t%d wheel open quads %d at %d hover %s", level.maptime, quads.Size(), quadIdx, hov ? hov.GetClassName() : 'none');
		// what to take: a gun the booth still wants (read from the Training Room's own handler: test only), else, once
		// nothing wanted has been lit for a while, whatever is lit (a slot's group card opens, the ring changes)
		let trn = RSQCT_Training(EventHandler.Find("RSQCT_Training"));
		bool wanted = false;
		if (hov && trn)
		{
			String hn = hov.GetClassName();
			wanted = trn.wantGuns.Find(hn) < trn.wantGuns.Size() && trn.pickedGuns.Find(hn) == trn.pickedGuns.Size();
		}
		bool stale = ++staleTics > 200;
		if (hov && (wanted || stale))
		{
			staleTics = 0;
			grabSerial++;
			wheelCool = 60;
			Console.Printf("TRNP t%d wheel take %s%s", level.maptime, hov.GetClassName(), wanted ? "" : " (stale)");
		}
	}

	override void UiTick()
	{
		if (grabSent != grabSerial) { grabSent = grabSerial; EventHandler.SendNetworkEvent("wr_grab"); }
		if (pressPhase == 1) { pressPhase = 0; EventHandler.SendNetworkEvent("wr_press", 0); }
		if (pressSent != pressSerial) { pressSent = pressSerial; pressPhase = 1; EventHandler.SendNetworkEvent("wr_press", 1); }
	}

	override void WorldTick()
	{
		let mo = players[consoleplayer].mo;
		if (!mo) return;
		t++;
		let on = CVar.FindCVar('rsprobe_robot');
		int r = on ? on.GetInt() : 0;
		if (r < 2) { if (last >= 2) Release(); last = r; }
		else { if (r != foundFor) { found = false; foundFor = r; } last = r; Mag(mo); }
		let am = CVar.FindCVar('rsprobe_aim');
		if (am && am.GetInt()) Aim(mo);
		let wh = CVar.FindCVar('rsprobe_wheel');
		if (wh && wh.GetInt()) Wheel(mo);
		if (level.maptime % 70 == 0)
		{
			let w = mo.player.ReadyWeapon;
			Console.Printf("TRNP t%d pos %.0f %.0f %.0f ready %s god %d", level.maptime, mo.pos.x, mo.pos.y, mo.pos.z, w ? w.GetClassName() : 'none', (mo.player.cheats & CF_GODMODE) ? 1 : 0);
		}
	}
}
