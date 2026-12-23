// RSQ Companion: HIS DIVE SLOWS TIME FOR YOU BOTH (work order B6: "He starts slow motion for both when he dives from a
// rocket (SlowMo's 'start')"). NOT TESTED, NOT COMPILED (his rule of 14:18: code only, checks when he says).
//
// WITH RSQ SLOWMO LOADED, when he dives out of the way of a ROCKET (marine.zs Dodge) and you can see him, he asks RSQ SlowMo
// for slow motion, by name. He is full speed in slow motion already (RSQ SlowMo leaves classes named RSQ* in real time:
// notes/SERIES.md), and so are you by your own Slow Me Too row: the rocket crawls, the two of you move.
//
// WHAT IS RSQ SLOWMO'S (read 2026-12-23: SlowMo/zscript/rsqsm/clock.zs, RSQSM_Service GetInt and Start, 895-903):
//   the ask         "start.auto": the reason, the hold in milliseconds, the speed (0: your own World Speed slider). The
//                   AUTOMATIC kind, on purpose: it waits out RSQ SlowMo's shared cooldown, so he cannot start slow motion
//                   again and again; and it is under your Triggers page's Other / Unknown Mods switch, so that row turns
//                   it off as well as his own.
//   the reason      "companion.dive": RSQ SlowMo shows a reason it does not know with its dots as spaces, in capitals:
//                   COMPANION DIVE, under the world bar.
// WHAT IS THIS LANE'S OWN AND NOT YET TRIED: the hold (SM_MS), and what counts as a rocket: a monster's missile whose own
// Damage is SM_BIG or more. 20 is Doom's Rocket's (the Cyberdemon's rocket in plain Doom; an imp's ball is 3, a baron's
// 8, a revenant's 10: for those he dives and time runs on).

extend class RSQCO_Marine
{
	const SM_MS = 1500;             // milliseconds of slow motion asked for
	const SM_BIG = 20;              // a missile of this Damage or more is a rocket
	int nSlow;
	transient CVar cvSlowmo;

	// (marine.zs Dodge, on the tic he dives) from what he dived
	void DiveSlow(Actor mi)
	{
		if (mi == null || leader == null || hand == null || hand.series == null) return;
		if (!hand.series.has[RSQCO_Series.M_SLOWMO] || hand.series.slowmo == null) return;
		if (cvSlowmo == null) cvSlowmo = CVar.FindCVar("rsqco_slowmo");
		if (cvSlowmo != null && !cvSlowmo.GetBool()) return;
		if (mi.GetMissileDamage(0, 1) < SM_BIG) return;
		if (!CheckSight(leader)) return;                                        // a slow motion you cannot see the reason for is a fault
		int answer = hand.series.slowmo.GetInt("start.auto", "companion.dive", SM_MS, 0, null);
		if (answer > 0) nSlow++;
		String said = "no clock";
		if (answer > 0) said = "let in";
		else if (answer == 0) said = "refused (its cooldown, or your switch)";
		Say(String.Format("SLOWMO asked for his dive from %s: %s", mi.GetClassName(), said));
	}
}
