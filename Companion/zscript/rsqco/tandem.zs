// RSQ Companion: TANDEMS (work order B4: "Tandems with the series: a launched monster, a headlocked monster, a kicked
// monster"). Run on the rig: notes/TO_TEST.md.
//
// WHAT YOU DO TO A MONSTER WITH YOUR HANDS, HE PLAYS ALONG WITH:
//   YOU LAUNCH IT (RSQ Melee's uppercut): while it is off the floor it is his first target. He shoots it in the air.
//   YOU KICK IT (RSQ Grapple's kick): the same, for TD_KICK_FOR tics while it is off the floor.
//   YOU HOLD IT: MONSTER GRAB (RSQ Melee): he does not shoot it and does not choose it. It is your shield, and your kill.
//
// HE MAY FINISH IT: THE OWNER'S WORD (2026-12-24 02:02, asked whether he should leave what you launched or kicked on one
// point of health: "Let him finish it"). Rule 3 (your monster is left on its last point) does not hold for a monster that
// is in the air by your hand, for as long as it is: marine.zs asks TandemFirst where it applies rule 3 to his shots.
// Once it is down again it is yours as before.
//
// WHAT IS THE SERIES' (read 2026-12-23; asked by name, nothing links, nothing of theirs is changed):
//   RSQ Melee     RSQML_Service GetInt "launch.age" (objectArg a monster, intArg a player number: "tics since that player's
//                 uppercut launched it, while it is still off the floor; -1 not") and "headlock.holding" (objectArg a
//                 monster: "1 while a Headlock holds it")                       Melee/zscript/rsqml/service.zs 21-25
//   RSQ Grapple   RSQGR_Service GetInt "g2.kicked" (objectArg the monster: "the tic it was last kicked ..., -1 never") and
//                 "g2.by" ("the player number who did the last of those")       Grapple/zscript/rsqgr/service.zs 23-26
// WHAT IS THIS LANE'S OWN AND NOT YET TRIED: TD_NEAR (only monsters this near you are asked about: each ask is a walk
// through the other mod's list of names, and his choice runs over every monster in sight), TD_FIRST, TD_KICK_FOR.

extend class RSQCO_Marine
{
	const TD_NEAR = 400.0;          // units from you
	const TD_FIRST = 1000.0;        // taken off its score in Pick: more than any other bonus there
	const TD_KICK_FOR = 52;         // tics after your kick (a second and a half)

	transient Service tdMelee;
	transient bool tdAsked, tdEngine;      // tdEngine: it is RS Engine's own melee
	transient CVar cvTandem;
	int nTandem;
	Actor tdLast;                   // the one last said to be in the air by your hand

	bool TandemOn()
	{
		if (hand == null || hand.series == null || leader == null) return false;
		if (cvTandem == null) cvTandem = CVar.FindCVar("rsqco_tandem");
		return cvTandem == null || cvTandem.GetBool();
	}

	Service TandemMelee()
	{
		if (!tdAsked)
		{
			tdAsked = true;
			if (hand.series.has[RSQCO_Series.M_MELEE]) tdMelee = RSQCO_Series.Ask("RSQML_Service");
			tdEngine = false;
			if (tdMelee != null) { String n = tdMelee.GetClassName(); tdEngine = n.Left(4) ~== "RAM_"; }
		}
		// (the engine's may be there and switched off: then it answers 0 to everything, and 0 to "how long ago was it launched" is "just now")
		if (tdEngine && tdMelee.GetInt("loaded", "", 0, 0, leader) != 1) return null;
		return tdMelee;
	}

	// you hold it: not his to shoot
	bool TandemHeld(Actor mo)
	{
		if (mo == null || !TandemOn() || mo.Distance2D(leader) > TD_NEAR) return false;
		Service m = TandemMelee();
		if (m == null) return false;
		// (the engine's says who holds this one, -1 nobody; its "holding" says whether you hold any)
		if (tdEngine) return m.GetInt("headlock.by", "", 0, 0, mo) >= 0;
		return m.GetInt("headlock.holding", "", 0, 0, mo) > 0;
	}

	// you threw it into the air, with a fist or a boot: how much comes off its score (0: nothing)
	double TandemFirst(Actor mo)
	{
		if (mo == null || !TandemOn() || mo.pos.z <= mo.floorz + 1.0 || mo.Distance2D(leader) > TD_NEAR) return 0;
		int pn = leader.PlayerNumber();
		Service m = TandemMelee();
		if (m != null && m.GetInt("launch.age", "", pn, 0, mo) >= 0) return TD_FIRST;
		Service g = hand.series.grapple;
		if (g != null && g.GetInt("g2.by", "", 0, 0, mo) == pn)
		{
			int t = g.GetInt("g2.kicked", "", 0, 0, mo);
			if (t >= 0 && level.maptime - t <= TD_KICK_FOR) return TD_FIRST;
		}
		return 0;
	}
}
