# Texture Lights and Glow In The Dark: code read

Read at commit `ce4990fd7327ddd8bf6c271abfaea374e68d5136` (branch `structure-lane`), 2026-12-21. Read only: nothing was built, run or changed. Engine source: `qzd17.3`, `9afc750917bf54870f2d16b7ba0d00f2b77e6fb5`.

The two are one report because they are one pack: `tools/field/merge_packs.py` and `merge_programs.py` build them together. Their source is still in two places: `TextureLights/` and `lab/fx_lab/experimental/gitd_experimental/` (the top folder `GlowInTheDark/` is old and is not the source). Files are named here by their script folder: `rstl/` is Texture Lights, `rsqgd/` is Glow In The Dark, `rsqne/` is its Neon part. `field.glsl`, `dark.glsl` and `torch.glsl` are the shader source in `TextureLights/tools/field/`.

## The short version, for the owner

**What it costs today.** The big cost is the picture, not the game logic. The lighting shader was about 4 of the card's 11 ms in a frozen fight (structure lane handoff). The script side was 2.6% of the game's logic time. So the shader comes first, the start-up second, the scripts third.

**The way to make it fast without changing the look:**

1. **One word that says what is switched on.** Every wall and floor pixel asks about 21 separate "is there one?" questions (gun flash, rings, flashlight, smoke, dust, power cut, haze, wireframe) even when the room is quiet. One stored word answers all of them. About 15 of a quiet pixel's 65 to 114 reads go.
2. **Let the shader do the pulsing.** With your default looks some rooms always pulse, so the script recolors rooms every tic, all day, and Texture Lights then repaints its own copy of those colors. The shader already knows every room and the time. Give it each room's color, pulse and speed once, and the constant recoloring stops.
3. **One mod instead of two that watch each other.** Both halves watch the same shots, rockets, blasts, barrels and deaths. One half walks every room every tic only to see whether the other half changed a color.
4. **Stop re-asking where the sun shines.** Nine times a second it sends up to 576 test rays through the map's windows. The sun moves every few seconds at most.
5. **A smaller texture list at start-up.** 22,727 entries for texture packs are read every start, whether or not the pack is loaded.

**Your calls:**

| # | Question | What you gain | What changes for you | My advice |
|---|---|---|---|---|
| 1 | Drop the old way of drawing lamp light (what you get with "Surfaces Read The Light" off)? | 40 paint surfaces, 40 texture entries gone, with the script that serves them (rstl/sheets.zs:580-660, rstl/paint.zs:38-62); one code path instead of two | The switch and its fallback go. The new way is your default and looks better | Yes: you said "fuck quest. pcvr all the way" |
| 2 | Ship the big texture-pack list only for the packs you play? | Less to read at every start; you name the packs once | A pack not on the list keeps the light but loses its own glow and neon | Yes |
| 3 | Delete Beacons for good? | Nothing at run time (already off); less code | Nothing: off since 12-15, "well intentioned but disgusting" | Yes |
| 4 | Delete Door Numbers? | One check a second, and two hidden objects per door | You tabled them on 12-18. They could not come back without new work | Keep only if you still want a better font |
| 5 | Remove the 12 test settings from the shipped pack? | Tidier; no wrong value can switch the light off | Nothing in the menu | Yes |

**Faults worth knowing** (section 7): the shared "Fake Lights" question is no longer answered by this Glow In The Dark, so every other mod that asks always hears "no"; and `power.out` asked by another mod without naming a boss ends one tic later.

## 1. What it does for the player

Texture Lights makes the lamps painted on Doom's walls, ceilings and floors give real light. It finds every lamp texture, liquid and lamp-like object when a map starts, works out what each one lights (with shadows from walls and doors), and paints that into a few small number pictures. Every wall, floor, monster and hand then reads its own light from those pictures. So hundreds of lamps cost the same as one, and no engine lights are needed.

The same system carries much more: soft light spilling out of bright rooms, daylight through windows, the flashlight and flares, gun flashes, explosions and their rings, smoke that hangs in the air after a fight, beams of sun through dust and smoke, rain-wet ground, snow, haze, lightning, bullet marks, darkness, neon lines on walls and ledges, colored skies, and a wireframe world.

Glow In The Dark colors the rooms: a band of glow up from the floor and down from the ceiling, in one of 35 named looks, a random one, or your own. The glow pulses, breathes, drifts, and answers the game: a level-up wave, a boss tint, kills in a row, slow motion, DOWN, a spent life, the cigarette. Its Neon part draws the bright line along the foot and top of every wall. DarkDoomZ, built in, sets how dark the map is.

## 2. Features

Unless a row says otherwise: starts with the map, is worked out again on a new map, survives a save, and does not care about your death.

### Texture Lights

| # | What you see | What starts it | Settings (default) | Notes and your words |
|---|---|---|---|---|
| 1 | Lamps on walls, ceilings and floors light the floor and walls round them, with shadows | Map start, 300 lines and 24 rooms a tic (rstl/core.zs:348-359) | Texture Lights (on), Brightness 1.0, Range 1100 | Lamp list is a table, `RSTLDEFS`; a texture pack brings its own `LTEXDEFS` (rstl/core.zs:68) |
| 2 | Shoot a lamp and it goes out, with glass, sparks and a sound | Your shot within 14 units (rstl/show.zs:217-233); True Bullets count (rstl/show.zs:221) | Shoot Out Lamps (on) | Stays out in a save |
| 3 | Objects that look like lamps light up too (torches, candles, tech lamps, burning barrels) | Looked for every 2 seconds (rstl/show.zs:198) | Lamps That Are Things (on) | "BD22 decorations need to 'illuminate'" (12-18) |
| 4 | Soft light spills out of bright rooms into dark ones, colored by the lamps; doors cut it as they close | One second after the map starts (rstl/rooms.zs:283-287) | Soft Room Light 1.0, reach 96, Lamp Color 0.6 | "please continue on soft room light"; lifts: "a lift or moving floor between a bright room and the spot it lights" |
| 5 | Liquids throw their color on the room, with moving ripples; lava flickers | Same pass (rstl/rooms.zs:140-165) | Liquid Light 1.0 | The pattern is kept off the floors beside a pool (your note of 12-19 07:19, field.glsl:298) |
| 6 | Daylight and a sun patch through windows and doors | Needs RSQ Environment's weather (rstl/windows.zs:245-262) | Light Through Windows (on), Window Brightness 1.0 | "could texturelights somehow work to allow us to have 'light' coming in through windows" (12-17). The sun patch moves with the clock |
| 7 | Dark under a windowsill | With 6 | none | "should it not have a dark patch near the wall before lighting up" (12-19, rstl/windows.zs:618) |
| 8 | The flashlight and its bounce, and up to 8 flares | RSQ FlashFlare tells it every tic (rstl/torch.zs:99-215) | Flashlight And Flares (on), brightness 1.0, bounce 0.5, Smooth Flashlight (on) | The beam is redrawn between tics so it does not stutter in the headset (rstl/torch.zs:411-434) |
| 9 | Gun flash lights the room | A shot from either hand: the flash state or ammo going down (rstl/events.zs:108-140) | Gun Flash Light (on) | |
| 10 | Explosions light the room, then a ring of light runs out | Blast damage, a barrel dying, a rocket landing (rstl/events.zs:52-105) | Explosion Light (on), Explosion Rings (on) | One blast counted once within 96 units and 3 tics |
| 11 | The level-up wave crosses the map as a ring | `wave` request (rstl/service.zs:65-71) | Explosion Rings | |
| 12 | A red ring from every kill | A monster dies (rstl/events.zs:103) | `rstl_killping` (on, in the Neon rows) | "a fast paced, neon violent bloodsoaked kinda romp" (12-18) |
| 13 | See By Sound: a shot sends a wide pale ring through the map | A shot (rstl/director.zs:76-81) | See By Sound (off) | |
| 14 | Glowing shots light walls as they fly, 4 nearest | A damaging missile that is drawn bright (rstl/field.zs:49-55) | Moving Lights 4 | Invisible sound-measuring shots are left out after they flashed your view gold |
| 15 | Smoke hangs in the air after shots and blasts, lit by lights near it; up to 6 clouds | Shots, blasts, and `smoke` requests (rstl/air.zs:55-101) | Smoke In The Air 1.0 | Half gone in about 12 seconds |
| 16 | Beams of sun through windows, in smoke and dust | Sun up, window facing it (rstl/air.zs:146-183) | Light Shafts (on), Dust In Sunbeams 0.35 | "2 sounds cool"; "Faint dust beams" |
| 17 | Lightning lights rooms through their windows | Environment's bolt (rstl/field.zs:87-92) | Lightning Is Light (on) | |
| 18 | Wet ground, puddles, snow drifts, ash and dust under open sky; drops on liquids | Environment's weather (field.glsl:1153-1240) | Wet Ground 1.0, Haze In The Air 1.0 | "all of your weather renders with things pooling are only at 90^ angles did you see that?" (12-19), reworked the same day |
| 19 | Bullet holes, scars and soot on walls and floors | RSQ Ballistics paints them into Texture Lights' picture (field.glsl:1036-1078) | Bullet Marks (on) | |
| 20 | Texture pixels get a lit side and a dark side near a light | A flash, flare or beam nearby (field.glsl:1567-1599) | Pixel Relief 1.0 | "we should have done pixel relief first since i'll likely keep that one" (12-19) |
| 21 | Shadows from walls and from bodies | A moving light, flare or beam | Shadows (off), Things Cast Shadows (on, only with Shadows) | "a high end experimental and not recommended feature" (12-19 13:00) |
| 22 | Lit pixels bleed a small halo | Any texture with a brightmap (field.glsl:338-353) | Lit Pixel Glow 1.0 | |
| 23 | Darkness: rooms darker, more with distance, dark corners, monsters and sky rooms separately | Setting | Darkness 0, Distance 0, Corners 0, On Monsters 1.0, Under The Sky 0 | |
| 24 | Neon lines on wall feet, tops, corners, ledges, sills and floor edges, and the light they give off | Setting; colors from Glow In The Dark's rooms | `rstl_neon` 1.3, corner, ledge and flat edges 1.0, line glow 1.0 | "there are still one or two places we need the neon"; "little things like that all over the level, seams, connections"; "figuring out why a shallow ledge can still show gaps" (field.glsl:634-644) |
| 25 | Room colors slide into each other along walls and floors | Setting | `rstl_blend` 1.0 | "improve floor and ceiling color blending" |
| 26 | Neon frames on locked doors in the key's color, and breathing frames on switches | 8 tics into the map (rstl/frames.zs:121-168) | `rstl_frames` (on) | Gone when the door is unlocked for good |
| 27 | Neon takes the color of the strongest monster in or near the room | RSQ Monsters' tiers, once a second (rstl/frames.zs:237-275) | `rstl_tiercol` (on) | |
| 28 | Numbers over doors: how many monsters are behind | Once a second (rstl/frames.zs:199-235) | `rstl_doornums` (off) | "no door numbers, at least not in that font ... let's table door numbers, turn them off" (12-18) |
| 29 | The neon beats with the music, from the song's own notes | A new song (rstl/music.zs:44-128) | `rstl_musicamt` 0.5, offset 0 | 350 of your songs have beat tracks made beforehand |
| 30 | The wireframe world, in several looks | Setting (field.glsl:1383-1453) | `rstl_blackout` 0, `rstl_wfmode` 0, grid 0.5 | "pure blac, just liquid and wireframe seems badass" |
| 31 | Kill streak and hurt color the wireframe | Kills and damage (rstl/events.zs:90, rstl/events.zs:102) | with 30 | |
| 32 | The lamps go out from a point and come back with a surge | Only another mod's request (rstl/director.zs:28-39) | `rstl_director` (on) | No boss does it: "no no no no darkness bossfights" (12-19 04:50). No emergency red |
| 33 | Colored skies and stars | Environment's sky shader reads it | Living Sky 1.0, Sky Colors 0, two hues, Stars 1.0 | Skies are recolored only; nothing is drawn into them |
| 34 | Real engine lights at the lamps | Setting | Dynamic Lights (off), At Once 16 | "off by default, but keep the code and fucntionality" (12-19 06:23) |
| 35 | A texture pack's own engine lights are put out | D3TX, OTEX, Heretex (rstl/things.zs:103-122) | Texture Packs' Lights (on) | |
| 36 | A frame rate test that switches parts off one by one and prints what each costs | Menu (rstl/guard.zs:80-113) | Frame Rate Test | |
| 37 | "Reset All RSQ Mods" does not crash | Swaps the menu row (rstl/guard.zs:8-49) | none | "crashed the owner's game every time" |

### Glow In The Dark and Neon

| # | What you see | What starts it | Settings (default) | Notes and your words |
|---|---|---|---|---|
| 40 | Every room's glow up the walls | Map start; rewritten as it changes (rsqgd/handler.zs:661-671) | Glow In The Dark (on), Strength 1.0, Height 64, Floors and Ceilings (on) | |
| 41 | 35 named looks, plus Custom and Random | Profile (rsqgd/profiles.zs:27-66) | Profile (Random) | Nothing of the 35 may go (your decision, field handoff) |
| 42 | New colors on a map, on a death, on a level, on a timer, or at dawn | Reroll Colors (rsqgd/handler.zs:322-329, rsqgd/handler.zs:886-896) | every map; every 5 min in timer mode; seed 1337 | |
| 43 | Shuffle, Randomize, and a color key | Menu rows and a key; stand down during DOWN, a boss tint or a life flash (rsqgd/handler.zs:1043-1095) | none | "a truly random option"; "can the GITD button alternate between what it is now, and selecting a profile? i'm doing random too much and missing our profiles" (12-15): so every other press is a named look |
| 44 | Pulses: 10 shapes, a different one per room | Variety (rsqgd/variety.zs:327-425) | Variety 1 (all on) | Limits keep it from flashing |
| 45 | Color families by texture, harmony, slow drift, sky tint | Variety set to 2 (rsqgd/variety.zs:46-62) | with Variety 1: random harmony, drift, mixed pulses and sky tint | |
| 46 | Liquids glow and breathe; a splash of light when something dies in one | (rsqgd/handler.zs:496-522, rsqgd/handler.zs:984-995) | Liquids Glow, Living Liquids, Splash Flares, Guess by Name (all on) | |
| 47 | Hurtful floors throb red; secret rooms shimmer | (rsqgd/handler.zs:528-541) | on; off | |
| 48 | Doors, locked doors in key color, switches and exits glow; a door whose key you hold glows quicker | (rsqgd/things.zs:81-126) | Switches and Exits (on), Ordinary Doors Too (on), 1.0 | |
| 49 | Keys and pickups are drawn bright | An item appears (rsqgd/things.zs:182-191) | Keys and Pickups 1 | |
| 50 | The level-up wave, in color, over the walls | Gun Bonsai (rsqgd/react.zs:255-295) | Level Up Wave (on), color | |
| 51 | Boss tint: the whole map leans to the boss's color and darkens | RSQ Miniboss (rsqgd/react.zs:29-46, rsqgd/react.zs:135-177) | on; the boss's own color; darken by 48 | |
| 52 | Glow grows with a kill combo | RSQ Score (rsqgd/react.zs:228-247) | on, 0.08 a kill | |
| 53 | Slow motion drains the color; DOWN turns the map blood red with a heartbeat | RSQ SlowMo (rsqgd/react.zs:202-225) | SlowMo Drain (on) | |
| 54 | A spent life: the map beats gray and "real white" for 3 seconds, then its colors come back strong | RSQ Score (rsqgd/handler.zs:632-659) | none | "real white" (11-16) |
| 55 | The cigarette: blackest dark, deep red, waves and kill flashes for its window | Tactical Rig (rsqgd/mayhem.zs:34-87) | none | Ends when the smoker dies |
| 56 | A drop's darkness | RSQ Miniboss `event.dark` (rsqgd/react.zs:63-95) | none | |
| 57 | DarkDoomZ: how dark the map is; night and storms outside; night indoors | (rsqgd/ddz.zs:86-177) | mode, gains, fog; Daylight From the Weather (on); Night Indoors 0 | "weather do outdoor sectors and gitd do indoor sectors when it comes to light level" |
| 58 | Neon Walls: the bright line itself | (rsqne/handler.zs:90-119) | Neon Walls (on) | |
| 59 | Explosions run through the neon room to room; a shot flashes your room and the next | (rsqne/handler.zs:433-540) | Explosions (on), Muzzle Pulse (on) | |
| 60 | Neon heartbeat with a boss alive; pain red while DOWN; a sweep on a revive | (rsqne/handler.zs:542-584) | on, on | |
| 61 | Moving liquid surfaces, 13 looks | (rsqne/handler.zs:345-406) | Living Liquids (off), Liquid Variety (off), Liquid Sheen (on) | "TURN IT OFF BY DEFAULT" (12-16) |
| 62 | Monsters take the room's color | (rsqne/roomglow.zs:52-81) | Monsters Take the Glow (on) | |
| 63 | Rings and beams over exits, teleporters and secrets | never | none | Off for good: "well intentioned but disgusting", "just turn it off" (rsqne/handler.zs:79) |
| 64 | The menu does not pause the game while its page is open, so a change shows at once | rsqgd/handler.zs:784-816 | none | "i cant open menu, navigate, randomize, close menu, over and over" |

## 3. Every setting

"Read by" lists the mod's own files, first line of each. A Global Style row means a look preset writes it. Every setting here is this machine's own except those marked `server`.

| Setting | Kind | Default | Menu row (range) | Read by | Other mods |
|---|---|---|---|---|---|
| `rstl_on` | server bool | true | Texture Lights | rstl/torch.zs:101 (+1), rstl/show.zs:134 (+1), rstl/service.zs:25 (+1), 1 more files | Global Style |
| `rstl_glow` | server bool | true | Light On Walls | rstl/sheets.zs:590 | - |
| `rstl_pools` | server bool | true | Light On Floors | rstl/sheets.zs:590, rstl/field.zs:64 | - |
| `rstl_lights` | server bool | false | Dynamic Lights | rstl/core.zs:179, rstl/show.zs:72 | - |
| `rstl_windows` | server bool | true | Light Through Windows | rstl/field.zs:196, rstl/show.zs:150, rstl/windows.zs:261, 1 more files | Global Style |
| `rstl_winbright` | server float | 1.0 | Window Brightness (0.25 to 2.0) | rstl/field.zs:198, rstl/windows.zs:522 | Global Style |
| `rstl_shoot` | server bool | true | Shoot Out Lamps | rstl/show.zs:219, rstl/service.zs:45 | - |
| `rstl_bright` | server float | 1.0 | Brightness (0.25 to 2.0) | rstl/sheets.zs:274 (+1), rstl/show.zs:128 | Global Style |
| `rstl_range` | server int | 1100 | Range (400 to 2000) | rstl/sheets.zs:593, rstl/field.zs:65, rstl/show.zs:27 (+1) | - |
| `rstl_sheets` | server int | 24 | Lit Stretches At Once (4 to 40) | rstl/sheets.zs:66 | - |
| `rstl_mylook` | nosave string | "" | none | **nothing** | Global Style |
| `rstl_mylook2` | nosave string | "" | none | **nothing** | - |
| `rstl_mylook3` | nosave string | "" | none | **nothing** | - |
| `rstl_fills` | nosave int | 300 | Paint Speed (40 to 1000) | rstl/paint.zs:37 (+1) | - |
| `rstl_lightcount` | server int | 16 | Dynamic Lights At Once (0 to 64) | rstl/show.zs:6 | - |
| `rstl_debug` | server bool | false | Debug Log | rstl/air.zs:156 (+1), rstl/core.zs:368, rstl/glow.zs:271 (+1), 13 more files | - |
| `rstl_field` | server int | 1 | Surfaces Read The Light | rstl/field.zs:36 (+1), rstl/guard.zs:71 | Environment |
| `rstl_dyn` | server int | 4 | Moving Lights (0 to 4) | rstl/field.zs:391 | - |
| `rstl_dynflash` | server bool | true | Gun Flash Light | rstl/events.zs:110 | - |
| `rstl_dynblast` | server bool | true | Explosion Light | rstl/events.zs:54 | - |
| `rstl_dynring` | server bool | true | Explosion Rings | rstl/events.zs:40 (+2), rstl/director.zs:38 (+1) | - |
| `rstl_room` | server bool | true | none | rstl/sheets.zs:118, rstl/rooms.zs:277 | - |
| `rstl_roomsoft` | server int | 96 | Room Light Reach (32 to 256) | rstl/rooms.zs:113 (+1) | - |
| `rstl_roomlight` | nosave float | 1.0 | Soft Room Light (0 to 1) | rstl/field.zs:229, rstl/guard.zs:71 | - |
| `rstl_roomtint` | nosave float | 0.6 | Lamp Color In Room Light (0 to 1) | rstl/field.zs:324 | - |
| `rstl_pixglow` | nosave float | 1.0 | Lit Pixel Glow (0 to 2) | rstl/field.zs:229, rstl/guard.zs:71 | Global Style |
| `rstl_gdband` | nosave float | 1.0 | Glow In The Dark Wall Bands (0 to 1) | rstl/field.zs:229 | Global Style |
| `rstl_gdfloor` | server bool | true | none | rstl/glow.zs:297 | - |
| `rstl_gdplanes` | nosave float | 1.0 | Floor And Ceiling Glow (0 to 2) | rstl/field.zs:230, rstl/guard.zs:71 | Global Style |
| `rstl_liquid` | server bool | true | none | rstl/sheets.zs:118, rstl/rooms.zs:140 | - |
| `rstl_liqlight` | nosave float | 1.0 | Liquid Light (0 to 2) | rstl/field.zs:334 | Global Style |
| `rstl_gdcorner` | nosave float | 1.0 | none | rstl/core.zs:170, rstl/glow.zs:297, rstl/field.zs:231, 1 more files | Global Style |
| `rstl_torch` | server bool | true | Flashlight And Flares | rstl/torch.zs:101 (+3) | - |
| `rstl_torchlight` | nosave float | 1.0 | Flashlight Brightness (0 to 2) | rstl/torch.zs:389 (+1) | - |
| `rstl_torchbounce` | nosave float | 0.5 | Flashlight Bounce (0 to 1) | rstl/torch.zs:390 | - |
| `rstl_flarelight` | nosave float | 1.0 | Flare Brightness (0 to 2) | rstl/torch.zs:397 | - |
| `rstl_torchsmooth` | nosave bool | true | Smooth Flashlight | rstl/torch.zs:379 (+1) | - |
| `rstl_torchtest` | server int | 0 | none | rstl/torch.zs:236 (+3) | - |
| `rstl_dark` | nosave float | 0.0 | Darkness (0 to 1) | rstl/dark.zs:198 | Global Style |
| `rstl_darkdist` | nosave float | 0.0 | Darkness Distance (0 to 2048) | rstl/dark.zs:198 | - |
| `rstl_darkcorner` | nosave float | 0.0 | Dark Corners (0 to 1) | rstl/dark.zs:198 | Global Style |
| `rstl_darkthings` | nosave float | 1.0 | Darkness On Monsters (0 to 1) | rstl/dark.zs:199 | - |
| `rstl_darksky` | nosave float | 0.0 | Darkness Under The Sky (0 to 1) | rstl/dark.zs:199 | Global Style |
| `rstl_darkmark` | server bool | true | none | rstl/dark.zs:97 | - |
| `rstl_neon` | nosave float | 1.3 | none | rstl/core.zs:170, rstl/field.zs:236 | Global Style |
| `rstl_neonpulse` | nosave float | 0.5 | none | rstl/core.zs:170, rstl/field.zs:236 | - |
| `rstl_neonstatic` | nosave float | 0.2 | none | rstl/core.zs:170, rstl/field.zs:237 | - |
| `rstl_blackout` | nosave float | 0.0 | none | rstl/core.zs:170, rstl/field.zs:237 | Global Style |
| `rstl_grid` | nosave float | 0.5 | none | rstl/core.zs:170, rstl/field.zs:237 | Global Style |
| `rstl_killping` | nosave bool | true | none | rstl/core.zs:173, rstl/events.zs:103 | - |
| `rstl_wfmode` | nosave int | 0 | none | rstl/field.zs:239 | Global Style |
| `rstl_frames` | nosave bool | true | none | rstl/frames.zs:179 | - |
| `rstl_strikelight` | nosave bool | true | Lightning Is Light | rstl/field.zs:87 | - |
| `rstl_thingshadow` | nosave bool | true | Things Cast Shadows | rstl/air.zs:32, rstl/guard.zs:70 | - |
| `rstl_smoke` | nosave float | 1.0 | Smoke In The Air (0 to 1) | rstl/air.zs:57 (+1), rstl/field.zs:541, rstl/guard.zs:70 | Global Style |
| `rstl_director` | nosave bool | true | none | rstl/director.zs:45 (+1) | - |
| `rstl_echo` | nosave bool | false | See By Sound | rstl/events.zs:129, rstl/director.zs:78 | Global Style |
| `rstl_shafts` | nosave bool | true | Light Shafts | rstl/air.zs:152, rstl/field.zs:286 | - |
| `rstl_dust` | nosave float | 0.35 | Dust In Sunbeams (0.0 to 1.0) | rstl/air.zs:153, rstl/field.zs:286 | - |
| `rstl_lineglow` | nosave float | 1.0 | none | rstl/field.zs:298 | Global Style |
| `rstl_blend` | nosave float | 1.0 | none | rstl/field.zs:298 | Global Style |
| `rstl_musicamt` | nosave float | 0.5 | none | rstl/field.zs:292 (+1) | Global Style |
| `rstl_musicofs` | nosave int | 0 | none | rstl/music.zs:35 | - |
| `rstl_relief` | nosave float | 1.0 | Pixel Relief (0.0 to 2.0) | rstl/field.zs:285 | - |
| `rstl_skip` | nosave int | 0 | none | rstl/show.zs:147 | - |
| `rstl_nopaint` | nosave int | 0 | none | rstl/core.zs:160, rstl/field.zs:80, rstl/show.zs:133, 1 more files | - |
| `rstl_silltest` | nosave int | 0 | none | rstl/windows.zs:628 | - |
| `rstl_echotest` | nosave int | 0 | none | rstl/director.zs:44 | - |
| `rstl_powertest` | nosave int | 0 | none | rstl/director.zs:45 (+3) | - |
| `rstl_marks` | nosave bool | true | Bullet Marks | rstl/field.zs:285 | - |
| `rstl_markstest` | nosave int | 0 | none | rstl/air.zs:121, rstl/field.zs:285 (+1) | - |
| `rstl_bench` | nosave int | 0 | Frame Rate Test | rstl/guard.zs:84 (+2) | - |
| `rstl_looktest` | nosave int | 0 | none | rstl/guard.zs:24 (+2) | - |
| `rstl_resettest` | nosave int | 0 | none | rstl/guard.zs:16 (+1) | - |
| `rstl_smoketest` | nosave int | 0 | none | rstl/air.zs:88 (+2), rstl/director.zs:49 | - |
| `rstl_haze` | nosave float | 1.0 | Haze In The Air (0 to 1) | rstl/field.zs:267, rstl/guard.zs:71 | Environment, Global Style |
| `rstl_wet` | nosave float | 1.0 | Wet Ground (0 to 1) | rstl/field.zs:266 (+2), rstl/guard.zs:71 | Global Style |
| `rstl_skytest` | nosave int | 0 | none | rstl/air.zs:105, rstl/field.zs:252 | - |
| `rstl_sky` | nosave float | 1.0 | Living Sky (0 to 1) | rstl/field.zs:242, rstl/guard.zs:71 | Global Style |
| `rstl_skymode` | nosave int | 0 | Sky Colors | rstl/field.zs:281 | Global Style |
| `rstl_skyamt` | nosave float | 1.0 | Sky Color Strength (0 to 1) | rstl/field.zs:281 | Global Style |
| `rstl_skyhue1` | nosave int | 300 | Sky Color, Low (0 to 360) | rstl/field.zs:282 | Global Style |
| `rstl_skyhue2` | nosave int | 185 | Sky Color, High (0 to 360) | rstl/field.zs:282 | Global Style |
| `rstl_skystars` | nosave float | 1.0 | Stars (0 to 1) | rstl/field.zs:242 | Global Style |
| `rstl_packlights` | nosave bool | true | Texture Packs' Lights | rstl/things.zs:105 | - |
| `rstl_thinglamps` | nosave bool | true | Lamps That Are Things | rstl/things.zs:54 (+1) | - |
| `rstl_doornums` | nosave bool | false | none | rstl/core.zs:167, rstl/frames.zs:201 | - |
| `rstl_tiercol` | nosave bool | true | none | rstl/frames.zs:242 | Global Style |
| `rstl_tiertest` | nosave int | 0 | none | rstl/frames.zs:244 (+1) | - |
| `rstl_cfgver` | nosave int | 0 | none | rstl/core.zs:165 | - |
| `rstl_shadow` | nosave float | 0.0 | Shadows (Experimental) (0 to 1) | rstl/air.zs:32, rstl/core.zs:189, rstl/glow.zs:297, 2 more files | - |
| `rstl_eyeshadow` | nosave bool | true | none | rstl/field.zs:245 | - |
| `rstl_gdflat` | nosave float | 1.0 | none | rstl/field.zs:242, rstl/guard.zs:70 | Global Style |
| `rstl_gdledge` | nosave float | 1.0 | none | rstl/core.zs:170, rstl/glow.zs:297, rstl/field.zs:231, 1 more files | Global Style |
| `rsqgd_enabled` | nosave bool | true | Glow In The Dark | rsqne/roomglow.zs:56, rsqgd/handler.zs:108 (+3), rsqgd/ddz.zs:75 (+1), 2 more files | Global Style |
| `rsqgd_daylight` | nosave bool | true | Daylight From the Weather | rsqgd/ddz.zs:42 (+1) | Global Style |
| `rsqgd_nightin` | nosave float | 0.0 | Night Indoors | rsqgd/ddz.zs:75 (+1) | Global Style |
| `rsqgd_mylook` | nosave string | "" | none | **nothing** | Global Style |
| `rsqgd_mylook2` | nosave string | "" | none | **nothing** | - |
| `rsqgd_mylook3` | nosave string | "" | none | **nothing** | - |
| `rsqgd_profile` | nosave int | 1 | Profile | rsqgd/menu.zs:70 (+1), rsqgd/handler.zs:132 (+7) | Global Style |
| `rsqgd_reroll` | nosave int | 1 | Reroll Colors | rsqgd/handler.zs:137 (+8), rsqgd/react.zs:258 (+1), rsqgd/service.zs:80 | Global Style |
| `rsqgd_reroll_min` | nosave int | 5 | Reroll Every (min) (1 to 30) | rsqgd/handler.zs:886 | Global Style |
| `rsqgd_seed` | nosave int | 1337 | Color Seed (0 to 65535) | rsqgd/handler.zs:137 (+3) | - |
| `rsqgd_strength` | nosave float | 1.0 | Strength (0.1 to 2.0) | rsqgd/handler.zs:112 (+2) | Global Style |
| `rsqgd_height` | nosave int | 64 | Glow Height (8 to 256) | rsqgd/profiles.zs:146, rsqgd/handler.zs:111 (+2) | - |
| `rsqgd_planes` | nosave bool | true | Floors and Ceilings | rsqgd/handler.zs:108 (+1), rsqgd/service.zs:40 | - |
| `rsqgd_tl_mode` | nosave int | 0 | Texture Lights Mode | rsqgd/handler.zs:139 (+1) | Global Style |
| `rsqgd_liquids` | nosave bool | true | Liquids Glow | rsqgd/handler.zs:108 (+1), rsqgd/service.zs:41, rsqgd/things.zs:272 | - |
| `rsqgd_liquid_own` | nosave int | 1 | Liquid Color | rsqgd/handler.zs:111 (+1) | - |
| `rsqgd_living` | nosave bool | true | Living Liquids | rsqgd/handler.zs:109 (+1) | - |
| `rsqgd_splash` | nosave bool | true | Splash Flares | rsqgd/handler.zs:110 | - |
| `rsqgd_guess` | nosave bool | true | Guess Liquids by Name | rsqgd/handler.zs:137 (+2), rsqgd/liquid.zs:107 | - |
| `rsqgd_hazards` | nosave bool | true | Hurt Floors Throb Red | rsqgd/handler.zs:109 (+1) | - |
| `rsqgd_secrets` | nosave bool | false | Secret Rooms Shimmer | rsqgd/handler.zs:109 (+1) | - |
| `rsqgd_darkboost` | nosave bool | true | Stronger in the Dark | rsqgd/handler.zs:110 (+2) | Global Style |
| `rsqgd_groupby` | nosave int | 0 | One Color Per | rsqgd/variety.zs:395, rsqgd/handler.zs:132 (+1) | - |
| `rsqgd_blend` | nosave bool | false | Blend Rooms | rsqgd/handler.zs:132 (+1) | - |
| `rsqgd_things` | nosave bool | true | Switches and Exits | rsqgd/handler.zs:110 (+1), rsqgd/things.zs:85 | - |
| `rsqgd_things_doors` | nosave bool | true | Ordinary Doors Too | rsqgd/handler.zs:136, rsqgd/things.zs:88 | - |
| `rsqgd_things_strength` | nosave float | 1.0 | Things Strength (0.2 to 2.0) | rsqgd/handler.zs:137, rsqgd/things.zs:62 | - |
| `rsqgd_items` | nosave int | 1 | Keys and Pickups | rsqgd/handler.zs:137, rsqgd/things.zs:195 (+2) | - |
| `rsqgd_mb` | nosave bool | true | Boss Tint | rsqgd/handler.zs:726 (+1), rsqgd/react.zs:32 | - |
| `rsqgd_mb_colour` | nosave int | 1 | Tint Color | rsqgd/react.zs:107 | - |
| `rsqgd_mb_custom` | nosave color | "ff 00 00" | Custom Tint | rsqgd/react.zs:108 | - |
| `rsqgd_mb_darken` | nosave bool | true | Darken the Map | rsqgd/handler.zs:726 | - |
| `rsqgd_mb_dark` | nosave int | 48 | Darken By (8 to 128) | rsqgd/react.zs:142 (+1) | - |
| `rsqgd_wave` | nosave bool | true | Level Up Wave | rsqgd/handler.zs:1000, rsqgd/react.zs:258 (+1) | - |
| `rsqgd_wave_color` | nosave color | "ff c0 20" | Wave Color | rsqgd/handler.zs:1159, rsqgd/service.zs:62 | - |
| `rsqgd_combo` | nosave bool | true | Combo Glow | rsqgd/react.zs:230 | - |
| `rsqgd_combo_gain` | nosave float | 0.08 | Combo Per Kill (0.02 to 0.2) | rsqgd/handler.zs:1107, rsqgd/react.zs:243 | - |
| `rsqgd_slowmo` | nosave bool | true | SlowMo Drain | rsqgd/react.zs:205 | - |
| `rsqgd_c_floor_mode` | nosave int | 0 | Floor Glow | rsqgd/profiles.zs:138, rsqgd/handler.zs:134 (+2) | - |
| `rsqgd_c_ceil_mode` | nosave int | 0 | Ceiling Glow | rsqgd/profiles.zs:138, rsqgd/handler.zs:134 (+2) | - |
| `rsqgd_c_palette` | nosave int | 4 | Reset All | rsqgd/profiles.zs:139, rsqgd/handler.zs:134 (+2) | - |
| `rsqgd_ceil_r` | nosave int | 135 | Ceiling Red (0 to 255) | rsqgd/handler.zs:133 (+2) | - |
| `rsqgd_ceil_g` | nosave int | 135 | Ceiling Green (0 to 255) | rsqgd/handler.zs:133 (+2) | - |
| `rsqgd_ceil_b` | nosave int | 135 | Ceiling Blue (0 to 255) | rsqgd/handler.zs:133 (+2) | - |
| `rsqgd_floor_r` | nosave int | 135 | Floor Red (0 to 255) | rsqgd/handler.zs:133 (+2) | - |
| `rsqgd_floor_g` | nosave int | 135 | Floor Green (0 to 255) | rsqgd/handler.zs:133 (+2) | - |
| `rsqgd_floor_b` | nosave int | 135 | Floor Blue (0 to 255) | rsqgd/handler.zs:133 (+2) | - |
| `rsqgd_c_jitter` | nosave float | 0.0 | Color Wander (0 to 1) | rsqgd/profiles.zs:144, rsqgd/handler.zs:134 (+2) | - |
| `rsqgd_c_strength` | nosave float | 1.0 | Custom Strength (0.1 to 2.0) | rsqgd/profiles.zs:145, rsqgd/handler.zs:134 (+2) | - |
| `rsqgd_c_floor_gain` | nosave float | 1.0 | Floor Balance (0 to 2) | rsqgd/profiles.zs:147, rsqgd/handler.zs:135 (+2) | - |
| `rsqgd_c_ceil_gain` | nosave float | 1.0 | Ceiling Balance (0 to 2) | rsqgd/profiles.zs:148, rsqgd/handler.zs:135 (+2) | - |
| `rsqgd_c_shape` | nosave int | 0 | Pulse | rsqgd/profiles.zs:149, rsqgd/handler.zs:135 (+2) | - |
| `rsqgd_c_rate` | nosave float | 10.0 | Pulse Speed (/min) (1 to 90) | rsqgd/profiles.zs:150, rsqgd/handler.zs:135 (+2) | - |
| `rsqgd_c_depth` | nosave float | 0.3 | Pulse Depth (0 to 1) | rsqgd/profiles.zs:151, rsqgd/handler.zs:135 (+2) | - |
| `rsqgd_c_liquid` | nosave int | 0 | Custom Liquids | rsqgd/profiles.zs:152, rsqgd/handler.zs:136 (+2) | - |
| `rsqgd_budget` | nosave int | 128 | Rooms per Tic (32 to 1024) | rsqgd/handler.zs:111 | - |
| `rsqgd_liq_lights` | nosave int | 0 | Lights Over Pools (0 to 8) | rsqgd/things.zs:232 (+2) | - |
| `rsqgd_item_lights` | nosave int | 0 | Lights on Items (0 to 12) | rsqgd/things.zs:232 (+2) | - |
| `rsqgd_light_style` | nosave int | 1 | Light Style | rsqgd/things.zs:232 (+3) | - |
| `rsqgd_ddz_lite_once` | nosave bool | false | none | rsqgd/handler.zs:241 | - |
| `rsqgd_ddz_mode_saved` | nosave int | -9999 | none | rsqgd/handler.zs:963, rsqgd/react.zs:76 (+2) | - |
| `rsqgd_ddz_saved` | nosave int | -9999 | none | rsqgd/react.zs:139 (+2) | - |
| `rsqgd_debug` | user int | 0 | Debug Log | rsqgd/variety.zs:514, rsqgd/mayhem.zs:42 (+1), rsqgd/handler.zs:309 (+6), 1 more files | SlowMo |
| `rsqgd_variety` | nosave int | 1 | Variety | rsqgd/variety.zs:48 (+1), rsqgd/menu.zs:184, rsqgd/handler.zs:138 (+1) | - |
| `rsqgd_roomcol` | nosave int | 0 | Room Colors | rsqgd/variety.zs:59, rsqgd/handler.zs:138 | - |
| `rsqgd_harmony` | nosave int | 0 | Color Harmony | rsqgd/variety.zs:59, rsqgd/handler.zs:138 | - |
| `rsqgd_drift` | nosave bool | false | Ambient Drift | rsqgd/variety.zs:59, rsqgd/handler.zs:138 | - |
| `rsqgd_drift_min` | nosave int | 6 | Drift Minutes (1 to 30) | rsqgd/variety.zs:49 | - |
| `rsqgd_drift_range` | nosave int | 90 | Drift Range (30 to 360) | rsqgd/variety.zs:50 | - |
| `rsqgd_mixpulse` | nosave bool | false | Mixed Pulses | rsqgd/variety.zs:60, rsqgd/handler.zs:138 | - |
| `rsqgd_skytint` | nosave bool | false | Sky Tint | rsqgd/variety.zs:60, rsqgd/handler.zs:138 | - |
| `rsqne_neon` | nosave bool | true | Neon Walls | rsqne/handler.zs:74 | Droplets, Global Style, Gore |
| `rsqne_liquids` | nosave bool | false | Living Liquids | rsqne/handler.zs:75 (+1) | - |
| `rsqne_cfgver` | nosave int | 0 | none | rsqne/handler.zs:167 | - |
| `rsqne_blast` | nosave bool | true | Explosions | rsqne/handler.zs:80 | - |
| `rsqne_down` | nosave bool | true | DOWN Pain Red | rsqne/handler.zs:81 | - |
| `rsqne_splash` | nosave bool | true | Splash Flares | rsqne/handler.zs:77 | - |
| `rsqne_muzzle` | nosave bool | true | Muzzle Pulse | rsqne/handler.zs:78 | - |
| `rsqne_boss` | nosave bool | true | Boss Heartbeat | rsqne/handler.zs:76 | - |
| `rsqne_variety` | nosave bool | false | Liquid Variety | rsqne/handler.zs:83 (+1) | - |
| `rsqne_sheen` | nosave bool | true | Liquid Sheen | rsqne/handler.zs:84 | - |
| `rsqne_showcase` | nosave bool | false | Showcase | rsqne/handler.zs:82 | - |
| `rsqne_roomglow` | nosave bool | true | Monsters Take the Glow | MAPINFO.txt:3, rsqne/roomglow.zs:13 (+1) | - |

The four darkness-saving values (`rsqgd_ddz_saved`, `rsqgd_ddz_mode_saved`, `rsqgd_ddz_lite_once`, `rsqne_cfgver`) and `rstl_cfgver` are bookkeeping, not choices. Their meaning must survive a rebuild, or a player whose game was quit in a boss fight keeps a dark map (rsqgd/react.zs:180-199).

## 4. What others rely on

**Texture Lights' service, `RSTL_Service`** (rstl/service.zs:18-73). Asked by name; none of these need the mod to be loaded.

| Request | Who asks | What it does |
|---|---|---|
| `torch.ready`, `torch.beam`, `torch.beam.off`, `torch.flare`, `torch.flare.off` | FlashFlare (FlashFlare/zscript/rsqff/field.zs:52-101) | The flashlight and flares. The beam arrives as one text of 11, 17 or 20 numbers, every tic |
| `light` | Ballistics (Ballistics/zscript/rsqbl/room.zs:256) | A light at a place for a few tics |
| `lamp.shot` | Ballistics (Ballistics/zscript/rsqbl/room.zs:353) | A round landed: put out the lamp there |
| `smoke` | Ballistics | Smoke at a place |
| `lamps.sig`, `sector.colour`, `enabled` | Glow In The Dark (rsqgd/handler.zs:386-405) | A room's lamp color |
| `wave`, `power.out`, `power.on` | nobody in this repo today | The wave ring, the power cut |

Ballistics also paints its bullet marks straight into the right half of the picture `RSTLRML`, and finds the lighting by the class name `RSTL_Handler` (Ballistics/zscript/rsqbl/marks.zs:112-137). **Keep that class name, that picture's name and size, and the mark's code.** Environment's sky shader reads the numbers picture `RSTLHDR`, places 9 to 16.

**Glow In The Dark's service, `RSQGD_Service`** (rsqgd/service.zs:32-110).

| Request | Who asks |
|---|---|
| `event.wave`, `event.flare`, `event.tint` | Miniboss, Controls, Environment, Melee |
| `event.dark`, `event.reroll` | Miniboss (Miniboss/zscript/rsqmb/bossfight.zs:1238, Miniboss/zscript/rsqmb/fight.zs:124) |
| `event.lifeflash` | Score (Score/zscript/rsscore/handler.zs:1252) |
| `event.mayhem`, `event.mayhem.stop` | Tactical Rig (TacticalRig/zscript/rsqtr/smoke80.zs:238-247) |
| `ddz.original` | SlowMo (SlowMo/zscript/rsqsm/downlook.zs:288) |
| `lights.fake` | the shared `fakelight.zs` in many mods. **Not answered here** (section 7, fault 1) |

**What it asks of others**, all by name, and what happens without them: Environment (no daylight, sun, weather, haze or night), Ballistics (no marks), FlashFlare (it draws its own beam and flares as before), Miniboss (no boss tint or heartbeat), SlowMo (no drain, no DOWN red), Score (no combo glow or life flash), Gun Bonsai (no level wave), Monsters (no tier color). Nothing breaks when one is missing.

**Class names in savegames.** `RSTL_Handler`, `RSQGD_Handler`, `RSQGD_DDZ_Handler`, `RSQNE_Handler`, `RSQNE_RoomGlow` are level handlers, saved with every game. A save that names a missing class does not load (survey 23_SAVEGAMES.md section 1). Merging handlers therefore needs empty stand-ins under the old names, or one announced break of old saves. `RSTL_Bar`, `RSTL_DarkMarker`, `RSTL_SheetF`, `RSTL_SheetW`, the dead-lamp pieces, `RSQNE_Ring` and `RSQNE_Beam` are saved too when they exist.

## 5. What runs when

| When | What | Where | Mark |
|---|---|---|---|
| Every pixel, both eyes | The field shader, on every wall, floor, thing and hand | field.glsl:1674-1692 | **The big one.** See section 8, steps 1 and 2 |
| Every tic (screen side) | 40-odd numbers worked out and compared, painted when changed | rstl/field.zs HeaderPaint, called at rstl/field.zs:387 | Mostly right already |
| Every tic (screen side) | Rings, moving lights, power, shafts, bodies, smoke: about 30 small paints, **changed or not** | rstl/field.zs:449-557 | Paint on change: 0 in a quiet room |
| Every tic (screen side) | Every light picture in the map looked through, twice; the glow of every room near you read and compared | rstl/field.zs:561-600 | Only when you cross into another 512 cell or something was reworked |
| Every tic | Every light picture looked through for one still to do | rstl/field.zs:61-74 | Stop when nothing is left to do |
| Every tic | 49 + 49 lookups for a cell with no room light or glow yet | rstl/rooms.zs:300-319, rstl/glow.zs:311-330 | Only when you change cell |
| Every tic | **Every room in the map**: is its sprite color still mine? | rstl/dark.zs:92-127 | Gone with one owner of that color |
| Every tic | A quarter of all rooms: the monster tint from the glow | rsqne/roomglow.zs:52-68 | When that room's glow changes |
| Every tic | Glow: up to 85 rooms near you and 8 or more elsewhere, two planes each | rsqgd/handler.zs:734-776 | Runs always at the defaults: Variety 1 gives some rooms a pulse. Step 2 |
| Every tic | Slow color drift: 2 to 48 rooms turned and written | rsqgd/variety.zs:455-476 | Step 2 |
| Every tic | DarkDoomZ writes ten settings into a text and compares it | rsqgd/ddz.zs:66-80 | On a setting change |
| Every 3 tics | Every liquid room, breathing | rsqgd/handler.zs:755 | Step 2 |
| Every 4 tics | Shafts: every opening to the sky (up to 96), 6 rays each when the sun faces it | rstl/air.zs:146-183 | When the sun or that opening moved |
| Every 4 tics | Locked doors and exits repainted | rsqgd/things.zs:112-126 | Fine; few lines |
| Every 4 / 8 / 10 tics | SlowMo, Score, boss and Bonsai asked | rsqgd/handler.zs:724-725, rsqne/handler.zs:228-229 | Two halves ask the same questions |
| Every second | 45 settings looked at | rsqgd/handler.zs:128-156 | On a setting change |
| Every second | Which rooms are near you: every room measured | rsqgd/handler.zs:695-707 | Your own list of 2026-11-27, row 23. When you change cell |
| Every second | The top menu's rows read by name | rstl/guard.zs:35-48 | Once, when the menu opens |
| Every 2 seconds | Every object in the map: is it a lamp? | rstl/things.zs:47-95 | Lamps announce themselves when they appear |
| Every shot | A list as long as the map's room count, made and filled | rsqne/handler.zs:272-302 | Keep one list and stamp it |
| Every spawned object | Three handlers look at it | rstl/field.zs:76, rsqgd/things.zs:182, rsqne/handler.zs:463 | One |
| Every blast | Two handlers work out the same blast | rstl/events.zs:52-70, rsqne/handler.zs:433-444 | One |
| Walking into new ground | Up to 8,000 sums a tic for glow and edges, 2,500 for room light, 1,000 for lamps | rstl/glow.zs:30, rstl/rooms.zs:38, rstl/sheets.zs:21 | Step 6 |

**What was measured** (by earlier lanes; nothing was timed for this report)

- The field: about 4 of the graphics card's 11 ms in a frozen fight (structure lane handoff).
- Reads a pixel after that lane's work: walls 65 to 114 (were 85 to 155), floors and ceilings 75 to 102 (were 88 to 124); 5,062,000 pixels compared, none different (`TextureLights/FIELD_HANDOFF.md`, last section).
- Scripts, both mods: 2.6% of the game's logic time (code read handoff section 4).
- One early build with your load order: 0.64 ms a tic on the rig (`TextureLights/FIELD_HANDOFF.md:144`).
- The drift and pulses: about 0.1 ms a tic on MAP14 (rsqgd/variety.zs:454).
- Shadows: about 2.5 ms a frame at headset size on a 3080 Ti (field handoff).
- Start: 20 to 23 s without, 27 s with the field packs on the rig; the texture lists are about half of what is added (field handoff).

## 6. Against the engine

**Does it right**

- One set of number pictures read by every surface, in place of hundreds of engine lights. The engine drops lights past 17 of one kind on a surface (survey 16_RENDERING_WORLD.md section 8.3); this has no such limit.
- Changed canvases are drawn once a frame before both eyes (`hw_entrypoint.cpp:376-389`), so the light is painted once, not per eye.
- A pixel that will be thrown away does no light work (field.glsl:1681-1686).
- Work is cut into slices with a budget a tic, and each class name is judged once (rstl/things.zs:17-23, rsqgd/things.zs:163-180).
- "No ledge near" is written down once so the pixel need not look (rstl/glow.zs:68-122). The cost rulebook quotes it as the pattern to copy.

**Does by hand what the engine does**

- **Settings.** The engine calls a handler when a setting changes, if CVARINFO names it (`d_main.cpp:1718`, survey 24_CVARS.md section 7). Three places here look again and again instead: 45 settings a second, ten a tic as a text, and eleven switches a tic.
- **Finding lamps that are objects.** `WorldThingSpawned` already hands every object over once; the walk through all objects every 2 seconds is not needed for new ones, only for lamps that die.

**Fights the engine**

- Two handlers and one extra object write the same room color. `RSTL_DarkMarker` exists only to run after the other handlers each tic, so the shader can tell "white because nothing was written" from "white" (rstl/dark.zs:63-67, rstl/dark.zs:89).
- The glow is written into the engine's room, then read back from the engine by the other half and painted into a picture (rstl/field.zs:591-597), then the shader takes the engine's own band away again and draws a blended one (field.glsl:358-372, field.glsl:438-450). The room's color makes three trips.
- Colors carry code. The Neon part writes switches into the rooms' additive color as numbers 0 to 15 (rsqne/handler.zs:90-106). It works, but a map with its own additive colors loses the neon there (rsqne/handler.zs:184-189).

## 7. Faults found

Not fixed; this lane only reads.

1. **"Fake Lights" is never answered.** The old Glow In The Dark answered `lights.fake` (`GlowInTheDark/zscript/rsqgd/service.zs:38`) from a setting. This one's service has no such request and falls through to -1 (rsqgd/service.zs:34-51), and the setting is gone from its CVARINFO. The shared `fakelight.zs` in the other mods asks it (Miniboss/zscript/rsqmb/fakelight.zs:39). They always get "no", so they always use real engine lights.
2. **`power.out` without a boss ends at once.** It marks the cut as a boss's (rstl/service.zs:61) even when no boss was named, and the next tic sees "no boss alive" and brings the power back (rstl/director.zs:67). Nobody calls it today.
3. **The emergency red is still worked out**, always to zero, and painted every tic (rstl/field.zs:474-479). You had it removed.
4. **Two dead pictures are still handed to every monster, item and hand.** `RSTLFLZ` is made and cleared but never filled: the heights moved into another picture (rstl/field.zs:382, rstl/field.zs:646). `RSTLSKY` is not touched by any script. The thing and skin entries still name both (GLDEFS.rstlballistics:5, `tools/field/build_things.py:45`), and the shader source reads neither (field.glsl:122). They use up two of the few picture places a material has.
5. **`rsqgd/react.zs:204-219` finds SlowMo's service twice in one call**, and the boss, Bonsai and Score services are looked up by name each time they are asked. Small, but every 4 to 10 tics.
6. **Reading the lamp tables on every map.** `RSTLDEFS` and every pack's `LTEXDEFS` are read and cut into words again on every map and every load (rstl/core.zs:60-145, rstl/core.zs:197). They cannot change while the game runs.
7. **Beacons still ship** (150 lines, two pictures, two classes) though the switch that starts them is fixed at off (rsqne/handler.zs:79, rsqne/beacons.zs:1-150).
8. **Six "my look" settings** are written by the look presets only; nothing else reads them. Not a fault, but do not mistake them for unused.
9. **A loaded savegame undoes your Texture Lights choices.** 24 settings, the main switch among them, are still the `server` kind (`TextureLights/CVARINFO.txt:3-46`), which a saved game carries and puts back. The rest of the series left that kind on 2026-12-07 for this reason (`Whip/CVARINFO.txt:4-7`). Making them `nosave` ends it; they start once from their defaults.

## 8. How to rebuild it

**The shape.** One mod, one source folder, one level handler, one owner for every room color. The screen side owns the pictures. The scripts say what changed; they never look for changes. The shader does everything that only depends on time.

**Room table instead of room glow.** Today a room's color is a moving value the script rewrites. In the rebuild each room has a fixed row painted once per look: floor color, ceiling color, height, pulse shape, speed, depth and phase. A second row of "now" numbers holds what is the same for the whole map: drift angle, boss tint and strength, slow-motion drain, DOWN, combo, life flash, the wave's center and radius. The shader mixes them. A few rooms with a flare or a held-key door get a short list of their own.

**Steps, best gain first**

| # | Step | Gain | Measured or expected | Look |
|---|---|---|---|---|
| 1 | **One "what is on" word.** The script knows whether any flash, ring, beam, flare, cloud, shaft, haze, wetness, wireframe or power cut exists. Paint those as bits in the marker's own place, and read it once in `RF_Begin`. The shader then skips `RF_Moving` (4 reads), `RF_Rings` (3), `RF_Torch` (1), `RF_Power` and `RF_Out` (2), `RF_Smoke`, `RF_Dust`, `RF_Haze`, `RF_Blackout` (1 each) and the darkness switches (1) | About 15 reads fewer on a quiet pixel, of 65 to 114 | Expected, counted from field.glsl:68-86, field.glsl:180-224, field.glsl:1612-1692. These reads hit the same few places for every pixel, so each is cheaper than a normal one: time it with the costrig before believing it | Same |
| 2 | **The room table above.** Pulses, breathing, drift, tint, DOWN, wave, combo and life flash move into the shader | The glow's every-tic room loop, the drift, the liquids' breathing, `BuildNear`, and up to three paints per changed room all go | Expected. The part measured so far is 0.1 ms a tic on MAP14 for drift and pulses alone | Same formulas, moved (rsqgd/variety.zs:327-383). Pulses would run at headset rate, a little smoother than today's 35 a second. Compare with the exact test in `tools/costrig/` |
| 3 | **One owner of the sprite color**: the same row gives monsters their tint in the thing shader, and says "under the sky" | `RSTL_DarkMarker` and `RSQNE_RoomGlow` go: every room every tic, plus a quarter of them again | Expected | Same, but things without the thing shader (other mods' models) must keep the written color: keep writing it when a room's look changes, not every tic |
| 4 | **Shafts on change.** Keep each opening's answer; ask again only when the sun has moved 4 degrees or the opening moved. The same six rays are already asked once in `WinSun` for the sun patch (rstl/windows.zs:550-568): share the answer | Up to 576 rays every 4 tics go to nearly none | Expected; the heaviest single burst in the scripts on an open map with sun | Same. A door that opens is watched already (rstl/windows.zs:408-420) |
| 5 | **Paint on change**: the ring, light, shaft, body, smoke and power places keep their last values, as the header already does | About 30 paints a tic in a quiet room go to 0, and the numbers picture is not redrawn at all on those frames | Expected; each paint is one draw into the picture (rstl/paint.zs:39) | Same |
| 6 | **Sort lines, corners and room edges into 512 cells once per map.** Each glow cell walks every line and every corner of the map (rstl/glow.zs:372-398, rstl/glow.zs:487-516, rstl/glow.zs:522-532), each room cell every edge (rstl/rooms.zs:344-350) | Walking into new ground on a big map works out its cells in fewer tics | Expected | Same, sooner |
| 7 | **The texture lists.** One list per texture pack, each in its own small pack or filter, made by the tool that makes them now | 22,727 of the 23,000-odd entries are for packs. The lists were about half of what the field adds to the start | Expected share from the measured start times | Your call 2 |
| 8 | **One event watcher** for shots, rockets, blasts, barrels and deaths, which then tells light, neon, smoke and glow | Two of three looks at every spawned object, one of two blast searches, one of two shot watchers | Expected | Same |
| 9 | **Settings by the engine's hook**, not by looking | 45 a second, a ten-number text a tic, eleven switches a tic | Expected; small | Same |
| 10 | **Tables read once a session** in a session handler; tests, the old light sheets, beacons and the empty picture taken out | Shorter map starts; less code | Expected | Your calls 1, 3, 5 |
| 11 | **Rebuild, do not save.** The painted runs of every light picture are saved with the game (rstl/sheets.zs:24-38), yet the glow and room pictures are rebuilt after a load without anyone noticing. Save only what cannot be worked out again: which lamps were shot | Smaller, quicker saves | Expected | The lamp light fades in during the first seconds after a load, as on a new map |

**Order.** Do 1 and 5 first: small, safe, and both can be proven by the exact picture test. Then 4, 6 and 8 in the scripts. Then 2 and 3 together; they are the real rebuild. 7 and 10 any time.

**Risks**

- A material may bring only 8 pictures of its own; the world materials are full. On things, taking the two dead pictures out (fault 4) frees two. The room table fits in `RSTLHDR`, whose rows 4 to 249 already hold three numbers a room for 20,992 rooms (rstl/field.zs:590-597); a fourth and fifth number a room halve that.
- The shader's own clock does not stop with the game's. Paint the game's clock into the "now" row instead, or pulses run on while time is frozen.
- `FieldAsk` decides whether the light is on by finding the word `RF_Field` in a shader file (rstl/field.zs:36-46). Rename that and everything goes dark, or runs fast for the wrong reason. It has happened once.
- Both lighting packs of one build belong together (`TextureLights/FIELD_HANDOFF.md:1285`).
- Handlers and objects in old saves: see section 4.

**Start-up weight**

| | Texture Lights | Glow In The Dark |
|---|---|---|
| Script lines (with shared menu files) | 7,427 | 6,171 |
| Classes | 28 | 50 |
| Texture entries (GLDEFS blocks) | 531 shared + 22,727 for packs + 294 Doom + 211 Doom II, and 764 + 617 for things | 235 Doom II, 54 Doom |
| Pictures | 143, 0.25 MB | 4 |
| Other files | 355 (350 are music beat tracks, 3.8 MB in the pack) | 6 |
| Models, sounds | 1, 1 | 0, 0 |
| Canvases | 7 large in use, 2 dead (fault 4), 40 small for the old way | none |

Counted from the source folders; the merged pack folds the world entries of both into one list.

**What a rebuild must not lose**

- The exact look, neon joints and all. Three days of your pictures and notes went into them; every one is a comment beside the line it fixed in `field.glsl` and `rstl/glow.zs`. Carry the comments over.
- The order in which a blast, a kill and a shot are told apart: one blast once; invisible measuring shots never light; a boss never cuts the power.
- Doors: light is worked out with doors taken as open, and the door's opening is one number the shader reads (rstl/windows.zs:105-126). That is why doors cost nothing.
- Sequences own the glow: Shuffle, Randomize and the drift stand down during a boss tint, DOWN, a life flash or the cigarette (rsqgd/handler.zs:337-342).
- The kept-dark repair after a quit in a boss fight (rsqgd/react.zs:180-199).
- Every request name in section 4, and the bullet-mark code Ballistics writes.
- No Stencil or shaded styles in the lighting's own objects: they turned Brutal Doom's voxels into gray blocks (rstl/frames.zs:26-32).

## 9. Not known, and the one test

- How the card's 4 ms divides between neon, room light, sky, field and switches. The built-in Frame Rate Test measures exactly this in the headset, but no result from your PC is written down.
- What the scripts of these two mods cost today in a quiet room and in a fight, after the structure lane's changes.
- How much of the start is texture packs you do not load.
- Whether music beats match by ear for your recorded songs.

**The one test:** stand still in a neon room on your PC, headset on, and run Frame Rate Test once, then once more in a big fight. It prints what each part costs. That settles whether step 1 or step 2 goes first.

## 10. Parked for 3.0 on REMA (online play)

Not for now. Glow In The Dark's look settings are `nosave`, so two players can see different colors; DarkDoomZ changes the map's real light level from those settings (rsqgd/ddz.zs:114-165), and light level can matter to game rules. The network name `UpdateLights` (rsqgd/ddz.zs:79) is sent by every machine at least once a second. The seed is drawn from the shared random list, which is right.
