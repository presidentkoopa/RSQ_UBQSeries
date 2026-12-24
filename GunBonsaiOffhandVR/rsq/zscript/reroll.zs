// RE-ROLL ONE UPGRADE (owner 2026-12-23 12:50: "you can re-roll your GBOVR stats for a price"). RSQ Arcade Systems' gun kiosk asks for it by name,
// through RSQGB_Service (service.zs); the gold is the kiosk's business. ONE upgrade of a gun goes, the rest stay, and one of three others takes its
// place at the level it had. The gun's own level and XP are not touched.
//
//   GetString "reroll.offer"  objectArg the gun: the three waiting to be picked, "Name:level:Class|Name:level:Class|...", "" none waiting
//   GetInt    "reroll.count"  objectArg the gun, intArg the route: how many upgrades of it were sold on that route
//   GetInt    "reroll.take"   (play) objectArg the gun, stringArg the upgrade's class, intArg the route: takes that one off and draws the three.
//                             Answers how many there are to pick from; 0: nothing was done (no such upgrade, or nothing else fits the gun)
//   GetInt    "reroll.pick"   (play) objectArg the gun, stringArg one of the three's class: it goes on. Answers its level, 0: not one of them
//
// The three that wait, and the count, are kept on Gun Bonsai's own record of the gun (TFLV_WeaponInfo rsqOffer, rsqOfferLevel, rsqRolls, rsqRollRoute):
// that record is carried from map to map and in every save, so what was paid for is never lost.
class RSQGB_Reroll play
{
	const CHOICES = 3;

	// is an arcade route on? RSQ Arcade Systems answers; without it, no
	static bool OnRoute()
	{
		let it = ServiceIterator.Find("RSQAS_RouteService");
		Service s = it ? it.Next() : null;
		return s && s.GetInt("route") == 1;
	}
	// NO RESPEC ON A ROUTE (rsq_gb_route_respec, on): there the kiosk sells what Respec gives away
	static bool Refused(PlayerPawn pawn)
	{
		if (rsq_gb_route_respec == 0 || !OnRoute()) return false;
		pawn.A_Print("RESPEC: not on an arcade route");
		return true;
	}

	static int IndexOf(TFLV_Upgrade_UpgradeBag bag, String cls)
	{
		for (int i = 0; i < bag.upgrades.Size(); i++) if (bag.upgrades[i] && bag.upgrades[i].GetClassName() == cls) return i;
		return -1;
	}

	// would this gun take `lv` levels of that upgrade, one after another, as Gun Bonsai would offer them? Each level is tried on the bag and taken off
	// again; nothing is switched on, so nothing happens to the gun.
	static bool Fits(TFLV_WeaponInfo info, TFLV_Upgrade_BaseUpgrade u, uint lv)
	{
		let bag = info.upgrades;
		if (!u.IsSuitableForWeapon(info)) return false;
		if (lv < 2) return true;
		String cls = u.GetClassName();
		int at = IndexOf(bag, cls);
		uint was = 0;
		if (at < 0)
		{
			let t = TFLV_Upgrade_BaseUpgrade(new(cls));
			t.level = t.max_level = 1; t.enabled = false;
			at = bag.upgrades.Size();
			bag.upgrades.Push(t); bag.rsqTune.Push(1);
		}
		else { was = bag.rsqTune[at]; bag.rsqTune[at] = was + 1; }
		bool ok = true;
		for (uint k = 1; k < lv && ok; k++) { ok = u.IsSuitableForWeapon(info); bag.rsqTune[at] = bag.rsqTune[at] + 1; }
		if (was) bag.rsqTune[at] = was;
		else { bag.upgrades.Delete(at); bag.rsqTune.Delete(at); }
		return ok;
	}

	static int Take(Weapon w, String cls, int route)
	{
		let info = RSQGB_Read.InfoOf(w, 0);
		let reg = TFLV_Upgrade_Registry.GetRegistry();
		if (!info || !reg || !info.upgrades || !info.wpn || !info.stats || info.IsIgnored() || info.rsqOffer != "") return 0;
		let bag = info.upgrades;
		bag.RsqNorm();
		int at = IndexOf(bag, cls);
		if (at < 0) return 0;
		let u = bag.upgrades[at];
		uint lv = max(1, u.max_level), tuned = bag.rsqTune[at];
		// it is off the bag while the others are asked whether they fit: one that needs it does not
		bag.upgrades.Delete(at); bag.rsqTune.Delete(at);
		Array<int> fresh, more;
		for (int i = 0; i < reg.upgrades.Size(); i++)
		{
			let c = reg.upgrades[i];
			if (!c || c.GetClassName() == cls || !info.CanAcceptUpgrade(reg.upgrade_names[i]) || !Fits(info, c, lv)) continue;
			if (IndexOf(bag, c.GetClassName()) < 0) fresh.Push(i); else more.Push(i);
		}
		String offer = "";
		int n = 0;
		for (int half = 0; half < 2; half++)            // what the gun has not got first, then more of what it has
			while (n < CHOICES && (half ? more.Size() : fresh.Size()) > 0)
			{
				int k = random[TFLV_Upgrade_RNG_UpgradePicker](0, (half ? more.Size() : fresh.Size()) - 1);
				int i = half ? more[k] : fresh[k];
				if (half) more.Delete(k); else fresh.Delete(k);
				offer = offer .. (n ? "|" : "") .. reg.upgrades[i].GetClassName();
				n++;
			}
		if (n == 0) { bag.upgrades.Insert(at, u); bag.rsqTune.Insert(at, tuned); return 0; }
		RSQGB_Growth.PutOffLevelUp(info.stats);
		if (u.enabled) u.OnDeactivate(info.stats, info);
		bag.rsqTickN = 0;                               // (its list of what ticks goes by the bag's length)
		for (int i = 0; i < bag.upgrades.Size(); i++) { let es = TFLV_Upgrade_ElementalSynthesis(bag.upgrades[i]); if (es) es.elements.Clear(); }     // (GOLD-X1: its list of elements is made afresh for what the gun has now)
		bag.RsqOvercharge(info.stats, info);
		info.rsqOffer = offer; info.rsqOfferLevel = lv;
		if (info.rsqRollRoute != route) { info.rsqRollRoute = route; info.rsqRolls = 0; }
		info.rsqRolls++;
		return n;
	}

	static int Pick(Weapon w, String cls)
	{
		let info = RSQGB_Read.InfoOf(w, 0);
		if (!info || !info.upgrades || !info.stats || info.rsqOffer == "") return 0;
		Array<String> f;
		info.rsqOffer.Split(f, "|");
		class<TFLV_Upgrade_BaseUpgrade> c = cls;
		if (f.Find(cls) == f.Size() || !c) return 0;
		uint lv = max(1, info.rsqOfferLevel);
		RSQGB_Growth.PutOffLevelUp(info.stats);
		let bag = info.upgrades;
		bag.AddUpgrade(TFLV_Upgrade_BaseUpgrade(new(c)), lv).OnActivate(info.stats, info);
		bag.rsqTickN = 0;
		for (int i = 0; i < bag.upgrades.Size(); i++) { let es = TFLV_Upgrade_ElementalSynthesis(bag.upgrades[i]); if (es) es.elements.Clear(); }     // (GOLD-X1: its list of elements is made afresh for what the gun has now)
		bag.RsqOvercharge(info.stats, info);
		info.rsqOffer = "";
		return lv;
	}

	static clearscope String Offer(Object o)
	{
		let info = RSQGB_Read.InfoOf(o, 0);
		if (!info || info.rsqOffer == "") return "";
		Array<String> f;
		info.rsqOffer.Split(f, "|");
		String res = "";
		for (int i = 0; i < f.Size(); i++)
		{
			String nm, col;
			[nm, col] = RSQGB_Read.Clean(StringTable.Localize("$" .. f[i] .. "_Name"));
			res = res .. (i ? "|" : "") .. String.Format("%s:%d:%s", nm, info.rsqOfferLevel, f[i]);
		}
		return res;
	}
	static clearscope int Count(Object o, int route)
	{
		let info = RSQGB_Read.InfoOf(o, 0);
		return info && info.rsqRollRoute == route ? info.rsqRolls : 0;
	}
}
