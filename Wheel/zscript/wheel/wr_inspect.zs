// RSQ Wheel -- wr_Rig, continued (zscript.zs holds the class's head; work order item 11, 2026-12-23: the one
// 11,534-line file split by job, moved and not rewritten).
// INSPECT AND COMPARE: the sheet without the ring, pickup stand-ins, the comparison card.
extend class wr_Rig
{
	//==========================================================================
	// PICKUP STAND-INS -- the generic hook, one branch per mod that needs it.
	//
	// Most mods leave a real Weapon actor lying on the floor and inspect mode
	// reads it directly. Some do not: they delete the unowned weapon and drop
	// a slot-generic placeholder that becomes a real gun only at the moment
	// you touch it. Pointing at one of those used to show nothing at all,
	// because the target was Weapon-typed and a placeholder is not a Weapon.
	//
	// The answer can depend on WHO IS ASKING -- Lithium's nine placeholders
	// each give a different weapon per character -- so the player is passed
	// in rather than assumed.
	//
	// FOUND (this is a placeholder we recognise), LABEL (what it would give,
	// or "" for a placeholder that gives THIS character nothing, which is a
	// real answer and not a failed lookup).
	private bool, string pickupStandIn(Actor a, PlayerPawn pmo)
	{
		bool got; string label;
		[got, label] = wr_CompatLithium.PickupOf(a, pmo);
		if (got) return true, label;

		return false, "";
	}

	// THE PICKUP CARD. Deliberately thin, because a placeholder genuinely
	// knows almost nothing -- it has no magazine, no ammo, no rolled stats,
	// and inventing rows to fill the space would be inventing data.
	//
	// What it does know is the one thing worth walking over for: which weapon
	// this becomes for the character you are playing right now.
	private void buildPickupRows(string label)
	{
		mSheetUsed = 0;

		bool nothing = (label.Length() == 0);
		string title = nothing ? "NOTHING HERE" : label;
		color  tint  = nothing ? color(SHEET_DIM) : color(SHEET_TEXT);

		if (mSheetTitle != 0)
		{
			wr_BB.SetBillboardText(mSheetTitle, title);
			wr_BB.UpdateBillboard(mSheetTitle, 0, tint);
		}
		if (mSheetAccent != 0) wr_BB.UpdateBillboard(mSheetAccent, 0, tint);

		// An empty label is not a lookup that failed -- it is the mod saying
		// this character cannot use this pickup at all, which is exactly what
		// you want to know BEFORE walking across a room for it.
		setSheetBar(0, SHEET_MEAS, false);   // a stand-in has no gauge to show

		if (nothing)
		{
			sheetRow("NOT FOR YOUR CHARACTER", COLOR_AMMO_DRY);
			blankRestOfSheet();
			return;
		}

		sheetRow("ON THE FLOOR", SHEET_DIM);
		sheetRow("PICK UP TO SEE ITS STATS", SHEET_DIM);
		blankRestOfSheet();
	}

	//==========================================================================
	// INSPECT MODE'S OWN TICK. Runs whether or not the ring is open, which is
	// the whole point -- see the mInspect* fields for why the sheet needed to
	// escape the wheel at all.
	// SETTINGS FOUND ONCE, READ WHERE THEY STAND (work order item 11, 2026-12-23; codereads/Wheel.md step 2, "settings on
	// change ... a dozen searches a tic closed"). With the ring closed, about a dozen settings were each SEARCHED for by
	// name every tic (cv: the keeper's store found, its table read, the kind asked, then the value). A setting's object is
	// the same one for the whole session (cvkeep.zs), so the ones read every tic are found once and their value is read
	// straight from the object: the same value at the same moment, a change shows on the very next read, no search.
	// cvAt answers as cv() does (a yes/no setting as 1 or 0).
	transient CVar pcInspect, pcMode, pcInspReach, pcInspDwell, pcHoldStill;
	static double cvAt(CVar c, double fallback)
	{
		if (c == null) return fallback;
		return (c.GetRealType() == CVar.CVAR_Bool) ? (c.GetBool() ? 1.0 : 0.0) : c.GetFloat();
	}

	private void tickInspect()
	{
		// THE RING WINS. Its own sheet is already showing what the selector
		// is on, and two sheets would be two answers to one question.
		// WEAPON WHEEL OFF stops the sheet too (2026-12-07, owner: Wheel F10).
		if (!pcInspect) pcInspect = RSQWR_CvKeep.Find("wr_inspect");
		if (!pcMode) pcMode = RSQWR_CvKeep.Find("wr_wheel_mode");
		if (mOpen || cvAt(pcInspect, 1.0) <= 0.0 || cvAt(pcMode, 1.0) == 0.0)
		{
			endInspect();
			return;
		}

		if (!playeringame[consoleplayer] || players[consoleplayer].mo == null
		    || players[consoleplayer].playerstate != PST_LIVE)
		{
			endInspect();
			return;
		}

		let pmo = players[consoleplayer].mo;

		// DOOM Infinite opens full-screen ACS menus for its Limbo vendor,
		// mod station and guide, and gates its OWN input on exactly this
		// state. Inspect mode has to as well: it fires on dwell, unasked,
		// and inside a menu the laser is resting on the menu -- an uninvited
		// card over the vendor screen is the one place this could actively
		// get in the way. The RING is left alone deliberately; that takes a
		// keypress, so a player who opens it inside a menu meant to.
		if (wr_CompatDoomInfinite.Suppressed(pmo))
		{
			endInspect();
			return;
		}

		// Both hands are asked, and the MAIN hand wins a tie. Nothing here
		// casts a trace -- the engine refreshes these every render frame for
		// the laser sight, so this is a read of work already done.
		Actor tgt = null;
		int hand = 0;

		// 2026-12-12 code read: the traces ran 512 units from both hands every tic of normal play, and anything past
		// Inspect Within (about 48 units, tested below) was thrown away. They now stop at that reach, plus the body's
		// height and radius for the hand's own offset from the feet Distance3D measures from.
		if (!pcInspReach) pcInspReach = RSQWR_CvKeep.Find("wr_inspect_reach");
		double inspReach = clamp(cvAt(pcInspReach, 1.7), 0.3, 20.0) * 28.3;
		double traceLen = inspReach + pmo.height + pmo.radius;

		// RSQ: REMA's engine keeps what each hand's laser rests on (LaserTraceTargetMain/Off).
		// QZD 17.3 has no such field, so each hand traces for itself.
		tgt = laserTarget(pmo, 0, traceLen);
		if (tgt != null) hand = 0;
		else
		{
			tgt = laserTarget(pmo, 1, traceLen);
			if (tgt != null) hand = 1;
		}

		// Anything already in somebody's inventory is not a thing in the
		// world to consider -- that includes the two in your own hands, which
		// a laser can easily rest on. Asked of Inventory rather than Weapon
		// so it covers a pickup stand-in too.
		let tinv = Inventory(tgt);
		if (tinv != null && tinv.Owner != null) tgt = null;

		// ONLY UP CLOSE (owner 2026-11-12 14:11: "they shouldnt say anything until we are within maybe 2 meters of them,
		// less, even. we have that inspection card we get when we point at a floor model. we need more specific conditions
		// for it, like, tie it to this. i can't be seeing it when i don't want to see it"): a weapon further than Inspect
		// Within (wr_inspect_reach, metres, 1.7: the distance the legendary drop's own word shows at) is not inspected.
		if (tgt != null && pmo.Distance3D(tgt) > inspReach) tgt = null;

		// TWO KINDS OF TARGET. A real weapon lying there is the ordinary
		// case. The other is a mod's slot-generic PICKUP STAND-IN, which is
		// not a Weapon at all and so was invisible here until now.
		//
		// Nothing else is accepted: the laser rests on monsters, walls and
		// scenery constantly, and a card for those would be noise.
		Weapon foundW = Weapon(tgt);
		bool  isPickup = false;
		string pickLabel = "";
		if (foundW == null && tgt != null)
			[isPickup, pickLabel] = pickupStandIn(tgt, pmo);

		Actor found = (foundW != null) ? Actor(foundW) : (isPickup ? tgt : null);

		if (found == null)
		{
			// GRACE, not an instant cut. A laser resting on a pickup wobbles
			// off it constantly; without this the card strobes.
			if (mInspectTics > 0) --mInspectTics;
			if (mInspectTics <= 0) endInspect();
			return;
		}

		// A different weapon restarts the dwell rather than inheriting the
		// last one's progress.
		if (found != mInspectCand)
		{
			mInspectCand = found;
			mInspectTics = 0;
		}

		mInspectHand = hand;

		if (!pcInspDwell) pcInspDwell = RSQWR_CvKeep.Find("wr_inspect_dwell");
		int want = int(cvAt(pcInspDwell, 18.0));
		// Capped just past the dwell. The counter is also the grace that runs
		// down after the laser leaves the target, so an uncapped count froze
		// the card in mid-air for exactly as long as you had been looking.
		if (mInspectTics < want + 3) ++mInspectTics;
		if (mInspectTics < want) return;

		// TWO DIFFERENT CARDS, and which one appears depends on whether
		// there is anything to compare against.
		//
		// With a weapon in that hand, the question is a TRADE -- this versus
		// that -- and a table answers it. With an empty hand there is no
		// trade, only "what is this", which is exactly what the ordinary
		// data sheet already says better than a table with one column
		// filled could.
		Weapon mine = (mInspectHand == 1) ? pmo.player.OffhandWeapon
		                                  : pmo.player.ReadyWeapon;

		// A pickup stand-in has nothing to compare WITH -- it is a promise of
		// a weapon, not a weapon, and none of the resolver's stats exist for
		// it. So the trade card is a weapon-only path by construction.
		bool wantCompare = (foundW != null && mine != null && mine != foundW
		                    && cv("wr_inspect_delta", 0.0) > 0.0);

		// Re-strung when the target changes, AND on a cadence while it does not.
		//
		// Neither fill is cheap enough for every tic, but once-only was worse:
		// inspect mode has no lock timer, so a floor weapon's DESPAWN clock -- the
		// row whose own comment calls it "the row with a deadline on it" -- sat at
		// whatever second it read when the dwell completed, indefinitely. Same
		// cadence the ring's sheet uses. Audit finding #25.
		// THE HELD WEAPON AND THE MODE COUNT AS CHANGES TOO.
		//
		// `mine` and `wantCompare` are recomputed every tic, but only a change of
		// the FLOOR weapon triggered a re-fill -- so switching what you are
		// holding while still pointing at the same pickup left the card reading
		// "vs PISTOL", with the HELD column and every better/worse verdict still
		// about the pistol. The card silently lied about the one question it
		// exists to answer.
		//
		// wantCompare flipping is the worse half: with no rebuild, layoutCompare
		// runs with mCmpPlate == 0 (or layoutInspect with mSheetPlate == 0, since
		// the compare branch called clearSheet), both early-return, and whichever
		// card IS on screen stops being positioned and hangs frozen in mid-air.
		// Audit finding #21 / #24.
		bool inspDue = (level.maptime - mInspectBuiltTic) >= SHEET_TICK;
		if (mInspectWpn != found || mInspectMine != mine
		    || mInspectCompare != wantCompare || inspDue)
		{
			mInspectWpn     = found;
			mInspectMine    = mine;
			mInspectCompare = wantCompare;
			mInspectBuiltTic = level.maptime;

			if (wantCompare)
			{
				clearSheet();
				if (mCmpPlate == 0) buildCompare();
				fillCompare(foundW, mine);
			}
			else
			{
				clearCompare();
				if (mSheetPlate == 0) buildSheet();
				mSheetShown = null;          // force buildSheetRows to redraw
				if (foundW != null) buildSheetRows(foundW);
				else                buildPickupRows(pickLabel);
				blankRestOfSheet();
			}
		}

		if (wantCompare) layoutCompare(pmo);
		else             layoutInspect(pmo);
	}

	//==========================================================================
	// THE COMPARISON CARD.
	//
	// Built once, restrung as the target changes, torn down with inspect
	// mode -- the same lifecycle the sheet's own row pool has, and for the
	// same reason: a billboard created per tic is a billboard leaked per tic.
	private void buildCompare()
	{
		clearCompare();

		double w = panelWNow() * CMP_W_CARDS;
		double h = panelHNow() * CMP_H_CARDS;

		mCmpPlate = wr_BB.AddBillboardPersistent(
			(0, 0, 0), w, h, 0, 0,
			wr_BB.BBF_FIXED, plateKind(), plateShape(),
			SHEET_BG, wr_BB.BBFL_NOHIT, 0, "");
		wr_BB.SetBillboardGradient(mCmpPlate, SHEET_BG2);

		mCmpAccent = wr_BB.AddBillboardPersistent(
			(0, 0, 0), w, 0.3, 0, 0,
			wr_BB.BBF_FIXED, wr_BB.BB_PANEL, 0,
			SHEET_ACCENT, wr_BB.BBFL_NOHIT, 0, "");

		mCmpTitle = mkCmpText(SHEET_ACCENT);
		mCmpSub   = mkCmpText(SHEET_DIM);
		mCmpHeadA = mkCmpText(SHEET_DIM);
		mCmpHeadB = mkCmpText(SHEET_DIM);

		for (int i = 0; i < CMP_ROW_POOL; ++i)
		{
			mCmpLabel.Push(mkCmpText(SHEET_DIM));
			mCmpA.Push(mkCmpText(SHEET_TEXT));
			mCmpB.Push(mkCmpText(SHEET_TEXT));
		}
		mCmpUsed = 0;
	}

	private int mkCmpText(int col)
	{
		return wr_BB.AddBillboardPersistent(
			(0, 0, 0), 3.5, 2.5, 0, 0,
			wr_BB.BBF_FIXED, wr_BB.BB_TEXT, 0,
			col, wr_BB.BBFL_NOHIT, 0, "");
	}

	private void clearCompare()
	{
		for (int i = 0; i < mCmpLabel.Size(); ++i) if (mCmpLabel[i]) wr_BB.RemoveBillboard(mCmpLabel[i]);
		for (int i = 0; i < mCmpA.Size(); ++i)     if (mCmpA[i])     wr_BB.RemoveBillboard(mCmpA[i]);
		for (int i = 0; i < mCmpB.Size(); ++i)     if (mCmpB[i])     wr_BB.RemoveBillboard(mCmpB[i]);
		mCmpLabel.Clear(); mCmpA.Clear(); mCmpB.Clear();

		if (mCmpPlate)  wr_BB.RemoveBillboard(mCmpPlate);
		if (mCmpAccent) wr_BB.RemoveBillboard(mCmpAccent);
		if (mCmpTitle)  wr_BB.RemoveBillboard(mCmpTitle);
		if (mCmpSub)    wr_BB.RemoveBillboard(mCmpSub);
		if (mCmpHeadA)  wr_BB.RemoveBillboard(mCmpHeadA);
		if (mCmpHeadB)  wr_BB.RemoveBillboard(mCmpHeadB);
		mCmpPlate = 0; mCmpAccent = 0; mCmpTitle = 0; mCmpSub = 0;
		mCmpHeadA = 0; mCmpHeadB = 0;
		mCmpUsed = 0;
	}

	// One line: a label and two values. Colour is decided per SIDE rather
	// than per row -- the better of the two is lit, the loser dimmed -- so
	// the verdict reads without parsing either number.
	// better: 1 = the world weapon wins, -1 = the held one, 0 = neither.
	private void cmpRow(string label, string a, string b, int better)
	{
		if (mCmpUsed >= mCmpLabel.Size()) return;
		int i = mCmpUsed;
		++mCmpUsed;

		wr_BB.SetBillboardText(mCmpLabel[i], label);
		wr_BB.UpdateBillboard(mCmpLabel[i], 0, SHEET_DIM);

		wr_BB.SetBillboardText(mCmpA[i], a);
		wr_BB.UpdateBillboard(mCmpA[i], 0,
			(better > 0) ? color(COLOR_DELTA_UP)
			: (better < 0) ? color(COLOR_DELTA_DOWN) : color(SHEET_TEXT));

		wr_BB.SetBillboardText(mCmpB[i], b);
		wr_BB.UpdateBillboard(mCmpB[i], 0,
			(better < 0) ? color(COLOR_DELTA_UP)
			: (better > 0) ? color(COLOR_DELTA_DOWN) : color(SHEET_TEXT));
	}

	private void blankRestOfCompare()
	{
		for (int i = mCmpUsed; i < mCmpLabel.Size(); ++i)
		{
			wr_BB.SetBillboardText(mCmpLabel[i], "");
			wr_BB.SetBillboardText(mCmpA[i], "");
			wr_BB.SetBillboardText(mCmpB[i], "");
		}
	}

	// Fill the card for one pair. found is the weapon in the world, mine the
	// one that hand is currently holding.
	private void fillCompare(Weapon found, Weapon mine)
	{
		mCmpUsed = 0;

		// The three inventory-facing rows below need the player, which the
		// two weapons alone cannot supply -- the one on the floor has no
		// owner at all, which is the whole reason this card exists.
		let pmo = players[consoleplayer].mo;

		wr_BB.SetBillboardText(mCmpTitle, "" .. found.GetTag());
		wr_BB.SetBillboardText(mCmpSub,   "vs " .. mine.GetTag());
		wr_BB.SetBillboardText(mCmpHeadA, "THIS");
		wr_BB.SetBillboardText(mCmpHeadB, "HELD");

		cmpStat(found, mine, "DPS", 0);
		cmpStat(found, mine, "DAMAGE", 1);
		cmpStat(found, mine, "ROF", 2);
		cmpStat(found, mine, "MAG", 3);
		cmpStat(found, mine, "PELLETS", 4);

		// AMMO TYPE, and it is not a number -- it is the question "can I even
		// feed this". A better gun you have no ammo for is not better, and
		// nothing else on this card would say so.
		cmpRow("AMMO", ammoLabel(found), ammoLabel(mine), 0);

		// TIER, only when BOTH sides have one. A rarity word against a blank
		// is not a comparison.
		bool ta, tb; string wa, wb;
		[ta, wa] = tierWordOf(found);
		[tb, wb] = tierWordOf(mine);
		if (ta && tb) cmpRow("TIER", wa, wb, 0);

		// WHAT IT COSTS YOU IN HANDS. A two-handed weapon takes the other
		// hand out of play, so it is not competing on damage alone -- it is
		// competing against whatever that hand was doing.
		cmpRow("HANDS", handsWord(found), handsWord(mine), 0);

		// EVERY MOD-SPECIFIC ROW EITHER WEAPON HAS, from the exact same
		// reader functions the ordinary sheet already trusts.
		//
		// The condensed version of this ("UPGRADES: 3" as a bare count) was
		// wrong, and not for a subtle reason: eleven compat files exist
		// specifically to surface what a weapon actually carries -- augment
		// types, rolled effects, which Mod Station slots are filled, a
		// player's own rolled stats -- and collapsing all of that into one
		// number was throwing the entire point of those files away for the
		// one card where showing it matters most.
		//
		// MERGED BY LABEL, NOT FORCED INTO A SHARED SCHEMA. Two weapons from
		// the SAME mod share a label ("AUG" vs "AUG") and sit in one row
		// side by side. Two weapons from DIFFERENT mods do not pretend to
		// share a concept -- Insurrection's augments and DRLA's mods are not
		// the same axis -- so each gets its own row with the other column
		// left at "--", which shows everything either weapon offers without
		// inventing a comparison that is not real.
		Array<string> la, va, lb, vb;
		modRowsOf(found, la, va);
		modRowsOf(mine,  lb, vb);

		Array<bool> usedB;
		for (int i = 0; i < lb.Size(); ++i) usedB.Push(false);

		for (int i = 0; i < la.Size(); ++i)
		{
			int match = -1;
			for (int j = 0; j < lb.Size(); ++j)
			{
				if (!usedB[j] && lb[j] == la[i]) { match = j; break; }
			}
			if (match >= 0)
			{
				usedB[match] = true;
				cmpRow(la[i], va[i], vb[match], 0);
			}
			else cmpRow(la[i], va[i], "--", 0);
		}
		for (int j = 0; j < lb.Size(); ++j)
		{
			if (!usedB[j]) cmpRow(lb[j], "--", vb[j], 0);
		}

				blankRestOfCompare();
	}

	// Melee / two-handed / off-hand-only, in the same words the ring's own
	// title row uses, so the two surfaces never describe one weapon
	// differently.
	private static string handsWord(Weapon w)
	{
		if (!w) return "--";
		if (w.bMeleeWeapon) return "MELEE";
		if (w.bTwoHanded)   return "TWO";
		if (w.bOffhandWeapon) return "OFF";
		return "ONE";
	}

	// EVERY SUPPLEMENTARY ROW A SINGLE WEAPON COULD PRODUCE, from every
	// compat file in this mod -- the exact same calls buildSheetRows() makes
	// for the sheet, run here for one weapon in isolation so fillCompare()
	// can run it twice and merge the results.
	//
	// Only what is not ALREADY covered by wr_stats.zs is included. BorderDoom's
	// damage/accuracy/rate-of-fire/clip and Pandemonia's magazine are all
	// resolved sources for the universal DAMAGE/ROF/MAG rows already drawn
	// above this block -- repeating them here would be the same number
	// twice under two different labels.
	private static void modRowsOf(Weapon w, out Array<string> labels, out Array<string> values)
	{
		labels.Clear();
		values.Clear();
		if (!w) return;

		// LegenDoom
		string ldE = wr_CompatLegenDoom.EffectsOf(w);
		if (ldE.Length() > 0) { labels.Push("EFFECT"); values.Push(ldE); }

		// RSQ: Gun Bonsai (wr_q_bonsai.zs) -- level and how many upgrades
		int gbLv = cv("wr_sheet_bonsai", 1.0) > 0.0 ? WR_Bonsai.Level(null, w) : -1;
		if (gbLv >= 0)
		{
			Array<String> gbN; Array<int> gbL;
			int gbC = WR_Bonsai.Upgrades(null, w, gbN, gbL);
			labels.Push("BONSAI");
			values.Push(gbC > 0 ? String.Format("LV %d  %d UPG", gbLv, gbC) : String.Format("LV %d", gbLv));
		}

		// DRLA
		int drlaM1, drlaM2;
		[drlaM1, drlaM2] = wr_CompatDRLA.ModsOf(w);
		if (drlaM1 != 0 || drlaM2 != 0)
		{
			labels.Push("MOD");
			values.Push(wr_CompatDRLA.ModsWord(drlaM1, drlaM2));
		}

		// Pandemonia Insurrection
		bool insHas; int insCur, insMax;
		[insHas, insCur, insMax] = wr_CompatPandemoniaInsurrection.CountOf(w);
		if (insHas && insCur > 0)
		{
			string b = wr_CompatPandemoniaInsurrection.BreakdownOf(w);
			labels.Push("AUG");
			values.Push(b.Length() ? String.Format("%d/%d %s", insCur, insMax, b)
			                       : String.Format("%d/%d", insCur, insMax));
		}

		bool insColHas; string insCol;
		[insColHas, insCol] = wr_CompatPandemoniaInsurrection.ColorTagOf(w);
		if (insColHas) { labels.Push("TAG"); values.Push(insCol); }

		bool insDHas; int insDCur, insDMax; bool insDBroken;
		[insDHas, insDCur, insDMax, insDBroken] = wr_CompatPandemoniaInsurrection.DurabilityOf(w);
		if (insDHas)
		{
			labels.Push("DURA");
			values.Push(insDBroken ? "BROKEN" : String.Format("%d/%d", insDCur, insDMax));
		}

		bool insSHas; string insSup;
		[insSHas, insSup] = wr_CompatPandemoniaInsurrection.SuperiorOf(w);
		if (insSHas) { labels.Push("SUPERIOR"); values.Push(insSup); }

		bool insCHas; int insCCur, insCMax;
		[insCHas, insCCur, insCMax] = wr_CompatPandemoniaInsurrection.ComboOf(w);
		if (insCHas) { labels.Push("COMBO"); values.Push(String.Format("%d/%d", insCCur, insCMax)); }

		bool insAHas; int insALvl, insACharge;
		[insAHas, insALvl, insACharge] = wr_CompatPandemoniaInsurrection.AeonstaveOf(w);
		if (insAHas)
		{
			labels.Push("AEON");
			values.Push(String.Format("LVL %d %d/%d", insALvl, insACharge,
			            wr_CompatPandemoniaInsurrection.AEON_CHARGE_MAX));
		}

		// Pandemonia base
		bool pdHas; int pdCur, pdMax; bool pdBroken;
		[pdHas, pdCur, pdMax, pdBroken] = wr_CompatPandemonia.DurabilityOf(w);
		// Guarded against Insurrection's identical reader -- see the note on the
		// sheet's copy. Two DURA labels here meant the merge loop emitted two
		// identical comparison rows. Audit finding #36.
		if (pdHas && !insDHas)
		{
			labels.Push("DURA");
			values.Push(pdBroken ? "BROKEN" : String.Format("%d/%d", pdCur, pdMax));
		}

		bool psHas, ps1, ps2; string psLabel;
		[psHas, ps1, ps2, psLabel] = wr_CompatPandemonia.SidegradesOf(w);
		if (psHas)
		{
			labels.Push("SIDEGRADE");
			values.Push(psLabel.Length() ? psLabel
			            : String.Format("%d/2", (ps1 ? 1 : 0) + (ps2 ? 1 : 0)));
		}

		bool glHas; int glLvl;
		[glHas, glLvl] = wr_CompatPandemonia.GameLevelOf(w);
		if (glHas) { labels.Push("GAME LVL"); values.Push(String.Format("%d", glLvl)); }

		// Pandemonia Anarchy
		bool sigHas; int sigLvl, sigPts, sigMax; bool sigCd;
		[sigHas, sigLvl, sigPts, sigMax, sigCd] = wr_CompatPandemoniaAnarchy.SigilOf(w);
		if (sigHas)
		{
			labels.Push("SIGIL");
			values.Push(String.Format("LVL %d  %d/%d", sigLvl, sigPts, sigMax));
		}

		// Guncaster
		bool gcHas; double gcCd;
		[gcHas, gcCd] = wr_CompatGuncaster.SpellCooldownOf(w);
		if (gcHas) { labels.Push("SPELL CD"); values.Push(String.Format("%.1fs", gcCd)); }

		string gcRes = wr_CompatGuncaster.ResourcesOf(w);
		if (gcRes.Length() > 0) { labels.Push("RESOURCES"); values.Push(gcRes); }

		// MetaDoom
		bool mhHas; int mHeat, mShots;
		[mhHas, mHeat, mShots] = wr_CompatMetaDoom.HeatOf(w);
		if (mhHas) { labels.Push("HEAT"); values.Push(String.Format("%d/5", mHeat)); }

		bool mkHas; int mKeys;
		[mkHas, mKeys] = wr_CompatMetaDoom.KeysOf(w);
		if (mkHas) { labels.Push("KEYS"); values.Push(String.Format("%d/3", mKeys)); }

		// Doomablo (player-side, but attached to the weapon's owner and worth
		// showing here the same way the sheet shows it regardless of rarity)
		bool dlHas; int dLvl; double dXp, dXpNext; int dPts;
		[dlHas, dLvl, dXp, dXpNext, dPts] = wr_CompatDoomablo.LevelOf(w);
		if (dlHas) { labels.Push("LVL"); values.Push(String.Format("%d", dLvl)); }

		bool diHas; int dInferno;
		[diHas, dInferno] = wr_CompatDoomablo.InfernoLevelOf(w);
		if (diHas) { labels.Push("INFERNO"); values.Push(String.Format("%d", dInferno)); }

		bool dsHas; int dVit, dCrc, dCrd, dStr, dRf;
		[dsHas, dVit, dCrc, dCrd, dStr, dRf] = wr_CompatDoomablo.StatsOf(w);
		if (dsHas)
		{
			labels.Push("STATS");
			values.Push(String.Format("VIT%d STR%d CRT%d%%", dVit, dStr, dCrc));
		}

		// BorderDoom -- only LEVEL, since damage/accuracy/rof/clip are
		// already the universal rows' declared source.
		bool bdHas; int bdDmg, bdAcc, bdRof, bdRcl, bdClip, bdLvl;
		[bdHas, bdDmg, bdAcc, bdRof, bdRcl, bdClip, bdLvl] = wr_CompatBorderDoom.StatsOf(w);
		if (bdHas) { labels.Push("BD LVL"); values.Push(String.Format("%d", bdLvl)); }

		// DOOM Infinite -- everything the universal rows cannot carry. The
		// rolled stats themselves (damage, rate of fire, pellets, crit) are
		// already the DECLARED source for those rows, so repeating them here
		// would print the same number twice under two labels.
		bool diQHas; string diQ;
		[diQHas, diQ] = wr_CompatDoomInfinite.QuirksOf(w);
		if (diQHas) { labels.Push("QUIRKS"); values.Push(diQ); }

		bool diLHas; string diL;
		[diLHas, diL] = wr_CompatDoomInfinite.LoadoutOf(w);
		if (diLHas) { labels.Push("LOADOUT"); values.Push(diL); }

		bool diSHas; double diS;
		[diSHas, diS] = wr_CompatDoomInfinite.SpreadOf(w);
		if (diSHas) { labels.Push("SPREAD"); values.Push(String.Format("%.1f", diS)); }

		bool diCHas; int diC;
		[diCHas, diC] = wr_CompatDoomInfinite.AmmoCostOf(w);
		if (diCHas) { labels.Push("AMMO COST"); values.Push(String.Format("%d", diC)); }

		bool diJHas; int diJ;
		[diJHas, diJ] = wr_CompatDoomInfinite.JamOf(w);
		if (diJHas) { labels.Push("JAM"); values.Push(String.Format("%d%%", diJ)); }

		bool diKHas; string diK;
		[diKHas, diK] = wr_CompatDoomInfinite.LocksOf(w);
		if (diKHas) { labels.Push("LOCKED"); values.Push(diK); }

		bool diOHas; int diOv, diOm;
		[diOHas, diOv, diOm] = wr_CompatDoomInfinite.OverchargeOf(w);
		if (diOHas) { labels.Push("OVERCHARGE"); values.Push(String.Format("%d/%d", diOv, diOm)); }

		bool diDHas; int diD;
		[diDHas, diD] = wr_CompatDoomInfinite.DespawnOf(w);
		if (diDHas) { labels.Push("DESPAWN"); values.Push(String.Format("%ds", diD)); }

		bool diHHas; int diHv; double diHp;
		[diHHas, diHv, diHp] = wr_CompatDoomInfinite.HeatOf(w);
		if (diHHas) { labels.Push("HEAT"); values.Push(String.Format("%d/100", diHv)); }

		// Combined Arms
		bool caHHas; int caH, caHMax, caOver;
		[caHHas, caH, caHMax, caOver] = wr_CompatCombinedArms.HeatOf(w);
		if (caHHas)
		{
			labels.Push("HEAT");
			values.Push(caOver > 0 ? "OVERHEAT" : String.Format("%d/%d", caH, caHMax));
		}

		bool caRHas; string caRRow;
		[caRHas, caRRow] = wr_CompatCombinedArms.ResourceRow(w);
		if (caRHas) { labels.Push("RESOURCE"); values.Push(caRRow); }

		bool caCHas; string caCRow;
		[caCHas, caCRow] = wr_CompatCombinedArms.CooldownRow(w);
		if (caCHas) { labels.Push("COOLDOWN"); values.Push(caCRow); }

		bool caUHas; string caURow;
		[caUHas, caURow] = wr_CompatCombinedArms.UpgradeRow(w);
		if (caUHas) { labels.Push("UPGRADE"); values.Push(caURow); }

		bool caEHas; string caERow;
		[caEHas, caERow] = wr_CompatCombinedArms.ExpiryRow(w);
		if (caEHas) { labels.Push("EXPIRES"); values.Push(caERow); }

		bool caHiHas; string caHiRow;
		[caHiHas, caHiRow] = wr_CompatCombinedArms.HiddenRow(w);
		if (caHiHas) { labels.Push("HIDDEN"); values.Push(caHiRow); }

		// Final Doomer
		bool fdNHas; string fdNRow;
		[fdNHas, fdNRow] = wr_CompatFinalDoomer.NameOf(w);
		if (fdNHas) { labels.Push("SET"); values.Push(fdNRow); }

		bool fdSprHas; int fdSprN, fdSprMax;
		[fdSprHas, fdSprN, fdSprMax] = wr_CompatFinalDoomer.InaccuracyOf(w);
		if (fdSprHas) { labels.Push("SPREAD"); values.Push(String.Format("%d/%d", fdSprN, fdSprMax)); }

		bool fdBfgHas; int fdBfgN, fdBfgMax;
		[fdBfgHas, fdBfgN, fdBfgMax] = wr_CompatFinalDoomer.BfgChargeOf(w);
		if (fdBfgHas) { labels.Push("CHARGE"); values.Push(String.Format("%d/%d", fdBfgN, fdBfgMax)); }

		bool fdFcHas; int fdFcStage;
		[fdFcHas, fdFcStage] = wr_CompatFinalDoomer.FistComboOf(w);
		if (fdFcHas) { labels.Push("COMBO"); values.Push(String.Format("%d/2", fdFcStage)); }

		bool fdBuHas; int fdBuN, fdBuMax;
		[fdBuHas, fdBuN, fdBuMax] = wr_CompatFinalDoomer.BurstOf(w);
		if (fdBuHas) { labels.Push("BURST"); values.Push(String.Format("%d/%d", fdBuN, fdBuMax)); }

		bool fdHalHas; string fdHalWord;
		[fdHalHas, fdHalWord] = wr_CompatFinalDoomer.HaldermanOf(w);
		if (fdHalHas) { labels.Push("MODE"); values.Push(fdHalWord); }

		bool fdMagHas; int fdMagL, fdMagR, fdMagMax;
		[fdMagHas, fdMagL, fdMagR, fdMagMax] = wr_CompatFinalDoomer.MagnumsOf(w);
		if (fdMagHas) { labels.Push("CYLINDERS"); values.Push(String.Format("L%d R%d /%d", fdMagL, fdMagR, fdMagMax)); }

		bool fdPumpHas; int fdPumpN, fdPumpMax;
		[fdPumpHas, fdPumpN, fdPumpMax] = wr_CompatFinalDoomer.PumpOf(w);
		if (fdPumpHas) { labels.Push("PUMP"); values.Push(String.Format("%d/%d", fdPumpN, fdPumpMax)); }

		bool fdC4Has; int fdC4N, fdC4Max;
		[fdC4Has, fdC4N, fdC4Max] = wr_CompatFinalDoomer.C4Of(w);
		if (fdC4Has) { labels.Push("C4 CHARGES"); values.Push(String.Format("%d/%d", fdC4N, fdC4Max)); }

		bool fdVcHas; int fdVcStage;
		[fdVcHas, fdVcStage] = wr_CompatFinalDoomer.VendettaComboOf(w);
		if (fdVcHas) { labels.Push("COMBO"); values.Push(String.Format("%d/2", fdVcStage)); }

		bool fdSgHas; int fdSgN, fdSgMax;
		[fdSgHas, fdSgN, fdSgMax] = wr_CompatFinalDoomer.ShattergunOf(w);
		if (fdSgHas) { labels.Push("BURST"); values.Push(String.Format("%d/%d", fdSgN, fdSgMax)); }

		bool fdLockHas; bool fdLocked;
		[fdLockHas, fdLocked] = wr_CompatFinalDoomer.BfgLockOf(w);
		if (fdLockHas) { labels.Push("LOCK"); values.Push(fdLocked ? "LOCKED" : "SCANNING"); }

		bool fdKatHas; bool fdKatDrawn; bool fdKatNrg;
		[fdKatHas, fdKatDrawn, fdKatNrg] = wr_CompatFinalDoomer.KatanaOf(w);
		if (fdKatHas) { labels.Push("KATANA"); values.Push(fdKatDrawn ? "DRAWN" : "SHEATHED"); }

		bool fdNdlHas; int fdNdlN, fdNdlMax;
		[fdNdlHas, fdNdlN, fdNdlMax] = wr_CompatFinalDoomer.NeedlerOf(w);
		if (fdNdlHas) { labels.Push("BURST"); values.Push(String.Format("%d/%d", fdNdlN, fdNdlMax)); }

		bool fdNanoHas; bool fdNanoOn;
		[fdNanoHas, fdNanoOn] = wr_CompatFinalDoomer.NanoCoreOf(w);
		if (fdNanoHas) { labels.Push("NANOCORE"); values.Push(fdNanoOn ? "ACTIVE" : "READY"); }

		bool fdFChHas; int fdFChN, fdFChMax;
		[fdFChHas, fdFChN, fdFChMax] = wr_CompatFinalDoomer.FistChargeOf(w);
		if (fdFChHas) { labels.Push("CHARGE"); values.Push(String.Format("%d/%d", fdFChN, fdFChMax)); }

		bool fdPChHas; int fdPChN, fdPChMax;
		[fdPChHas, fdPChN, fdPChMax] = wr_CompatFinalDoomer.PistolChargeOf(w);
		if (fdPChHas) { labels.Push("CHARGE"); values.Push(String.Format("%d/%d", fdPChN, fdPChMax)); }

		bool fdHeatHas; int fdHeatN, fdHeatMax; bool fdHeatOn;
		[fdHeatHas, fdHeatN, fdHeatMax, fdHeatOn] = wr_CompatFinalDoomer.ThermoCoatOf(w);
		if (fdHeatHas) { labels.Push("HEAT"); values.Push(fdHeatOn ? String.Format("%d/%d ACTIVE", fdHeatN, fdHeatMax) : String.Format("%d/%d", fdHeatN, fdHeatMax)); }

		bool fdWcHas; int fdWcN, fdWcMax; bool fdWcOver;
		[fdWcHas, fdWcN, fdWcMax, fdWcOver] = wr_CompatFinalDoomer.WmChaingunOf(w);
		if (fdWcHas) { labels.Push("SPEED"); values.Push(fdWcOver ? String.Format("%d/%d OVERLOAD", fdWcN, fdWcMax) : String.Format("%d/%d", fdWcN, fdWcMax)); }

		bool fdWbHas; int fdWbTics;
		[fdWbHas, fdWbTics] = wr_CompatFinalDoomer.WmBfgOf(w);
		if (fdWbHas) { labels.Push("FIRING"); values.Push(String.Format("%ds", fdWbTics / 35 + 1)); }

		bool fdWrHas; int fdWrN, fdWrMax;
		[fdWrHas, fdWrN, fdWrMax] = wr_CompatFinalDoomer.WmRocketOf(w);
		if (fdWrHas) { labels.Push("CHARGE"); values.Push(String.Format("%d/%d", fdWrN, fdWrMax)); }
	}

	// One resolved stat, both weapons, side by side.
	//
	// NEVER PICKS A WINNER ACROSS A MASK. A cursed stat still draws its row
	// -- the player should see that the stat exists and is hidden -- but as
	// ??? with neither side lit, because colouring one better would leak the
	// very comparison the curse exists to prevent.
	private void cmpStat(Weapon a, Weapon b, string label, int which)
	{
		int sa, sb;
		double va, vb;
		string ta, tb;

		if (which == 0 || which == 1)
		{
			int alo, ahi, blo, bhi;
			if (which == 0) { [sa, alo, ahi] = wr_Stats.Dps(a);    [sb, blo, bhi] = wr_Stats.Dps(b); }
			else            { [sa, alo, ahi] = wr_Stats.Damage(a); [sb, blo, bhi] = wr_Stats.Damage(b); }
			// A RANGE COMPARES BY ITS MIDPOINT -- two spans have no single
			// difference, and the midpoint is what a player means by "hits
			// harder". Both full spans are still PRINTED; only the verdict
			// is decided on the midpoint.
			va = double(alo + ahi) * 0.5;
			vb = double(blo + bhi) * 0.5;
			ta = wr_Stats.Span(alo, ahi);
			tb = wr_Stats.Span(blo, bhi);
		}
		else if (which == 2)
		{
			[sa, va] = wr_Stats.Rof(a);
			[sb, vb] = wr_Stats.Rof(b);
			ta = String.Format("%.1f/s", va);
			tb = String.Format("%.1f/s", vb);
		}
		else if (which == 3)
		{
			int ai, bi, la, lb;
			[sa, la, ai] = wr_Stats.Magazine(a);
			[sb, lb, bi] = wr_Stats.Magazine(b);
			va = double(ai); vb = double(bi);
			ta = String.Format("%d", ai);
			tb = String.Format("%d", bi);
		}
		else
		{
			int ai, bi;
			[sa, ai] = wr_Stats.Pellets(a);
			[sb, bi] = wr_Stats.Pellets(b);
			va = double(ai); vb = double(bi);
			ta = String.Format("%d%s", ai, wr_Stats.FloorMark(sa));
			tb = String.Format("%d%s", bi, wr_Stats.FloorMark(sb));
		}

		if (sa == wr_Stats.SRC_MASKED || sb == wr_Stats.SRC_MASKED)
		{
			cmpRow(label,
			       sa == wr_Stats.SRC_MASKED ? "???" : ta,
			       sb == wr_Stats.SRC_MASKED ? "???" : tb, 0);
			return;
		}

		// A row neither side can answer says nothing and is skipped. One side
		// answering is still worth drawing, with the other as "--".
		if (sa == wr_Stats.SRC_UNKNOWN && sb == wr_Stats.SRC_UNKNOWN) return;
		if (sa == wr_Stats.SRC_UNKNOWN) { cmpRow(label, "--", tb, 0); return; }
		if (sb == wr_Stats.SRC_UNKNOWN) { cmpRow(label, ta, "--", 0); return; }

		int better = (va > vb + 0.05) ? 1 : (vb > va + 0.05) ? -1 : 0;
		cmpRow(label, ta, tb, better);
	}

	// The tier WORD for whichever mod rolled this weapon, if any did. Reuses
	// the same four readers the ring title row uses rather than starting a
	// second table that could drift out of step with it.
	private static bool, string tierWordOf(Weapon w)
	{
		int tier;
		if (wr_Field.GetFieldInt(w, "Tier", tier)) return true, tierWord(tier);

		bool got; int r;
		[got, r] = wr_CompatLegenDoom.RarityOf(w);
		if (got) return true, wr_CompatLegenDoom.RarityWord(r);

		[got, r] = wr_CompatDRLA.TierOf(w);
		if (got) return true, wr_CompatDRLA.TierWord(r);

		[got, r] = wr_CompatDoomablo.RarityOf(w);
		if (got) return true, wr_CompatDoomablo.RarityWord(r);

		bool diGot; color diCol; string diWord;
		[diGot, diCol, diWord] = wr_CompatDoomInfinite.FlavorOf(w);
		if (diGot) return true, diWord;

		return false, "";
	}

	// Three columns, laid out every tic so the card tracks the hand rather
	// than hanging where the pickup was first seen.
	private void layoutCompare(PlayerPawn pmo, bool atRing = false)
	{
		if (mCmpPlate == 0) return;

		double viewYaw = pmo.angle;
		Vector3 right  = (cos(viewYaw - 90), sin(viewYaw - 90), 0);
		Vector3 centre = handPos(pmo, mInspectHand) + (0, 0, cv("wr_rise", 2.0));
		// RSQ: the two-hand comparison stands where the sheet does, in the middle of the ring
		if (atRing && mHaveAnchor) centre = mAnchor + (0, 0, cv("wr_rise", 2.0));
		Vector3 lift   = (cos(viewYaw + 180), sin(viewYaw + 180), 0) * LABEL_LIFT;
		double  yaw    = viewYaw + 180;
		double  tilt   = PANEL_TILT;

		double w = panelWNow() * CMP_W_CARDS;
		double h = panelHNow() * CMP_H_CARDS;

		wr_BB.MoveBillboard(mCmpPlate, centre);
		wr_BB.ResizeBillboard(mCmpPlate, w, h);
		wr_BB.OrientBillboard(mCmpPlate, yaw, tilt, wr_BB.BBF_FIXED);

		double top = h * 0.5;

		wr_BB.MoveBillboard(mCmpAccent, centre + lift + (0, 0, top - h * 0.03));
		wr_BB.ResizeBillboard(mCmpAccent, w * 0.94, h * 0.02);
		wr_BB.OrientBillboard(mCmpAccent, yaw, tilt, wr_BB.BBF_FIXED);

		double rowH = h * CMP_ROW_FRAC;

		// Title and subtitle span the whole card; the headers and every row
		// below them sit in their own column.
		placeCmp(mCmpTitle, centre + lift + (0, 0, top - h * 0.09), w * 0.9, rowH * 1.2, yaw, tilt);
		placeCmp(mCmpSub,   centre + lift + (0, 0, top - h * 0.17), w * 0.9, rowH * 0.9, yaw, tilt);

		double colL = -w * CMP_COL_LABEL;
		double colA =  w * CMP_COL_A;
		double colB =  w * CMP_COL_B;
		double colW =  w * CMP_COL_W;

		double y = top - h * CMP_ROWS_TOP;
		placeCmp(mCmpHeadA, centre + lift + right * colA + (0, 0, y), colW, rowH * 0.85, yaw, tilt);
		placeCmp(mCmpHeadB, centre + lift + right * colB + (0, 0, y), colW, rowH * 0.85, yaw, tilt);
		y -= rowH * CMP_ROW_PITCH;

		for (int i = 0; i < mCmpLabel.Size(); ++i)
		{
			placeCmp(mCmpLabel[i], centre + lift + right * colL + (0, 0, y), w * 0.30, rowH, yaw, tilt);
			placeCmp(mCmpA[i],     centre + lift + right * colA + (0, 0, y), colW,     rowH, yaw, tilt);
			placeCmp(mCmpB[i],     centre + lift + right * colB + (0, 0, y), colW,     rowH, yaw, tilt);
			y -= rowH * CMP_ROW_PITCH;
		}
	}

	private void placeCmp(int id, Vector3 pos, double w, double h, double yaw, double tilt)
	{
		if (id == 0) return;
		wr_BB.MoveBillboard(id, pos);
		wr_BB.ResizeBillboard(id, w, h);
		wr_BB.OrientBillboard(id, yaw, tilt, wr_BB.BBF_FIXED);
	}

	// Tear the inspect sheet down, but ONLY if inspect is what built it --
	// the ring's own sheet uses the same billboards and must not be freed out
	// from under it.
	private void endInspect()
	{
		mInspectCand = null;
		mInspectTics = 0;
		if (mInspectWpn == null) return;   // Actor now -- weapon or stand-in

		mInspectWpn = null;
		clearCompare();
		if (!mOpen) clearSheet();
	}

	// The inspect sheet rides the pointing hand, at the same tilt and facing
	// the ring's own sheet uses. Positioned every tic so it tracks the hand
	// rather than hanging where the pickup happened to be first seen.
	private void layoutInspect(PlayerPawn pmo)
	{
		if (mSheetPlate == 0) return;

		double viewYaw = pmo.angle;
		Vector3 viewRight = (cos(viewYaw - 90), sin(viewYaw - 90), 0);
		Vector3 wrist = syncHandPos(pmo, mInspectHand);

		double panelW = panelWNow();
		double panelH = panelHNow();

		layoutSheet(wrist, viewYaw, viewRight, PANEL_TILT,
		            cv("wr_rise", 2.0), 0.0, panelW, panelH, 0.0);
	}

	// NOT private: the star chart and the honeycomb point with the same ray
	// the ring does. Duplicating this would be duplicating the definition of
	// where a player's hand is, and the two copies would drift.
	// RSQ: the first actor a hand's ray reaches, within 512 units -- what REMA's engine tracked
	// for every hand as LaserTraceTargetMain/Off.
	private static Actor laserTarget(PlayerPawn pmo, int hand, double dist = 512)
	{
		Vector3 org, dir;
		[org, dir] = aimRay(pmo, hand);   // pointing: aimPos / aimDir, asked once: aimRay
		FLineTraceData t;
		pmo.LineTrace(atan2(dir.y, dir.x), dist, -asin(clamp(dir.z, -1.0, 1.0)), TRF_ABSPOSITION | TRF_ALLACTORS,
			org.z, org.x, org.y, t);
		if (t.HitType != TRACE_HitActor || t.HitActor == pmo) return null;
		return t.HitActor;
	}

	// RSQ: A HAND OFFSET IN TRUE PROPORTIONS. The engine divides a hand's height above or below
	// the eye by level.pixelstretch (hw_openxrdevice.cpp:597, :610; gl_openvr.cpp:1287-1289), so
	// the Z of a hand delta in map units reads 1/1.2 of its real size. A test written in real
	// centimetres or metres a second (the wrist-card pose, the pull and throw speeds) puts the Z
	// back first. Positions on the ring stay in map units: they and the cards share one space.
	static Vector3 trueDelta(Vector3 d) { return (d.x, d.y, d.z * level.pixelstretch); }

	// 2026-12-12 code read: the frame's hand carried to the body this tic (RSQWR_HandSync) for the pose tests and the
	// sheet on the wrist, which flickered while walking; the ring keeps handPos as it was tuned
	static Vector3 syncHandPos(PlayerPawn pmo, int hand)
	{
		Vector3 h = handPos(pmo, hand);
		return pmo.OverrideAttackPosDir ? RSQWR_HandSync.Fix(pmo, h, hand == 1 ? 1 : 0) : h;
	}

	static Vector3 handPos(PlayerPawn pmo, int hand)
	{
		if (pmo.OverrideAttackPosDir)
		{
			return (hand == 1) ? pmo.OffhandPos : pmo.AttackPos;
		}

		double yaw  = pmo.angle;
		double side = (hand == 1) ? -1.0 : 1.0;

		Vector3 head = pmo.Pos + (0, 0, pmo.player.viewheight);
		Vector3 fwd  = (cos(yaw), sin(yaw), 0);
		Vector3 rt   = (cos(yaw - 90), sin(yaw - 90), 0);

		return head + fwd * 22.0 + rt * (side * 11.0) - (0, 0, 8.0);
	}

	// The engine's own convention: a hand's facing is its angle plus ninety
	// degrees, not the angle itself.
	private static double handAngle(PlayerPawn pmo, int hand)
	{
		if (!pmo.OverrideAttackPosDir) return pmo.angle;

		return ((hand == 1) ? pmo.OffhandAngle : pmo.AttackAngle) + 90;
	}

	// The direction a hand points, as a unit vector.
	//
	// The Z SIGN is the trap, and the engine's own wheel gets it wrong: it feeds
	// raw OffhandPitch into an AngleToVector whose Z is -sin(pitch), while the
	// stored convention is up-POSITIVE (hw_vrmodes.cpp negates on the way in).
	// The correct consumer is hw_weapon.cpp, which negates again and so ends up
	// with +sin. Copy that, not the wheel.
	//
	// Without tracking, point where the player looks -- pmo.pitch is down-
	// positive, hence the negation. That is also what makes this testable at a
	// desk, which the old "return 0" never was.
	private static double, double handAim(PlayerPawn pmo, int hand)
	{
		if (pmo.OverrideAttackPosDir)
		{
			return ((hand == 1) ? pmo.OffhandAngle : pmo.AttackAngle) + 90,
			       (hand == 1) ? pmo.OffhandPitch : pmo.AttackPitch;
		}
		return pmo.angle, -pmo.pitch;
	}

	static Vector3 handDir(PlayerPawn pmo, int hand)
	{
		double y, p;

		if (pmo.OverrideAttackPosDir)
		{
			y = ((hand == 1) ? pmo.OffhandAngle : pmo.AttackAngle) + 90;
			p = (hand == 1) ? pmo.OffhandPitch : pmo.AttackPitch;
		}
		else
		{
			y = pmo.angle;
			p = -pmo.pitch;
		}

		double cp = cos(p);
		return (cp * cos(y), cp * sin(y), sin(p));
	}

	// where your eyes are, for tests measured from them (the wrist card's watch pose): the view height (player.viewz)
	static double eyeZ(PlayerPawn pmo)
	{
		if (!pmo || !pmo.player) return pmo ? pmo.pos.z + pmo.height * 0.9 : 0;
		return pmo.player.viewz;
	}
	// RSQ (owner 11-05, "having two lasers is rough"): A HAND WHOSE GUN DRAWS RSQ LASER SIGHT'S BEAM POINTS ALONG THAT
	// BEAM. Laser Sight publishes the line it drew each hand's beam on (RSQLS_SightService GetDouble "laser.line": the
	// gun's muzzle and barrel from its held model), asked by name through wr_VRState, so nothing links against it.
	// The card pick, what it lands on and the other hand's compare all follow it, and the ring draws no beam of its own
	// for that hand (wr_VRState). An empty hand, a hand with no beam, or no Laser Sight: the ring's own pointer below.
	static bool, Vector3, Vector3 laserLine(PlayerPawn pmo, int hand)
	{
		let st = wr_VRState.Get();
		if (!pmo || !pmo.player || pmo.PlayerNumber() != consoleplayer || !st) return false, (0, 0, 0), (0, 0, 0);
		bool got; Vector3 o, d;
		[got, o, d] = st.laserLine(hand == 1 ? 1 : 0);   // unpacked: a returned call forwards only its first value
		return got, o, d;
	}
	static Vector3 aimPos(PlayerPawn pmo, int hand)
	{
		bool lz; Vector3 lo, ld;
		[lz, lo, ld] = laserLine(pmo, hand);
		if (lz) return lo;
		return handPos(pmo, hand);
	}
	static Vector3 aimDir(PlayerPawn pmo, int hand)
	{
		bool lz; Vector3 lo, ld;
		[lz, lo, ld] = laserLine(pmo, hand);
		if (lz) return ld;
		return handDir(pmo, hand);
	}
	// aimPos and aimDir together, for the callers that want both (performance, 2026-11-27). Each of the two asked
	// laserLine (Laser Sight's service: a GetInt and six GetDoubles, each finding its handler) for itself, so a ray cost it
	// twice; the inspect card's trace asks for one every tic, ring closed, for each hand. The answer is a pure read that
	// nothing between the two calls changes, so asking once gives the same ray.
	static Vector3, Vector3 aimRay(PlayerPawn pmo, int hand)
	{
		bool lz; Vector3 lo, ld;
		[lz, lo, ld] = laserLine(pmo, hand);
		if (lz) return lo, ld;
		return handPos(pmo, hand), handDir(pmo, hand);
	}
	// THE RING POINTS WITH THE HAND, NEVER THE LASER (owner 2026-11-27: "Wheel uses the hand, not the laser"). While the
	// ring is up every hand's beam -- hover, either-hand takeover, the trigger pick, the off hand's alt pick, the web, the
	// sheet, Two Hands Compare -- is this ray: the hand's own position and angles. Laser Sight's line (aimRay) lagged and
	// stood still while the ring froze time, so a hand holding a laser gun could not be pointed at another card (rig
	// 2026-11-27, W_full). aimRay stays for the ring-closed floor-gun inspect (laserTarget).
	static Vector3, Vector3 ringRay(PlayerPawn pmo, int hand)
	{
		return handPos(pmo, hand), handDir(pmo, hand);
	}

	private static double handPitchOf(PlayerPawn pmo, int hand)
	{
		if (!pmo.OverrideAttackPosDir) return 0;

		return (hand == 1) ? pmo.OffhandPitch : pmo.AttackPitch;
	}

	private static double handRollOf(PlayerPawn pmo, int hand)
	{
		if (!pmo.OverrideAttackPosDir) return 0;

		// MainHandRoll, not AttackRoll: P_PlayerThink zeroes AttackRoll every
		// tic before WorldTick runs, so wr_roll never turned the main-hand ring.
		return (hand == 1) ? pmo.OffhandRoll : pmo.AttackRoll;   // RSQ: QZD writes AttackRoll per frame (hw_openxrdevice.cpp)
	}

}
