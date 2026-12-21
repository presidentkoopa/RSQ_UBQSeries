# Grenade: code read

Read at commit `ce4990fd7327ddd8bf6c271abfaea374e68d5136` (branch `structure-lane`), 2026-12-21. Read only: nothing was built, run or changed. Files without a folder are in `Grenade/zscript/rsqgn/`.

## The short version, for the owner

**What it costs today.** Little while nothing explodes: the whole mod is under 0.3% of game logic time. Its cost comes in bursts. I counted what one explosion makes from its data: **a barrel 35 to 64 objects, a grenade on the floor 69**, and the room adds to that: 19 under open sky, **105 on nukage, lava or blood**, 18 for the fire bloom, 8 for the ring and chunks. Each object thinks every tic, and most of the pictures measure the ceiling every tic too.

**The way to make it fast, with the same explosions:**

1. **Embers and debris as particles, not objects.** They are 26 to 52 of a barrel's objects, 44 of a floor grenade's and 102 of 105 on a liquid floor.
2. **Play an explosion as one thing.** One object that holds the blast's age and places its pictures, instead of up to 27 that each work it out.
3. **Fit under the ceiling once, not each tic.** The ceiling does not move in nearly every room; the blast's tallest picture is known before it starts. The big flipbook blasts could do the same.
4. **Look at other mods' explosions only by kind.** The mod reads the name of every new thing in the game to fit other mods' blasts under ceilings. It is already much cheaper than it was.

**Your calls:**

| # | Question | What you gain | What changes for you | My advice |
|---|---|---|---|---|
| 1 | Embers as engine particles with their own picture? | A fifth to two fifths of the objects in each blast | Same picture, fade and arc. They no longer die on the floor by a check: they fade | Yes |
| 2 | Debris on liquid floors: 102 pieces, or fewer? | The heaviest single blast in the mod | Fewer droplets if you choose fewer | Keep 102, but as particles |
| 3 | Grenade kinds' glow and flash drawn without tint? | No gray voxels after a freeze, stun, flash, charm or infight | Same colors | Yes |
| 4 | Ceiling Fit for every mod's blasts, or only for RSQ's? | A name check on every new thing | Brutal Doom's own blasts would clip through low ceilings again | Keep every mod's |

## 1. What it does for the player

A grenade you hold: pull the ring with your other hand or your teeth, cook it, throw it as hard as your arm does. Nine kinds, from frag to one that makes monsters fight each other. Barrels stand, blink and go up in your own explosions, bigger down a chain, and each blast knows its room: wall, low ceiling, open sky, water, slime.

## 2. Features

`Grenade/README.md:13-60` has every row for the player.

| # | What | Where | Settings (default) | Your words |
|---|---|---|---|---|
| 1 | Ring, teeth, spoon, cooking, throwing | hand.zs:891-1230, throw.zs | on; Start With 3 | "do you not know what throwing a baseball is?"; "Drop it at my feet" |
| 2 | Quick grenade, and one button for Brutal Doom's too | hand.zs:213-234, hand.zs:740-880 | on | "only one quick grenade will prevail: RSQ" |
| 3 | The thrown grenade: bounce, roll, flash, fuse sparks | thrown.zs:87-176 | Floor Bounce 0.5 | "why is grenade throw weak as shit, i said baseball not waterballoon" |
| 4 | Shot out of the air | thrown.zs:255-300, hand.zs:560-640 | Shoot Grenades on | |
| 5 | Nine kinds | kinds.zs:198-600 | All Types | "Keep my pick"; "All green"; "in bd22, fire hurts you, but in vanilla, it should not ... an option to toggle" |
| 6 | Barrels, chains, mega and mushroom | barrel.zs:55-225, explosions.zs:517-725, flip.zs | Barrels on; size and radius rows | "i approve all barrel designs"; "extend the blast radius"; "spike only" |
| 7 | The room bends the blast | explosions.zs:580-596, roomfit.zs:25-133 | all on | |
| 8 | Nothing through ceilings | explosions.zs:174-448 | Ceiling Fit: every mod's | "some of our explosions clip through ceilings"; "it needs scaled down. not scrunched" |
| 9 | Brutal Doom's rocket and launcher shots get these blasts | bdlaunch.zs:22-91 | on | "ensure that bds rpg and grenade launcher point to it" |
| 10 | Fire bloom and kind blooms | firebloom.zs | always | "spice up the grenades" |
| 11 | Extra looks by kind | vx.zs | all but Frag Chunks on | |
| 12 | Grenades scattered in levels | scatter.zs:16-67 | on | |

What you hold and carry is kept between maps; a lit grenade in the hand is dropped at your feet on death or switch.

## 3. Every setting

| Setting | Kind | Default | Menu row (range) | Read by | Other mods |
|---|---|---|---|---|---|
| `rsqgn_on` | nosave bool | true | Grenades | hand.zs:315 | - |
| `rsqgn_replace_bd` | nosave bool | true | Replace BD Grenade | hand.zs:306 | TacticalRig |
| `rsqgn_quick_kind` | user int | -1 | Quick Grenade | hand.zs:866 | - |
| `rsqgn_quick` | user bool | true | Quick Grenade | KEYCONF.txt:3, hand.zs:224 (+4) | Melee |
| `rsqgn_start` | nosave int | 3 | Start With (0 to 8) | hand.zs:400 | - |
| `rsqgn_scatter` | nosave bool | true | Grenades in Levels | MAPINFO.txt:7, scatter.zs:14 (+2) | - |
| `rsqgn_singles` | nosave int | 4 | Singles a Map (0 to 16) | scatter.zs:54 | - |
| `rsqgn_packs` | nosave int | 2 | Packs a Map (0 to 16) | scatter.zs:55 | - |
| `rsqgn_fuse` | nosave float | 3.0 | Fuse (0.5 to 10.0) | hand.zs:340 | - |
| `rsqgn_bounce` | nosave float | 0.5 | Floor Bounce (0.0 to 0.9) | hand.zs:944 | - |
| `rsqgn_wallbounce` | nosave float | 0.25 | Wall Bounce (0.0 to 0.9) | hand.zs:945 | - |
| `rsqgn_friction` | nosave float | 0.82 | Ground Drag (0.30 to 1.0) | thrown.zs:144 | - |
| `rsqgn_face` | user bool | true | Pin With Your Teeth | hand.zs:1023 (+1) | Controls |
| `rsqgn_mouth_r` | user float | 0.15 | Mouth Reach (0.05 to 0.30) | hand.zs:1127 | - |
| `rsqgn_face_hold` | user int | 12 | Hold (2 to 40) | hand.zs:1143 | - |
| `rsqgn_kind_alt` | user bool | true | Alt Fire Changes Type | hand.zs:1027, upg.zs:211 | - |
| `rsqgn_kinds_free` | nosave int | 1 | Grenade Types | kinds.zs:34 | - |
| `rsqgn_shoot` | nosave bool | true | Shoot Grenades | upg.zs:60 | - |
| `rsqgn_shot_r` | nosave float | 0.35 | Shot Reach (0.10 to 0.35) | thrown.zs:55 | - |
| `rsqgn_shoot_slowmo` | nosave bool | false | Only in Slow Motion | upg.zs:61 | - |
| `rsqgn_slowmo_fast` | nosave bool | false | Faster in Slow Motion | upg.zs:53 | - |
| `rsqgn_slowmo_speed` | nosave float | 0.5 | Slow Motion Speed (0.0 to 1.0) | upg.zs:55 | - |
| `rsqgn_skeet_window` | user bool | true | Skeet Slow Motion | thrown.zs:232 | - |
| `rsqgn_fire_self` | nosave int | 0 | Your Fire Burns You | kinds.zs:332 | - |
| `rsqgn_debug` | user bool | false | Debug Log | hand.zs:335, bdlaunch.zs:73 | - |
| `rsqgn_barrel_on` | nosave bool | true | Barrels | barrel.zs:229 | - |
| `rsqgn_barrel_kind` | nosave int | 0 | Barrel Explosion | barrel.zs:237 (+1) | - |
| `rsqgn_barrel_replace_bd` | nosave bool | true | Replace BD Barrels | barrel.zs:230 (+1) | - |
| `rsqgn_cfgver` | user int | 0 | none | barrel.zs:245 | - |
| `rsqgn_barrel_sound` | nosave int | 1 | Barrel Sound | explosions.zs:57 (+1) | - |
| `rsqgn_grenade_sound` | nosave int | 0 | Grenade Sound | explosions.zs:57 | - |
| `rsqgn_barrel_size` | nosave float | 2.0 | Barrel Explosion Size (0.5 to 4.0) | explosions.zs:42 | - |
| `rsqgn_barrel_radius` | nosave float | 1.5 | Barrel Blast Radius (1.0 to 3.0) | vx.zs:614, explosions.zs:45 | - |
| `rsqgn_neon_room` | nosave bool | true | Neon Room Color | explosions.zs:681 | - |
| `rsqgn_barrel_debris` | nosave float | 1.0 | Debris (0.0 to 1.0) | barrel.zs:238 | - |
| `rsqgn_barrel_cap` | nosave int | 600 | Effects Cap (100 to 2000) | barrel.zs:239 | - |
| `rsqgn_blast_style` | nosave int | 1 | Grenade Explosion | explosions.zs:38 | - |
| `rsqgn_fx_colour` | nosave int | 0 | Explosion Color | explosions.zs:40 | - |
| `rsqgn_fx_lights` | nosave int | 2 | Explosion Lights | explosions.zs:47 | - |
| `rsqgn_ctx` | nosave bool | true | Contexts | explosions.zs:49 (+1) | - |
| `rsqgn_ctx_wall` | nosave bool | true | Wall | explosions.zs:585 | - |
| `rsqgn_ctx_ceiling` | nosave bool | true | Low Ceiling | explosions.zs:589 | - |
| `rsqgn_ctx_sky` | nosave bool | true | Open Sky | explosions.zs:592 | - |
| `rsqgn_ctx_water` | nosave bool | true | Water | explosions.zs:583 | - |
| `rsqgn_ctx_liquid` | nosave bool | true | Liquid Floors | explosions.zs:594 | - |
| `rsqgn_ctx_chain` | nosave bool | true | Chain | explosions.zs:53 (+1) | - |
| `rsqgn_ctx_crowd` | nosave bool | true | Crowd | explosions.zs:595 | - |
| `rsqgn_mega_size` | nosave float | 0.6 | Mega Explosion Size (0.25 to 1.5) | explosions.zs:44 | - |
| `rsqgn_chain_mega` | nosave int | 3 | Chain Mega Every (0 to 10) | explosions.zs:632 | - |
| `rsqgn_chain_mush` | nosave int | 5 | Chain Mushroom Every (0 to 10) | explosions.zs:632 | - |
| `rsqgn_big_outdoors` | nosave bool | false | Big Blasts Outdoors Only | explosions.zs:565 | - |
| `rsqgn_roomfit` | nosave bool | true | Fit Blasts to the Room | roomfit.zs:20 (+1), explosions.zs:663 (+3) | - |
| `rsqgn_chain_escalate` | nosave bool | true | Chain Escalation | explosions.zs:53 | - |
| `rsqgn_chain_kick` | nosave bool | true | Screen Kick on Chains | explosions.zs:708 | - |
| `rsqgn_bd_launchers` | nosave bool | true | BD Launchers | bdlaunch.zs:22 | - |
| `rsqgn_ceilfit` | nosave int | 2 | Ceiling Fit | flip.zs:76, barrel.zs:503 (+1), kinds.zs:554 (+2), 2 more files | - |
| `rsqgn_vx_barrel` | nosave bool | true | Barrel Ring and Chunks | vx.zs:613 | - |
| `rsqgn_vx_frag` | nosave bool | false | Frag Chunks | vx.zs:631 | - |
| `rsqgn_vx_incendiary` | nosave bool | true | Incendiary | vx.zs:647 | - |
| `rsqgn_vx_freeze` | nosave bool | true | Freeze | vx.zs:670 | - |
| `rsqgn_vx_impact` | nosave bool | true | Impact | vx.zs:634 | - |
| `rsqgn_vx_stun` | nosave bool | true | Stun | vx.zs:694 | - |
| `rsqgn_vx_smoke` | nosave bool | true | Smoke | vx.zs:702 | - |
| `rsqgn_vx_flash` | nosave bool | true | Flash | vx.zs:716 | - |
| `rsqgn_vx_charm` | nosave bool | true | Charm | vx.zs:730 | - |
| `rsqgn_vx_infight` | nosave bool | true | Infight | vx.zs:741 | - |

## 4. What others rely on

**`RSQGN_Service`** (upg.zs:99-265): `kind`, `kind.set`, `kind.next`, `kind.word`, `kind.colour`, `kind.colour.of`, `kind.share`, `kinds.owned`, `fuse.count`, `fuse.amber`, `cooked`, `burst`, `impact`, `skeet`, `teeth`, `turned.by`, `g2.neon`, `menu.locked`. Asked by Score, Wheel, Tactical Rig, Controls, Gun Cards, Grapple and the weapon sets.

**Names others read:** `RSQGN_Grenade` and `RSQGN_Ammo` (Controls, Gun Bonsai VR, Gun Cards, Melee, Tactical Rig, Wheel, weapon sets), `RSQGN_Thrown` (Melee, Score, SlowMo), and many `RSQGN_` effect names in SlowMo's list of things with their own clock, in Texture Lights, FlashFlare and Visual Rewards.

**What it asks of others:** SlowMo (the world's speed, once a tic, kept: barrel.zs:303-310), Gun Bonsai VR (levels), Visual Rewards (words), Score.

## 5. What runs when

| When | What | Where | Mark |
|---|---|---|---|
| Every blast | 35 to 69 objects and more by the room | barrel.zs:734-774, barrel.zs:782-900 | The cost. See the table below |
| Every tic, each picture of a blast | Its path, size, tint; ceiling and floor measured; moved | barrel.zs:430-521 | One owner, one measure |
| Every tic, each ember | The engine's movement, then the ceiling measured | barrel.zs:540-566 | Particle |
| Every tic, each piece of debris | The engine's movement, bounce, blink | barrel.zs:596-642 | Particle on liquids; keep the few that bounce |
| Every tic, fire bloom | 18 flames moved | firebloom.zs:100-126 | Particle with a picture |
| Every new thing in the game | Is it a Brutal Doom shot or its blast (16 names); is it an explosion of any mod (kept by name) | bdlaunch.zs:40-49, explosions.zs:328-343 | Already cut hard. One hook could do both |
| Every replaced thing | Two barrel names | barrel.zs:260-269 | Fine |
| Every tic, a fitted explosion of another mod | Compared; fitted again only if changed | explosions.zs:437-448 | Done once already |
| Every tic, always | Is a grenade in hand or out; quick key | hand.zs:428-504 | Leaves early; fine |
| Every missile, while a grenade is out | Listed, for shooting it down | hand.zs:236-245 | Fine: only then |

**One blast, counted from the data** (`barrel_data.zs`, with Debris at 1)

| Blast | Pictures | Embers | Debris | Together | Lasts (tics) |
|---|---|---|---|---|---|
| Barrel #5 to #9 | 9 to 21 | 14 to 21 | 12 to 38 | 35 to 64 | 39 to 59 |
| Neon Crescent | 27 | 14 | 22 | 63 | 47 |
| Grenade on the floor | 25 | 14 | 30 | 69 | 63 |
| Grenade in the air | 17 | 14 | 30 | 61 | 63 |
| Open sky, added | 19 | 0 | 0 | 19 | 116 |
| Low ceiling, added | 10 | 0 | 0 | 10 | 157 |
| Nukage, lava, blood, added | 3 | 0 | 102 | 105 | 213 |

The Effects Cap (600) holds all of them together.

**What was measured** (`TestRig/proftool/README.md`): the barrel question 1.14 to 0.17 µs a spawn (line 130), the launcher question 1.13 to 0.33 (line 131), the ceiling watch 0.44 to 0.36 (line 187); fitting one explosion costs 5.9 µs, and a quarter of all spawns in the test fight were fitted (line 145).

**What was already listed for this mod** (`TestRig/proftool/DECISIONS_2026-11-27.md`): number 4, refit only when something changed: done (explosions.zs:345-448). Number 14, flipbook lights count toward the limit of 8: still open.

## 6. Against the engine

**Does it right**

- Names are tested before settings, and answers kept by class (explosions.zs:324-339).
- Shrapnel is already sums and particles, not objects: 44 pieces from one owner (explosions.zs:1005-1048). That is the pattern for the embers.
- One light a blast, at most 8, changed in steps.
- SlowMo's speed is asked once a tic for all.

**Does by hand what the engine does**

- An ember is a picture that rises, falls and fades. The engine's particle does that with no script at all, and takes a picture, a speed, a pull and a fade.
- Layers move by script on a known path. As `VisualThinker` objects, led by one owner, they need no body and no place in the sector lists. Flat ones on the floor and those pressed to a wall stay as they are.

**Fights the engine**

- Tinted drawing, the kind that turns voxels gray (`TextureLights/zscript/rstl/frames.zs:26-32`): kind blooms (firebloom.zs:58-63), fire column glow (vx.zs:288, vx.zs:313), Flash's ghost and bloom (vx.zs:412, kinds.zs:592), Charm's and Infight's haze (kinds.zs:598), and the white shape of each body when one blast kills three or more (explosions.zs:842). A Frag or a barrel that kills fewer uses none of them.

## 7. Faults found

1. **The README gives Screen Kick on Chains as off** (`Grenade/README.md:45`). It ships on, and a note in the script still says off (explosions.zs:708).
2. **Flipbook blasts carry a light that the limit of 8 does not count** (flip.zs:80-101; the count is at explosions.zs:717).

## 8. How to rebuild it

**The shape.** *Hand* (hold, pin, throw), *grenade* (one thrown thing), *kinds* (one table: color, sound, look, what it does), *blast* (one owner object with its data), *room* (one look at walls, ceiling, sky, liquid, kept for the blast), *fit* (for other mods' blasts).

| # | Step | Gain | Measured or expected | Look or play |
|---|---|---|---|---|
| 1 | **Embers as particles** (your call 1) | 14 to 21 objects a blast, and as many ceiling measures a tic | Counted | Must be put side by side once |
| 2 | **Liquid debris as particles** (your call 2) | 102 objects a blast on slime | Counted | Same |
| 3 | **Fire bloom as particles** | 18 objects a grenade | Counted | Same |
| 4 | **One owner for the layers; one ceiling measure a blast** | Up to 27 ceiling measures a tic for each blast become one or none | Counted; one measure was timed at 5.9 µs at a spawn | None |
| 5 | **No tint** (your call 3) | No gray voxels after these kinds | Follows from the lighting's finding | Same colors |
| 6 | **Flipbook lights counted** | At most 8 lights | Decided idea 14 | A ninth blast at once glows less |
| 7 | **One spawn hook** for launchers and ceiling watch | One name lookup in place of two, on every spawn | Expected, small | None |

**Risks**

- The barrel art and its timing are approved ("i approve all barrel designs"). Keep the data file as it is and change only who plays it.
- SlowMo names many of these classes to leave them to their own clock. Particles started in slow motion must get longer lives and slower speeds, as the shrapnel does already (explosions.zs:970-990).
- Embers and debris count toward the Effects Cap; particles do not. The engine has its own limit on particles, shared by all mods.

**Start-up weight**

| | |
|---|---|
| Script lines | 11,636, of which 2,393 are blast data |
| Classes | 119 |
| Sprite files | 1,512 |
| Pictures, models, sounds | 1,545 (8.19 MB), 39 (3.18 MB), 41 (0.73 MB) |
| Shader blocks | 34, from 3 programs |
| Settings | 66; 57 are the free kind |

**What a rebuild must not lose:** a lit grenade dropped at your feet, never lost; one grenade per press, also with Brutal Doom's own key; a type you chose stays chosen; bosses are not frozen or turned; big blasts scale down whole, never squashed; blasts are never pushed through a ceiling or a wall.

## 9. Not known, and the one test

- How many particles the series uses at the peak of a fight, against the engine's limit.
- **The one test** for step 1: ten barrels in a chain, old and new, in slow motion and at full speed, filmed from one spot.

## 10. Parked for 3.0 on REMA (online play)

Not for now. Throws already travel as events with the hand's pose; effects are marked as this machine's own.
