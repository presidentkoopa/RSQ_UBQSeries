// TEST ONLY (proof/weaponsets): never shipped. Reads WoS_Reloaded's own fields, the same in the release and the fix.
class PRF_H : EventHandler
{
	int lastSpin, lastPre, preTics, spinStarts, lastRev, revTics, sawLab;
	String lastLab;
	// the off-hand sweep: find a pose on the Rotary Cannon's barrels, then hold it (qzt_lhand)
	int sweepStep; bool sweeping; int bestF, bestU; Array<int> okF, okU;
	int holdF, holdU, offL, offU, offF; bool holding;
	bool trace; Vector3 prevRaw, prevSync; bool havePrev;
	static const String SL[] = { "Ready", "PreSpin", "SpinDown", "WindDown", "Hold", "AltHold", "Fire", "AltFire", "Reload", "StockReload", "RSR_Out", "RSR_Wait", "RevVR", "RevLoop", "RevRefused", "RSVR_SawRun", "Select", "Deselect" };
	static void SetOff(double F, double L, double U)
	{
		double rx = 0.25, ry = 1.3, rz = -0.3, rp = 30;
		let rh = CVar.FindCVar('qz_rhand');
		if (rh)
		{
			Array<String> pp;
			rh.GetString().Split(pp, " ", TOK_SKIPEMPTY);
			if (pp.Size() >= 4) { rx = pp[0].ToDouble(); ry = pp[1].ToDouble(); rz = pp[2].ToDouble(); rp = pp[3].ToDouble(); }
		}
		let c = CVar.FindCVar('qzt_lhand');
		if (c) c.SetString(String.Format("%.4f %.4f %.4f %.1f 0 0", rx - L / 100.0, ry + U / 100.0, rz - F / 100.0, rp));
	}
	static void Release() { let c = CVar.FindCVar('qzt_lhand'); if (c) c.SetString(""); }
	void Apply() { SetOff(holdF + offF, offL, holdU + offU); }
	override void WorldTick()
	{
		let p = players[consoleplayer];
		let mo = p.mo;
		if (!mo) return;
		let w = p.ReadyWeapon;
		if (sweeping)
		{
			// candidates: F 10..90 cm step 5, U -6..6 step 3; 3 tics each, read on the 3rd
			int idx = sweepStep / 3, ph = sweepStep % 3;
			int nF = 17, nU = 5;
			if (idx >= nF * nU)
			{
				sweeping = false;
				// U = 0 row first, else any: the middle of the passing F values
				int pick = -1;
				Array<int> fz;
				for (int i = 0; i < okF.Size(); i++) if (okU[i] == 0) fz.Push(okF[i]);
				if (fz.Size()) { holdF = fz[fz.Size() / 2]; holdU = 0; pick = 1; }
				else if (okF.Size()) { holdF = okF[okF.Size() / 2]; holdU = okU[okU.Size() / 2]; pick = 1; }
				Console.Printf("PRF SWEEP done: %d poses on the barrels; hold F %d U %d (cm, gun frame)%s", okF.Size(), holdF, holdU, pick < 0 ? " NONE FOUND" : "");
				offF = offL = offU = 0;
				holding = pick > 0;
				if (holding) Apply(); else Release();
				return;
			}
			int F = 10 + 5 * (idx % nF), U = -6 + 3 * (idx / nF);
			if (ph == 0) SetOff(F, 0, U);
			if (ph == 2 && w is 'RSQWS_Minigun' && RSQWS_Minigun(w).OffOnBarrels()) { okF.Push(F); okU.Push(U); Console.Printf("PRF SWEEP on F %d U %d", F, U); }
			sweepStep++;
		}
		let mg = RSQWS_Minigun(w);
		// the off hand's move a tic, as the release reads it (raw OffhandPos less pos, world axes) and as the fix reads
		// it (HandSync's hand against the body, in the body's frame); the swipe threshold is 2.5
		Vector3 raw = mo.OffhandPos - mo.pos;
		Vector3 syn = RSVR_HandSync.Flat(RSVR_VRHand.OffPos(mo) - RSVR_HandSync.Body(mo), -mo.angle);
		double rm = havePrev ? (raw - prevRaw).Length() : 0, sm = havePrev ? (syn - prevSync).Length() : 0;
		prevRaw = raw; prevSync = syn; havePrev = true;
		if (trace && mg)
			Console.Printf("PRFT t%d %s spin %d onb %d rawmv %.2f syncmv %.2f ang %.1f pos %.1f %.1f btn %x", level.maptime, lastLab, mg.spinLeft, mg.OffOnBarrels(), rm, sm, mo.angle, mo.pos.x, mo.pos.y, p.cmd.buttons);
		if (mg)
		{
			if (mg.spinLeft > lastSpin) { spinStarts++; Console.Printf("PRF t%d SPINSET left %d (was %d) onbarrels %d", level.maptime, mg.spinLeft, lastSpin, mg.OffOnBarrels()); }
			lastSpin = mg.spinLeft;
		}
		if (w)
		{
			let ps = p.FindPSprite(PSP_WEAPON);
			String lab = "?";
			if (ps && ps.CurState)
				for (int q = 0; q < SL.Size(); q++) { let st = w.FindStateByString(SL[q], true); if (st && ps.CurState.InStateSequence(st)) { lab = SL[q]; break; } }
			if (lab == "PreSpin") preTics++;
			if (lab != lastLab) { lastLab = lab; Console.Printf("PRF t%d STATE %s %s", level.maptime, w.GetClassName(), lab); }
		}
		int rv = RSQWS_Motorsaw.Revving(mo);
		if (rv) revTics++;
		if (rv != lastRev) { lastRev = rv; Console.Printf("PRF t%d REVVING %d", level.maptime, rv); }
	}
	override void WorldLoaded(WorldEvent e) { Console.Printf("PRF t%d MAPSTART %s", level.maptime, level.MapName); lastRev = -1; }
	override void NetworkProcess(ConsoleEvent e)
	{
		let p = players[consoleplayer];
		let mo = p.mo;
		if (!mo) return;
		let w = p.ReadyWeapon;
		if (e.Name ~== "prf_reserve")	// the reserve to MaxAmount - Args[0]
		{
			if (w && w.Ammo1) w.Ammo1.Amount = max(0, w.Ammo1.MaxAmount - e.Args[0]);
			return;
		}
		if (e.Name ~== "prf_ammo")
		{
			if (w && w.Ammo1 && w.Ammo2)
				Console.Printf("PRFAMMO t%d %s mag %d reserve %d (max %d) total %d", level.maptime, w.GetClassName(), w.Ammo2.Amount, w.Ammo1.Amount, w.Ammo1.MaxAmount, w.Ammo2.Amount + w.Ammo1.Amount);
			return;
		}
		if (e.Name ~== "prf_sweep") { sweeping = true; sweepStep = 0; okF.Clear(); okU.Clear(); holding = false; return; }
		if (e.Name ~== "prf_off") { offF = e.Args[0]; offL = e.Args[1]; offU = e.Args[2]; if (holding) Apply(); return; }	// cm from the held pose
		if (e.Name.Left(9) ~== "prf_exit:")	// the exit to that map, no intermission (as an exit line: inventory travels)
		{
			Console.Printf("PRF t%d EXIT to %s", level.maptime, e.Name.Mid(9));
			level.ChangeLevel(e.Name.Mid(9), 0, CHANGELEVEL_NOINTERMISSION);
			return;
		}
		if (e.Name ~== "prf_trace") { trace = e.Args[0] != 0; return; }
		if (e.Name ~== "prf_release") { holding = false; Release(); return; }
		if (e.Name ~== "prf_count")	// a phase's totals, then reset
		{
			Console.Printf("PRFCOUNT t%d prespin_tics %d spin_sets %d revving_tics %d | ang %.1f pos %.1f %.1f", level.maptime, preTics, spinStarts, revTics, mo.angle, mo.pos.x, mo.pos.y);
			preTics = 0; spinStarts = 0; revTics = 0;
			return;
		}
		if (e.Name ~== "prf_saw")
		{
			let s = RSQWS_Motorsaw(w);
			if (s) Console.Printf("PRFSAW t%d revUntil %d coolUntil %d", level.maptime, s.revUntil, s.coolUntil);
			else Console.Printf("PRFSAW t%d no saw up", level.maptime);
			return;
		}
	}
}
