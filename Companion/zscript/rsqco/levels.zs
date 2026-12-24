// RSQ Companion: HIS GUNS LEVEL, IN OUR GUN BONSAI (work order A7: "His guns level and take upgrades the way yours do").
// NOT TESTED, NOT COMPILED (his rule: code only until he says).
//
// THE OWNER'S WORDS (2026-12-24): 02:02 "A system of his own"; 02:32 "levelling first"; 02:33 "gunbonsai, ours, RSQ GBOVR,
// the one with offhand support"; 02:41 "full version".
// WITH RSQ GUN BONSAI VR LOADED, each gun of his has a record of its own in YOUR Gun Bonsai, beside the records of your
// two hands: the same XP for the same damage, the same price of a level, the same cards. A level of his waits for you
// as your own do ("The marine's Shotgun" in the message), and your info key opens his cards after your two hands'.
// With Gun Bonsai's choices per gun level at 0 or 1 it is picked for him. His gun's level gives you no player XP.
//
// HOW (the plan and what was read of Gun Bonsai VR: notes/LEVELLING_PLAN.md). Gun Bonsai pays for damage whose SOURCE is
// a player. With His Kills Are Yours on, his damage names you as its source and himself as what dealt it. Until today
// that paid one of YOUR guns. RSQ Gun Bonsai VR now has "a friend's gun" (its WeaponInfo.zsc rsqFriend; its service
// RSQGB_Service "friend.claim", "friend.shot", "friend.level": added by this lane with the owner's leave), and he claims
// his hits for his own gun's record before he deals them.
//   A RECORD NEEDS A WEAPON OBJECT (its cards ask the weapon what it is). He fires no Weapon class, so for each gun he
//   owns he keeps ONE object of that class LOOSE in the map: not in his pockets (a weapon pack's Weapon code runs every
//   tic in whoever holds it, and expects a player), not to be picked up, not drawn, out of the blockmap and the sector
//   lists, its master himself. Made again on every map; the record finds the new one by its class.
//   EVERY BLOW HE DEALS, with gun, butt, fist, blade or whip, is the gun's in his hands at the time: it is he who
//   deals it, and the claim is on him. A missile of his is claimed for the gun that fired it.
// WHAT AN UPGRADE DOES FOR HIM: the ones that act when a hit lands (more damage, HE rounds, explosive death,
// submunitions, fire, poison, acid, lightning and their masteries) work as they do for you: Gun Bonsai runs them on the
// hit. The rest are not offered on a gun of his (RSQ Gun Bonsai VR's list, WeaponInfo RsqFriendTakes).
// ONLY WITH HIS KILLS ARE YOURS ON (the default): with it off his damage names him, and Gun Bonsai pays nothing, as before.
// NOT DONE: his guns on Gun Bonsai VR's status screen and gauges; a respec of a gun of his.
// TO BE SEEN ON THE RIG BEFORE IT IS BELIEVED: that no other mod reacts to his hidden weapon objects (RSQ Gun Cards,
// RSQ Distance Grab, the item glows); that a level of his opens the cards. Menu: His Guns Level.

extend class RSQCO_Marine
{
	const LV_NAME = "The marine";
	const LV_EVERY = 10;            // tics between two claims at the least (a claim holds for a minute)

	Array<String> lvCls;            // his weapon objects: the class...
	Array<Weapon> lvGun;            // ...and the object
	RSQCO_Gun lvFor;
	int lvTic, lvLevel, nLvUp;
	transient Service lvSvc;
	transient bool lvAsked;
	transient CVar cvLevels;

	Service LevelService()
	{
		if (!lvAsked) { lvAsked = true; lvSvc = RSQCO_Series.Ask("RSQGB_Service"); }
		return lvSvc;
	}

	bool LevelsOn()
	{
		if (leader == null || leader.player == null) return false;
		if (cvLevels == null) cvLevels = CVar.FindCVar("rsqco_levels");
		if (cvLevels != null && !cvLevels.GetBool()) return false;
		if (cvCredit == null) cvCredit = CVar.FindCVar("rsqco_credit");
		if (cvCredit != null && !cvCredit.GetBool()) return false;      // his damage must name you: Gun Bonsai's own rule
		return LevelService() != null;
	}

	// his weapon object for this gun (see the head), made when first asked for
	Weapon LevelObject(RSQCO_Gun g)
	{
		if (g == null || g.weapon == "") return null;
		int k = lvCls.Find(g.weapon);
		if (k != lvCls.Size() && lvGun[k] != null) return lvGun[k];
		class<Weapon> wc = g.weapon;
		if (wc == null) return null;
		Actor made = Actor.Spawn(wc, pos, NO_REPLACE);
		Weapon w = Weapon(made);
		if (w == null) { if (made != null) made.Destroy(); return null; }
		w.bSpecial = false;             // nobody picks it up
		w.bInvisible = true;
		w.bNoGravity = true;
		w.bCountItem = false;
		w.A_ChangeLinkFlags(1, 1);      // out of the blockmap and the sector lists
		w.master = self;                // RSQ Gun Bonsai VR's "friend.claim" reads whose it is from this
		if (k == lvCls.Size()) { lvCls.Push(g.weapon); lvGun.Push(w); } else lvGun[k] = w;
		return w;
	}

	// before he deals a blow with the gun in his hands (marine.zs Shoot)
	void LevelClaim(RSQCO_Gun g)
	{
		int now = level.maptime;
		if (g == lvFor && now < lvTic) return;
		if (!LevelsOn()) return;
		Weapon w = LevelObject(g);
		if (w == null) return;
		int pn = leader.PlayerNumber();
		if (lvSvc.GetInt("friend.claim", LV_NAME, pn, 0, w) != 1) return;
		if (g != lvFor) lvLevel = -1;   // (another gun: its level is read afresh, and that is no level gained)
		lvFor = g;
		lvTic = now + LV_EVERY;
		int lv = lvSvc.GetInt("friend.level", "", pn, 0, w);
		if (lv != lvLevel)
		{
			if (lv > lvLevel && lvLevel >= 0) nLvUp++;
			lvLevel = lv;
			Say(String.Format("LEVELS his %s is level %d, %d in 1000 of the way to the next", g.title, lv, lvSvc.GetInt("friend.xp.permille", "", pn, 0, w)));
		}
	}

	// a missile of his (marine.zs Shoot)
	void LevelShot(Actor mi, RSQCO_Gun g)
	{
		if (mi == null || !LevelsOn()) return;
		Weapon w = LevelObject(g);
		if (w == null) return;
		mi.master = w;                  // (RSQ Gun Bonsai VR's own contract for a claimed shot: its master is the weapon)
		lvSvc.GetInt("friend.shot", LV_NAME, leader.PlayerNumber(), 0, mi);
	}

	void LevelEnd()
	{
		for (int i = 0; i < lvGun.Size(); i++) if (lvGun[i] != null) lvGun[i].Destroy();
		lvGun.Clear(); lvCls.Clear();
	}
}
