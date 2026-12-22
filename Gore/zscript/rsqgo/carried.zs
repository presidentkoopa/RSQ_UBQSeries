// ============================================================================
// RSQ Optimization: CARRIED THINGS SLEEP, AND DN3DOOM (2026-12-22, owner: "I'm not leaving it out: why does it work for some and not others?")
//
// CARRIED THINGS (Sleep Carried Things, rsqgo_up_carried; every game of parents_rests.zs whose packs were read since). Everything a player
// or a monster carries ticks: a script call each, every tic, to find that its frame is -1 and there is nothing to do
// (inventory.zs Inventory.Tick). Those sleep. What has a Tick of its own does not (powers, the armor worn, and what the lists name:
// PK_OWNTICK). What an item does for its owner is not in its Tick (DoEffect, ModifyDamage, Use), and goes on. Taken up, dropped or thrown,
// the engine itself puts it back on a list that ticks (BecomeItem, BecomePickup). One given another frame by a script, or left without an
// owner, wakes at the next look (IV_CHECK a tic).
//
// DN3DOOM has performance code of its own: every 8 tics it walks every actor on the list of ordinary things and marks those far from you
// (accuracy 2 and more, off the map), which must find their way back when you come near. What it marks stays awake here (PK_CARE: only at
// accuracy 0 and linked as made). The rest sleeps like any other game's, and its walk is shorter by as much:
//   - gibs, blood, wreckage, ammo and items. A gib that belongs to a body (its master) wakes when the body goes, as it goes with it.
//     Only what has lain still for 40 looks' time: a gib that sparks after a plasma death does so in its Tick for a moment.
//   - PK_STEP: blood and acid pools that look for a player on them. Awake whenever one is within 192 units.
//   - PK_DHEAD: head boxes. One a monster, warped onto its head every tic, and every tic given an item that is made and thrown away for it
//     (their source: "for some reason if I don't give this item, the game desyncs in coop"; so with others in the game that stays). At rest
//     while the monster stands still and has seen nobody; shot, it answers as before (DamageMobj needs no Tick).
// ============================================================================
extend class RSQGO_Manager
{
	const PK_CARE = 524288;
	const PK_STEP = 1048576;
	const PK_DHEAD = 2097152;
	const PK_OWNTICK = 4194304;
	const PK_PIN = 8388608;
	const IV_CHECK = 6;
	const CARE_LOOKS = 10;          // looks (4 tics apart) at rest before a careful one sleeps
	const STEP_WAKE = 192.0;
	const STEP_REST = 256.0;
	const DH_STILL = 6;             // looks (2 tics apart): the game itself moves a far head box every 10 tics only

	transient Array<Class<Actor> > ivBad;   // what has a Tick of its own
	transient Map<Name, int> ivKind;        // a class -> 1 may sleep, 2 may not
	transient Array<Inventory> ivNew;       // given or taken since the last tic
	Array<Inventory> ivA;                   // asleep (saved: they must wake after a load)
	int ivNext;
	transient bool ivPlayers;               // what the players brought from the map before was looked at
	transient int ivStat;

	void IvSpawned(Inventory it) { if (ivBad.Size()) ivNew.Push(it); }

	private bool IvMay(Inventory it)
	{
		Name n = it.GetClassName();
		int k = ivKind.GetIfExists(n);
		if (!k)
		{
			k = 1;
			let c = it.GetClass();
			for (int i = 0; i < ivBad.Size(); i++) if (c is ivBad[i]) { k = 2; break; }
			ivKind.Insert(n, k);
		}
		return k == 1;
	}

	private void IvTick()
	{
		if (!rsqgo_up_carried)
		{
			for (int i = 0; i < ivA.Size(); i++) if (ivA[i] && ivA[i].Owner) ivA[i].ChangeStatNum(Thinker.STAT_INVENTORY);
			ivA.Clear();
			ivNew.Clear();
			ivPlayers = false;
			return;
		}
		if (!ivPlayers)
		{
			ivPlayers = true;
			for (int p = 0; p < MAXPLAYERS; p++)
				if (playeringame[p] && players[p].mo) for (let it = players[p].mo.Inv; it; it = it.Inv) if (ivA.Find(it) == ivA.Size()) ivNew.Push(it);
		}
		for (int i = 0; i < ivNew.Size(); i++)
		{
			let it = ivNew[i];
			if (!it || it.bDestroyed || !it.Owner || it.tics != -1 || it.DropTime || !IvMay(it)) continue;
			it.ChangeStatNum(STAT_PARKED_ACTOR);
			ivA.Push(it);
			ivStat++;
		}
		ivNew.Clear();
		for (int k = 0; k < IV_CHECK && ivA.Size(); k++)
		{
			if (ivNext >= ivA.Size()) ivNext = 0;
			let it = ivA[ivNext];
			if (it && !it.bDestroyed && it.Owner && it.tics == -1 && !it.DropTime) { ivNext++; continue; }
			// dropped and on the map it is awake already (BecomePickup), and may be asleep as a pickup of its own (prests.zs)
			if (it && !it.bDestroyed && it.Owner) it.ChangeStatNum(Thinker.STAT_INVENTORY);
			ivA[ivNext] = ivA[ivA.Size() - 1];
			ivA.Pop();
		}
	}

	// ---- PK_CARE
	private bool PrCareful(Actor a, int k)
	{
		if (a.accuracy != 0 || a.bNoInteraction != a.default.bNoInteraction) return false;
		return !(k & PK_STEP) || !LfNear(a.pos, STEP_REST);
	}

	Array<Actor> stA;               // the pools, awake or asleep

	private void StTick(int now)
	{
		int n = stA.Size();
		for (int p = 0; p < MAXPLAYERS; p++)
		{
			if (!playeringame[p] || !players[p].mo) continue;
			double px = players[p].mo.pos.x, py = players[p].mo.pos.y;
			for (int i = now % 5; i < n; i += 5)
			{
				let a = stA[i];
				if (!a) continue;
				double d = a.pos.x - px;
				if (d > STEP_WAKE || d < -STEP_WAKE) continue;
				d = a.pos.y - py;
				if (d > STEP_WAKE || d < -STEP_WAKE) continue;
				PrWakeActor(a);
			}
		}
		// the ones gone, now and then
		if (now % 175 == 0)
		{
			int w = 0;
			for (int i = 0; i < n; i++) if (stA[i]) stA[w++] = stA[i];
			stA.Resize(w);
		}
	}

	private void PrWakeActor(Actor a)
	{
		if (!a.CurSector || a.CurSector.sectornum >= prSecHead.Size()) return;
		for (int x = prSecHead[a.CurSector.sectornum]; x >= 0; x = prSNext[x]) if (prTA[x] == a) { PrWakeSlot(x, prClock); return; }
	}

	// ---- PK_DHEAD
	Array<Actor> dhA;
	Array<int> dhPark;
	Array<int> dhStill;
	Array<double> dhP;              // the monster's place, one number

	private void DhAdd(Actor a)
	{
		dhA.Push(a); dhPark.Push(0); dhStill.Push(0); dhP.Push(-1e9);
		if (!multiplayer && rsqgo_up_heads && a.tics == 1) a.tics = -1;     // no item made and thrown away every tic
	}

	private void DhWake(Actor a)
	{
		for (int i = 0; i < dhA.Size(); i++) if (dhA[i] == a) { DhSet(i, 0); dhStill[i] = 0; return; }
	}

	private void DhSet(int i, int want)
	{
		if (dhPark[i] == want) return;
		if (want) dhA[i].ClearInterpolation();
		dhA[i].ChangeStatNum(want ? STAT_PARKED_ACTOR : Thinker.STAT_DEFAULT);
		dhPark[i] = want;
	}

	private void DhTick(int now)
	{
		bool on = rsqgo_up_heads;
		for (int i = now & 1; i < dhA.Size(); i += 2)
		{
			let a = dhA[i];
			if (!a || a.bDestroyed)
			{
				int l = dhA.Size() - 1;
				dhA[i] = dhA[l]; dhPark[i] = dhPark[l]; dhStill[i] = dhStill[l]; dhP[i] = dhP[l];
				dhA.Pop(); dhPark.Pop(); dhStill.Pop(); dhP.Pop();
				continue;
			}
			let m = a.master;
			if (on && m && !m.target && m.health > 0 && !m.tracer && !m.bInvulnerable)
			{
				double p = m.pos.x + m.pos.y * 1.37 + m.pos.z * 1.73 + m.height * 1.91;
				if (p == dhP[i]) { if (dhStill[i] < DH_STILL) dhStill[i]++; else if (!dhPark[i]) DhSet(i, 1); continue; }
				dhP[i] = p;
			}
			dhStill[i] = 0;
			if (dhPark[i]) DhSet(i, 0);
		}
	}

	// ---- PK_PIN: Doomablo's rarity indicator: its Tick sets it above its item every tic, and takes it off the map when the item is taken. While
	// the item lies there it rests. Which item: the one right under it when it has stood still a while
	Array<Actor> pnA;
	Array<Actor> pnOn;              // the item (null: awake)
	Array<int> pnPark;
	Array<double> pnX;              // where it is; awake: where it was at the last look
	Array<double> pnY;
	Array<double> pnZ;
	const PN_UP = 15.0;

	private void PnAdd(Actor a) { pnA.Push(a); pnOn.Push(null); pnPark.Push(0); pnX.Push(-1e9); pnY.Push(0); pnZ.Push(0); }

	private void PnTick(int now)
	{
		for (int i = now & 3; i < pnA.Size(); i += 4)
		{
			let a = pnA[i];
			if (!a || a.bDestroyed)
			{
				int l = pnA.Size() - 1;
				pnA[i] = pnA[l]; pnOn[i] = pnOn[l]; pnPark[i] = pnPark[l]; pnX[i] = pnX[l]; pnY[i] = pnY[l]; pnZ[i] = pnZ[l];
				pnA.Pop(); pnOn.Pop(); pnPark.Pop(); pnX.Pop(); pnY.Pop(); pnZ.Pop();
				continue;
			}
			if (pnPark[i])
			{
				let it = pnOn[i];
				if (it && rsqgo_up_still && !it.bDestroyed && !it.bNoSector && it.pos.x == pnX[i] && it.pos.y == pnY[i] && it.pos.z == pnZ[i]) continue;
				pnOn[i] = null;
				pnPark[i] = 0;
				pnX[i] = -1e9;
				a.ChangeStatNum(Thinker.STAT_DEFAULT);      // its own Tick follows the item, hides it or removes it
				continue;
			}
			if (!rsqgo_up_still || a.bNoSector) continue;
			if (a.pos.x != pnX[i] || a.pos.y != pnY[i] || a.pos.z != pnZ[i]) { pnX[i] = a.pos.x; pnY[i] = a.pos.y; pnZ[i] = a.pos.z; continue; }
			let bt = BlockThingsIterator.Create(a, 8);
			while (bt.Next())
			{
				let t = Inventory(bt.thing);
				if (!t || t.Owner || t.bNoSector || t.pos.x != a.pos.x || t.pos.y != a.pos.y || t.pos.z + PN_UP != a.pos.z) continue;
				pnOn[i] = t;
				pnPark[i] = 1;
				pnZ[i] = t.pos.z;
				a.ClearInterpolation();
				a.ChangeStatNum(STAT_PARKED_ACTOR);
				break;
			}
		}
	}

	String IvDebugText()
	{
		int h = 0;
		for (int i = 0; i < dhPark.Size(); i++) h += dhPark[i];
		String s = String.Format("\cfRSQ Carried\c- %d carried things asleep (%d new) | head boxes %d/%d | pools %d | fire sky %s", ivA.Size(), ivStat, h, dhA.Size(), stA.Size(),
			fsT ? "light" : "-");
		ivStat = 0;
		return s;
	}
}
