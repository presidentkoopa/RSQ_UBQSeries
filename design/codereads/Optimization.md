# Optimization (folder `Gore`): code read

Read at commit `ce4990fd7327ddd8bf6c271abfaea374e68d5136` (branch `structure-lane`), 2026-12-21. Read only: nothing was built, run or changed. Files without a folder are in `Gore/zscript/rsqgo/`.

## The short version, for the owner

**What it costs today.** 0.8% of the game's logic time, and it saves far more than that. This is the one mod whose whole job is speed, and it is the best built one so far for this engine: things that rest are put to sleep and cost nothing, and thousands of blood drops are drawn by the engine's lightest effect.

**So the gains left are different here:**

1. **Start-up.** This mod is 118,387 lines of script and 2,024 classes, more than every other mod in the series. Two fifths of it (46,453 lines, 776 classes) is only for Brutal Wolfenstein II, and it is read at every start whether that mod is loaded or not.
2. **One question less a spawn.** Every object born in the game is looked up in several name lists here, in three separate places. One list with one answer would do.
3. **More of the same medicine.** The things it does not yet take over are where the next frames are: Brutal Doom's own tokens, casings of players' guns, ricochet sparks.

**Your calls:**

| # | Question | What you gain | What changes for you | My advice |
|---|---|---|---|---|
| 1 | Split the Brutal Wolfenstein II half into its own small pk3? | Two fifths of this mod's script gone from every normal start | When you play Brutal Wolfenstein II you load one more file | Yes |
| 2 | Take out the Quest budgets and the Platform switch? | Seven settings and their menu rows gone | Nothing on your PC | Yes: "fuck quest. pcvr all the way" |
| 3 | Painted Floors: 12 stretches of floor kept as pictures. Keep? | Nothing to gain that is known | Nothing | Keep |

**Faults worth knowing** (section 7): the notes point at a measurement file that is not in the repo, and one search over all shoot-through lines of the map is made by every monster bullet every tic.

## 1. What it does for the player

Brutal Doom's blood, meat, bullet hits, sparks and fire look the same and cost a fraction. Nothing of Brutal Doom's is edited: as each of its effects is about to be born, this mod steps in and plays it back from Brutal Doom's own pictures and sounds in a cheaper way. Blood stays for good; the oldest is painted into the floor. Monsters' bullets are light until the tic before they hit. Turn it off and Brutal Doom's own runs.

## 2. Features

`Gore/README.md:19-37` has every row for the player.

| # | What | How it saves | Settings (default) | Your words |
|---|---|---|---|---|
| 1 | Hit blood: spray, mist, jets, sound, wall decals | Each drop's whole flight is worked out once with one line trace (emit.zs:695-745); then a visual effect plays it, and sleeps between pictures (emit.zs:1385-1452) | Gore Takeover on; Spray And Mist full; Blood Level 2 | "rsq optimize isn't switched on by default" (now it is) |
| 2 | Floor and ceiling blood that stays, grows, drips, and gets on boots | The spot is an actor that never ticks; spots of a color merge (residue.zs:837-910); boots are checked on a timing wheel (residue.zs:1521-1583) | 512 floor, 128 ceiling; Merge on; Drips on | |
| 3 | Old blood painted into the floor | Twelve 512 by 512 pictures; at most 160 to 640 small fills a tic (paint.zs:332-380) | Paint Old Blood, Paint As It Lands on | |
| 4 | Meat, limbs, heads, casings: fly, land, can be kicked and shot | Asleep once at rest; the oldest recycled past 160 (chunks.zs:79-137, chunks.zs:555-580) | 192 flying, 160 kept | |
| 5 | A death's whole spray in one call | One short-lived object runs a list (deaths.zs:547-572) in place of 150 to 250 actors | same | |
| 6 | Bullet impacts, marks | (fx.zs:470-590) | Impacts on; 512 holes kept | |
| 7 | Decorations' flames, sparks and smoke made only where you can see them | 48 emitters looked at a tic; the answer kept 8 tics for each 64-unit cell (fx_decor.zs:53-152) | on; 4096 units | |
| 8 | A fight's fire, smoke and trails | Played as visual effects (fx.zs, fx_exact.zs) | on | |
| 9 | Monster Rounds: bullets fly light, Brutal Doom's own takes the hit | One trace and one small search a tic (rounds.zs:109-189, rounds.zs:463-495) | on; near you 448 units | |
| 10 | Monster hitscans fly and can be dodged | (rounds.zs:579-619) | on; speed 80 | |
| 11 | Lost soul trails | (souls.zs) | on | you accepted a slight look change |
| 12 | Upkeep: tokens, still things, unseen emitters, long rests and head boxes sleep | (upkeep.zs:143-520) | five switches, all on | "Fix ours, then takeovers" |
| 13 | Brutal Wolfenstein II has its own set | (manager.zs:312-366) | none | "expand RSQ Optimize to help benefit these mods as well" |
| 14 | Bullet looks: Brutal Doom's tracers wear SlowMo's round | A second handler hears every spawn (rounds.zs:639-664) | none | |

What stays through a save: the blood, the meat, the log of painted marks, bullets in flight, emitters. Drops in the air do not. A new map starts clean.

## 3. Every setting

| Setting | Kind | Default | Menu row (range) | Read by | Other mods |
|---|---|---|---|---|---|
| `rsqgo_on` | nosave bool | true | Gore Takeover | residue.zs:240, manager.zs:240 (+1) | - |
| `rsqgo_cfgver` | nosave int | 0 | none | manager.zs:247 | - |
| `rsqgo_amount` | nosave int | 2 | Gore | death_summary_bw.txt:8 (+1), death_summary.txt:8 (+1), deaths.zs:453, 1 more files | - |
| `rsqgo_fx` | user int | 2 | Spray And Mist | emit.zs:87 (+2) | - |
| `rsqgo_residue` | nosave int | 2 | Blood That Stays | residue.zs:393 (+2), emit.zs:477, paint.zs:162 | - |
| `rsqgo_drips` | user bool | true | Ceiling Drips | residue.zs:1210 | - |
| `rsqgo_screen` | user bool | true | Screen Blood | manager.zs:517 | - |
| `rsqgo_platform` | nosave int | 0 | Platform | residue.zs:394, emit.zs:1022 (+1), chunks.zs:503 (+1) | Ballistics |
| `rsqgo_fly_all` | nosave int | 192 | Flying All (0 to 512) | chunks.zs:509 | - |
| `rsqgo_fly_some` | nosave int | 96 | Flying Some (0 to 512) | chunks.zs:509 | - |
| `rsqgo_fly_quest` | nosave int | 96 | Flying Quest (0 to 512) | chunks.zs:509 | - |
| `rsqgo_floor_all` | nosave int | 512 | Floor All (0 to 2048) | residue.zs:395 | - |
| `rsqgo_floor_some` | nosave int | 192 | Floor Some (0 to 2048) | residue.zs:396 | - |
| `rsqgo_floor_quest` | nosave int | 160 | Floor Quest (0 to 2048) | residue.zs:397 | - |
| `rsqgo_floor_none_fade` | nosave int | 10 | Floor Fade (1 to 60) | residue.zs:973 | - |
| `rsqgo_ceil_all` | nosave int | 128 | Ceiling All (0 to 512) | residue.zs:395 | - |
| `rsqgo_ceil_some` | nosave int | 48 | Ceiling Some (0 to 512) | residue.zs:396 | - |
| `rsqgo_ceil_quest` | nosave int | 48 | Ceiling Quest (0 to 512) | residue.zs:397 | - |
| `rsqgo_meat_all` | nosave int | 160 | Meat All (0 to 512) | chunks.zs:510 (+1) | - |
| `rsqgo_meat_some` | nosave int | 64 | Meat Some (0 to 512) | chunks.zs:510 | - |
| `rsqgo_meat_quest` | nosave int | 64 | Meat Quest (0 to 512) | chunks.zs:510 (+1) | - |
| `rsqgo_merge` | nosave bool | true | Merge Spots | residue.zs:247 | - |
| `rsqgo_paint` | nosave bool | true | Paint Old Blood | residue.zs:570 (+1), paint.zs:162 | - |
| `rsqgo_paint_land` | nosave bool | true | Paint As It Lands | residue.zs:570 (+1) | - |
| `rsqgo_paint_tiles` | nosave int | 12 | Painted Floors (2 to 16) | paint.zs:94 | - |
| `rsqgo_smear_all` | nosave bool | false | Smear Everyone | residue.zs:253 | - |
| `rsqgo_spray_level` | nosave int | 2 | Blood Level | emit.zs:130, deaths.zs:211 | - |
| `rsqgo_part_all` | user int | 50 | Share All (5 to 100) | emit.zs:1039 | - |
| `rsqgo_part_some` | user int | 25 | Share Some (5 to 100) | emit.zs:1039 | - |
| `rsqgo_part_quest` | user int | 25 | Share Quest (5 to 100) | emit.zs:1039 | - |
| `rsqgo_part_none` | user int | 5 | Share None (0 to 50) | emit.zs:1039 | - |
| `rsqgo_guard_pc` | user bool | false | Frame Guard PC | emit.zs:1022 | - |
| `rsqgo_guard_quest` | user bool | true | Frame Guard Quest | emit.zs:1022 | - |
| `rsqgo_fx_impacts` | nosave bool | true | Bullet Impacts | fx.zs:271 | - |
| `rsqgo_fx_marks` | nosave int | 512 | Bullet Holes Kept (0 to 4096) | fx.zs:532 | - |
| `rsqgo_fx_decor` | nosave bool | true | Decorations | fx_cards_summary.txt:302, fx_decor.zs:129, fx.zs:271 | - |
| `rsqgo_fx_decor_dist` | nosave int | 4096 | Decoration Distance (0 to 16384) | fx_decor.zs:68 | - |
| `rsqgo_fx_combat` | nosave bool | true | Fire And Smoke | fx_cards_summary.txt:698, fx.zs:271 | - |
| `rsqgo_rounds` | nosave bool | true | Monster Rounds | rounds.zs:308 | - |
| `rsqgo_rounds_near` | nosave int | 448 | Hand Back Distance (0 to 2048) | rounds.zs:309 | - |
| `rsqgo_rounds_hitscans` | nosave bool | true | Hitscans Become Rounds | rounds.zs:308 | Ballistics |
| `rsqgo_rounds_hitscan_speed` | nosave int | 80 | Hitscan Round Speed (20 to 200) | rounds.zs:605 | - |
| `rsqgo_rounds_close` | nosave bool | true | Rounds Near You | rounds.zs:310 | - |
| `rsqgo_up_tokens` | nosave bool | true | Park Tokens | upkeep.zs:272 | - |
| `rsqgo_up_still` | nosave bool | true | Park Still Things | upkeep.zs:272 | - |
| `rsqgo_up_unseen` | nosave bool | true | Park Unseen Emitters | upkeep.zs:272 | - |
| `rsqgo_up_rests` | nosave bool | true | Sleep Through Rests | upkeep.zs:272 | - |
| `rsqgo_up_heads` | nosave bool | true | Park Head Boxes | upkeep.zs:273 | - |
| `rsqgo_fx_souls` | nosave bool | true | Lost Soul Trails | manager.zs:329 | - |
| `rsqgo_debug` | nosave noarchive bool | false | Debug Log | residue.zs:1711 (+1), manager.zs:319 (+4), paint.zs:189 (+2) | - |

## 4. What others rely on

**No service, no requests.** Other mods do not ask it anything. They rely on what it leaves alone:

- Score's head bloods and sensors are never taken; Brutal Doom's head boxes still take each shot.
- ShieldSaw, Melee, Distance Grab and sabers see Brutal Doom's own bullet whenever you could stop one (rounds.zs:402-434).
- SlowMo: while anything is slowed every bullet is Brutal Doom's own (rounds.zs:325-341).
- Monsters: its shot mark is copied when a round hands back (rounds.zs:151-160).

**What it asks of others:** SlowMo (`scale`), Melee (`guard`), Distance Grab (`hold.full`), the settings `ssq_guard`, `ssq_guard_stowed`, `rsqml_on`, and Droplets' five looks (paint.zs:251-279). Each is found once and kept.

**Shared with Droplets.** The painted floor uses a copy of Droplets' shader made by a tool (`Gore/tools/paint_shader.py`). A change of Droplets' blood must run that tool, or the two bloods part.

**Class names are the contract.** 2,024 classes, most named after the Brutal Doom class they stand for. Saves hold them.

## 5. What runs when

| When | What | Where | Mark |
|---|---|---|---|
| Every spawn of anything | Is it ours? A parent check, a soul check, the switch, then one list; what nobody takes is remembered | manager.zs:324-400 | Good since 12-03; the "nobody takes it" answer should come first, not after the other questions |
| Every spawn of anything | What kind of upkeep is it | upkeep.zs:276-289 | One map read; fold into the same answer |
| Every spawn of anything | Is it a tracer that needs a new look | rounds.zs:650-664 | same |
| Every tic | Sleepers due now are woken: a heap, so only the first is looked at | upkeep.zs:144-174 | Right |
| Every tic | 16 still things, 24 unseen emitters, 48 decorations looked at in turn; every head box | upkeep.zs:348-450, fx_decor.zs:124-152 | Right. A sight line only every 8 tics for each cell |
| Every tic while blood moves | The schedule of drops, drips and boots | residue.zs:1708-1776, emit.zs:1103-1195 | Right. Lists cut from the front one by one (residue.zs:1715-1753) could be cut once |
| Every tic, each monster bullet in flight | One trace, one small search, then **every line on the map that a shot can trigger** | rounds.zs:463-495 | Only lines near the bullet |
| Every tic (screen side) | Twelve tiles checked, five looks read, fills painted | paint.zs:332-380 | Fine; looks on change |
| A moved lift or door | Sleepers on it ride along | manager.zs:60-160 | Right, and easily forgotten: keep |

**What was measured** (earlier lanes)

- A 100-monster fight on the rig: 71 to 75 frames a second with the gore taken over, 46 to 56 with Brutal Doom's own (`Gore/README.md:12-13`).
- Before: about 1,500 spawns a second, 400 of them gore, 1,050 thinking gore actors at the peak; one zombie blown apart made 150 to 250 actors (`design/GORE_SYSTEM_DESIGN.md:45-53`).
- Asking "is it ours" for a class nobody takes: 2.73 to 0.74 µs (`TestRig/proftool/README.md:127`).
- A monster bullet: 0.003 ms a tic in place of 0.017; it pays from the third tic of flight (`Gore/README.md:219-220`, rounds.zs:226-231).
- 60 to 280 visual effects at 0.9 to 1.2 µs each before they learned to sleep (emit.zs:1216-1217).

## 6. Against the engine

**Does it right.**

- **Sleeping is real.** A resting thing is moved to a list the engine never walks, not merely told to do nothing.
- **Visual effects, not actors**, for all that cannot be touched. A track with no gravity is flown by the engine itself.
- **The wall trace is one**, worked out ahead, not one a tic.
- **40 of 50 settings are the free kind.**
- Brutal Doom's classes are looked up by name at run time, so it loads without them.

**Does by hand what the engine does.** Nothing of weight.

**Fights the engine.** Only in size. The engine reads and compiles every class at each start; 1,304 classes for flying pieces, wall blood and stains differ from each other in pictures and numbers. A class is needed only where the engine must have a name.

## 7. Faults found

1. **Every monster bullet looks at every trigger line of the map, every tic** (rounds.zs:491-493). On most maps that list is short or empty. On a big map with many shoot-through triggers it grows with the map. The engine's own block search gives only the lines near the bullet.
2. **The notes cite `proof/bdperf/RESULT.md`** (emit.zs:1216, upkeep.zs:2) and it is not in the repo. The numbers behind the sleeping design cannot be checked.
3. **Quest rows are still there** although Quest is out: seven settings (section 3). They do nothing on your PC.
4. **`rsqgo_cfgver`** has no menu row. Right as it is.

## 8. How to rebuild it

**The shape.** Keep it. Do not rebuild the engine room of this mod; it is the pattern the other mods should copy: a table by name, one object to hold what rests, a wake heap, work in turns with a fixed number a tic. Change its size and its doorway.

| # | Step | Gain | Measured or expected | Look |
|---|---|---|---|---|
| 1 | **Brutal Wolfenstein II in its own pk3** (your call 1) | 46,453 of 118,387 lines and 776 of 2,024 classes not read at a normal start | Counted. The seconds are not measured | Same |
| 2 | **One answer per class name** at spawn: taken by whom, what upkeep, what tracer look, or nothing. Asked first | Part of the 0.74 µs a spawn, and the two other lookups, at 1,100 to 1,400 spawns a second in the big fight | The 0.74 is measured, the gain is expected | Same. The answer must be dropped when a switch changes |
| 3 | **Trigger lines near the bullet only** | A list walk per bullet per tic | Expected; large only on large maps | Same |
| 4 | **Pieces from one class with a table** in place of one class each, for those that have no states of their own | Most of the rest of the start-up weight | Expected. Needs care: a kicked or shot piece runs its own states today | Must be the same: check with the lint tools in `Gore/tools/` |
| 5 | **Take over more.** First count, on the wave fight, what still ticks after this mod | Not known until counted | Nothing to say yet | Each new takeover is shown to you |
| 6 | **Quest rows out** (your call 2) | Seven settings | Counted | None |

**Risks**

- Old saves name these classes. After steps 1 and 4 a save made before does not load.
- The tables are generated from Brutal Doom's files by `Gore/tools/`. Change the tools, never the output.
- The order of the lists matters: Brutal Wolfenstein's set, then what it keeps, then ours (manager.zs:339-368).

**Start-up weight**

| | |
|---|---|
| Script lines | 118,387: flying pieces 79,309, hit blood 13,763, effects 5,899, deaths 5,730, stains 3,213, all generated; about 10,000 by hand |
| Classes | 2,024 |
| Pictures, models, sounds | 174 (0.22 MB), 2, none: it plays Brutal Doom's own |
| Shaders | 2, used 18 times |
| Settings | 50 |

**What a rebuild must not lose:** the sweep of sleepers on a moving floor; waking a sleeper when it is hurt; bullets near you being Brutal Doom's own; the finished state of every pool and drip after a load; that switching anything off gives Brutal Doom back at once.

## 9. Not known, and the one test

- How long this mod takes at start, and how much of it is the Wolfenstein half.
- What still ticks in a big fight now.

**The one test:** start the game with and without this one pk3, three times each, with a stopwatch. That gives the seconds step 1 and 4 can win.

## 10. Parked for 3.0 on REMA (online play)

Not for now. Blood on your screen, spray and particle shares are your machine's only, on their own dice; all that can be touched runs for everyone. That split was planned and is right. In a net game each player counts as able to block, so rounds stay Brutal Doom's own near everyone.
