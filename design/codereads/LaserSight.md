# Laser Sight: code read

Read at commit `ce4990fd7327ddd8bf6c271abfaea374e68d5136` (branch `structure-lane`), 2026-12-21. Read only: nothing was built, run or changed. Files without a folder are in `LaserSight/zscript/rsqls/`. Brutal Doom VR Reloaded was read at `structure-lane` too.

## The short version, for the owner

**What it costs today.** 0.21 ms a tic when last timed; most of it is two line traces a hand and the work around them. The mod is under 0.3% of the game's logic time. **Its real weight is at the start: 7,416 voxel files, 39.5 MB, one for each length of beam of each gun.** The engine reads every one of them before the first map, needed or not.

**The good news: almost nothing needs them any more.** They were made because a beam in the off hand could only be a voxel. On 2026-12-15 you asked for the real beam in the off hand too, and Brutal Doom VR Reloaded now carries it: all 66 gun classes in this mod's table are on its list. Only guns from other packs still fall back to the voxels: your two weapon sets, which borrow up to 50 of the 102 gun shapes, and the 1911.

**The way to make it fast:**

1. **Give the weapon sets the same off-hand beams**, with the tool that made Brutal Doom's, then delete all 7,416 voxels.
2. **One beam for all lengths.** Today each length of each gun also has its own sprite name. A model's animation frame can be the length. That frees about 7,300 of the engine's 65,535 sprite frames.
3. **One line a hand for the whole series.** Distance Grab, Wheel and Grapple trace nearly the same line again.

**Your calls:**

| # | Question | What you gain | What changes for you | My advice |
|---|---|---|---|---|
| 1 | Give the weapon sets their own off-hand beams and delete the voxels? | 7,416 files and 39.5 MB less to load at every start | The off hand's beam on set guns gets the pulses and looks it lacks today | Yes. The best gain in this mod |
| 2 | Plain Brutal Doom packs that do not carry the list: no beam in the off hand, or keep voxels for them? | See 1 | Players without Brutal Doom VR Reloaded lose only the off hand's beam; the dot stays | No beam. This is your series, on your pack |
| 3 | The dot on enemies without tint? | No gray voxels behind an aimed-at monster | Same color | Yes |

## 1. What it does for the player

A beam leaves each gun's own muzzle, runs down its true barrel line and stops at what it hits, with bright packets running along it. On an enemy there is a dot that breathes, and shows when you are on the head. Low ammo makes the beam crackle red; fire, lightning, acid or poison on the gun show in it. A launcher can show the arc of its shot.

## 2. Features

`LaserSight/README.md:10-65` has every row for the player.

| # | What | Where | Settings (default) | Your words |
|---|---|---|---|---|
| 1 | The beam, placed on the gun by the engine itself | beam.zs:1-52, beam.zs:303-380, sight.zs:675-942 | on; length 5 m | "PCVR laser sight disappears between shots. not good." |
| 2 | The off hand's real beam | beam.zs:410-442 | needs the gun's pack to carry it | "get the fucking other laser sight" |
| 3 | Pulses, low ammo, elements | beam.zs:382-408, beam.zs:447-555 | Visual Flair on | "these are all cool" |
| 4 | The dot, on enemies only | sight.zs:944-1072, sight.zs:1078-1112 | on; enemies only on | "no dot by default, just a tapered beam, and the dot on enemies only" |
| 5 | Headshot tell | head.zs, sight.zs:863-886 | on | "Build it" |
| 6 | The line is the shot's own line | bdbore.zs | on | "lasersight pulled to the left" |
| 7 | Launcher arc, learned from a shot | learn.zs, sight.zs:762-814, sight.zs:1115-1210 | off, off | "the grenade launcher laser is a straight line and not an arc" |
| 8 | Spread ring, range readout, sparkle, color modes | sight.zs:1252-1277, sight.zs:1302-1440, sight.zs:100-130, sight.zs:555-610 | off, off, off, per hand | "Constant size with distance" |
| 9 | Steps aside: Wheel open, wrist checks, switching, scope | sight.zs:301-323, sight.zs:453-471, sight.zs:612-637 | Only When Ready on | "watch check causes phantom voxels along the sight"; "hide it until ready again" |

What it learned about guns lasts for the session.

## 3. Every setting

| Setting | Kind | Default | Menu row (range) | Read by | Other mods |
|---|---|---|---|---|---|
| `rsqls_on` | nosave bool | true | Main Hand | sight.zs:203 (+1) | - |
| `rsqls_m8f_was` | user int | -1 | none | sight.zs:192 (+2) | - |
| `rsqls_main` | nosave bool | true | Main Hand | sight.zs:474 | - |
| `rsqls_off` | nosave bool | true | Off Hand | sight.zs:474 | - |
| `rsqls_pointer` | nosave bool | true | Show Dot | sight.zs:622 | - |
| `rsqls_show_melee` | nosave bool | false | Show on Melee | sight.zs:523 | - |
| `rsqls_ready_only` | nosave bool | true | Only When Ready | sight.zs:531 | - |
| `rsqls_lower_deg` | user float | 55.0 | Aim Down Off (0 to 90) | sight.zs:526 | - |
| `rsqls_spot_size` | nosave float | 0.25 | Dot Size (0.25 to 4.0) | sight.zs:1010 (+1) | - |
| `rsqls_spot_a` | nosave float | 1.0 | Dot Brightness (0.0 to 1.0) | sight.zs:1032 | - |
| `rsqls_glow` | nosave int | 1 | Dot Glow | sight.zs:46 (+2) | - |
| `rsqls_glow_scale` | nosave float | 1.4 | Glow Size (1.1 to 4.0) | sight.zs:1041 | - |
| `rsqls_glow_int` | nosave float | 1.0 | Glow Intensity (0.1 to 4.0) | sight.zs:1042 | - |
| `rsqls_ir` | nosave bool | false | Infrared Only | sight.zs:626 | - |
| `rsqls_beam` | nosave bool | true | Show Beam | sight.zs:623 | - |
| `rsqls_beam_a` | nosave float | 1 | Beam Brightness (0.1 to 1.0) | sight.zs:898 (+1) | - |
| `rsqls_beam_len` | nosave float | 5 | Beam Fade Length (0.5 to 6.0) | sight.zs:920 | - |
| `rsqls_beam_flair` | nosave bool | true | Visual Flair on Beam | beam.zs:452 | - |
| `rsqls_beam_daylight` | nosave float | 0.7 | Beam in Daylight (0.0 to 1.0) | sight.zs:898 (+1) | - |
| `rsqls_lead` | nosave float | 1 | Dot Lead (0.0 to 2.0) | sight.zs:836 | - |
| `rsqls_lock` | nosave bool | true | Target Lock | sight.zs:247, menu_rows.zs:27 | - |
| `rsqls_lock_tighten` | nosave float | 0.0 | Lock Tighten (0.0 to 0.9) | sight.zs:1018 | - |
| `rsqls_lock_rate` | nosave float | 2.2 | Lock Pulse Rate (0.25 to 8.0) | sight.zs:1019 | - |
| `rsqls_range` | nosave float | 2048.0 | Trace Range (256 to 8192) | sight.zs:778 | - |
| `rsqls_surface` | user bool | true | Dot Reacts to Surface | sight.zs:1024 | - |
| `rsqls_bd_bore` | user bool | true | Follow BD Shots | sight.zs:721 | - |
| `rsqls_dot_range` | nosave float | 0.0 | Dot Range Limit (0 to 8192) | sight.zs:946 | - |
| `rsqls_target_recolor` | nosave bool | false | Color on Target | sight.zs:248, menu_rows.zs:27 | - |
| `rsqls_col_target` | nosave color | "ff e0 20" | Target Color | sight.zs:595 | - |
| `rsqls_color_mode` | nosave int | 1 | Color Mode | sight.zs:567, menu_rows.zs:24 | - |
| `rsqls_col_main` | nosave color | "d6 42 a8" | Laser Color | sight.zs:568 | - |
| `rsqls_col_off` | nosave color | "8f 8f ff" | Off Hand Color | sight.zs:568 | - |
| `rsqls_col_dot_main` | nosave color | "ff 20 10" | Main Hand Dot | sight.zs:573 | - |
| `rsqls_col_dot_off` | nosave color | "20 ff 30" | Off Hand Dot | sight.zs:573 | - |
| `rsqls_col_per_slot` | nosave bool | false | Color per Slot | sight.zs:577 | - |
| `rsqls_col_slot1` | nosave color | "ff 20 10" | Slot 1 | **nothing** | - |
| `rsqls_col_slot2` | nosave color | "ff 80 10" | Slot 2 | **nothing** | - |
| `rsqls_col_slot3` | nosave color | "ff e0 20" | Slot 3 | **nothing** | - |
| `rsqls_col_slot4` | nosave color | "20 ff 30" | Slot 4 | **nothing** | - |
| `rsqls_col_slot5` | nosave color | "20 e0 ff" | Slot 5 | **nothing** | - |
| `rsqls_col_slot6` | nosave color | "30 50 ff" | Slot 6 | **nothing** | - |
| `rsqls_col_slot7` | nosave color | "c0 30 ff" | Slot 7 | **nothing** | - |
| `rsqls_col_slot8` | nosave color | "ff 20 e0" | Slot 8 | **nothing** | - |
| `rsqls_col_slot9` | nosave color | "ff ff ff" | Slot 9 | **nothing** | - |
| `rsqls_col_slot0` | nosave color | "ff 20 10" | Slot 0 | **nothing** | - |
| `rsqls_cycle` | nosave bool | false | Cycle Colors | sight.zs:586 | - |
| `rsqls_cycle_speed` | nosave float | 60.0 | Cycle Speed (6.0 to 360.0) | sight.zs:588 | - |
| `rsqls_cycle_dot` | nosave bool | true | Dot Cycles Too | sight.zs:586 | - |
| `rsqls_head` | nosave bool | true | Headshot Reaction | head.zs:39, sight.zs:249 (+7) | - |
| `rsqls_col_head` | nosave color | "ff ff ff" | Headshot Color | sight.zs:599 | - |
| `rsqls_head_pulse` | nosave bool | true | Headshot Pulse | sight.zs:600 | - |
| `rsqls_head_pulse_hz` | nosave float | 4.0 | Headshot Pulse Rate (0.5 to 20.0) | sight.zs:602 | - |
| `rsqls_arc` | nosave bool | false | Grenade Arc | sight.zs:767 | - |
| `rsqls_arc_beam` | nosave bool | false | Arc With Beam | sight.zs:771 | - |
| `rsqls_beam_sparkle` | user bool | false | Beam Sparkle | sight.zs:936 (+1) | - |
| `rsqls_dot_enemy` | nosave bool | true | Dot Only on Enemies | sight.zs:949 | - |
| `rsqls_scope_dot` | nosave int | 1 | Laser in Scope | sight.zs:303 (+2) | - |
| `rsqls_arc_size` | nosave float | 1.0 | Arc Dot Size (0.25 to 4.0) | sight.zs:1122 | - |
| `rsqls_arc_a` | nosave float | 0.8 | Arc Brightness (0.1 to 1.0) | sight.zs:1123 | - |
| `rsqls_spread` | nosave bool | false | Spread Ring | sight.zs:1258 | - |
| `rsqls_spread_min` | nosave float | 0.75 | Ring Minimum Spread (0.0 to 5.0) | sight.zs:1257 | - |
| `rsqls_spread_a` | nosave float | 0.6 | Ring Brightness (0.1 to 1.0) | sight.zs:1275 | - |
| `rsqls_readout` | nosave int | 0 | Show Range | sight.zs:1304 | - |
| `rsqls_readout_units` | nosave int | 0 | Range Units | sight.zs:1315 | - |
| `rsqls_readout_size` | nosave float | 1.0 | Readout Size (0.5 to 3.0) | sight.zs:1345 | - |
| `rsqls_debug` | user bool | false | Debug Log | learn.zs:187 (+3), sight.zs:308 (+3) | - |

The ten `rsqls_col_slot...` settings are read: their names are put together in the script (sight.zs:582).

## 4. What others rely on

- **`RSQLS_SightService`** (sight.zs:1465-1500): `laser.beam` (does this hand show a beam) and `laser.line` (its line). Asked by Distance Grab and Wheel; the Wheel picks its card with the gun's laser ("use the gun's laser sight to select from the wheel").
- **`RSQLS_MuzzleService`** (sight.zs:1504-1521): `muzzle.at`. Visual Rewards asks every service whose name ends in `MuzzleService` for the place of its LEVEL UP word.
- **The lump `RSQLSOFF`** (beam.zs:410-442): a weapon pack lists there the guns whose off-hand beam it carries in model slot 4.

**What it asks of others:** Brutal Doom VR's `RSQ_Muzzle` (is the bore on), `RSQ_ScopeService`, Wheel (is it open), Gun Cards (is a wrist up), Score (what counts as a head), Gun Bonsai VR (elements, once a second). It also holds M8F's own laser switch down and gives it back (sight.zs:188-231).

## 5. What runs when

| When | What | Where | Mark |
|---|---|---|---|
| Every start | 7,416 voxels read and kept, found by walking a list | `LaserSight/VOXELDEF.txt`, `LaserSight/VOXELDEF.sets` | The weight. Out |
| Every tic, each hand with a gun | Gun's row found by name; one trace hand to muzzle; one trace down the barrel; dot and bloom placed | sight.zs:675-1072, bdbore.zs:99-120 | Needed once |
| Every tic, same hand | The debug and sparkle switches read by name | sight.zs:739, sight.zs:874, sight.zs:936 | Once a tic |
| Every tic, off hand | The gun's class looked for in a list of 66 names | beam.zs:440-441 | Once a gun |
| A new color or brightness | A table of 254 colors built and kept | beam.zs:228-284 | Fine: 128 and 512 kept |
| Every tic, arc on | Up to 70 traces a hand | sight.zs:782-814 | Off by default. An earlier lane's idea 5 is done |
| Every new thing in the game | Is it a missile, is it a head box | learn.zs:159-166, sight.zs:263-267 | Learning only needs the tics after your own trigger |
| Every bullet you fire | Spread counted | learn.zs:135-157 | Only with the ring on |

**What was measured** (`TestRig/proftool/README.md`): 0.29 to 0.21 ms a tic (line 69), of it a hand's trace 0.25 in the busier fight (line 192); 0.42 in an older list on another machine (line 37).

## 6. Against the engine

**Does it right**

- The beam is a layer of the gun, so the engine places it with the controller at every picture. No lag, nothing to compute.
- The main hand's rod is one model per gun with its 72 lengths as animation frames, in `LaserSight/models/rsqls/rod` (129 files, 2 MB).

**Fights the engine**

- A voxel is tied to a sprite frame, so 103 guns' shapes times 72 lengths need 7,416 sprite frames, about a ninth of all the engine can hold (`design/PLANNED_PROJECTS.md:143-149` lists this mod among the biggest).
- The model rods still use those same frame names to pick gun and length (`LaserSight/MODELDEF.rods`, 10,801 lines). The gun could be picked with a model change from script, as the looks already are (beam.zs:401-408), and the length with one set of 72 frames.
- `AddShaded` on the dot (sight.zs:80) and on the readout (sight.zs:1432), the kind that turns voxels gray (`TextureLights/zscript/rstl/frames.zs:26-32`). The dot is up whenever you aim at an enemy.

## 7. Faults found

1. **The README gives nine shipped values wrong:** Beam Brightness 0.8 (ships 1), Beam in Daylight 0.35 (ships 0.7), Grenade Arc and Arc With Beam on (ship off), Headshot Reaction off (ships on), Only When Ready off (ships on). Lines 30, 33, 38, 39, 44, 51 and 52 of `LaserSight/README.md`. A comment in the settings file has the same old value for the arc.
2. **Voxels nobody can see.** With Brutal Doom VR Reloaded loaded, its own rods win for all 66 classes. At least 52 of the 102 gun shapes, 3,744 files, then serve no gun at all.

## 8. How to rebuild it

**The shape.** *Line* (one trace a hand, shared), *beam* (which rod, how long, which look), *dot* (place, size, color), *learn* (arc and spread, asleep unless those rows are on), *stand down* (one test of when to hide).

| # | Step | Gain | Measured or expected | Look or play |
|---|---|---|---|---|
| 1 | **Off-hand rods for the weapon sets**, by `LaserSight/tools/gen_offrods.py`; then the voxels out (your calls 1 and 2) | 7,416 files, 39.5 MB, 7,453 lines | Counted | Better: the set guns' off hand gets the looks |
| 2 | **72 frame names in all** | About 7,300 sprite frames; 10,801 lines of model text | Counted; needs a headset test of the model change | None |
| 3 | **One line a hand a tic**, offered to Distance Grab, Wheel and Grapple, which trace the same line themselves | The other mods' own traces of it | Expected | None |
| 4 | **Rows found once a gun; switches read once a tic** | Small | Expected | None |
| 5 | **Learning asleep** while arc and ring are off | A list entry for every missile in the game | Counted | An arc switched on later must learn its gun with one shot, as at a new start |
| 6 | **Dot without tint** (your call 3) | No gray voxels while aiming | Follows from the lighting's finding | Same color |

**Risks**

- A model block for a gun whose pack is absent stops the game. The list and the blocks must stay in the pack that defines the gun.
- The rods need sprite frames that exist. Today the voxels provide them. Deleting the voxels before step 2 needs 7,416 stand-ins, so do 1 and 2 together.
- The rod's color table depends on its length (beam.zs:257-284). Keep that.

**Start-up weight**

| | |
|---|---|
| Script lines | 5,268 |
| Classes | 40 |
| Voxels | 7,416 (39.5 MB) |
| Models, pictures | 128 (1.79 MB), 25 (0.02 MB) |
| Shader blocks | 14 |
| Settings | 66; 60 are the free kind |

**What a rebuild must not lose:** the beam stays on between shots; it never runs past a wall; the dot sits on the body, not in the air before it; no beam for sabers, fists and tools; no laser through the Wheel; M8F's switch is given back.

## 9. Not known, and the one test

- How long the 7,416 files take at start was not measured. **The one test:** start the game with and without `VOXELDEF.txt`, and time both.
- Whether a model change on the off hand's gun can leave the gun's own model alone in slot 0 while slot 4 picks the rod. The looks already work that way.

## 10. Parked for 3.0 on REMA (online play)

Not for now. Everything here is drawn for the player at this machine only, which is right for online play as well.
