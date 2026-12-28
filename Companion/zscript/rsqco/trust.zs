// RSQ Companion: TRUST (work order D3: "Trust, unseen: raised by revives, fist bumps, handing him ammo; it changes how
// bold he is"). Run on the rig: notes/TO_TEST.md.
//
// ONE NUMBER, 0 to 100, never shown: no meter, no message, no sound. It starts at TR_START (50), and AT 50 HE IS EXACTLY
// THE MARINE THAT WAS RUN ON THE RIG: every effect below is nothing at 50 and grows evenly to either end.
//
// WHAT MOVES IT
//   up    TR_REACHED  you got to him while he was DOWN and gave him a hand up (Used, marine.zs)
//   up    TR_KILLED   you killed the monster that put him down, while he was down. The engine names the killer: a dead
//                     thing's target is what killed it (p_interaction.cpp 412 to 416 of the pinned engine, AActor::Die)
//   up    TR_BUMP     a fist bump met (bump.zs counts them in nBump); no more than TR_BUMPS of them count on one map
//   down  TR_LEFT     he was DOWN and nobody came in time. THE WORK ORDER NAMES ONLY WHAT RAISES IT: this one fall is
//                     this lane's addition, because a number that can only rise ends at 100 for everyone. One line to strike.
//   NOT IN: "handing him ammo". There is no such act in this pack: his kit is given a share of every pickup of yours by
//   itself (Kit, marine.zs), and what flies between you goes from him to you (share.zs). When there is a way to hand
//   him something, it is one more call of Trusted().
//
// WHAT IT CHANGES (each small; b is -1 at 0, 0 at 50, 1 at 100)
//   how far from you he will fight      FM_LEASH 320 times (1 + TR_LEASH b):   256 .. 320 .. 384 units
//   how near the monster he stands      his gun's distance times (1 - TR_NEAR b): a shotgun's 200 is 240 .. 200 .. 160
//   how often he backs off              FM_BACK 0.1 times (1 - TR_BACK b):     0.15 .. 0.1 .. 0.05 a think
//   Nothing else. His dodge, his aim, his reaction and what he is given are as they were.
//
// WHERE IT IS KEPT. In him, so a saved game has it. He is made anew on every map (handler.zs Ensure), so between maps
// it rides with you: RSQCO_TrustKept, a thing in your pockets with no picture and no INVBAR, so it is on no inventory
// bar and not on RSQ Wheel's ring (wr_q_items.zs 58 asks for INVBAR). The engine carries a player's things from map to
// map as the same objects (g_level.cpp 1598 to 1623, FLevelLocals::StartTravel). A new game, or a start with nothing,
// is 50 again.
// With Trust switched off (rsqco_trust) it is still counted and changes nothing.
// EVERY NUMBER HERE IS THIS LANE'S OWN and none has been tried.

class RSQCO_TrustKept : Inventory
{
	int kept;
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
	const TR_START = 50;
	const TR_REACHED = 8;
	const TR_KILLED = 4;
	const TR_BUMP = 2;
	const TR_BUMPS = 3;             // fist bumps that count on one map
	const TR_LEFT = 6;
	const TR_LEASH = 0.2;
	const TR_NEAR = 0.2;
	const TR_BACK = 0.5;

	int trust;
	bool trRead;                    // it has been taken from what you carry (once a map)
	int trBumpSeen, trBumpsMap;
	int nTrustUp, nTrustDown;
	transient CVar cvTrust;

	// once a tic (marine.zs Tick)
	void TrustTick()
	{
		if (leader == null) return;
		if (!trRead)
		{
			trRead = true;
			let keeper = RSQCO_TrustKept(leader.FindInventory("RSQCO_TrustKept"));
			trust = keeper != null ? clamp(keeper.kept, 0, 100) : TR_START;
			trBumpSeen = nBump;
			Say(String.Format("TRUST %d at the start of the map", trust));
			TrustTurns();               // (hunt.zs: he may have broken with you on the last one)
		}
		if (broken && !BreakOn()) TrustTurns();         // (Trust, or Trust Can Break You Up, switched off: he comes round now, not on the next map)
		if (nBump != trBumpSeen)
		{
			trBumpSeen = nBump;
			if (trBumpsMap < TR_BUMPS) { trBumpsMap++; Trusted(TR_BUMP, "a fist bump"); }
		}
	}

	void Trusted(int by, String why)
	{
		if (leader == null || by == 0 || mate > 0) return;
		if (!trRead) TrustTick();
		int before = trust;
		trust = clamp(trust + by, 0, 100);
		if (by > 0) nTrustUp++; else nTrustDown++;
		let keeper = RSQCO_TrustKept(leader.FindInventory("RSQCO_TrustKept"));
		if (keeper == null)
		{
			leader.GiveInventory("RSQCO_TrustKept", 1);
			keeper = RSQCO_TrustKept(leader.FindInventory("RSQCO_TrustKept"));
		}
		if (keeper != null) keeper.kept = trust;
		Say(String.Format("TRUST %d (was %d): %s", trust, before, why));
		TrustTurns();                   // break up, team up (hunt.zs)
	}

	// -1 to 1; 0 at the start, and with Trust switched off
	double Bold()
	{
		if (cvTrust == null) cvTrust = CVar.FindCVar("rsqco_trust");
		if (!trRead || (cvTrust != null && !cvTrust.GetBool())) return 0;
		return clamp((trust - TR_START) / 50.0, -1.0, 1.0);
	}
	double Leash() { return FM_LEASH * (1.0 + TR_LEASH * Bold()) * PeLeash() * KxLeash(); }
	double BackOdds() { return FM_BACK * (1.0 - TR_BACK * Bold()) * PeBack() * KxBacks(); }
	double Nearer() { return (1.0 - TR_NEAR * Bold()) * PeNear() * LrNear() * KxNearer(); }      // (people.zs, learn.zs; his mood: sharp.zs)
}
