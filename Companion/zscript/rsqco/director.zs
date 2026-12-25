// RSQ Companion: A MAP GETS ITS HIGHS AND LOWS (work order's director). Run on the rig: notes/TO_TEST.md.
//
// Left 4 Dead's director goes round build up, peak, relax. Here it moves NOTHING BUT HIM: no monster is added, taken away or changed.
//   BUILD   he is as his settings have him. When it has been easy for DR_EASY he leaves more of it to you
//   PEAK    danger over DR_HIGH (brain.zs works the number out, 0 to 100): he reacts quicker and takes a bigger share. When you are fit, and
//           not more than once in DR_BIG_EVERY, he takes the biggest thing there (a boss stays yours: brain.zs) for himself for DR_BIG_FOR: watch him, or help
//   RELAX   DR_REST after a peak: he throws you a stimpack sooner than he would
// Not in a 1 v 1, a hunt or the training hall. Switch: Highs And Lows (rsqco_director). EVERY NUMBER HERE IS THIS LANE'S.

extend class RSQCO_Marine
{
	enum EDirector { DR_BUILD, DR_PEAK, DR_RELAX }
	const DR_HIGH = 50.0;           // (70 at first. Launch next1: four Hell Knights, a Baron and five imps on you and you unhurt came to 51)
	const DR_LOW = 25.0;
	const DR_EASY = 3150;
	const DR_REST = 1225;
	const DR_BIG_EVERY = 8400;
	const DR_BIG_FOR = 420;
	const DR_BIG_HP = 400;          // no less than this to start with is "the biggest thing"

	int drNow, drTic, drEasy, drBigNext, drBigEnd;
	Actor drBig;
	int nPeaks, nBigs;
	transient CVar cvDirector;

	private void DrTurn(int to, String word)
	{
		drNow = to; drTic = level.maptime;
		Say(String.Format("DIRECTOR %s, danger %d", word, bnDanger));
	}

	// once a tic (marine.zs Tick, by LrTick)
	void DrTick()
	{
		if (cvDirector == null) cvDirector = CVar.FindCVar("rsqco_director");
		if ((cvDirector != null && !cvDirector.GetBool()) || leader == null || duelOn || against || HallHolds()) { drNow = DR_BUILD; drBig = null; drEasy = 0; return; }
		int now = level.maptime;
		if (bnDanger >= 50.0) drEasy = 0; else if (bnDanger > 5.0) drEasy++;
		if (drNow == DR_BUILD) { if (bnDanger >= DR_HIGH) { DrTurn(DR_PEAK, "peak"); nPeaks++; } }
		else if (drNow == DR_PEAK) { if (bnDanger < DR_LOW) DrTurn(DR_RELAX, "relax"); }
		else if (bnDanger >= DR_HIGH) DrTurn(DR_PEAK, "peak again");
		else if (now > drTic + DR_REST) DrTurn(DR_BUILD, "build");

		if (drBig != null && (drBig.health <= 0 || now > drBigEnd || isDown || leader.health < 40)) drBig = null;
		if (drNow != DR_PEAK || drBig != null || isDown || now < drBigNext || (now % 35) != 9 || leader.health < 60 || health < 60) return;
		Actor best = null;
		int most = DR_BIG_HP - 1;
		for (int i = 0; i < bnWho.Size(); i++)
		{
			Actor mo = bnWho[i];
			if (mo == null || mo.health <= 0 || mo.bBoss || mo.SpawnHealth() <= most) continue;
			most = mo.SpawnHealth(); best = mo;
		}
		if (best == null) return;
		drBig = best;
		drBigEnd = now + DR_BIG_FOR;
		drBigNext = now + DR_BIG_EVERY;
		nBigs++;
		Say(String.Format("DIRECTOR he takes the %s himself", best.GetClassName()));
	}

	// (brain.zs BnWorth)
	double DrWorth(Actor mo) { return mo == drBig ? 80.0 : 0; }

	// (tune.zs, once a second, after PeTune)
	void DrTune()
	{
		if (drNow == DR_PEAK) { REACT = max(1, int(REACT * 0.75)); BN_SHARE = min(1.0, BN_SHARE * 1.35); }
		else if (drNow == DR_RELAX) SH_HURT = max(SH_HURT, 60);
		else if (drEasy > DR_EASY) BN_SHARE *= 0.65;
	}
}
