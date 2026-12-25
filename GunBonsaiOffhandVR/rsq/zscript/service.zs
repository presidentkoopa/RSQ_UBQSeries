// RSQGB_Service -- what Gun Bonsai knows about one gun, for any mod that asks by name.
//
// No mod needs Gun Bonsai to compile against this: find it with
//     let it = ServiceIterator.Find("RSQGB_Service"); let svc = it.Next();
// and with Gun Bonsai or this patch absent there is no such service and nothing to read.
// Everything here only READS Gun Bonsai's own records (TFLV_PerPlayerStats, TFLV_WeaponInfo, its
// upgrade bags); Gun Bonsai itself is not changed.
//
// WHICH GUN. objectArg is either
//   - the Weapon itself (either hand, a gun in the backpack, or one dropped on the floor that a
//     player's Gun Bonsai record still names): its own record, or
//   - the PlayerPawn, with intArg = 0 for the main hand, 1 for the off hand: that hand's live record.
// A gun with no record (never held yet, or held for less than a tic) answers as "none".
//
// REQUESTS (GetInt / GetString, play scope; the same names through GetIntData / GetStringData)
//   GetInt "loaded"       1. (The service exists only while this patch is loaded.)
//   GetInt "level"        the gun's Gun Bonsai level (0 before its first level-up); -1 = no record
//   GetInt "xp"           XP earned toward the next level (whole points); -1 = no record
//   GetInt "xp.next"      XP the next level costs (Gun Bonsai's maxXP); -1 = no record
//   GetInt "xp.permille"  xp / xp.next in thousandths, 0..1000; -1 = no record
//   GetInt "count"        how many upgrades the gun has; -1 = no record
//   GetInt "hand"         0 main hand, 1 off hand, -1 neither (objectArg = the Weapon)
//   GetInt "player.level" the PLAYER's Gun Bonsai level (objectArg = the PlayerPawn); -1 = no record (meant for RSQ
//                         Miniboss's tier; no mod asks it at 2026-12-07: Miniboss asks "level", "xp" and "xp.next")
//   GetInt "player.levels.add"  (play) objectArg the PlayerPawn, intArg n, stringArg why: n player levels to choose, given
//                         outright (Miniboss: a Boss win 1, a Big Boss 2, the kiosk's helmet 1). Returns n given, 0 none
//   GetInt "gun.levels.add"  (play) objectArg the PlayerPawn, intArg n, stringArg why: n free levels on the gun that earned
//                         the most XP on this map (Miniboss: a Boss win 1). Returns n given, 0 none
//   GetInt "gun.levels.hands"  (play) the same, on each hand's gun (Miniboss: a Big Boss win 1). Returns the guns leveled
//   GetInt "damage.earned" objectArg the PlayerPawn: what Gun Bonsai's upgrades multiply his damage by, in thousandths
//   GetInt "expanded"     1 while Expanded Gun Bonsai (rsq_gb_expanded1) is on, else 0
//   GetInt "perk"         (play) objectArg the PlayerPawn, stringArg a series card's short name ("SteadyEye"): the level its
//                         RSQGB_Upgrade_<name> works at (Overcharge included), 0 off / not taken / Expanded Gun Bonsai off
//   GetString "upgrades"  the gun's upgrades in Gun Bonsai's own order (the order it shows them):
//                           "Name:level:max:Class:on:Colour|Name:level:max:Class:on:Colour|..."
//                         Name   the display name Gun Bonsai shows (its LANGUAGE "<Class>_Name",
//                                localised), without its colour code; any ':' or '|' in it becomes '/'
//                         Colour the colour code Gun Bonsai's name carries, "" for none: an
//                                elemental upgrade's "\c[ORANGE]" gives ORANGE, "\cD" gives D
//                         level  its current level;  max  the most it can reach
//                         Class  the upgrade's class name (TFLV_Upgrade_Explosive, RSQ_Upgrade_...)
//                         on     1, or 0 when the player switched it off in Gun Bonsai's status menu
//                         "" when the gun has no upgrades or no record.
//   GetInt "reroll.take", "reroll.pick", "reroll.count", GetString "reroll.offer"   one upgrade of a gun sold for another
//                         (RSQ Arcade Systems' gun kiosk): their contract is at the top of reroll.zs
//   GetString "name"      Gun Bonsai's name for the gun (its tag); "" = no record
// A FRIEND'S GUN (2026-12-24, RSQ Companion; the owner: "gunbonsai, ours, RSQ GBOVR"; WeaponInfo.zsc rsqFriend). A friend of
// a player who is no player himself (the marine) has guns that level as the player's do, a record each in that player's
// list; the player picks their upgrades on the same cards. The friend keeps ONE Weapon object for each gun, of the gun's
// class, with its `master` set to himself, and asks:
//   GetInt "friend.claim" (play) objectArg = that Weapon object, intArg = the player number, stringArg = the friend's
//                         name as the messages should give it: from now on every hit whose inflictor is the friend
//                         (the object's master) is that gun's: its XP, and its upgrades' effects. Asked again when he
//                         changes gun, and as often as he likes (a claim not renewed for a minute lapses). 1 done, 0 not
//   GetInt "friend.shot"  (play) objectArg = a missile of his whose `master` is that Weapon object, intArg and stringArg
//                         as above: that missile's hits and blast are that gun's. 1 done, 0 not
//   GetInt "friend.level" objectArg = that Weapon object, intArg = the player number: its record's level; -1 none yet
//   GetInt "friend.xp.permille"   the same: how far to the next level, 0 to 1000
//   GetInt "friend.upgrade"       the same, stringArg = an upgrade's class name: its level on that gun, 0 none. For what
//                         the friend must do himself: Rapid Fire ("TFLV_Upgrade_RapidFire") speeds up a weapon sprite,
//                         and he has none; it makes a gun fire 1 + level/2 times as fast (RapidFire.zsc Tick).
//   GetInt "friend.own"   intArg = the player number, stringArg = the friend's name ("" every friend): the friend's OWN
//                         level, counted as the player's is: one for every N levels his guns have gained, N being the
//                         player's own step (WeaponInfo RSQ_PlayerLevels: rsq_gb_player_levels, 3). It gives no upgrade.
//   GetInt "friend.knows"         intArg and stringArg as above, nameArg = a weapon's class: 1 when that gun of his has a record
//   GetInt "friend.guard" (play)  stringArg, intArg as above, doubleArg = how far off the one who hurts him is: what is left of the
//                                 damage, in 1000 (his guns' Shield, after a melee hit or kill of his); 1000 all of it
//   GetInt "friend.link"  (play)  objectArg = that Weapon object, stringArg, intArg as above: ties its record to it (made if there is none)
//                         without a blow being struck. After a change of map, before the screen
//   GetInt "friend.screen" (play) the same, objectArg = the gun in his hands: opens HIS status screen (rsq/ui/friend_menu.zs). 1 done
// "friend.claim" with doubleArg over 0: each level that gun gains also counts toward the player's own level, as a level
// of the player's guns does (WeaponInfo FinishLevelUp); 0, the default: it does not.
// WHOSE DAMAGE: Gun Bonsai pays for damage whose source is a player (EventHandler GetPlayerDamageSource). A friend may
// name the player as the source of his blows, or deal them in his own name: the first claim gives him RSQGB_FriendProxy
// (below), which he carries, and while a claim of his is under a minute old his own damage is that player's for Gun
// Bonsai: its XP, and the damage upgrades of the gun (the item's ModifyDamage). Nothing else reads it: his FriendPlayer
// is left alone, because other mods take a FriendPlayer's kills for the player's.
// WHAT A FRIEND'S GUN CAN TAKE: WeaponInfo.zsc rsqFriendOk. His missiles get their gun's missile upgrades with HIM as
// the one who fired (WeaponInfo RsqPawn). Effects an upgrade sets off on a hit (a blast, fragments, a chain) are spawned
// in the PLAYER's name, as the player's own are: the upgrades' code takes a PlayerPawn there.
//
// Example: a Shotgun at level 2 with Explosive Shots II and Fire I:
//   level 2, xp 140, xp.next 900, count 2,
//   upgrades "HE Shots:2:5:TFLV_Upgrade_ExplosiveShots:1:|Searing Inscription:1:5:TFLV_Upgrade_IncendiaryShots:1:ORANGE"
// (names come from Gun Bonsai's LANGUAGE; max levels from each upgrade's own max_level).
// (RSQGB_FriendProxy, what a friend carries once he has claimed a gun, is in ca.ancilla.bonsai/PerPlayerStatsProxy.zsc:
// Gun Bonsai's own files are compiled before this one and must be able to name it.)
class RSQGB_Service : Service
{
	override int GetInt(String request, String stringArg, int intArg, double doubleArg, Object objectArg, Name nameArg)
	{
		// A FRIEND'S GUN (the head of this file). One test of two letters for every other request: this function is asked
		// by the HUD and RSQ Wheel all the time, and they must not pay for five names that are not theirs.
		if (request.Length() > 7 && request.ByteAt(6) == 46 && request.ByteAt(0) == 102 && request.Left(7) == "friend.")
		{
			bool asksLevel = request == "friend.level";
			if (intArg < 0 || intArg >= MAXPLAYERS || !playeringame[intArg] || !players[intArg].mo) return asksLevel ? -1 : 0;
			let fst = TFLV_PerPlayerStats.GetStatsFor(players[intArg].mo);
			if (!fst) return asksLevel ? -1 : 0;
			if (request == "friend.claim")
			{
				let cw = Weapon(objectArg);
				if (!cw || !cw.master) return 0;
				// he carries the mark that makes his own damage this player's in Gun Bonsai, and only there (RSQGB_FriendProxy)
				let fpx = RSQGB_FriendProxy(cw.master.FindInventory('RSQGB_FriendProxy'));
				if (!fpx) fpx = RSQGB_FriendProxy(cw.master.GiveInventoryType('RSQGB_FriendProxy'));
				if (fpx) { fpx.who = intArg + 1; fpx.holdTo = level.totaltime + RSQGB_FriendProxy.HOLD; }
				int hint = cw.bMeleeWeapon ? TFLV_VR_Attribution.HINT_MELEE : TFLV_VR_Attribution.HINT_HITSCAN;
				return fst.RsqFriendClaim(cw.master, cw, stringArg, hint, doubleArg > 0 ? 1 : 0) ? 1 : 0;
			}
			if (request == "friend.shot")
			{
				let sm = Actor(objectArg);
				let sw = sm ? Weapon(sm.master) : null;
				if (!sw) return 0;
				return fst.RsqFriendClaim(sm, sw, stringArg, TFLV_VR_Attribution.HINT_PROJECTILE) ? 1 : 0;
			}
			if (request == "friend.own")
			{
				int sum = 0;
				for (int i = 0; i < fst.weapons.Size(); ++i)
				{
					let w = fst.weapons[i];
					if (w && w.rsqFriend && (stringArg == "" || w.rsqFriendName == stringArg)) sum += int(w.level);
				}
				return sum / TFLV_WeaponInfo.RSQ_PlayerLevels();
			}
			// HIS STATUS SCREEN (rsq/ui/friend_menu.zs)
			if (request == "friend.knows")
			{
				String kc = nameArg;
				for (int i = 0; i < fst.weapons.Size(); ++i)
				{
					let w = fst.weapons[i];
					if (w && w.rsqFriend && w.rsqFriendName == stringArg && w.wpnClass ~== kc) return 1;
				}
				return 0;
			}
			if (request == "friend.guard")
			{
				double left = 1.0;
				for (int i = 0; i < fst.weapons.Size(); ++i)
				{
					let w = fst.weapons[i];
					if (!w || !w.rsqFriend || w.rsqFriendName != stringArg || !w.upgrades) continue;
					for (int k = 0; k < w.upgrades.upgrades.Size(); ++k)
					{
						let sh = TFLV_Upgrade_Shield(w.upgrades.upgrades[k]);
						if (sh && sh.enabled) left *= sh.RsqFactor(doubleArg, level.totaltime);
					}
				}
				return int(left * 1000 + 0.5);
			}
			if (request == "friend.link")
			{
				let kw = Weapon(objectArg);
				return (kw && fst.RsqFriendInfoFor(kw, stringArg)) ? 1 : 0;
			}
			if (request == "friend.screen") return fst.RsqOpenFriend(stringArg, Weapon(objectArg), intArg) ? 1 : 0;
			let lw = Weapon(objectArg);
			TFLV_WeaponInfo fi = null;
			for (int i = 0; lw && i < fst.weapons.Size(); ++i)
			{
				let w = fst.weapons[i];
				if (w && w.rsqFriend && w.wpn == lw) { fi = w; break; }
			}
			if (!fi) return asksLevel ? -1 : 0;
			if (asksLevel) return fi.level;
			if (request == "friend.upgrade") return fi.upgrades ? fi.upgrades.Level(stringArg) : 0;
			if (request == "friend.xp.permille") return fi.maxXP > 0 ? clamp(int(fi.XP * 1000 / fi.maxXP), 0, 1000) : 0;
			return 0;
		}
		// "newgame" (objectArg = the PlayerPawn; play scope only): that player's Gun Bonsai starts over on the next map, as
		// a new game's does: its proxy item taken away and the record Gun Bonsai's handler keeps for that player dropped
		// (Keep Upgrades On Death Exit would hand the old one back). RSQ Controls asks it as you leave the Tutorial (owner
		// 2026-12-16 11:18: "we also need to reset xp on tutorial exit"). 1 done, 0 not.
		if (request == "newgame")
		{
			let pm = PlayerPawn(objectArg);
			if (!pm || !pm.player) return 0;
			let px = pm.FindInventory("TFLV_PerPlayerStatsProxy");
			if (px) { pm.RemoveInventory(px); px.Destroy(); }
			let eh = TFLV_EventHandler(StaticEventHandler.Find("TFLV_EventHandler"));
			if (eh) eh.playerstats[pm.PlayerNumber()] = null;
			return 1;
		}
		// "player.levels.add" (play; objectArg = the PlayerPawn, intArg = how many, stringArg = why, for the log): that many
		// player levels to choose, given outright (no gun pays for them, and a respec's XP debt does not take them), with Gun
		// Bonsai's own level-up flash and sound. RSQ Miniboss asks it for a won Boss fight (1) and a Big Boss (2), and for its
		// kiosk's helmet (1) (owner 2026-12-19 02:08). Returns the levels given (0: no record, or n <= 0).
		if (request == "player.levels.add") return RSQGB_Growth.GiveLevels(PlayerPawn(objectArg), intArg, stringArg);
		// "boss.won" (play; objectArg the PlayerPawn): RSQ Miniboss's won Boss fight, for the cards that pay on one (Grenade Belt)
		if (request == "boss.won") { RSQGB_Upgrade_GrenadeBelt.BossWon(PlayerPawn(objectArg)); return 1; }
		// "gun.levels.add" (play; as above): that many free levels on the gun that earned the most XP this map (2026-12-19)
		if (request == "gun.levels.add") return RSQGB_Growth.GiveGunLevels(PlayerPawn(objectArg), intArg, stringArg);
		// "gun.levels.hands" (play; as above): that many free levels on each hand's gun (a Big Boss win)
		if (request == "gun.levels.hands") return RSQGB_Growth.GiveHandLevels(PlayerPawn(objectArg), intArg, stringArg);
		// "damage.earned" (objectArg the PlayerPawn): what Gun Bonsai's upgrades multiply that player's damage by, in
		// thousandths (1000: nothing), measured over about his last minute of fire (PerPlayerStats RSQ_EarnedMult). RSQ
		// Miniboss takes it out of the damage it sizes a miniboss's life from, so a leveled gun shortens the fight (2026-12-19)
		if (request == "damage.earned") { let es = TFLV_PerPlayerStats.GetStatsFor(PlayerPawn(objectArg)); return es ? int(es.RSQ_EarnedMult() * 1000) : 1000; }
		// "expanded": 1 while Expanded Gun Bonsai is on (RSQ Miniboss shows its helmet only then)
		if (request == "expanded") return RSQGB_Growth.Expanded() ? 1 : 0;
		// "perk" (objectArg the PlayerPawn, stringArg a series card's short name, e.g. "SteadyEye"): the level that player's
		// card RSQGB_Upgrade_<name> works at now (Overcharge included; 0 when switched off). 0 always while Expanded Gun Bonsai
		// is off, so a mod that asks changes nothing for a player who did not opt in.
		if (request == "perk") return RSQGB_Series.Perk(PlayerPawn(objectArg), stringArg);
		// "reroll.take" / "reroll.pick" / "reroll.count" (play; reroll.zs): one upgrade of a gun for another
		if (request == "reroll.take") return RSQGB_Reroll.Take(Weapon(objectArg), stringArg, intArg);
		if (request == "reroll.pick") return RSQGB_Reroll.Pick(Weapon(objectArg), stringArg);
		if (request == "reroll.count") return RSQGB_Reroll.Count(objectArg, intArg);
		return RSQGB_Read.IntOf(request, intArg, objectArg);
	}

	override String GetString(String request, String stringArg, int intArg, double doubleArg, Object objectArg, Name nameArg)
	{ return request == "reroll.offer" ? RSQGB_Reroll.Offer(objectArg) : RSQGB_Read.StrOf(request, intArg, objectArg); }

	override int GetIntData(String request, String stringArg, int intArg, double doubleArg, Object objectArg, Name nameArg)
	{ return RSQGB_Read.IntOf(request, intArg, objectArg); }

	override String GetStringData(String request, String stringArg, int intArg, double doubleArg, Object objectArg, Name nameArg)
	{ return RSQGB_Read.StrOf(request, intArg, objectArg); }
}

// Read-only, field reads only (no Gun Bonsai method is called), so it is safe from any scope.
class RSQGB_Read
{
	static clearscope TFLV_PerPlayerStats StatsOf(Actor pawn)
	{
		if (!pawn || !pawn.player) return null;
		let h = TFLV_EventHandler(StaticEventHandler.Find("TFLV_EventHandler"));
		if (!h) return null;
		for (int p = 0; p < MAXPLAYERS; ++p)
		{
			if (playeringame[p] && players[p].mo == pawn) return h.playerstats[p];
		}
		return null;
	}

	static clearscope TFLV_WeaponInfo FindIn(TFLV_PerPlayerStats stats, Weapon w)
	{
		if (!stats) return null;
		for (int i = 0; i < stats.weapons.Size(); ++i)
		{
			let info = stats.weapons[i];
			if (info && info.Holds(w)) return info;     // the one axe: either hand's version (WeaponInfo.Holds)
		}
		return null;
	}

	// The record for objectArg (see the header). Hand records are checked against what the hand
	// really holds, as Gun Bonsai's own GetInfoForHand does.
	static clearscope TFLV_WeaponInfo InfoOf(Object o, int hand)
	{
		let w = Weapon(o);
		if (w)
		{
			// Owned: the owner's records. On the floor (dropped): whichever player's record still
			// names this very weapon -- Gun Bonsai keeps it bound until the gun is picked up again.
			if (w.owner) return FindIn(StatsOf(w.owner), w);
			let h = TFLV_EventHandler(StaticEventHandler.Find("TFLV_EventHandler"));
			if (!h) return null;
			for (int p = 0; p < MAXPLAYERS; ++p)
			{
				let info = FindIn(h.playerstats[p], w);
				if (info) return info;
			}
			return null;
		}
		let pawn = Actor(o);
		if (!pawn || !pawn.player) return null;
		let stats = StatsOf(pawn);
		if (!stats) return null;
		Weapon held = (hand == 1) ? pawn.player.OffhandWeapon : pawn.player.ReadyWeapon;
		let info = (hand == 1) ? stats.infoForOffhandWeapon : stats.infoForCurrentWeapon;
		if (held && info && info.Holds(held)) return info;
		return null;
	}

	static clearscope int IntOf(String request, int hand, Object o)
	{
		if (request == "loaded") return 1;
		if (request == "hand")
		{
			let w = Weapon(o);
			if (!w || !w.owner || !w.owner.player) return -1;
			if (w.owner.player.ReadyWeapon == w) return 0;
			if (w.owner.player.OffhandWeapon == w) return 1;
			return -1;
		}
		if (request == "player.level") { let st = StatsOf(Actor(o)); return st ? int(st.level) : -1; }
		let info = InfoOf(o, hand);
		if (!info) return -1;
		if (request == "level") return int(info.level);
		if (request == "xp") return int(info.XP);
		if (request == "xp.next") return int(info.maxXP);
		if (request == "xp.permille") return info.maxXP > 0 ? clamp(int(1000.0 * info.XP / info.maxXP), 0, 1000) : 0;
		if (request == "count") return info.upgrades ? info.upgrades.upgrades.Size() : 0;
		return 0;
	}

	// The name without Gun Bonsai's colour codes (TEXTCOLOR_ESCAPE, then one letter or [Name]),
	// and the first code's colour.
	static clearscope String, String Clean(String s)
	{
		String res = "", col = "";
		int n = s.Length();
		for (int i = 0; i < n; ++i)
		{
			int c = s.ByteAt(i);
			if (c == 0x1C && i + 1 < n)
			{
				String code;
				if (s.ByteAt(i + 1) == 0x5B)   // '['
				{
					int close = s.IndexOf("]", i + 2);
					if (close < 0) close = n - 1;
					code = s.Mid(i + 2, close - i - 2);
					i = close;
				}
				else { code = s.Mid(i + 1, 1); ++i; }
				if (col.Length() == 0) col = code;
				continue;
			}
			res = res .. s.Mid(i, 1);
		}
		res.Replace(":", "/"); res.Replace("|", "/");
		col.Replace(":", "/"); col.Replace("|", "/");
		return res, col;
	}

	static clearscope String StrOf(String request, int hand, Object o)
	{
		let info = InfoOf(o, hand);
		if (!info) return "";
		if (request == "name") return info.wpn ? info.wpn.GetTag() : "";
		if (request != "upgrades" || !info.upgrades) return "";
		String res = "";
		for (int i = 0; i < info.upgrades.upgrades.Size(); ++i)
		{
			let u = info.upgrades.upgrades[i];
			if (!u) continue;
			String cls = u.GetClassName();
			String nm, col;
			[nm, col] = Clean(StringTable.Localize("$" .. cls .. "_Name"));
			if (res.Length()) res = res .. "|";
			res = res .. String.Format("%s:%d:%d:%s:%d:%s", nm, u.level, u.max_level, cls, u.enabled ? 1 : 0, col);
		}
		return res;
	}
}
