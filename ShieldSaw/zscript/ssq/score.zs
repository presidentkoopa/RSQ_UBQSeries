// WHAT THE SHIELD KNOWS ABOUT A KILL, for a scorer (RSQ_Score) found by name: no link either way.
//
// The shield is the only one who sees a block or a turned shot -- a blocked attack does no damage,
// so a scorer never hears of it. It keeps a short memory and answers through a Service:
//   GetInt("locked", "", 0, 0, monster)     1 a lock-on ring is on it now, 0 not (RSQ_TopHPBars)
//   GetInt("blocked", "", 0, 0, monster)    tics since the shield blocked an attack FROM that
//                                           monster, or -1 (kept 10 s)
//   GetInt("returned", "", 0, 0, actor)     0 if that actor is a shot the shield turned, or a
//                                           monster a returned bullet hit this tic or the last; -1
//   GetInt("perfect", "", 0, 0, monster)    tics since a PERFECT block (the plate met the attack)
//                                           of that monster's attack, or -1 (kept 10 s)
//   GetObject("returned.from", "", 0, 0, a) the monster that FIRED a shot the shield turned (a = the
//                                           turned shot), or the shooter of a returned bullet that
//                                           hit a this tic or the last; null if neither
//   GetInt("thrown.leg", "", 0, 0, disc)    0 the disc is on its way out (or stuck grinding), 1 it
//                                           is flying home; -1 not a disc
//   GetInt("disc.grinding", "", 0, 0, disc) 0 the disc is stuck in a monster grinding it; -1 not
// Everything here is play-scope state fed by the playsim, so every machine answers the same.
class SSQ_ScoreMemory play
{
	const KEEP = 350;			// tics a block is remembered
	Array<Actor> blockSrc;
	Array<int> blockTic;
	Array<int> perfectTic;		// the last PERFECT block of that source, or -1
	Array<Actor> turnedShots;	// shots the shield sent back (null once they are gone)
	Array<Actor> turnedFrom;	// ...and the monster that fired each one
	Array<Actor> retHit;		// monsters a returned bullet struck
	Array<Actor> retFrom;		// ...and who fired that bullet
	Array<int> retTic;

	// TOLD, NOT ASKED (owner's answer 2026-12-23 00:50 EST). RSQ Score asked the shield "blocked" and "perfect" about every
	// monster a player struck, each tic, and RSQ Visual Rewards asked "locked" for every bar. The shield now tells them:
	// a block and a perfect block as they happen (Blocked, below), a lock-on ring every tic it stands (SSQ_Handler
	// TellLocks, state.zs), and a bare hello every 35 tics so each knows this shield tells and stops asking. Found by
	// name, nothing linked: without them, or with an older one that does not know the words, nothing happens and the
	// questions are answered as before (SSQ_ScoreService).
	static void TellScore(String what, Actor mo)
	{
		let it = SSQ_Lookup.Find("RS_ScoreService");
		Service s;
		while (s = it.Next()) s.GetInt("told.shield", what, 0, 0, mo);
	}
	static void TellLock(Actor mo)
	{
		let it = SSQ_Lookup.Find("RSQVR_Service");
		Service s;
		while (s = it.Next()) if (s.GetClassName() == 'RSQVR_Service') s.GetInt("told.mark", "SSQ_ScoreService", mo != null ? 4 : 0, 0, mo);
	}

	void Blocked(Actor source, bool perfect = false)
	{
		if (!source) return;
		TellScore("blocked", source);
		if (perfect) TellScore("perfect", source);
		for (int k = 0; k < blockSrc.Size(); k++)
			if (blockSrc[k] == source)
			{
				blockTic[k] = Level.maptime;
				if (perfect) perfectTic[k] = Level.maptime;
				return;
			}
		Prune();
		blockSrc.Push(source);
		blockTic.Push(Level.maptime);
		perfectTic.Push(perfect ? Level.maptime : -1);
	}

	void Turned(Actor shot, Actor from = null)
	{
		if (!shot) return;
		for (int k = turnedShots.Size() - 1; k >= 0; k--) if (!turnedShots[k]) { turnedShots.Delete(k); turnedFrom.Delete(k); }
		if (turnedShots.Size() >= 64) { turnedShots.Delete(0); turnedFrom.Delete(0); }
		turnedShots.Push(shot);
		turnedFrom.Push(from);
	}

	void ReturnHit(Actor victim, Actor from = null)
	{
		if (!victim) return;
		if (retHit.Size() >= 32) { retHit.Delete(0); retFrom.Delete(0); retTic.Delete(0); }
		retHit.Push(victim);
		retFrom.Push(from);
		retTic.Push(Level.maptime);
	}

	int SincePerfect(Actor a)
	{
		for (int k = 0; k < blockSrc.Size(); k++)
			if (blockSrc[k] == a)
			{
				if (perfectTic[k] < 0) return -1;
				int d = Level.maptime - perfectTic[k];
				return d <= KEEP ? d : -1;
			}
		return -1;
	}

	Actor ReturnedFrom(Actor a)
	{
		if (!a) return null;
		for (int k = 0; k < turnedShots.Size(); k++) if (turnedShots[k] == a) return turnedFrom[k];
		for (int k = retHit.Size() - 1; k >= 0; k--) if (retHit[k] == a && Level.maptime - retTic[k] <= 1) return retFrom[k];
		return null;
	}

	private void Prune()
	{
		for (int k = blockSrc.Size() - 1; k >= 0; k--)
			if (!blockSrc[k] || Level.maptime - blockTic[k] > KEEP) { blockSrc.Delete(k); blockTic.Delete(k); perfectTic.Delete(k); }
		if (blockSrc.Size() >= 32) { blockSrc.Delete(0); blockTic.Delete(0); perfectTic.Delete(0); }
	}

	int SinceBlocked(Actor a)
	{
		for (int k = 0; k < blockSrc.Size(); k++)
			if (blockSrc[k] == a)
			{
				int d = Level.maptime - blockTic[k];
				return d <= KEEP ? d : -1;
			}
		return -1;
	}

	bool WasReturned(Actor a)
	{
		if (!a) return false;
		for (int k = 0; k < turnedShots.Size(); k++) if (turnedShots[k] == a) return true;
		for (int k = 0; k < retHit.Size(); k++) if (retHit[k] == a && Level.maptime - retTic[k] <= 1) return true;
		return false;
	}
}

class SSQ_ScoreService : Service
{
	// THE MENU (MENU_PASS_BRIEF.md, owner 11-04): GetIntUI("menu.locked", <upgrade>) 1 while that RSQ Gun Bonsai VR upgrade,
	// which unlocks the row under it (guard.zs BackPlate / ShieldWallMs / HitStopTics: learned, the row decides), is not learned by the console
	// player; 0 learned. Asked by the SSQGbOption / SSQGbSlider rows only while Gun Bonsai VR is loaded; read from
	// SSQ_Handler's once-a-second cache (state.zs MenuRefresh).
	override int GetIntUI(String request, String stringArg, int intArg, double doubleArg, Object objectArg, Name nameArg)
	{
		if (!(request ~== "menu.locked")) return 0;
		let h = SSQ_Handler(SSQ_CvKeep.Handler("SSQ_Handler"));
		if (!h || !players[consoleplayer].mo) return 1;
		static const String U[] = { "BackPlate", "ShieldWall", "BashHitStop" };
		for (int i = 0; i < 3; i++)
			if (stringArg ~== U[i]) return h.menuLv[i] < 0 ? 0 : (h.menuLv[i] >= 1 ? 0 : 1);
		return 0;
	}

	override int GetInt(String request, String stringArg, int intArg, double doubleArg, Object objectArg, Name nameArg)
	{
		let h = SSQ_Handler.Get();
		// "told.missile": objectArg a missile that has just spawned, said by a mod of the series that hears every spawn
		// (the Saber, Melee) while this mod is awake (state.zs ONE EAR FOR THE SERIES). First: it is asked the most.
		if (request == "told.missile") { if (h) h.MissileNoted(Actor(objectArg)); return 1; }
		// "locked": 1 the shield's lock-on ring is on this monster now (any player's), 0 not
		// (RSQ_TopHPBars' marker). Read from the lock lists the rings are drawn from.
		if (request == "locked")
		{
			let m = Actor(objectArg);
			if (!h || !m) return -1;
			for (int i = 0; i < MAXPLAYERS; i++)
				if (playeringame[i] && h.mLocks[i].Find(m) < h.mLocks[i].Size()) return 1;
			return 0;
		}
		if (!h || !h.score) return -1;
		let a = Actor(objectArg);
		if (request == "blocked") return h.score.SinceBlocked(a);
		if (request == "returned") return h.score.WasReturned(a) ? 0 : -1;
		if (request == "perfect") return h.score.SincePerfect(a);
		// "grind.held": tics the grind in the hand has been on this monster (RSQ Score's Buzzsaw, 11-03); -1 not being ground
		if (request == "grind.held")
		{
			if (!a) return -1;
			for (int i = 0; i < MAXPLAYERS; i++)
			{
				if (!playeringame[i] || !players[i].mo) continue;
				let g = SSQ_Guard(players[i].mo.FindInventory('SSQ_Guard'));
				if (!g) continue;
				int gi = g.grindWho.Find(a);
				if (gi >= g.grindWho.Size() || gi >= g.grindStart.Size()) continue;
				if (Level.maptime - g.grindWhen[gi] > 35) continue;
				return Level.maptime - g.grindStart[gi];
			}
			return -1;
		}
		let d = SSQ_Disc(objectArg);
		if (request == "thrown.leg") return d ? (d.phase == SSQ_Disc.PH_HOME ? 1 : 0) : -1;
		if (request == "disc.grinding") return (d && d.phase == SSQ_Disc.PH_EMBED) ? 0 : -1;
		return -1;
	}

	override Object GetObject(String request, String stringArg, int intArg, double doubleArg, Object objectArg, Name nameArg)
	{
		let h = SSQ_Handler.Get();
		if (!h || !h.score) return null;
		if (request == "returned.from") return h.score.ReturnedFrom(Actor(objectArg));
		return null;
	}
}

// THE GUN BONSAI VR PATCH, asked by name (RSQ_MeleeUpgradeService). Any() is the service: the bash's, grind's and
// returned bullet's XP for the ShieldSaw ("credit.*", "claim"). ITS UPGRADES ARE NOT READ (2026-12-07, owner: Gun
// Bonsai VR F6): since 2026-11-25 it unlocks nothing ("loaded" 0, every level 0), so "loaded", "level", "upgrade.num",
// "head.mps" and "ram" are no longer asked. Lv, On, Num and HeadMps answer what those reads always gave (0, off, the
// fallback, 0), so every upgrade branch below them stays shut, as it has been since 11-25.
class SSQ_Upg play
{
	static Service Any()
	{
		let it = SSQ_Lookup.Find("RSQ_MeleeUpgradeService");
		return it.Next();
	}
	static int Lv(Object who, String upgrade) { return 0; }
	static bool On() { return false; }
	static double Num(String what, int lv, double fb) { return fb; }
	static double HeadMps(Actor who) { return 0; }
	// RSQ Score's combo ledger, by name (nothing without it)
	static void Touch(String id, Actor pawn, Actor victim)
	{
		if (!pawn || !pawn.player || !victim) return;
		let it = SSQ_Lookup.Find("RS_ScoreService");
		let s = it.Next();
		if (s) s.GetInt("touch", id, pawn.PlayerNumber(), 0, victim);
	}
}
