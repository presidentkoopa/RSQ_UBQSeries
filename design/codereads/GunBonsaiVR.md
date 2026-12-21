# Gun Bonsai VR: code read

Read at commit `ce4990fd7327ddd8bf6c271abfaea374e68d5136` (branch `structure-lane`), 2026-12-21. Read only: nothing was built, run or changed. Folder `GunBonsaiOffhandVR/`.

This is a patch on another author's mod, Gun Bonsai 0.10.6 by ToxicFrog. It works by carrying its own copy of 21 of his files under the same paths, so the later one wins (`GunBonsaiOffhandVR/zscript.txt:5-7`, `GunBonsaiOffhandVR/docs/README_SOURCES.md:12-20`). His other files (the upgrades themselves, his settings and menus, his handler list) are not in this repo and could not be read.

**Files it replaces**, all in `ca.ancilla.bonsai/`: `EventHandler`, `PerPlayerStats`, `WeaponInfo`, `HUD`, `WeaponTypeInference`, `settings`, `util`, `debug`, `menu/StatusDisplay`, and in `upgrades/`: `UpgradeBag`, `Dot`, `Leech`, `Lightning`, `Submunitions`, `Explosive`, `ExplosiveDeath`, `RapidFire`, `ECM`, `Juggler`, `AggressiveDefence`, `DecoyFlares`. Its own files are in `rsq/`.

## The short version, for the owner

**What it costs today.** 1.0% of the game's logic time. The gauges were cleaned up by the structure lane. What is left is one question asked too often: "whose shot was that?"

**The way to make it fast without changing anything you see:**

1. **Ask once a hit.** For every hit the mod works out which gun earned it when the damage is changed, again when the XP is paid, and a third time on a kill. Each time it also asks Distance Grab and Grapple whether it was theirs. One answer, kept for that shot and that tic, serves all three.
2. **Stop chasing pure effects.** Every spark, puff and smoke with a link to you is looked up in a list of up to 96 recent shots, up to three times, so its harmless existence can be credited to a gun.
3. **Look for LegenDoom powers when your inventory changes**, not every tic by walking all 221 items.

**Your calls:**

| # | Question | What you gain | What changes for you | My advice |
|---|---|---|---|---|
| 1 | May objects that can never hurt anything (sparks, smoke, casings) go without an owner? | The largest step here; your list of 11-27 put it at 0.05 to 0.15 ms a tic (row 31) | In theory a harmless effect that later spawns something harmful loses its gun. It would then be guessed by hand, as today for unknown shots | Yes, by a named list of effect classes, checked in the XP probe |
| 2 | Keep following ToxicFrog's file layout, or fold everything into one mod of our own? | One mod: no more "their file changed under ours"; faster start | You would no longer add his updates by dropping in a new Gun Bonsai | Keep the layout. The gain is small and the risk is real |

**Faults worth knowing** (section 7): the XP bar's flash fades at the wrong speed, and `build.ps1` copies its result straight into your play folder.

## 1. What it does for the player

Every gun you use earns XP and levels, and each level lets you pick an upgrade. That is ToxicFrog's Gun Bonsai. This patch makes it work with a gun in each hand: each hand's gun has its own level, its own gauge and only the XP it earned itself, even when both fire at once, when a burn from one gun finishes what the other started, or when a thrown object did it.

It also gives Gun Bonsai a new face: glowing arcade gauges, a status screen, level-up cards, an ammo and health row, and a card for each LegenDoom power. And it ties the levels into the series: Boss wins, map clears, the kiosk's helmet, and upgrades for the flashlight, grapple, grenades and more.

## 2. Features

`GunBonsaiOffhandVR/README.md:12-91` has every row for the player; `GunBonsaiOffhandVR/docs/README_SOURCES.md` gives the code line for each.

| # | What | Where | Settings (default) | Your words |
|---|---|---|---|---|
| 1 | A gauge per hand: name, level, XP, player level; breathing colors | HUD.zsc:491-572 | Dual HUD on; places and sizes; Color Cycle on for both | "give the HUD the life from my old fork's HUD"; "the only hud we want is the Mockup" |
| 2 | XP goes to the gun that did it: hitscan by hand, missiles by place, direction, firing frame and trigger | PerPlayerStats.zsc:1095-1201, PerPlayerStats.zsc:1207-1300 | none | |
| 3 | Things a shot spawns pay the same gun; burns are split by share | PerPlayerStats.zsc:842-870, Dot.zsc:40-122 | none | |
| 4 | Throws, the hook, kicks and quick grenades pay you, not a gun | PerPlayerStats.zsc:985-1018, PerPlayerStats.zsc:1523-1535 | Player XP Without a Gun on | |
| 5 | Level cost 4000, then 2000 more each; a player level every 3 gun levels; scaled to the map set | WeaponInfo.zsc:200-240 | 4000, 2000, 3; Scale Costs to the Map Set on | "get it to 4k to level up"; "4000 + 2000 x (N-1)"; "first player level gotten at 3 gun levels" |
| 6 | Level-up cards; backing out costs nothing | EventHandler.zsc:239-248, menus.zs:40-140 | GBOVR Menus and HUD on | "backing out of a level maybe shouldn't cost experience, that's cruel" |
| 7 | STATUS screen: both guns, upgrades on, off or tuned | menus.zs:165-374, skin_a_menus.zs:108-300 | same | |
| 8 | Ammo and health row | skin_a_hud.zs:20-95 | on; size 1.5 | "just use the doom fonts" |
| 9 | LegenDoom power card and row | legendoom.zs:264-602 | both on | |
| 10 | Map Clear Bonus: the best gun of the map levels | mapclear.zs:23-107 | on; 90% kills, 100% secrets | "map clear bonuses are a cool idea" |
| 11 | Expanded Gun Bonsai: nine player upgrades tied to the series, Boss levels, the helmet | series.zs:1-256 | on | "Full purchase"; "Three levels only" |
| 12 | Overcharge: levels you switch off go to others | UpgradeBag.zsc:30-90 | 3 | "Overcharge" |
| 13 | Respec, Max Health, Starting Player Levels | growth.zs:53-253 | 0 starting levels | "max health is good" |
| 14 | Dazed monsters: the state melee and gestures give | core.zs:500-667 | none | Kept for other mods |
| 15 | Homing shots leave dying bodies alone | seek.zs:10-14 | none | |
| 16 | Menu sounds; the whole "denied" sound on Quit | mainmenu_sound.zs:60-100 | none | |

Levels, XP and upgrades live in objects saved with the game and carried from map to map. A death reloads the save. A new game starts clean.

## 3. Every setting

Gun Bonsai's own settings (damage to XP, choices per level, sounds and so on) are in his files and are not listed. The table is this patch's.

| Setting | Kind | Default | Menu row (range) | Read by | Other mods |
|---|---|---|---|---|---|
| `bonsai_vr_dual_hud` | user bool | true | Dual HUD | legendoom.zs:432, EventHandler.zsc:136 (+2) | - |
| `bonsai_vr_hud_hand` | user int | 0 | Single HUD Follows (0 to 1) | legendoom.zs:451, EventHandler.zsc:142 (+2) | - |
| `bonsai_vr_hud_main_x` | user float | 0.99 | Main HUD Across (0.0 to 1.0) | HUD.zsc:128 | - |
| `bonsai_vr_hud_main_y` | user float | 0.02 | Main HUD Down (0.0 to 1.0) | EventHandler.zsc:138 (+1), HUD.zsc:129 | - |
| `bonsai_vr_hud_main_mirror` | user int | 3 | Main HUD Mirror | HUD.zsc:130 | - |
| `bonsai_vr_hud_off_x` | user float | 0.01 | Off HUD Across (0.0 to 1.0) | HUD.zsc:124 | - |
| `bonsai_vr_hud_off_y` | user float | 0.02 | Off HUD Down (0.0 to 1.0) | EventHandler.zsc:139 (+1), HUD.zsc:125 | - |
| `bonsai_vr_hud_off_mirror` | user int | 2 | Off HUD Mirror | HUD.zsc:126 | - |
| `bonsai_vr_hud_main_cycle` | user bool | true | Main HUD Color Cycle | HUD.zsc:423 | - |
| `bonsai_vr_hud_main_cyclespeed` | user float | 1.0 | Main Cycle Speed (0.0 to 3.0) | HUD.zsc:425 | - |
| `bonsai_vr_hud_main_gradient` | user float | 1.0 | Main Cycle Spread (0.0 to 3.0) | HUD.zsc:426 | - |
| `bonsai_vr_hud_main_intensity` | user float | 1.0 | Main Cycle Intensity (0.0 to 2.0) | HUD.zsc:427 | - |
| `bonsai_vr_hud_off_cycle` | user bool | true | Off HUD Color Cycle | HUD.zsc:422 | - |
| `bonsai_vr_hud_off_cyclespeed` | user float | 1.0 | Off Cycle Speed (0.0 to 3.0) | HUD.zsc:425 | - |
| `bonsai_vr_hud_off_gradient` | user float | 1.0 | Off Cycle Spread (0.0 to 3.0) | HUD.zsc:426 | - |
| `bonsai_vr_hud_off_intensity` | user float | 1.0 | Off Cycle Intensity (0.0 to 2.0) | HUD.zsc:427 | - |
| `rsqgb_ld_card` | user bool | true | LegenDoom Card | legendoom.zs:93 | - |
| `rsqgb_ld_row` | user bool | true | LegenDoom Gauge Row | legendoom.zs:94 | - |
| `rsq_ui_skin` | nosave int | 1 | Ammo and Health Row | skin.zs:24, dispatch.zs:116, HUD.zsc:598 | Score |
| `rsq_ui_cfgver` | nosave int | 0 | none | dispatch.zs:114 | - |
| `rsq_ui_inset` | nosave float | 0.04 | HUD Inset (0.0 to 0.25) | draw.zs:37 | FlashFlare, Miniboss, Score, SlowMo, VisualRewards |
| `rsq_ui_hud_scale` | nosave float | 1.5 | Row Size (0.5 to 2.0) | draw.zs:68 | Miniboss, Score, SlowMo, VisualRewards |
| `rsq_ui_bottom` | nosave bool | true | Ammo and Health Row | dispatch.zs:33 | Score |
| `rsq_ui_saved_scorehide` | nosave int | -1 | none | dispatch.zs:65 | - |
| `rsq_ui_saved_sbartype` | nosave int | -1 | none | dispatch.zs:69 | - |
| `rsq_gb_level_cost` | nosave int | 4000 | $TFLV_OPT_NAME_BASE_LEVEL_COST | WeaponInfo.zsc:205 | - |
| `rsq_gb_player_levels` | nosave int | 3 | $TFLV_OPT_NAME_GUN_LEVELS_PER_PLAYER_LEVEL (1 to 100) | WeaponInfo.zsc:212 | - |
| `rsq_gb_mapclear` | nosave int | 1 | Map Clear Bonus | mapclear.zs:45 | - |
| `rsq_gb_mc_kills` | nosave int | 90 | Clear: Kills (0 to 100) | mapclear.zs:47 | - |
| `rsq_gb_mc_secrets` | nosave int | 100 | Clear: Secrets (0 to 100) | mapclear.zs:50 | - |
| `rsq_gb_mc_items` | nosave int | 0 | Clear: Items (0 to 100) | mapclear.zs:51 | - |
| `rsq_gb_start_levels` | nosave int | 0 | Starting Player Levels (0 to 10) | growth.zs:62 | - |
| `rsq_gb_expanded1` | nosave int | 1 | Expanded Gun Bonsai | growth.zs:23, PerPlayerStats.zsc:277, UpgradeBag.zsc:35 | Score |
| `rsq_gb_level_step` | nosave int | 2000 | Level Cost Step (0 to 6000) | WeaponInfo.zsc:225 | - |
| `rsq_gb_risen_xp` | nosave int | 25 | Risen Monster XP % (0 to 100) | PerPlayerStats.zsc:1450 | - |
| `rsq_gb_set_scale` | nosave int | 1 | Scale Costs to the Map Set | WeaponInfo.zsc:234 | - |
| `rsq_gb_nogun` | nosave int | 1 | Player XP Without a Gun | PerPlayerStats.zsc:277 | - |
| `rsq_gb_overcharge` | nosave int | 3 | Overcharge (0 to 5) | skin_a_menus.zs:284, UpgradeBag.zsc:36 | - |
| `rsqgb_menusound_debug` | nosave bool | false | none | growth.zs:92 (+1), mainmenu_sound.zs:66 | - |

## 4. What others rely on

**`RSQGB_Service`** (service.zs), asked by Miniboss, Melee, Gun Cards, Score, Distance Grab, Grapple, SlowMo, Laser Sight, Tactical Rig, Wheel, Whip, Grenade, Controls, VisualRewards and Glow In The Dark.

| Requests | For |
|---|---|
| `level`, `xp`, `xp.next`, `xp.permille`, `count`, `name`, `hand`, `player.level` | A gun's or the player's standing. With no object it answers for a hand |
| `damage.earned` | How much of your damage the upgrades made: a Boss's life is sized without it |
| `boss.won`, `gun.levels.add`, `gun.levels.hands`, `player.levels.add` | Miniboss pays levels |
| `expanded`, `perk`, `upgrade.num`, `loaded`, `newgame` | Is Expanded on, how strong is a perk |

**`RSQ_MeleeUpgradeService`** and its neighbors (core.zs:300-470): `claim`, `credit.push`, `credit.pop`, `stagger`, `freeze`, `knockdown`, `whip.mark`, `is.melee`, `level`, `plevel`, `unlocked`, `weapon.level`. Melee and Whip open a bracket with `credit.push` so their blows pay the right gun. **`RSQ_HudService`** `gauges.top`: where the gauges start, for other bars.

**Names to keep:** every `TFLV_` class (his upgrades and your saves name them), `RSQ_Dazed`, `RSQGB_Risen`, the events `bonsai-show-info`, `bonsai-level-up` (Glow In The Dark's wave listens to it) and the rest in EventHandler.zsc:262-293.

**What it asks of others:** Distance Grab (`throw.by`, `throw.blast`, `throw.age`), Grapple (`hook.dealing`), Miniboss (map-set scale), Score, SlowMo, FlashFlare, Gun Cards, Grenade, VisualRewards. Missing ones are skipped.

## 5. What runs when

| When | What | Where | Mark |
|---|---|---|---|
| Every tic | Both hands' records found or made; your upgrades and both guns' upgrades tick | PerPlayerStats.zsc:1721-1762 | Needed; only upgrades that do something each tic should be on the list |
| Every tic (screen side) | LegenDoom: your whole inventory walked, texts built and compared | legendoom.zs:113-123, legendoom.zs:264-294 | When the inventory changed, or every half second. Without LegenDoom it is already skipped (legendoom.zs:131-141) |
| Every frame | Two gauges: numbers kept per tic, colors and breathing letters drawn | EventHandler.zsc:166-194, HUD.zsc:491-572 | Letter by letter text is the bulk: see step 5 |
| Every hit | Before: the gun found, damage changed. After: throw and hook asked by name, the gun found again, XP split | PerPlayerStats.zsc:1668-1685, PerPlayerStats.zsc:1515-1568 | Once |
| Every kill | The same a third time | PerPlayerStats.zsc:1584-1616 | same |
| Every bullet line fired by anyone | A bracket opened and closed | EventHandler.zsc:428-454 | Cheap for monsters since 12-12 |
| Every spawned object tied to you | Up to three searches in a list of up to 96, then three more questions | EventHandler.zsc:488-519, PerPlayerStats.zsc:842-870, PerPlayerStats.zsc:764-772 | Your call 1 |
| Every monster born | Is it a dying body, by reading its class names as text | seek.zs:10-14, util.zsc:40-51 | Once a class |
| Every 16 tics | Old shots dropped from the list | PerPlayerStats.zsc:1743 | Fine |

**What was measured** (earlier lanes): your list of 11-27 estimates 0.05 to 0.15 ms a tic for crediting pure effects. This mod was left out of both timing runs of 12-03 (`TestRig/proftool/README.md:108`, `TestRig/proftool/README.md:156`), so nothing newer exists.

## 6. Against the engine

**Does it right.** It uses the engine's own word on which hand fired a bullet (the off-hand flag in EventHandler.zsc:435), which is exact, and guesses only for missiles. Gauge texts are made once a tic.

**Does by hand what the engine does.** Little. The reading of LegenDoom's powers from class names is the only way: LegenDoom has no service.

**Fights the engine.** Replacing files by path is fragile: a new Gun Bonsai that changes any of the 21 files silently loses its change under ours. The keeper for his settings had to be written without a Map because his scripts compile as version 2.5 (settings.zsc:107-119).

## 7. Faults found

1. **The XP bar's flash fades too fast or too slow.** In `RSQGB_BarLife.Tint` two arguments have the same names as two fixed numbers and hide them. The structure lane saw it and left it (`design/STRUCTURE_LANE_HANDOFF_2026-12-21.md:33`).
2. **`build.ps1` writes into `__CurrentRotationDONOTDELETE`** when that folder exists (`GunBonsaiOffhandVR/build.ps1:14`, `GunBonsaiOffhandVR/build.ps1:42-44`). The series' own build script does not need it. Remove those lines before anyone runs it by habit.
3. **The README contradicts itself on Expanded Gun Bonsai**: "on by default" and, in the same row, "Off (the default)". The setting ships on.
4. **`rsqgb_menusound_debug`** and the two bookkeeping values have no menu row. Harmless.

## 8. How to rebuild it

**The shape.** Keep Gun Bonsai's structure and this patch's look. Put one small *credit* object between the engine and the upgrades: it answers "whose shot" once per shot and tic, holds the recent-shot list, and is the only place that asks other mods.

| # | Step | Gain | Measured or expected | Look or play |
|---|---|---|---|---|
| 1 | **One credit answer per shot and tic**, used by damage, XP and kill alike | Two of three searches on each hit and kill, and six of eight questions by name | Expected. Shotguns gain most: every pellet is a hit | Same. Prove it with the XP probe (`tools/xpprobe`) |
| 2 | **Effects without an owner** (your call 1): one yes or no kept per class name | 0.05 to 0.15 ms a tic by your list | Estimated, not measured | See your call |
| 3 | **The last parent remembered.** A burst of objects shares one parent; ask the list once for it | Most of what is left of step 2 | Expected | Same |
| 4 | **LegenDoom scan on change**: compare the inventory's length and head first; walk only then | A walk over your whole inventory a tic (LegenDoom only) | Expected | The card may show one tic later |
| 5 | **Gauge letters**: draw the text whole and breathe its color, or keep the letter widths | The largest part of the drawing | Expected | Whole-text breathing is not the same look. Keep letters; keep their widths |
| 6 | **Tick only upgrades that tick** | A call per upgrade per tic | Expected; his upgrade files must be read first | Same |
| 7 | **Dying-body names kept per class** | Text work at each monster's birth | Expected | Same |

**Risks**

- Credit decides levels; a wrong answer is felt over hours, not at once. The probes in `tools/` exist for this.
- Records are kept by the weapon object. When Brutal Doom swaps a gun for its off-hand twin, the record must follow (WeaponInfo.zsc:94-130).
- Saves hold `TFLV_PerPlayerStats`, every record and every upgrade by class name.

**Start-up weight**

| | |
|---|---|
| Script lines | 4,841 in `rsq/`, about 4,000 in the replaced files |
| Classes | 64 in `rsq/` |
| Pictures, sounds, models | 3 and one gauge atlas; 9; none |
| Handlers | 6 of its own, on top of Gun Bonsai's |
| Settings | 39 |

**What a rebuild must not lose:** the exact credit rules and their order (PerPlayerStats.zsc:1207-1300); two guns firing in one tic paid apart; no double XP for a dying body; the one axe with two versions; free backing out of a level; the look you approved.

## 9. Not known, and the one test

- What the mod costs in a fight. It has never been timed with the others.
- Whether effects without an owner change any XP in practice.
- What Gun Bonsai's own files do each tic.

**The one test:** the wave fight on the rig with this mod loaded and timed by `TestRig/proftool/instrument.py`, once as it is and once with effect crediting off.

## 10. Parked for 3.0 on REMA (online play)

Not for now. Choices, toggles and tuning already travel as events, which is right. `nosave` settings such as level cost and Expanded would differ between players. The guess of the firing hand uses hand positions that must be the same on every machine.
