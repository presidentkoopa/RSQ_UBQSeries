# A7: HIS GUNS LEVEL, IN OUR GUN BONSAI (plan written 2026-12-24 02:37; CODED 02:45 on `companion-levels`, NOT COMPILED)

WHAT CHANGED FROM THE PLAN BELOW WHEN IT WAS CODED: no claim bracket was needed. Gun Bonsai VR already looks up "who
claimed this inflictor" first (`FindProvenance`), so the marine himself is claimed for the gun in his hands
(`RsqFriendClaim`), and each missile of his for the gun that fired it. So every blow he deals, with gun, butt, fist,
blade or whip, pays the gun in his hands. The four NOT YET READ items were read. The upgrade list is by class name
in `WeaponInfo.zsc` (`rsqFriendOk`). His guns are not on the gauges or the status screen.

His words. 02:02, asked how good his guns should be: "A system of his own". 02:32: "levelling first, big job and i've
l\ess fable than i do opus". 02:33: "gunbonsai, ours, RSQ GBOVR, the one with offhand support".
So: his guns level INSIDE RSQ Gun Bonsai VR (`GunBonsaiOffhandVR/`), each with a record of its own, beside the records
of the player's two hands. Same XP rule, same level costs, same upgrade cards, chosen on the same screen.
THIS CHANGES RSQ Gun Bonsai VR (its `ca.ancilla.bonsai/` core and its `rsq/` service). His word names it as ours.

## What was read (2026-12-24; file and line as they stood)
- `ca.ancilla.bonsai/EventHandler.zsc` 329-343 `GetPlayerDamageSource`: XP is paid for damage whose SOURCE is a player.
  With His Kills Are Yours on, his damage is `DamageMobj(self, leader, ...)`: source the player, inflictor the marine.
  So today his hits already pay one of the PLAYER's guns. With Credit off nothing is paid.
- `PerPlayerStats.zsc`: `weapons` is the list of records (`TFLV_WeaponInfo`), each bound to a Weapon OBJECT (`wpn`).
  `GetInfoFor` 624 (by object), `GetOrCreateInfoFor` 705, `BindExistingInfoTo` 734 (an orphaned record may be taken
  by another weapon of its class), `PruneStaleInfo` 751 (a record whose weapon is gone is dropped; the one axe's is
  kept by key: the precedent for a record that outlives its weapon objects).
- THE CLAIM BRACKET, 220-229, `PushClaim` 993, `PopClaim` 1000, read at 1075 (`HandOfShot`) and 1282 (the provenance):
  a mod pushes a Weapon, deals damage, pops; damage inside whose inflictor is the player or nothing belongs to that
  weapon. `PushClaim` refuses a weapon the player does not own. Service door: `rsq/zscript/core.zs` 357,
  `RSQ_MeleeUpgradeService` "credit.push" / "credit.pop". Cleared once a tic (`ResetHitscanBracket` 985).
- `WeaponInfo.zsc`: `Init` 43, `Rebind` 57 (class name, type inference, BONSAIRC, level cost), `AddXP` 250, `Fanfare`
  267 and `StartLevelUp` 306 (both stop when `wpn` or `wpn.owner` is null: a level then WAITS), `FinishLevelUp` 346
  (pays the player 1 player XP, logs, LegenDoom). `StartLevelUp` gives `wpn.owner` a `TFLV_WeaponUpgradeGiver` with
  `wielded = the record`: that item offers the cards or picks one.
- `EventHandler.zsc` 196-214 `ShowInfo`: the info key serves a waiting level of the main hand, then the off hand,
  then the player's own.
- NOT YET READ, read before coding: `TFLV_WeaponUpgradeGiver` (what it reads of `wielded.wpn`), GBOVR's level-up
  screen title, `TFLV_VR_Attribution.Claim` (for his rockets), every loop over `weapons` (12 lines in
  `PerPlayerStats.zsc`: `Dominant` 130, `MapMVP` 479, the menus), `UPGRADES.md` for which upgrades act through the
  damage of a hit (those work for him) and which act on the player's own weapon or ammo (those do nothing for him).

## The design
1. A RECORD FLAGGED AS A FRIEND'S. `TFLV_WeaponInfo`: `bool rsqFriend; string rsqFriendName`. Found by weapon CLASS
   among the friend records (`FriendInfoFor`), never by `BindExistingInfoTo` (the player's own gun must not inherit
   it), never pruned (as the one axe's), skipped by `Dominant` and `MapMVP` (the player's Map Clear bonus is his).
2. HIS WEAPON OBJECT. A record needs a live Weapon object (the upgrade cards ask the weapon what it is). The marine
   fires no Weapon class and is made anew each map. So for each gun he owns he keeps ONE Weapon actor of that class
   LOOSE in the map: not in his pockets (a weapon pack's Weapon code runs every tic in whoever holds it and expects a
   player), not pickable (`bSpecial` off), not drawn, out of the blockmap, `master` = him. Made again each map; the
   record is rebound to the new object by class. TO CHECK ON THE RIG: that no other series mod (Gun Cards, Distance
   Grab, the item glows) reacts to that hidden weapon.
3. THE DOOR. `RSQGB_Service` (rsq/zscript/service.zs): "friend.push" (objectArg his Weapon object, intArg the player
   number, stringArg his name) and "friend.pop": the claim bracket for a friend: no ownership test, and damage inside
   whose inflictor is the weapon's `master` (him) belongs to that record. `HandOfShot` answers no hand for it.
4. HIS SIDE (`Companion/zscript/rsqco/levels.zs`): every blow of a gun of his is dealt between push and pop (Fire's
   hitscan and saw; his rockets through `Attribution.Claim` if that reads cleanly, else said plainly that they still
   pay the player's gun). Only with His Kills Are Yours on: with it off nothing of his is paid, as today.
5. A LEVEL OF HIS IS CHOSEN BY THE PLAYER, ON THE SAME CARDS. `StartLevelUp` for a friend record gives the giver to
   the PLAYER. `Fanfare` flashes and logs for the player with his name ("MARINE'S SHOTGUN"). `ShowInfo` serves a
   friend's waiting level after both hands. With Gun Bonsai's "choices per gun level" at 0 or 1 it is picked for him.
6. WHAT A LEVEL DOES FOR HIM. An upgrade that acts when a hit lands (more damage, fire, poison, acid, lightning,
   explosive hits: Gun Bonsai runs those from the player's record list on the damage event, and his damage names the
   player as its source) works unchanged. One that acts on the player's own weapon, ammo or body would do nothing or
   help the player: those are not offered on a friend record (a list by class name, from `UPGRADES.md`).
7. NOT PAID: his gun's level gives the player no player XP (this lane's call: the player's level is the player's).
8. SEEN: the level and XP of the gun in his hands in his debug line; a row for his guns on GBOVR's status screen only
   if that screen lists records generally (to be read).

## Cost, as told to him
The biggest single item so far: four files of Gun Bonsai VR's core and service, one new file and three hooks in the
Companion, scenes for the check. About four to six of the ten-minute turns. Cheaper, declined at 02:02: his shots
take the multiplier the player's upgrades give the player (one service call, one turn).

## Order of work (a branch `companion-levels` off `main`; NOT TESTED, NOT COMPILED on every commit)
a. Read the four NOT YET READ items. b. GBOVR: the flag, `FriendInfoFor`, the claim, the loops, `ShowInfo`, the
service door. c. Companion `levels.zs`, the hooks in `marine.zs` Fire, the hidden weapon objects, a switch and a
menu row. d. `tools/nameclash.py`; merge into `companion-check-2`; scenes in `tools/checktest3`; the notes.
A check must build RSQ Gun Bonsai VR from the branch too.
