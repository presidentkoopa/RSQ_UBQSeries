// RSQ Companion: HIS GUNS LEVEL, IN OUR GUN BONSAI (work order A7: "His guns level and take upgrades the way yours do").
// Run on the rig: notes/TO_TEST.md.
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
// WHAT AN UPGRADE DOES FOR HIM (2026-12-24 02:55, the owner on what the first pass left out: "inexcusable"):
//   on a hit (more damage, HE rounds, explosive death, submunitions, fire, poison, acid, lightning, their masteries and
//   Elemental Synthesis): Gun Bonsai runs them on his hit as on yours.
//   on a missile (Bouncy, High Velocity, Piercing, Homing, Fragmentation, Decoy Flares): Gun Bonsai runs them on his
//   rocket or plasma ball when it is born, with him as the one who fired (Decoy Flares draws off what hunts HIM).
//   Rapid Fire: Gun Bonsai speeds up a weapon sprite and he has none, so he reads the level and fires that much faster
//   himself (LevelGap, marine.zs Shoot).
//   Beam (2026-12-25, the owner's yes): from HIS gun, through every monster in its line that is awake (never you, never a friend).
//   HIS BARE HANDS HAVE A RECORD OF THEIR OWN since then, Doom's Fist: his fists, boots, butt, blade and whip pay it, not the gun in his hands (LevelBare). It is what
//   takes the five for melee weapons: Cleave and Sweep reach from HIM, Shield guards HIM (LevelGuard), Dark Harvest heals HIM, Swiftness stands the monsters
//   about him still for a moment (the engine stops time for players only).
//   RESPEC of any of them: on his status screen, under its upgrades.
// HIS KILLS ARE YOURS ON OR OFF. On: his damage names you. Off: it names him, and the item RSQ Gun Bonsai VR hands him
// at his first claim (its RSQGB_FriendProxy) makes it yours for Gun Bonsai alone. His FriendPlayer is NOT set: Arcade
// Systems' bestiary, RSQ Miniboss and RSQ SlowMo read it and would take his kills for yours with the setting off.
// HIS OWN LEVEL AND THE WORDS OVER HIM (rsqco_levels_tag, on): LevelTag below. With RSQ Visual Rewards loaded.
// HIS LEVELS COUNT FOR YOU (rsqco_levels_count, off): a level of a gun of his also counts toward your own level there.
// TO BE SEEN ON THE RIG BEFORE IT IS BELIEVED: that no other mod reacts to his hidden weapon objects (read 12-24, and
// parked where nothing runs or finds them: LevelObject); that a level of his opens the cards; that he takes the item (he is no player);
// whose XP a blast is that an upgrade of his sets off (it is spawned in your name: the gun in your hand may get it).
// Menu: His Guns Level, His Levels Count For You.

extend class RSQCO_Marine
{
	const LV_NAME = "Rip Van Tear";     // his name (the owner, 2026-12-24 09:06)
	const LV_EVERY = 10;            // tics between two claims at the least (a claim holds for a minute)
	const STAT_HIS = 20;            // a list the engine never runs (below STAT_FIRST_THINKING, 32): his hidden weapon objects
	const LV_REMAKE = 3;            // made this often in one map, its object is being taken away by something: stop (this lane's number)
	const LV_RAPID = 70;            // tics between two reads of Rapid Fire's level (this lane's number: a card is picked seldom)

	Array<String> lvCls;            // his weapon objects: the class...
	Array<Weapon> lvGun;            // ...and the object
	Array<int> lvSeen;              // ...the level it was last seen at, -1 not yet this map
	Array<int> lvMade;              // ...and how often it was made this map
	RSQCO_Gun lvFor;
	int lvTic, lvLevel, nLvUp, nOwnUp;
	transient Service lvSvc;
	transient bool lvAsked;
	transient CVar cvLevels, cvLvCount;
	int lvRapid, lvRapidTic;        // Rapid Fire's level on the gun in his hands, and when it is read next
	int lvOwn;                      // HIS OWN LEVEL: one for every 3 levels his guns have gained (Gun Bonsai's own step for you)
	bool lvOwnSeen;                 // ...read once this map (a level found at the first read is not a level gained)
	String lvTag;                   // the word held over him ("LV 2"), "" none
	transient Service lvVr;
	transient bool lvVrAsked;
	transient CVar cvLvTag;
	transient Service lvFx; transient bool lvFxAsked; transient CVar cvLvFx;      // RSQ FX Lab: Hits

	Service LevelService()
	{
		if (!lvAsked) { lvAsked = true; lvSvc = RSQCO_Series.Ask("RSQGB_Service"); }
		return lvSvc;
	}

	bool LevelsOn()
	{
		if (leader == null || leader.player == null || mate > 0) return false;      // (mates.zs)
		if (cvLevels == null) cvLevels = CVar.FindCVar("rsqco_levels");
		if (cvLevels != null && !cvLevels.GetBool()) return false;
		return LevelService() != null;      // (His Kills Are Yours on or off: see the head)
	}

	// his weapon object for this gun (see the head), made when first asked for
	Weapon LevelObject(RSQCO_Gun g)
	{
		if (g == null || g.weapon == "") return null;
		int k = lvCls.Find(g.weapon);
		if (k != lvCls.Size() && lvGun[k] != null) return lvGun[k];
		if (k != lvCls.Size() && lvMade[k] >= LV_REMAKE) return null;     // something in the load order keeps taking it away: no more this map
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
		// NOTHING TO THE OTHER MODS, AND NOTHING OF ITS OWN RUNS, WHATEVER THE WEAPON PACK (2026-12-24: 02:55 "some RSQ Mods
		// may not apply to him, like GunCards"; 03:30 "He will need to use whatever weapon pack I use ... in time there will
		// be a dozen or more"). It is moved, before its first tic, to one of the lists the engine never runs (the series
		// does this with its own things: RSQ Gore manager.zs STAT_PARKED_ACTOR 26, RSQ Grapple 22; 21 to 30 are taken, 20
		// is his). Read in the engine (dthinker.cpp 80 to 92, 803 to 811, 1035 to 1045) that this means:
		//   its Tick and its frames never run, so no weapon pack's own code runs on it after BeginPlay, which every
		//     pickup of that class runs when a map places one;
		//   it is never announced (no PostBeginPlay, so no WorldThingSpawned): RSQ Melee's Slappers (slappers.zs 83 to 90,
		//     which DESTROYS a loose gun), Glow In The Dark's item lights (things.zs 199), RSQ Score's drop note
		//     (melee.zs 1045) and Gun Bonsai's own hook never hear of it;
		//   a search of the map's items does not reach it (a ThinkerIterator without a list number walks the running
		//     lists only): the scatters of RSQ Gadgets, FlashFlare and RSQ Grenade, Arcade Systems' ambush.
		// It has no owner and is in no pockets: nothing is asked of it or of him when it ends.
		w.ChangeStatNum(STAT_HIS);
		if (k == lvCls.Size()) { lvCls.Push(g.weapon); lvGun.Push(w); lvMade.Push(1); while (lvSeen.Size() < lvCls.Size()) lvSeen.Push(-1); }
		else
		{
			lvGun[k] = w;
			if (++lvMade[k] == LV_REMAKE) Say(String.Format("LEVELS his %s: its record's object was taken away %d times this map; its levelling rests until the next", g.title, LV_REMAKE - 1));
		}
		return w;
	}

	// before he deals a blow with the gun in his hands (marine.zs Shoot)
	void LevelClaim(RSQCO_Gun g)
	{
		int now = level.maptime;
		if (g == lvFor && now < lvTic) return;
		if (!LevelsOn()) { lvFor = null; lvRapid = 0; return; }
		Weapon w = LevelObject(g);
		if (w == null) { lvFor = null; lvRapid = 0; return; }
		int pn = leader.PlayerNumber();
		if (cvLvCount == null) cvLvCount = CVar.FindCVar("rsqco_levels_count");
		double counts = (cvLvCount != null && cvLvCount.GetBool()) ? 1.0 : 0.0;     // His Levels Count For You
		if (lvSvc.GetInt("friend.claim", LV_NAME, pn, counts, w) != 1) { lvFor = null; lvRapid = 0; return; }
		if (g != lvFor)                 // (another gun: what it was at when last seen; a level found at the first look is not one gained)
		{
			int k = lvCls.Find(g.weapon);
			lvLevel = k < lvSeen.Size() ? lvSeen[k] : -1;
			lvRapidTic = 0;
		}
		lvFor = g;
		lvTic = now + LV_EVERY;
		if (now >= lvRapidTic)          // RAPID FIRE: Gun Bonsai speeds up a weapon sprite, and he has none: he reads the level
		{
			lvRapid = lvSvc.GetInt("friend.upgrade", "TFLV_Upgrade_RapidFire", pn, 0, w);
			lvRapidTic = now + LV_RAPID;
			LevelTag(lvSvc.GetInt("friend.own", LV_NAME, pn, 0, null));
		}
		int lv = lvSvc.GetInt("friend.level", "", pn, 0, w);
		if (lv != lvLevel)
		{
			if (lv > lvLevel && lvLevel >= 0) { nLvUp++; LevelCheer(false); }
			lvLevel = lv;
			int k = lvCls.Find(g.weapon);
			if (k < lvSeen.Size()) lvSeen[k] = lv;
			Say(String.Format("LEVELS his %s is level %d, %d in 1000 of the way to the next", g.title, lv, lvSvc.GetInt("friend.xp.permille", "", pn, 0, w)));
		}
	}

	// a blow with no shot in it, before he deals it
	RSQCO_Gun lvHands;
	void LevelBare()
	{
		if (!LevelsOn()) return;
		if (lvHands == null) { lvHands = new("RSQCO_Gun"); lvHands.weapon = "Fist"; lvHands.title = "bare hands"; }
		LevelClaim(lvHands);
	}
	// what is left of a monster's blow at him, after his fists' Shield
	int LevelGuard(Actor from, int damage)
	{
		if (lvHands == null || from == null || !LevelsOn()) return damage;
		int left = lvSvc.GetInt("friend.guard", LV_NAME, leader.PlayerNumber(), Distance3D(from), from);
		return left >= 1000 || left <= 0 ? damage : max(1, damage * left / 1000);
	}

	// The tics between two shots of the gun in his hands, after Rapid Fire. Gun Bonsai's own number: the weapon sprite runs
	// 1 + level/2 times as fast (its RapidFire.zsc Tick, and the card's "x%.1f" of 1 + level/2.0).
	int LevelGap(int wait)
	{
		if (lvRapid <= 0) return wait;
		return max(1, int(wait / (1.0 + 0.5 * lvRapid)));
	}

	// HIS LEVEL OVER HIM, AND A WORD WHEN HE GAINS ONE (the owner 02:55: "we have RSQ Visual Rewards, so maybe he can have a
	// HP bar and a \" Lv. 2 \" or something"; 03:12 "when he levels a gun or himself"). RSQ Visual Rewards' own words, asked
	// by name: its held word over an actor ("word.hold", its small size 0.6), its one-off word and its ring and stars
	// ("word", "pop"), and its own text for the moment, LEVEL UP!. In his laser's colour (LASER_COLOUR). Nothing drawn here.
	// THE HEALTH BAR IS NOT HERE: Visual Rewards' bars are for monsters and players (its rsqthp/handler.zs 437 to 445,
	// Eligible) and he is neither; it has the look for a friend (the blue bar with the heart) and no request that gives
	// a bar to an actor by name. That is a change in RSQ Visual Rewards, and it waits for the owner's word.
	// The tag is set when he next claims a blow, so a map begins without it until he fights.
	Service LevelWords()
	{
		if (!lvVrAsked) { lvVrAsked = true; lvVr = RSQCO_Series.Ask("RSQVR_Service"); }
		return lvVr;
	}

	bool LevelTagOn()
	{
		if (cvLvTag == null) cvLvTag = CVar.FindCVar("rsqco_levels_tag");
		return cvLvTag == null || cvLvTag.GetBool();
	}

	void LevelTag(int mine)
	{
		bool gained = lvOwnSeen && mine > lvOwn;
		lvOwn = mine;
		lvOwnSeen = true;
		if (gained) { nOwnUp++; LevelCheer(true); }
		Service vr = LevelWords();
		if (vr == null) return;
		String want = (mine > 0 && LevelTagOn()) ? String.Format("LV %d", mine) : "";
		if (want != lvTag)
		{
			if (lvTag != "") vr.GetInt("word.clear", lvTag, 0, 0, self);
			if (want != "") vr.GetInt("word.hold", want, LASER_COLOUR, 0.6, self);
			lvTag = want;
		}
	}

	// a gun of his gained a level (large = he himself did)
	void LevelCheer(bool large)
	{
		// with RSQ FX Lab: Hits loaded, its own light about him (the owner 12-24 03:12: "use rsq fxlab to have fun with his model"; his yes 12-25)
		if (cvLvFx == null) cvLvFx = CVar.FindCVar("rsqco_levels_fx");
		if (cvLvFx == null || cvLvFx.GetBool())
		{
			if (!lvFxAsked) { lvFxAsked = true; lvFx = RSQCO_Series.Ask("RSQFXH_Service"); }
			if (lvFx != null) lvFx.GetInt("levelup", "", LASER_COLOUR, large ? 2.0 : 1.0, self);
		}
		Service vr = LevelWords();
		if (vr == null || !LevelTagOn()) return;
		vr.GetInt("word", "LEVEL UP!", LASER_COLOUR, large ? 2.0 : 1.0, self);
		vr.GetInt("pop", "", LASER_COLOUR, large ? 2.0 : 1.0, self);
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
		for (int i = 0; i < lvGun.Size(); i++)
		{
			if (lvGun[i] != null) lvGun[i].Destroy();
		}
		lvGun.Clear(); lvCls.Clear(); lvMade.Clear();
	}
}
