# Graveyard: code read

Read at commit `ce4990fd7327ddd8bf6c271abfaea374e68d5136` (branch `structure-lane`), 2026-12-21. Read only: nothing was built, run or changed. Files without a folder are in `Graveyard/zscript/` or `Graveyard/zscript/rsqgy/`; engine files (`src/...`) are QuestZDoom 17.3.

## The short version, for the owner

**What it costs today.** It grows with the stones on the map. A map with none costs almost nothing. In the 12-12 test, 60 stones added about 0.3 ms to each tic of the game on the test rig (your PC is about 3.4 times as fast). That figure is within the test's own noise, but it fits what the code does: **every stone works every tic**, near or far, seen or not. A map may hold 100.

**The way to make it fast:**

1. **Stop asking a test setting.** Each stone looks up `gy_living_debug` by name every tic, and it is never on. The answer is already kept in the stone. One word to change.
2. **One look for the whole graveyard.** Every stone reads the same twelve settings for itself. One place can read them for all.
3. **Let the engine do the flicker.** The candle is taken off and put on again at a new size every tic, and each time the engine has to work out again which walls and floors it reaches. The engine has its own pulsing light that skips this.
4. **Stones far away rest.** A stone nobody can see need not breathe.

**Your calls:**

| # | Question | What you gain | What changes for you | My advice |
|---|---|---|---|---|
| 1 | May the engine's own light do the candle flicker? | Twelve candles stop being rebuilt every tic | The wobble is a plain swing in place of two mixed ones. The size and color stay | Yes ("anything cheaper is good") |
| 2 | May stones past the candle distance (640) hold still until you come near? | A big graveyard costs like a small one | A stone far off does not breathe. It starts again as you walk up | Yes |

Nothing here causes the gray voxels.

## 1. What it does for the player

Where you died, a gravestone stands from the next time that map loads. It pops up, breathes, has a candle, and says who died there. With Legion of Bones loaded, some dead monsters get up again as skeletons.

## 2. Features

`Graveyard/README.md:13-38` has every row for the player.

| # | What | Where | Settings (default) | Your words |
|---|---|---|---|---|
| 1 | A death is stored: map, spot, words | gy_EventHandler.zs:116-145, gy_Storage.zs:181-201 | 100 a map; `gy_total_cap` (2000) | |
| 2 | The stones stand again on the map | gy_EventHandler.zs:28-113 | none | |
| 3 | Pop, then a slow breath | gy_Stone.zs:221-276 | `gy_anim_enabled`, `gy_popin_enabled` (on) | |
| 4 | Candle, on the nearest 12 | gy_Stone.zs:284-373 | `gy_light_enabled` (on), radius 72, distance 640 | "brighter / warmer glow" |
| 5 | Living Stones: blue to yellow and back | gy_Stone.zs:445-490 | `gy_living` (on), Uniform | |
| 6 | Use: the words over the stone | gy_Stone.zs:136-206 | needs VisualRewards | "Words over the stone" |
| 7 | A gold stone for a Score life | gy_EventHandler.zs:289-318 | needs Score | |
| 8 | Bones Bridge: the dead rise | bones.zs:403-436, bones.zs:541-610 | `gy_bones` (on), Rise Chance 15 | "i just need it to be not all the time" |
| 9 | Graves Rise and the heartbeat, for Miniboss | bones.zs:617-663, gy_Stone.zs:381-396 | Miniboss's settings | |

## 3. Every setting

| Setting | Kind | Default | Menu row (range) | Read by | Other mods |
|---|---|---|---|---|---|
| `gy_hashes` | nosave string | "" | none | gy_Storage.zs:35 (+1) | - |
| `gy_locations` | nosave string | "" | none | gy_Storage.zs:36 (+1) | - |
| `gy_obituaries` | nosave string | "" | none | gy_Storage.zs:37 (+1) | - |
| `gy_total_cap` | nosave int | 2000 | none | gy_Storage.zs:97 | - |
| `gy_anim_enabled` | user bool | true | Animate Gravestones | gy_Stone.zs:495 | - |
| `gy_popin_enabled` | user bool | true | Pop In on Spawn | gy_Stone.zs:496 | - |
| `gy_bounce_amount` | user float | 0.05 | Bounce Amount (0.0 to 0.25) | gy_Stone.zs:497 | - |
| `gy_bounce_speed` | user float | 1.5 | Bounce Speed (0.2 to 8.0) | gy_Stone.zs:498 | - |
| `gy_light_enabled` | user bool | true | Grave Light | gy_Stone.zs:499 | - |
| `gy_light_flicker` | user bool | true | Candle Flicker | gy_Stone.zs:500 | - |
| `gy_light_radius` | user int | 72 | Light Radius (16 to 256) | gy_Stone.zs:501 | - |
| `gy_light_bright` | user int | 210 | Light Brightness (32 to 255) | gy_Stone.zs:502 | - |
| `gy_light_cull` | user int | 640 | Light Cull Distance (128 to 2048) | gy_Stone.zs:503 | - |
| `gy_living` | user bool | true | Living Stones | gy_Stone.zs:504 | - |
| `gy_living_mode` | user int | 0 | Living Stones Mode | gy_Stone.zs:505 | - |
| `gy_living_debug` | user noarchive int | 0 | Reset All | gy_Stone.zs:479 (+1) | - |
| `gy_bones` | nosave bool | true | Bones Bridge | gy_EventHandler.zs:292, bones.zs:37 (+33) | - |
| `gy_bones_block` | nosave int | 0 | What Stops a Rise | bones.zs:561 | - |
| `gy_bones_chance` | nosave int | 15 | Rise Chance (0 to 100) | bones.zs:87 (+1) | - |
| `gy_bones_random` | nosave bool | true | Random Delay | bones.zs:95 | - |
| `gy_bones_debug` | nosave noarchive int | 0 | Reset All | gy_Storage.zs:146, gy_Stone.zs:387, gy_EventHandler.zs:80 (+1), 1 more files | - |
| `gy_cfgver` | user int | 0 | none | bones.zs:318 | - |

The rows marked Reset All are test switches. They are not in the menu.

## 4. What others rely on

- **`gy_RSQService`** (gy_EventHandler.zs:286-319): `stone.life` (asked by Score), `bones.graves` and `stones.pulse` (asked by Miniboss).
- The commands `gy_remove_all` and `gy_remove_map`, and the class names `gy_Stone0` to `gy_Stone3`, which are in savegames.
- The three store strings, `gy_hashes`, `gy_locations`, `gy_obituaries`. They are your whole graveyard, in the engine's settings file. **Their form must not change.**

**What it asks of others:** VisualRewards for the words (gy_Stone.zs:147-162), Glow In The Dark for Fake Lights, Legion of Bones by its class names.

## 5. What runs when

| When | What | Where | Mark |
|---|---|---|---|
| Every tic, each stone | The breath: one sine, two scales | gy_Stone.zs:221-257 | Only near stones |
| Every tic, each stone, Living Stones on (default) | **A test setting looked up by name** | gy_Stone.zs:479 | Out: the kept copy is at gy_Stone.zs:506 |
| Every tic, each stone | The tint's step; a new color name made when it changes | gy_Stone.zs:474-490 | Once for all, in Uniform |
| Every 17 to 29 tics, each stone | 12 settings looked up by name | gy_Stone.zs:493-510 | Once for all |
| Every tic, the 12 lit stones | Distance, flicker, **the light set again at a new size** | gy_Stone.zs:284-340 | The engine's pulse |
| Once a second, every map, **stones or not** | A walk through every thing on the map to find stones | gy_EventHandler.zs:32, gy_Stone.zs:353-373 | A kept list |
| Each heartbeat of a Miniboss fight | The same walk | gy_Stone.zs:381-388 | The same list |
| Every tic, corpses waiting to rise | Each looked at | bones.zs:541-610 | Fine: few |
| Every tic, Legion of Bones corpses not yet decided | Where in its frames it is | bones.zs:493-539 | Fine: leaves the list |
| Your death, and each map's start | The store trimmed; at a death, written as text | gy_Storage.zs:102-148, gy_Storage.zs:276-287 | Fine: once |
| Once a second | The clock, for the date on a stone | gy_EventHandler.zs:188-197 | Fine |

With 100 stones that is 100 setting lookups a tic for the test switch, plus about 50 for the look. Looking one up costs 1.8 µs on the rig (`design/ENGINE_COST_RULEBOOK.md`).

**What was measured:** `design/code_read_2026-12-12/proof/perf/RESULT.md:43-44`: the same map without and with 60 stones, 3.95 ms and 4.23 ms a tic in the newer build. The rig's noise is 15%.

That note also left a question open: the newer build looked 6 to 8% slower on this map. The map without any stones was slower by the same share, so **the stones are not the cause.**

## 6. Against the engine

**Does it right**

- The store is read from text once a session (gy_Storage.zs:32-54).
- The settings are not in savegames, so a loaded game undoes nothing (`Graveyard/cvarinfo.txt:1-3`).
- At most 12 candles, the nearest (gy_Stone.zs:350-373).
- Spawning a graveyard is spread out so the game does not choke (gy_EventHandler.zs:102-113).

**Done by hand, though the engine offers it**

- **Flicker.** For its own flickering and pulsing lights the engine keeps the biggest size and never works out the reach again. Its source says so: "This avoids constant relinking of flickering lights" (`src/playsim/a_dynlight.cpp:405`). The candle is a plain light with a new size nearly every tic, so it pays each time.
- **Finding the stones.** A stone could sit in its own small list, as this mod already does for its Fake Lights (fakelight.zs:50).

## 7. Faults found

Reported, not fixed.

1. **`gy_living_debug` is looked up every tic by every stone** (gy_Stone.zs:479). Known since 2026-11-27 as number 7 (`TestRig/proftool/DECISIONS_2026-11-27.md:30`), still there.
2. **The search for stones runs on every map**, also with no stone at all (gy_EventHandler.zs:32).

## 8. How to rebuild it

One keeper for the graveyard: the stones in a list, the settings read once, the breath and tint worked out once. A stone only takes its values. Best gain first:

| # | Step | Gain | Measured or expected | Look or play |
|---|---|---|---|---|
| 1 | **The kept test switch** in place of the lookup | One lookup a tic for each stone | Counted | None |
| 2 | **A list of stones; settings read once a second for all** | The rest of the lookups; the walk through the map | Counted | None |
| 3 | **The engine's pulsing light for the candle** | 12 lights not rebuilt each tic | Expected | Your call 1 |
| 4 | **Far stones rest** | Work follows what is near, not the count | Expected | Your call 2 |
| 5 | **Uniform: one tint worked out, given to all** | Small | Counted | None |

**Risks**

- Step 3: the candle's color also moves with Living Stones, so the light still has to be told a new color. Do that a few times a second, with the tint's eight steps. A color alone does not make the engine work out the reach.
- Step 3: the fade in and out changes the size. Use the plain way during those 20 tics.
- The heartbeat of a Miniboss fight must still reach every stone, resting or not.
- Stones in old saves have no place in a new list. Add them on load.

**Start-up weight**

| | |
|---|---|
| Script lines | 3,677 (872 the shared menu page) |
| Classes | 38 |
| Pictures | 7 (0.01 MB) |
| Sounds, models, shaders | none |
| Settings | 22 |

**What a rebuild must not lose:** every stored stone; a load keeps the stones already standing; the pop to 1.35 and back; the gold stone's stronger, steadier light; a corpse that lost its roll never rises; nothing at all happens without Legion of Bones.

## 9. Not known, and the one test

- What 100 stones cost now. The 60-stone figure is too close to the noise.
- **The one test**, for steps 1 to 4: the same quiet map with 100 stones, Living Stones on and off, standing still.

## 10. Parked for 3.0 on REMA (online play)

Not for now. Each player keeps a store of their own, and every stone is sent to everybody under a key that is the same on all machines.
