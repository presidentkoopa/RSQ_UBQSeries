// RSQ Ballistics: MONSTERS FLINCH, AND THE BEAT OF SLOW MOTION ON A TRICK KILL (owner 2026-12-19, authorized with the
// room's answers; he had said "i would rather not change monster behavior but i am open to it. the imp still is an
// imp": so a flinch is a moment, never a new behavior).
//
// A FLINCH. The damage a player's bullets do to one living monster in one tic is added up (a shotgun's pellets are
// separate hits). A heavy enough blow (a fifth of the monster's starting health, at least FLINCH_MIN, never asked more
// than FLINCH_TOP) staggers it: it is pushed along the shot's line, and to the side it was hit on, and it goes to its
// own Pain state, which is the one thing here that changes what a monster does: its attack is broken off, as its own
// pain chance does by luck. One flinch a monster every FLINCH_REST tics, so nothing is held in pain. Not a boss, not a
// monster that feels no pain. The side comes from where the shot met the monster (WorldHitscanFired, after the damage
// of the same tic), so the flinch is made at the end of the tic, when both are known. Game state only.
// Proved on the rig 2026-12-19 (launch b): a forced Pain state on a Brutal Doom zombie, moved 61 units.
//
// THE BEAT OF SLOW MOTION. Slow motion is RSQ SlowMo's (WHO_OWNS_WHAT). This only ASKS it, through its named door
// (netevent rsqsm_start:ballistics <ms> <speed %> 1: an automatic slow, under its Triggers page's Other Mods switch and
// its own cooldown); nothing hears it without SlowMo. Asked on:
//   a trick kill    the kill was made by a ricochet or by a shot through cover;
//   a run of kills  KILL_RUN kills by one player's bullets within KILL_SPAN tics.
// One ask a player every BEAT_REST tics. Sent by the killer's own machine, as RSQ Score sends its pulse.

extend class RSQBL_Handler
{
	const FLINCH_MIN = 18;
	const FLINCH_TOP = 120;
	const FLINCH_REST = 50;
	const KILL_RUN = 3;
	const KILL_SPAN = 28;
	const BEAT_REST = 350;
	const BEAT_MS = 450;
	const BEAT_SPEED = 35;

	Array<Actor> fpAct, fpSrc;      // this tic's blows: the monster, who shot it
	Array<int> fpSum;
	Array<double> fpDx, fpDy;       // the shot's own line across the floor, when a shot was seen to meet it
	Array<double> fpSide;           // -1 hit on its left as the shot flies, 1 on its right, 0 unknown or dead center
	Array<Actor> fnAct;             // monsters that flinched lately
	Array<int> fnTic;
	bool inAgain;                   // the damage being done right now is a ricochet's or a shot through cover's
	int killN[MAXPLAYERS], killTic[MAXPLAYERS], beatAt[MAXPLAYERS];

	int Blow(Actor mo)
	{
		int k = fpAct.Find(mo);
		if (k == fpAct.Size()) { fpAct.Push(mo); fpSrc.Push(null); fpSum.Push(0); fpSide.Push(0); fpDx.Push(0); fpDy.Push(0); }
		return k;
	}

	// a player's shot along dir met this monster at hp
	void HitSide(Actor mo, Vector3 hp, Vector3 dir)
	{
		if (!rsqbl_flinch || !mo || !mo.bIsMonster) return;
		Vector2 off = level.Vec2Diff(mo.pos.xy, hp.xy);
		double cr = dir.x * off.y - dir.y * off.x;      // > 0: the hit is left of the monster's middle, as the shot flies
		int k = Blow(mo);
		Vector2 fl = dir.xy;
		if (fl.Length() > 0.05) { fl = fl.Unit(); fpDx[k] = fl.x; fpDy[k] = fl.y; }
		if (abs(cr) > mo.radius * 0.25) fpSide[k] = cr > 0 ? -1 : 1;
	}

	void FlinchNote(Actor mo, Actor src, int dmg)
	{
		if (!rsqbl_flinch) return;
		int k = Blow(mo);
		fpSum[k] += dmg;
		fpSrc[k] = src;
	}

	void FlinchTick()
	{
		for (int k = fnAct.Size() - 1; k >= 0; k--)
			if (!fnAct[k] || level.maptime - fnTic[k] > FLINCH_REST) { fnAct.Delete(k); fnTic.Delete(k); }
		for (int k = 0; k < fpAct.Size(); k++)
		{
			Actor mo = fpAct[k], src = fpSrc[k];
			if (!mo || !src || mo.health <= 0 || mo.bBoss || mo.bNoPain || mo.bDontThrust || mo.bDormant) continue;
			int need = clamp(mo.SpawnHealth() / 5, FLINCH_MIN, FLINCH_TOP);
			if (fpSum[k] < need || fnAct.Find(mo) != fnAct.Size()) continue;
			Vector2 d = level.Vec2Diff(src.pos.xy, mo.pos.xy);
			double dl = d.Length();
			if (dl < 1) continue;
			d /= dl;
			if (fpDx[k] != 0 || fpDy[k] != 0) d = (fpDx[k], fpDy[k]);
			double heavy = clamp(300.0 / max(mo.Mass, 50), 0.25, 1.0);
			double v = min(6.0, 1.5 + fpSum[k] * 0.06) * heavy;
			// hit on its right, it is turned and carried to its right: (d.y, -d.x) is the shot's right
			mo.vel.xy += d * v + (d.y, -d.x) * (fpSide[k] * v * 0.6);
			let ps = mo.FindState('Pain');
			if (ps && !mo.InStateSequence(mo.CurState, ps)) mo.SetState(ps);
			fnAct.Push(mo); fnTic.Push(level.maptime);
			Say(String.Format("flinch: %s took %d in one tic (needs %d), pushed at %.1f units a tic, side %.0f", mo.GetClassName(), fpSum[k], need, v, fpSide[k]));
		}
		fpAct.Clear(); fpSrc.Clear(); fpSum.Clear(); fpSide.Clear(); fpDx.Clear(); fpDy.Clear();
	}

	// a player's bullet killed a monster
	void KillNote(Actor src, Actor mo)
	{
		if (!rsqbl_slowmo || !src.player) return;
		int pn = src.PlayerNumber();
		if (level.maptime - killTic[pn] > KILL_SPAN) killN[pn] = 0;
		killN[pn]++;
		killTic[pn] = level.maptime;
		bool trick = inAgain;
		if (!trick && killN[pn] < KILL_RUN) return;
		if (beatAt[pn] && level.maptime - beatAt[pn] < BEAT_REST) return;
		beatAt[pn] = level.maptime;
		killN[pn] = 0;
		if (pn == consoleplayer) EventHandler.SendNetworkEvent("rsqsm_start:ballistics", BEAT_MS, BEAT_SPEED, 1);
		Say(String.Format("slow motion: asked of RSQ SlowMo for player %d (%s)", pn, trick ? "a trick kill" : "a run of kills"));
	}
}
