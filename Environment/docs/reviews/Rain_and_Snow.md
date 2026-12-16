# Review: Environmental_Universal_Rain_and_Snow_v3

Mod: `/home/claude/mods/Environmental_Universal_Rain_and_Snow_v3` (3224 lines ZScript, WTHRINFO data, 6 sprites,
8 sounds). Engine: QuestZDoom 17.3 (`version "4.14.2"`). Every API named below was checked by grep in
`/home/claude/qzdgz/wadsrc/static/zscript`. Survey citations are to `/home/claude/survey/QZD_17.3/surveys`.
Costs are from the code, not measured. Measure with `profilethinkers`, `stat think`, `stat vm`, `stat renderstats`
(25_QUEST_COST §9).

Shorthand below: `ws` = `rainsnow/weather/core/weather.zs`, `wh` = `.../weatherhandler.zs`,
`pr` = `.../precipitation.zs`, `rd` = `.../reader.zs`, `rs` = `rainsnow/rainandsnow.zs`,
`ph` = `rainsnow/patternhandler.zs`.

---

## 1. What it does (from the code)

The mod is two things: a weather library (`weather/core`: `Weather`, `Precipitation`, `WeatherHandler`, and a
WTHRINFO lexer), and the Rain and Snow front end (`rs`, `ph`). At engine start `WeatherHandler` parses
WTHRINFO into string-keyed property maps (`wh:330-352`). On each map `RainAndSnowHandler` spawns one `Weather`
actor. It sets the weather type (none, rain, snow, blood rain or ash, at three intensities) from the user
CVars `rs_weather` and `rs_intensity` (`rs:233-285`). Every tic that actor reads the console player's camera.
It then tries to spawn `PrecipitationAmount × weather_amount` precipitation **actors** at random spots within
768 units, all the way round the player, 384 units above the camera. Each spot is checked for open sky by
portal-aware traces and sector tests (`ws:286-360`, `ws:595-622`). Each drop is an actor whose script `Tick`
line-traces its own movement every tic and switches to a splash state when it hits something (`pr:46-131`).
Fog and lightning are not done in the world: they are `Screen.Dim` veils drawn in `RenderUnderlay`
(`wh:387-407`). Rain, wind and thunder are `ATTN_NONE` sounds on the `Weather` actor, faded by script
(`ws:543-588`). A pattern system (`ph`) can script weather changes per map or cluster from a `WTHRPTRN` lump.
The mod ships no such lump.

---

## 2. Ranked findings

Worst-case counts assume an open outdoor area with level floors and the default `weather_amount` 3.0
(`cvarinfo.0weather:1`). `PrecipitationRateTime 0.02` gives `ceil(0.02 × 35) = 1`, so the mod spawns every tic
(`wh:90-93`).

**How many drops are alive (arithmetic on the code):**

| Type (WTHRINFO) | Spawn attempts per tic (`amount × 3`) | Life of a drop | Drops alive | Drop traces per tic |
|---|---|---|---|---|
| MinRain | 3 | about 13 tics (8 falling at 48 + gravity, 5 splash, `rs:13-29`) | about 40 | about 24 |
| MedRain | 21 | 13 | about 270 | about 170 |
| MaxRain | 39 | 13 | **about 510** | about 310 |
| MaxBloodRain | 48 | 13 | **about 620** | about 385 |
| MinSnow | 1 (3 every 3 tics) | about 97 (384 units at 4 a tic) | about 97 | about 97 |
| MedSnow | 6 | about 49 | about 290 | about 290 |
| MaxSnow | 30 | about 25 (16 a tic) | **about 750** | **about 720** |
| MaxAsh | 15 | about 25 | about 375 | about 360 |
| "Extreme" (4.0): MaxSnow / MaxBloodRain | 40 / 64 | | **about 1000 / 830** | about 960 / 515 |

### Optimization findings

**O1. HIGH: every raindrop and snowflake is an actor with a script `Tick` that does a line trace every tic.**
`pr:46-131`, classes at `rs:1-150`.
- **Cost.** Up to 500 to 1000 actors alive (table). Each one runs an interpreter frame per tic. That frame
  reads `players[consoleplayer]` three times (`pr:87-90`), runs a `LineTracer.Trace` with actors **not**
  ignored (`pr:93`), and calls back into script (`TraceCallback`, `pr:3-21`) for every wall, plane or actor
  intercept. It then does `SetOrigin` (a sector relink, `pr:105`), applies gravity and counts down the state by
  hand.
- **What that adds up to.** At MaxSnow that is about 720 traces, 720 to 1500 script callbacks and 750 VM frames
  per tic. On top come 30 actor spawns per tic (each with a `PostBeginPlay` script override, `rs:58-63`) and
  30 actor destroys per tic. The rough total is about 100k interpreted VM instructions per tic plus the native
  trace and spawn work.
- **Why it matters on Quest.** Script is interpreted (25_QUEST_COST §1 fact 6). Tic and frame share one core,
  and `r_ticstability` charges the tic's time to every frame (§3.3). 25_QUEST_COST §8.1 lists "spawning
  hundreds of short-lived actors per second for effects" as a known blow-up, and its fix is particles or
  VisualThinkers.
- **Fix.** The rewrite in §3: pool particles whose whole flight is worked out once at spawn. That means no
  actor, no thinker, no per-tic script and no trace. Interim patch if the mod is kept as is:
  ```
  // pr:93 -- drops fall through monsters' heads instead of walking the blockmap's actor lists every tic
  bool res = move.Trace(pos, curSector, vel/dist, dist, TRACE_HitSky, Line.ML_BLOCKEVERYTHING, ignoreAllActors: true);
  ```
  ```
  // cvarinfo.0weather:1 -- "High" (3.0) is the shipped default; Low cuts every count in the table by 3
  user float weather_amount = 1.0;
  ```

**O2. HIGH: every drop spawned and destroyed fans out to every mod's world events.**
`ws:307` and `ws:358` spawn with `ALLOW_REPLACE`.
- **Which handlers.** `CheckReplacement` runs uncached for every replacement lookup (15_EVENTS §5.14, table
  row at :1331). Five RSQ handlers override it: Gore `manager.zs:304`, Score `head.zs:184`,
  `hitsensor.zs:75`, Melee `slappers.zs:58`, Monsters `RS_Roster.zs:308`. Nine RSQ handlers override
  `WorldThingSpawned`: GITD `things.zs:199`, Gore `upkeep.zs:276`, Score `head.zs:272`, `crit.zs:450`,
  `melee.zs:951`, `rows_panels.zs:90`, DistanceGrab `hold.zs:1085`, VisualRewards `ldword.zs:132`,
  `rsqthp/handler.zs:464`. About four override `WorldThingDestroyed`: VisualRewards `damnums/events.zs:199`,
  Monsters `RS_BDTier.zs:1142`, `bus.zs:198`, and one weapon set's `dual.zs`.
- **Cost.** About 18 VM calls per drop. At MaxRain (39 spawns per tic) that is about 700 handler calls per
  tic; at MaxBloodRain Extreme it is about 1150. That is before BD22 and XMVE add their own handlers.
- **Fix.** Particles raise no events (rewrite). Interim patch: `Spawn(precip, spawnPos, NO_REPLACE)` at
  `ws:307` and `ws:358` removes the five `CheckReplacement` calls per drop.

**O3. HIGH (render, per eye): one draw call per drop, spawned all the way round the player.**
`ws:617` takes a uniform 0-360° angle and `ws:618` a distance uniform in 16..768.
- **Cost.** Every sprite is its own draw call in the sorted translucent list, once per eye
  (25_QUEST_COST §1 fact 9, §4.3; 17_PARTICLES_FX §1 fact 1). With 360° spawning only about a quarter to a
  third of the drops are inside the view at any moment. The rest are paid for in the tic and never seen. At
  MaxRain that is still about 125 to 170 sprites per eye; at MaxSnow about 190 to 260; at Extreme up to about
  350. Each is sorted and blended in both eyes.
- **Light gathering.** The drops are not `+BRIGHT` (only ash is). With `gl_lights` on, each one gets a
  per-sprite light gather per eye (25_QUEST_COST §4.5).
- **Fix (rewrite).** Put about 75% of each tic's drops in a ±60° cone ahead of the head (`camera.Angle`
  follows the HMD yaw one tic late, 27_VR_LAYER §1 fact 7). Spawn each drop just above the top of the view at
  its distance, not at a fixed +384. Past 288 units, one particle carries a three-streak texture (distance
  LOD). Make drops `SPF_FULLBRIGHT` with the sector light baked into the colour.
- **Result.** About 90 to 120 live rain particles for MaxRain, about 190 for heavy snow. That is fewer draws
  per eye than now, with more of them in front of the player.

**O4. MEDIUM: spawning does a 768-unit trace per attempt before it tests for sky, even indoors.**
`ws:318-330`.
- **What runs per attempt.** A `PortalTracer.Trace` up to 768 units long (blockmap cells along the ray and
  the lines in them, 25_QUEST_COST §4.1). Then 2 to 4 `PointInSector` calls, `HighestCeilingAt` plus
  `NextHighestCeilingAt`, a 3D-floor loop and `IsPointInLevel` (`ws:247-284`).
- **Why it is wasted.** The trace only matters on maps with visual line portals, which almost no Doom map has.
  It also runs at the full 30 to 64 attempts per tic when the player is deep indoors with no sky within 768
  units, so the whole cost is paid for zero drops.
- **Fix (rewrite).** A per-sector sky table and a list of sky-sector bounding boxes, built once per map. Test
  the boxes every 8 tics and spawn nothing when none is in reach. Interim patch:
  ```
  // in class Weather: skip the portal trace on maps that have no visual line portals (most of them)
  private transient int visPortals;   // 0 not looked, 1 none, 2 some
  private bool MapHasVisualPortals()
  {
      if (visPortals == 0)
      {
          visPortals = 1;
          for (int i = 0; i < level.Lines.Size(); i++)
              if (level.Lines[i].isVisualPortal()) { visPortals = 2; break; }
      }
      return visPortals == 2;
  }
  // ws:323-330 becomes: Vector2 visOfs; if (MapHasVisualPortals()) { ...the existing pt.Trace block... }
  ```

**O5. MEDIUM: weather properties are strings, parsed and looked up every tic.**
- **Where.** `PrecipitationType` stores every field as `Map<Name,string>` (`wh:3-4`). The getters build a new
  string and Name each call (`k.."Time"`, `k.."Color"`, `k.."Sound"`, `k.."Volume"`, `k.."Type"`,
  `wh:90-119`; `type.."OnlyIndoors"`, `ws:162-163`) and convert the result with `ToInt` or `ToDouble`
  (`wh:43-56`).
- **Cost.** `Weather.Tick` (`ws:418-623`) makes about 40 such reads per tic, with about 25 string-to-Name
  concatenations. `RenderUnderlay` adds about 10 per frame (`wh:396-406`, via `GetFog` and `GetLightning`,
  `ws:104-148`).
- **What is fine.** The WTHRINFO lexer (`rd`) runs once, in `OnEngineInitialize` (`wh:330`, `ph:227`). It is
  a char-by-char VM lexer over about 5 KB, a one-off at start-up.
- **Fix.** Copy the values into typed fields once, when the weather changes (`Reset`, `ws:364`). The rewrite's
  `RSEnv_Precip` does exactly that.

**O6. MEDIUM (GPU, and a look conflict): fog is a head-locked full-eye veil.**
`wh:396-400`, with `FogAlpha` in WTHRINFO MaxRain, MaxSnow, all blood rain and MaxAsh.
- **Cost.** In VR every `Dim` goes to the full-eye pass (19_HUD_UI §4.3). So while it is foggy, every frame
  gets one blended quad over the whole eye in each eye.
- **What it looks like.** It is not depth fog. It is a flat tint at the screen, and it lifts blacks: a
  `D3D3D3` veil at 0.075 raises pure black to about 16/255. That works against DarkDoomZ (see §4).
- **Fix.** Set `weather_no_fog` to true by default in the pack (`cvarinfo.0weather:5`). In the rewrite, fog is
  off. If fog is wanted, `Sector.SetFade` (mapdata.zs:539) on the cached sky sectors gives real distance fog.
  Do it once per weather change, never per tic. DDZ writes density only (`ddz.zs:126`), not colour.

**O7. LOW-MEDIUM: audio size and first-play hitches** (table in §2.1).
- **Wind.** `WIND.ogg` is 65 s, 44.1 kHz, mono. When decoded that is about 5.7 MB of 16-bit PCM. Sounds named
  only in data or script are not precached; they are decoded on the game thread at first play
  (25_QUEST_COST §4.7; 18_SOUND_MUSIC §13). The first blizzard therefore hitches.
- **Fix.** Resample to 22.05 kHz and cut to a 15-20 s loop. Then add
  `GameInfo { PrecacheSounds = "weather/rain", "weather/wind", "weather/thunder" }` (the GAMEINFO list is
  precached, 18_SOUND_MUSIC §13).

**O8. LOW: CVar lookups every tic and every frame.**
`CVar.GetCVar(name, players[consolePlayer])` is a by-name lookup. The mod does seven per tic (`rs:264`,
`rs:277-278`, `ws:586-588`, `ws:596`) and two per frame (`wh:396`, `wh:402`). Fix: read once a second, or use
the cvar's name directly (resolved at compile time).

**O9. LOW: dead code that still compiles.**
- `ph` is 577 lines. It only runs on a `WTHRPTRN` lump, and this mod ships none: the parse finds no lump at
  engine start, and `TickPattern` returns at once every tic (`rs:275` → `ph:211-215`).
- The roughly 470 lines of `Weather` static setters and getters (`ws:627-1092`) exist for mappers' ACS
  `ScriptCall` and are not used here.
- It costs load time only.

### Bug findings

**B1. MEDIUM (multiplayer): desyncs any netgame.**
- **The problem.** Play code spawns actors around `players[consoleplayer].camera` (`ws:420`, `ws:607-620`),
  with the play RNG `FRandom[Weather]` and counts taken from user cvars of the console player (`ws:596`).
  `RainAndSnowHandler.WorldTick` sets the weather from the console player's user cvars (`rs:264-280`). Drops
  read `players[consoleplayer]` in their play `Tick` (`pr:87-90`).
- **Result.** Each machine spawns different actors and consumes the play RNG differently. 22_NETPLAY_SYNC
  §3.6 and §4 point 8: any play-readable local value that changes the world desyncs.
- **Fix.** The rewrite makes everything presentation: pool particles (never read back, not saved, 17 §3.5),
  client RNG `cfrandom[...]` (22 §3.5), and one sound-source actor spawned the same way on every machine.

**B2. LOW: `MaxThunderVolume` is ignored.**
`ws:575` passes `current.GetTime('MaxThunder')` (that is `MaxThunderTime × 35` = 1050) as the maximum volume.
`CalculateVolume` clamps it back to 1.0, so the property does nothing. Fix:
`current.GetVolume('MaxThunder')`.

**B3. LOW: thunder and lightning are unrelated.**
They run on independent random 15-30 s timers (`ws:487-502`), so claps do not follow flashes. Fix: start a
thunder countdown of 10-90 tics at each flash (rewrite, `Storm()`).

**B4. LOW: drops start relative to the player, not to the ground under them.**
- **Where.** Drops spawn at `camera.z + 384` capped at the ceiling (`ws:607`, `ws:354`). They live at most 15
  tics, which is about 825 units of fall (`rs:16`).
- **Result.** Over a deep pit or canyon the rain disappears in mid-air. Where outdoor ground is more than 384
  units above the player, the spawn point is under that floor: `ValidSpawn` has no floor test (`ws:256-284`).
- **Fix (rewrite).** Spawn height and life come from that spot's own ceiling and floor.

**B5. LOW (VR comfort): drops pass very close to the eyes.**
`MIN_DIST` is 16 units (`ws:35`, `ws:609`). At `vr_vunits_per_meter` 34 (27_VR_LAYER §1) that is 0.47 m. A
16-unit streak is 47 cm tall and moves about 1.4 m per tic, so it crosses the stereo near field. Fix: 48 units
(1.4 m). RSQ Gore keeps a 16-unit near cut for its own particles (`emit.zs:28`), but those are not long fast
streaks.

**B6. LOW (VR look): rain strobes into dashes at 72 Hz.**
Rain falls 48 units a tic plus 1 a tic of gravity (`rs:8`; `pr:122-125`), reaching about 55. That is 23 to 27
units per frame at 72 Hz, while the streak is 16 units tall (`RAINA0` is 4×16, `XScale 0.25`). The gaps show
as dashes. Fix: a streak about as long as one frame's travel. The rewrite uses 40 units a tic (about 19 per
frame) and a 24-unit streak.

**B7. LOW: the fog veil can cover only part of the eye.**
The veil uses `Screen.GetViewWindow()` (`wh:394`). In VR a `Dim` covers the same fraction of the eye as the
rectangle is of the canvas (19_HUD_UI §4.3). With a status bar that shrinks the view window, the fog covers
only part of the eye. Use `0, 0, Screen.GetWidth(), Screen.GetHeight()`.

**B8. LOW: name collisions in a 20+ pk3 load.**
- Class names are unprefixed: `Rain`, `Snow`, `Weather`, `Precipitation`, `MoveTracer`, `PortalTracer`,
  `WeatherHandler`, `WeatherPattern`. A duplicate class anywhere is a fatal compile error.
- A second copy of this Weather library anywhere in the load order stops start-up with "cvar already exists"
  (29_LUMPS §2.1, CVARINFO row).
- There is no clash in `/home/claude/mods/*` or `/home/claude/repo`. BD22 and XMVE are not in the workspace,
  so I could not check them.

**B9. LOW (UX): the first key press only switches patterns off.**
The first press of a weather or intensity key turns patterns off and does nothing else (`rs:292-297`,
`rs:319-324`). Patterns never exist here, so the first press always looks dead.

### 2.1 Audio

| File | Format | Rate | Ch | Duration | Size | md5 (first 8) | Notes |
|---|---|---|---|---|---|---|---|
| sounds/RAIN.ogg | Vorbis | 22050 | 1 | 3.11 s | 26 KB | 1c50ec60 | loop; 3 s is short, repetition audible |
| sounds/WIND.ogg | Vorbis | 44100 | 1 | 64.94 s | 851 KB | 7f280d85 | **about 5.7 MB PCM when decoded**; shrink (O7) |
| sounds/THND1.lmp | Doom DMX, 8-bit | 22050 | 1 | 11.90 s | 256 KB | 0f562f06 | |
| sounds/THND2.lmp | DMX 8-bit | 22050 | 1 | 10.16 s | 219 KB | 28dbbf96 | |
| sounds/THND3.lmp | DMX 8-bit | 22050 | 1 | 19.08 s | 411 KB | d9e13aa9 | longest |
| sounds/THND4.lmp | DMX 8-bit | 22050 | 1 | 14.55 s | 313 KB | 6b5d4e86 | |
| sounds/THND5.lmp | DMX 8-bit | 22050 | 1 | 14.92 s | 321 KB | 6d26d996 | |
| sounds/THND6.lmp | DMX 8-bit | 22050 | 1 | 8.37 s | 180 KB | 8c5298a9 | |

- **Format.** There is no WAV and no MP3, and every file is mono. All are played at `ATTN_NONE`
  (non-positional), so mono is correct. The thunder set is 1.74 MB uncompressed. It is cheap to decode, but
  OGG at the same rate would make it about 10× smaller.
- **Duplicates.** No file duplicates any other file in `/home/claude/mods/*` (md5 checked).
- **Functional overlap.** `Environmental_UA_UniversalAmbience` already loops wind under sky ceilings
  (`idleambiance_events.zs:166-169`: `windgust_strong`, `wind_med2`, `windmill_wind_loop1`). MaxSnow,
  MinBloodRain, MaxBloodRain and MaxAsh stack a second wind bed on top of it.

### 2.2 Why there are `*.txt` and `*.0weather` copies (none are dead)

- **How the lumps are named.** In a pk3 the short lump name is the file name without its last extension
  (29_LUMPS §1 point 2). So `cvarinfo.txt` and `cvarinfo.0weather` are both lump `CVARINFO`. The same goes for
  `MENUDEF`, `LANGUAGE` and `MAPINFO`.
- **They all load.** Every copy of CVARINFO, LANGUAGE, MAPINFO and MENUDEF is read (29_LUMPS §2.1, "all").
- **They hold different things.**
  - `.0weather` is the Weather library's own set: the `weather_*` cvars, `WeatherHandler`, `DoomEdNum 28473`
    and the "WeatherOptions" menu.
  - `.txt` is Rain and Snow's set: the `rs_*` cvars, `RainAndSnowHandler`, `WeatherPatternHandler`, its
    strings, and an `AddOptionMenu "WeatherOptions"`.
- **The `0` is deliberate.** Archive entries are sorted by lower-case name (29_LUMPS §1 point 5), and `0` sorts
  before `t`. So the library's `OptionMenu "WeatherOptions"` (`menudef.0weather:20`) is defined before
  `menudef.txt:17` adds rows to it.
- **The only dead weight** is the pattern system (O9).

### 2.3 VR specifics

- **Billboards and head roll.**
  - Rain is `+FORCEYBILLBOARD` (`rs:10`). It never tilts with view pitch and turns toward the centre of the
    head (16_RENDERING_WORLD §4.3; `gl_billboard_faces_camera` is true by default). Nothing in the billboard
    code reads roll, so streaks stay vertical in the world when the player tilts their head. That is correct
    for rain.
  - The splash switches to `+FORCEXYBILLBOARD` (`rs:23-25`) and snow is XY (`rs:48`). Round flakes and
    splashes that tilt toward the eye are right.
  - Keep rain upright. As particles that means `SPF_NO_XY_BILLBOARD` (constants.zs:724). Particles also never
    roll with the head.
- **Wall- or flat-aligned streaks? No.**
  - A wall sprite has one fixed facing, so it goes edge-on when the player walks around it.
  - A flat sprite is a floor decal, not a falling streak.
  - Neither exists for particles or VisualThinkers (17_PARTICLES_FX §4.5); both would need actors again.
  - A Y-billboarded, camera-facing particle is the right primitive. Looking straight up you see the streak
    end-on, as real rain looks.
- **Inside the head?** No. Drops start at least 16 units out and fall past, ignoring the camera actor
  (`pr:86-90`). But 16 units is too close for stereo comfort (B5).
- **Splash.** The splash is 12 px × 0.2 = 2.4 units, about 7 cm. Splashes are spawned for every drop,
  including those behind the player. The rewrite only splashes within 320 units in the front cone.

---

## 3. Rewrite beats patching: architecture

**One `StaticEventHandler` (`RSEnv_Weather`) and one silent actor for the sound loops.** Static handlers are
not saved (23_SAVEGAMES §4), so every cache is rebuilt in `WorldLoaded`, which they get on every load
(15_EVENTS §5.1 table).

**Data.**
- `RSEnv_Precip` holds the old WTHRINFO rows as typed fields, built once per weather change. No string is
  touched per tic.
- `secKind[]` holds one entry per sector: 0 = roof, 1 = open sky (fast path), 2 = open sky that needs the slow
  floor test (3D floors, `heightsec`, ceiling portal). It is built in `WorldLoaded`. A rolling slice of 64
  sectors every 8 tics catches ACS sky changes.
- `skyBox[]` holds one bounding box per sky sector. Every 8 tics a circle test against it says whether any sky
  is within the spawn radius. If none is, spawning stops.

**Hot path, per tic.**
- `n = perTic × amount` spawn attempts. Each one:
  - picks an angle, 75% of the time inside ±60° of the head yaw;
  - picks a distance in 48..768, so density falls off as 1/r and is densest near the player;
  - makes one `PointInSector` call and one array read;
  - computes its own floor and ceiling heights;
  - starts just above the top of the view at that distance (`eye + 32 + 1.1 × d`, at most the ceiling), so the
    fall is short;
  - gets a lifetime of fall ÷ speed;
  - becomes one `Level.SpawnParticle`.
- Splash spots within 320 units in front go into a small queue (at most 48). Each fires in the tic its drop
  lands.

**Engine side.**
- **Per tic:** particles move natively with one subsector lookup each (17 §3.1). There is no script per drop,
  no trace, no actor, no event and no save data.
- **Shared pool.** The pool is shared, so rain never uses `SPF_REPLACE`: at a full pool, rain drops are
  dropped, never Gore's or BD's. A cap of about 150 live rain particles is about 4% of the default 4000
  (RSQ Gore takes 25% on Quest, `Gore/zscript/rsqgo/emit.zs:1030-1044`).

**Estimated gain** (from the code).

| | Now (MaxSnow, `weather_amount` 3) | Rewrite (heavy snow) |
|---|---|---|
| Actors | 750 | 1 |
| Traces per tic | about 750 | none |
| World-event handler calls per tic | about 540 | none |
| Interpreted instructions per tic | on the order of 100k | about 1-2k |
| Draws per eye | about 190-260 | about 140, most of them in front |

For rain the rewrite gives about 90-120 live particles and about 70-90 draws per eye, with far drops carrying
three streaks each.

**Art (lab/fx_lab/STYLE.md).** Hard 1-pixel streaks at Doom scale, a 3- to 5-step water ramp, no soft alpha,
translucent (not additive, rule 8), white base tinted by `color1`. Textured particles are drawn square with
0..1 UVs (17 §3.2-3.3), so the textures must be square:

| Texture | Size and content |
|---|---|
| `RSENRN1` | 24×24, one 1-px streak 18 px long |
| `RSENRN3` | 24×24, three streaks at different heights |
| `RSENSPL` | 8×8, a 4-px ring and crown |
| `RSENSNW` | 4×4, flake |

Put them in `graphics/`.

**Menu and cvars.** `nosave` like the series' settings: `rsenv_weather`, `rsenv_intensity`,
`rsenv_amount = 1.0`, `rsenv_flash = true`. A row under "Radiant Silvergun Options" means adding the series'
`RSQ_RSOptions` block from `tools/rsmenu` with an `RSEnv` prefix, as every RSQ pk3 does
(`GlowInTheDark/MENUDEF.txt:6-25`).

### 3.1 Code (ZScript, `version "4.14"`)

APIs used, each checked by grep:

| API | Where |
|---|---|
| `FSpawnParticleParams`, `Level.SpawnParticle` | doombase.zs:382-403, :560 |
| `SPF_*` | constants.zs:716-731 |
| `Level.PointInSector`, `Level.Sectors`, `Level.Lines`, `isFrozen`, `maptime` | doombase.zs:514, :418-419, :510, :426 |
| `Sector.Index`, `GetTexture`, `floorplane`, `ceilingplane`, `NextLowestFloorAt`, `Get3DFloorCount`, `GetHeightSec`, `PortalBlocksMovement`, `lightlevel`, `MoreFlags`, `lines` | mapdata.zs:488, :549, :404-405, :491, :494, :507, :563, :360, :444, :402 |
| `SecPlane.ZatPoint` | mapdata.zs:271 |
| `Line.isVisualPortal`, `v1`, `v2`, `Vertex.p` | mapdata.zs:231, :211, :75 |
| `Actor.AngleToVector` | actor.zs:483 |
| `PlayerInfo.viewz` | player.zs:3053 |
| `skyflatnum` | doombase.zs:13 |
| `TexMan.CheckForTexture` | base.zs |
| `Screen.Dim` | base.zs:558 |
| `cfrandom` / `crandom` (client RNG) | base.zs:799-803; 22_NETPLAY_SYNC §3.5 |
| `TICRATE` | base.zs:761 |
| `automapactive` | doombase.zs:11 |
| `CHANF_LOOPING` / `CHANF_TRANSIENT` / `CHANF_OVERLAP` | base.zs |
| multi-return used as a single value | as in strife/weapongrenade.zs:356 |

The code was not compiled here.

```
// CVARINFO
nosave int   rsenv_weather   = 0;     // 0 off, 1 rain, 2 snow, 3 blood rain, 4 ash
nosave int   rsenv_intensity = 1;     // 0 light, 1 medium, 2 heavy
nosave float rsenv_amount    = 1.0;   // 0..2
nosave bool  rsenv_flash     = true;

// MAPINFO
GameInfo
{
    AddEventHandlers = "RSEnv_Weather"
    PrecacheSounds = "weather/rain", "weather/wind", "weather/thunder"
}
```

```
version "4.14"

// One row of the old WTHRINFO, typed, built once per weather change. No string is read per tic.
class RSEnv_Precip
{
    TextureID texNear, texFar, texSplash;
    double perTic, speed, drift, driftAng, size, farScale, alpha, radius;
    Color  col, flash;
    int    style, flags;
    bool   splash, indoorsOnly, stormy, hasLoop;
    Sound  loop;

    static RSEnv_Precip Make(int kind, int inten)
    {
        if (kind <= 0 || kind > 4) return null;
        inten = clamp(inten, 0, 2);
        let d = new("RSEnv_Precip");
        d.radius = 768;
        d.alpha = 0.6;
        d.style = STYLE_Translucent;          // STYLE.md rule 8: water is not light
        d.flash = Color(255, 255, 255);
        if (kind == 1 || kind == 3)           // rain, blood rain
        {
            static const double wetRate[] = { 2, 7, 14 };
            d.texNear   = TexMan.CheckForTexture("RSENRN1", TexMan.Type_Any);
            d.texFar    = TexMan.CheckForTexture("RSENRN3", TexMan.Type_Any);
            d.texSplash = TexMan.CheckForTexture("RSENSPL", TexMan.Type_Any);
            d.speed = 40;                     // about 19 units a frame at 72 Hz: the streak art is that long (B6)
            d.size = 37;                      // a 24-unit square on a 1.2 pixel ratio (17_PARTICLES_FX 3.2)
            d.farScale = 2;
            d.flags = SPF_FULLBRIGHT | SPF_NO_XY_BILLBOARD;   // upright in the world; light is baked into col
            d.splash = true;
            d.perTic = wetRate[inten];
            d.stormy = inten == 2;
            if (kind == 1) d.col = Color(170, 190, 210);
            else { d.col = Color(150, 20, 20); d.flash = Color(255, 40, 40); }
            if (inten > 0) { d.loop = "weather/rain"; d.hasLoop = true; }
        }
        else                                  // snow, ash
        {
            static const double dSpeed[] = { 4, 8, 12 };
            static const double dDrift[] = { 0.5, 2.5, 6 };
            static const double dRate[]  = { 0.5, 2, 6 };
            d.texNear = TexMan.CheckForTexture("RSENSNW", TexMan.Type_Any);
            d.texFar = d.texNear;
            d.farScale = 1;
            d.speed = dSpeed[inten];
            d.drift = dDrift[inten];
            d.driftAng = inten == 2 ? 25 : -1;          // a blizzard has one wind; lighter snow wanders
            d.perTic = dRate[inten];
            d.size = 10;
            d.flags = SPF_FULLBRIGHT;
            d.col = kind == 2 ? Color(235, 240, 250) : Color(90, 80, 75);
            d.indoorsOnly = (kind == 4 && inten == 0);   // the old MinAsh
            if (inten == 2) { d.loop = "weather/wind"; d.hasLoop = true; }
        }
        return d;
    }
}

// The sound loops' source: no script tick, a -1 frame, not saved.
class RSEnv_SoundSource : Actor
{
    Default
    {
        Radius 0; Height 0;
        +NOBLOCKMAP +NOSECTOR +NOINTERACTION +NOSAVEGAME +DONTBLAST +NOTONAUTOMAP
    }
    States { Spawn: TNT1 A -1; Stop; }
}

class RSEnv_Weather : StaticEventHandler
{
    const FRONT_SHARE = 0.75;   // share of drops put in the cone ahead of the head
    const CONE        = 60.0;   // half-angle of that cone, degrees
    const MIN_DIST    = 48.0;   // 1.4 m at 34 units a metre: no streaks at arm's length (B5)
    const LOD_DIST    = 288.0;  // past this one particle carries three streaks
    const SPLASH_DIST = 320.0;
    const MAX_SPLASH  = 48;
    const VIEW_SLOPE  = 1.1;    // about 48 degrees up: the top of the headset's view
    const MAX_RISE    = 384.0;  // never start higher than the old mod did

    RSEnv_Precip def;
    int curKind, curInten;
    Array<int> secKind;          // 0 roof, 1 open sky, 2 open sky needing the slow floor test
    Array<double> skyBox;        // x0 y0 x1 y1 per sky sector
    int refresh;
    bool skyNear, camOut;
    Array<double> spX, spY, spZ;
    Array<int> spT;
    RSEnv_SoundSource snd;
    int flashIn, flashT, thunderIn;

    override void WorldLoaded(WorldEvent e)
    {
        BuildCaches();
        spX.Clear(); spY.Clear(); spZ.Clear(); spT.Clear();
        curKind = -1;                                   // read the cvars on the first tic
        flashT = thunderIn = 0;
        snd = RSEnv_SoundSource(Actor.Spawn("RSEnv_SoundSource", (0, 0, 0)));
    }

    override void WorldTick()
    {
        if (level.isFrozen()) return;
        Actor cam = players[consoleplayer].camera;     // presentation only: nothing below is read back
        if (!cam) return;
        if (secKind.Size() != level.Sectors.Size()) BuildCaches();
        if ((level.maptime & 7) == 0) Every8(cam);
        if (flashT > 0) flashT--;
        if (!def) return;
        if (skyNear || def.indoorsOnly) SpawnDrops(cam);
        if (spT.Size() > 0) RunSplashes();
        if (def.stormy) Storm();
    }

    override void RenderUnderlay(RenderEvent e)
    {
        if (flashT <= 0 || automapactive || !def) return;
        double a = flashT >= 4 ? 0.10 : 0.03 * flashT;    // 1 tic up, 3 down (STYLE.md rule 6)
        Screen.Dim(def.flash, a, 0, 0, Screen.GetWidth(), Screen.GetHeight());
    }

    // ---- caches ----

    private int KindOf(Sector s)
    {
        if (s.GetTexture(Sector.ceiling) != skyflatnum) return 0;
        if (s.MoreFlags & Sector.SECMF_UNDERWATER) return 0;
        if (s.Get3DFloorCount() > 0 || s.GetHeightSec() != null || !s.PortalBlocksMovement(Sector.ceiling)) return 2;
        return 1;
    }

    private void BuildCaches()                          // once per map: one pass over sectors and their lines
    {
        int n = level.Sectors.Size();
        secKind.Resize(n);
        skyBox.Clear();
        for (int i = 0; i < n; i++)
        {
            Sector s = level.Sectors[i];
            int k = KindOf(s);
            secKind[i] = k;
            if (k == 0) continue;
            double x0 = 1e9, y0 = 1e9, x1 = -1e9, y1 = -1e9;
            for (int j = 0; j < s.lines.Size(); j++)
            {
                Vector2 a = s.lines[j].v1.p, b = s.lines[j].v2.p;
                x0 = min(x0, min(a.x, b.x)); x1 = max(x1, max(a.x, b.x));
                y0 = min(y0, min(a.y, b.y)); y1 = max(y1, max(a.y, b.y));
            }
            skyBox.Push(x0); skyBox.Push(y0); skyBox.Push(x1); skyBox.Push(y1);
        }
    }

    private bool SkyNear(Vector2 c, double r)
    {
        for (int i = 0; i < skyBox.Size(); i += 4)
            if (c.x + r > skyBox[i] && c.x - r < skyBox[i + 2] && c.y + r > skyBox[i + 1] && c.y - r < skyBox[i + 3])
                return true;
        return false;
    }

    private bool Open(Vector2 xy)
    {
        return secKind[level.PointInSector(xy).Index()] != 0;
    }

    private Color Lit(Color c, Sector s)                // the sector light baked in: fullbright skips per-eye light gathering
    {
        double f = clamp(s.lightlevel / 255.0, 0.2, 1.0); // follows DarkDoomZ's darkening, never quite black
        return Color(int(c.r * f), int(c.g * f), int(c.b * f));
    }

    private void Every8(Actor cam)
    {
        if (rsenv_weather != curKind || rsenv_intensity != curInten)
        {
            curKind = rsenv_weather;
            curInten = rsenv_intensity;
            def = RSEnv_Precip.Make(curKind, curInten);
            flashIn = 35;
            if (snd)
            {
                if (def && def.hasLoop) snd.A_StartSound(def.loop, CHAN_5, CHANF_LOOPING | CHANF_TRANSIENT, 0.6, ATTN_NONE);
                else snd.A_StopSound(CHAN_5);
            }
        }
        int n = secKind.Size();
        for (int j = 0; j < 64 && n > 0; j++)           // a sky that ACS changes is picked up within n/64 x 8 tics
        {
            refresh = (refresh + 1) % n;
            secKind[refresh] = KindOf(level.Sectors[refresh]);
        }
        camOut = n > 0 && secKind[cam.CurSector.Index()] != 0;
        if (def) skyNear = SkyNear(cam.pos.xy, def.radius);
        if (snd && def && def.hasLoop) snd.A_SoundVolume(CHAN_5, camOut ? 0.6 : 0.25);   // muffled under a roof
    }

    // ---- the hot path ----

    private void SpawnDrops(Actor cam)
    {
        int n = int(def.perTic * clamp(rsenv_amount, 0.0, 2.0) + cfrandom[RSEnv](0.0, 0.999));
        if (n <= 0) return;
        double yaw = cam.Angle;                         // follows the HMD yaw (27_VR_LAYER 1.7)
        double eyeZ = cam.player ? cam.player.viewz : cam.pos.z + cam.height * 0.5;

        FSpawnParticleParams p;
        p.style = def.style;
        p.flags = def.flags;
        p.accel = (0, 0, 0);
        p.sizestep = 0;
        p.startalpha = def.alpha;
        p.fadestep = 0;                                 // constant alpha, pops out on landing (STYLE.md rule 5)
        p.startroll = 0; p.rollvel = 0; p.rollacc = 0;

        for (int i = 0; i < n; i++)
        {
            bool front = cfrandom[RSEnv](0.0, 1.0) < FRONT_SHARE;
            double a = front ? yaw + cfrandom[RSEnv](-CONE, CONE) : cfrandom[RSEnv](0.0, 360.0);
            double d = cfrandom[RSEnv](MIN_DIST, def.radius);
            Vector2 xy = cam.pos.xy + Actor.AngleToVector(a, d);
            Sector s = level.PointInSector(xy);
            int k = secKind[s.Index()];
            if (def.indoorsOnly ? (k != 0) : (k == 0)) continue;

            double ceilZ = s.ceilingplane.ZatPoint(xy);
            double floorZ = (k == 2) ? s.NextLowestFloorAt(xy.x, xy.y, ceilZ - 1) : s.floorplane.ZatPoint(xy);
            double top = min(ceilZ - 2, eyeZ + min(MAX_RISE, 32 + d * VIEW_SLOPE));
            double fall = top - floorZ;
            if (fall < 16) continue;
            int life = int(fall / def.speed) + 1;

            Vector3 v = (0, 0, -def.speed);
            if (def.drift > 0)
            {
                double da = def.driftAng >= 0 ? def.driftAng : cfrandom[RSEnv](0.0, 360.0);
                Vector2 dv = Actor.AngleToVector(da, def.drift);
                if (!Open(xy + dv * life))              // would drift under a roof: shorten once, then give up
                {
                    life /= 2;
                    if (life < 4 || !Open(xy + dv * life)) continue;
                }
                v.xy = dv;
            }

            bool far = d > LOD_DIST;
            p.texture = far ? def.texFar : def.texNear;
            p.size = far ? def.size * def.farScale : def.size;
            p.color1 = Lit(def.col, s);
            p.lifetime = life;
            p.pos = (xy, top);
            p.vel = v;
            level.SpawnParticle(p);                     // no SPF_REPLACE: at a full pool rain yields to everything

            if (def.splash && front && d < SPLASH_DIST && spT.Size() < MAX_SPLASH)
            {
                spX.Push(xy.x); spY.Push(xy.y); spZ.Push(floorZ); spT.Push(level.maptime + life);
            }
        }
    }

    private void RunSplashes()
    {
        int now = level.maptime;
        FSpawnParticleParams p;
        p.texture = def.texSplash;
        p.style = def.style;
        p.flags = SPF_FULLBRIGHT;
        p.lifetime = 4;
        p.size = def.size * 0.4;
        p.sizestep = def.size * 0.1;
        p.vel = (0, 0, 0); p.accel = (0, 0, 0);
        p.startalpha = def.alpha; p.fadestep = 0;
        p.startroll = 0; p.rollvel = 0; p.rollacc = 0;
        for (int i = spT.Size() - 1; i >= 0; i--)
        {
            if (spT[i] > now) continue;
            Vector2 xy = (spX[i], spY[i]);
            p.pos = (xy, spZ[i] + 2);
            p.color1 = Lit(def.col, level.PointInSector(xy));
            level.SpawnParticle(p);
            int last = spT.Size() - 1;                  // swap-remove; entries above i were already looked at
            spX[i] = spX[last]; spY[i] = spY[last]; spZ[i] = spZ[last]; spT[i] = spT[last];
            spX.Pop(); spY.Pop(); spZ.Pop(); spT.Pop();
        }
    }

    private void Storm()                                // the clap follows its flash (B3)
    {
        if (--flashIn <= 0)
        {
            flashIn = crandom[RSEnv](15 * TICRATE, 30 * TICRATE);
            if (camOut && rsenv_flash) flashT = 4;
            thunderIn = crandom[RSEnv](10, 90);
        }
        if (thunderIn > 0 && --thunderIn == 0 && snd)
            snd.A_StartSound("weather/thunder", CHAN_7, CHANF_OVERLAP | CHANF_TRANSIENT, camOut ? 1.0 : 0.5, ATTN_NONE);
    }
}
```

Notes on the code:
- **Timing.** `WorldTick` runs after particles think in `P_Ticker` (25_QUEST_COST §2.2 step 4). A drop spawned
  in tic T first moves in T+1 and is freed after `life` moves. Its splash is queued for tic T+life, which is
  the tic it lands.
- **Extrapolation.** Particles are drawn at `Pos + Vel × ticfrac` (17 §3.3). The last frame can sit up to one
  tic's travel below the floor, where the floor's depth hides it.
- **Map types not handled.** Visual line portals are left out. Maps with them (`isVisualPortal` on any line)
  get rain on this side only. For those maps, keep the old `PortalTracer` path behind a map flag (O4).
  Wind-sector specials 40-51 can add to `v.xy` at spawn with a `s.special` test, as `pr:53-77` did per tic.
- **Lighting.** The light is read once at spawn. A sector that changes light mid-fall changes the next drops.

---

## 4. Overlap and conflict with the RSQ series

### GlowInTheDark / DarkDoomZ (`GlowInTheDark/zscript/rsqgd/ddz.zs`, `handler.zs`)

- **Sector light (no conflict today; keep it that way).** This mod's lightning never writes sector light. It
  is a `Screen.Dim` flash (`wh:402-406`), so it does not fight DDZ's per-sector darkening (`ddz.zs:79-127`),
  which stores each map's base light and rewrites `lightlevel` and fog density on setting changes.
- **Do not switch to engine lightning.** `Level.ForceLightning` (doombase.zs:538) or per-sector flashes would
  conflict twice:
  1. Writing every sky sector's light would put the light from mid-flash into the base that DDZ re-applies.
  2. It would trip GITD's sector-light watcher (`handler.zs:655-671`, 16 sampled sectors, "light moved"),
     which reacts to light changes as map events.

  Keep the flash on screen (the rewrite does).
- **Fog.** The fog veil lifts DDZ's blacks: a `Translucent` Dim of `D3D3D3` at 0.075 adds about 16/255 to pure
  black. DDZ's own fog is per-sector density, scaled for sky sectors (`ddz.zs:124-126`, `ddz_fog` default 0).
  Ship the veil off.
- **Drops in the dark.** In DDZ-darkened outdoor sectors the old sector-lit drops go nearly invisible but cost
  the same. The rewrite bakes the post-DDZ `lightlevel` into the colour with a floor of 0.2: it follows the
  darkness, stays faintly visible, and needs no per-eye light gathering.
- **GITD's liquid and room-colour passes** write glow and additive colours on planes (`handler.zs:618-621`,
  `things.zs:53`) and do not touch the ceiling sky tests used here. No overlap.

### RSQ Optimization (Gore)

- **The same job, done more carefully.** Gore's emitter (`Gore/zscript/rsqgo/emit.zs`) is a per-machine
  cosmetic system with:
  - a live budget taken as a share of `r_maxparticles` (`emit.zs:1030-1044`; 25% on Quest);
  - a frame-time guard that thins effects when tics come in bursts (`emit.zs:1008-1027`);
  - landing spots queued for the tic they land;
  - a per-machine RNG;
  - a near cut.

  The rewrite follows the same rules. Rain should also read `rsqgo_guard_quest` / Gore's density if Gore is
  loaded, by name, as the series does.
- **Upkeep.** Gore's upkeep classifies every spawned actor (`upkeep.zs:249-289`). Rain classes come out
  `UK_NONE` and are cached by class name, so they are cheap, but each one is still one of the ~18 event calls
  per drop (O2). Drops are `+NOBLOCKMAP`, so none of the series' `BlockThingsIterator` users see them.
- **Actor-wide walks.** Score's `Census()` (`handler.zs:123`) and VisualRewards' `Retrack` (`handler.zs:454`)
  walk every actor at map start or hub re-entry only, so drops add nothing there.

### Other environmental mods

`Environmental_UA_UniversalAmbience` wind under `F_SKY*` ceilings doubles this mod's wind in four weather types
(§2.1). Pick one owner for outdoor wind: the ambience mod's is positional per sector and costs nothing extra
here.

---

## 5. Multiplayer and savegames

**Multiplayer: unsafe as shipped (B1).**
- Spawn positions come from `players[consoleplayer].camera`, the RNG is the play RNG `FRandom[Weather]`, and
  the counts come from the console player's user cvars.
- `RainAndSnowHandler.WorldTick` (play) changes the weather from local user cvars (`rs:264-280`).
- `NetworkProcess` ignores events from other players (`rs:343`) and writes the sender's own user cvars, so each
  machine runs its own weather.

So any netgame with weather on diverges. The rewrite is presentation-only: particles are never read back
(17 §3.5), it uses the client RNG `cfrandom`/`crandom` (22 §3.5), cvars are `nosave` and only decide visuals,
and the one actor is spawned identically on every machine.

**Savegames.**
- `Weather` and `Precipitation` are `+NOSAVEGAME` (`ws:87`, `pr:43`), so no drops are saved, and the sounds
  are `CHANF_TRANSIENT` (`ws:42`), so no channels are saved either. Good.
- After a load, the static `RainAndSnowHandler.WorldLoaded` finds no `Weather` and spawns a new one from the
  cvars (`rs:236-240`).
- The pattern tracker lives in a static handler, so its state does not survive a load from another session
  (moot: no patterns ship).
- A mapper-placed `Weather` thing (DoomEdNum 28473, `mapinfo.0weather:8`) is `+NOSAVEGAME` too, so after a
  load it is replaced by the cvar weather.
- The rewrite saves nothing: static handler, particles, a `+NOSAVEGAME` sound actor, transient channels. It
  rebuilds everything in `WorldLoaded`, which static handlers also get on a save load
  (15_EVENTS §5.1 table; 23_SAVEGAMES §5).
