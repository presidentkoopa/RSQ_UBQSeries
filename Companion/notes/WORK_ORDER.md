# The work order (opened 2026-12-23 13:55)

His words, 13:55, with a picture of the list from `FURTHEST.md`: "you are clear to make changes to get the work order done,
, use agents if you want, sue a work flow, check your workj the the survey and engine source. get us the best buddy we can
have. set reminders to continue every ten minutes".

SINCE 14:18: CODE ONLY, NO CHECKS UNTIL HE SAYS; A NEW BRANCH FOR EACH FEATURE (his words, in HANDOFF.md). Each item below
that is coded after 14:18 names its branch; what it needs tested is in `TO_TEST.md`. Before 14:18 each item was looked up,
built, checked on the rig and pushed to `main`. Nothing goes into RSQ_EngineSurvey. Another mod's file is changed only
where the item cannot be done on his side, and the change is said in the commit and here.

Status words: DONE (built, checked on the rig, on `main`) · CODED (on its branch, RUN ON THE RIG 12-23 (TO_TEST.md)) · PART · NEXT · WAITS (on what).

## A. His guns and his inventory (asked 12:41, 13:15; Forge2 ready 13:53)
| # | Item | Status |
|---|---|---|
| A1 | Read every loaded pack's `RSQCOGUN` (Forge2's format as shipped) into a table; his own shotgun as one of them | DONE 14:05. Rig: Vanilla Doom VR 0.99.10's lump: 8 guns, 9 attachments, every piece found |
| A2 | His body shows any gun of the table from its pieces: slide, hinge, spin, magazine, flash; his wrists where the gun says; three ways to hold (shoulder, pistol, low) | DONE 14:10. Rig: all eight, carried and aimed, one side only: `renders/gunrack.png`. Not looked at closely: his fingers on each grip, the pistol's second hand |
| A3 | He fires by the gun's numbers: pellets, spread, damage steps, rate, magazine and reload; missiles; the saw. His rules stay (never through you, your kills) and a rocket is never fired where its blast reaches you or him | DONE 14:12 but the saw. Rig, a walked fight on MAP01, 50 s each: pistol 26 shots 1 reload, super shotgun 10 and 10, chaingun 57, rocket 13 (held 147 times by the blast rule), plasma 34, BFG 8; his own shotgun with no pack 16 shots 11 kills as before. THE SAW cuts only what walks into it: he does not close in yet (B1) |
| A4 | Inventory: he holds real items. When you pick up a gun he has one too; your ammo pickups give him his share; he takes nothing off the floor | DONE 14:30. His ammo is Doom's own items in his inventory; the guns he has are a list of his (a set's Weapon class runs player code and is not safe on him: Forge2 `zscript/vdvr_gun.zs`). His sidearm never runs dry. Menu: His Guns. Rig, the real 418 MB pack: pistol from the start, the double and the chaingun when given, 20 Clip / 8 Shell / 50 rockets / 300 cells matched as the player got them |
| A5 | He picks the gun for the job (distance, what it is, what he has rounds for) | DONE 14:30, lightly checked: same run, he went from the pistol to the chaingun and stayed on it for zombiemen and imps. The scores are this lane's; not seen: a close big monster (the double), a far big one (rockets), a boss (the BFG) |
| A6 | Attachments shown on his gun and counted (quiet, spread, long) | CODED 12-24 02:28, branch `companion-attachments`, in `companion-check-2`, NOT TESTED, NOT COMPILED. Every one you carry is shown on his gun's mounts and counted. EARLIER: NOT CODED. READ 12-23: everything it needs is already read from the pack's `RSQCOGUN` lump (`guns.zs`, the `attach` lines: the item you carry, the piece to show, the mount and sizes it fits, and what it gives: quiet, long, spread, kick, hurt, more, light, laser; each gun's mounts with their places). Nothing uses it yet: his gun is drawn bare and fires by the gun's own numbers. Buildable with no art (the pieces are the pack's own) and no change to any other mod. WAITS on his word for one thing: WHICH attachments he has (every one you carry, as his kit does with guns, is the natural rule). Can only be checked with the real 418 MB pack. HIS WORD 12-24 02:02: "Every one you carry". CODED 12-24 02:28, branch `companion-attachments`, in `companion-check-2`, NOT TESTED (`light` is not made; the 2048 for a part-quiet shot is this lane's) |
| A7 | His guns level and take upgrades the way yours do (read Gun Bonsai VR first) | CODED 12-24 02:45 and 03:09 (second pass), branch `companion-levels`, in `companion-check-2`, NOT TESTED, NOT COMPILED. Inside RSQ Gun Bonsai VR, changed by his word; the plan, every upgrade's verdict and what is owed: `LEVELLING_PLAN.md`. OWED: his status screen, respec, bar and "Lv.", FXLab at a level-up. EARLIER: NOT CODED. READ 12-23 (`GunBonsaiOffhandVR/`: its README, `rsq/zscript/service.zs`, Gun Bonsai's own `EventHandler.zsc`). Gun Bonsai keeps a level for each WEAPON IN A PLAYER'S POCKETS and pays XP for damage whose source is a player (`GetPlayerDamageSource`, 329 to 343). He is not a player and fires no Weapon class, so NOTHING IN IT CAN LEVEL A GUN OF HIS, and its service takes only a player or a player's weapon. TWO THINGS FOUND: (1) with His Kills Are Yours on, his damage names YOU as its source, so by that rule HIS SHOOTING ALREADY PAYS XP TO YOUR GUNS (read, not run; which of your guns is paid was not followed to the end). (2) What could be built on his side alone: his gun is the twin of yours, so it can be AS GOOD AS YOURS: ask the service for what your upgrades multiply your damage by (`damage.earned`) and give his shots the same; or read your same gun's `level` and add a plain bonus a level. A levelling of his own (his own XP, his own choices) would be a new system and a menu. HIS WORD 12-24 02:02: "A system of his own"; 02:32 "levelling first"; 02:33 "gunbonsai, ours, RSQ GBOVR, the one with offhand support". 02:41 "full version". THE PLAN: `LEVELLING_PLAN.md`. CODED 12-24 02:45, branch `companion-levels`, in `companion-check-2`, NOT TESTED: his guns are records of their own inside RSQ Gun Bonsai VR (its core changed, by his word); the player picks his cards. Not done: his guns on the gauges and status screen; a respec of his |
| A8 | He reloads by hand (his word, 14:08: "make sur ehe reloads by hand too"): the left hand takes the magazine out, goes to his belt, seats a fresh one; shells into a shotgun's port; the open breech of the double | DONE 14:20. Rig, by numbers: pistol, the hand leaves the gun, is 20 units off and at his belt at the middle of the 46 tics, holding the magazine, and is back at the end; shotgun, three trips belt to port in 102 tics. In pictures (`renders/reload_pistol_and_super.png`): the double's barrels drop open and shut. NOT judged for looks: too small on the rig to see his fingers |

## B. A fighter with his own style
| # | Item | Status |
|---|---|---|
| B1 | He moves in a fight: holds a distance, strafes, changes direction, backs off (Quake 3 `BotAttackMove`, numbers in PARTNER_AI_SOURCES.md), on his captured sidestep and backing clips | CODED 14:21, branch `companion-fight-move`, RUN ON THE RIG 12-23 (TO_TEST.md) |
| B2 | Reaction time and a head that turns at a human rate | CODED 14:22, branch `companion-reaction`, RUN ON THE RIG 12-23 (TO_TEST.md) |
| B3 | Personalities as a file of numbers: Rookie, Veteran, Maniac, Guardian; a menu row | HELD TO THE END: his word of 12:40 was "that can come much later", and it stands on B1 and B2, which have not been run |
| B4 | Tandems with the series: a launched monster, a headlocked monster, a kicked monster | CODED 16:27, branch `companion-tandems`, RUN ON THE RIG 12-23 (TO_TEST.md). Rule 3 stands: what you threw up he takes to its last point of health, and the kill is yours. His to say if that should change |
| B5 | His own melee: a rifle butt when a monster is on him | CODED 14:26, branch `companion-rifle-butt`, RUN ON THE RIG 12-23 (TO_TEST.md) |
| B6 | He starts slow motion for both when he dives from a rocket (SlowMo's "start") | CODED 16:14, branch `companion-slowmo`, RUN ON THE RIG 12-23 (TO_TEST.md) |

## C. A partner you trust
| # | Item | Status |
|---|---|---|
| C1 | A laser on his gun in his own colour | CODED 14:23, branch `companion-laser`, RUN ON THE RIG 12-23 (TO_TEST.md) |
| C2 | Your LaserSight beam is how you point for him | CODED 14:27 as an order item, THAT ONE, branch `companion-that-one`, RUN ON THE RIG 12-23 (TO_TEST.md). (GO WHERE I POINT already reads your gun hand's line, which is the beam's) |
| C3 | He hands you a magazine, a medkit or a grenade when you are low | Ammo from his own and a stimpack (2 a map, from nowhere): CODED 16:01, branch `companion-hands-you`, RUN ON THE RIG 12-23 (TO_TEST.md). A grenade: not done (he holds none without `companion-grenades`) |
| C4 | Barks (needs sounds made; the rig is deaf, so his ears) | |
| C5 | Down: he drags himself toward you and holds a hand up | CODED 14:28, branch `companion-down-crawl`, RUN ON THE RIG 12-23 (TO_TEST.md) |

## D. Someone who is there between fights
| # | Item | Status |
|---|---|---|
| D1 | The break room: no shooting in it; then a seat in air hockey (Arcade Systems must offer the seat, or it is written there) | PART: the no-shooting rule CODED 14:23, branch `companion-break-room`, merged to `main` 12-23 but NOT RUN (the arcade maps were not loaded in the check). The seat in air hockey waits on Arcade Systems |
| D2 | Idle life: checks his gun, sits when you stop long, a wave when you load in, a salute at the exit | PART: a wave as a map begins and when he sees you again, and a look about and at his wrist when you both stand: CODED 15:47, branch `companion-idles`, RUN ON THE RIG 12-23 (TO_TEST.md). Checking his gun and a salute: the mocap database has neither. Sitting: its sits are onto stools |
| D3 | Trust, unseen: raised by revives, fist bumps, handing him ammo; it changes how bold he is | CODED 17:51, branch `companion-trust` (on top of the fist bump), NOT TESTED. A hand up, the kill he is owed and fist bumps raise it; left down lowers it (this lane's). "Handing him ammo" is not in: no such act exists in the pack |
| D4 | A pose for photos | CODED 17:37, branch `companion-pose`, NOT TESTED. Three held poses of a filmed routine, asked with both fists up. No order item: the series has no picture for one |

## E. Only this engine and VR
| # | Item | Status |
|---|---|---|
| E1 | A fist bump and a high five; a hand on his shoulder holds him back | PART: the fist bump CODED 17:23, branch `companion-fist-bump`, NOT TESTED. The high five (the mocap database's are walk-ins) and the hand on his shoulder: not done |
| E2 | A pulse in your controller when he goes down or calls a target | CODED 17:53, branch `companion-pulse`, NOT TESTED. Going down only: he calls no targets yet. The headset only can tell |
| E3 | His helmet camera on your wrist | NOT CODED. READ 12-23: a camera texture as a model's skin works on 17.3 (survey 12_MODEL_LOOKS 11; 16_RENDERING_WORLD 12.5: mono, one more scene render a frame, drawn only when marked as needed), and the series already does it (the weapon sets' scope, `rsq/scope_real.zs`; Arcade Systems' arena screens). THE SERIES HAS NO WRIST SCREEN. The nearest art is RSQ Gadgets' hand-held remote (`held_remote.md3`, its screen a surface of its own). RSQ Wheel already puts a card over the wrist on the watch gesture (`wr_q_watch.zs`), so the same gesture would show both. HIS WORD 12-24 02:02: "check forge2 parts kit". TO DO: look in Forge2's parts kit for a wrist screen, then build with what is there |
| E4 | A squad: a second and a third marine | |
| E5 | A director | |

## Open from before (not in his list, still true)
He has not looked at the video or worn him. A filmed sideways run. Turning with a real step. Whether RSQ Optimization's
monster rounds can hit him (not read).

## F. He uses the series' own toys (his word, 14:03: "the series has the shieldsaw, grapple,all sorts of shit. do deep dives here, i want to see some wild shit")
Each mod is read properly first (its README and the code that does the thing), then built on his side.
| # | Item | Status |
|---|---|---|
| F1 | Grapple: he hooks after you, and hooks a monster for a kick of his own | PART: he hooks after you, CODED 14:34, branch `companion-hook`, RUN ON THE RIG 12-23 (TO_TEST.md). His own hook-and-kick on a monster: CODED 18:09, branch `companion-hook-kick`, NOT TESTED |
| F2 | ShieldSaw: a shield on his arm he raises for you; a saw he throws that comes back | PART: the shield that turns a shot back, CODED 14:48, branch `companion-shield`, RUN ON THE RIG 12-23 (TO_TEST.md). The saw thrown: CODED 18:40, branch `companion-saw-throw`, NOT TESTED. The bash: CODED 19:08, branch `companion-shield-bash`, NOT TESTED. Not yet: bullets |
| F3 | Grenade: he carries them and throws on your word, never where you stand | CODED 14:37, branch `companion-grenades`, RUN ON THE RIG 12-23 (TO_TEST.md). His throw is the filmed one since 14:56 (`companion-moves` merged in) |
| F4 | Saber: a blade of his own; he bats a missile back | A saber cut at a monster that reaches him is coded (G4). Batting a shot back: CODED 18:54, branch `companion-blade-bat`, NOT TESTED. A throw and anything of the Force are not |
| F5 | Melee: fists, a headlock held for your shot, an uppercut that sets up yours | His fist and his boot are coded (G3). The uppercut that sets up yours: CODED 18:26, branch `companion-uppercut`, NOT TESTED (RSQ Score does not pay for his launch: only RSQ Melee can write who launched). The headlock held for your shot is NOT CODED: READ 12-23, RSQ Melee's Headlock (`headlock.zs`) is a player's off hand and nothing else (one held monster a player number, placed at a player's palm, started by a player's grip press), so he cannot use it; a hold of his own would be new mechanics and a new pose, with no filmed clip for it: his to say HIS WORD 12-24 02:02: the hold of his own: "Skip it". RSQ Score's Air Combo for his launch: "fix it, there is no melee lane": this lane adds the request to RSQ Melee's service itself: CODED 12-24 02:14, branch `companion-air-combo` (off `companion-uppercut`; `Melee/zscript/rsqml/service.zs` `launch.mark`), NOT TESTED |
| F6 | Whip, Gadgets, Distance Grab: read, then decide | His whip's crack is coded (G5). Gadgets and Distance Grab: READ 12-23, NOTHING CODED. RSQ Gadgets: every tool is a weapon in a player's hand, and what stands in the world is put there for a PlayerPawn (`out.zs` Set and Fling take a PlayerPawn; its service only gives, counts and makes room in a player's pockets), so he can set nothing down without a change to RSQ Gadgets. What it does to him as he is: its shield wall stops only monsters that are not friendly, so he walks through it (`shield.zs` 133); its pad door takes players and monsters and he is neither, so he is left behind and comes by his own catch-up (`pad.zs` 112); its Beacon calls a marine of its own, a second one beside this one. RSQ Distance Grab is a player's palm: nothing in it can be pulled or handed by anything else. HIS WORD 12-24 02:02: Gadgets "Yes: I change Gadgets" (this lane makes the small change in RSQ Gadgets itself so he can set a tool down). TO BE CODED. Distance Grab: nothing asked |

## G. Moves (his word, 14:52: "Lets pause here and get that throwing move in. What about slashing and whip cracking? Or melee")
| # | Item | Status |
|---|---|---|
| G1 | A captured throw, and his grenade thrown with it | CODED 14:56, branches `companion-moves` and `companion-grenades`, RUN ON THE RIG 12-23 (TO_TEST.md) |
| G2 | Captured: a punch, a kick, two sword cuts, a whip's crack (a fishing cast: the database has no whip), a wave. In his table, and his left arm can play any of them with a gun in his right | CODED 14:56, branch `companion-moves`, RUN ON THE RIG 12-23 (TO_TEST.md). Nothing uses them yet but the throw |
| G3 | Melee that uses them: a left jab at a monster that has reached him, and every third blow his boot, which throws it back | CODED 15:01, branch `companion-melee`, RUN ON THE RIG 12-23 (TO_TEST.md). The gun butt (`companion-rifle-butt`) strikes at the same reach: when both are merged, one has to go first |
| G4 | A blade in his left hand that uses `slash` and `cut` (RSQ Saber's own saber) | CODED 15:17, branch `companion-blade`, RUN ON THE RIG 12-23 (TO_TEST.md). How the blade sits in his hand is a guess (the table has no wrist turn) |
| G5 | A whip that uses `crack` (RSQ Whip's own whip) | CODED 15:32, branch `companion-whip`, RUN ON THE RIG 12-23 (TO_TEST.md). The chain trails his hand by a simple rule, not RSQ Whip's simulation; how the handle sits in his hand is a guess |


All the moves he asked for at 14:52 are coded as of 15:32 (throw, melee, slashing, whip cracking), each on its own branch, none run.

(2026-12-23 15:05: every CODED time on this page was set again from the branches' own commit times. Those written before were from memory and up to 50 minutes out.)

(2026-12-23 17:10: the check. Every item marked RUN ON THE RIG was merged to `main` and run; what was proven, seen and not is in `notes/TO_TEST.md`. D1's break room rule is the one item NOT run.)

## H. With you or against you (his word, 2026-12-24 03:30)
"He will need to use whatever weapon pack I use. Right now I only have Vanilla but in time there will be a dozen or
more. Continue with our boi. Make him the best he can be for this engine and this series. We want someone we can 1 v 1,
be hunted, work with, work against, team up, break up, play pool, hang out, etc."
ANY WEAPON PACK is a rule from now on: he reads each pack's `RSQCOGUN` lump (Forge2 writes it), so a new pack needs that
lump and nothing of his; nothing of his may depend on one pack's classes. First thing fixed under it: his hidden weapon
objects (`LEVELLING_PLAN.md`, 03:32).
None of the rows below is coded. The reading in each is THIS LANE'S, for him to change.
HIS ANSWERS (question dialog, 03:33 and 03:35): the new modes start "After the first test"; in a 1 v 1, "real damage
both ways, toggle on off" (real damage is the rule, with a switch). He asked: "we have a wheel, right, to interact with
this guy with? as an extension of RSQ Wheel when it is loaded?" ANSWER: his orders are items on RSQ Wheel's ITEMS ring
(`commands.zs`), mixed with the player's other items; he has no ring of his own; RSQ Wheel is unchanged. A ring of his
own is a change in RSQ Wheel: asked of him, not yet answered.
HIS ANSWERS, 03:40 (question dialog):
- A health bar over him through one new request in RSQ Visual Rewards: "Yes but invent no new art". THIS LANE MAY CHANGE
  RSQ VISUAL REWARDS FOR THAT ONE REQUEST: its own ally bar (the blue bar with the heart), nothing drawn anew. TO DO.
- His own ring: "Well we have a dedicated wheel button, maybe if our mainhand weapon / laser is pointing at our boi and
  we hit the wheel button we get his wheel? but then we can't give orders when we dont see him. the wheel has a center
  data card, maybe clickin on that can swap to his wheel, and the gadget wheel? check how gadget works". TO DO FIRST:
  READ how RSQ Gadgets puts its tools into RSQ Wheel and what the Wheel's centre card does when it is clicked, then
  tell him what is there and what his wheel would take. NOT a leave to change RSQ Wheel yet.
  READ 03:51 (`Wheel/README.md` 5, 10 to 22, 196, 222; `Wheel/zscript/wheel/wr_q_items.zs` 5 to 48, 209 to 220):
  THERE IS NO GADGET WHEEL. Gadgets' tools are cards on the same ITEMS ring as everything else; RSQ Wheel itself picks
  them out by their class name (`RSQGA_`), Gadgets registers nothing. A ring is changed by taking a ROLE CARD on it
  ("N WEAPONS", "N ITEMS", BACK, MORE; tool cards FLASHLIGHT, FLARE GUN, SHIELDSAW). THE MIDDLE is a data sheet about the
  gun pointed at (`wr_sheet.zs`); the README names nothing that taking it does. SO his wheel by the Wheel's own pattern
  is one more role card on the first ring, with his name, that opens a ring of BACK and his orders (it works when he
  is out of sight); pointing at him and pressing Open Wheel could open that ring at once. Both are changes in RSQ Wheel.
  PUT TO HIM 03:52.
HIS ANSWERS, 12-24 09:00 (question dialog):
- Losing the duel, and DOWN in any fight: "yeah for DOWN when he comes to get us, the countdown stops, and the bar fills up 2x as fast, lets say he
  takes 1/2 damage when reviving us, if he goes DOWN then one of us needs to shoot our target or we lose a score life / die".
- Who writes his seats in Arcade Systems (minigames, gun bench): "Wait until that chat is done". THEY WAIT.
HIS ANSWERS, 12-24 10:35 to 10:40, on his weapons: "combat control, we can tell him to use certain kinds of weapons or not?"; "he proibablyt doesn't need
  a full arsenal?"; "shield and grenades i want him to know but nothing else". CODED: the toys behind one switch, off (`companion-less`). PUT TO HIM; at
  10:55 ("we have a lot still left on the docket dude") this lane chose, and told him, and CODED it (`companion-guns`): pistol, a main gun and a heavy gun, given by the order "Rip: Use This" with the gun in your hand; or a pistol and one gun.
  VUWS (github vortexdesign/vortex-universal-weapon-slot-system, MIT, read 12-24): for players only; its idea, a gun's SLOT NUMBER as its kind in any
  pack, is the engine's own `player.weapons.LocateWeapon`. Not to be loaded for him.
  A NEW WEAPON SET: `tools/packcheck.py <pack.pk3>` says gun by gun whether he can carry it. The table is written by Forge2's `forge2.companion`, by hand, last.
THIS LANE'S READINGS in H0, for him to change: a full bar gets you up; the bar fills by itself at twice the speed it drains.
| # | Item | Status |
|---|---|---|
| H0 | He gets you up when you go DOWN | DONE 12-24 09:31, on `main`, run on the rig. `rescue.zs`; RSQ SlowMo changed for it (`down.help`, `down.friend`) |
| H1 | 1 v 1: a duel on your word. He fights you with the brain he fights monsters with; the first one down loses; then he is your partner again | DONE 12-24 09:31, on `main`, run on the rig. The order "Rip: 1 v 1"; "1 v 1: Real Damage" in the menu; losing is a DOWN he gets you up from. `duel.zs` |
| H2 | Be hunted: he starts away from you and hunts you through the map | CODED 12-24 11:00, branch `companion-hunt`, NOT COMPILED, NOT RUN. The order Hunt Me: he starts on ground you have walked, out of sight, and comes down your trail (`hunt.zs`) |
| H3 | Work against: he is on the other side for a whole map | CODED 12-24 11:00, same branch. The order Against Me: hunt after hunt, and no help between |
| H4 | Team up, break up: trust decides | CODED 12-24 11:00, same branch. At 10 or under he turns on you; beat him and give him your hand twice and he is back. Menu: Trust Can Break You Up |
| H5 | Play pool, hang out | The Break Room: D1 above and `ARCADE_GAMES.md` (how he plays each game is written; none coded) |

## THE PAUSE (his word, 2026-12-24 04:05)
"we pause after wheel, take stock of what we did, you send me all renders you have on disk, or if a shitload - then the
'good' ones, produce a readme, player facing, with a table of contents allowing for a more technical and feature deep
dive, ok? ping me when that is done, and we will begin structuring tests"
HIS WHEEL, his answer 04:07: "i'm thinking we change the data card, we pull trigger on it with mainhand, and we go to
companion wheel, we pull trigger with offhand, we go to gadget wheel". CODED 04:09, branch `companion-wheel` 87d37bbad,
in `companion-check-2` 44653e57b, NOT COMPILED. CHANGES RSQ WHEEL (`wr_q_items.zs`, `wr_ring_open.zs`,
`wr_ring_reach.zs`): a trigger on the data sheet turns the ring to his orders (main hand) or the gadgets (off hand);
again, BACK or Open Wheel returns; switch Sheet Rings (on). NOT DONE: a line on the sheet that says so.
THE CODE QUEUE STOPS HERE (his status screen, respec, ammo on his gun, the blast credit, the Gadgets tool, the wrist
camera, FX Lab at a level-up: none coded; FX Lab and gold skins wait for his word). NO MORE 10-MINUTE CODE REMINDERS.
NOW, in this order: 1. take stock. 2. his renders (all on disk, or the good ones). 3. `Companion/README.md`, player
facing, a table of contents, a technical and feature deep dive under it. 4. PING HIM. Then he structures the tests.

## THE REST (his word, 2026-12-24 04:19 to 04:21)
He sent two pictures of this lane's own list of what is not done (the "Half done" list, "Art I made early and still owe
you replacements for", and "RSQ Optimization's monster rounds: I never read whether they can hit him") with "ping me".
Asked with the question dialog what he meant, he chose: "All of it, then ping" (everything in both pictures that can be
done without a rig run; this lane says what cannot). CODE ONLY, a branch each, merged into `companion-check-2`.
| # | Item | Status |
|---|---|---|
| R1 | RSQ Optimization's monster rounds and him | READ 04:23, NOTHING TO CHANGE. `Gore/zscript/rsqgo/rounds.zs` 463 to 487 (RdBlocked): a round gives the shot back to Brutal Doom's own bullet the tic before it would touch ANY thing in the blockmap that is SOLID or SHOOTABLE, and he is both (`marine.zs` 102, 112). The real bullet then meets him by his own rule (`CanCollideWith`: a monster's missile hits him unless he is down). A hitscan flown as a round is fired again by its shooter where it would hit: the engine's own hitscan, which finds him. While he is down a round near him is handed back a tic early and flies through: one spawn more, no harm. Only with Brutal Doom's monsters |
| R2 | The art this lane made | CODED 04:23, branch `companion-series-art` 9411b0f3b, in check-2. Stay = Visual Rewards' hand marker, Come = its hook, Hold Fire = its lock, Go = RSQ Score's dash; boots and landing = RSQ Melee's thuds (THE SERIES HAS NO BOOT SOUND; pitch numbers are this lane's, NOT HEARD) |
| R3 | The Wheel's sheet says what a trigger on it does | DONE, RUN 12-24 (branch `companion-sheet-line`). Was: TO DO (`Wheel/zscript/wheel/wr_sheet.zs`), on `companion-wheel` |
| R4 | He hands you a grenade | DONE, RUN 12-24 (`companion-grenade-gift`). Was: TO DO (`share.zs`, `nades.zs`, RSQ Grenade's service) |
| R5 | He calls a target, and the controller pulse for it | DONE, RUN 12-24 (`companion-call`). Was: TO DO: his reading of "calls": a monster coming at you that you cannot see and he can |
| R6 | A hand on his shoulder holds him back; a high five | THE SHOULDER: DONE, RUN 12-24 (`companion-shoulder`; with the real pack's own empty hand not yet). HIGH FIVE: NOT STARTED. Was: TO DO (headset only: cannot be checked on the rig) |
| R7 | Idle: checks his gun, a salute, sits | THE GUN CHECK: DONE, RUN 12-24 (`companion-gun-check`). Salute: no clip exists. Sit: chairs and stools only. Was: TO DO: checking his gun from his own reload moves; a salute and a sit need clips: search the database again, say what is there |
| R8 | A Gadgets tool of his (F6) | DONE, RUN 12-24 (`companion-gadget`). Was: TO DO: one request in RSQ Gadgets ("Yes: I change Gadgets"); the mine and the decoy. Distance Grab: its grab is a player's palm; nothing for him |
| R9 | A headlock of his own | PAUSED 04:25, NOT STARTED. He said "Skip it" at 02:02 and it is on the list he sent at 04:19. TO DO LAST, and say so |
| R10 | Beam and the five melee upgrades on his guns | PAUSED 04:25, NOT STARTED. Was: TO LOOK AT: each expects a player; say for each whether it can be done without a run |
PAUSED, his word 04:25: "lets pause for now, document what is undone and planned, design readme, commit, push all,
then push readme to main". R3 TO R10 ARE NOT STARTED AND WAIT FOR HIM. The reminder was deleted; none is set.
WHAT IS UNDONE AND PLANNED, for a reader: `Companion/README.md`, sections "Not done" and "Planned" (written 04:27).
THE README WEARS THE SERIES' LOOK (04:27): its title, divider and section headers were made by the series' own kit
(`design/readme_art/make_mod_art.py` and `apply_readme_art.py`, a row for Companion added to each: the player's
sprite, as RSQ Avatar has, in blue), run for his page alone. Nothing was drawn by hand.


## H. BUILD ORDER: the saber duel and more moves (asked 2026-12-24 11:26: "can you make a build order out of what you learned"). CODED 12-24 11:45 to 11:58, NOT COMPILED, NOT RUN
H1 to H5 and H7: `saberduel.zs`. H8: `moves2.zs`. H11: sabers in Hunt Me and Against Me come with H1; the hall is `hall.zs`. All on `companion-check-3`, with everything of
`companion-hunt`. H6 and H9 wait for the two downloads, H0 for his word: "no checks until code is done and i give the word" (11:37).
From `SABER_REPORT.md`. Each is a branch of its own, in this order; each can be fought with as it stands. Numbers marked * are this lane's own.
| # | What he will see | What it takes | Needs |
|---|---|---|---|
| H0 | What is on `companion-hunt` runs | the launches that are owed. Nothing more should be stacked on code that has never been compiled | 3 launches |
| H1 | YOUR BLADES MEET. They clash, spark and buzz; your saber can hurt him; his gun is away and the saber in his right hand | RSQ Saber tells him where your blade is; blade against blade every tic; RSQ Saber's own clash, sparks and sounds; he is no "friend" while a duel lasts | his yes to change RSQ Saber |
| H2 | A REAL EXCHANGE. Seven cuts, five guards, a plain block, a perfect block that throws his arm wide | the one filmed slash turned to seven lines, at its filmed pace (lands at 23 tics; 28* easy, 16* hard); guards by his arm solver across your blade's path; perfect: your blade arrived within 7 tics, moving; he is open 31 tics | H1 |
| H3 | FEET. He waits out of reach, steps in, strikes, steps out, circles | filmed walk, back and side steps he has; waits at 80 to 90*, strikes at 48 to 56* between middles; never comes nearer than 40; steps back for you | H2 |
| H4 | HE THINKS LIKE A DUELLIST. Bold, then careful; reads a cut you repeat; falls for a feint; makes mistakes you can see | Jedi Academy's mood number, 1 to 7; reads right 55, 75 or 90 in 100*; reacts in 12, 9 or 5 tics*; Easy, Normal, Hard | H3 |
| H5 | IT STARTS AND ENDS WELL. The 1 v 1 order with both sabers out is a saber duel; Real Damage on: DOWN; off: first to three touches | the 1 v 1 that is there. No new order, no new key | H4 |
| H6 | HIS CUTS ARE A SWORDSMAN'S OWN | Touche's film in place of the turned slash, if its moves are any good | he downloads one file |
| H7 | BLADES LOCKED, and a shove out of it | he gives way to your hand all the while. No VR game was found that has one: last, and dropped if it feels bad | H5 |
| H8 | MORE MOVES IN ANY FIGHT, from film we may already use: blocks a claw high and low; roundhouse and side kick; punch runs; a knock shown on the side he was hit; a turn to what is behind him | Carnegie Mellon 135_04, 07, 11; 144_07, 08, 20, 21, 26, 27; `clips.txt` | nothing |
| H9 | Spinning back kick when surrounded, push kick, ducks, side steps, a bow, a victory | ACCAD's film | he downloads it |
| H10 | HIS BRAIN | CODED 12-24 12:07 to 12:30 from `PARTNER_REPORT.md` and `PARTNER_REPORT_2.md`, on `companion-brain`, NOT COMPILED, NOT RUN: `brain.zs`, `place.zs`, `signals.zs`, `rival.zs` | a launch |
| H12 | HIS HELMET LAMP (his word 12:16) | CODED 12:35, `lamp.zs`, the same branch, NOT COMPILED, NOT RUN | a launch |
| H11 | Sabers in Hunt Me and Against Me (LOW PRIORITY, as all of the sabers); the training hall behaves (TABLED, both 12-24 12:46) | H5; `TRAINING_HALL.md` plan A | nothing |
H8 needs nothing from anyone and can go beside H1.
