// RSQ Companion: HIS STATUS SCREEN (the owner 2026-12-24 02:55: "he will need his own GBOVR status screen that can be seen... how?
// double press USE while close?"; 03:12: "Both" (Use twice now, a hand on his shoulder after he has been worn); 08:40: "code that screen").
// USE ON HIM TWICE, the second press ST_LEAST to ST_TWICE tics after the first: the first does what one Use does (stay, or come
// along); the second takes that order back, his post too, and opens his screen. So nothing waits to see whether a second press comes.
// While he is down Use is a hand up, and never this. Also "Show His Guns And Levels" in his options. No key (design/KEYBINDS_PLAN.md).
// THE SCREEN IS RSQ GUN BONSAI VR'S (rsq/ui/friend_menu.zs there), asked by name: "friend.knows", "friend.link", "friend.screen".
// Without that mod, or with His Guns Level off, there is no screen and a second press is an order like any other.
extend class RSQCO_Marine
{
	const ST_LEAST = 3;             // tics: nearer than this is one press heard twice
	const ST_TWICE = 14;            // 0.4 s (this lane's number)

	int stTic;                      // when Use was last pressed on him; 0: never, or that press is spent
	bool stStaying, stSent;         // what he was doing before that press
	Vector3 stPost;
	int nScreen;

	// (marine.zs Used, when he is on his feet) true: it was the second press, and it is dealt with
	bool UsedTwice()
	{
		int now = level.maptime;
		int since = now - stTic;
		if (stTic > 0 && since < ST_LEAST) return true;
		if (stTic > 0 && since <= ST_TWICE && LevelScreen())
		{
			stTic = 0;
			orderTic = now - 60;                                // (Order takes none for 12 tics after the last)
			if (staying != stStaying) Order(stStaying ? O_STAY : O_COME, pos);
			if (stStaying) { post = stPost; sent = stSent; }
			ackTics = 0;
			return true;
		}
		stTic = now;
		stStaying = staying; stSent = sent; stPost = post;
		return false;
	}

	// Gun Bonsai VR keeps his records from map to map; the weapon objects they hang on are made anew on each (levels.zs LevelObject).
	// Every gun of his table that has a record gets its object back first, or the screen could not show its name or its picture.
	bool LevelScreen()
	{
		if (leader == null || leader.player == null || leader.health <= 0 || !LevelsOn()) return false;
		int pn = leader.PlayerNumber();
		if (hand != null && hand.guns != null)
		{
			for (int i = 0; i < hand.guns.guns.Size(); i++) LevelLink(hand.guns.guns[i], pn);
		}
		RSQCO_Gun g = Gun();
		LevelLink(own, pn);
		Weapon w = LevelObject(g);
		if (w != null) lvSvc.GetInt("friend.link", LV_NAME, pn, 0, w);      // the gun in his hands is on it, fought with or not
		if (lvSvc.GetInt("friend.screen", LV_NAME, pn, 0, w) != 1) return false;
		nScreen++;
		Say("SCREEN his guns and levels");
		return true;
	}

	void LevelLink(RSQCO_Gun g, int pn)
	{
		if (g == null || g.weapon == "") return;
		Name cls = g.weapon;
		if (lvSvc.GetInt("friend.knows", LV_NAME, pn, 0, null, cls) != 1) return;
		Weapon w = LevelObject(g);
		if (w != null) lvSvc.GetInt("friend.link", LV_NAME, pn, 0, w);
	}
}
