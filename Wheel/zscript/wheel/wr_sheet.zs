// RSQ Wheel -- wr_Rig, continued (zscript.zs holds the class's head; work order item 11, 2026-12-23: the one
// 11,534-line file split by job, moved and not rewritten).
// THE SHEET: the data card's rows, from the readers (Doom, Gun Bonsai, LegenDoom, the series) and the stat rows.
extend class wr_Rig
{
	//==========================================================================
	// THE DATA SHEET -- A FAKE ONE.
	//
	// Hardcoded rows, built once with the ring and parked to one side of it.
	// The point is to get a panel of the right SIZE, with a border, rows that
	// do not collide and text that can actually be read at arm's length, in
	// front of a headset -- before any of it is pointed at a real weapon.
	//
	// COMPOSED BILLBOARDS, NOT A CANVAS. A canvas paints in 2D pixel
	// coordinates whose Y axis runs the opposite way to everything else here,
	// which is why this file carries fy()/clearFlipped()/dimFlipped() at all.
	// The last panel this project tried was a canvas and drew upside down
	// three separate times. A stack of BB_TEXT billboards has no Y axis to get
	// backwards -- each row is placed in map units like every card is.
	//
	// Every row is its own billboard so it can carry its own colour, which is
	// the whole reason the sheet is worth having over a bigger card.
	//==========================================================================
	// Rebuild the rows when, and only when, the selector lands on a different
	// weapon. Called every tic; returns immediately in the common case.
	private void refreshSheet(PlayerPawn pmo)
	{
		if (mSheetPlate == 0) return;
		if (itemSheetUp(pmo)) return;   // RSQ ITEMS: an item's card has rows of its own (wr_q_items.zs)

		// Nothing hovered shows what the hand is already holding -- the same
		// question the centre cell answers, so the sheet is never blank and
		// never stale. Only when that is ALSO empty does it say so.
		Class<Weapon> want = HoveredClass();
		// RSQ (owner 2026-11-24: "when mainhand is considering a wheel choice, we should see mainhand stats, same for
		// offhand"): the gun the CHOOSING hand would get (resolvePick: BD22 VR's off-hand version for the off hand, the
		// hand's own fist), whose kills, headshots and Gun Bonsai level are its own.
		// The choosing hand is the POINTING hand when either hand picks (as commit takes it), else the hand the ring
		// opened on (2026-11-27: it read the opening hand always).
		int sheetHand = eitherHand() ? mPokeHand : ((mRigHand == 1) ? 1 : 0);
		Weapon shown = null;
		if (want)
		{
			Class<Weapon> rc; int rh;
			[rc, rh] = resolvePick(pmo, want, sheetHand);
			if (rc) shown = Weapon(pmo.FindInventory(rc));
			if (shown == null) shown = Weapon(pmo.FindInventory(want));
		}
		if (shown == null) shown = (sheetHand == 1) ? pmo.player.OffhandWeapon : pmo.player.ReadyWeapon;

		Class<Weapon> nowCls = shown ? shown.GetClass() : null;

		// REBUILT ON A CADENCE, not only when the weapon CHANGES.
		//
		// The per-class gate came from a rationale that is no longer true: it was
		// written when a text change meant destroying and recreating every row
		// billboard, so rebuilding per tic was unthinkable. sheetRow restrings in
		// place with SetBillboardText now, and buildSheetRows' own header says so
		// -- "RESTRUNG, NOT REBUILT ... a hover change costs two calls per row".
		// A stale reason was left guarding a rebuild that had become cheap.
		//
		// The cost of that gate is that every countdown on the sheet is frozen at
		// the value it held when the selector landed: RELOADING, DESPAWN, SPELL
		// CD, OVERHEATED, DODGE, INVULN, and every HEAT/MANA/HP meter. The
		// DESPAWN row's own comment calls it "the row with a deadline on it".
		// Audit findings #25 and #40.
		//
		// Every SHEET_TICK tics rather than every tic: a second's worth of rows is
		// what a countdown printed in whole seconds can actually show, and it
		// keeps the rebuild off the hot path for the other nine tics in ten.
		bool due = (level.maptime - mSheetBuiltTic) >= SHEET_TICK;
		if (mSheetValid && nowCls == mSheetShown && !due) return;
		mSheetBuiltTic = level.maptime;

		mSheetShown = nowCls;
		mSheetValid = true;
		buildSheetRows(shown);
	}

	// THE ROWS, FROM THE WEAPON ITSELF.
	//
	// Engine fields only. Every value here exists on Weapon or Inventory, so
	// this reads a gun from a mod that has never heard of this one -- which is
	// the floor the sheet has to clear before any provider is asked anything.
	//
	// A SHORT SHEET IS THE HONEST ONE. Rows the engine cannot answer are not
	// drawn as "--"; they are absent. Seven rows of dashes claims the data was
	// expected and is missing, when the truth is the engine never had it.
	// THE LITHIUM ROWS, split out of buildSheetRows for register budget --
	// see the call site. Returns whether it claimed the sheet's single
	// gauge, which the caller needs in order to leave the bar alone.
	private bool lithiumRows(Weapon w)
	{
		// LITHIUM -- seven characters, 48 weapons, no rarity ladder. See
		// wr_compat_lithium.zs. Everything here needs a CARRIED weapon:
		// that mod deletes any weapon actor with no owner, so there is
		// nothing on the floor to read.
		bool liName; string liNameRow;
		[liName, liNameRow] = wr_CompatLithium.NameOf(w);
		if (liName)
		{
			bool liWho; int liPc; string liDis;
			[liWho, liPc, liDis] = wr_CompatLithium.CharacterOf(w);
			sheetRow(liWho && liDis.Length()
			           ? String.Format("%s  --  %s", liNameRow, liDis)
			           : liNameRow, SHEET_TEXT);
		}

		// Magazine, as ROUNDS LEFT. Lithium stores shots SPENT and counts
		// up, so this is already inverted for us by the reader.
		bool liMag; int liMagN, liMagMax;
		[liMag, liMagN, liMagMax] = wr_CompatLithium.MagazineOf(w);
		if (liMag)
			sheetRow(String.Format("MAG %d/%d", liMagN, liMagMax),
			         (liMagN == 0) ? color(COLOR_AMMO_DRY) : color(SHEET_TEXT));

		bool liAmmo; string liAmmoWord; int liAmmoN, liAmmoMax;
		[liAmmo, liAmmoWord, liAmmoN, liAmmoMax] = wr_CompatLithium.AmmoOf(w);
		if (liAmmo)
			sheetRow(String.Format("%s %d/%d", liAmmoWord, liAmmoN, liAmmoMax),
			         (liAmmoN == 0) ? color(COLOR_AMMO_DRY) : color(SHEET_MEAS));

		bool liAds; string liAdsWord;
		[liAds, liAdsWord] = wr_CompatLithium.AdsOf(w);
		if (liAds) sheetRow(liAdsWord, SHEET_MEAS);

		// The one row here built for a WHEEL rather than a HUD: this ticks
		// on a gun you are NOT holding, which is exactly what browsing the
		// ring is for.
		bool liAr; int liArSec;
		[liAr, liArSec] = wr_CompatLithium.AutoReloadOf(w);
		if (liAr) sheetRow(String.Format("RELOADING %ds", liArSec), SHEET_DIM);

		bool liStat; string liStatRow;
		[liStat, liStatRow] = wr_CompatLithium.StatusOf(w);
		if (liStat) sheetRow(liStatRow, SHEET_HOT);

		// Mana takes the gauge for the CyberMage. It can never contend with
		// the other three claims on it -- a weapon belongs to one mod, and
		// within Lithium only a CyberMage has mana at all.
		bool liMana; int liManaN, liManaMax;
		[liMana, liManaN, liManaMax] = wr_CompatLithium.ManaOf(w);
		bool liTookBar = false;
		if (liMana && liManaMax > 0 && (liManaN > 0 || wr_CompatLithium.IsManaBattery(w)))
		{
			color mc = (liManaN >= liManaMax) ? color(SHEET_HOT)
			         : (liManaN * 4 < liManaMax) ? color(COLOR_AMMO_DRY) : color(SHEET_MEAS);
			sheetRow(String.Format("MANA %d/%d", liManaN, liManaMax), mc);
			setSheetBar(liManaN * 100 / liManaMax, mc, true);
			liTookBar = true;
		}

		// Cercle is the one spell with a genuine binary ready-state: it
		// fires only at exactly full mana and then spends all of it.
		bool liCer, liCerReady;
		[liCer, liCerReady] = wr_CompatLithium.CercleOf(w);
		if (liCer)
			sheetRow(liCerReady ? "READY" : "NEEDS FULL MANA",
			         liCerReady ? color(SHEET_HOT) : color(SHEET_LOCK));

		bool liCost, liCostReload; int liCostN;
		[liCost, liCostN, liCostReload] = wr_CompatLithium.SpellCostOf(w);
		if (liCost && liCostN > 0)
			sheetRow(String.Format("COST %d%s", liCostN, liCostReload ? " / RELOAD" : ""), SHEET_DIM);
		else if (liCost)
			sheetRow("COST FREE", SHEET_DIM);

		if (wr_CompatLithium.IsManaBattery(w))
			sheetRow("BATTERY  +4 MANA / 0.2s", SHEET_DIM);

		bool liHeat, liHeatLock; int liHeatN, liHeatMax;
		[liHeat, liHeatN, liHeatMax, liHeatLock] = wr_CompatLithium.SmgHeatOf(w);
		if (liHeat && (liHeatN > 0 || liHeatLock))
		{
			color hc = liHeatLock ? color(COLOR_AMMO_DRY)
			         : (liHeatN * 2 >= liHeatMax) ? color(SHEET_HOT) : color(SHEET_MEAS);
			sheetRow(String.Format("HEAT %d/%d%s", liHeatN, liHeatMax,
			         liHeatLock ? "  LOCKED" : ""), hc);
			if (!liTookBar) { setSheetBar(liHeatN * 100 / liHeatMax, hc, true); liTookBar = true; }
		}

		// SPREAD, not accuracy -- this is a multiplier where LOWER IS
		// BETTER, so it never goes near the universal accuracy resolver.
		bool liSpr; double liSprN, liSprWorst;
		[liSpr, liSprN, liSprWorst] = wr_CompatLithium.SmgSpreadOf(w);
		if (liSpr && liSprN > 0.1)
			sheetRow(String.Format("SPREAD %.2fx", liSprN),
			         (liSprN >= 0.6) ? color(COLOR_AMMO_DRY) : color(SHEET_MEAS));

		bool liIon, liIonVent; double liIonC;
		[liIon, liIonC, liIonVent] = wr_CompatLithium.IonChargeOf(w);
		if (liIon)
			sheetRow(String.Format("CHARGE %.2f  %d DMG%s", liIonC, int(liIonC * 300.0),
			         liIonVent ? "  WILL VENT" : ""),
			         liIonVent ? color(COLOR_AMMO_DRY) : color(SHEET_HOT));

		bool liSpin; double liSpinU; int liSpinRate;
		[liSpin, liSpinU, liSpinRate] = wr_CompatLithium.WindUpOf(w);
		if (liSpin)
			sheetRow(String.Format("SPIN %d%%  %d TIC/SHOT", int(liSpinU * 100.0), liSpinRate), SHEET_HOT);

		bool liKh, liKhOn;
		[liKh, liKhOn] = wr_CompatLithium.KhandaOf(w);
		if (liKh && liKhOn) sheetRow("SKILL POWER  50x DAMAGE", SHEET_HOT);

		// The Kampilan's stacks. Excluded from the magazine row on purpose:
		// same field, opposite polarity -- here higher is BETTER.
		bool liCmb; int liCmbN, liCmbMax, liCmbCd;
		[liCmb, liCmbN, liCmbMax, liCmbCd] = wr_CompatLithium.ComboOf(w);
		if (liCmb && liCmbN > 0)
			sheetRow(String.Format("COMBO %d/%d  +%d%% DMG", liCmbN, liCmbMax, liCmbN * 10), SHEET_HOT);

		bool liRems; int liRemsN, liRemsMax;
		[liRems, liRemsN, liRemsMax] = wr_CompatLithium.RemsOf(w);
		if (liRems)
			sheetRow(String.Format("VENTING %d/%d", liRemsN, liRemsMax), SHEET_LOCK);

		// "LAST CHARGE" rather than a live meter, because the field is not
		// cleared after firing and a live label would be a lie.
		bool liShr; int liShrN, liShrPellets;
		[liShr, liShrN, liShrPellets] = wr_CompatLithium.ShrapnelOf(w);
		if (liShr)
			sheetRow(String.Format("LAST CHARGE %d  %d PELLETS", liShrN, liShrPellets), SHEET_DIM);

		bool liFall; int liFallNow, liFallBase;
		[liFall, liFallNow, liFallBase] = wr_CompatLithium.FalloffOf(w);
		if (liFall && liFallNow < liFallBase)
			sheetRow(String.Format("DAMAGE %d  (BASE %d)", liFallNow, liFallBase),
			         (liFallNow * 2 < liFallBase) ? color(COLOR_AMMO_DRY) : color(SHEET_MEAS));

		bool liFist; int liFistN;
		[liFist, liFistN] = wr_CompatLithium.ChargeFistOf(w);
		if (liFist) sheetRow(String.Format("CHARGE %d", liFistN), SHEET_HOT);

		bool liRa; string liRaRow;
		[liRa, liRaRow] = wr_CompatLithium.ReactiveArmorOf(w);
		if (liRa) sheetRow("REACTIVE " .. liRaRow, SHEET_MEAS);

		bool liGren; int liGrenN; string liGrenMode;
		[liGren, liGrenN, liGrenMode] = wr_CompatLithium.GrenadeOf(w);
		if (liGren) sheetRow(String.Format("LOADED %d/8  %s", liGrenN, liGrenMode), SHEET_TEXT);

		bool liTube, liTubeReady;
		[liTube, liTubeReady] = wr_CompatLithium.GrenadeTubeOf(w);
		if (liTube)
			sheetRow(liTubeReady ? "GRENADE READY" : "GRENADE SPENT",
			         liTubeReady ? color(SHEET_HOT) : color(SHEET_LOCK));

		bool liMs; int liMsN, liMsMax;
		[liMs, liMsN, liMsMax] = wr_CompatLithium.MissileSpinOf(w);
		if (liMs) sheetRow(String.Format("SPIN %d/%d", liMsN, liMsMax), SHEET_MEAS);

		// 0 MEANS READY here -- this counter runs the other way from every
		// other one on the card.
		bool liDodge; int liDodgeN, liDodgeMax;
		[liDodge, liDodgeN, liDodgeMax] = wr_CompatLithium.DodgeOf(w);
		if (liDodge)
			sheetRow(liDodgeN <= 0 ? "DODGE READY"
			                       : String.Format("DODGE %.1fs", liDodgeN / 35.0),
			         liDodgeN <= 0 ? color(SHEET_HOT) : color(SHEET_LOCK));

		bool liIf; int liIfN;
		[liIf, liIfN] = wr_CompatLithium.IFramesOf(w);
		if (liIf) sheetRow(String.Format("INVULN %.1fs", liIfN / 35.0), SHEET_HOT);

		bool liSpt, liSptOn;
		[liSpt, liSptOn] = wr_CompatLithium.SprintOf(w);
		if (liSpt && liSptOn) sheetRow("SPRINTING", SHEET_DIM);

		bool liArm; string liArmName; int liArmSave;
		[liArm, liArmName, liArmSave] = wr_CompatLithium.ArmorOf(w);
		if (liArm) sheetRow(String.Format("%s  SAVE %d", liArmName, liArmSave), SHEET_MEAS);

		bool liDf; int liDfPct;
		[liDf, liDfPct] = wr_CompatLithium.DamageFacOf(w);
		if (liDf) sheetRow(String.Format("DAMAGE TAKEN -%d%%", liDfPct), SHEET_MEAS);

		bool liShd; int liShdN;
		[liShd, liShdN] = wr_CompatLithium.ShieldOf(w);
		if (liShd) sheetRow(String.Format("SHIELD %d", liShdN), SHEET_MEAS);

		// Speed is a raw percent whose BASELINE DIFFERS PER CHARACTER (the
		// Dark Lord's is 45), so it is never coloured as a debuff for being
		// under 100 and never compared across characters.
		bool liSpd; int liSpdPct;
		[liSpd, liSpdPct] = wr_CompatLithium.SpeedOf(w);
		if (liSpd) sheetRow(String.Format("SPEED %d%%", liSpdPct), SHEET_DIM);

		// The ACS-sourced rows. Off by default, exact-version gated, and
		// self-latching on a canary failure -- see the fence comment in
		// wr_compat_lithium.zs.
		bool liAttr; string liAttrRow;
		[liAttr, liAttrRow] = wr_CompatLithium.AttributesOf(w);
		if (liAttr) sheetRow(liAttrRow, SHEET_TEXT);

		bool liUpg; int liUpgN, liUpgMax;
		[liUpg, liUpgN, liUpgMax] = wr_CompatLithium.UpgradesOf(w);
		if (liUpg) sheetRow(String.Format("UPGRADES %d/%d", liUpgN, liUpgMax), SHEET_TEXT);

		bool liRm; string liRmWord;
		[liRm, liRmWord] = wr_CompatLithium.RifleModeOf(w);
		if (liRm) sheetRow("FIRE MODE " .. liRmWord, SHEET_TEXT);

		bool liSig, liSigHas;
		[liSig, liSigHas] = wr_CompatLithium.SigilOf(w);
		if (liSig && liSigHas) sheetRow("SIGIL", SHEET_HOT);

		return liTookBar;
	}

	// (sharedAmmoRow, the "SAME AMMO AS" row, went 2026-12-07: nothing called it since the row went, owner 11-24)

	// RSQ: THE SERIES, ASKED BY NAME -- each row only when that mod is loaded and has an answer.
	//   RSQ TacticalRig     where this gun is holstered (RSQTR_RigService "rig.holster")
	//   RSQ Gun Bonsai VR   its Gun Bonsai level, progress and upgrades (WR_Bonsai, wr_q_bonsai.zs)
	private void seriesRows(Weapon w)
	{
		let pmo = players[consoleplayer].mo;
		Service svc;
		let it = RSQWR_Lookup.Find("RSQTR_RigService");
		while (svc = it.Next())
		{
			int r = svc.GetInt("rig.holster", w.GetClassName(), 0, 0, pmo);
			if (r >= 0) { sheetRow("HOLSTER  " .. svc.GetString("rig.regionname", "", r), 0xC8A060); break; }
		}
		if (cv("wr_sheet_bonsai", 1.0) > 0.0) bonsaiRows(pmo, w);
	}

	// RSQ: GUN BONSAI (wr_q_bonsai.zs). "GUN BONSAI LV n  p%", then one row per upgrade, its name as
	// Gun Bonsai shows it and its level as a numeral; one switched off in Gun Bonsai's status menu is
	// dimmed. At most BONSAI_ROWS upgrade rows, so the ammo rows below always keep their place on the
	// nine-row sheet: past that the last row says how many more there are.
	const BONSAI_ROWS = 4;
	private void bonsaiRows(PlayerPawn pmo, Weapon w)
	{
		int lv = WR_Bonsai.Level(pmo, w);
		if (lv < 0) return;
		sheetRow(String.Format("GUN BONSAI LV %d  %d%%", lv, clamp(WR_Bonsai.Progress(pmo, w) / 10, 0, 100)), 0x70D060);
		Array<String> names, classes; Array<int> levels, maxes; Array<bool> on;
		int n = WR_Bonsai.UpgradesFull(pmo, w, names, levels, maxes, classes, on);
		for (int i = 0; i < n; ++i)
		{
			if (i == BONSAI_ROWS - 1 && n > BONSAI_ROWS)
			{
				sheetRow(String.Format("  +%d MORE", n - i), SHEET_DIM);
				break;
			}
			string nm = names[i].MakeUpper();
			if (nm.CodePointCount() > 20) nm = nm.Left(19) .. ".";
			sheetRow("  " .. nm .. "  " .. WR_Bonsai.Numeral(levels[i]), on[i] ? color(0xA8E890) : color(SHEET_DIM));
		}
	}

	private void buildSheetRows(Weapon w)
	{
		// RESTRUNG, NOT REBUILT. SetBillboardText retexts a live BB_TEXT and
		// UpdateBillboard recolours it, so a hover change costs two calls per
		// row instead of destroying and recreating every billboard on the
		// panel. mSheetUsed is how many of the pool are carrying a row this
		// pass; the rest are blanked rather than removed, so the pool is
		// allocated once for the life of the ring and the row slots never move
		// under the reader.
		mSheetUsed = 0;

		string title = w ? shownTag(w) : "EMPTY";
		// a grenade kind's card hovered: its own name, not the grenade's Tag (owner 2026-11-25: "every one i hover over just
		// says FRAG")
		int hk = HoveredKind();
		if (w && hk >= 0) title = KindName(hk);
		color  tint  = w ? tierColorOf(w) : color(SHEET_DIM);
		// RSQ GL: the header is a band in the gun's colour with the
		// name light on it
		color  titleCol = tint;
		if (w && mGL) tint = cardColorFor(w, glSlotOf(w));
		titleCol = (mGL && w) ? color(0xFFF8EC) : tint;

		if (mSheetTitle != 0)
		{
			wr_BB.SetBillboardText(mSheetTitle, title);
			wr_BB.UpdateBillboard(mSheetTitle, 0, titleCol);
		}
		if (mGLSheetShadow != 0) wr_BB.SetBillboardText(mGLSheetShadow, title);
		// RSQ GL: the band a shade under the gun's colour, so the graded plate's light top lands on it
		if (mSheetAccent != 0) wr_BB.UpdateBillboard(mSheetAccent, 0, (mGL && w) ? wr_GunLook.Scale(tint, 0.62) : tint);

		if (w == null)
		{
			sheetRow("(empty hand)", SHEET_DIM);
			setSheetBar(0, SHEET_MEAS, false);   // no weapon, no condition/heat gauge
			blankRestOfSheet();
			return;
		}

		// RS DATA, READ STRAIGHT OFF THE WEAPON.
		//
		// Not through RS_Main's own RS_WeaponInfoService, and that is a
		// deliberate refusal rather than an oversight. The builder that
		// service serves (RS_Screens.zs:638-650) prints a cursed stat's real
		// value with only a colour change or a "  [LOCKED]" suffix beside it
		// -- the exact pattern its own sibling records as deleted at
		// :276-281, "which gives the whole thing away". A consumer reading
		// through it inherits the leak and cannot detect it, because the
		// number arrives already formatted.
		//
		// Reflection reads the LockedX flags themselves, so the mask is
		// decided here from the fact rather than inferred from a colour. It
		// is also exact where the service is fragile: the DPS row it serves
		// carries no lock tell at all (:641), so no consumer could mask it
		// even if it tried.
		int tier;
		bool isRS = wr_Field.GetFieldInt(w, "Tier", tier);

		// LegenDoom has no field this fork's reflection natives can read --
		// see wr_compat_legendoom.zs -- so this is checked independently of
		// isRS rather than folded into the same GetFieldInt call.
		bool isLD; int ldRarity;
		[isLD, ldRarity] = wr_CompatLegenDoom.RarityOf(w);

		bool isDRLA; int drlaTier;
		[isDRLA, drlaTier] = wr_CompatDRLA.TierOf(w);

		// Doomablo's generatedRarity IS a plain field, same shape as isRS
		// above -- but a different field name on a different mod's class,
		// so it still needs its own GetFieldInt call rather than reusing
		// "Tier".
		bool isDBL; int dblRarity;
		[isDBL, dblRarity] = wr_CompatDoomablo.RarityOf(w);

		// DOOM Infinite's flavour quirk, the fifth and last mod that gets to
		// name the title row. Not a numeric ladder like the four above -- see
		// wr_compat_doominfinite.zs on why the quirk NAME is the only
		// reachable quality axis -- but it is a real earned property of the
		// weapon and reads exactly like a rarity to a player.
		bool isDI; color diCol; string diWord;
		[isDI, diCol, diWord] = wr_CompatDoomInfinite.FlavorOf(w);

		// HANDLING RIDES THE TOP ROW rather than taking one of its own. Nine
		// row slots is the hard ceiling before content draws off the plate,
		// and a two-handed magazine weapon needs every one of them -- so the
		// one- or two-word handling note goes where there is already space.
		string hands = handlingOf(w);

		if (isRS)
			sheetRow(hands.Length() ? (tierWord(tier) .. "  " .. hands) : tierWord(tier),
			         tierColorOf(w));
		else if (isLD)
		{
			// RSQ: the rarity word on its own row, LegenDoom's legendary name on the row under it ("EPIC" /
			// "MURDEROUS SHOTGUN", wr_compat_legendoom.zs TitleOf; owner 11-05); the handling note keeps its place
			// only when there is no title
			string ldWord = wr_CompatLegenDoom.RarityWord(ldRarity);
			string ldTitle = wr_CompatLegenDoom.TitleOf(w);
			if (ldTitle.Length())
			{
				string nm = ldTitle.MakeUpper();
				if (nm.CodePointCount() > LD_TOP_WIDTH) nm = nm.Left(LD_TOP_WIDTH - 1) .. ".";
				sheetRow(ldWord, tierColorOf(w));
				sheetRow(nm, tierColorOf(w));
			}
			else
				sheetRow(hands.Length() ? (ldWord .. "  " .. hands) : ldWord, tierColorOf(w));
		}
		else if (isDRLA)
			sheetRow(hands.Length() ? (wr_CompatDRLA.TierWord(drlaTier) .. "  " .. hands)
			                        : wr_CompatDRLA.TierWord(drlaTier),
			         tierColorOf(w));
		else if (isDBL)
			sheetRow(hands.Length() ? (wr_CompatDoomablo.RarityWord(dblRarity) .. "  " .. hands)
			                        : wr_CompatDoomablo.RarityWord(dblRarity),
			         tierColorOf(w));
		else if (isDI)
			sheetRow(hands.Length() ? (diWord .. "  " .. hands) : diWord, tierColorOf(w));
		else if (slotOf(w) >= 1 && slotOf(w) <= 9)
			sheetRow(hands.Length() ? String.Format("SLOT %d  %s", slotOf(w), hands)
			                        : String.Format("SLOT %d", slotOf(w)), SHEET_DIM);

		// AMMO. The label is the ammo TYPE, because "this eats the same cells
		// as what I am holding" is a real reason to pick one gun over another
		// and it costs no extra row.
		//
		// NO DENOMINATOR. The obvious one, Ammo2.MaxAmount, is the ammo
		// CLASS's default rather than this weapon's capacity -- ammo classes
		// are routinely given headroom over it, so a full magazine would print
		// as a fraction of something it never reaches. A count with no
		// denominator is true; a fraction against the wrong ceiling is not.
		gadgetRows(w);   // RSQ ITEMS: a gadget's count and what it does
		seriesRows(w);   // RSQ: what the other Radiant Silvergun mods know about this gun

		if (w.Ammo1 == null && w.Ammo2 == null)
		{
			if (!isGadget(w.GetClass())) sheetRow("AMMO          --", SHEET_DIM);
		}
		else
		{
			string atag = ammoLabel(w);
			int loaded  = ammoLoaded(w);
			// Ammo1 null, Ammo2 live (a free primary whose alt-fire spends its
			// own pool): ammoLoaded's -1 sentinel was being printed as a count.
			if (loaded < 0 && w.Ammo2 != null) loaded = w.Ammo2.Amount;
			if (loaded < 0) loaded = 0;

			// the magazine's size beside it, where a mod says it (it was a MAG row of its own, the same count twice)
			int mSrc, mLoaded, cap;
			[mSrc, mLoaded, cap] = wr_Stats.Magazine(w);
			string ammoTxt = String.Format("%s %d", atag, loaded);
			if (mSrc != wr_Stats.SRC_UNKNOWN && mSrc != wr_Stats.SRC_MASKED && cap > 0) ammoTxt = String.Format("%s %d/%d", atag, loaded, cap);
			sheetRow(ammoTxt,
			         loaded == 0 ? color(COLOR_AMMO_DRY) : ((mGL && wr_GunLook.AmmoColour(w) >= 0) ? wr_GunLook.Rgb(wr_GunLook.AmmoColour(w)) : color(SHEET_HOT)));   // RSQ GL

			// The reserve behind a magazine. Only where there IS a magazine --
			// otherwise the loaded count already IS the reserve and printing
			// it twice reads as twice the ammo.
			if (hasMagazine(w) && w.Ammo1 != null)
				sheetRow(String.Format("RESERVE %d", w.Ammo1.Amount), SHEET_COOL);
			// RSQ (owner 2026-11-24: "why is 'same ammo as super shotgun' relevant?"): it isn't; the row is gone
		}

		// SHOTS, not rounds -- the one derived number worth the arithmetic.
		// Nobody decides on "186 cells"; they decide on "that is four shots".
		int use = w.default.AmmoUse1;
		int loadedForShots = ammoLoaded(w);   // -1 for a floor weapon (no Ammo1)
		if (use > 1 && loadedForShots >= 0)
		{
			int shots = loadedForShots / use;
			sheetRow(String.Format("SHOTS LEFT %d (%d EACH)", shots, use), SHEET_MEAS);
		}

		// LegenDoom's rolled effects -- independent of ldRarity above, same
		// reasoning as DRLA's mods below: read straight off the held
		// weapon's own owned items, not gated on rarity having been found.
		// RSQ: the power itself, in LegenDoom's own words ($LD_FX_DESCR_<Name>, its first paragraph, wrapped), on
		// up to LD_DESCR_ROWS rows; the bare effect name only when LegenDoom has no description for it. Still
		// switched off by "LegenDoom Effects" (wr_ld_effects), through EffectsOf.
		string ldEffects = wr_CompatLegenDoom.EffectsOf(w);
		if (ldEffects.Length() > 0)
		{
			Array<string> ldNames, ldLines;
			wr_CompatLegenDoom.EffectNames(w, ldNames);
			int nd = ldNames.Size() ? wr_CompatLegenDoom.DescrLines(ldNames[0], LD_DESCR_WIDTH, LD_DESCR_ROWS, ldLines) : 0;
			if (nd == 0) sheetRow("EFFECT " .. ldEffects, SHEET_TEXT);
			for (int i = 0; i < nd; ++i) sheetRow(ldLines[i].MakeUpper(), SHEET_TEXT);
		}

		// DRLA's Mod Station upgrades -- independent of drlaTier above, see
		// wr_compat_drla.zs, since a mod's own name is built from the held
		// weapon's class rather than its tier.
		int drlaModMask, drlaModMask2;
		[drlaModMask, drlaModMask2] = wr_CompatDRLA.ModsOf(w);
		if (drlaModMask != 0)
			sheetRow("MOD " .. wr_CompatDRLA.ModsWord(drlaModMask, drlaModMask2), SHEET_TEXT);

		// Pandemonia Insurrection's augments, durability, Superior text,
		// color tag, combo bar and the Sacrosanct Aeonstave's own leveling
		// -- see wr_compat_pandemonia_insurrection.zs. No tier concept in
		// this mod, so none of this touched the title row above; every one
		// of these is purely supplementary, each independently gated the
		// same way DRLA's mod row is.
		bool hasAugs; int curAugs, maxAugs;
		[hasAugs, curAugs, maxAugs] = wr_CompatPandemoniaInsurrection.CountOf(w);
		if (hasAugs && curAugs > 0)
		{
			string breakdown = wr_CompatPandemoniaInsurrection.BreakdownOf(w);
			sheetRow(breakdown.Length() ? String.Format("AUG %d/%d  %s", curAugs, maxAugs, breakdown)
			                            : String.Format("AUG %d/%d", curAugs, maxAugs), SHEET_TEXT);
		}

		bool hasColTag; string colTag;
		[hasColTag, colTag] = wr_CompatPandemoniaInsurrection.ColorTagOf(w);
		if (hasColTag)
			sheetRow("TAG " .. colTag, SHEET_TEXT);

		bool hasDuraI; int duraI, duraMaxI; bool duraBrokenI;
		[hasDuraI, duraI, duraMaxI, duraBrokenI] = wr_CompatPandemoniaInsurrection.DurabilityOf(w);
		if (hasDuraI)
			sheetRow(String.Format("DURA %d/%d", duraI, duraMaxI),
			         duraBrokenI ? color(SHEET_LOCK)
			                     : (duraMaxI > 0 && duraI * 4 < duraMaxI) ? color(COLOR_AMMO_DRY) : color(SHEET_MEAS));

		bool hasSup; string supText;
		[hasSup, supText] = wr_CompatPandemoniaInsurrection.SuperiorOf(w);
		if (hasSup)
			sheetRow("SUPERIOR " .. (supText.Length() > 26 ? (supText.Left(23) .. "...") : supText), SHEET_HOT);

		bool hasCombo; int comboCur, comboMax;
		[hasCombo, comboCur, comboMax] = wr_CompatPandemoniaInsurrection.ComboOf(w);
		if (hasCombo)
			sheetRow(String.Format("COMBO %d/%d", comboCur, comboMax),
			         comboCur >= comboMax ? color(SHEET_HOT) : color(SHEET_MEAS));

		bool hasAeon; int aeonLvl, aeonChg;
		[hasAeon, aeonLvl, aeonChg] = wr_CompatPandemoniaInsurrection.AeonstaveOf(w);
		if (hasAeon)
			sheetRow(String.Format("AEON LVL %d  %d/%d", aeonLvl, aeonChg, wr_CompatPandemoniaInsurrection.AEON_CHARGE_MAX),
			         SHEET_TEXT);

		// Base Pandemonia's own durability/magazine/sidegrade system --
		// see wr_compat_pandemonia.zs. A completely separate field set
		// from Insurrection's above (different class hierarchy), so at
		// most one of the two DURA rows can ever fire for a given weapon
		// -- they share the same label on purpose, since the player is
		// never looking at both mods' weapons in the same hand at once.
		// ONLY IF INSURRECTION DID NOT ALREADY PRINT ONE.
		//
		// The comment above is wrong and was wrong by construction: the two
		// DurabilityOf functions are byte-identical -- same cvar gate, same four
		// reflected field names, no class check anywhere. Reflection is BY NAME,
		// so whichever weapon satisfies one satisfies the other, and every
		// durable Pandemonia weapon printed DURA twice, adjacent and identical.
		// Both copies also burned a slot from a fixed pool that silently drops
		// overflow. Audit finding #36.
		bool hasDuraP; int duraP, duraMaxP; bool duraBrokenP;
		[hasDuraP, duraP, duraMaxP, duraBrokenP] = wr_CompatPandemonia.DurabilityOf(w);
		if (hasDuraP && !hasDuraI)
			sheetRow(String.Format("DURA %d/%d", duraP, duraMaxP),
			         duraBrokenP ? color(SHEET_LOCK)
			                     : (duraMaxP > 0 && duraP * 4 < duraMaxP) ? color(COLOR_AMMO_DRY) : color(SHEET_MEAS));

		bool hasMagP; int magCurP, magMaxP;
		[hasMagP, magCurP, magMaxP] = wr_CompatPandemonia.MagazineOf(w);
		if (hasMagP)
			sheetRow(String.Format("MAG %d/%d", magCurP, magMaxP), SHEET_MEAS);

		bool hasSideP, s1P, s2P; string sideLabelP;
		[hasSideP, s1P, s2P, sideLabelP] = wr_CompatPandemonia.SidegradesOf(w);
		if (hasSideP)
			sheetRow(sideLabelP.Length() ? String.Format("SIDEGRADE %d/2  %s", (s1P ? 1 : 0) + (s2P ? 1 : 0), sideLabelP)
			                             : String.Format("SIDEGRADE %d/2", (s1P ? 1 : 0) + (s2P ? 1 : 0)), SHEET_TEXT);

		// Pandemonia-family player level, and Anarchy's Anarchic Sigil --
		// both PLAYER-side, independent of which family weapon (base,
		// Anarchy, or Insurrection) is actually in hand, so both are
		// called unconditionally the same way Doomablo's LevelOf() is.
		bool hasGameLvl; int gameLvl;
		[hasGameLvl, gameLvl] = wr_CompatPandemonia.GameLevelOf(w);
		if (hasGameLvl)
			sheetRow(String.Format("GAME LEVEL %d", gameLvl), SHEET_TEXT);

		bool hasSigil; int sigilLvl, sigilPts, sigilPtsMax; bool sigilCd;
		[hasSigil, sigilLvl, sigilPts, sigilPtsMax, sigilCd] = wr_CompatPandemoniaAnarchy.SigilOf(w);
		if (hasSigil)
			sheetRow(sigilPtsMax > 0 ? String.Format("SIGIL LVL %d  %d/%d", sigilLvl, sigilPts, sigilPtsMax)
			                        : String.Format("SIGIL LVL %d  MAX", sigilLvl),
			         sigilCd ? color(SHEET_LOCK) : color(SHEET_HOT));

		// Guncaster's player-side resource pools -- see wr_compat_guncaster.zs.
		// No per-weapon tier in this mod at all, so this reads the weapon's
		// OWNER, not the weapon, for every field.
		bool hasCd; double spellCd;
		[hasCd, spellCd] = wr_CompatGuncaster.SpellCooldownOf(w);
		if (hasCd)
			sheetRow(String.Format("SPELL CD %.1fs", spellCd), SHEET_LOCK);

		string gcRes = wr_CompatGuncaster.ResourcesOf(w);
		if (gcRes.Length() > 0)
			sheetRow(gcRes, SHEET_TEXT);

		// MetaDoom's plasma rifle heat and Unmaker demon keys -- see
		// wr_compat_metadoom.zs. Neither is a tier either.
		bool hasHeat; int heat, heatShots;
		[hasHeat, heat, heatShots] = wr_CompatMetaDoom.HeatOf(w);
		if (hasHeat)
			sheetRow(heat >= 5 ? "HEAT 5/5  OVERCHARGE READY"
			                   : String.Format("HEAT %d/5  (%d/10)", heat, heatShots % 10),
			         heat >= 5 ? color(SHEET_HOT) : color(SHEET_MEAS));

		bool hasKeys; int keys;
		[hasKeys, keys] = wr_CompatMetaDoom.KeysOf(w);
		if (hasKeys)
			sheetRow(String.Format("KEYS %d/3", keys), keys > 0 ? color(SHEET_HOT) : color(SHEET_DIM));

		// Doomablo's PLAYER advancement -- see wr_compat_doomablo.zs. A
		// second axis independent of the weapon's own rarity above, so
		// checked and shown regardless of whether this weapon rolled a
		// rarity at all.
		bool hasLvl; int dblLvl; double dblXp, dblXpNext; int dblPoints;
		[hasLvl, dblLvl, dblXp, dblXpNext, dblPoints] = wr_CompatDoomablo.LevelOf(w);
		if (hasLvl)
			sheetRow(String.Format("LVL %d  %.0f/%.0f XP%s", dblLvl, dblXp, dblXpNext,
			                       dblPoints > 0 ? String.Format("  +%d PTS", dblPoints) : ""),
			         dblPoints > 0 ? color(SHEET_HOT) : color(SHEET_MEAS));

		bool hasInferno; int inferno;
		[hasInferno, inferno] = wr_CompatDoomablo.InfernoLevelOf(w);
		if (hasInferno)
			sheetRow(String.Format("INFERNO %d", inferno), SHEET_TEXT);

		// Doomablo's five rolled player stats -- array-element reflection,
		// same as BorderDoom below. Vitality/CritChance/CritDmg/Strength
		// are already effective values (base + item bonuses); RareFind
		// isn't a combat stat but belongs with the others, same array.
		bool hasStats; int dblVit, dblCrc, dblCrd, dblStr, dblRf;
		[hasStats, dblVit, dblCrc, dblCrd, dblStr, dblRf] = wr_CompatDoomablo.StatsOf(w);
		if (hasStats)
		{
			sheetRow(String.Format("VIT %d  STR %d  FIND %d", dblVit, dblStr, dblRf), SHEET_TEXT);
			sheetRow(String.Format("CRIT %d%%  CRITDMG %d%%", dblCrc, dblCrd), SHEET_TEXT);
		}

		// BorderDoom's cached per-weapon stats -- see wr_compat_borderdoom.zs.
		// Read off the ARRAY the mutating GetCurrentDamage family writes
		// into, never the ACS calls themselves. No tier row -- BorderDoom
		// has no rarity system, confirmed, and "LVL" here is a rolled
		// weapon-instance stat, not a colour-worthy rarity tier.
		bool hasBD; int bdDmg, bdAcc, bdRof, bdRcl, bdClip, bdLvl;
		[hasBD, bdDmg, bdAcc, bdRof, bdRcl, bdClip, bdLvl] = wr_CompatBorderDoom.StatsOf(w);
		// Only the LEVEL row survives here. BorderDoom's damage, accuracy,
		// rate of fire and clip size are now resolved by wr_stats.zs along
		// with every other mod's, so printing them again would duplicate
		// rows statRows() already draws. Recoil is dropped outright: it
		// models a crosshair kick, which describes the game aiming for you,
		// and in VR your hand is the aim.
		if (hasBD)
			sheetRow(String.Format("BD LEVEL %d", bdLvl), SHEET_TEXT);

		bool diHeat = doomInfiniteRows(w);   // DOOM INFINITE (split out for the register budget; see doomInfiniteRows)

		// Combined Arms -- see wr_compat_combinedarms.zs. Four classes with
		// four different resource systems, so which of these rows answer at
		// all depends on who the player is, not on which weapon is under the
		// selector. No tier concept, so none of it touches the title row.
		//
		// BLASTMASTER HEAT TAKES THE GAUGE when it applies. The sheet has one
		// bar and it belongs to RS Weapon's Condition -- but a BlastMaster is
		// by definition not holding an RS Weapon gun, so the two can never
		// contend for it, and heat is the one reading in this mod that is
		// genuinely a fill rather than a number.
		bool caHeat; int caH, caHMax, caOver;
		[caHeat, caH, caHMax, caOver] = wr_CompatCombinedArms.HeatOf(w);
		if (caHeat)
		{
			if (caOver > 0)
			{
				// Heat itself has been zeroed by the mod at this point, so
				// showing it would read as a cool, healthy gun during the
				// exact twenty seconds the player cannot fire.
				sheetRow(String.Format("OVERHEATED  %ds", caOver / 70 + 1), SHEET_LOCK);
				setSheetBar(100, color(SHEET_LOCK), true);
			}
			else
			{
				string hw = wr_CompatCombinedArms.HeatWord(caH);
				color hc = (caH >= wr_CompatCombinedArms.HEAT_WARN)  ? color(COLOR_AMMO_DRY)
				         : (caH >= wr_CompatCombinedArms.HEAT_TIER3) ? color(SHEET_HOT)
				                                                     : color(SHEET_MEAS);
				sheetRow(hw.Length() ? String.Format("HEAT %d/%d  %s", caH, caHMax, hw)
				                     : String.Format("HEAT %d/%d", caH, caHMax), hc);
				setSheetBar(caHMax > 0 ? (caH * 100 / caHMax) : 0, hc, true);
			}
		}

		bool caRes; string caResRow;
		[caRes, caResRow] = wr_CompatCombinedArms.ResourceRow(w);
		if (caRes) sheetRow(caResRow, SHEET_TEXT);

		bool caCd; string caCdRow;
		[caCd, caCdRow] = wr_CompatCombinedArms.CooldownRow(w);
		if (caCd) sheetRow(caCdRow, SHEET_LOCK);

		bool caUp; string caUpRow;
		[caUp, caUpRow] = wr_CompatCombinedArms.UpgradeRow(w);
		if (caUp) sheetRow(caUpRow, SHEET_TEXT);

		// The one row here the game itself has no other way of telling the
		// player -- see the compat file's own header. Coloured as a warning
		// because that is what it is.
		bool caExp; string caExpRow;
		[caExp, caExpRow] = wr_CompatCombinedArms.ExpiryRow(w);
		if (caExp) sheetRow(caExpRow, COLOR_AMMO_DRY);

		// Live state Combined Arms tracks and never draws anywhere.
		bool caHid; string caHidRow;
		[caHid, caHidRow] = wr_CompatCombinedArms.HiddenRow(w);
		if (caHid) sheetRow(caHidRow, SHEET_HOT);

		bool fdHeat = finalDoomerRows(w);    // FINAL DOOMER (split out for the register budget; see finalDoomerRows)

		// LITHIUM. Extracted into its own method rather than inlined here:
		// buildSheetRows was already at 229 of 200 registers before Lithium
		// added another forty locals, and ZScript's register budget is per
		// FUNCTION, so the fix is a smaller function rather than fewer rows.
		bool liTookBar = lithiumRows(w);

		// MODELSWAPPER. Only for a weapon actually IN A HAND right now --
		// the bridge only ever tracks the two currently-held weapons, so a
		// browsed-but-not-equipped card has nothing real to show here.
		let sheetPmo = players[consoleplayer].mo;
		let sheetPi = sheetPmo ? sheetPmo.player : null;
		if (sheetPi != null && w != null)
		{
			int msHand = -1;
			if (sheetPi.ReadyWeapon == w)        msHand = 0;
			else if (sheetPi.OffhandWeapon == w) msHand = 1;

			if (msHand >= 0)
			{
				bool msOn; string msArche, msDonor; int msPick, msCount;
				[msOn, msArche, msPick, msCount, msDonor] = wr_CompatModelSwapper.StateOf(msHand);
				if (msOn && msCount > 0)
					sheetRow(String.Format("MODEL %d/%d  %s", msPick + 1, msCount, msDonor), SHEET_MEAS);
				else if (msOn)
					sheetRow("MODEL  " .. msDonor, SHEET_MEAS);   // RSQ: ModelSwapper's service names the model, not a shelf
			}
		}

		// This wheel's own kill/shot/accuracy/headshot tracker -- see
		// wr_stattracker.zs. Everything above this point is a READ of data
		// some other mod already computed; nothing anywhere computes THIS,
		// so it is tracked from scratch off WorldThingDamaged/WorldThingDied/
		// ammo-drain, keyed per weapon INSTANCE, and applies to every weapon
		// on the sheet regardless of which mod (if any) it came from.
		bool hasBasics; int trKills, trShots, trHits;
		[hasBasics, trKills, trShots, trHits] = wr_StatTracker.BasicsOf(w);
		if (hasBasics)
		{
			int acc = trShots > 0 ? (trHits * 100 / trShots) : 0;
			sheetRow(String.Format("KILLS %d FIRED %d HIT %d%%", trKills, trShots, acc), SHEET_TEXT);
			// RSQ WH8 (owner's QoL pick, an option): the same counts for this visit to this level, under them
			if (cvBool("wr_level_stats", false))
			{
				bool hasLv; int lvK, lvS, lvH;
				[hasLv, lvK, lvS, lvH] = wr_StatTracker.LevelBasicsOf(w);
				// only when this level's counts differ from the gun's totals; the same numbers twice is a repeat
				if (hasLv && (lvK != trKills || lvS != trShots || lvH != trHits))
				sheetRow(String.Format("LEVEL KILLS %d FIRED %d HIT %d%%", lvK, lvS, lvS > 0 ? lvH * 100 / lvS : 0), SHEET_DIM);
			}
		}

		// HEADSHOTS -- only when that mod is actually loaded (Object.FindClass
		// check inside HeadshotsOf()), shown even at zero once it is, the
		// same honesty rule every other conditional row on this sheet
		// follows: present-but-zero is real information, absent is not.
		bool hasHs; int trHs;
		[hasHs, trHs] = wr_StatTracker.HeadshotsOf(w);
		if (hasHs)
		{
			// As a SHARE OF HITS, not of shots. A shot that missed entirely
			// could never have been a headshot, so dividing by shots fired
			// measures aim and accuracy tangled together and reads low for
			// reasons that have nothing to do with where you were aiming.
			// Only shown once there are hits to be a share OF -- until then
			// the bare count is the whole truth.
			// CLAMPED, because the two counters are not bounded the same way and
			// the share of hits could read above 100%.
			//
			// hits is capped at one per detected shot -- it needs a 12-tic window
			// that is closed the moment it fires. headshots has no such window: it
			// counts one per marker inside a 35-tic attribution window with no
			// per-shot cap. So a shotgun blast landing several head pellets is one
			// hit and several headshots, and a headshot arriving 13-35 tics after
			// the shot -- a rocket or a slow bolt in flight -- is a headshot with no
			// hit at all. "HEADSHOTS 5 (500%)" on a headline row is worse than a
			// slightly conservative number. Audit finding #34.
			int hsPct = trHits > 0 ? (trHs * 100 / trHits) : 0;
			if (hsPct > 100) hsPct = 100;
			sheetRow(hasBasics && trHits > 0
			           ? String.Format("HEADSHOTS %d  (%d%%)", trHs, hsPct)
			           : String.Format("HEADSHOTS %d", trHs),
			         trHs > 0 ? color(SHEET_HOT) : color(SHEET_DIM));
		}

		// THE STAT ROWS RUN FOR EVERY WEAPON NOW, not only RS Weapon's.
		// statRows() resolves each stat against whatever can answer it --
		// the mod's own field, the tracker's observation, or nothing -- so a
		// vanilla shotgun gets the same rows as a rolled one, filled from a
		// different place. wr_sheet_stats still switches the whole block off.
		//
		// THE BAR HAS TWO POSSIBLE OWNERS. statRows drives it from Condition
		// (RS Weapon only); the Combined Arms block above drives it from
		// BlastMaster heat. They cannot both apply to one weapon, but the
		// hide-it call has to respect whoever claimed it -- caHeat is that
		// guard, and statRows only ever claims it for a weapon that actually
		// has a Condition.
		bool wantStats = cv("wr_sheet_stats", 1.0) > 0.0;
		if (!caHeat && !diHeat && !fdHeat && !liTookBar) setSheetBar(0, SHEET_MEAS, false);
		if (wantStats) statRows(w);

		blankRestOfSheet();
	}

	// THE DOOM INFINITE ROWS, split out of buildSheetRows as lithiumRows was, for its register budget (performance,
	// 2026-11-27): the engine log had buildSheetRows at 240 of 200 registers, "will not use native code", so the
	// whole sheet build ran interpreted. Moved here unchanged and called from the same place: the same rows, in the
	// same order.
	// Returns whether it claimed the sheet's single gauge, which the caller needs (as before) to leave the bar alone.
	private bool doomInfiniteRows(Weapon w)
	{
		// DOOM INFINITE -- see wr_compat_doominfinite.zs. The flagship
		// target: its rolled stats already fed the universal rows above
		// (damage, rate of fire, pellets, crit all resolve DECLARED from
		// it), so everything here is the axes those rows cannot carry.
		//
		// THE NAME FIRST. subName is the generator's own loot name, built
		// from the weapon's quirks -- "LEGENDARY DEMONIC SUPER SHOTGUN" --
		// and it is the single line that tells a player what they are
		// looking at before any number does.
		bool diName; string diFullName;
		[diName, diFullName] = wr_CompatDoomInfinite.NameOf(w);
		if (diName) sheetRow(diFullName, tierColorOf(w));

		// SPREAD gets its own row rather than feeding the universal
		// ACCURACY one, and that is deliberate: this mod stores spread in
		// tenths of a degree where LOWER is better, while every accuracy
		// figure elsewhere on this sheet is higher-is-better. Mixing them
		// would light the worse weapon green on the comparison card.
		bool diSpr; double diSpread;
		[diSpr, diSpread] = wr_CompatDoomInfinite.SpreadOf(w);
		if (diSpr) sheetRow(String.Format("SPREAD %.1f DEG", diSpread), SHEET_MEAS);

		// The three axes the generator actually rolls -- exotic ammo, an
		// alternate fire mode, an alt-fire module. All three arrive as
		// finished display strings from the mod itself.
		bool diLoad; string diLoadout;
		[diLoad, diLoadout] = wr_CompatDoomInfinite.LoadoutOf(w);
		if (diLoad) sheetRow(diLoadout, SHEET_TEXT);

		bool diQ; string diQuirks;
		[diQ, diQuirks] = wr_CompatDoomInfinite.QuirksOf(w);
		if (diQ) sheetRow(diQuirks, SHEET_HOT);

		// AMMO COST, only where a shot costs more than one. Exotic ammo
		// types multiply the blueprint cost, and the mod shows only the
		// quirk word for it, never the number.
		bool diCost; int diAmmoCost;
		[diCost, diAmmoCost] = wr_CompatDoomInfinite.AmmoCostOf(w);
		if (diCost) sheetRow(String.Format("AMMO COST %d/SHOT", diAmmoCost), SHEET_MEAS);

		// JAM ODDS. Only ever shown on a weapon that actually carries the
		// JAMMING quirk -- the field exists on every weapon but can only
		// fire on that one, so printing it elsewhere would be a warning
		// about something that cannot happen. The mod shows the word and
		// never the odds.
		bool diJam; int diJamPct;
		[diJam, diJamPct] = wr_CompatDoomInfinite.JamOf(w);
		if (diJam) sheetRow(String.Format("JAM %d%%", diJamPct), COLOR_AMMO_DRY);

		// WHAT THIS WEAPON CAN NEVER BE RE-MODDED INTO -- a real reason to
		// leave it on the floor, and nothing in the game says so.
		bool diLock; string diLocks;
		[diLock, diLocks] = wr_CompatDoomInfinite.LocksOf(w);
		if (diLock) sheetRow("LOCKED " .. diLocks, SHEET_LOCK);

		// THE SUPERCHARGER. While this is above zero the weapon deals
		// TRIPLE damage, and the game communicates that with sparks alone.
		bool diOc; int diOcVal, diOcMax;
		[diOc, diOcVal, diOcMax] = wr_CompatDoomInfinite.OverchargeOf(w);
		if (diOc)
			sheetRow(String.Format("OVERCHARGE %d/%d  x3 DMG", diOcVal, diOcMax), SHEET_HOT);

		// THE ARENA DESPAWN CLOCK, and the row with a deadline on it. A
		// dropped weapon vanishes thirty seconds after its round ends, and
		// the only tell in-game is the sprite slowly going translucent.
		bool diDesp; int diLeft;
		[diDesp, diLeft] = wr_CompatDoomInfinite.DespawnOf(w);
		if (diDesp)
			sheetRow(String.Format("DESPAWN %ds", diLeft),
			         diLeft <= 10 ? color(COLOR_AMMO_DRY) : color(SHEET_DIM));

		// HEAT TAKES THE GAUGE, same as Combined Arms' BlastMaster below --
		// and they can never contend for it, since a weapon belongs to one
		// mod or the other. A full 0-100 model the mod tracks and then shows
		// the player nothing but smoke for.
		bool diHeat; int diHeatVal; double diHeatPct;
		[diHeat, diHeatVal, diHeatPct] = wr_CompatDoomInfinite.HeatOf(w);
		if (diHeat)
		{
			color hc = (diHeatPct >= 0.8) ? color(COLOR_AMMO_DRY)
			         : (diHeatPct >= 0.5) ? color(SHEET_HOT) : color(SHEET_MEAS);
			sheetRow(String.Format("HEAT %d/%d", diHeatVal, wr_CompatDoomInfinite.HEAT_MAX), hc);
			setSheetBar(int(diHeatPct * 100.0), hc, true);
		}

		// THE RUN ITSELF -- player-side, so shown regardless of which
		// weapon is under the selector, the same way Doomablo's level is.
		bool diRun; int diMaps, diLoops;
		[diRun, diMaps, diLoops] = wr_CompatDoomInfinite.RunOf(w);
		if (diRun)
			sheetRow(diLoops > 0 ? String.Format("MAP %d  LOOP %d", diMaps, diLoops)
			                     : String.Format("MAP %d", diMaps), SHEET_TEXT);

		bool diStats; int diDmgPct, diSpdPct, diLuck;
		[diStats, diDmgPct, diSpdPct, diLuck] = wr_CompatDoomInfinite.StatsOf(w);
		if (diStats)
			sheetRow(String.Format("DMG %d%%  SPD %d%%  LUCK %d", diDmgPct, diSpdPct, diLuck),
			         SHEET_TEXT);

		bool diPerk; int diPerks;
		[diPerk, diPerks] = wr_CompatDoomInfinite.PerksOf(w);
		if (diPerk) sheetRow(String.Format("PERKS %d", diPerks), SHEET_TEXT);

		// THE PERKS THEMSELVES, newest first. Deep into a run this list is
		// thirty entries long and the card has room for a few, so the ones
		// worth the space are the ones just taken -- the rest become a
		// "+N MORE" tail rather than silently vanishing.
		bool diPL; string diPerkList;
		[diPL, diPerkList] = wr_CompatDoomInfinite.PerkListOf(w, 3);
		if (diPL) sheetRow(diPerkList, SHEET_DIM);

		// The active item, as its cooldown rather than its name -- the name
		// table is a second `static const` of twenty-five strings and the
		// row reads fine without it, since what decides whether you think
		// about an active right now is whether it is ready.
		bool diAct; string diActName; int diActCount, diActCd, diActCdMax;
		[diAct, diActName, diActCount, diActCd, diActCdMax] = wr_CompatDoomInfinite.ActiveOf(w);
		if (diAct)
			sheetRow(diActCd > 0 ? String.Format("ACTIVE %ds  x%d", diActCd / 35 + 1, diActCount)
			                     : String.Format("ACTIVE READY  x%d", diActCount),
			         diActCd > 0 ? color(SHEET_LOCK) : color(SHEET_HOT));

		// HEALTH AGAINST THE RUN'S OWN CEILING, not vanilla maxhealth. The
		// mod recomputes an effective max every tick and lets health EXCEED
		// it -- that overshoot is its overheal model, so a naive percentage
		// would read over 100 and clip.
		bool diHp; int diHpNow, diHpMax, diHpRegen;
		[diHp, diHpNow, diHpMax, diHpRegen] = wr_CompatDoomInfinite.HealthOf(w);
		if (diHp)
		{
			string over = (diHpNow > diHpMax) ? "  OVERHEAL" : "";
			string reg  = (diHpRegen != 0) ? String.Format("  %+d/s", diHpRegen) : "";
			sheetRow(String.Format("HP %d/%d%s%s", diHpNow, diHpMax, over, reg),
			         (diHpNow * 4 < diHpMax) ? color(COLOR_AMMO_DRY) : color(SHEET_TEXT));
		}

		bool diAp; int diApNow, diApMax, diApRegen;
		[diAp, diApNow, diApMax, diApRegen] = wr_CompatDoomInfinite.ArmorOf(w);
		if (diAp && (diApNow > 0 || diApRegen != 0))
			sheetRow(String.Format("ARMOR %d/%d%s", diApNow, diApMax,
			         diApRegen != 0 ? String.Format("  %+d/s", diApRegen) : ""), SHEET_MEAS);

		bool diBuf; string diBuffs;
		[diBuf, diBuffs] = wr_CompatDoomInfinite.BuffsOf(w);
		if (diBuf) sheetRow(diBuffs, SHEET_HOT);

		// Debuffs print either their remaining seconds (armed) or their
		// build-up meter (still filling) -- see the compat file. The meter
		// is a "you are about to be poisoned" warning the mod never shows.
		bool diDeb; string diDebuffs;
		[diDeb, diDebuffs] = wr_CompatDoomInfinite.DebuffsOf(w);
		if (diDeb) sheetRow(diDebuffs, COLOR_AMMO_DRY);

		// Arena wave progress. Both halves read zero in Classic, where there
		// is no wave, which gates this off without needing to know the mode.
		bool diWav; int diWavKilled, diWavMax;
		[diWav, diWavKilled, diWavMax] = wr_CompatDoomInfinite.WaveOf(w);
		if (diWav) sheetRow(String.Format("WAVE %d/%d", diWavKilled, diWavMax), SHEET_TEXT);

		bool diTal; int diKills, diMapKills, diShots;
		[diTal, diKills, diMapKills, diShots] = wr_CompatDoomInfinite.TallyOf(w);
		if (diTal)
			sheetRow(String.Format("RUN %d KILLS  MAP %d", diKills, diMapKills), SHEET_DIM);

		return diHeat;
	}

	// THE FINAL DOOMER ROWS, split out of buildSheetRows as lithiumRows was, for its register budget (performance,
	// 2026-11-27): the engine log had buildSheetRows at 240 of 200 registers, "will not use native code", so the
	// whole sheet build ran interpreted. Moved here unchanged and called from the same place: the same rows, in the
	// same order.
	// Returns whether it claimed the sheet's single gauge, which the caller needs (as before) to leave the bar alone.
	private bool finalDoomerRows(Weapon w)
	{
		// FINAL DOOMER -- nine weapon sets, one active at a time, no rarity
		// ladder anywhere. See wr_compat_finaldoomer.zs for why coverage is
		// uneven: five sets have real live counters, two are identification
		// only.
		bool fdName; string fdNameRow;
		[fdName, fdNameRow] = wr_CompatFinalDoomer.NameOf(w);
		if (fdName) sheetRow(fdNameRow, SHEET_TEXT);

		// Plutonia Heavy Machine Gun spread, INVERTED like DOOM Infinite's
		// statSpread -- lower is more accurate -- so it is its own row, never
		// fed into the universal Accuracy resolver.
		bool fdSpr; int fdSprN, fdSprMax;
		[fdSpr, fdSprN, fdSprMax] = wr_CompatFinalDoomer.InaccuracyOf(w);
		if (fdSpr)
			sheetRow(String.Format("SPREAD %d/%d", fdSprN, fdSprMax),
			         (fdSprN * 2 >= fdSprMax) ? color(COLOR_AMMO_DRY) : color(SHEET_MEAS));

		bool fdBfg; int fdBfgN, fdBfgMax;
		[fdBfg, fdBfgN, fdBfgMax] = wr_CompatFinalDoomer.BfgChargeOf(w);
		if (fdBfg) sheetRow(String.Format("CHARGE %d/%d", fdBfgN, fdBfgMax), SHEET_HOT);

		bool fdFc; int fdFcStage;
		[fdFc, fdFcStage] = wr_CompatFinalDoomer.FistComboOf(w);
		if (fdFc)
			sheetRow(fdFcStage >= 2 ? "COMBO 2/2  UPPERCUT" : String.Format("COMBO %d/2", fdFcStage), SHEET_HOT);

		bool fdBu; int fdBuN, fdBuMax;
		[fdBu, fdBuN, fdBuMax] = wr_CompatFinalDoomer.BurstOf(w);
		if (fdBu) sheetRow(String.Format("BURST %d/%d", fdBuN, fdBuMax), SHEET_TEXT);

		bool fdHal; string fdHalWord;
		[fdHal, fdHalWord] = wr_CompatFinalDoomer.HaldermanOf(w);
		if (fdHal) sheetRow("MODE " .. fdHalWord, SHEET_TEXT);

		bool fdMag; int fdMagL, fdMagR, fdMagMax;
		[fdMag, fdMagL, fdMagR, fdMagMax] = wr_CompatFinalDoomer.MagnumsOf(w);
		if (fdMag) sheetRow(String.Format("L %d/%d  R %d/%d", fdMagL, fdMagMax, fdMagR, fdMagMax), SHEET_TEXT);

		bool fdPump; int fdPumpN, fdPumpMax;
		[fdPump, fdPumpN, fdPumpMax] = wr_CompatFinalDoomer.PumpOf(w);
		if (fdPump) sheetRow(String.Format("PUMP %d/%d", fdPumpN, fdPumpMax), SHEET_TEXT);

		bool fdC4; int fdC4N, fdC4Max;
		[fdC4, fdC4N, fdC4Max] = wr_CompatFinalDoomer.C4Of(w);
		if (fdC4) sheetRow(String.Format("C4 CHARGES %d/%d", fdC4N, fdC4Max), (fdC4N > 0) ? color(SHEET_HOT) : color(SHEET_TEXT));

		bool fdVc; int fdVcStage;
		[fdVc, fdVcStage] = wr_CompatFinalDoomer.VendettaComboOf(w);
		if (fdVc)
			sheetRow(fdVcStage >= 2 ? "COMBO 2/2  HOOK" : String.Format("COMBO %d/2", fdVcStage), SHEET_HOT);

		bool fdSg; int fdSgN, fdSgMax;
		[fdSg, fdSgN, fdSgMax] = wr_CompatFinalDoomer.ShattergunOf(w);
		if (fdSg) sheetRow(String.Format("BURST %d/%d", fdSgN, fdSgMax), SHEET_TEXT);

		bool fdLock; bool fdLocked;
		[fdLock, fdLocked] = wr_CompatFinalDoomer.BfgLockOf(w);
		if (fdLock) sheetRow(fdLocked ? "LOCKED" : "SCANNING", fdLocked ? color(SHEET_HOT) : color(SHEET_MEAS));

		bool fdKat; bool fdKatDrawn; bool fdKatNrg;
		[fdKat, fdKatDrawn, fdKatNrg] = wr_CompatFinalDoomer.KatanaOf(w);
		if (fdKat) sheetRow(fdKatDrawn ? "NRG KATANA  DRAWN" : "NRG KATANA  SHEATHED", SHEET_TEXT);

		bool fdNdl; int fdNdlN, fdNdlMax;
		[fdNdl, fdNdlN, fdNdlMax] = wr_CompatFinalDoomer.NeedlerOf(w);
		if (fdNdl) sheetRow(String.Format("BURST %d/%d", fdNdlN, fdNdlMax), SHEET_TEXT);

		bool fdNano; bool fdNanoOn;
		[fdNano, fdNanoOn] = wr_CompatFinalDoomer.NanoCoreOf(w);
		if (fdNano) sheetRow(fdNanoOn ? "NANOCORE ACTIVE" : "NANOCORE READY", fdNanoOn ? color(SHEET_HOT) : color(SHEET_TEXT));

		bool fdFCh; int fdFChN, fdFChMax;
		[fdFCh, fdFChN, fdFChMax] = wr_CompatFinalDoomer.FistChargeOf(w);
		if (fdFCh) sheetRow(String.Format("CHARGE %d/%d", fdFChN, fdFChMax), SHEET_MEAS);

		bool fdPCh; int fdPChN, fdPChMax;
		[fdPCh, fdPChN, fdPChMax] = wr_CompatFinalDoomer.PistolChargeOf(w);
		if (fdPCh) sheetRow(String.Format("CHARGE %d/%d", fdPChN, fdPChMax), SHEET_MEAS);

		// Whitemare ThermoCoat TAKES THE GAUGE, same as Combined Arms'
		// BlastMaster heat and DOOM Infinite's overload -- all three can
		// never contend for it, a weapon belongs to exactly one mod.
		bool fdHeat; int fdHeatN, fdHeatMax; bool fdHeatOn;
		[fdHeat, fdHeatN, fdHeatMax, fdHeatOn] = wr_CompatFinalDoomer.ThermoCoatOf(w);
		if (fdHeat)
		{
			color hc = fdHeatOn ? color(SHEET_HOT)
			         : (fdHeatN * 2 >= fdHeatMax) ? color(COLOR_AMMO_DRY) : color(SHEET_MEAS);
			sheetRow(String.Format("HEAT %d/%d%s", fdHeatN, fdHeatMax, fdHeatOn ? "  ACTIVE" : ""), hc);
			setSheetBar(fdHeatMax > 0 ? (fdHeatN * 100 / fdHeatMax) : 0, hc, true);
		}

		bool fdWc; int fdWcN, fdWcMax; bool fdWcOver;
		[fdWc, fdWcN, fdWcMax, fdWcOver] = wr_CompatFinalDoomer.WmChaingunOf(w);
		if (fdWc)
			sheetRow(String.Format("SPEED %d/%d%s", fdWcN, fdWcMax, fdWcOver ? "  OVERLOAD" : ""),
			         fdWcOver ? color(COLOR_AMMO_DRY) : color(SHEET_TEXT));

		bool fdWb; int fdWbTics;
		[fdWb, fdWbTics] = wr_CompatFinalDoomer.WmBfgOf(w);
		if (fdWb) sheetRow(String.Format("FIRING %ds", fdWbTics / 35 + 1), SHEET_HOT);

		bool fdWr; int fdWrN, fdWrMax;
		[fdWr, fdWrN, fdWrMax] = wr_CompatFinalDoomer.WmRocketOf(w);
		if (fdWr) sheetRow(String.Format("CHARGE %d/%d", fdWrN, fdWrMax), SHEET_HOT);

		return fdHeat;
	}

	// Only the flags that change what your HANDS do -- the part of a pick you
	// feel rather than read. Everything else on Weapon is authoring data.
	private static string handlingOf(Weapon w)
	{
		if (!w) return "";
		string h = "";
		if (w.bMeleeWeapon)    h = "MELEE";
		else if (w.bTwoHanded) h = "2H";
		if (w.bOffhandWeapon)  h = h.Length() ? (h .. "/OFF") : "OFF";
		return h;
	}

	//==========================================================================
	// THE STAT ROWS, FOR EVERY WEAPON RATHER THAN FOR ONE MOD'S.
	//
	// This used to be rsRows(): seven rows that only RS Weapon could fill,
	// while a weapon from any other mod -- or from none -- got almost
	// nothing. Damage, rate of fire, accuracy, magazine and pellets are not
	// RS Weapon's concepts; every weapon in every mod has them, and the only
	// thing that differs is who can tell you the number. wr_stats.zs answers
	// that per stat, so this draws the same rows for a vanilla shotgun and a
	// rolled one and simply fills them from different places.
	//
	// THE CURSE RULES STILL HOLD, and they now live in the resolver rather
	// than here -- a masked stat comes back SRC_MASKED and prints ??? with
	// no number and no bar, and DPS masks with damage because it is derived
	// from it. See wr_stats.zs for the full reasoning; nothing about that
	// promise changed, it just stopped being one mod's special case.
	private void statRows(Weapon w)
	{
		// CONDITION first, and it is the only row here that may carry the
		// gauge: a bar IS the number, so a stat that can be cursed could
		// never have one without leaking what the curse hides. Condition is
		// never cursed.
		int csrc; double cnd;
		[csrc, cnd] = wr_Stats.Condition(w);
		if (csrc == wr_Stats.SRC_DECLARED)
		{
			int pct = int(cnd);
			// BACKFIRE BELOW 20, and nothing else on the sheet says so.
			// RS_Roll.zs:216-232: the 20-29 band is pure upside with
			// backfireChance 0, and the band below it runs 0.20 to 0.35.
			// That edge is the most decision-relevant number on a worn
			// weapon and it has no colour of its own, so it gets a word.
			color ccol = (pct < 20) ? color(SHEET_LOCK)
			           : (pct < 50) ? color(SHEET_HOT) : color(SHEET_MEAS);

			if (pct < 20) sheetRow(String.Format("COND %d%%  BACKFIRE", pct), ccol);
			else          sheetRow(String.Format("CONDITION %d%%", pct), ccol);

			setSheetBar(pct, ccol, true);
		}
		else
		{
			// D3 (11-16): RSQ Gun Cards' Weapon Condition, when it is on (the series' own; RS Weapon's is not readable on
			// QuestZDoom). Its own bands: worn below 50 (a backfire chance starts there), badly below 20. No BACKFIRE word:
			// that edge is RS Weapon's, and Gun Cards' card says its own.
			int gcc = wr_Stats.GunCardsCondition(w);
			if (gcc >= 0)
			{
				color gcol = (gcc < 20) ? color(SHEET_LOCK) : (gcc < 50) ? color(SHEET_HOT) : color(SHEET_MEAS);
				sheetRow(String.Format("CONDITION %d%%", gcc), gcol);
				setSheetBar(gcc, gcol, true);
			}
		}

		// D3 (11-16): the gun's fire mode, from any weapon set that says it by name (GNRC Reloaded's rifle: AUTO / BURST)
		String fmode = wr_Stats.FireMode(w);
		if (fmode != "") sheetRow("FIRE MODE " .. fmode, SHEET_TEXT);

		// RSQ (owner 2026-11-24: "ammo, kills, fired, hit, legendoom effect, gunbonsai level and xp count. is there
		// anything else that might be relevant?"): the spec-sheet rows (DPS, DAMAGE, PRECISION, ROF, PELLETS, VELOCITY,
		// CRIT) are gone. Most were the Wheel's guesses from watching you shoot, and none changes what you do next.
		// The magazine's size is on the ammo row now.
	}

	// The tier ladder, in RS_Roll.zs's own declaration order (:12-22). Read as
	// an int because that is what the enum is; a name would need the type.
	private static string tierWord(int t)
	{
		switch (t)
		{
			case 0: return "CURSED";
			case 1: return "TRASH";
			case 2: return "BASIC";
			case 3: return "COMMON";
			case 4: return "UNCOMMON";
			case 5: return "ADVANCED";
			case 6: return "DESIGNER";
			case 7: return "PROTOTYPE";
		}
		return "UNRANKED";
	}

	// The tier's own colour, from RS_Main's single palette, so the sheet never
	// starts a second table that can drift from it.
	//
	// Tier FIRST, ALWAYS -- wr_tier_color does not apply to the sheet. The
	// ring and the sheet answer different questions now: wr_tier_color
	// exists because a ring built mostly from Basic-tier (white, by design)
	// starting gear reads as lifeless, and turning it off trades rarity-at-
	// a-glance for variety on purpose. The owner's own ask, in order: "can
	// we have colored cards all the time and the data card still shows
	// weapon rarity tier thanks to the color of the weapon name" -- the
	// sheet is the ONE place that promise still has to hold even when the
	// ring has stopped making it, so this cannot ask cardColorFor, which
	// would inherit the ring's opt-out. Same fallback (slot palette, then a
	// hashed hue) once tier is off the table, because a weapon with no tier
	// still deserves a real colour and not grey.
	//
	// The int parameter this used to take was never read -- callers already
	// have the tier as an int because reading it is how they know to call
	// this at all, but the COLOUR was always re-derived from the weapon,
	// never from that number. Dropped rather than left dead.
	private static color tierColorOf(Weapon w)
	{
		bool found; color tier;
		[found, tier] = rsTierLookup(w);
		if (found) return tier;

		[found, tier] = wr_CompatLegenDoom.TierOf(w);
		if (found) return tier;

		[found, tier] = wr_CompatDRLA.ColorOf(w);
		if (found) return tier;

		[found, tier] = wr_CompatDoomablo.TierOf(w);
		if (found) return tier;

		int slot = slotOf(w);
		if (slot >= 1 && slot <= 9) return slotColor(slot);

		return hueOf(classNameHash(w), 16);
	}

	private static int slotOf(Weapon w)
	{
		return w ? w.default.SlotNumber : 0;
	}

	// Guarded like every other cvar read here: GetCVar returns null for one
	// the config has never seen and GetFloat on that aborts the VM, which
	// kills layout every tic and reads exactly like the rig not existing.
	private static double sheetScale()
	{
		// RSQ (owner 11-11 22:10: "put it back where it was and make it bigger"): the sheet is a third bigger at every Data
		// Sheet Size; 1.0 is the old 1.33. A multiplier in code, so a saved 1.0 grows too.
		double s = cv("wr_sheet_scale", 1.0);
		return ((s < 0.1) ? 1.0 : s) * 1.33;
	}

	// Empty every pool row this pass did not use. Blanked rather than removed
	// so row N is always the same billboard at the same height -- a row that
	// disappears and takes the rows below it up with it is the thing that
	// makes a sheet unreadable while the selector is moving.
	private void blankRestOfSheet()
	{
		for (int i = mSheetUsed; i < mSheetRows.Size(); ++i)
		{
			if (mSheetRows[i]) wr_BB.SetBillboardText(mSheetRows[i], "");
		}
		// RSQ (owner 2026-11-24): every row at the widest row's letter size, left-aligned, words in gold and numbers in
		// the row's colour. A dimmed or locked row stays one colour (its colour is the message).
		int fix = 0;
		// a greyed row (SAME AMMO AS, level counts) does not set the size: if it is longer, it alone draws smaller
		for (int i = 0; i < mSheetUsed && i < mSheetText.Size(); ++i)
			if (i < mSheetLab.Size() && mSheetLab[i]) fix = max(fix, int(wr_BB.LineCells(mSheetText[i])));
		for (int i = 0; i < mSheetUsed && i < mSheetRows.Size(); ++i)
		{
			if (!mSheetRows[i]) continue;
			bool lab = i < mSheetLab.Size() && mSheetLab[i];
			wr_BB.SetBillboardTextStyle(mSheetRows[i], fix, lab, color(SHEET_LABEL));
		}
	}

	// The ammo's own display name, trimmed to fit a row. GetTag falls back to
	// the class name when a mod has not set one, which is still more useful
	// than the word "AMMO".
	private static string ammoLabel(Weapon w)
	{
		Inventory a = hasMagazine(w) ? w.Ammo2 : w.Ammo1;
		if (a == null) a = w.Ammo1;
		// Ammo1/Ammo2 are only assigned in AttachToOwner, so a weapon on the
		// floor -- the only kind the compare card is built for -- has neither.
		// Fall back to the class-declared pool rather than the literal "AMMO".
		class<Inventory> ac = null;
		if (a != null)                 ac = (class<Inventory>)(a.GetClass());
		else if (w.AmmoType1 != null)  ac = w.AmmoType1;
		else if (w.AmmoType2 != null)  ac = w.AmmoType2;
		if (ac == null) return "AMMO";

		string t;
		if (a != null) t = "" .. a.GetTag();
		else           t = "" .. GetDefaultByType(ac).GetTag();
		if (t.Length() == 0) t = "" .. ac.GetClassName();
		t = t.MakeUpper();
		// RSQ (owner 2026-11-24: "what is SH 99?"): a long name is its last word (SHOTGUN SHELLS -> SHELLS), never cut
		if (t.Length() > 10)
		{
			Array<string> wd;
			t.Split(wd, " ", TOK_SKIPEMPTY);
			if (wd.Size() > 1) t = wd[wd.Size() - 1];
			if (t.Length() > 10) t = t.Left(10);
		}
		return t;
	}

	// THE BACKGROUND STARFIELD.
	//
	// Pure decoration, and deliberately so: nothing here is selectable, hit
	// tested, or tied to a weapon. It exists because a constellation drawn
	// against empty air reads as a scatter plot, and the same constellation
	// drawn against a field of other, dimmer, further-away lights reads as a
	// piece of sky -- which is the whole difference the shape was chosen for.
	//
	// Built ONCE per rig, not per expansion. The field is the room the cards
	// are in; rebuilding it every time a slot opened would make the sky itself
	// flicker on and off as you browsed.
	private void buildStars()
	{
		clearStars();

		int want = int(cv("wr_stars", 0.0));
		if (want <= 0) return;

		// Positions and hues are HASHED off the star's index, never rolled --
		// the same reasoning the constellation's own scatter is deterministic.
		// A sky that is different every time you raise your hand is noise; one
		// that is the same sky is a place.
		for (int i = 0; i < want; ++i)
		{
			int h = ((i + 1) * 2654435761) & 0x7FFFFFFF;

			// Spread over a square a good deal wider than the ring itself, so
			// the field runs past the cards rather than stopping neatly behind
			// them and reading as a backdrop panel.
			mStarX.Push(double((h >>  3) & 1023) / 1023.0 - 0.5);
			mStarY.Push(double((h >> 13) & 1023) / 1023.0 - 0.5);

			// HASHED HUE, the same fallback the ring already uses to colour a
			// weapon with no tier to colour by -- so the field has real
			// variety, a few warm and a few cool, rather than reading as one
			// flat layer of grey dust.
			int hue = starHue(h);
			mStarHue.Push(hue);

			mStars.Push(wr_BB.AddBillboardPersistent(
				(0, 0, 0), 0.16, 0.16, 0, 0,
				wr_BB.BBF_FIXED, wr_BB.BB_PANEL, 15,
				hue, wr_BB.BBFL_NOHIT, 0, ""));
		}
	}

	// A star's colour, from its own hash. Kept pale -- these are BEHIND the
	// data and must never compete with it, so every channel is floored high
	// (whites and pastels) rather than allowed to run to a saturated colour
	// that would pull the eye off a card.
	private static int starHue(int h)
	{
		int r = 150 + ((h >>  2) & 105);
		int g = 150 + ((h >> 11) & 105);
		int b = 150 + ((h >> 21) & 105);
		return (r << 16) | (g << 8) | b;
	}

	private void clearStars()
	{
		for (int i = 0; i < mStars.Size(); ++i)
		{
			if (mStars[i]) wr_BB.RemoveBillboard(mStars[i]);
		}
		mStars.Clear();
		mStarX.Clear();
		mStarY.Clear();
		mStarHue.Clear();
	}

	// Every star placed, faded and sized for this tic. Called from the same
	// layout pass the cards use, so the field tracks the hand exactly as they
	// do rather than hanging in world space where the rig used to be.
	private void layoutStars(Vector3 wrist, Vector3 viewRight, double faceYaw,
	                         double tilt, double panelW, double ringR, double grow)
	{
		if (mStars.Size() == 0) return;

		// Pushed back from the cards along the view axis, which is what lets
		// wr_parallax separate them into their own plane when you move your
		// head. Without the offset they would sit in the data's own depth and
		// read as more cards, just smaller.
		Vector3 back = (cos(faceYaw + 180), sin(faceYaw + 180), 0) * (panelW * STAR_BEHIND);

		double field = ringR * 3.2;

		for (int i = 0; i < mStars.Size(); ++i)
		{
			Vector3 pos = wrist + back
			            + viewRight * (mStarX[i] * field)
			            + (0, 0, mStarY[i] * field);

			// Phase-offset per star, so the field twinkles as independent
			// lights rather than pulsing as one sheet -- SHIMMER_PHASE's own
			// argument, applied to a hundred small things instead of nine
			// large ones.
			double tw = 0.55 + 0.45 * sin(level.maptime * STAR_SPEED + i * STAR_PHASE);

			wr_BB.MoveBillboard(mStars[i], pos);
			wr_BB.OrientBillboard(mStars[i], faceYaw, tilt, wr_BB.BBF_FIXED);
			wr_BB.SetBillboardAlpha(mStars[i], tw * grow * cv("wr_stars_alpha", 0.5));
		}
	}

	private void buildSheet()
	{
		clearSheet();
		if (cv("wr_sheet", 1.0) <= 0.0) return;

		// The plate, and a hit-free border. plateKind()/plateShape() are the
		// same solved-rectangle payload the cards use, so the sheet is made of
		// the same material as the thing it sits next to rather than looking
		// like a different mod's window.
		mSheetPlate = wr_BB.AddBillboardPersistent(
			(0, 0, 0), 3.5, 2.5, 0, 0,
			wr_BB.BBF_FIXED, plateKind(), plateShape(),
			SHEET_BG, wr_BB.BBFL_NOHIT, 0, "");
		wr_BB.SetBillboardGradient(mSheetPlate, SHEET_BG2);

		// Created AFTER the plate so it is the nearer of the two by creation
		// order, and alpha 0 rather than absent -- a fully transparent
		// billboard is still hittable, which is the documented trap the cards
		// rely on here on purpose.
		mSheetHit = wr_BB.AddBillboardPersistent(
			(0, 0, 0), 3.5, 2.5, 0, 0,
			wr_BB.BBF_FIXED, wr_BB.BB_PANEL, 0,
			SHEET_BG, 0, 0, "");
		wr_BB.SetBillboardAlpha(mSheetHit, 0);

		// The stripe along the top, same promise the cards' accent makes.
		mSheetAccent = wr_BB.AddBillboardPersistent(
			(0, 0, 0), 3.5, 0.3, 0, 0,
			wr_BB.BBF_FIXED, wr_BB.BB_PANEL, 0,
			SHEET_ACCENT, wr_BB.BBFL_NOHIT, 0, "");

		mSheetTitle = wr_BB.AddBillboardPersistent(
			(0, 0, 0), 3.5, 2.5, 0, 0,
			wr_BB.BBF_FIXED, wr_BB.BB_TEXT, 0,
			SHEET_ACCENT, wr_BB.BBFL_NOHIT, 0, "");

		// RSQ GL: the header band (the accent, graded, behind the name) and a shadow so the light name holds on it
		if (mGL)
		{
			wr_BB.SetBillboardGrade(mSheetAccent, true);
			mGLSheetShadow = wr_BB.AddBillboardPersistent(
				(0, 0, 0), 3.5, 2.5, 0, 0,
				wr_BB.BBF_FIXED, wr_BB.BB_TEXT, 0,
				0x000000, wr_BB.BBFL_NOHIT, 0, "");
			// layered from the sheet's plate so the three never trade places (wr_q_shim.zs SetBillboardLayerFrom)
			wr_BB.SetBillboardLayerFrom(mSheetAccent, mSheetPlate, 1);
			wr_BB.SetBillboardLayerFrom(mGLSheetShadow, mSheetPlate, 3);
			wr_BB.SetBillboardLayerFrom(mSheetTitle, mSheetPlate, 5);
		}

		// THE ROW POOL, allocated once for the life of the ring.
		//
		// SHEET_ROW_POOL, not "as many as this weapon needs": rows are
		// restrung in place as the selector moves, so they have to exist
		// before the first weapon is known, and a fixed pool means row N is
		// the same billboard at the same height for every weapon. Nine,
		// because layoutSheet fits ten elements and the tenth is the bar.
		for (int i = 0; i < SHEET_ROW_POOL; ++i)
		{
			mSheetRows.Push(wr_BB.AddBillboardPersistent(
				(0, 0, 0), 3.5, 2.5, 0, 0,
				wr_BB.BBF_FIXED, wr_BB.BB_TEXT, 0,
				SHEET_TEXT, wr_BB.BBFL_NOHIT, 0, ""));
		}

		// ONE BAR, and it belongs to CONDITION.
		//
		// Not to a stat that can be cursed. RS_Screens.zs:292-297 rules that a
		// cursed stat draws no bar at all, "because a bar IS the number and
		// drawing one would leak exactly what the curse hides" -- so a bar on
		// a maskable row would need a suppression path, and UpdateBillboard
		// cannot delete. Condition is never cursed, so this one is
		// unconditionally safe to update in place every tic.
		mSheetBars.Push(wr_BB.AddBillboardPersistent(
			(0, 0, 0), 3.5, 0.35, 0, 0,
			wr_BB.BBF_FIXED, wr_BB.BB_BAR, 0,
			SHEET_MEAS, wr_BB.BBFL_NOHIT, 0, ""));

		// The title and the rows are filled by buildSheetRows() against the
		// weapon actually under the selector. Nothing is authored here.
		mSheetShown = null;
		mSheetValid = false;
		mSheetItem  = 0;   // RSQ ITEMS
		mSheetUsed  = 0;
	}

	// The condition gauge. Hidden rather than removed when a weapon has no
	// condition to show -- the bar is one billboard for the life of the ring
	// and alpha is the only way to take it off screen without freeing it.
	private void setSheetBar(int pct, color col, bool show)
	{
		if (mSheetBars.Size() == 0 || mSheetBars[0] == 0) return;

		wr_BB.SetBillboardAlpha(mSheetBars[0], show ? 1.0 : 0.0);
		if (show) wr_BB.UpdateBillboard(mSheetBars[0], clamp(pct, 0, 100), col);
	}

	// Writes into the next pool slot rather than creating a billboard. The
	// pool is sized once in buildSheet(); past its end a row is dropped rather
	// than drawn off the plate, which is the failure layoutSheet's ten-slot
	// budget exists to prevent.
	private void sheetRow(string text, color col)
	{
		if (mSheetUsed >= mSheetRows.Size()) return;

		int id = mSheetRows[mSheetUsed];
		if (mSheetText.Size() <= mSheetUsed) { mSheetText.Resize(mSheetUsed + 1); mSheetLab.Resize(mSheetUsed + 1); }
		mSheetText[mSheetUsed] = text;
		mSheetLab[mSheetUsed] = (col != color(SHEET_DIM) && col != color(SHEET_LOCK));
		++mSheetUsed;
		if (id == 0) return;

		wr_BB.SetBillboardText(id, text);
		wr_BB.UpdateBillboard(id, 0, col);
	}

	private void sheetBar(int pct, color col)
	{
		mSheetBars.Push(wr_BB.AddBillboardPersistent(
			(0, 0, 0), 3.5, 0.35, 0, 0,
			wr_BB.BBF_FIXED, wr_BB.BB_BAR, pct,
			col, wr_BB.BBFL_NOHIT, 0, ""));
	}

	private void clearSheet()
	{
		if (mSheetPlate)  wr_BB.RemoveBillboard(mSheetPlate);
		if (mSheetAccent) wr_BB.RemoveBillboard(mSheetAccent);
		if (mSheetTitle)  wr_BB.RemoveBillboard(mSheetTitle);
		if (mGLSheetShadow) wr_BB.RemoveBillboard(mGLSheetShadow);   // RSQ GL
		mGLSheetShadow = 0;
		if (mSheetHit)    wr_BB.RemoveBillboard(mSheetHit);
		mSheetPlate = 0; mSheetAccent = 0; mSheetTitle = 0; mSheetHit = 0;

		for (int i = 0; i < mSheetRows.Size(); ++i)
		{
			if (mSheetRows[i]) wr_BB.RemoveBillboard(mSheetRows[i]);
		}
		for (int i = 0; i < mSheetBars.Size(); ++i)
		{
			if (mSheetBars[i]) wr_BB.RemoveBillboard(mSheetBars[i]);
		}
		mSheetRows.Clear();
		mSheetBars.Clear();
	}

	// Parked to one side of the ring, facing you the same way the centre cell
	// does. Placed off mLastRingR rather than off wr_radius, so it steps out
	// with the ring when a big weapon set grows it instead of being buried.
	private void layoutSheet(Vector3 wrist, double viewYaw, Vector3 viewRight,
	                         double tilt, double rise, double ringR,
	                         double panelW, double panelH, double lateral)
	{
		if (mSheetPlate == 0) return;

		double ss = sheetScale();

		int rowsShown = mSheetUsed;
		if (rowsShown > int(mSheetRows.Size())) rowsShown = int(mSheetRows.Size());
		int barsShown = int(mSheetBars.Size());

		double usedFrac = SHEET_ROWS_TOP
			+ (rowsShown + barsShown) * SHEET_ROW_FRAC * SHEET_ROW_PITCH
			+ 0.04;   // a row's worth of daylight under the last line

		// Never taller than authored, and never so short the title has nowhere to
		// sit -- SHEET_ROWS_TOP is where the first row begins, so anything below
		// that would draw the title off its own plate.
		if (usedFrac > 1.0) usedFrac = 1.0;
		if (usedFrac < SHEET_ROWS_TOP + 0.08) usedFrac = SHEET_ROWS_TOP + 0.08;

		// RSQ (owner 2026-11-12 14:36: "i wish our datacard was bigger, as the ring grew in side the datacard could fill the
		// empty space more"; 14:11: "much space for a larger data card"): GROW WITH THE RING. A ring pushed out by its card
		// count leaves a hole far bigger than the sheet, so the sheet, text and all, grows until its corner is the usual gap
		// short of the cards. It only ever grows here; the fit below still holds it off the cards above and below.
		if (ringR > 0.0)
		{
			double hw = panelW * SHEET_W_CARDS * ss * 0.5;
			double hh = panelH * SHEET_H_CARDS * ss * usedFrac * 0.5 * CARD_STRETCH;
			double corner = sqrt(hw * hw + hh * hh);
			double cardR  = 0.5 * sqrt(panelW * panelW + panelH * panelH * CARD_STRETCH * CARD_STRETCH);
			double hole   = ringR - cardR - panelW * SHEET_GAP_CARDS;
			if (corner > 0.0 && hole > corner) ss *= hole / corner;
		}

		// RSQ (2026-11-02): FIT INSIDE THE RING. The ring no longer grows for a tall sheet (layout: it never
		// changes on a hover), so a sheet taller than the hole in the middle -- half a card and the gap clear of
		// the cards above and below -- scales itself down, text and all, until it fits. ringR 0 (the inspect
		// sheet on a hand) has no ring to fit.
		if (ringR > 0.0)
		{
			double halfH = panelH * SHEET_H_CARDS * ss * usedFrac * 0.5 * CARD_STRETCH;
			double room  = ringR - panelH * (0.5 * CARD_STRETCH + SHEET_GAP_CARDS);
			if (room > 0.0 && halfH > room) ss *= room / halfH;
		}

		double sw = panelW * SHEET_W_CARDS * ss;

		// THE PLATE IS AS TALL AS ITS CONTENT, not as tall as the worst case.
		//
		// SHEET_H_CARDS is 8.6 because a fully-loaded DOOM Infinite weapon can
		// emit close to thirty rows -- but the plate was that size ALWAYS, so a
		// six-row pistol got a thirty-row sheet. That is the panel that swallows
		// the ring: at defaults it renders 30.96 units tall, hung on the hand
		// with no forward standoff, and the cards orbit inside it.
		//
		// shFull stays the authored size and is what every ROW metric is measured
		// against, so a row keeps exactly the absolute height it has today -- this
		// is a shorter plate holding the same-size rows, never the same plate with
		// the text squashed. sh is what actually gets drawn.
		//
		// The fractions are the authored layout read back: rows begin at
		// SHEET_ROWS_TOP from the top and march down at ROW_FRAC * ROW_PITCH
		// each. Thirty rows comes to 0.21 + 30*0.0204*1.3 = 1.006 -- the whole
		// plate, which is what confirms these constants describe the real layout.
		double shFull = panelH * SHEET_H_CARDS * ss;
		double sh = shFull * usedFrac;

		// DEAD CENTRE, where the centre cell used to be. Zero degrees off the
		// view axis no matter how large the ring grows, and out of reach of
		// every fan, which expands outward. layout() floors ringR against the
		// sheet's own half-width so the cards orbit clear of it rather than
		// through it.
		//
		// EXCEPT UNDER THE HONEYCOMB, which is why `lateral` exists. A hex
		// packing is gapless BY DEFINITION -- its centre cell is a real slot
		// holding a real card, not free space the way the middle of a ring is
		// -- so there is no hole at the middle for the sheet to stand in
		// without covering a card. The caller passes the layout's
		// own half-width plus clearance here and the sheet stands beside the
		// comb instead. Zero in ring mode, which is every existing setup.
		Vector3 centre = wrist + viewRight * lateral + (0, 0, rise);

		// Toward the eye, so text sits proud of its plate instead of z-fighting
		// it -- the same lift every card label uses.
		Vector3 lift = (cos(viewYaw + 180), sin(viewYaw + 180), 0) * LABEL_LIFT;
		double  yaw  = viewYaw + 180;

		wr_BB.MoveBillboard(mSheetPlate, centre);
		wr_BB.ResizeBillboard(mSheetPlate, sw, sh);
		wr_BB.OrientBillboard(mSheetPlate, yaw, tilt, wr_BB.BBF_FIXED);

		// Exactly over the plate. Not oversized the way a card's hit quad is
		// -- a card wants forgiving edges, but this one sits in the middle of
		// the ring and any margin it gains is margin the nearest cards lose.
		if (mSheetHit != 0)
		{
			wr_BB.MoveBillboard(mSheetHit, centre);
			wr_BB.ResizeBillboard(mSheetHit, sw, sh);
			wr_BB.OrientBillboard(mSheetHit, yaw, tilt, wr_BB.BBF_FIXED);
		}

		double top = sh * 0.5;

		wr_BB.MoveBillboard(mSheetAccent, centre + lift + (0, 0, top - sh * 0.03));
		wr_BB.ResizeBillboard(mSheetAccent, sw * 0.94, shFull * 0.025);
		wr_BB.OrientBillboard(mSheetAccent, yaw, tilt, wr_BB.BBF_FIXED);

		double titleH = shFull * SHEET_TITLE_FRAC;
		wr_BB.MoveBillboard(mSheetTitle, centre + lift + (0, 0, top - shFull * 0.10));
		wr_BB.ResizeBillboard(mSheetTitle, sw * 0.9, titleH);
		wr_BB.OrientBillboard(mSheetTitle, yaw, tilt, wr_BB.BBF_FIXED);

		// RSQ GL: the accent becomes a filled band behind the name, the name's shadow just below and right of it
		if (mGL)
		{
			wr_BB.MoveBillboard(mSheetAccent, centre + lift * 0.3 + (0, 0, top - shFull * 0.10));   // behind the name (the translucent sort goes by distance)
			wr_BB.ResizeBillboard(mSheetAccent, sw * 0.94, titleH * 1.6);
			if (mGLSheetShadow)
			{
				Vector3 sRight = (cos(yaw - 90), sin(yaw - 90), 0);
				wr_BB.MoveBillboard(mGLSheetShadow, centre + lift * 0.65 + sRight * (titleH * 0.06) + (0, 0, top - shFull * 0.10 - titleH * 0.08));
				wr_BB.ResizeBillboard(mGLSheetShadow, sw * 0.9, titleH);
				wr_BB.OrientBillboard(mGLSheetShadow, yaw, tilt, wr_BB.BBF_FIXED);
			}
		}

		// Rows march down from under the title on a fixed pitch. A pitch, not a
		// division of the remaining space: the row height then does not change
		// when a row is added, which is what keeps the sheet readable as the
		// real thing grows past seven rows.
		// Measured against shFull, NOT the shrunk plate -- otherwise shortening
		// the sheet would shrink the text with it, which is the one thing the
		// growth comments on SHEET_H_CARDS were careful never to do.
		double rowH = shFull * SHEET_ROW_FRAC;
		double y    = top - shFull * SHEET_ROWS_TOP;

		for (int i = 0; i < mSheetRows.Size(); ++i)
		{
			wr_BB.MoveBillboard(mSheetRows[i], centre + lift + (0, 0, y));
			wr_BB.ResizeBillboard(mSheetRows[i], sw * 0.86, rowH);
			wr_BB.OrientBillboard(mSheetRows[i], yaw, tilt, wr_BB.BBF_FIXED);
			y -= rowH * SHEET_ROW_PITCH;
		}

		// The gauges sit under the rows, full width, spaced like two more rows.
		for (int i = 0; i < mSheetBars.Size(); ++i)
		{
			wr_BB.MoveBillboard(mSheetBars[i], centre + lift + (0, 0, y));
			wr_BB.ResizeBillboard(mSheetBars[i], sw * 0.86, shFull * 0.028);
			wr_BB.OrientBillboard(mSheetBars[i], yaw, tilt, wr_BB.BBF_FIXED);
			y -= rowH * SHEET_ROW_PITCH;
		}
	}

	// REBUILD IN PLACE, for a page change. Everything openRig does after it
	// has decided which hand it is on -- the ring is already open and stays
	// open, it is only its CONTENTS that change.
	//
	// clearPanels(), NOT destroyPanels(). destroyPanels ends by CLOSING the
	// rig, and this restored none of it, so every page press killed the ring
	// for the rest of the session. mOpen went false, WorldTick early-returns
	// on !mOpen before layout(), and the cards spawned four lines below were
	// therefore never positioned and never removed: mClosingTics stayed 0 so
	// no deferred sweep ever came for them, and the next openRig cleared
	// mIds/mLabels without RemoveBillboard and dropped the handles for good. A
	// full card set plus data sheet, stranded at the map origin, permanently
	// -- and with it the laser dropped, the sticks handed back and bullet time
	// switched off, mid-choice. Both callers were affected, this one and
	// commitModel(), whose own comment says it stays open on purpose.
	//
	// SPLIT INTO TEARDOWN AND CLOSE rather than putting the open state back
	// afterwards. A page change frees exactly the billboards and re-spawns
	// them; it takes nothing from the player and so has nothing to hand back.
	// Restoring afterwards was the other option and it is strictly worse: it
	// means duplicating -- and then keeping in step with -- everything openRig
	// sets, in order to undo four calls this never needed to make.
	//
	// No grow animation here on purpose. openRig eases its groups in from zero
	// because the ring is arriving; a page flip is a ring that is already in
	// the air changing what it holds, and re-growing it from nothing would
	// read as a close and a reopen. A fresh group is settled at 1.0 by
	// default (FBillboardGroup in g_levellocals.h: from/to 1.0, durTics 0), so
	// the new cards simply appear where layout() puts them on the next tic.
	private void rebuildPage(PlayerPawn pmo)
	{
		clearPanels();

		resetOwnIcons();   // RSQ 11-05: the own-icon cache, resolved again once for this page
		gatherWeapons(pmo);
		// RSQ KEEP OUT OF WALLS: a ring of a different size (the slots, or one slot's guns) is fitted again, from where
		// the ring would stand with no walls, before its cards are made
		if (mHaveAnchor) fitToWalls(pmo, true);
		mCardMul.Clear();   // the picked-card sizes belonged to the old cards

		spawnPanels();
		spawnCardModels(pmo);
		buildSheet();
		buildStars();

		// Whatever was under the laser belonged to the old page.
		mHovered   = 0;
		mOffHit    = 0;
		mHoverTics = 0;
	}

	// Every billboard and every group, gone. Split out of closeRig because the
	// collapse animation needs a second, later place to call it from -- and
	// because a half-freed ring is the one state nothing else here can handle.
	//
	// THE TEARDOWN HALF. Billboards, groups, card props and the arrays indexed
	// alongside them -- and nothing that belongs to the PLAYER. Safe to call
	// while the rig stays open, which is the entire reason it is split out of
	// destroyPanels: see rebuildPage.
	private void clearPanels()
	{
		glClear();   // RSQ GL
		webClose(); webDecorClear(false); webDecorClear(true);   // RSQ HOLSTER WEB
		clearSheet();
		clearStars();
		clearCompare();

		for (int i = 0; i < mIds.Size(); ++i)
		{
			if (mIds[i]) wr_BB.RemoveBillboard(mIds[i]);
		}
		for (int i = 0; i < mPlates.Size(); ++i)
		{
			if (mPlates[i]) wr_BB.RemoveBillboard(mPlates[i]);
		}
		for (int i = 0; i < mLabels.Size(); ++i)
		{
			if (mLabels[i]) wr_BB.RemoveBillboard(mLabels[i]);
		}
		for (int i = 0; i < mIcons.Size(); ++i)
		{
			if (mIcons[i]) wr_BB.RemoveBillboard(mIcons[i]);
		}
		for (int i = 0; i < mAmmos.Size(); ++i)
		{
			if (mAmmos[i]) wr_BB.RemoveBillboard(mAmmos[i]);
		}
		for (int i = 0; i < mAccents.Size(); ++i)
		{
			if (mAccents[i]) wr_BB.RemoveBillboard(mAccents[i]);
		}
		for (int i = 0; i < mGauges.Size(); ++i)
		{
			if (mGauges[i]) wr_BB.RemoveBillboard(mGauges[i]);
		}
		for (int i = 0; i < mFaces.Size(); ++i)
		{
			if (mFaces[i]) wr_BB.RemoveBillboard(mFaces[i]);
		}
		for (int i = 0; i < mMarks.Size(); ++i)
		{
			if (mMarks[i]) wr_BB.RemoveBillboard(mMarks[i]);
		}
		for (int i = 0; i < mLockMarks.Size(); ++i)
		{
			if (mLockMarks[i]) wr_BB.RemoveBillboard(mLockMarks[i]);
		}
		for (int i = 0; i < mStackBadges.Size(); ++i)
		{
			if (mStackBadges[i]) wr_BB.RemoveBillboard(mStackBadges[i]);
		}
		for (int i = 0; i < mShadows.Size(); ++i)
		{
			if (mShadows[i]) wr_BB.RemoveBillboard(mShadows[i]);
		}
		for (int i = 0; i < mSlotNums.Size(); ++i)
		{
			if (mSlotNums[i]) wr_BB.RemoveBillboard(mSlotNums[i]);
		}

		// Groups LAST, and not optional. A member left pointing at a dead group
		// silently snaps back to full size, so releasing them is the correct way
		// to end a group's life rather than tidy-up nobody would miss.
		for (int i = 0; i < mGroups.Size(); ++i)
		{
			if (mGroups[i]) wr_BB.RemoveBillboardGroup(mGroups[i]);
		}
		mMarks.Clear();
		mLockMarks.Clear();
		mStackBadges.Clear();
		mShadows.Clear();
		mSlotNums.Clear();
		mGroups.Clear();

		// THE CARD PROPS, which releaseDecor() used to be the only caller for
		// -- and releaseDecor belongs to the close, not to the teardown, so it
		// is not on this path any more. spawnCardModels() does clear them
		// itself, but only after its weapons-page check, so flipping to the
		// inventory or model page returned before ever reaching that line and
		// left a full set of weapon actors standing in the old ring's
		// positions.
		clearCardModels();

		collapseSlot();

		mIds.Clear();
		mPlates.Clear();
		mLabels.Clear();
		mIcons.Clear();
		mAmmos.Clear();
		mAccents.Clear();
		mGauges.Clear();
		mFaces.Clear();
		mCardX.Clear(); mCardY.Clear(); mCardZ.Clear();
		mMarks.Clear();
		mLockMarks.Clear();
		mStackBadges.Clear();
		mShadows.Clear();
		mSlotNums.Clear();
		mBaseColor.Clear();
		mIconW.Clear();
		mIconH.Clear();
		mLabelH.Clear();
		mAmmoW.Clear();
		mTypes.Clear();
		mCardLabel.Clear();
		mCardSlots.Clear();
		mCardColor.Clear();
		mSlotCount.Clear();
		mSlotAllDry.Clear();
		mCardRole.Clear();

		// Hover state goes with the teardown rather than with the close: it
		// names a card that no longer exists either way, and a page change has
		// just as little business keeping it as a close does.
		mTouching  = false;
		mHovered   = 0;
		mOffHit    = 0;
		mDwellTics = 0;
	}

	// THE TEARDOWN AND THE CLOSE. Everything the ring took from the player is
	// handed back here and only here -- which is what makes clearPanels() safe
	// to call on its own, and what made calling THIS from rebuildPage a bug.
	private void destroyPanels()
	{
		clearPanels();

		engineLaser(false);
		wr_VR.SuppressVRInput(false);
		bulletTime(false);
		releaseDecor();

		mOpen      = false;
		tellOpen();         // (wr_ring_open.zs: RSQ Melee is told)
		mOpenTics  = 0;
		mSlotOpen  = 0;     // RSQ GROUP BY SLOT
		mWallK     = 1.0;   // RSQ KEEP OUT OF WALLS: a closed ring is full size (the inspect card reads the same sizes)
	}

	// THE RIG NO LONGER TOUCHES THE HELD WEAPON AT ALL.
	//
	// It used to shrink it to half while the ring was up, to get the gun out of
	// the way of the hand being used as a cursor and to mark the mode. Neither
	// is needed: the ring floats a metre out in front, so the gun is not in the
	// way of anything, and the ring itself is a perfectly clear statement that
	// the rig is open.
	//
	// It also carried the worst bug in the mod. psp.scale belongs to the
	// psprite LAYER, and SetPsprite reuses that layer rather than building a
	// new one, so a scale applied by the rig survived the weapon changing
	// underneath it -- and every commit compounded it. Half, quarter, eighth.
	//
	// Gone with it: mSavedScale, mHaveSavedScale, the capture guard, the
	// per-tic re-assert, the restore on all three close paths, and
	// wr_weaponshrink. Nothing in the rig writes to a psprite any more.

	// Nothing else clears the suppression flag, and a stuck one is a player who
	// cannot turn with nothing to blame -- so it is released on every way out of
	// a level, not just the tidy one. That last claim only became TRUE with
	// OnUnregister, below. WorldUnloaded and PlayerDied are both TIDY ways out
	// and between them they were the whole of it, so a savegame load or a quit
	// to title took this handler down with the flag still set and left no path
	// behind that could ever clear it again.
	// Set before ANY handler's WorldLoaded runs, which is the only moment it can
	// matter.
	//
	// BulletTimeX reads bt_adrenaline_unlimited exactly once, in its own
	// WorldLoaded, and caches it. Flipping the cvar when the wheel opens is
	// therefore a no-op -- it was read minutes ago. Adrenaline is a countdown, so
	// without this the world speeds back up underneath you mid-choice.
	//
	// The cost, stated plainly: bullet time you start yourself with its own key
	// becomes unlimited too. There is no way to scope it tighter without holding
	// a reference to the BulletTime class, and that would make BulletTimeX a hard
	// dependency of this wheel -- it would not compile without it.
	override void OnRegister()
	{
		// -1 sentinels. An int field starts at 0, which is card 0 for
		// mExpanded and shape slot 0 for mShapeSlot -- and this handler is
		// rebuilt on every map, so without this the first open of each map
		// treated card 0 as an open fan's parent, and a death or exit before
		// the first open called RemoveShape(0) on somebody else's shape.
		mExpanded  = -1;
		mShapeSlot = -1;

		// (2026-11-16, owner: "Remove it") This set Bullet Time X's bt_adrenaline_unlimited to 1 on every level load while
		// Slow Time While Open was on. The Wheel has not driven that mod since it moved to RSQ SlowMo, so it no longer
		// touches another mod's setting. Untested on the rig.
	}

	// THE ONLY TEARDOWN HOOK THAT FIRES ON EVERY PATH.
	//
	// WorldUnloaded is a NORMAL LEVEL EXIT and nothing else (g_level.cpp:827,
	// per-level, on the way to the next map). Load a savegame, start a new
	// game or quit to title and G_InitNew fires the STATIC manager's unload
	// instead (g_level.cpp:579) -- and this is a LEVEL handler, so it is not
	// on that list. It was simply destroyed with mOpen still true and not one
	// line of any close ever ran.
	//
	// What that left set is GLOBAL and the engine never resets it. Both flags
	// are script-owned with no other caller anywhere in the tree --
	// SuppressVRInput is VR_SetScriptInputSuppressed (vmthunks.cpp:5411) and
	// ForceVRLaser is VR_SetScriptLaserForced (vmthunks.cpp:5467) -- so
	// nothing was ever going to hand them back. Three keystrokes to reach:
	// open the rig, Esc, Load Game. The pause menu freezes WorldTick, so the
	// idle-close cannot expire out of it either.
	//
	// OnUnregister runs on all of it, because it hangs off the handler's own
	// destruction rather than off any world event: ClearLevelData reaches
	// localEventManager->Shutdown() (p_setup.cpp:406), which Destroy()s every
	// handler it holds (events.cpp:638) -> DStaticEventHandler::OnDestroy
	// (events.cpp:2397) -> UnregisterHandler -> OnUnregister (events.cpp:348).
	//
	// UNCONDITIONAL, and deliberately not closeRig(). By the time this runs
	// the handler is being destroyed: there is no next tic for a fold-away to
	// be finished on, no reason to play a close sound at a player who has
	// already left, and no state here worth trusting. So the two engine flags
	// are written straight, BEFORE anything else, rather than through
	// engineLaser() -- which is reached only from paths that assume a live rig
	// -- and the input is therefore back in the player's hands even if
	// something below this line were to fail. destroyPanels() then does the
	// rest exactly as a hard close does, and every part of it is already safe
	// on a rig that was never open: each loop tests its handle, every array is
	// Cleared rather than indexed, bulletTime() answers to mBtOn so it flips
	// nothing it did not start, and releaseDecor() hands back only what its
	// own flags say was taken.
	//
	// The one part of that which is not fully in this mod's hands is bullet
	// time, because it is a netevent to another mod rather than a flag we own
	// -- SendNetworkEvent refuses outright once gamestate has left GS_LEVEL
	// (events.cpp:382), so on some exits the toggle simply does not go. That
	// is the same bet the existing level-exit path has always made from
	// WorldUnloaded, and it is the right way round: an undelivered "turn it
	// off" costs a mod whose own state is being torn down anyway, where a
	// stuck suppression flag costs the player their sticks with nothing on
	// screen to blame -- which is why the two engine flags above go first and
	// directly, and do not depend on any of this.
	override void OnUnregister()
	{
		wr_VR.ForceVRLaser(false, -1);
		wr_VR.SetVRLaserRange(0);
		wr_VR.SuppressVRInput(false);

		// mBtOn IS CLEARED BEFORE destroyPanels, AND THAT ORDER IS THE POINT.
		//
		// destroyPanels calls bulletTime(false), which sends the bt_activate
		// netevent. On the exits this override exists for -- load game, new
		// game, quit to title -- gamestate has NOT left GS_LEVEL while the menu
		// is up, so events.cpp:381-383 does not refuse it and the DEM_NETEVENT
		// really is written to the net buffer. Nothing clears that buffer on a
		// level change (the only Net_ClearBuffers is d_main.cpp:1830, the
		// D_DoomLoop restart), and d_net.cpp:3142-3151 dispatches the queued
		// command through `primaryLevel->localEventManager->Console(...)` --
		// resolving primaryLevel at CONSUMPTION time, which by then is the
		// newly loaded level.
		//
		// bt_activate is a TOGGLE with nothing to read back. So the restored
		// save, whose bullet-time state was just rebuilt as off, would receive
		// an unmatched toggle and start in permanent slow motion -- the same
		// stuck-global-state failure this change set fixed in bulletTime()
		// itself, reintroduced one function over.
		//
		// Clearing the record first makes bulletTime's own
		// `if (on == mBtOn) return;` guard fire, so nothing is queued at all.
		// The normal map-change path is unaffected: WorldUnloaded already ran
		// closeRig into a world whose bullet-time state genuinely carried over
		// and genuinely needed cancelling.
		mBtOn = false;

		destroyPanels();
	}

	// HARD, on both, and the mHardClose flag is the whole of it.
	//
	// A soft close sets mClosingTics and defers every RemoveBillboard to a
	// WorldTick -- and neither of these has one coming. Zero tics pass between
	// WorldUnloaded and this handler being destroyed, and nothing sweeps the
	// leftovers: ClearLevelData never touches Billboards, and the only
	// Billboards.Clear() in the tree is the bb_clear debug ccmd (p_tick.cpp:329).
	// So the entire card set survived into the NEXT map, at the previous map's
	// coordinates and at FULL size: the new map restarts maptime against a
	// large startTic, so BillboardGroupScale reads the collapse animation from
	// before its start and returns `from`, which closeRig's fold-away had just
	// set to 1.0.
	//
	// PlayerDied has the same shape and the same fix. WorldTick's own death
	// path (the PST_LIVE check) already closes hard for exactly this reason --
	// "dying is not a moment for an animation" -- so this is the two remaining
	// paths agreeing with it rather than a new rule.
	override void WorldUnloaded(WorldEvent e) { mHardClose = true; closeRig(); mHardClose = false; wr_VR.SuppressVRInput(false); }
	override void PlayerDied(PlayerEvent e)  { mHardClose = true; closeRig(); mHardClose = false; wr_VR.SuppressVRInput(false); }

	// Open on level start while iterating, so testing a change is one launch
	// instead of a launch and a keypress. Off for everyone else.
	//
	// Armed here, fired from WorldTick rather than opened here directly:
	// WorldLoaded can land before the pawn counts as PST_LIVE, and openRig bails
	// on that -- which looks exactly like the rig being broken.
	override void WorldLoaded(WorldEvent e)
	{
		// Cleared BEFORE migrateConfig and read AFTER it, and the order is
		// load-bearing both ways. migrateConfig WRITES wr_autoopen in gen 20,
		// so reading first would auto-open once more on the very load that
		// turned it off. And a cvar write that fails takes the rest of this
		// function with it -- which is why the clear comes first, so a
		// migration that dies leaves the flag at "do nothing" rather than at
		// whatever it happened to hold.
		mWantAutoOpen = false;
		migrateConfig();
		mWantAutoOpen = cvBool("wr_autoopen", false);
	}

	// Geometry generation. Bump this whenever the numbers below change and every
	// existing config picks them up once, automatically.
	const CFG_VERSION = 33;

	private void migrateConfig()
	{
		// RSQ (owner 2026-10-31: "we want settings to save for wheel"). The stamp is read and written through
		// FindCVar, the local value the config file saves. CVar.GetCVar with a player wrote a per-player copy that
		// QuestZDoom never saves: the stamp stayed 0, every generation re-ran on every launch, and nothing it
		// wrote was kept. Generations 16..24 never reached a QuestZDoom config, and today's defaults already
		// hold what they set, so a config without the stamp is only stamped: the player's own values stay.
		// A future generation goes here, written with setCv (FindCVar) and guarded by `from < N`.
		let stamp = RSQWR_CvKeep.Find("wr_cfgver");
		if (stamp == null || stamp.GetInt() >= CFG_VERSION) return;
		int from = stamp.GetInt();
		// Gen 25 (owner 2026-10-31: "off by default"): the Wheel's own wrist card off; RSQ_GunCards has the watch card.
		if (from < 25) setCv("wr_watch", 0);
		// Gen 26 (owner's headset 2026-11-02: "the whole thing changes size when i hover over a weapon it's very
		// jarring"): the hover halo's breathing off, and the hovered card's grow down to a steady 6% (it breathed
		// 1.0x-1.2x). Saved configs held the old values, so the new defaults alone would not reach them.
		if (from < 26) { setCv("wr_breathe", 0); setCv("wr_pulse", 0.06); }
		// Gen 27 (owner 2026-11-03: "there is an animated square that runs around the cards, I'd like that out";
		// "the comparison card is nice, but not needed"): Edge Sweep off, and the comparison card off on both
		// routes (two hands on two cards, and a floor gun against the one in hand).
		if (from < 27) { setCv("wr_edge_sweep", 0); setCv("wr_twohand_compare", 0); setCv("wr_inspect_delta", 0); }
		// Gen 28 (owner 2026-11-06: "the nice font"): the ring's text in JFO. A config still on the old default (Ermac's
		// digits with DoomFont words) moves to JFO; a font set the player picked otherwise stays.
		if (from < 28)
		{
			let fs = RSQWR_CvKeep.Find("wr_fontset");
			if (fs && fs.GetString() ~== "Ermac") fs.SetString("JFO");
		}
		// Gen 29 (owner's headset 2026-11-09: "my weapon wheel is unreadable, why? we have all these fonts to pick from"):
		// JFO's letters average into slabs at the ring's size in the headset; the text moves to RSQ Score's "SCORE:"
		// font (font set Score, tools/gen_score_font.py). A config on JFO or the older default moves; another pick stays.
		if (from < 29)
		{
			let fs = RSQWR_CvKeep.Find("wr_fontset");
			if (fs && (fs.GetString() ~== "JFO" || fs.GetString() ~== "Ermac")) fs.SetString("Score");
		}
		// Gen 30 (11-10, one key): Opens On lost "Whichever key you press" (-1), which with the one key always opened on
		// the main hand. A config on it (or any value but 1) moves to Main hand: what it already did, now named.
		if (from < 30)
		{
			let oh = RSQWR_CvKeep.Find("wr_toggle_prefer_hand");
			if (oh && oh.GetInt() != 1) oh.SetInt(0);
		}
		// Gen 31 (owner 11-11 23:56: "change default option to not group cards past a certain point"): Flat Ring Up To
		// 10 (the old default) becomes 99, so every weapon keeps its own card; a number the player chose stays.
		if (from < 31)
		{
			let sm = RSQWR_CvKeep.Find("wr_subcards_max");
			if (sm && sm.GetInt() == 10) sm.SetInt(99);
		}
		// Gen 32 (owner 2026-11-17 08:35: three choices for how weapons go round the wheel, wr_ring_layout): Group by Slot
		// (wr_group_slots) is retired. Its On (the default) is Always Group, the new default: nothing to move. A config with
		// it Off moves to what that ring did: Flat Ring Up To at 99 (gen 31's "every weapon its own card") is Every Weapon
		// Its Own Card, any other number is Group When Crowded at that number. Then a Flat Ring Up To of 99 goes back to
		// 10, the limit Group When Crowded starts at (99 only stood in for the choice that is its own row now).
		if (from < 32)
		{
			let gs = RSQWR_CvKeep.Find("wr_group_slots");
			let sm = RSQWR_CvKeep.Find("wr_subcards_max");
			let rl = RSQWR_CvKeep.Find("wr_ring_layout");
			if (gs && rl && !gs.GetBool())
				rl.SetInt((sm == null || sm.GetInt() >= 99) ? LAYOUT_OWN : LAYOUT_CROWDED);
			if (sm && sm.GetInt() == 99) sm.SetInt(10);
		}
		// Gen 33 (owner 2026-11-27: one Time While Open row, wr_time): Slow Time (wr_bullettime), Freeze Time (wr_freeze)
		// and Freeze Without SlowMo (wr_own_freeze) are retired. A config moves to what its three switches did on this
		// load order: Freeze Time on is Frozen; else with RSQ SlowMo loaded, Slow Time on is Slow and off is Normal; else
		// (no SlowMo) Freeze Without SlowMo on is Frozen and off is Normal.
		if (from < 33)
		{
			let fz = RSQWR_CvKeep.Find("wr_freeze");
			let bt = RSQWR_CvKeep.Find("wr_bullettime");
			let own = RSQWR_CvKeep.Find("wr_own_freeze");
			let tm = RSQWR_CvKeep.Find("wr_time");
			if (tm)
			{
				bool hasSlow = RSQWR_Lookup.Find("RSQSM_Service").Next() != null;
				int t = TIME_NORMAL;
				if (fz == null || fz.GetBool()) t = TIME_FROZEN;
				else if (hasSlow) t = (bt == null || bt.GetBool()) ? TIME_SLOW : TIME_NORMAL;
				else if (own && own.GetBool()) t = TIME_FROZEN;
				tm.SetInt(t);
			}
		}
		stamp.SetInt(CFG_VERSION);
	}

	private static void setCv(Name name, double value)
	{
		let c = RSQWR_CvKeep.Find(name);
		if (c != null) c.SetFloat(value);
	}

	// Reads a user cvar, falling back rather than aborting. GetCVar returns null
	// for anything the config has never seen, and GetFloat on null kills the VM.
	// RSQ: THE LOCAL VALUE. QuestZDoom has no netplay, and on QZD 17.3 a user cvar's per-player
	// copy (CVar.GetCVar with a player) read 0 for a new bool whose local value was 1 (measured:
	// wr_models, "player copy 0 local 1"). FindCVar reads what the menu and console set.
	private static double cv(Name name, double fallback)
	{
		let c = RSQWR_CvKeep.Find(name);
		if (c == null) return fallback;
		return (c.GetRealType() == CVar.CVAR_Bool) ? (c.GetBool() ? 1.0 : 0.0) : c.GetFloat();
	}

	// A bool cvar holds an int, and GetFloat on one returns zero -- which is why
	// wr_autoopen read false no matter what it was set to.
	private static bool cvBool(Name name, bool fallback)
	{
		let c = RSQWR_CvKeep.Find(name);   // RSQ: the local value -- see cv()
		if (c == null) return fallback;
		return (c.GetRealType() == CVar.CVAR_Bool) ? c.GetBool() : (c.GetInt() != 0);
	}


}
