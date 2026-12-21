# Environment: code read

Read at commit `ce4990fd7327ddd8bf6c271abfaea374e68d5136` (branch `structure-lane`), 2026-12-21. Read only: nothing was built, run or changed. Files without a folder are in `Environment/zscript/rsenv/`; engine files (`src/...`) are QuestZDoom 17.3.

## The short version, for the owner

**What it costs today.** Under 0.3% of the game's logic time. The script is in good shape: sounds come from small pools of voices, rain and ash are engine particles worked out once, and most work is done every 8th tic.

**The one thing a player may feel is your skies loading during play.** Each of your 14 skies is 64 pictures. The engine loads a map's pictures before the map opens, but this mod swaps your sky in just after. So the engine meets each of the 64 pictures for the first time while you play: one every 6 tics, for the first 11 seconds of a map and again after each change of sky. Each is a small stop. How long one takes was not measured.

**The way to make it better:**

1. **Load the day's sky before the map shows.** Pick the day first, then show its 64 pictures once, unseen, while the screen is still coming up.
2. **Do the same for the next sky** (a storm's, the next hour's) a little at a time, well before it is needed.
3. Small things in the script (section 8).

**Your calls:**

| # | Question | What you gain | What changes for you | My advice |
|---|---|---|---|---|
| 1 | Load the sky up front? | No small stops in the first seconds and at a storm's peak | The map opens a moment later | Yes |

Your sky pictures stay as they are, every one of their 64 drawings. Nothing here touches them.

## 1. What it does for the player

The map gets a voice and a sky. Computers hum, falls rush, wooden doors creak like wood. Under open sky you stand somewhere: Phobos with its meteors, Mars in a dust storm, Earth in the rain, Hell under falling fire. Each map has its own day and hour, the storm follows your fight, and with your other mods the rooms and windows follow the sky.

## 2. Features

`Environment/README.md:19-48` has every row for the player.

| # | What | Where | Settings (default) | Your words |
|---|---|---|---|---|
| 1 | Walls, floors and liquids that sound; bubbles | handler.zs:81-427, table.zs | World on; Liquid Pops 6 | |
| 2 | Doors by what they are made of | doors.zs:14-82 | with World | |
| 3 | Rooms that hum, torches that crackle | ambience.zs | Ambience on; 6 voices | |
| 4 | Places: Phobos, Deimos, Mars, Earth, Hell | weather.zs:97-275, weather.zs:576-612 | Weather: Auto | "have fun, this is a highly experimental mod" |
| 5 | Kinds of day, hours, the day moving | day.zs:126-228, weather.zs:453-483, weather.zs:496-505, weather.zs:769-805 | Random; Day Length 24 | "they don't all have to be doom and gloom"; "that light source needs to move with our clock, right? for time?" |
| 6 | Your skies | weather.zs:671-687, day.zs:204-227, `Environment/shaders/rsenv/sky.fp` | Weather Skies on | "WHERE THE FUCK ARE MY FUCKING SKYBOXES! MINE!" |
| 7 | Rain, hail, ash, dust, embers, meteors | weather.zs:1059-1230 | Amount 1 | "hell, we can recolor the weather i don't care" |
| 8 | Lightning, meteor strikes, hellfire, whirls, the sky tearing | weather.zs:1233-1698 | Intensity | |
| 9 | Fronts that follow the fight | weather.zs:634-651, weather.zs:854-876 | on | |
| 10 | Light of the hour on open rooms, snow on the ground | weather.zs:809-842, day.zs:28-123 | on, on | |
| 11 | What the sky does, told to other mods | weather.zs:690-747, doors.zs:89-192 | none | |
| 12 | The anniversary palette | palette.zs | off | |

## 3. Every setting

| Setting | Kind | Default | Menu row (range) | Read by | Other mods |
|---|---|---|---|---|---|
| `rsenv_world` | nosave bool | true | World | ambience.zs:97, handler.zs:68 | - |
| `rsenv_pops` | nosave float | 6.0 | Liquid Pops (0 to 16) | handler.zs:390 | - |
| `rsenv_palette` | nosave bool | false | 30th Anniversary Palette | palette.zs:15 (+1) | - |
| `rsenv_palette_amt` | nosave float | 0.75 | Palette Strength (0.1 to 1.0) | palette.zs:15 | - |
| `rsenv_debug` | nosave bool | false | Debug Log | weather.zs:620 (+10), handler.zs:73 (+1) | - |
| `rsenv_ambience` | nosave bool | true | Ambience | ambience.zs:140 | - |
| `rsenv_amb_voices` | server int | 6 | Ambient Voices (0 to 16) | ambience.zs:253 | - |
| `rsenv_amb_vol` | nosave float | 1.0 | Ambience Volume (0.0 to 1.0) | ambience.zs:269 | - |
| `rsenv_weather` | nosave int | 1 | Weather | ambience.zs:98, weather.zs:613 (+2) | Global Style |
| `rsenv_weather_intensity` | nosave int | 1 | Intensity | weather.zs:614 (+1) | - |
| `rsenv_weather_fight` | nosave bool | true | Follows the Fight | weather.zs:637 (+1) | - |
| `rsenv_weather_skies` | nosave int | 1 | Weather Skies | weather.zs:677 (+3) | Global Style |
| `rsenv_weather_time` | nosave int | 1 | Time of Day | weather.zs:450 (+12) | Global Style |
| `rsenv_weather_daylen` | nosave int | 24 | Day Length (0 to 120) | weather.zs:500 (+2) | - |
| `rsenv_weather_kind` | nosave int | 0 | Kind of Day | weather.zs:456 | Global Style |
| `rsenv_weather_light` | nosave bool | true | Light the Day | weather.zs:813 | Global Style |
| `rsenv_weather_snow` | nosave bool | true | Snow Settles | weather.zs:832 | - |
| `rsenv_weather_size` | nosave float | 1.0 | Weather Size (0.3 to 2.0) | weather.zs:508 | - |
| `rsenv_weather_hue` | nosave int | -1 | Weather Color (-1 to 360) | weather.zs:994 | Global Style |
| `rsenv_weather_amount` | nosave float | 1.0 | Amount (0.0 to 3.0) | weather.zs:524 | - |
| `rsenv_mylook` | nosave string | "" | none | **nothing** | Global Style |
| `rsenv_mylook2` | nosave string | "" | none | **nothing** | - |
| `rsenv_mylook3` | nosave string | "" | none | **nothing** | - |
| `rsenv_weather_hold` | nosave float | 0.0 | Hold Storm Level (0.0 to 1.0) | weather.zs:873 | - |
| `rsenv_rain_vol` | nosave float | 1.0 | Rain Volume (0.0 to 1.0) | weather.zs:664 | - |
| `rsenv_wind_vol` | nosave float | 1.0 | Wind Volume (0.0 to 1.0) | weather.zs:664 (+3) | - |
| `rsenv_thunder_vol` | nosave float | 1.0 | Thunder Volume (0.0 to 1.0) | weather.zs:542 (+2) | - |
| `rsenv_lightning` | nosave bool | true | Lightning Flash | weather.zs:1322 (+1) | - |

The three `rsenv_mylook...` settings hold saved styles; the shared style code reads them by names put together in the script (rslook.zs).

## 4. What others rely on

**`RSEnv_Service`** (doors.zs:89-192): `version`, `outside`, `sky.light`, `sky.color`, `sun.color`, `sun.yaw`, `sun.pitch`, `sun.strength`, `spill.strength`, `sky.key`, `flash`, `day.time`, `haze`, `haze.color`, `wet`, `tear`, `snow`, `fall`, `fall.amount`, and the text `door.sound`. Asked by Texture Lights and Glow In The Dark, for windows, rooms and wet floors. `door.sound` was made for Melee's door lift, but nothing in Melee asks for it (searched by name).

**Global Style** in Texture Lights, Glow In The Dark and here writes this mod's settings.

**What it asks of others:** SlowMo (speed, every tic), Miniboss (heat, meter, Bossfight), Glow In The Dark (is it here; a flare where lightning hits), and Texture Lights' numbers picture `RSTLHDR` for the sky.

## 5. What runs when

| When | What | Where | Mark |
|---|---|---|---|
| Map start | Lines and sectors walked once for sounds, doors, open sky | handler.zs:81-173, doors.zs:35-57, ambience.zs:149-178, weather.zs:950-970 | Fine: three walks could be one |
| First tics of a map, and at each new sky | 64 pictures loaded one by one as they come up | weather.zs:671-683 | Before the map shows |
| Every tic, open sky near | Up to about 18 raindrops and what else falls, each placed with one or two looks at the map | weather.zs:516-535, weather.zs:1059-1156 | Fine |
| Every tic | Voices fading, bubbles, the front | handler.zs:373-425, ambience.zs:324-334, weather.zs:854-876 | Fine |
| Every 8th tic | The nearest sounds sorted; the day's light worked out | handler.zs:230-237, ambience.zs:263-322, weather.zs:615-687 | Fine |
| Every 8th tic by day and night | Every sector of the map looked at for its light, open or not | day.zs:79-101 | Only the open ones; keep their list |
| Every picture | Haze and lightning over the view, two settings asked | weather.zs:545-558 | Fine |
| At a strike in Unbelievable | Monsters searched in the open | weather.zs:1267-1302 | Fine: every few seconds at most |

**What was measured:** nothing for this mod by itself was found written down. The World half times itself with Debug Log on (handler.zs:213-222).

**In the engine's own words:** a map's pictures are loaded in `src/p_setup.cpp:580`, the drawings of moving pictures with them (`src/p_setup.cpp:104-112`); mods hear of the new map after that (`src/g_level.cpp:1525`). So a sky set by a mod always comes too late for it.

## 6. Against the engine

**Does it right**

- No object for a sound spot, no object for a drop. The older mods it is built from made one each.
- Falling things are worked out whole when they start, and the splash is timed from it. No tracing (weather.zs:1058).
- The light of rooms is written only when it changes, in steps of 1/32 (weather.zs:709).
- What it does to a room it can undo, and it steps aside when another mod recolors the room (day.zs:59-119).

**Fights the engine**

- The sky pictures come late (above).
- Lightning over Mars and in Hell is drawn tinted (weather.zs:1338), one of the kinds that turn voxels gray (`TextureLights/zscript/rstl/frames.zs:26-32`). It lasts 11 tics, so it is a small part of that fault.

## 7. Faults found

1. **Ambient Voices is still the `server` kind** (`rsenv_amb_voices`): a loaded save puts its old value back. The other 27 are not.
2. **Without Texture Lights, 906 error lines at every start.** The sky's picture lines ask for a picture only that mod has; the file says so itself ("prints a harmless error", `Environment/GLDEFS.rsenvsky:1`). They do no harm, but they hide real errors in the log.
3. **The README and the shipped defaults agree on every row checked.**

## 8. How to rebuild it

Keep it. The steps, best first:

| # | Step | Gain | Measured or expected | Look or play |
|---|---|---|---|---|
| 1 | **The day's sky up front** (your call 1): choose place and day at the map's start, set the sky at once, and draw its 64 pictures once at a point nobody sees while the map fades in | 64 loads in the first 11 seconds gone from play | Counted; the stop of each is not measured | None |
| 2 | **The next sky ahead**, one picture every few tics | The same for storms, hours and tears | Expected | None |
| 3 | **A list of the open sectors** for the day's light | Big maps: thousands of looks every 8 tics become a few hundred | Expected, small | None |
| 4 | **Lightning's color in its picture** | No gray voxels at a strike | Follows from the lighting's finding | Same color |
| 5 | **Ambient Voices to the kind that stays** | A choice that holds | Counted | Once back to 6 |

**Risks**

- A sky is about 34 MB of picture memory while loaded (64 pictures of 1,024 by 128). Loading two ahead of time is fine; all 14 at once is about 470 MB, so do not load them all.
- Glow In The Dark, Texture Lights and this mod all touch open rooms' light. The order they agreed on is in `Environment/HANDOFF.md`; keep it.

**Start-up weight**

| | |
|---|---|
| Script lines | 4,355 |
| Classes | 33 |
| Pictures | 1,023 (29.3 MB); 896 of them the skies |
| Sounds | 102 (4.56 MB) |
| Picture lines in GLDEFS | 906 |
| Settings | 28; 27 are the free kind |

**What a rebuild must not lose:** your sky picture is always the picture shown, every drawing of it, with nothing drawn over or in place of it; one sound for one thing; every room gets its own light back when the mod is off or the map ends; no weather under a roof; nothing at arm's length; in Unbelievable a storm's kill is yours.

## 9. Not known, and the one test

- How long one sky picture takes to load on your machine. **The one test:** load an outdoor map and watch the frame time for the first 11 seconds, with Weather Skies on and then off.

## 10. Parked for 3.0 on REMA (online play)

Not for now. Weather is made for the player at this machine and changes nothing in the game, except in Unbelievable, where strikes hurt monsters from this machine's own dice (weather.zs:1287-1302). That part must move to shared dice first.
