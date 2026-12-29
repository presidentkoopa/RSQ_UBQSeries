// RSQ Companion: HE LEARNS HOW YOU PLAY (notes/PARTNER_REPORT.md D2, "learning your habits"). Run on the rig: notes/TO_TEST.md.
//
// Three things, each a plain average that takes a while to move, kept from map to map in a thing you carry and never see (as his trust is):
//   HOW FAR OFF YOU FIGHT    the distance to what you hurt. You go in close: he hangs back and covers. You snipe: he goes in front.
//   WHICH WAY YOU STEP       when a fight is on. You go left more than right: he stands on your right, so you do not step into him.
//   WHAT HURTS YOU           damage each kind of monster has really done to you (brain.zs counts it: bnKind, bnDealt, bnAwake, until now for one map).
//                            The worst of them he goes for sooner.
// He says nothing about it. Switch: He Learns (rsqco_learn). Off: he still counts and changes nothing.
// EVERY NUMBER HERE IS THIS LANE'S OWN: how slowly it moves (LR_SLOW: the last forty hits or so), and how much each may change him.

class RSQCO_Habits : Inventory
{
	double reachOf, sideOf;         // map units; -1 always right, 1 always left
	int hits, steps;
	Array<String> kind; Array<double> dealt, awake;
	Default
	{
		Inventory.Amount 1;
		Inventory.MaxAmount 1;
		+INVENTORY.UNDROPPABLE
		+INVENTORY.UNTOSSABLE
	}
}

extend class RSQCO_Marine
{
	const LR_SLOW = 0.025;
	const LR_ENOUGH = 30;           // hits of yours before he makes anything of it
	const LR_STEPS = 350;           // tics of sidestepping before he does
	const LR_SIDE = 1.2;            // points a place is worth more or less for its side (place.zs: the whole of a good lane is 4)
	const LR_WORST = 12.0;          // and what hurts you most, among his targets (brain.zs: an imp is 5, an arch-vile 40)

	RSQCO_Habits lr;
	transient CVar cvLearn;
	String lrWorstKind; Name lrWorstIs;      // (the same twice: a name is a number, and is asked for every monster at every choice)

	private bool LrOn()
	{
		if (lr == null) return false;
		if (cvLearn == null) cvLearn = CVar.FindCVar("rsqco_learn");
		return cvLearn == null || cvLearn.GetBool();
	}

	// once a tic (marine.zs Tick)
	void LrTick()
	{
		if (leader == null) return;
		if (lr == null)
		{
			lr = RSQCO_Habits(leader.FindInventory("RSQCO_Habits"));
			if (lr == null)
			{
				leader.GiveInventory("RSQCO_Habits", 1);
				lr = RSQCO_Habits(leader.FindInventory("RSQCO_Habits"));
				if (lr == null) return;
			}
			bnKind.Copy(lr.kind); bnDealt.Copy(lr.dealt); bnAwake.Copy(lr.awake);
			Say(String.Format("LEARN you fight at %d (%d hits), you step %.2f to the left, %d kinds known", lr.reachOf, lr.hits, lr.sideOf, lr.kind.Size()));
		}
		int now = level.maptime;
		// ---- which way you step, in a fight
		if (bnDanger > 15.0)
		{
			double across = leader.vel.y * cos(leader.angle) - leader.vel.x * sin(leader.angle);      // + to your left
			if (abs(across) > 3.0) { lr.sideOf += ((across > 0 ? 1.0 : -1.0) - lr.sideOf) * LR_SLOW * 0.2; lr.steps++; }
		}
		// ---- what he knows of each kind goes back into your pockets, and which is the worst
		if (((now + born) % 70) == 11)
		{
			lr.kind.Copy(bnKind); lr.dealt.Copy(bnDealt); lr.awake.Copy(bnAwake);
			int best = -1;
			for (int i = 0; i < bnKind.Size(); i++) if (bnDealt[i] >= 60.0 && (best < 0 || bnDealt[i] > bnDealt[best])) best = i;
			String was = lrWorstKind;
			lrWorstKind = best >= 0 ? bnKind[best] : "";
			lrWorstIs = lrWorstKind;
			if (lrWorstKind != was) Say(String.Format("LEARN what hurts you most: %s", lrWorstKind));
		}
	}

	// (marine.zs HeHurt) you hurt this one
	void LrHit(Actor mo)
	{
		if (lr == null || mo == null) return;
		double far = mo.Distance2D(leader);
		lr.reachOf = lr.hits == 0 ? far : lr.reachOf + (far - lr.reachOf) * LR_SLOW;
		lr.hits++;
	}

	// how near he goes, against his own idea of it: 1.25 when you are always in their faces, 0.75 when you never are
	double LrNear()
	{
		if (!LrOn() || lr.hits < LR_ENOUGH || duelOn) return 1.0;
		double f = lr.reachOf;
		return f < 350.0 ? 1.0 + 0.25 * clamp((350.0 - f) / 220.0, 0.0, 1.0) : 1.0 - 0.25 * clamp((f - 350.0) / 420.0, 0.0, 1.0);
	}
	// (place.zs WsScore) a place this far to your left
	double LrSide(double aside)
	{
		if (!LrOn() || lr.steps < LR_STEPS) return 0;
		return -clamp(lr.sideOf * 2.0, -1.0, 1.0) * (aside > 0 ? LR_SIDE : -LR_SIDE);
	}
	// (brain.zs BnWorth)
	double LrWorth(Actor mo)
	{
		if (lrWorstKind == "" || !LrOn()) return 0;
		return mo.GetClassName() == lrWorstIs ? LR_WORST : 0;
	}
}
