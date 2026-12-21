# Saber: code read

Read at commit `ce4990fd7327ddd8bf6c271abfaea374e68d5136` (branch `structure-lane`), 2026-12-21. Read only: nothing was built, run or changed. The folder is `QuestSaber/`; most of the script is one file, `zscript.txt`.

## The short version, for the owner

**What it costs today.** Under 0.3% of the game's logic time. The tic is not where this mod is heavy. Its weight is in what it makes the game load, and in what it draws when you fight.

**The way to make it fast:**

1. **Drop the four unused sets of saber pictures.** The mod carries six complete sets of names for the blade in your hand, one for every size, color and blade count. Four of the six are never shown: they are leftovers of older blades you replaced. That is 6,720 of its 10,312 sprite files, 67% of its model definitions (772 of 1,158 KB) and three models of 1.29 MB each. Nothing you see uses them.
2. **Draw the swing as particles, not as objects.** Each fast swing makes up to four glowing objects a tic per blade, each returned bolt up to five a tic. Each object lives, ticks and asks SlowMo for its speed.
3. **Stop using the drawing that turns voxels gray.** This mod is the heaviest user of it yet found: every swing's trail, every cut, and the outline on the monster your off hand points at.

**Your calls:**

| # | Question | What you gain | What changes for you | My advice |
|---|---|---|---|---|
| 1 | Delete the four unused picture sets? | A tenth of the engine's limit on sprite pictures back, a shorter start | Nothing | Yes. Best gain in this mod |
| 2 | Swing trail and bolt trail as plain glowing particles? | Fewer objects in every fight | Round glows become the engine's own round particles: a little simpler | Look at the two side by side once |
| 3 | The force outline and glows drawn without tint? | No gray voxels while the saber is out | Same colors, from pictures made in those colors | Yes |
| 4 | Three lights per blade, or two? | Up to two lights fewer near every wall and monster with two sabers | The glow on walls is a little less even along the blade | Try two; the setting is there today (Blade Light) |

## 1. What it does for the player

A lightsaber in each hand that cuts by your real swing. It turns fireballs and bullets, parries claws, locks blade on blade, and flies to marked monsters and back. With it comes the Force: push, pull, grip and fling, a long jump, and with Gun Bonsai lightning and more. A training remote gives you something to practice on.

## 2. Features

`QuestSaber/README.md:13-68` has every row for the player.

| # | What | Where | Settings (default) | Your words |
|---|---|---|---|---|
| 1 | The two sabers: draw, hold, holster, second blade | zscript.txt:3366-3400, zscript.txt:7062-7214 | Dual Sabers on; Start With Saber on | "stop letting the sabers switch hands, it fucks them completely" (zscript.txt:1196-1197) |
| 2 | Hilt, blade and hand on the hilt | zscript.txt:529-637 | sizes 1.3, colors, Hand on the Hilt on | "the saber beam must be pure energy" |
| 3 | Swing, stab, lean: the cut | zscript.txt:1299-1414, zscript.txt:2050-2196 | Damage 30; Swing to Cut 8 | "walking around causes the saber to register swings" |
| 4 | Turning missiles, stopping bullets, parries | zscript.txt:2264-2560, zscript.txt:6755-6782 | Block Width 1.5; Turned Shots Go: your aim | |
| 5 | Blades crossed: clash, lock, guard | zscript.txt:2918-3155 | none | |
| 6 | Lock on, throw, return, recall | zscript.txt:760-1000, zscript.txt:3160-3250, zscript.txt:4171-4570 | Targets 5 | "one throw for everything" |
| 7 | Hum by speed, whoosh, burn marks | zscript.txt:1361-1371, zscript.txt:2892-2916 | Swing Hum Boost 1.1 | "blade hum by speed" |
| 8 | Lights on the blade | zscript.txt:3252-3285 | 3 | |
| 9 | Force: push, pull, grip, fling, jump | zscript.txt:4830-5510 | on | "the Force push must turn Doom's fireballs and other missiles back"; "one press. one push" |
| 10 | Force by upgrades: lightning, speed, shockwave, chains | zscript.txt:5556-5870 | with Gun Bonsai VR | |
| 11 | Training remote | zscript.txt:6099-6600 | Remote Paid Rounds 2 | |
| 12 | Other mods' sabers become this one | zscript.txt:6658-6674, zscript.txt:6746-6750 | Sword Becomes Saber on | |
| 13 | Sabers at the hip without the Rig, drawn by the grip | zscript/ubqs_hip.zs:48-150 | Show Sabers on | "Give them a spot without the Rig" |

The sabers and the Force item travel with you. A thrown saber does not cross a map change.

## 3. Every setting

| Setting | Kind | Default | Menu row (range) | Read by | Other mods |
|---|---|---|---|---|---|
| `ubqs_on` | nosave bool | true | Sabers | zscript.txt:6637 | - |
| `ubqs_dual_mode` | nosave int | 2 | Dual Sabers | zscript.txt:6683 (+2), ubqs_hip.zs:53 | TacticalRig |
| `ubqs_dual_start` | nosave int | 0 | Second Saber Starts | zscript.txt:7133 | - |
| `ubqs_damage` | nosave float | 30.0 | Damage (15 to 60) | zscript.txt:2062 (+2) | - |
| `ubqs_locks` | user int | 5 | Lock On Targets (1 to 5) | zscript.txt:786 | - |
| `ubqs_color` | user int | 3 | Main Color | zscript.txt:508 | - |
| `ubqs_size` | user float | 1.3 | Main Length | zscript.txt:496 | ShieldSaw |
| `ubqs_color_off` | user int | 2 | Off Color | zscript.txt:508 | - |
| `ubqs_size_off` | user float | 1.3 | Off Length | zscript.txt:495 | - |
| `ubqs_lights_offhand` | user bool | true | Off Blade Light | zscript.txt:3261 | - |
| `ubqs_swing_cut` | nosave float | 8.0 | Swing to Cut (3 to 20) | zscript.txt:1381 | - |
| `ubqs_blade_width` | nosave float | 1.5 | Block Width (0.5 to 6) | zscript.txt:1950 | - |
| `ubqs_hitstop` | nosave int | 0 | Hit Stop | zscript.txt:795 | - |
| `ubqs_parry_slowmo` | nosave bool | false | Parry Slow Motion | zscript.txt:2709 | SlowMo |
| `ubqs_keys_main` | nosave string | "446" | none | ubqs_hip.zs:107 | - |
| `ubqs_keys_off` | nosave string | "443 436" | none | ubqs_hip.zs:108 | - |
| `ubqs_show` | user bool | true | Show Sabers | ubqs_hip.zs:58 | TacticalRig |
| `ubqs_hum_swing` | user float | 1.1 | Swing Hum Boost (0 to 3) | zscript.txt:1371 | - |
| `ubqs_bd_sword` | nosave bool | true | Sword Becomes Saber | zscript.txt:6667 | - |
| `ubqs_alt` | user int | 1 | Force Push on Alt | zscript.txt:764 | - |
| `ubqs_start` | nosave bool | true | Start With Saber | zscript.txt:7079 | - |
| `ubqs_world_saber` | user bool | false | none | zscript.txt:1665 | - |
| `ubqs_lights` | user int | 3 | Blade Light | zscript.txt:3254 (+1) | - |
| `ubqs_deflect_aim` | user int | 1 | Turned Shots Go | zscript.txt:2329 | - |
| `ubqs_deflect_lead` | nosave float | 3.0 | Shot Lookahead (1 to 6) | zscript.txt:2280 | - |
| `ubqs_force` | nosave int | 1 | The Force | zscript.txt:762 (+19) | GunBonsaiOffhandVR, Score, VisualRewards |
| `ubqs_force_jump` | nosave int | 1 | Force Jump | zscript.txt:5467 | - |
| `ubqs_force_saber` | nosave bool | true | Force Only With Saber | zscript.txt:6893 | - |
| `ubqs_hilt_hand` | user int | 1 | Hand on the Hilt | zscript.txt:586 | - |
| `ubqs_fhand_mesh` | user int | 0 | Force Hand | zscript.txt:6069 (+2) | - |
| `ubqs_lightning_beam` | nosave int | 1 | Lightning Beam | zscript.txt:5657 (+1) | - |
| `ubqs_force_gesture` | user float | 2.0 | Gesture Sharpness (0.5 to 6) | zscript.txt:4965 | - |
| `ubqs_gesture_straight` | user float | 0.55 | Gesture Straightness (0.2 to 0.95) | zscript.txt:4972 | - |
| `ubqs_haptics` | user int | 1 | Rumble | zscript.txt:875 (+1) | - |
| `ubqs_lefty` | user int | -1 | Rumble Hand | zscript.txt:3664 | - |
| `ubqs_remote_level` | user int | 2 | Remote Start Level (1 to 3) | zscript.txt:6162 (+1) | - |
| `ubqs_remote_paid` | server int | 2 | Remote Paid Rounds (0 to 10) | zscript.txt:6186 | - |
| `ubqs_diag` | user int | 0 | Debug View | zscript.txt:989 (+16), ubqs_hip.zs:85 | - |

Ninety-five more names were once settings and are now fixed numbers in the script, each marked "fixed: was". They cost nothing, but much code behind them can never run (section 6).

## 4. What others rely on

**`UBQS_SaberService`** (zscript.txt:7389-7458): `saber.lit`, `blocked`, `perfect`, `pulled`, `thrown.leg`, `gripped`, and `menu.locked` for menus. Asked by Score, Visual Rewards, Distance Grab, ShieldSaw and Controls.

**Names others read:** `UBQS_Saber`, `UBQS_SaberOff`, `UBQS_ForceHand` (Tactical Rig, Wheel, ShieldSaw, Melee, Gun Cards, Gun Bonsai VR, Optimization, Controls), `UBQS_Force` (Gun Bonsai VR, Score, Visual Rewards), `UBQS_Thrown` (Score, Controls), the settings `ubqs_size` (ShieldSaw) and `ubqs_dual_mode` (Tactical Rig, Distance Grab), and `ubqs_show` (Tactical Rig).

**Tactical Rig's list of hand poses names every picture set** (`TacticalRig/RSQTRLAY.txt:9132` and on): 640 of its 10,235 lines are for the four unused sets. They go with them.

**What it asks of others:** Gun Bonsai VR (levels, once a second), SlowMo (speed, every tic for each effect), Score (points for the remote), Tactical Rig (is there a holster). It reads settings of the engine: `vr_snapTurn`, `vr_control_scheme`, `vr_vunits_per_meter`.

## 5. What runs when

| When | What | Where | Mark |
|---|---|---|---|
| Every tic, each saber carried, held or not | Hand motion kept, snap turns caught, size looked up | zscript.txt:1189-1290 | A saber in the bag needs none of it |
| Every tic, blade lit | Speed, hum, cut test, missile test, wall test, lights moved | zscript.txt:1299-1414 | Needed |
| Every tic, saber in hand | Two picture names put together from text | zscript.txt:525, zscript.txt:624 | Only when size, color or blades change |
| Every tic, fast swing, per blade | Two to four glow objects | zscript.txt:1897-1922 | Particles |
| Every tic, returned bolt | Two to five glow objects | zscript.txt:343-353 | Same |
| Every tic, each effect object | Asks SlowMo for the speed | zscript.txt:3785-3800 | Once a tic in one place |
| Every 6 tics, second saber or Force hand up | Search ahead for a monster to grip | zscript.txt:5256-5317 | Done once already: it was every tic |
| Every tic, always | Track the play space's turn; the Force hand rule; hip display; gun flick | zscript.txt:7263-7294, zscript.txt:6946-6975, zscript/ubqs_hip.zs:48-70, zscript.txt:7704-7728 | Only with a saber |
| Every 5 tics | Every item you carry walked, looking for other mods' sabers | zscript.txt:7093-7106 | On pickup is enough |
| Every bullet a monster fires | Every item you carry walked, looking for a saber | zscript.txt:6772-6780 | Keep the two sabers in hand |
| Every missile fired by anyone | Put on a list | zscript.txt:7592-7595 | One list for the series; see ShieldSaw |
| Every actor replaced at spawn | Is it another mod's saber | zscript.txt:6746-6750 | Good since the last pass |
| Every contact | A new object only to make a sound | zscript.txt:3546-3556 | One emitter per saber |

**What was measured** (`TestRig/proftool/README.md`): the replacement check 1.60 to 0.46 µs a spawn (line 128), noting a missile 0.79 to 0.35 µs (line 132).

**What was already listed for this mod** (`TestRig/proftool/DECISIONS_2026-11-27.md:47-50`): 24, trail and bolt as particles: still open, "up to ~280+" spawns a second. 25, one sound emitter: still open. 26, the outline search every 6 tics: done. 27, ask SlowMo once a tic: still open.

## 6. Against the engine

**Does it right**

- The blade is drawn in the hand's own layer, so it follows the controller with no lag. The world copy is used only when the engine hides the off hand (zscript.txt:1658-1669).
- The wall test keeps one tracer and leaves early (zscript.txt:2892-2905).
- Lights are moved, not respawned.

**The big one: picture sets**

The engine has room for 65,535 sprite pictures in the whole load order (`design/PLANNED_PROJECTS.md:143-149`). This mod takes 10,312, more than any other. A MODELDEF entry cannot read a setting, so the mod has one name per size, color and blade count: 80 names of 21 frames, 1,680 files a set.

| Set | Model | Shown? |
|---|---|---|
| K | hilt only | Yes: every draw (zscript.txt:524-525) |
| G | the glow in the hand | Yes (zscript.txt:624) |
| S | the old solid tube | No: its switch is fixed off (zscript.txt:524) |
| L, M, N | hilt with a short stub of blade | No: named only in the "never entered" list (zscript.txt:3402-3404, zscript.txt:3437-3446) |

Of the 21 frames in the sets that are used, the states ask for 8 (0 to 2, 13 to 17) plus the empty one, 18 (zscript.txt:3366-3399, zscript.txt:532). The other 12 are mostly fixed swing poses (zscript.txt:27-28) that no state asks for.

And color need not be a name at all: the engine can change a model's skin from script. BD22 VR Reloaded's hand tones already do that to this very saber (zscript.txt:584-585).

**Fights the engine**

- `AddShaded` and `AddStencil` sprites, the kind Texture Lights found leave a flat gray fill on voxels drawn after them (`TextureLights/zscript/rstl/frames.zs:26-32`):
  - every tinted effect: trails, cut flashes, sparks, bolt trails (zscript.txt:3778-3782)
  - the grip outline, up whenever your off hand points at a monster with a second saber (zscript.txt:5951)
  - lock marks (zscript.txt:4586), the remote's panel (zscript.txt:6534)

## 7. Faults found

1. **Four of six picture sets are dead weight** (section 6).
2. **A note in the settings file is wrong about crossed blades** (`QuestSaber/CVARINFO:75-79`): it says crossing brings up the world saber. The code brings it up only for a two-hand grip (zscript.txt:1661-1665); crossing brings up the world glow (zscript.txt:1804).
3. **The README and the shipped defaults agree on every row checked.**

## 8. How to rebuild it

**The shape.** One file of 7,800 lines is hard to work on safely. Five parts: *saber* (hold, look, motion), *blade* (cut, block, clash), *thrown*, *Force*, *remote*. Shared small things (sound emitter, effects, missile list, SlowMo's speed) once each.

| # | Step | Gain | Measured or expected | Look or play |
|---|---|---|---|---|
| 1 | **Take out sets S, L, M, N** (your call 1): files, MODELDEF blocks, names in the never-entered list, the stub models, and Tactical Rig's 640 lines | 6,720 files; 800 of 1,370 blocks; 3.87 MB of models | Counted | None |
| 2 | **Take out the frames nobody asks for** in K and G | Up to 1,920 more | Counted from the states | None; look once at every draw and holster |
| 3 | **Color by skin, not by name** | K and G shrink to an eighth | Expected; needs one test in the headset | Same |
| 4 | **Trails as particles** (your call 2) | The largest number of objects this mod makes | Spawns listed by an earlier lane, not timed | Slightly simpler glow |
| 5 | **No tinted sprites** (your call 3) | No gray voxels | Follows from the lighting's finding | Same colors |
| 6 | **One emitter per saber; SlowMo's speed once a tic** | A spawn per contact; a call per effect per tic | Expected | None |
| 7 | **Sabers not in a hand asleep; keep the two sabers instead of walking the bag** | Work each tic and at each monster bullet | Expected, small | None |

**Risks**

- The saber's motion code is tuned to your arm over many rounds (walking, snap turns, late hand poses). Move it, do not rewrite it.
- `MODELDEF` stops the game on a sprite name it does not know: names, blocks and files must go in one step.
- Gun Bonsai pays the Force's hits through the saber it points at (zscript.txt:5524-5529). Keep that link.

**Start-up weight**

| | |
|---|---|
| Script lines | 10,484 |
| Classes | 65 |
| Sprite files | 10,312 of 72 bytes each, nearly all empty stand-ins for models |
| MODELDEF | 1,370 blocks, 27,037 frame lines |
| Models, sounds | 19 (7.26 MB), 59 (3.25 MB) |
| Settings | 38; 18 are the free kind |

**What a rebuild must not lose:** each saber stays in its own hand; walking and turning never cut; a shot must truly cross the blade; one push per press; the second saber comes up only in a free hand; with the gun mod's hands loaded, the gun mod owns the off hand while a gun is out; allies' shots are left alone.

## 9. Not known, and the one test

- How long 10,312 small files add to the start was not measured.
- **The one test** after step 1: start the game, then draw, throw and cross blades in the largest and smallest size and in two colors.

## 10. Parked for 3.0 on REMA (online play)

Not for now. The play space tracker works for this machine's player only and says so (zscript.txt:7252). The rest already asks each owner's settings.
