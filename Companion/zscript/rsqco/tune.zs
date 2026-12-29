// RSQ Companion: HIS NUMBERS, AS SETTINGS. MADE BY the menu pass of 2026-12-24. Run on the rig: notes/TO_TEST.md.
//
// THE OWNER, 2026-12-24 12:47: "our in game options menu, it needs to be extensive but simplistic, with many fine details
// behind a Test and Debug screen ... BD22 Reloaded is the standard beareer".
//
// Each of these was a const in the file that uses it, under the same name, so nothing that uses one changed. Every default is
// what the const was (checked when this was made). Read once a second and when he is made, so a change in the menu is seen
// within a second. A number the menu gives in seconds is tics here.

extend class RSQCO_Marine
{
	int REACT, DOWN_FOR, DOWN_LESS, SH_STIMS, SH_HURT, SH_NADES, NADE_START, NADE_MOST;
	int NADE_CROWD, NADE_EVERY, SAW_EVERY, HKK_EVERY, WH_EVERY, GT_MINES, GT_DECOYS, CALL_EVERY;
	int SG_WEAK, SG_EVERY, IDLE_EVERY_LO, DU_READY, HU_HEAD, HU_REST, LP_DARK, IDLE_EVERY_HI;
	int LP_BRIGHT, SQ_EVERY;
	double HOLD_OUT, SIGHT, TN_HURT, BN_SHARE, DU_ERR, TN_LAMP, LP_REACH, LP_OUTER;
	double LP_CONE, LP_CM, LP_X, LP_Y, LP_Z, TN_STEPS, HOLD_IN, LP_INNER;
	bool tnSet;

	private int TnI(Name n, int d) { CVar c = CVar.FindCVar(n); return c != null ? c.GetInt() : d; }
	private double TnF(Name n, double d) { CVar c = CVar.FindCVar(n); return c != null ? c.GetFloat() : d; }

	override void BeginPlay()
	{
		Super.BeginPlay();
		TuneNow();
	}

	// (marine.zs Tick, first thing. Fifty settings looked up by name: not all of a squad on one tic)
	void TuneTick() { if (!tnSet || (level.maptime + mate * 12) % 35 == 0) TuneNow(); }

	private void TuneNow()
	{
		tnSet = true;
		HOLD_OUT = TnI("rsqco_n_follow", 128);
		SIGHT = TnI("rsqco_n_sight", 1024);
		REACT = TnI("rsqco_n_react", 9);
		TN_HURT = TnF("rsqco_n_damage", 1.0);
		BN_SHARE = TnF("rsqco_n_share", 0.35);
		DOWN_FOR = TnI("rsqco_n_downtime", 20) * 35;
		DOWN_LESS = TnI("rsqco_n_downless", 6) * 35;
		SH_STIMS = TnI("rsqco_n_stims", 2);
		SH_HURT = TnI("rsqco_n_stimat", 35);
		SH_NADES = TnI("rsqco_n_giftnades", 2);
		NADE_START = TnI("rsqco_n_nadestart", 2);
		NADE_MOST = TnI("rsqco_n_nademost", 4);
		NADE_CROWD = TnI("rsqco_n_nadecrowd", 3);
		NADE_EVERY = TnI("rsqco_n_nadeevery", 20) * 35;
		SAW_EVERY = TnI("rsqco_n_sawevery", 8) * 35;
		HKK_EVERY = TnI("rsqco_n_hookevery", 10) * 35;
		WH_EVERY = TnI("rsqco_n_whipevery", 3) * 35;
		GT_MINES = TnI("rsqco_n_mines", 2);
		GT_DECOYS = TnI("rsqco_n_decoys", 1);
		CALL_EVERY = TnI("rsqco_n_callevery", 6) * 35;
		SG_WEAK = TnI("rsqco_n_retreathealth", 40);
		SG_EVERY = TnI("rsqco_n_retreatevery", 45) * 35;
		IDLE_EVERY_LO = TnI("rsqco_n_idleevery", 30) * 35;
		DU_READY = TnI("rsqco_n_duelready", 3) * 35;
		DU_ERR = TnF("rsqco_n_duelaim", 5.0);
		SQ_EVERY = TnI("rsqco_n_flankevery", 12) * 35;
		HU_HEAD = TnI("rsqco_n_hunthead", 10) * 35;
		CU_ODDS = TnI("rsqco_n_cutoff", 60);
		HU_REST = TnI("rsqco_n_huntrest", 20) * 35;
		TN_LAMP = TnF("rsqco_n_lampbright", 1.0);
		LP_DARK = TnI("rsqco_n_lampdark", 112);
		LP_REACH = TnI("rsqco_n_lampreach", 768);
		LP_OUTER = TnI("rsqco_n_lampwide", 14);
		LP_CONE = TnI("rsqco_n_lamplong", 128);
		LP_CM = TnI("rsqco_n_lampsize", 12);
		LP_X = TnF("rsqco_n_lampx", 2.4);
		LP_Y = TnF("rsqco_n_lampy", 4.9);
		LP_Z = TnF("rsqco_n_lampz", 6.8);
		TN_STEPS = TnF("rsqco_n_stepvol", 1.0);
		HOLD_IN = HOLD_OUT * 0.625;
		IDLE_EVERY_HI = IDLE_EVERY_LO * 3 / 2;
		LP_BRIGHT = LP_DARK + 24;
		LP_INNER = LP_OUTER - 8.0;
		PeTune();                       // (who he is: people.zs)
		MateTune();                     // (mates.zs)
		DrTune();                       // (director.zs)
	}
}

// ---- HIS OWN TIME, BY PART (Test and Debug only; with it off not a clock is read). NOT COMPILED, NOT RUN.
// The log had one number for the whole of him (handler.zs ownMs), and nobody could say from it what of three marines is dear. Now one line every ten
// seconds for each: what each part costs a tic, which is the dearest, and the longest tic there was, with the part that made it so.
//   senses     what he knows and hears: brain, signals, sharp, his numbers     choosing   which monster, and his aim (Fight, but for the shot)
//   moving     the rest of his thinking, and the engine moving him             body       his pieces, his lamp, what is in his hands
//   shot       his laser, and the rounds themselves with all they set off
// Each moment is counted once: a part that begins inside another stops the other's clock until it is over. The squad, the level and the chart have lines of
// their own (squad.zs, tacmind.zs, mapway.zs). What the engine does to DRAW him is in none.
extend class RSQCO_Marine
{
	enum ECkPart { CK_SENSE, CK_PICK, CK_MOVE, CK_BODY, CK_SHOT, CK_COUNT }
	const CK_EVERY = 350;
	transient double ckNow[CK_COUNT], ckSum[CK_COUNT];
	transient double ckAt, ckAll, ckLong;
	transient int ckPart, ckTics, ckLongPart, ckLongTic;
	transient bool ckOn;

	void CkBegin()
	{
		for (int i = 0; i < CK_COUNT; i++) ckNow[i] = 0;
		ckOn = true; ckPart = CK_SENSE;
		ckAt = MSTimeF();
	}
	// this part from now on; the answer is the one it was, to go back to
	int CkTo(int part)
	{
		int was = ckPart;
		if (!ckOn) return was;
		double t = MSTimeF();
		ckNow[was] += t - ckAt;
		ckAt = t; ckPart = part;
		return was;
	}
	void CkEnd()
	{
		CkTo(CK_SENSE);
		ckOn = false;
		double all = 0; int most = 0;
		for (int i = 0; i < CK_COUNT; i++)
		{
			ckSum[i] += ckNow[i]; all += ckNow[i];
			if (ckNow[i] > ckNow[most]) most = i;
		}
		ckAll += all; ckTics++;
		if (all > ckLong) { ckLong = all; ckLongPart = most; ckLongTic = level.maptime; }
		if ((level.maptime + mate) % CK_EVERY != 0) return;
		static const String CK_NAMES[] = { "senses", "choosing", "moving", "body", "shot" };
		int dear = 0;
		for (int i = 1; i < CK_COUNT; i++) if (ckSum[i] > ckSum[dear]) dear = i;
		double n = max(ckTics, 1);
		Console.Printf("RSQCO TIME marine %d: %.3f ms a tic: senses %.3f, choosing %.3f, moving %.3f, body %.3f, shot %.3f; dearest %s; longest %.2f at tic %d, most of it %s",
			mate, ckAll / n, ckSum[CK_SENSE] / n, ckSum[CK_PICK] / n, ckSum[CK_MOVE] / n, ckSum[CK_BODY] / n, ckSum[CK_SHOT] / n, CK_NAMES[dear], ckLong, ckLongTic, CK_NAMES[ckLongPart]);
		for (int i = 0; i < CK_COUNT; i++) ckSum[i] = 0;
		ckAll = 0; ckLong = 0; ckTics = 0;
	}
}
