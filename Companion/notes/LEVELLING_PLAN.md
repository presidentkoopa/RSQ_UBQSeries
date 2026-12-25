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

## WHAT IS THIN, AND OWED (the owner, 02:48, on the report of the first pass: "some of this seems thin for Full Version, justify your decison making")
The first pass (02:45) is the core: a record for each of his guns, his hits paid to it, his level-up served to the
player. It was called the full version and is not. Owed, in this order, on `companion-levels`:
1. PROJECTILE UPGRADES WERE LEFT OUT ON AN ASSUMPTION, NOT A READING. His missiles name the player as their target and
   are claimed for his gun before Gun Bonsai first sees them, so homing, high velocity, bouncy, piercing and
   fragmentation shots may simply work on his rocket launcher and plasma gun. READ Gun Bonsai's projectile path
   (`OnProjectileCreated`, where the handler meets a new missile) and open every upgrade that does.
2. RAPID FIRE acts on the player's weapon, so it was dropped. It can be his: his own rate of fire read from his
   record's Rapid Fire level (the service's `upgrades` answer, for a friend record). The same look at every other
   dropped upgrade: can his side do what it does?
3. HIS BUTT, FIST, BLADE AND WHIP PAY THE GUN IN HIS HANDS. A shortcut. Only what the gun fires should pay the gun:
   claim around `Shoot` and let go after it.
4. HIS LEVELS CANNOT BE SEEN ANYWHERE but in a message when one is gained. Owed: his guns on Gun Bonsai VR's status
   screen (level, XP, upgrades), and the level of the gun in his hands where the player can see it.
5. NO RESPEC of a gun of his.
6. WHETHER HIS GUN'S LEVEL PAYS THE PLAYER PLAYER XP was this lane's call (no). Asked of him at 02:50.
7. THE HIDDEN WEAPON OBJECTS are a workaround taken without a second look. Before the check: read what RSQ Gun Cards,
   Distance Grab and the weapon pack do with a Weapon actor that appears in a map, and whether a record can be kept
   without a live object between level-ups (made only while his cards are being picked).

## HIS ANSWER, 02:55 (his words in quotes; this is the work list for the levelling, in this order)
"as long as he earns his own xp for what he does, right?"
  YES, AND IN BOTH SETTINGS. With His Kills Are Yours on it does already. With it off his damage names HIM as its
  source, and Gun Bonsai's own rule pays a friend's damage to his player when the friend's `FriendPlayer` is set
  (`EventHandler.zsc` 341 to 343). TO DO: set the marine's FriendPlayer to his leader's number + 1 (read first what
  else the engine does with FriendPlayer on an actor that does not use A_Chase), and drop the Credit test in `LevelsOn`.
1. Projectile upgrades left out on an assumption: "inexcusable". READ the projectile path, open every upgrade that works.
2. Rapid Fire dropped: "inescusable". His own rate of fire reads his record's Rapid Fire level. Go through EVERY
   upgrade not on his list the same way: can his side do what it does? Write the answer for each in the file.
3. His butt, fist, blade and whip paying the gun in his hands: "not a bad idea, actually". KEEP.
4. "he will need his own GBOVR status screen that can be seen... how? double press USE while close? hand on
   shoulder? what do you think?" THIS LANE'S ANSWER, GIVEN TO HIM 02:58: Use on him TWICE within a third of a second
   (the first press does what one Use does today, stay or come, or a hand up if he is down; the second takes that
   order back and opens his screen), because it needs no art, works without the headset too, cannot be made by
   accident in a fight, and leaves the hand on his shoulder for "hold him back" (work order E1). Also a row in his
   options menu and a key (`rsqco_levels_show`). The screen is Gun Bonsai VR's own status screen, opened on HIS
   records. WAITS for his yes or another choice before the gesture is coded; the screen itself does not wait.
5. "if we can respect in the Break Room (RSQ ArcadeEngine) hopefully he can too (also he needs to learn how to play
   the minigames... definately he needs behavior routines for the Break Room)". TO DO: read how the Break Room's
   respec is asked of Gun Bonsai VR (its `Respec`, Arcade Systems' kiosk) and offer his guns there too. THE BREAK
   ROOM ROUTINES AND THE MINIGAMES ARE THEIR OWN JOB (work order D1; `notes/ARCADE_GAMES.md` has the plan per game):
   after the levelling.
6. "some RSQ Mods may not apply to him, like GunCards". So his hidden weapon objects must be nothing to those mods:
   read what Gun Cards, Distance Grab and the weapon pack do with a Weapon actor in a map, and keep his out of it.
   "our Forge2 weapons should have ammo-on-gun display, maybe his should be player facing?" TO DO: read how the
   Forge2 guns show their ammo on the gun and whether his gun pieces carry it; his turned to face the player.
   "we have RSQ Visual Rewards, so maybe he can have a HP bar and a \" Lv. 2 \" or something." TO DO: read RSQ Visual
   Rewards' world words (`RSQVR_Service` "worldword") and its bars; over him, his health and the level of the gun in
   his hands, with Visual Rewards' own art and a switch.
   "And his options menu can allow players to steer things like his gun level ups counting towards us." TO DO: a row,
   His Levels Count For You (off by default: ask him which default), read by Gun Bonsai VR through the friend record.
   "GBOVR had a heavy optimization pass recently so let's pay attention when it comes to coding his." TO DO BEFORE
   ANY MORE CODE IN IT: read that pass (the 2026-11-27 PERFORMANCE notes in `PerPlayerStats.zsc`: the memo of the
   resolver, `rsqProvRev`, the services found once) and check the first pass against it: `RsqFriendClaim` changes a
   provenance record in place (does the memo see it?), `RsqFriendInfoFor` walks the list on every claim, the
   Companion asks the service on a shot. Nothing of his may run per pellet or per hit that a player's does not.

## SECOND PASS, CODED 03:09 (branch `companion-levels` b104dcc82, merged into `companion-check-2` ee288de80). NOT COMPILED
What was read first (items 0 to 2 of his list), and what it changed:
- THE OPTIMIZATION PASS. `PerPlayerStats.zsc` 242 to 268 (one credit answer a hit: the memo is keyed on tic, shot,
  victim and the two stacks), 877 (`ParentProvenanceKept`, keyed on `rsqProvRev`), 1060 (services found once).
  THE FIRST PASS AGAINST IT: a claim changes a record in place, never between the three questions of one hit, and the
  record stays the same object, so both memos hold. TWO THINGS WERE WRONG AND ARE FIXED: every other caller of
  `RSQGB_Service` (the HUD, RSQ Wheel) paid four name compares for the friend requests, now one test of two letters;
  `RsqFriendInfoFor` made a class-name string at every claim and missile, now it finds the same object first.
  What a hit of his costs Gun Bonsai is what a hit of the player's costs: the same three questions, one memo.
- HIS OWN XP IN BOTH SETTINGS, AND NOT BY FriendPlayer. The engine reads FriendPlayer only in its own chase and look,
  the seeker check, teams and spectral damage (p_enemy.cpp 1119, 1834, 2470; p_mobj.cpp 3591, 7602 to 7717;
  p_interaction.cpp 1199), none of which he uses. BUT THREE SERIES MODS READ IT and take a FriendPlayer's kills for the
  player's: Arcade Systems `bestiary.zs` 299, RSQ Miniboss `handler.zs` 442, RSQ SlowMo `clock.zs` 2446 and `down.zs`
  645. Setting it would have made His Kills Are Yours half-on for them when it is off. INSTEAD: RSQ Gun Bonsai VR's
  `RSQGB_FriendProxy` (service.zs), an item his first claim hands him. `GetPlayerDamageSource` reads it (XP), and its
  `ModifyDamage` hands what he deals in his own name to the player's record first, so the gun's damage upgrades act
  (the engine asks the ATTACKER's items: p_interaction.cpp 1225). It lapses a minute after his last claim.
- THE PROJECTILE PATH. `EventHandler.zsc` WorldThingSpawned calls `OnProjectileCreated` for a missile whose target is a
  PlayerPawn; it runs when the missile first ticks, after his claim on it (dthinker.cpp 602 to 621). With His Kills
  Are Yours on his missile's target IS the player, so only the list kept the upgrades from him. With it off: one new
  branch there for a missile whose master is a weapon object whose master is its target.

EVERY GUN UPGRADE, AND WHETHER A GUN OF HIS TAKES IT NOW (Beam and the five melee ones: coded 2026-12-25, his bare hands have a record of their own; levels.zs head):
| Upgrade | His gun | Why |
|---|---|---|
| Weapon Damage, HE Shots, Explosive Death, Submunitions, Aggressive Defence, fire / poison / acid / lightning and their masteries | yes (first pass) | they act on the hit |
| Bouncy, High Velocity, Piercing, Homing | YES NOW | they change the missile when it is born; Gun Bonsai does it to his |
| Fragmentation | YES NOW | marks the missile; the fragments come on the hit |
| Decoy Flares | YES NOW | draws off the seekers hunting the one who fired: HIM (`WeaponInfo.RsqPawn`) |
| Rapid Fire | YES NOW | it speeds up a weapon sprite and he has none: he reads the level ("friend.upgrade") and fires 1 + level/2 times as fast (`LevelGap`) |
| Elemental Synthesis | YES NOW | it asked "the gun in your main hand"; for a friend's gun it now asks the gun being paid |
| Beam | NO | it turns the bullet's damage into a rail shot fired by the engine's monster rail call from the PLAYER, along the player's aim. From him it needs his aim and a look at whose XP the rail is. Can be done; needs a rig run to do it right |
| Cleave, Sweep, Shield, Swiftness, Dark Harvest | NO | melee weapons only, and each measures from or rewards the body that holds the weapon, which Gun Bonsai takes to be the player (Cleave and Sweep: within reach of YOU; Dark Harvest heals YOU; Swiftness stops time for YOU; Shield guards YOU). Each would need rewriting for a holder who is no player |
The other eleven (Blast Shaping, Player Damage, Tough as Nails, Bandoliers, Thorns, ECM, Intuition, Indestructable,
Hazard Suit, Juggler, the three Leeches) are upgrades of YOUR BODY, never of any gun.

THIN, FOUND IN THIS PASS, NOT FIXED (to see on the rig):
- A BLAST AN UPGRADE OF HIS SETS OFF (HE Shots, fragments, a chain) is spawned in the PLAYER's name: the upgrades' code
  takes a PlayerPawn there (`OnKill(PlayerPawn ...)`, Lightning's `target.player`). Its XP goes where the player's own
  blasts go: the gun in a hand of the player (`ResolveCredit`'s last rule). The hit itself and burn, poison, acid and
  shock over time pay HIS gun (`Dot.zsc` 122 carries the gun). Fix when it can be run: the blast's record at its spawn.
- The player's BODY upgrades (Player Damage) act on his hits too, as they did in the first pass with the setting on.
- He must be able to carry an item. He is no player; a missile carries Homing's helper the same way.
STILL OWED from the list above: 4 his status screen (waits for the owner's word on the gesture), 5 respec in the Break
Room, 6 the other mods and his hidden weapon objects, ammo on his gun facing the player, a health bar and "Lv. 2".
DONE from it: his levels counting for the player (`rsqco_levels_count`, menu His Levels Count For You, off).

## HIS ANSWERS, 03:12 (asked with the question dialog; his words in quotes)
- How his Gun Bonsai screen is opened: "Both". Use on him twice now (with a menu row and a key); the hand on his
  shoulder added after he has worn him (it cannot be checked on the rig).
- His Levels Count For You: "Off by default, and lets use rsq fxlab to have fun with his model when he levels a gun
  or himself". The default stays off. NEW, OWED: when a gun of his gains a level, an effect on HIS MODEL from RSQ
  FXLab (read FXLab's service and what it can put on an actor first; its own effects and art, nothing invented), with
  a switch. "or himself": he has no level of his own yet. THIS LANE'S READING, TO TELL HIM, NOT YET CODED: his own
  level is counted as Gun Bonsai counts the player's, one step for each level any gun of his gains; shown as the
  "Lv." over him. If he means something else he will say.

## ITEM 6, CODED 03:24 (`companion-levels` 9d9680f29, `companion-check-2` 58d614014). NOT COMPILED
"some RSQ Mods may not apply to him, like GunCards": his hidden weapon objects and the other mods. READ:
| Who | What it does with a gun lying in a map | His object |
|---|---|---|
| RSQ Melee `slappers.zs` 83 to 90 | with Slappers on, DESTROYS any gun spawned without an owner | was at risk |
| Glow In The Dark `things.zs` 199 to 208 (and Texture Lights' copy) | lights loose guns at item level 3 (default 1) | was at risk: a stray light |
| RSQ Score `melee.zs` 1045, 1167 | a gun born within 2 s beside a fresh corpse is noted as its drop (a list of 32) | harmless, still so |
| Gadgets `drops.zs` 38, FlashFlare `handler.zs` 845, Grenade `scatter.zs` 31, Arcade `ambush.zs` 596 | scatter beside pickups: only `bSpecial` ones with no owner | never (not `bSpecial`) |
| RSQ Gun Cards `card.zs` 774, `cnd.zs` 383 | keys only; a player's missiles only | never |
| RSQ Saber's Force `ubqs_force.zs` 518 to 531, RSQ Distance Grab | found through the blockmap | never (out of it) |
| Vanilla Doom VR 0.99.10 (the staged pack) `vdvr_gun.zs` 72 to 92, `vdvr_fx.zs` 312 | its gun class does nothing a tic, nothing with an owner until attached; its spawn hook reads rockets and plasma only | never |
THE FIX, his side only: each object's `Owner` is set to him, without its being put in his pockets. Every reader above
passes over an owned item, and the engine runs no world code on one (`inventory.zs` 96 to 118). If something still
takes one away three times in a map, that gun's levelling rests for the map and he says so once.
NOT READ: any weapon pack but Vanilla Doom VR. A pack whose weapon's own Tick expects its owner to be a player would
stop the game with this; the two weapon sets in this repo were not read for it.

## ITEM 6 AGAIN, 03:32: ANY WEAPON PACK (`companion-levels` 542429c05, `companion-check-2` a7b43fd36). NOT COMPILED
His word, 03:30: "He will need to use whatever weapon pack I use ... in time there will be a dozen or more." The owner
mark of 03:24 had one hole, said then: a pack whose weapon expects a player as its owner. IT IS REPLACED. His hidden
weapon object is moved, before its first tic, to list 20, one of the lists the engine never runs (the series parks its
own things on 21 to 30: RSQ Gore 26, RSQ Grapple 22). Read in the engine, dthinker.cpp 80 to 92, 803 to 811, 1035 to
1045: its Tick and frames never run (so nothing of ANY pack's weapon code runs after BeginPlay, which every pickup of
the class runs when a map places one); it is never announced (no PostBeginPlay, no WorldThingSpawned: Melee's Slappers,
the item lights, Score's drop note never hear of it); a search of the map's items walks the running lists only and does
not reach it. No owner, no pockets. The table above stands as what was read; its "was at risk" rows are closed this way.

## ITEM 9, PART CODED 03:37 (`companion-levels` 8bea28848, `companion-check-2` b98b385fc). NOT COMPILED
READ: RSQ Visual Rewards `rsqvr/service.zs` (head, and 102 to 111), `rsqvr/words.zs` 258 to 337, `rsqthp/handler.zs` 437
to 445. ITS WORDS take any actor: a held word ("word.hold"), a one-off word ("word"), a ring and stars ("pop").
ITS HEALTH BARS DO NOT: `Eligible` takes a monster or a player's own body, and he is neither (he is +FRIENDLY without
ISMONSTER); it has the look for a friend (Ally Colour: the blue bar with the heart, `bar.zs` 263, 359, 451) and no
request that gives a bar to a named actor.
CODED: HIS OWN LEVEL = one for every 3 levels his guns have gained (Gun Bonsai VR's own step for the player; a new
request "friend.own" in `RSQGB_Service`). "LV n" held over him from level 1 on, and LEVEL UP! with the ring when a gun
of his gains a level (larger when he himself does): Visual Rewards' own words, in his laser's colour. Cvar
`rsqco_levels_tag`, menu His Level Over Him (on). The tag is set when he next claims a blow.
NOT CODED, WAITS FOR HIS WORD: the health bar. It needs ONE new request in RSQ Visual Rewards (a bar for a named actor,
in its ally look). This lane may not change Visual Rewards without his word.
TO SEE: whether the Word Font has digits ("LV 2").

## ITEM 9, THE HEALTH BAR, CODED 03:51 (branch `companion-hp-bar` 873a54f93, in `companion-check-2` 5388d3128). NOT COMPILED
His word, 03:40: "Yes but invent no new art". CHANGES RSQ VISUAL REWARDS: one request, `RSQVR_Service` "bar" (objectArg
the actor, intArg 1 or 0). `rsqthp/handler.zs`: `AskBar` hands the actor a marker (`RSQTHP_BarAsked`) and tracks it;
`Eligible` takes an actor that is no monster when it carries the marker. No art added: it is the monsters' own bar by
the player's settings (it shows when he is hurt or aimed at; a friend's has the heart; blue with Ally Colour on).
His side: `bar.zs` asks once when he is made; cvar `rsqco_bar`, menu His Health Bar (on).

## FXLAB AT A LEVEL-UP: READ 04:04, NOT CODED, WAITS FOR HIS WORD
His word, 03:12: "lets use rsq fxlab to have fun with his model when he levels a gun or himself". READ: `lab/fx_lab/`
has two experimental packs, RSQ FX Lab: Hits (`hits/`, pk3/RSQ_FXLab_Hits.pk3) and RSQ FX Lab: Guns (`guns/`,
pk3/RSQ_FXLab_Guns.pk3). NEITHER CAN BE ASKED FOR ANYTHING: no Service and no network event in either
(`hits/zscript/rsqfxh/handler.zs`, `guns/zscript`). Hits' effects are functions of its own handler that fire on what it
sees itself (a tiered monster dying, a Boss dying, a wall splat, an explosion); Guns swaps the skins of BD22 VR
Reloaded's guns, found by name. WHAT FITS HIS LEVEL-UP, all of it FX Lab's own art:
- Hits: the Boss finale's loot-beam pillar and its rainbow pixel wave (`finale.zs`, `fx.zs` Wave), in his colour, at
  his feet. NEEDS one small Service in FX Lab: Hits (a request that plays them at an actor). A change in that mod.
- Guns: the Gold Shimmer shader on his armour for a few seconds. NEEDS gold copies of his body's skins, which FX Lab's
  own tool makes for guns from their skins: new files made from his existing skins. HIS CALL whether that is "invented".
Until he says: the level-up over him is RSQ Visual Rewards' LEVEL UP! and ring (coded 03:37).

## HIS STATUS SCREEN: ON `main`, RUN AND SEEN 2026-12-24 08:51
His word 08:40: "rig confirmed is good enough for me, code that screen, how do you vision it". Use on him twice (`Companion/zscript/rsqco/status.zs`):
the second press takes the first's order back and opens it; also "Show His Guns And Levels" in his options. No key. The screen is Gun Bonsai
VR's (`rsq/ui/friend_menu.zs`), in its own look: the man and all his guns, the gun the cursor is on, all its upgrades. What it changes goes by
"rsqui-friend" (`dispatch.zs`). Test: scene 71, `console_short.txt`. HIS WORD 08:48: "remove HIS OWN LEVEL and HIS OWN GUNS stop inventing dialogue": the screen has no words but those the player's own
screen and Gun Bonsai already use. KEEP IT SO. Seen: Use twice (the order taken back), the guns, an upgrade switched off, the cards of a waiting
level, one picked, the options row. After that launch one label (OVERCHARGE) was made smaller: not run. A gun with no picture of its own shows
"?", as on the player's screen (Vanilla Doom VR's guns have none). HIS NAME is "still WIP" (08:46): it stays "The marine" until he says.
What was read before it was coded:
Gun Bonsai VR's status screen (its own `menu/StatusDisplay.zsc` 15 to 35, and the series' skin `rsq/ui/menus.zs` 187,
247, `data.zs`) is built on "the gun in hand 0 or 1" (`PerPlayerStats.GetInfoForHand`, `menuHand`) from end to end.
That function is also what pays a hit to a hand, so it must not be made to answer with his gun. THE WAY: the screen
gets a third source beside the two hands, his records, one page a gun. Next turn's job.

