// Gun Bonsai VR: THE SERIES' PLAYER UPGRADES (owner 2026-12-19 01:57 "Series pool", 02:08 "go on 1 - 4"; design/GBOVR_GAMEPLAY.md 8).
// Player upgrades that make another RSQ mod's own system better. Each is offered on a player level-up only while its mod
// answers its service by name (nothing links: without the mod the card never shows), and each works through a hook that mod
// already has, so the mod itself is unchanged. No trees, no pages (the November trees were removed 11-25).
//   Adrenal   (RSQ SlowMo)         every kill adds 4 a level to the adrenaline meter (a kill gives 12 of its own)
//   Battery   (RSQ Flash and Flare) the flashlight's battery gains 1% a level every 5 s, the light on or off (Flash and
//             Flare refills it only while it is off)
//   Armorer  (RSQ Gun Cards, Weapon Condition on) the guns in your hands mend 2 condition a level every 20 s
// Play scope, deterministic (game tics and kills only): the same on every machine.

class RSQGB_Series play
{
	static Service Svc(String n)
	{
		let it = ServiceIterator.Find(n);
		Service s;
		while (s = it.Next()) if (s.GetClassName() == n) return s;
		return null;
	}
	static bool CvOn(String n, bool d) { let c = CVar.FindCVar(n); return c ? c.GetInt() != 0 : d; }
	// the working level of a player's card (the service's "perk"): 0 unless Expanded Gun Bonsai is on and the card is taken and on
	static int Perk(PlayerPawn p, String shortName)
	{
		if (!p || !p.player || !RSQGB_Growth.Expanded()) return 0;
		let st = TFLV_PerPlayerStats.GetStatsFor(p);
		if (!st || !st.upgrades) return 0;
		String cls = "RSQGB_Upgrade_" .. shortName;
		for (uint i = 0; i < st.upgrades.upgrades.Size(); ++i)
		{
			let u = st.upgrades.upgrades[i];
			String cn = u.GetClassName();
			if (cn ~== cls) return u.enabled ? int(u.level) : 0;
		}
		return 0;
	}
}

// every series card: offered only with Expanded Gun Bonsai on and its own mod's test passed; acts only while it is on
class RSQGB_SeriesUpgrade : TFLV_Upgrade_BaseUpgrade
{
	const MAX_LEVELS = 5;
	virtual bool ModReady(TFLV_PerPlayerStats stats) { return true; }
	override bool IsSuitableForPlayer(TFLV_PerPlayerStats stats)
	{
		return RSQGB_Growth.Expanded() && max_level < MAX_LEVELS && ModReady(stats);
	}
	static bool On() { return RSQGB_Growth.Expanded(); }
}

// THE CARDS' SIZES (2026-12-19, design/ECONOMY.md 5 and 5.1, owner: "Full purchase"): one player level is worth one kiosk
// purchase (a Rare at Red: +40% on one gun and its effect), and a card works on every gun for the rest of the run, so a
// level is about +10 to 15% of your power in its domain, or opens something a legendary cannot. Before, most were a
// fraction of that (Steady Eye +1% crit under a 40% cap, Prospector +10% of gold that bought nothing).
class RSQGB_Upgrade_Adrenal : RSQGB_SeriesUpgrade
{
	const PER_LEVEL = 6;   // was 4; and RSQ SlowMo's wrist burst costs 5 less a level (SlowMo reads "perk" Adrenal)
	override bool ModReady(TFLV_PerPlayerStats stats)
	{
		return RSQGB_Series.Svc("RSQSM_Service") && RSQGB_Series.CvOn("rsqsm_adrenaline", false);
	}
	override void OnKill(PlayerPawn pawn, Actor shot, Actor target)
	{
		if (!On() || !pawn || !target || !target.bISMONSTER || target.bFRIENDLY || TFLV_Util.IsDyingBody(target)) return;
		let s = RSQGB_Series.Svc("RSQSM_Service");
		if (s) s.GetInt("adrenaline.add", "", level * PER_LEVEL, 0, pawn);
	}
	override void GetTooltipFields(Dictionary fields, uint level) { fields.insert("bonus", "+" .. (level * PER_LEVEL)); fields.insert("burst", "-" .. (level * 5)); }
}

class RSQGB_Upgrade_Battery : RSQGB_SeriesUpgrade
{
	const EVERY = 175;      // 5 s
	const PER_LEVEL = 0.01; // a full battery's share, a level
	override bool ModReady(TFLV_PerPlayerStats stats)
	{
		let s = RSQGB_Series.Svc("RSQFF_TorchService");
		return s && stats && stats.owner && stats.owner.player && s.GetInt("battery", "", stats.owner.PlayerNumber(), 0, null) >= 0;
	}
	override void Tick(Actor owner)
	{
		if (!On() || !owner || !owner.player || owner.Level.maptime % EVERY != 0) return;
		let s = RSQGB_Series.Svc("RSQFF_TorchService");
		if (!s) return;
		int pn = owner.PlayerNumber();
		if (s.GetInt("battery", "", pn, 0, null) >= 1000) return;
		s.GetInt("battery.add", "", pn, self.level * PER_LEVEL, null);
	}
	override void GetTooltipFields(Dictionary fields, uint level) { fields.insert("rate", String.Format("%d%%", level)); }
}

class RSQGB_Upgrade_Armorer : RSQGB_SeriesUpgrade
{
	const EVERY = 700;      // 20 s
	const PER_LEVEL = 2;    // condition points (a gun is 0-100)
	override bool ModReady(TFLV_PerPlayerStats stats)
	{
		let s = RSQGB_Series.Svc("RSQGC_Service");
		return s && s.GetInt("cnd.on", "", 0, 0, null) == 1;
	}
	override void Tick(Actor owner)
	{
		if (!On() || !owner || !owner.player || owner.Level.maptime % EVERY != 0) return;
		let s = RSQGB_Series.Svc("RSQGC_Service");
		if (!s || s.GetInt("cnd.on", "", 0, 0, null) != 1) return;
		s.GetInt("cnd.repair", "Gun Bonsai VR's Armorer", self.level * PER_LEVEL, 0, owner);
	}
	override void GetTooltipFields(Dictionary fields, uint level) { fields.insert("mend", "+" .. (level * PER_LEVEL)); }
}

// ---- THE SECOND BATCH (owner 2026-12-19 02:55 "go on the next cards, and go on ammo belt") ----------------------------
// Each needs Expanded Gun Bonsai. The ones another mod reads ask Gun Bonsai VR for their level by name ("perk"), so that mod
// changes nothing for a player who did not opt in (0).
//   Steady Eye  (RSQ Score)         +1 in 100 crit chance a level (Score reads "perk" SteadyEye)
//   Prospector  (RSQ Score)         +10% a level on gold banked (Score reads "perk" Prospector; gold only from special kills)
//   Heavy Hands (RSQ Melee)         your Melee-type damage x1.1 a level (here, on Gun Bonsai's own damage hook: Melee unchanged)
//   Hang Time   (RSQ Grapple + SlowMo) each grapple kick's slow motion 0.2 s longer a level (Grapple reads "perk" HangTime)
//   Grenade Belt (RSQ Grenade)      +1 grenade carried a level (RSQGN_Ammo's cap, here)
//   Long Arm    (RSQ Distance Grab) reach +15% a level (Distance Grab reads "perk" LongArm)
//   Ammo Belt   (any)               every reserve ammo cap +20% a level (here): reserves only, never a magazine

class RSQGB_Upgrade_SteadyEye : RSQGB_SeriesUpgrade
{
	override bool ModReady(TFLV_PerPlayerStats stats) { return RSQGB_Series.Svc("RS_ScoreService") != null; }
	override void GetTooltipFields(Dictionary fields, uint level) { fields.insert("bonus", String.Format("+%d%%", level * 4)); }   // Score: +4 chance and +4 cap a level
}

// REGULAR CUSTOMER, the kiosk card (the class keeps its first name, Prospector, so a save's card and RSQ Miniboss's "perk"
// ask still find it). It was +10% gold a level, and gold bought nothing more: one purchase a kiosk. Now RSQ Miniboss's
// kiosk reads its level (kiosk.zs KioskCard): 1 one more gun on offer, 2 LUCKY for 300 gold in place of a Score life, 3 a
// second purchase at twice the price. THREE LEVELS (owner 2026-12-19: "Three levels only"). With a Boss's gold sized by
// tier (RSQ Visual Rewards), this is what gold left over is for.
class RSQGB_Upgrade_Prospector : RSQGB_SeriesUpgrade
{
	override bool ModReady(TFLV_PerPlayerStats stats) { return RSQGB_Series.Svc("RS_ScoreService") && RSQGB_Series.Svc("RSQMB_Service"); }
	override bool IsSuitableForPlayer(TFLV_PerPlayerStats stats) { return RSQGB_Growth.Expanded() && max_level < 3 && ModReady(stats); }
	override void GetTooltipFields(Dictionary fields, uint level)
	{
		static const String STEP[] = { "", "One more gun on offer.", "LUCKY for 300 gold, not a life.", "A second purchase at twice the price." };
		fields.insert("bonus", STEP[clamp(level, 0, 3)]);
	}
}

// HARD HITTER (the class keeps its first name; shown as Heavy Hands until 2026-12-19, the name of an RSQ Melee move too)
class RSQGB_Upgrade_HeavyHands : RSQGB_SeriesUpgrade
{
	const PER_LEVEL = 0.25;   // was 0.10
	override bool ModReady(TFLV_PerPlayerStats stats) { return RSQGB_Series.Svc("RSQML_Service") != null; }
	override double ModifyDamageDealt(Actor pawn, Actor shot, Actor target, double damage, Name attacktype)
	{
		if (!On() || attacktype != 'Melee' || !target || !target.bISMONSTER) return damage;
		return damage * (1.0 + PER_LEVEL * level);
	}
	override void GetTooltipFields(Dictionary fields, uint level) { fields.insert("bonus", String.Format("+%d%%", level * 25)); }
}

class RSQGB_Upgrade_HangTime : RSQGB_SeriesUpgrade
{
	override bool ModReady(TFLV_PerPlayerStats stats) { return RSQGB_Series.Svc("RSQGR_Service") && RSQGB_Series.Svc("RSQSM_Service"); }
	override void GetTooltipFields(Dictionary fields, uint level) { fields.insert("bonus", String.Format("+%.1f s", level * 0.2)); }
}

class RSQGB_Upgrade_LongArm : RSQGB_SeriesUpgrade
{
	override bool ModReady(TFLV_PerPlayerStats stats) { return RSQGB_Series.Svc("RSQDG_ThrowService") != null; }
	override void GetTooltipFields(Dictionary fields, uint level) { fields.insert("bonus", String.Format("+%d%%", level * 15)); }
}

// RAISING AN AMMO CAP, and giving it back. Kept per ammo class: the cap the game itself gives it ("natural": its own, or what
// a backpack or another mod set) and the cap this upgrade last put on it. A cap that changed under us (a backpack picked up)
// is the new natural one. Off (switched off, Expanded Gun Bonsai off, level 0): every cap goes back, and ammo over it with it.
class RSQGB_CapUpgrade : RSQGB_SeriesUpgrade
{
	Array<Name> capCls;
	Array<int> capNat, capSet;
	PlayerPawn capOn;
	virtual bool Wants(Ammo a, PlayerPawn p) { return false; }
	virtual int Extra(int natural) { return 0; }
	int Find(Name c) { for (int i = 0; i < capCls.Size(); i++) if (capCls[i] == c) return i; return -1; }
	static bool HasBackpack(Actor p) { for (let it = p.Inv; it; it = it.Inv) if (it is "BackpackItem") return true; return false; }
	void Apply(PlayerPawn p, bool on)
	{
		if (!p) return;
		if (p != capOn) { capCls.Clear(); capNat.Clear(); capSet.Clear(); capOn = p; }
		bool pack = HasBackpack(p);
		for (let it = p.Inv; it; it = it.Inv)
		{
			let a = Ammo(it);
			if (!a) continue;
			Name cn = a.GetClassName();
			int i = Find(cn);
			if (i < 0)
			{
				if (!on || !Wants(a, p)) continue;
				capCls.Push(cn); capNat.Push(a.MaxAmount); capSet.Push(-1); i = capCls.Size() - 1;
			}
			// changed under us (a backpack, another mod): that is the cap the game gives it now
			if (capSet[i] >= 0 && a.MaxAmount != capSet[i]) capNat[i] = a.MaxAmount;
			let d = GetDefaultByType(a.GetClass());
			if (pack) capNat[i] = max(capNat[i], d.BackpackMaxAmount);
			int want = on ? capNat[i] + Extra(capNat[i]) : capNat[i];
			if (a.MaxAmount != want)
			{
				a.MaxAmount = want;
				if (a.Amount > want) a.Amount = want;
			}
			capSet[i] = on ? want : -1;
		}
	}
	override void Tick(Actor owner)
	{
		if (!owner || !owner.player || owner.Level.maptime % 35 != 11) return;
		Apply(PlayerPawn(owner), On() && level > 0);
	}
	override void OnDeactivate(TFLV_PerPlayerStats stats, TFLV_WeaponInfo info) { if (stats) Apply(PlayerPawn(stats.owner), false); }
	override void OnActivate(TFLV_PerPlayerStats stats, TFLV_WeaponInfo info) { if (stats) Apply(PlayerPawn(stats.owner), On() && level > 0); }
}

class RSQGB_Upgrade_GrenadeBelt : RSQGB_CapUpgrade
{
	override bool ModReady(TFLV_PerPlayerStats stats) { String n = "RSQGN_Ammo"; class<Actor> c = n; return c != null; }
	override bool Wants(Ammo a, PlayerPawn p) { return a.GetClassName() == 'RSQGN_Ammo'; }
	override int Extra(int natural) { return 2 * level; }   // was 1 a level; and a won Boss fight gives a grenade (BossWon)
	override void GetTooltipFields(Dictionary fields, uint level) { fields.insert("bonus", "+" .. (2 * level)); }
	// RSQ Miniboss's won Boss fight (RSQGB_Service "boss.won"): one grenade, with the card taken and on
	static void BossWon(PlayerPawn p)
	{
		String gn = "RSQGN_Ammo";	// by name: a literal would be checked at compile time, and Gun Bonsai VR must load without RSQ Grenade
		class<Inventory> gc = gn;
		if (gc && RSQGB_Series.Perk(p, "GrenadeBelt") > 0) p.GiveInventory(gc, 1);
	}
}

class RSQGB_Upgrade_AmmoBelt : RSQGB_CapUpgrade
{
	const PER_LEVEL = 0.20;
	// NOT OFFERED ANY MORE (2026-12-19, design/ECONOMY.md 5.1): ammo is not scarce (65% of a kill's bits are ammo), so a
	// level of it is not worth a kiosk purchase. One already taken keeps working.
	override bool IsSuitableForPlayer(TFLV_PerPlayerStats stats) { return false; }
	// A RESERVE: ammo a carried weapon uses (either of its two types) that has a backpack amount (a pickup pool). A magazine
	// (BD22's RifleAmmo: backpack amount 0), a counter and the grenades (Grenade Belt's) are left alone.
	override bool Wants(Ammo a, PlayerPawn p)
	{
		if (a.GetClassName() == 'RSQGN_Ammo' || a.MaxAmount <= 1) return false;
		let d = GetDefaultByType(a.GetClass());
		if (d.BackpackAmount <= 0) return false;
		for (let it = p.Inv; it; it = it.Inv)
		{
			let w = Weapon(it);
			if (w && (w.AmmoType1 == a.GetClass() || w.AmmoType2 == a.GetClass())) return true;
		}
		return false;
	}
	override int Extra(int natural) { return int(natural * PER_LEVEL * level + 0.5); }
	override void GetTooltipFields(Dictionary fields, uint level) { fields.insert("bonus", String.Format("+%d%%", level * 20)); }
}
