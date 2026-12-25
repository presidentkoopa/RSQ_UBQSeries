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

	// (marine.zs Tick, first thing)
	void TuneTick() { if (!tnSet || level.maptime % 35 == 0) TuneNow(); }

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
