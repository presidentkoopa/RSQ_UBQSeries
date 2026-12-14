// TEST ONLY (proof/training, never ships). Phase 2's scripted moves, driven through the rig's test-driver hook
// (qzt_rhand / qzt_lhand and the hand buttons, tools/rig/engine/glue/qz_linux_glue.cpp), the swing shape of
// tools/throwrig (READY, a 6-tic wind-up, an 8-tic stroke speeding up to PEAK, 4 tics of follow-through, back to READY):
//   netevent trnp_swing <hand 0 right / 1 left> <kind> <peak cm/s>   kind: 0 jab (straight ahead), 1 throw (20 up),
//            2 hook (across, inward), 3 uppercut (rising), 4 a low jab (the fireball's height)
//            cvar rsprobe_btn: 0 none, 1 the trigger held to the release, 2 the grip held to the release, 3 the palm out
//            (roll rsprobe_palm) through the stroke and rolled back at the release (Distance Grab's carried throw)
//   netevent trnp_send:<event> a1 a2    a mod's own network event, sent from play as the mod sends it
//   netevent trnp_gun <slot>            the first gun of that slot into the main hand
//   rsprobe_pull 1   point the off palm at the alley's far barrel, flick (Distance Grab's pull), palm out to catch; again
//                    with the other roll until the room counts a pull
//   rsprobe_watch 1  sweep the off wrist's turn until the room's watch booth counts the check (Gun Cards' reader)
//   rsprobe_swat 1   a low off-hand jab at each turret fireball as it comes within reach
class TRNP_Moves : EventHandler
{
	int s0, hand, kind, peak, btn;
	bool swinging;
	int pullT, pullTry, watchI, swatCool;
	double yawCmd, pitCmd;
	int ySign, pSign;
	double lastEY;
	int worseY;

	const REACH = 0.75;
	static const double PROF[] = { 0.25, 0.45, 0.65, 0.80, 0.92, 1.0, 1.0, 1.0 };
	static const double FOLL[] = { 0.80, 0.55, 0.30, 0.10 };

	static RSQCT_Training Trn() { return RSQCT_Training(EventHandler.Find("RSQCT_Training")); }
	static void CS(String n, String v) { let c = CVar.FindCVar(n); if (c) c.SetString(v); }
	static void CF(String n, double v) { let c = CVar.FindCVar(n); if (c) c.SetFloat(v); }
	static int CI(String n) { let c = CVar.FindCVar(n); return c ? c.GetInt() : 0; }

	Vector3 Dir()
	{
		Vector3 d = (0, 0, -1);
		if (kind == 1) d = (0, sin(20), -cos(20));
		else if (kind == 2) d = (hand == 1 ? 0.6 : -0.6, 0, -0.8);
		else if (kind == 3) d = (0, 0.8, -0.6);
		return d;
	}

	override void NetworkProcess(ConsoleEvent e)
	{
		let mo = players[e.Player].mo;
		if (!mo) return;
		if (e.Name == "trnp_swing")
		{
			hand = e.Args[0]; kind = e.Args[1]; peak = e.Args[2]; btn = CI("rsprobe_btn");
			s0 = level.maptime; swinging = true;
			Console.Printf("TRNP t%d swing hand %d kind %d peak %d btn %d", level.maptime, hand, kind, peak, btn);
		}
		else if (e.Name.Left(10) == "trnp_send:") EventHandler.SendNetworkEvent(e.Name.Mid(10), e.Args[0], e.Args[1], e.Args[2]);
		else if (e.Name == "trnp_gun")
		{
			let c = mo.player.weapons.GetWeapon(e.Args[0], 0);
			if (c && mo.FindInventory(c)) mo.A_SelectWeapon(c);
			Console.Printf("TRNP t%d gun %s", level.maptime, c ? c.GetClassName() : 'none');
		}
	}

	String Pose(int s, out bool held, out double roll)
	{
		double pk = peak / 100.0;
		bool low = kind == 4;
		Vector3 d = Dir();
		double hx = hand == 1 ? -1 : 1;
		Vector3 sh = (0.18 * hx, low ? 0.90 : 1.40, 0.05);
		Vector3 ready = (0.22 * hx, low ? 0.85 : 1.25, -0.20);
		if (kind == 2) { sh = (0.30 * hx, 1.35, 0.0); }
		if (kind == 3) { sh = (0.15 * hx, 0.95, -0.15); ready = (0.2 * hx, 0.95, -0.15); }
		Vector3 rel = sh + d * REACH;
		double len = 0; for (int i = 0; i < 8; i++) len += PROF[i] * pk / TICRATE;
		Vector3 st = rel - d * len;
		Vector3 p = ready;
		held = s < 33;
		roll = (btn == 3 && s < 33) ? CVar.FindCVar("rsprobe_palm").GetFloat() : 0;
		if (s < 20) p = ready;
		else if (s < 26) { double u = (s - 19) / 6.0; u = u * u * (3 - 2 * u); p = ready + (st - ready) * u; }
		else if (s < 34) { double c = 0; for (int i = 0; i <= s - 26; i++) c += PROF[i] * pk / TICRATE; p = st + d * c; }
		else if (s < 38) { double c = 0; for (int i = 0; i <= s - 34; i++) c += FOLL[i] * pk / TICRATE; p = rel + d * c; }
		else if (s < 68)
		{
			double c = 0; for (int i = 0; i < 4; i++) c += FOLL[i] * pk / TICRATE;
			double u = (s - 37) / 30.0; u = u * u * (3 - 2 * u);
			p = (rel + d * c) + (ready - (rel + d * c)) * u;
		}
		double elev = asin(d.y), az = atan2(-d.x, -d.z);
		return String.Format("%.4f %.4f %.4f %.2f %.2f %.1f", p.x, p.y, p.z, 30 + elev, az, roll);
	}

	void SwingTick()
	{
		int s = level.maptime - s0;
		if (kind == 4 && s < 20) { s0 -= 20 - s; s = 20; }     // the swat: straight into the wind-up
		String hv = hand == 1 ? "qzt_lhand" : "qzt_rhand";
		String tg = hand == 1 ? "qzt_ltrigger" : "qzt_rtrigger", gp = hand == 1 ? "qzt_lgrip" : "qzt_rgrip";
		if (s >= 70) { CS(hv, ""); CF(tg, -1); CF(gp, -1); swinging = false; return; }
		bool held; double roll;
		String pose = Pose(s, held, roll);
		CS(hv, pose);
		double bt = held ? 1 : 0;
		if (s >= 68) bt = -1;
		if (btn == 1) CF(tg, bt);
		if (btn == 2) CF(gp, bt);
		if (s == 33) Console.Printf("TRNP t%d release pose [%s]", level.maptime, pose);
	}

	// the off hand's pointing ray (OffhandAngle + 90, OffhandPitch up) steered onto `to`, the palm rolled
	void PointOff(PlayerPawn mo, Vector3 to, double roll, double pitchAdd = 0)
	{
		if (ySign == 0) { ySign = 1; pSign = 1; yawCmd = 0; pitCmd = 0; }
		Vector3 d = to - mo.OffhandPos;
		double eY = Actor.DeltaAngle(mo.OffhandAngle + 90, atan2(d.y, d.x));
		double eP = atan2(d.z, d.xy.Length()) - mo.OffhandPitch;
		if (abs(eY) > abs(lastEY) + 0.5 && abs(eY) > 3) { if (++worseY > 6) { ySign = -ySign; worseY = 0; } } else worseY = 0;
		lastEY = eY;
		yawCmd = clamp(yawCmd + ySign * eY * 0.5, -90, 90);
		pitCmd = clamp(pitCmd + eP * 0.5, -40, 60);
		CS("qzt_lhand", String.Format("-0.25 1.30 -0.30 %.1f %.1f %.1f", pitCmd + pitchAdd, yawCmd, roll));
	}

	void PullTick(PlayerPawn mo)
	{
		let trn = Trn();
		if (!trn) return;
		if (trn.pulls > 0) { CS("qzt_lhand", ""); CVar.FindCVar("rsprobe_pull").SetInt(0); Console.Printf("TRNP t%d pull counted", level.maptime); return; }
		Actor far = null;
		for (int i = 0; i < trn.barrels.Size(); i++) if (trn.barrelSpot[i] == 3 && trn.barrels[i]) far = trn.barrels[i];
		pullT++;
		double roll = 90;                               // (rig 2026-12-12: the lock came at +90 only)
		double tip = (pullTry / 2) % 2 ? -25 : 25;     // the flick, up in one sign or the other
		if (!far) { pullT = 0; return; }
		Vector3 at = far.pos + (0, 0, far.height / 2);
		if (pullT < 40) PointOff(mo, at, roll);
		else if (pullT == 40) PointOff(mo, at, roll, tip);
		else if (pullT == 41) PointOff(mo, at, roll * 0.5, tip * 1.2);
		else if (pullT < 48) PointOff(mo, at, 0, tip * 1.2);
		else if (pullT < 90) CS("qzt_lhand", String.Format("-0.25 1.30 -0.30 0 0 %.0f", roll));
		else { pullT = 0; pullTry++; ySign = 0; Console.Printf("TRNP t%d pull try %d (roll %.0f) done", level.maptime, pullTry, roll); }
		if (pullT == 40) Console.Printf("TRNP t%d pull flick (roll %.0f, aim err yaw %.1f)", level.maptime, roll, lastEY);
	}

	void WatchTick(PlayerPawn mo)
	{
		let trn = Trn();
		if (trn && (trn.watchTics > 0 || trn.st[8] == RSQCT_Training.ST_PASSED)) return;   // hold the pose that works
		if (level.maptime % 3) return;
		int r = watchI % 24, p = (watchI / 24) % 5;
		watchI++;
		double roll = -180 + 15 * r, pitch = -40 + 25 * p;
		CS("qzt_lhand", String.Format("-0.10 1.45 -0.35 %.0f 0 %.0f", pitch, roll));
		if (r == 0) Console.Printf("TRNP t%d watch sweep pitch %.0f", level.maptime, pitch);
	}

	// the swat: a fast low jab with the off hand (the empty fist; the main hand holds the gun) as a turret fireball comes in on the line ahead; the trigger distance
	// steps through 70..110 units from one fireball to the next
	int swatN;
	void SwatTick(PlayerPawn mo)
	{
		if (swinging || swatCool > 0) { swatCool--; return; }
		let it = ThinkerIterator.Create("Actor");
		Actor a;
		while (a = Actor(it.Next()))
		{
			if (!a.bMISSILE || a.target == mo) continue;
			double d = mo.Distance2D(a);
			if (level.maptime % 10 == 0) Console.Printf("TRNP t%d missile %s %.0f away (z %.0f)", level.maptime, a.GetClassName(), d, a.pos.z - mo.pos.z);
			double at = 70 + 10 * (swatN % 5);
			if (d < at && d > 20)
			{
				hand = 1; kind = 4; peak = 600; btn = 0; s0 = level.maptime; swinging = true; swatCool = 40; swatN++;
				Console.Printf("TRNP t%d swat at %s %.0f away (z %.0f)", level.maptime, a.GetClassName(), d, a.pos.z - mo.pos.z);
				return;
			}
		}
	}

	// the punches: swing after swing (jab, hook, uppercut, low jab, round again) until the heavy bag has all three kinds
	int punchI, punchWait;
	static const int K[] = { 0, 2, 3, 4, 3 };   // the swing kinds, in turn
	void PunchTick(PlayerPawn mo)
	{
		let trn = Trn();
		if (!trn || trn.punchKinds == 7) return;
		if (swinging || --punchWait > 0) return;
		hand = 1; kind = K[punchI % 5]; peak = 550 + 50 * ((punchI / 5) % 3); btn = 0; s0 = level.maptime; swinging = true;
		punchI++; punchWait = 75;
		Console.Printf("TRNP t%d swing hand 1 kind %d peak %d (punch %d, kinds %d)", level.maptime, kind, peak, punchI, trn.punchKinds);
	}

	override void WorldTick()
	{
		let mo = players[consoleplayer].mo;
		if (!mo) return;
		if (swinging) SwingTick();
		if (CI("rsprobe_pull")) PullTick(mo);
		if (CI("rsprobe_watch")) WatchTick(mo);
		if (CI("rsprobe_swat")) SwatTick(mo);
		if (CI("rsprobe_punch")) PunchTick(mo);
	}
}
