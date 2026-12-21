// ============================================================================
// CRIT BOOST (owner 2026-12-07: "Crit chance joins the arcade loop"). Skilled play raises a player's crit chance a step at
// a time, up to a cap; getting hurt badly, going DOWN or losing a Score life puts it back where it starts.
//
// THE CHANCE IS STILL KEPT IN ONE PLACE: the player's RS_ScoreTracker (tracker.zs CritChance / SetCritChance /
// ResetCritChance). Nothing here keeps a second number: a raise is "the chance now plus a step, at most the cap", a reset
// is "back to rs_score_crit_random_chance". A mod that set the chance through "crit.chance.set" is raised and reset the
// same way.
//
// IT RISES (each step its own server setting, 0 = that one off):
//   - A KILL CHAIN: every kill that keeps Score's kill chain going (Spree, bonuses.zs RS_Bonus_Spree: each kill gives
//     2 to 10 s for the next, by the monster's health; gold.zs calls it the kill chain too) adds
//     rs_score_crit_boost_chain (0.01). The kill that starts a chain adds nothing: only kills IN a chain.
//     (combo.zs's Combo Chain is the tools that struck ONE monster, not kills one after another: not read here.)
//   - HEAD SHOTS IN A ROW: Score's own verdict on each of the player's aimed blows (head.zs WorldThingDamaged: a puff or
//     a missile, not an explosion, not a melee hitscan). Every head shot of a run adds rs_score_crit_boost_head
//     (0.02), the first included (owner 2026-12-07 10:12; it was from the second). A body or leg blow ends the run. One volley is one shot: a shotgun's
//     pellets landing in one tic count one head shot if any of them was a head, and break the run only if none was. A shot
//     that hits nothing does not end the run (it is never judged). With the head-shot check off nothing is judged.
//   - At most rs_score_crit_boost_cap (0.40). A chance already at or over the cap (a high Random Crit Chance, a mod's
//     "crit.chance.set") is never raised and never pulled down by a raise.
//
// IT IS PUT BACK to rs_score_crit_random_chance (only when it is above that; a chance a mod set lower stays):
//   - A HEAVY HIT: rs_score_crit_boost_heavy (50) percent of the player's max health taken within
//     rs_score_crit_boost_heavy_secs (3) seconds, in one hit or several. RSQ Miniboss's Rank uses the same test for its
//     heavy damage (rank.zs RankDamaged: RANK_HEAVY_FRAC 0.5 in RANK_HEAVY_SECS 3); here it is per player and the numbers
//     are settings. 0 % turns it off.
//   - GOING DOWN: RSQ SlowMo's DOWN, asked by name each tic (RSQSM_Service "down", intArg the player, as Miniboss asks
//     it). Without SlowMo nothing is asked.
//   - A SCORE LIFE LOST (handler.zs RunExtraLives: a killing hit caught, or a death through the hold), and dying. LUCKY's
//     life spent at the kiosk is a purchase, not a loss: no reset.
// A reset also ends the head-shot run.
//
// KEPT ACROSS MAPS, like the score: the chance travels on the tracker. Its runs (map tics) start again on a new map.
//
// SHOWN: RSQ VisualRewards' toast (RSQVR_Service "toast", as Score's "MAGS REFILLED" and Skill Gold's "10 KILL CHAIN"),
// "CRIT CHANCE MAX 40%" when the climb reaches the cap and "CRIT CHANCE RESET 15%" when it is put back, unless
// rs_score_crit_boost_toast is off. Nothing without VisualRewards. A HUD reads RS_ScoreService "crit.chance",
// "crit.chance.base", "crit.chance.cap", "crit.chance.boost", "crit.chance.up", "crit.chance.reset", "crit.head.run"
// (awards.zs Read).
//
// PLAY SCOPE, DETERMINISTIC: every input is game state (kills, verdicts, damage, SlowMo's answer for that player number);
// no consoleplayer, no random. The roll itself stays crit.zs Roll.
// ============================================================================

class RS_ScoreCritBoost play
{
	static bool On() { return rs_score_crit_enabled && rs_score_crit_boost; }
	static double Base() { return RS_ScoreTracker.CritStart(); }
	static double Cap() { return clamp(rs_score_crit_boost_cap, 0.0, 1.0); }

	static void Note(String s)
	{
		if (RS_ScoreCritHandler.DebugOn()) Console.Printf("RS_Score crit boost t%d: %s", level.maptime, s);
	}

	static int Pct(double c) { return int(c * 100 + 0.5); }

	// a step up, at most the cap: true when it rose
	static bool Raise(Actor pawn, double step, String why)
	{
		if (!On() || step <= 0 || !pawn || !pawn.player) return false;
		let tr = RS_ScoreHandler.GetTracker(pawn);
		if (!tr) return false;
		double cur = tr.CritChance(), cap = tr.CritCap();   // the cap, plus Steady Eye's (tracker.zs)
		if (cur >= cap) return false;
		double now = min(cap, cur + step);
		tr.SetCritChance(now);
		tr.critUpTic = level.maptime;
		Note(String.Format("player %d %s: %.3f -> %.3f (cap %.3f)", pawn.PlayerNumber(), why, cur, tr.CritChance(), cap));
		if (tr.CritChance() >= cap && !tr.critCapShown)
		{
			tr.critCapShown = true;
			if (rs_score_crit_boost_toast) RS_ScoreHandler.Toast(String.Format("up|CRIT CHANCE MAX %d%%", Pct(cap)), pawn);
		}
		return true;
	}

	// back to where it starts (only from above it), and the head-shot run ends
	static void Reset(Actor pawn, RS_ScoreTracker tr, String why)
	{
		if (!tr) return;
		tr.critHeadRun = 0;
		tr.critBodyTic = 0;
		tr.critHurt.Clear();
		if (!On()) return;
		double before = tr.CritChance(), base = Base();
		if (before <= base) return;
		tr.ResetCritChance();
		tr.critResetTic = level.maptime;
		tr.critCapShown = false;
		Note(String.Format("player %d %s: %.3f -> %.3f (reset)", pawn ? pawn.PlayerNumber() : -1, why, before, tr.CritChance()));
		if (rs_score_crit_boost_toast && pawn) RS_ScoreHandler.Toast(String.Format("down|CRIT CHANCE RESET %d%%", Pct(tr.CritChance())), pawn);
	}

	// ---- the hooks ----------------------------------------------------------------------------------------------------

	// a kill that kept or started a Spree (bonuses.zs RS_Bonus_Spree.Commit): its count now
	static void Chain(Actor pawn, int count)
	{
		if (count < 2) return;
		Raise(pawn, rs_score_crit_boost_chain, String.Format("kill %d in a chain", count));
	}

	// a body blow from an earlier tic that no head blow shared ends the run
	static void Settle(RS_ScoreTracker tr)
	{
		if (tr.critBodyTic <= 0 || tr.critBodyTic >= level.maptime) return;
		if (tr.critBodyTic != tr.critHeadTic && tr.critHeadRun > 0)
		{
			Note(String.Format("head-shot run of %d ends (a body shot)", tr.critHeadRun));
			tr.critHeadRun = 0;
		}
		tr.critBodyTic = 0;
	}

	// Score's verdict on one of the player's aimed blows (head.zs WorldThingDamaged): head or not
	static void Blow(Actor src, bool head)
	{
		let tr = RS_ScoreHandler.GetTracker(src);
		if (!tr) return;
		int now = level.maptime;
		Settle(tr);
		if (!head) { tr.critBodyTic = now; return; }
		if (tr.critHeadTic == now && tr.critHeadRun > 0) return;   // one volley, one head shot
		tr.critHeadTic = now;
		tr.critHeadRun++;
		// every head shot of the run raises it, the first included (owner 2026-12-07 10:12); kill chains still from the second
		Raise(src, rs_score_crit_boost_head, String.Format("head shot %d in a row", tr.critHeadRun));
	}

	// the player took damage (handler.zs WorldThingDamaged): a heavy hit puts it back
	static void Hurt(Actor pawn, RS_ScoreTracker tr, int damage)
	{
		int pct = rs_score_crit_boost_heavy;
		if (!tr || !pawn || pct <= 0 || damage <= 0 || !On()) return;
		int now = level.maptime;
		int win = clamp(rs_score_crit_boost_heavy_secs, 1, 30) * TICRATE;
		tr.critHurt.Push(now); tr.critHurt.Push(damage);
		int sum = 0;
		for (int i = 0; i < tr.critHurt.Size(); i += 2)
		{
			if (now - tr.critHurt[i] > win) { tr.critHurt.Delete(i, 2); i -= 2; continue; }
			sum += tr.critHurt[i + 1];
		}
		int maxHp = max(1, pawn.GetMaxHealth(true));
		if (sum * 100 >= maxHp * pct)
		{
			tr.critHurt.Clear();
			Reset(pawn, tr, String.Format("heavy hit: %d damage in %d s (max health %d, %d%%)", sum, win / TICRATE, maxHp, pct));
		}
	}

	// every tic for each player (handler.zs WorldTick): the run's settling, death, SlowMo's DOWN
	static void Tick(Actor mo, RS_ScoreTracker tr, int pn)
	{
		if (!tr || !mo) return;
		Settle(tr);
		if (mo.health <= 0) Reset(mo, tr, "died");
		bool dn = RS_Svc.Int(RS_Svc.SLOWMO, "down", pn) == 1;
		if (dn && !tr.critWasDown) Reset(mo, tr, "went DOWN");
		tr.critWasDown = dn;
	}
}
