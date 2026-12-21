# Gun Cards: code read

Read at commit `ce4990fd7327ddd8bf6c271abfaea374e68d5136` (branch `structure-lane`), 2026-12-21. Read only: nothing was built, run or changed. Files without a folder are in `GunCards/zscript/rsqgc/`.

## The short version, for the owner

**What it costs today.** 0.5% of the game's logic time. The small card beside the gun is well built since you had it redrawn with models. The **watch card on your wrist is still the old way**, and that is where the weight is: every letter in every size at every place is its own voxel file. There are 9,584 of them, with 9,584 empty pictures to hang them on, and 21,205 lines of script to name them. (Your words of 11-13: "we will ditch quest and do pcvr only, i will bake wrist cards on both hands and small cards on all guns". The small cards are done.)

**What that does.** At every start the engine opens and reads all 9,584 voxel files. For each one it first looks through all the voxels it already has, one by one, to see if it knows it: about 46 million looks in total. When the card is up, up to 180 separate pieces are drawn for each hand and each eye.

**They also use up something you share with every mod:** the engine has room for 65,535 sprite frames in the whole load order (`design/PLANNED_PROJECTS.md:143-149`). These are 9,584 of them. You have been over that limit once.

**The way to make it fast:**

1. **The watch card drawn by models too**, as the small card is. You approved that way on 11-15: "Same card, drawn by models". One model file holds all letters as its frames.
2. **Whole words as one piece.** MAG, RESERVE, KILLS and the like are always the same. Your list of 11-27 has this (row 8): half to two thirds of the card's pieces.
3. **Look at the facts when they change**, not write them into one long text every tic to see if it changed.

**Your calls:**

| # | Question | What you gain | What changes for you | My advice |
|---|---|---|---|---|
| 1 | Redraw the watch card with models? | A faster start; far fewer pieces to draw while you look at your wrist | Flat, sharp letters as on the small card, in place of letters one voxel thick | Yes. I would show you both side by side first |
| 2 | Weapon Condition, "Experimental", off by default: keep it here, or make it its own small mod? | 789 lines and three listeners less for those who never use it | Nothing if you keep both loaded | Keep. It sleeps well when off |
| 3 | Draw in World, off by default: keep? | A second way to draw every card, 550 lines and its own pictures | The option goes | Your choice. If you never use it, drop it in the redraw |

**Faults worth knowing** (section 7): two defaults in the README are wrong.

## 1. What it does for the player

A small card rides beside each gun: rounds left, big; the reserve, small and gold. It turns red and tears when you run low, fills with green light as you reload, and wears a legendary's color or an element's fire.

Turn your wrist as if to check a watch and a larger card appears on the back of it: magazine, reserve, kills with this gun, grenades, gold, health, armor and keys.

## 2. Features

`GunCards/README.md:12-90` has every row for the player.

| # | What | Where | Settings (default) | Your words |
|---|---|---|---|---|
| 1 | Small card, main hand always; off hand for guns whose pack has the card | card.zs:1516-1625, modelcard.zs | Show Cards always; Glass; Opacity 0.8 | "Same card, drawn by models"; "do all that in this style" |
| 2 | Low ammo colors, RELOAD and 0 in turn, pickup note | card.zs:1175-1185, card.zs:1587-1609 | on; 0.25; 52 tics | |
| 3 | Card effects: glitch, refill, legendary shine, elements | cardfx.zs:135-215 | on | "low ammo glitching, yes, reload count up, yes, epic fire yes" |
| 4 | Watch card: weapon, status, item | side.zs, card.zs:1436-1512 | On Check; Shows Both; Gun Bonsai lines on | "Watch card with real lines"; "show the status card"; "saber probably doesnt need to say 100" |
| 5 | Key icons for keys this map has | card.zs:604-760 | on, on | |
| 6 | A spot for each gun | spots.zs | saved list | "I DO NOT HAVE ENOUGH CONTROL OVER IT NOW" |
| 7 | Material, glow, colors | look.zs, glow.zs | Card Color by ammo; glow with light | "select the colours from some simple selections" |
| 8 | Draw in World | worldcard.zs, bb.zs | off | |
| 9 | Weapon Condition | cnd.zs | off | "check if it is code-sound" |
| 10 | Kills with each gun | card.zs:198-246 | none | |

Kills last the level. Condition is carried in an item and saved. The cards themselves are thrown away and made again after a load.

## 3. Every setting

| Setting | Kind | Default | Menu row (range) | Read by | Other mods |
|---|---|---|---|---|---|
| `rsqgc_card` | user int | 1 | Show Cards | card.zs:1124 | - |
| `rsqgc_color` | user int | 7 | Card Color | card.zs:1067 (+1) | Wheel |
| `rsqgc_watch` | user int | 1 | Watch Card | card.zs:1124 | Miniboss, Wheel |
| `rsqgc_watch_shows` | user int | 2 | Watch Shows | card.zs:1127 | - |
| `rsqgc_watch_bonsai` | user int | 1 | Gun Bonsai on Card | worldcard.zs:62, side.zs:328, card.zs:1447 | - |
| `rsqgc_small_font` | user int | 0 | Small Card Font | card.zs:1128 | - |
| `rsqgc_text_q` | user int | 0 | Text Quality | card.zs:607 (+1) | - |
| `rsqgc_world` | user int | 0 | Draw in World | card.zs:1126 | - |
| `rsqgc_hide_eye` | user int | 0 | Hide at Eye | card.zs:1125 | - |
| `rsqgc_tilt` | user int | 0 | Tilt to Eyes | card.zs:1129 | - |
| `rsqgc_fx` | user bool | true | Card Effects | card.zs:1135 | - |
| `rsqgc_up` | user float | 0 | Small Card Up (-100 to 100) | spots.zs:75 | - |
| `rsqgc_side` | user float | -1 | Small Card Side (-100 to 100) | spots.zs:75 | - |
| `rsqgc_in` | user float | -6 | Small Card In (-12 to 12) | spots.zs:75 | - |
| `rsqgc_watch_up` | user float | 0 | Watch Card Up (-30 to 30) | card.zs:1728 | - |
| `rsqgc_watch_side` | user float | 0 | Watch Card Side (-30 to 30) | card.zs:1728 | - |
| `rsqgc_world_scale` | user float | 1.4 | World Card Size (0.5 to 2.5) | card.zs:1376 (+1) | VisualRewards |
| `rsqgc_spots` | nosave string | "" | none | card.zs:1375 (+1), spots.zs:27 (+17) | - |
| `rsqgc_spot_hand` | nosave int | 0 | Edit Spot For | spots.zs:137 | - |
| `rsqgc_hands` | user int | 0 | Both Guns One Card | card.zs:1125 | - |
| `rsqgc_style` | user int | 0 | Panel Style (0 to 18) | card.zs:1102 (+1) | - |
| `rsqgc_look` | user int | 1 | Material | bb.zs:188 (+3), glow.zs:13 (+1), look.zs:8 (+4), 1 more files | - |
| `rsqgc_glow` | user int | 2 | Card Glow | bb.zs:246 (+1), worldcard.zs:250, glow.zs:10 (+2), 3 more files | - |
| `rsqgc_lvlcard` | user int | 1 | Level Card Swap | card.zs:1770 | - |
| `rsqgc_alive` | user bool | true | Cards Alive | card.zs:382 (+1) | - |
| `rsqgc_alpha` | user float | 0.8 | Card Opacity (0.1 to 1.0) | card.zs:381 (+1) | - |
| `rsqgc_tint` | user int | 0 | Small Card Colors | card.zs:1127 | - |
| `rsqgc_label` | user int | 0 | Ammo Word | card.zs:1128 | - |
| `rsqgc_lowwarn` | user int | 1 | Low Ammo Color | card.zs:592 (+1) | - |
| `rsqgc_keys` | user int | 1 | Key Icons | worldcard.zs:149, side.zs:230, card.zs:757 | - |
| `rsqgc_keys_map` | user int | 1 | Map Keys Only | card.zs:742 | - |
| `rsqgc_lowammo_frac` | user float | 0.25 | Low Ammo Share (0.0 to 0.9) | card.zs:597 (+1) | - |
| `rsqgc_fade` | user int | 4 | Fade (1 to 12) | card.zs:1126 | - |
| `rsqgc_glance_reach` | user float | 0.7 | Look Reach (0.3 to 1.2) | card.zs:1006 | - |
| `rsqgc_glance_cone` | user float | 30 | Look Cone (10 to 60) | card.zs:1008 | - |
| `rsqgc_inspect_level` | user int | 2 | none | **nothing** | - |
| `rsqgc_linger` | user int | 70 | Stays After (0 to 105) | card.zs:123 (+1) | Miniboss |
| `rsqgc_cfgver` | user int | 0 | none | card.zs:118 | - |
| `rsqgc_tilt_max` | user float | 20 | Tilt Max (5 to 45) | card.zs:1133 | - |
| `rsqgc_eye_reach` | user float | 0.30 | Eye Reach (0.15 to 0.5) | card.zs:356 | - |
| `rsqgc_plus_tics` | user int | 52 | Pickup Note (10 to 140) | card.zs:175 | - |
| `rsqgc_debug_log` | user int | 0 | Debug Log | glow.zs:76, card.zs:245 (+4), gestcopy.zs:96, 2 more files | - |
| `rsqgc_show_hands` | user int | 0 | Hand Numbers | card.zs:1124 | - |
| `rsqgc_cnd` | nosave bool | false | Weapon Condition, Experimental | worldcard.zs:100 (+3), side.zs:259 (+3), cnd.zs:35 (+36), 1 more files | - |
| `rsqgc_cnd_bighit` | nosave int | 20 | Big Hit Over (5 to 100) | cnd.zs:552 (+1) | - |
| `rsqgc_cnd_wear` | nosave int | 3 | Wear per Hit (1 to 20) | cnd.zs:561 | - |
| `rsqgc_cnd_rate` | nosave bool | true | Fire Rate Follows Condition | cnd.zs:674 | - |
| `rsqgc_cnd_losegun` | nosave bool | false | Lose Gun at 0 | cnd.zs:575 | - |
| `rsqgc_cnd_bar` | user bool | true | Condition on Card | cnd.zs:207 | - |
| `rsqgc_cnd_log` | nosave noarchive int | 0 | Condition Log | cnd.zs:41 (+1) | - |
| `rsqgc_cnd_force` | server noarchive int | 0 | Reset All | cnd.zs:503 (+1) | - |

## 4. What others rely on

**`RSQGC_Service`** (card.zs:1761-1778): `levelcard` (Gun Bonsai's level card asks the small card to step aside) and `cnd.on`, `cnd.get`, `cnd.damage`, `cnd.rate`, `cnd.spread`, `cnd.pellets`, `cnd.pelletmul`, `cnd.worn`, `cnd.worn.guns`, `cnd.fix`, `cnd.repair`. Brutal Doom VR Reloaded, both weapon sets, Miniboss's kiosk, VisualRewards, the Wheel and Gun Bonsai VR use them.

**`RSQGC_GCopyService`** is a shared copy of the watch gesture. It is not this mod's to change.

**Packs that carry the off-hand card**: a text named `RSQGCOFF` lists their guns (modelcard.zs:30-56). Its form, and the model's part numbers, must stay, or those packs need a rebuild. `RSQGC_CardItem` is named in the model definitions.

**What it asks of others:** Gun Bonsai VR (level, upgrades, elements), Score or Miniboss (gold), Grenade (fuse), Miniboss (is its fight card up), Tactical Rig, FlashFlare, Saber (item facts), LegenDoom's pack (rarity), any service named for a gun's fire mode. Missing ones leave their line off.

## 5. What runs when

| When | What | Where | Mark |
|---|---|---|---|
| Every tic | 22 settings searched for by name | card.zs:1122-1136 | On change, or the free kind |
| Every tic | Both hands: watch gesture, empty hand, two hands on a gun, card at the eye | card.zs:1251-1318 | Needed, but only half of it with no card up |
| Every tic, small card | A dozen pieces told their place, color and picture again | card.zs:1516-1614 | Only what changed: rounds, color, place |
| Every tic, watch card up | All facts written into one text, compared with the last | card.zs:1447-1458, card.zs:751-758, card.zs:812-822 | Compare numbers |
| Every tic, watch card up | Up to 180 pieces told their place and alpha | side.zs:106-159 | Far fewer pieces |
| Every tic | Legendary and elements asked, each kept 35 tics | cardfx.zs:73-131 | Good |
| Every spawn | Is it a key or can it drop one; is it a player's shot | card.zs:716-722, cnd.zs:383-433 | Good since 12-03 |
| Map start | Every actor and every line looked at for keys | card.zs:686-714 | Fine |
| Every tic, World cards | Each card turned to your eye | bb.zs:241-280 | Off by default |

**What was measured** (earlier lanes)

- The whole tic 0.25 ms on the rig in a fight, listed as real work (`TestRig/proftool/README.md:40`, `TestRig/proftool/README.md:192`).
- Condition's listener: 0.47 to 0.12 µs a spawn (`TestRig/proftool/README.md:133`).
- A small-card piece's picture is remembered since 11-27 (modelcard.zs:104-122).

## 6. Against the engine

**Does it right.**

- **The small card.** One model a kind of piece, its letters as frames, drawn on the hand by the engine every frame with no lag.
- **The card effects.** 401 shader blocks, all with the same program and the same defines. The engine sees that they are the same and builds one (`src/r_data/gldefs.cpp:1911-1913` in the engine source). Only a one-pixel picture tells the looks apart.

**Does by hand what the engine does.** Text through a texture font is what the engine's own drawing does best; but only a flat screen has that, not a wrist. Models are the right answer here.

**Fights the engine.** 9,584 voxels. The engine loads every voxel named in a definition at start, whether used or not, and finds each by walking a plain list (`src/r_data/voxeldef.cpp:268`, `src/common/models/voxels.cpp:473-489`). Only Laser Sight comes near, with 7,416 of its own.

## 7. Faults found

1. **Two README defaults are wrong.** Watch Shows is given as Weapon (`GunCards/README.md:38-39`); it ships as Both. Gun Bonsai on Card is given as off (`GunCards/README.md:40`); it ships on.
2. **`rsqgc_inspect_level` does nothing.** No script reads it.

## 8. How to rebuild it

**The shape.** One *facts* object a hand, filled when something changes (rounds, reserve, mode, kills, gold, health, armor, keys, level). One *card* a hand that lays out pieces from the facts. One way to draw: models. The effects stay as they are.

| # | Step | Gain | Measured or expected | Look |
|---|---|---|---|---|
| 1 | **Watch card by models** (your call 1). The tool that bakes the small card (`GunCards/tools/gen_modelcard.py`) is the pattern | 9,584 voxel files, 9,584 empty pictures and sprite frames, 21,205 lines of script | Counted. The seconds at start are not measured | Flat letters |
| 2 | **Fixed words as one piece** | Half to two thirds of the card's pieces (your row 8) | Estimated in your list | Same |
| 3 | **Facts on change** | Long texts built and compared for each hand each tic | Expected | Same |
| 4 | **Settings on change** | 22 searches a tic, about 9 µs on the rig by the rulebook | Expected | Same |
| 5 | **Small card: touch only what changed** | A dozen writes a tic a hand | Expected; small | Same. Fade and breathing need the alpha each tic |
| 6 | **Draw in World dropped, or drawn from the same models** (your call 3) | One path in place of two | Expected | The option |

**Risks**

- The off-hand card needs its model named for each gun's class. Packs you made carry those lists. The watch card on the off hand is drawn by the off-hand gun as well, so its models need the same lists.
- Which way up the text is baked depends on the turn of the wrist. Both ways must be in the model.
- The place of each row is set by a turn about a far point. A model does not need that trick, but the result must sit where it sits now.

**Start-up weight**

| | |
|---|---|
| Script lines | 32,756; 26,021 of them generated card tables |
| Classes | 56 |
| Voxels | 9,584 (about 15.8 MB) |
| Pictures | 9,828 (2.69 MB), 9,584 of them empty |
| Models | 43 (2.54 MB) |
| Shaders | 1 |
| Settings | 51, 42 of the kind that must be searched for |

**What a rebuild must not lose:** the two fonts; gold for the reserve; RELOAD and 0 in turn; a gun's own spot; the supporting hand is no watch check; a cooking grenade's count on the card; the card steps aside for the level card and Miniboss's fight card; nothing is drawn when a pose is not a number (a crash you had on 12-07).

## 9. Not known, and the one test

- How long the 9,584 voxels take at start.
- What the drawing of 180 voxel letters costs a frame with both cards up.

**The one test:** start the game with and without this pk3, three times each, with a stopwatch. If more than a second or two goes, step 1 comes before any other mod's start-up work.

## 10. Parked for 3.0 on REMA (online play)

Not for now. The cards are drawn for the player at this machine only, on layers and items that are part of the shared world; online they must be local. Weapon Condition changes damage and must run for each player alike.
