# RENDER: what is drawn and loaded in RSQ Arcade Systems (read 2026-12-24)

**Summary**
1. MODELDEF, GLDEFS, TEXTURES, the maps and the 12 shaders are clean: 408 blocks, 0 missing files, 0 frames past a model's end, 0 bad sides. No CRASH found.
2. The two things that matter are the number of draw calls in the break room (about 1,500 to 1,800 things an eye, most of them one-line sprites on the boards and holograms) and the texture memory (816 MB for the furniture of the three areas, up to 1,009 MB with every car, card and marine).
3. The engine has no culling of its own for models: a thing is drawn when any corner of its sector is in the view cone. Our rooms are one sector each, so 1.4 to 5 times the triangles he can see are drawn, through walls too.
4. Nothing of ours is loaded with the map. Every picture is decoded and sent up the first time it is in view, again on every visit: about 1 second of decoding alone for the bar and lounge on this machine.
5. One real visible bug: the window's light on the lounge floor goes out when he turns his head. While a fight or betting is on, the two arena screens can cost more than both his eyes.

"Large" and "good" in the savings table are my judgement from the counts. All counts are from offline scripts (`/home/claude/audit/tmp_render/`), not from a run. No milliseconds were measured.
The census uses an approximate crowd, 500 board pieces and two holograms of 265 walls + 100 marks (the rig's logs show 314 to 578, 70 to 449 and 32 to 129). View cone taken as 60 degrees each side, looking level. **Looking down or up more than 46 degrees makes the engine draw all round** (hw_drawinfo.cpp:402).

**Read in full:** all 12 shaders, TEXTURES.*, ANIMDEFS.*, GLDEFS.*, MODELDEF.* (also parsed whole by script), hologram.zs, roomart.zs, handboard.zs, halls.zs, dark.zs, poster.zs, routemap.zs, build.sh, MAPINFO.txt; the TEXTMAPs of RSQAR00, RSQAMB and TITLEMAP by script (RSQAR01 to 12 have the same text, by hash).
**Read in part** (what they put up, flags, frames): window.zs, lounge.zs, toys.zs, arena.zs, bar.zs, bowling.zs, skiball.zs, stone.zs, clutter.zs, smoke.zs, order.zs, fan.zs, memcard.zs, ambush.zs. Script logic there is other readers' work.

## Budget: what the engine draws now, for ONE eye (twice this a frame)

| Where he stands, looking | Things | Triangles | Draws of things | Wall + flat draws | Triangles he could really see |
|---|---|---|---|---|---|
| Break room, north (cards, holograms) | 1,519 | 188k | 1,525 | 397 | 63k |
| Break room, east (bar room door) | 1,807 | 556k | 1,828 | 367 | 218k |
| Break room, south | 274 | 191k | 280 | 324 | 42k |
| At the posters, his back to them | 1,799 | 604k | 1,819 | 631 | 429k |
| Bar room door, east | 565 | 594k | 584 | 869 | 392k |
| Bar stool, north (+ the two screens, RENDER-4) | 236 | 234k | 247 | 47 | 131k |
| Bar, west | 1,749 | 422k | 1,766 | 294 | 227k |
| Pool, west | 1,332 | 417k | 1,349 | 430 | 268k |
| Lounge, at the window | 139 | 279k | 141 | 290 | 83k |
| Lounge, west | 1,403 | 608k | 1,426 | 589 | 330k |
| Bowling, down the lanes | 120 | 191k | 141 | 79 | 60k |
| Bowling, south | 380 | 377k | 398 | 349 | 106k |
| Ski ball | 23 | 37k | 23 | 16 | 7k |
| Anywhere central, looking down over 46 degrees | about 1,800 to 2,070 | 570k to 860k | 1,600 to 2,100 | | |

**Who sees into whom:** from the break room looking east, the whole bar (150k), the pool, and 31 lounge pieces (187k) are processed. From the pool, the bar's west side and the lounge looking west, both holograms (736 sprites) and the poster wall are. Bowling sees the bar and pool only when he looks south. Ski ball and the lanes are well shut off.

| Memory (RGBA8 with mips, the engine's only format, gl_hwtexture.cpp:83) | MB on the card |
|---|---|
| Break room machines | 104 |
| Bar, pool, lounge | 554 |
| Bowling and ski ball | 159 |
| Everything under models/rsqas (cars, cards, marines, clutter too) | 1,009 |
| Boards, halls, radio, arena, bestiary pictures if all are seen | about 150 more |

Pack: 82.9 MB (models 53.7, music and sounds 6.6, title 5.6, halls 3.5; the 13 maps 0.8 packed).

## Savings, best first

| # | What | Saves (one eye) | PC VR | Quest | Effort |
|---|---|---|---|---|---|
| 1 | Half-size skins and glows (RENDER-2) | 512 MB, 20 MB of pack, about 3/4 of the skins' decoding | freezes shorter | large | S |
| 2 | Card drawings painted on canvases (RENDER-1) | 142 to 334 draws | good | large | M |
| 3 | Boards hidden from the pool and lounge (RENDER-6) | about 930 draws there | good | large | S |
| 4 | Arena cameras kept on the north side (RENDER-4) | per screen: 373k triangles, 600 draws (mean) | **best for the bar** | large | S |
| 5 | Floors cut into squares (RENDER-5) | 25 to 65 % of the triangles in most views | good | large | M |
| 6 | Lighter meshes (RENDER-9) | about half of what is left | small | large | M |
| 7 | Load with the map (RENDER-3) | the freeze on first sight | **felt** | **felt** | S |
| 8 | Only the cars the glass shows (RENDER-8) | 16k to 49k triangles, up to 40 draws | small | good | S |
| 9 | Back faces culled (RENDER-10) | up to half of the furniture's shaded dots | small | good | S |
| 10 | Holograms at 160 walls, not 300 (RENDER-1) | about 200 draws | small | good | S |

---

### RENDER-1: the break room's boards and holograms are about 1,300 separate draw calls for each eye
- Severity: MEDIUM on PC, HIGH on Quest
- Kind: optimization
- Where: roomart.zs:Drawing (RSQAS_Plan.Draw into `glyphs`), roomart.zs WorldTick (`Build(..., 300)` twice, 460 alone), hologram.zs:Walls, Things
- What happens: every line of a map's drawing, every letter, every hologram wall and light is an actor. The rig's logs: "room art: 490 pieces, 304 of them the drawings", "523 lines drawn as 367 walls, 109 lights". Two holograms and the cards are about 1,240 sprites, plus the posters' 120.
- Proof: the engine batches nothing: each sprite is one `state.Draw(DT_TriangleStrip, vertexindex, 4)` (hw_sprites.cpp:297); all go to the sorted translucent list (hw_drawlistadd.cpp AddSprite). `Rest()` takes them off the thinkers, so they cost no tics, but they are still drawn. Looking north: 1,525 things + 397 walls and flats, twice: about 3,850 draws a frame.
- Fix: (a) paint the two card drawings into canvases, as poster.zs already does for fifteen posters (RSQAS_PosterInk): 142 to 334 sprites become 2. (b) `most` 300 to 160 a hologram. (c) the cards' fixed words into the same canvas. The handoff already names (a) as the first to go. Effort M; (b) alone S.
- Sure: counts PROVEN (logs + code). What it is worth in ms: NEEDS A RUN (`stat rendertimes` facing the cards, then with `rsqas` boards hidden).

### RENDER-2: once he has walked through all the rooms, 0.8 to 1 GB of our pictures sit on the card
- Severity: LOW on his PC (12 GB card), HIGH on Quest
- Kind: optimization
- Where: models/rsqas: 24 skins of 2048 x 2048 and one of 2048 x 1536 (21.3 MB each with mips), 29 glow and spill pictures of 1024 x 1024 (5.3 MB each)
- What happens: bar, pool and lounge alone are 554 MB. Many skins are far finer than they can be seen: side table 40 dots a map unit (0.75 mm), lava lamp 33, stool 32, register 28, well 24, arc 23, chair 20, while crane, hockey and pool look right at 8 to 10.
- Proof: `tmp_render/textures.py`, `density.py`. The engine always sends `GL_RGBA8` and makes mips (gl_hwtexture.cpp:83, :163, :174); a glow and a spill are two more textures bound with every skin.
- Fix: one line in `forge/slim.py`: save every 2048 skin at 1024 and every 1024 glow and spill at 512. Saves 396 + 116 = **512 MB** and 19.6 MB of the pack. If he wants to keep the large flat ones sharp, halve only the 13 finest (booth, stool, register, chair, side, snake, cactus, lava, arc, arc_off, arcade, well, monstera): 208 MB. UVs do not change. Effort S.
- Also: `poolkit2.jpg` with its glow and spill is 28 MB for his own cue, which uses 1 % of it; its glow and spill are byte for byte poolkit's. Point GLDEFS at poolkit's (saves 6.6 MB) and cut the skin to the cue's strip. `ski0/1/2.jpg` and their glows are the same file three times (13 MB).
- Sure: sizes PROVEN. That a Quest runs out of memory: NEEDS A RUN there.

### RENDER-3: nothing of ours is loaded with the map, so the picture stops when he first looks at the bar, on every visit
- Severity: MEDIUM
- Kind: bug / optimization
- Where: MAPINFO.txt (no `PrecacheClasses` or `PrecacheTextures` in RSQAR00 to 12 or RSQAMB); toys.zs `if (level.maptime >= 6) Lay()`
- What happens: the engine precaches while the map is set up, from the actors that stand in it then. Ours are put up six tics later. So each skin, glow and spill is decoded and uploaded in the middle of the frame that first draws it. Turning east from the stand brings most of the bar room's pictures in one frame. The same step also throws away all textures and vertex buffers the new map does not name, so it happens again after every route map.
- Proof: PrecacheLevel walks `GetThinkerIterator<AActor>` (p_setup.cpp:154-171, called at :580, before WorldLoaded at g_level.cpp:1525); `CleanUnused` and `DestroyVertexBuffer` for the rest (hw_precache.cpp:211, :266); upload on first bind (gl_hwtexture.cpp BindOrCreate). Decoding with the engine's own stb_image here (2.1 GHz Xeon): the 27 bar and lounge JPGs 796 ms, bar.jpg alone 51 ms. PNGs, upload and mips come on top.
- Fix: in each room's MAPINFO block, `PrecacheClasses` with the furniture classes, and `PrecacheTextures` for skins that only a frame set by script shows (tubes, tier lamps, ski beds, poster sheets): a class's precache follows its states, and ours have only frame A. Do RENDER-2 first (the 25 big skins: 868 ms full size, 223 ms at half). Effort S.
- Sure: mechanism PROVEN; length of the freeze NEEDS A RUN (`vid_fps`, turn to the door).

### RENDER-4: while bets or a fight are on, the two screens over the bar can cost more than his own two eyes
- Severity: MEDIUM
- Kind: optimization
- Where: arena.zs RSQAS_ArenaSoul.Step (goal), RSQAS_ArenaScreens.Step and Feed; ANIMDEFS.txt RSQACM1, RSQACM2
- What happens: each screen in his view is a whole extra scene, drawn every frame. The arena's window is open to the bar, so a camera that looks north also draws the bar, lounge, break room and holograms. Camera places all round the ring: mean 373k triangles and 745 draws each, worst 791k and 1,894. His own eye on a stool: 234k and 247. The two are on from the bets' opening to the end of the cheer, most of the time he is at the bar.
- Proof: hw_entrypoint.cpp:395-403 (`UpdateAll` calls RenderViewpoint for each camera texture seen last frame); `bool on = live >= 1`; r_canvastexture.cpp:121-130 has no rate limit.
- Fix: keep both cameras north of the fighters, looking south (soul 0: `flank` chosen so that goal.y > mid.y; soul 1: let `turn` swing between 50 and 130 degrees instead of going round). Then every place gives about 151 draws and under 1k triangles, and the crowd is behind the fight. Effort S. (Do not try to pause a camera with SetCameraToTexture(null): it reads `viewpoint->Level`, r_canvastexture.cpp:108, and would crash.)
- Sure: PROVEN by code and counting; the look needs his eye.

### RENDER-5: a room is one sector, so everything in it is drawn as soon as a corner of its floor can be seen
- Severity: MEDIUM
- Kind: optimization
- Where: tools/arcade/mkroom.py, room_lounge.py: sectors 339 (bar room, 624 x 176), 621 (lanes), 618, 566, 567, 2, 10, 634 (the road, 7,500 long)
- What happens: from the stand looking east, 556k triangles are drawn and 218k could be seen; from the bowling room looking south 377k and 106k.
- Proof: RenderThings draws all of `sec->touching_renderthings` when the first subsector of the sector is reached (hw_bsp.cpp:602-640, called at :862); HWSprite::Process has a distance test (2,000 units) and no view or occlusion test for models.
- Fix: have the generators cut the big carpet sectors and the road into squares of about 96 (same heights, light and pictures, no new textures needed), and give large models a `RenderRadius` (bar 140, couch 40, lanes 300, see RENDER-7) so they do not vanish. Estimated by script, triangles an eye: stand east 556k to 313k, stand south 191k to 69k, lounge window 279k to 122k, lanes 191k to 81k, pool 376k to 232k. It adds some tens of flat draws. Effort M (every sector tag and `room.py check` must still hold).
- Sure: PROVEN mechanism; savings LIKELY (offline estimate).

### RENDER-6: both holograms, the cards and the posters are still drawn when he is at the pool or in the lounge
- Severity: MEDIUM
- Kind: optimization
- Where: roomart.zs WorldTick, handboard.zs Step, radio panel
- What happens: the way in and the open lounge line up, so looking west from the pool or lounge processes about 930 of these sprites; from the bar looking west about 1,400. Most are behind a wall or a few dots large.
- Proof: census rows "pool, west" (hologram 736, posters 120, radio 60) and "lounge, west". Hidden actors leave at the top of HWSprite::Process.
- Fix: when he is east of x 800, hide the holograms (`Away(true)` already exists), the cards, the posters and the radio; show them again west of x 780. One flag, written only when it changes. In the bar proper use a line test through the door as `RSQAS_WindowToy.Sees` does. Effort S.
- Sure: PROVEN

### RENDER-7: the window's light on the lounge floor goes out when he turns his head
- Severity: MEDIUM
- Kind: bug
- Where: window.zs:18 `RSQAS_WindowPane`, :115 `Put("RSQAS_WindowPane", (1448, 250, 0))`
- What happens: the light is one model whose middle is the round floor, but at dusk it lies up to 243 units west and 204 south of it. When the round floor is out of the view cone and the lit carpet is not, the whole light vanishes and comes back as he turns.
- Proof: glyph radius is 1 (handler.zs:23), so the model hangs in sector 572 only (P_CreateSecNodeList with RenderRadius(), p_secnodes.cpp:223-270; actor.h:1472). 436 standing places by 12 directions: gone while in sight in 252 views at dusk (135 of them from inside the lounge, e.g. (1165, 220) looking 270), 136 at dawn, 11 at night. The same, rarely, for the bar's west end from (505, 132) looking 150.
- Fix: `Default { RenderStyle "Add"; Alpha 0.5; RenderRadius 260; }` and `RenderRadius 140` on RSQAS_PropBar. Effort S.
- Sure: PROVEN by geometry and code

### RENDER-8: about two thirds of the cars drawn cannot be seen through the glass, and far ones appear out of nothing
- Severity: LOW
- Kind: optimization / bug
- Where: window.zs Place(), Sees(); road 7,500 long
- What happens: from the round floor about 13 cars are nearer than 2,000 units and drawn (65k triangles), 5 are in sight (24k); from the pool 11 drawn, 2 in sight. Each lit car is 4 draws. With the default sprite distance of 2,000 units, cars and masts pop in there with 14 to 27 % of their contrast left in the haze (exp(-density x 2000 / 64000), densities 62 to 42).
- Proof: hw_sprites.cpp:763-787; hw_renderstate.h:577; script counts over 30 random roads.
- Fix: in Place(), hide a car (and its three lights) when the line from his eye to it misses the glass by more than 60 units; the two lines of `Through()` do it. End the drive at 1,950 units from the window, or thicken the haze there. Effort S.
- Sure: PROVEN counts; the pop NEEDS A RUN to judge

### RENDER-9: the furniture has several times the triangles its size needs
- Severity: LOW on PC, MEDIUM on Quest
- Kind: optimization
- Where: models/rsqas
- What happens: all things together are 975k triangles. Per kind: 8 couches 94k (11,780 each), 9 chairs 73k (8,088), bar 42k, crane 39k, hockey 36k, 6 stools 36k, 5 booths 33k, 3 monsteras 29k, 4 snake plants 26k, 40 pins 24k, 4 arc lamps 20k. A coaster has 364, 27 lie about.
- Proof: `census.py`, `check_models.txt`
- Fix: `slim()` (clutter.py, dressing.py) already exists: couch and chair to 4k, bar 18k, crane, hockey 15k, stool 2.5k, booth 3k, coaster 100. The neon tubes and outlines are what must stay round. Roughly halves the totals above. Effort M.
- Sure: PROVEN counts

### RENDER-10: the insides of all furniture are drawn and shaded
- Severity: LOW
- Kind: optimization
- Where: MODELDEF.* (DONTCULLBACKFACES everywhere), forge/modeldef.py
- What happens: an opaque model is never back-face culled unless its block says so; the flag we write only matters for see-through ones. neon.fp (3 fetches, 6 sines) runs on far sides that are then painted over.
- Proof: hw_models.cpp:66: culls only with MDL_FORCECULLBACKFACES or a non-default style. bar, crane, hockey, pool, couch, chair, booth, stool, register, jukebox, lamps, plants, gold machines: no edge without a partner, wound the MD3 way (0 to 12 % of the area otherwise), so nothing of them is one-sided.
- Fix: write `FORCECULLBACKFACES` for those. Not for bowlhouse, the cars, lane pits, glasses, coats, posters. Effort S.
- Sure: LIKELY; one look in the engine settles the winding

### RENDER-11: the light on the lounge floor is a grid of 10,000 to 19,000 triangles
- Severity: LOW
- Kind: optimization
- Where: tools/arcade/highway.py, THE LIGHT ON THE LOUNGE'S FLOOR (N = 30, three panes); models/rsqas/road/light_*.md3
- What happens: dawn 11,628, morning 15,480, afternoon 18,060, dusk 10,506, night 19,140 triangles for three flat patches; corners not shared (38,280 where 11,693 do).
- Fix: join cells that lie on one floor height; keep small pieces only at the kerb. A few hundred triangles. Effort S.
- Sure: PROVEN

### RENDER-12: the halls' glow is written to 288 sectors every tic, wherever he is
- Severity: LOW
- Kind: optimization
- Where: halls.zs:81-107, :124
- What happens: 288 sectors x 4 native calls (two of them `SetGlowHeight` with a number that never changes) + 576 `Shade` calls: about 1,700 calls a tic, also when he sits in the lounge. Script is interpreted on Quest.
- Fix: set the heights once in Lay(); work out the color once a bay and hall (32, not 288); do nothing while he is east of x 460 except every eighth tic. If Glow In The Dark rewrites heights, keep them but only for halls in use. Effort S.
- Sure: PROVEN counts

### RENDER-13: models of one skin are cut into several surfaces, each a draw call
- Severity: LOW
- Kind: optimization
- Where: lanewall_left/right/over (6, 8, 6 surfaces), stool (2), register (4), crane_claw (4), marinelow and marinelowdg (15)
- Proof: one SetMaterial and DrawElements a surface (models_md3.cpp:353)
- Fix: join them when written. The lanes view drops 17 of 141 draws, the bar 9 of 40, GAME OVER's marine 14. Effort S.
- Sure: PROVEN

### RENDER-14: smoothstep is called with its edges turned round
- Severity: LOW
- Kind: bug
- Where: drink.fp:16, lane.fp:21, :35, :38 (two), well.fp:39, :50
- What happens: GLSL leaves the result undefined when the first edge is not the smaller. Most drivers give the wanted falling ramp; one that does not would lose the bubbles, the tubes' end, the reflection or the well's rings.
- Fix: `1.0 - smoothstep(small, large, x)`. Effort S.
- Sure: LIKELY harmless on his card; Quest NEEDS A RUN

### RENDER-15: ten of our shaders never say which way a surface faces
- Severity: LOW
- Kind: bug
- Where: neon, lane, laneball, lanewall, drink, well, tablegame, pokercard, pokerace, poster (ball and rainbow do, through SetMaterialProps)
- What happens: main.fp starts `material.Normal` at zero. With dynamic lights on, an attenuated light then gives nothing, and an ordinary one lights the far side as well. It hardly shows: every prop is +BRIGHT and gets no dynamic light (hw_sprites.cpp:567). Only a machine that is out of order (order.zs Dark1 clears bBright) is affected.
- Fix: `material.Normal = ApplyNormalMap(uv);` in each. Effort S.
- Sure: PROVEN by code

### RENDER-16: small memory: title pictures, noise
- Severity: LOW
- Kind: optimization
- Where: graphics/rsqas/title: RQTM00 to 47 (590 x 720), RQSCR00 to 15 (800 x 896)
- What happens: 122 MB (without mips) when the marine and the noise have each gone round once; one picture decoded at each new frame of the first round.
- Fix: the noise as one 256 x 256 picture drawn at random offsets saves 43 MB; the marine at 24 frames 39 MB. Effort S.
- Sure: PROVEN sizes

### RENDER-17: with dynamic lights on, up to 10 lights reach one dot of the bar's floor
- Severity: LOW
- Kind: optimization
- Where: the maps' 25 PointLights (9800); a light reaches twice its number (a_dynlight.h:226)
- What happens: mean 6.7 lights over the bar floor, 5.0 bowling lounge, 4.2 lounge, 0.7 break room. A floor is one sector, so each dot walks its whole list. None is attenuated or shadowed; the ring's (reach 380 to 480) also light the bar through the wall under the window. Off by default (`gl_lights` false, g_cvars.cpp:76), and shadow maps are off by default too.
- Fix: arg3 of the four arena lights down by a third; RENDER-5 shortens the lists as well. Effort S.
- Sure: PROVEN counts

## Checked and fine
- **MODELDEF:** 408 blocks, 169 classes: every class, model and skin exists; no frame past a model's end; no frame bound twice; surfaces and SurfaceSkins match; no model shipped unused. Only `ltube_red` (skin, glow, spill: 1 KB) is unused.
- **Frames set by script** (tubes, beds, tier lamps, sky, panes, cars, cards, register): in range of their blocks. States are `BAL1 A -1; Stop`, so no frame gliding runs on a -1 state. The lava wax and the marine glide on purpose.
- **GLDEFS:** every picture and shader exists; a missing glow or spill would be a start-up error, not a wrong look (gldefs.cpp:1849). 12 programs for 161 entries: the engine shares by shader and defines, so no long compile.
- **glowmask:** the vein, wheel and tired marks survive JPG and mips: classes at full, quarter and eighth size differ by at most a few percent.
- **Shader time:** the clock starts again with each map and after 2^24 ms (hw_entrypoint.cpp:325-331); no loss of precision after hours.
- **NaN:** lane.fp guards r.z, poster.fp l, rainbow.fp v; pow in laneball has max(..., 0); pokercard's height is at least 10; no normalize of zero.
- **Backends:** the rig loads the pack on GLSL ES 3.20 without a shader error. The GLES backend uses `300 es` or `330` with highp and has every name we use (texelFetch and textureLod too); only the hidden cvar `gles_force_glsl_v100` would break them.
- **Heaviest shaders** (well: 13 rings, 26 exp; tablegame: 13 branches) cover one small table each. neon.fp is what fills the view: 3 fetches, 6 sines, no branch. lane.fp: 1 fetch, 4 exp.
- **Maps:** RSQAR00, RSQAMB, TITLEMAP: all sectors closed, no line twice, no missing upper, lower or middle picture, no unknown name, no unused vertex, side or sector. The 87 and 40 "closed" sectors are the ribs. `room.py check`: nothing wrong. No line specials, 3D floors, portals or skyboxes; the outside is a plain sector and cannot be reached.
- **Nodes** are not in the wads: built at each load, for 2,680 lines. Small; `ZNODES` could be added if a load is slow.
- **Sounds:** every SNDINFO file exists, aliases included; loops are 1.7 to 2.2 MB each once unpacked.
- **renders/** (8.6 MB) is not in the pack.
