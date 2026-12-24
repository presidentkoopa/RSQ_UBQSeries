# CHECK OF LANE RENDER (read/render.md)
Everything was counted again with my own parsers (`/home/claude/audit/tmp_check_render/`: own.py, count.py, views.py, tex.py, dens.py, near.py, cut.py, more.py, arena.py, rest.py), and every engine claim was read in the source. Nothing was run in the game, no diff below has been compiled, and there are no milliseconds anywhere: counts only.

| Finding | Verdict | Severity | Reason |
|---|---|---|---|
| RENDER-1 | PARTLY | MEDIUM on PC, HIGH on Quest (needs a run) | Counts hold. (b), fewer hologram walls, is a visible loss and was not named as one |
| RENDER-2 | PARTLY, FIX WRONG | LOW on PC, HIGH on Quest | Sizes hold. "Finer than can be seen" is false for every piece he can walk up to; the slim.py line would do nothing; the bar must never be halved |
| RENDER-3 | CONFIRMED, FIX WRONG | MEDIUM | `PrecacheClasses` loads nothing for 163 of our 169 model classes |
| RENDER-4 | PARTLY | MEDIUM | Cost confirmed (373k a screen, the same mean). The fix works for camera 2, not for camera 1 |
| RENDER-5 | CONFIRMED, FIX ADJUSTED | MEDIUM | Squares of 96 would cut the road into 652 sectors |
| RENDER-6 | PARTLY, FIX WRONG | LOW | Drawn, yes; but he can SEE them: from the pool 93 % of the holograms are in plain sight |
| RENDER-7 | CONFIRMED | MEDIUM | Pane hangs in sector 572 only; three of the five places I tried lose it while it is in view |
| RENDER-8 | CONFIRMED | LOW | 13.5 cars drawn, 4.7 in sight at the window; 10.8 and 1.4 from the pool |
| RENDER-9 | CONFIRMED (counts) | LOW, MEDIUM on Quest | The fix changes how things look close up; a far mesh does not (X2) |
| RENDER-10 | CONFIRMED | LOW | 22 pieces: no open edge, all wound the same way |
| RENDER-11 | CONFIRMED | LOW | 10,506 to 19,140 triangles |
| RENDER-12 | CONFIRMED | LOW | I get 290 sectors, not 288 |
| RENDER-13 | CONFIRMED | LOW | 6, 8, 6, 2, 4, 4, 15, 15 surfaces |
| RENDER-14 | CONFIRMED | LOW | All seven lines are there |
| RENDER-15 | CONFIRMED | LOW | main.fp:864; only ball and rainbow set it |
| RENDER-16 | CONFIRMED | LOW | 77.8 + 43.8 MB |
| RENDER-17 | CONFIRMED | LOW | 25 lights; bar mean 6.8, most 10 |
| RENDER-X1 | NEW | MEDIUM | The arena's cameras go on drawing after he has left the bar room |
| RENDER-X2 | NEW | MEDIUM on Quest | Light meshes for far things only: more than half the triangles, nothing to see |
| RENDER-X3 | NEW | LOW | The cards are drawn from most of the lounge and seen from none of it |
| RENDER-X4 | NEW | NEEDS ONE LOOK | With the engine's default filter the 2048 skins have no small versions |
| RENDER-X5 | NEW | LOW | The bar, the largest thing there, has the coarsest skin |

No CRASH, and I found none of my own.

---
## The big numbers, again

**Triangles.** Parsed from the md3 files: 408 blocks, 169 classes; couch 11,780, chair 8,088, bar 41,950, crane 38,688, hockey 36,156, pool 16,602. The lounge's 46 pieces with wax and glass: 342,642. The same as the report to the triangle.

**What one eye is made to draw.** My own census. The report took a cone of 60 degrees each side; the engine's is wider (hw_drawinfo.cpp:406): 62 level in a 16:9 window, 76 when he looks 20 down; 70 and 85 if the picture is as tall as wide.

| Place | Report (60) | Mine at 60 | Mine at 70 | Really in sight |
|---|---|---|---|---|
| Break room, north | 188k / 1,525 draws | 187k / 1,507 | **560k / 1,770** | 64k |
| Break room, east | 556k / 1,828 | 556k / 1,769 | 562k / 1,770 | 235k |
| Break room, south | 191k / 280 | 190k / 272 | 190k / 272 | 30k |
| Posters, his back to them | 604k / 1,819 | 603k / 1,752 | 603k / 1,752 | 432k |
| Bar room door, east | 594k / 584 | 587k / 525 | 639k / 763 | 394k |
| Bar stool, north | 234k / 247 | 233k / 197 | 233k / 197 | 122k |
| Bar, west | 422k / 1,766 | 421k / 1,711 | 421k / 1,715 | 233k |
| Pool, west | 417k / 1,349 | 416k / 1,300 | 416k / 1,308 | 311k |
| Lounge window | 279k / 141 | 248k / 137 | 248k / 137 | 75k |
| Lounge, west | 608k / 1,426 | 608k / 1,377 | 608k / 1,377 | 378k |
| Bowling, lanes | 191k / 141 | 192k / 142 | 192k / 142 | 62k |
| Bowling, south | 377k / 398 | 377k / 338 | 377k / 338 | 89k |

So the report is right, but too kind to the first row: a slight nod of the head at the stand, facing the cards, brings the whole bar room in. (The road differs by the draw of cars.)

**Texture memory (MB).** The report's "always makes mips" is wrong. gl_hwtexture.cpp:172 makes them only if `TexFilter[gl_texture_filter].mipmapping`, and `gl_texture_filter` is 0 by default here (hw_cvars.cpp:124): nearest, no mips. RGBA8 and no compression are right: DDS pictures are unpacked too, and Quest gets 4 bytes a dot as well (gles_hwtexture.cpp).

| | without mips (default) | with mips |
|---|---|---|
| Break room | 79 | 106 |
| Bar | 101 | 134 |
| Pool | 71 | 95 |
| Lounge | 248 | 331 |
| Bowling and ski | 119 | 159 |
| All rooms | **619** | **825** |
| Everything in models/rsqas | 757 | 1,009 |

**Culling.** Confirmed: `RenderThings` (hw_bsp.cpp:602) takes everything in a sector once any part of it is reached. The only other tests before a thing is processed are a class's `DistanceCheck` cvar and the map section; then 2,000 units, invisible, `RenderRequired`. No occlusion, no box test. In stereo all of it is done twice (hw_entrypoint.cpp:146).

---
## THE TOP TEN, IN TWO LISTS
His standing order is the most detail. List A changes nothing he can see. List B costs something, and says what.

### A. FREE: looks the same
| # | What | Saves (one eye) | Files | Effort | Risk |
|---|---|---|---|---|---|
| A1 | Far meshes (X2) | break room north 560k to 234k, east 562k to 236k, bar room door 639k to 328k, lounge west 608k to 337k | tools/arcade/forge (new far.py), 21 md3, MODELDEF blocks, toys.zs | M | Low. A badly made one would show its change: keep it within 0.25 units of the full one |
| A2 | Floors cut into squares of 160 (RENDER-5) | break room east 562k to 313k and 1,770 to 929 draws, south 190k to 79k, window 248k to 120k, lanes 192k to 108k | mkroom.py, room_lounge.py, 13 wads; `RenderRadius` on big props | M | Medium: sector tags, `room.py check`, Glow In The Dark's per-sector lists |
| A3 | Cameras stop when he leaves the bar room (X1) | up to two hidden scenes a frame, 373k triangles each on average | arena.zs, 2 lines | S | None found |
| A4 | Skins loaded with the map (RENDER-3, corrected) | the freeze at first sight | MAPINFO.txt, 13 blocks | S | On Quest it takes the whole memory at once: do A8 first |
| A5 | Cars the glass cannot show (RENDER-8) | at the window about 9 of 13.5 cars: 46k triangles, up to 35 draws | window.zs, Place() | S | Low |
| A6 | The light on the lounge floor as flat pieces (RENDER-11) | 10k to 19k triangles | highway.py, 5 md3 | S | Low |
| A7 | Cards not drawn from the lounge (X3) | up to 500 draws | roomart.zs | S | Low |
| A8 | Lane wall skins at 1024; twin glows shared | 36 + 7 MB plain, 48 + 9 with mips | 3 jpg; GLDEFS.neon, GLDEFS.lanes | S | None: 95 % of the wall's dots change by 1 step of 255 or less |
| A9 | Back faces culled (RENDER-10) | shaded dots only, at most half of the furniture's | modeldef.py, MODELDEF.* | S | One look: if the winding is wrong the thing is inside out |
| A10 | Surfaces joined, halls' glow heights set once (RENDER-13, 12) | 17 draws at the lanes, 9 at the bar; about 580 script calls a tic | forge writers; halls.zs | S | Low |

A1 and A2 overlap; do one, measure, then decide on the other. I would start with A1: it touches no map.

### B. LOOKS DIFFERENT: his decision
| # | What | Saves | What he would see | Effort | Risk |
|---|---|---|---|---|---|
| B1 | Arena cameras stay north, looking south (RENDER-4) | camera 2: all its bar and lounge (320k to about 0). Camera 1: 425k to 235k | The screens never show the bar, or him at it, behind the fight | S | Low |
| B2 | Card drawings on canvases (RENDER-1a) | 268 to 332 draws | Same at the stand if the canvas is 1024 x 640 a card. Within about 200 units the lines get blocky, and crossings no longer glow brighter | M | Low |
| B3 | Halving the other skins (RENDER-2) | up to 254 MB plain, 338 with mips, without the bar and the lane walls | Softer when he stands at them: see the next table | S | Low |
| B4 | Lighter meshes everywhere (RENDER-9) | about half | Edges of tubes and cushions turn angular close up | M | Medium |
| B5 | Holograms at 160 walls (RENDER-1b) | about 200 draws | Coarser maps: small rooms and steps vanish. This cuts detail he asked for | S | None |
| B6 | Boards hidden from pool and lounge (RENDER-6) | about 900 draws | The lit holograms, about 470 x 80 dots of his view from the pool, go out | S | Low |

### Halving a 2048 skin: when can he see it?
One dot of the skin is one dot of the headset at 1 / (dots per unit x tan(1 / dots per degree)). A halved skin loses nothing beyond TWICE that distance. "Nearest" is his eye, standing upright beside the thing (58 units up, his body 16 from its block, 34 units a metre); leaning in brings him nearer. Rows are ordered by how little it would show.

| Skin | Dots a unit | Full skin is 1:1 at (20..25 dots a degree) | HALF is 1:1 at | Nearest his eye comes | Headset dots per halved dot there |
|---|---|---|---|---|---|
| Stool | 31.6 | 36..45 | 72..91 (2.1..2.7 m) | 41 | 1.8..2.2 |
| Side table | 39.5 | 29..36 | 58..73 (1.7..2.1 m) | 32 | 1.8..2.3 |
| Well | 23.2 | 49..62 | 99..123 (2.9..3.6 m) | 41 | 2.4..3.0 |
| Register | 27.8 | 41..52 | 82..103 (2.4..3.0 m) | 30 | 2.7..3.4 |
| Lava lamp | 33.3 | 34..43 | 69..86 (2.0..2.5 m) | 19 | 3.5..4.4 |
| Table game | 18.7 | 61..77 | 123..153 (3.6..4.5 m) | 34 | 3.7..4.6 |
| Lane walls | 9 to 12 | 97..159 | 193..317 (5.7..9.3 m) | 60 (guess) | 4..5, but nothing fine is painted there |
| Chair | 20.0 | 57..72 | 115..143 (3.4..4.2 m) | 25 | 4.7..5.8 |
| Snake plant | 19.3 | 60..74 | 119..149 (3.5..4.4 m) | 23 | 5.1..6.3 |
| Arc lamp | 22.9 | 50..63 | 100..125 (2.9..3.7 m) | 16 | 6.4..8.0 |
| Pool table | 10.1 | 113..141 | 226..283 (6.7..8.3 m) | 34 | 6.7..8.4 |
| Couch | 11.8 | 97..121 | 194..242 (5.7..7.1 m) | 26 | 7.6..9.5 |
| Booth | 17.4 | 66..82 | 132..165 (3.9..4.8 m) | 17 | 7.7..9.6 |
| Hockey | 9.9 | 116..145 | 232..289 (6.8..8.5 m) | 26 | 8.8..11 |
| Jukebox | 14.0 | 82..102 | 164..204 (4.8..6.0 m) | 17 | 9.6..12 |
| Cactus | 18.6 | 62..77 | 123..154 (3.6..4.5 m) | 12 | 11..13 |
| Crane | 8.1 | 142..177 | 284..355 (8.3..10.4 m) | 22 | 13..16 |
| Monstera | 15.7 | 73..91 | 146..183 (4.3..5.4 m) | 8 | 19..24 |
| **Bar** | **2.7** | 430..538 | 861..1,076 (25..32 m) | 19 | **44..55** |

**Answer: by this rule no halving is invisible on a thing he can stand next to.** The full skins are about right for the stool and the side table and already too coarse for the rest. The only free one is the three lane walls, because their pictures hold almost nothing fine (mean loss 0.6 of 255, p99 8 to 11). If he must give some up (Quest), the least visible are stool, side table, well, register: 48 MB plain, 64 with mips. Never the bar, crane, monstera, cactus or jukebox.
Glows and spills are not free either: at 512 the bar's glow changes by up to 112 of 255 at the edges (p99), couch spill 52.

---
## Details

### RENDER-1: PARTLY
Counts match the rig's logs (446 to 512 pieces, 270 to 334 of them lines; 131 to 449 walls and 52 to 129 lights a hologram). One correction: the card's lines are not sprites. They are `RSQAS_TiltLine`, a model of two triangles each (fallmap.zs:63, sheet.md3), so each costs a model's set-up, more than a sprite. That makes (a) worth more than the report says.
Fix (a) is sound: a canvas is painted again only when something is drawn into it (v_draw.cpp:291), or when it is itself the base picture; as an "ink" layer it is not. So it costs nothing once painted. It must be 1024 x 640, not the posters' 256 x 368. Paint it a few lines a tic, so the drawing still comes in row by row.
```
ANIMDEFS.poster
+canvastexture RQCDSC0 1024 640
+canvastexture RQCDSC1 1024 640
```
plus two sheets as in MODELDEF.poster and GLDEFS.poster, and roomart.zs Drawing() writing into RSQAS_InkPage. `MOST` (900) and INKW/INKH are constants of the poster's class and have to become fields. (b) belongs in list B.

### RENDER-2: PARTLY, FIX WRONG
- slim.py only looks at `.png` files over 300 KB, and deletes them. All the big skins are already .jpg, so its changed line would touch nothing. It needs a small tool of its own that shrinks the .jpg.
- "Every 2048 skin" includes bar.jpg, at 2.7 dots a unit.
- The 13 "finest" include the booth, cactus and monstera, where halving shows at 8 to 24 headset dots a skin dot.
- poolkit2 cannot simply be cut to "the cue's strip": the cue's picture is spread from (49, 307) to (1582, 2046). It needs its own md3 with new coordinates. Pointing its glow and spill at poolkit's is right and free.
```
GLDEFS.neon, block "models/rsqas/poolkit2.jpg":  poolkit2_glow.png -> poolkit_glow.png,  poolkit2_spill.png -> poolkit_spill.png
GLDEFS.lanes:10,11:                              ski1_glow.png, ski2_glow.png -> ski0_glow.png
```
The three ski skins themselves must stay three: the shader's hue hangs on the skin's name (GLDEFS.lanes:9-11).

### RENDER-3: CONFIRMED, FIX WRONG
The freeze's mechanism holds: precache at p_setup.cpp:580, before our Lay() at tic 6 (toys.zs:628); CleanUnused throws the rest away at each map.
The fix does not. hw_precache.cpp:158 walks `cls->GetStateCount()`, which is the states the class itself OWNS (info.h:333, p_states.cpp:1027-1038). A class without a States block has 0. Of our 169 model classes six have one: Light, LowMarine, PropLavaWax, RoadCar, RoadSky, StonePic. The furniture would load nothing, silently.
`PrecacheTextures` does work: skins are found by full path (p_setup.cpp:226), and glow and spill come along as layers (gl_framebuffer.cpp:365).
```
MAPINFO.txt, in each map RSQAR00 to RSQAR12, after  music = "music/RSQASRM.ogg"
+	PrecacheTextures = "models/rsqas/bar.jpg", "models/rsqas/booth.jpg", "models/rsqas/stool.jpg", "models/rsqas/register.jpg", "models/rsqas/pool.jpg", "models/rsqas/poolkit.jpg", "models/rsqas/couch.jpg", "models/rsqas/chair.jpg", "models/rsqas/side.jpg", "models/rsqas/monstera.jpg", "models/rsqas/snake.jpg", "models/rsqas/cactus.jpg", "models/rsqas/lava.jpg", "models/rsqas/arc.jpg", "models/rsqas/arcade.jpg", "models/rsqas/well.jpg", "models/rsqas/jukebox.jpg", "models/rsqas/crane.jpg", "models/rsqas/hockey.jpg"
```
The meshes still go up at first sight; to load them too, give the big classes `States { Spawn: BAL1 A -1; Stop; }` and list them in PrecacheClasses. Cost: every room load is longer by the decoding (21 of these pictures: 730 ms here), also when he never goes to the bar. Not in GameInfo: that would load them on every map.

### RENDER-4: PARTLY
Mean for camera 1: 425k; camera 2: 320k; together 373k, as reported. Worst 793k. The engine renders a camera only while a wall that wears it is drawn (gl_renderstate.cpp:336), so "no camera when nobody can see the screen" is there already, but for X1.
Camera 2 held between 50 and 130 degrees: 0k triangles, about 355 draws. Right.
Camera 1: "every place gives about 151 draws and under 1k" is wrong. It stands beside the line between the fighters. When they stand north and south of each other, both sides look along the window, and 500k triangles stay in view. North of the fighters it is still 235k on average, over 50k in half the places.
```
arena.zs:461
-			if (abs(s) > 24) flank = s > 0 ? 1 : -1;
+			if (abs(p.y) > 0.35) flank = p.y > 0 ? 1 : -1;          // north of them: the bar behind them is a whole scene more
+			else if (abs(s) > 24) flank = s > 0 ? 1 : -1;
arena.zs:469
-			goal = (look.xy + (cos(turn), sin(turn)) * 100, clamp(look.z + 30 + 18 * sin(turn * 1.3), 0.0, 150.0));
+			double sw = 90 + 40 * sin(turn);
+			goal = (look.xy + (cos(sw), sin(sw)) * 100, clamp(look.z + 30 + 18 * sin(turn * 1.3), 0.0, 150.0));
```
The first may make camera 1 cross over when the fighters turn; it glides there at 4.4 units a tic. His eye decides.

### RENDER-5: CONFIRMED, FIX ADJUSTED
My estimate (cone 70), triangles now, squares of 96, squares of 160: break room north 560k, 350k, 390k; east 562k, 288k, 313k; south 190k, 70k, 79k; window 248k, 120k, 120k; lanes 192k, 91k, 108k; pool west 416k, 336k, 323k. 160 is nearly as good and needs a third of the pieces: about 6 + 4 + 5 + 7 + 4 + 6.
The road (sector 634, 816 x 7,500) at 96 would be 652 sectors, and the plain round it (632) more than 2,000. Glow In The Dark keeps lists for every sector. Cut the road ACROSS only, into about 15 strips of 500, and leave 632 alone. No script of ours uses a sector's number; halls.zs, dark.zs and window.zs go by tag or centerspot, so new pieces need the old one's tags.

### RENDER-6: PARTLY, FIX WRONG
From places in the pool room, looking west, the holograms are drawn from 100 % and in the line of sight from 100 % (93 % of their pieces on average). From the lounge: drawn from 70 %, in sight from 68 %. At 960 units the pair is 21 degrees wide and 3.6 high. So "mostly behind a wall or a few dots large" is not so. Only the cards are free to hide, and only from the lounge (X3).
Also, `Away()` has an owner already: handboard.zs Show() puts the two holograms away while a map from the board stands there. A second caller would bring them back into it. Whoever hides something should use `RenderRequired = 1 << 30`: the engine then skips the thing (hw_sprites.cpp:817) and bInvisible stays with its owner.

### RENDER-7: CONFIRMED, MEDIUM
Dusk light box: 243 west, 204 south of its middle. From (1165, 220) looking 270, (1300, 150) looking 200 and (1300, 100) looking 150 the pane is not drawn while part of it is in view. No guard found. I did not redo the bar's west end.
```
window.zs:18
-class RSQAS_WindowPane : RSQAS_Prop { Default { RenderStyle "Add"; Alpha 0.5; } }
+class RSQAS_WindowPane : RSQAS_Prop { Default { RenderStyle "Add"; Alpha 0.5; RenderRadius 260; } }
bar.zs:23
-class RSQAS_PropBar : RSQAS_Prop {}
+class RSQAS_PropBar : RSQAS_Prop { Default { RenderRadius 140; } }
```
Safe with saves: neither is in one.

### RENDER-8: CONFIRMED, LOW
The 2,000 unit limit and the haze (14 to 27 % left) are right. Hiding is free; ending the drive earlier takes far cars away, so that belongs to him.
```
window.zs, Place(), before  if (!head[i]) return;
+		if (mo)
+		{
+			double k = (GLASSX - mo.pos.x) / max(1.0, x - mo.pos.x), at1 = mo.pos.y + (y - mo.pos.y) * k, more = (LongOf(kindOf[i]) * 0.5 + 40) * k + 40;
+			bool seen1 = at1 > WY0 - more && at1 < WY1 + more;                  // the line from him to it, at the glass
+			if (car[i].bInvisible == seen1) Show(i, seen1);
+		}
```

### RENDER-9 to 17: CONFIRMED
Counts and lines as written. RENDER-10: `FORCECULLBACKFACES` is read (models.cpp:1115) and wins over DONTCULLBACKFACES (hw_models.cpp:66). Leave out bowlhouse (5.4 % open edges, wound the other way) and the lane walls (1.7 %).

---
## New findings

### RENDER-X1: when he leaves the bar room during a fight, the two arena cameras go on drawing
- Severity: MEDIUM
- Kind: optimization
- Where: arena.zs:1413-1432 (RSQAS_ArenaToy.Step), :611 (RSQAS_ArenaScreens.Step)
- What happens: only `if (atIt)` calls screens.Step, and AtBar() is the bar room alone (:1397). When he walks out with bets or a fight on, the walls keep wearing the cameras' pictures. Wherever the engine reaches one of those walls (56 of 168 places in the break room, 37 of 72 in the lounge, looking the right way), up to two whole scenes are drawn a frame, from cameras that no longer move. And they can keep each other alive: a camera that has the other one's screen in its view asks for its picture (gl_renderstate.cpp:336, r_canvastexture.cpp:121-130). Both do so at once from about 13 % of their places; then both run every frame, wherever he is, until he comes back or the room is left.
- Proof: no other caller of screens.Step or Wear (Wipe only). The comment at :579, "he is in the bar room and it is before him", describes a test of the angle only.
- Fix:
```
arena.zs:1432
-		else if (withHim) stands.Hush();
+		else if (withHim) { stands.Hush(); screens.Rest(); }
arena.zs, in RSQAS_ArenaScreens after Feed()
+	void Rest() { for (int k = 0; k < 2; k++) if (shows[k]) { shows[k] = 0; Wear(k, noise[k]); } }          // he is gone: no camera runs for nobody
```
  From the doorway the screens then show still static instead of a frozen camera's view.
- Sure: PROVEN by code; how often is an estimate from geometry

### RENDER-X2: things across the building are drawn with every one of their triangles
- Severity: LOW on PC, MEDIUM on Quest
- Kind: optimization
- What happens: a couch 1,000 units off is 4 degrees wide, about 90 dots, and has 11,780 triangles. 21 kinds of thing carry nearly all of it.
- Fix: a second mesh of about 20 % for each, same skin and coordinates, as frame B; swap by distance with a gap (out at 370, back at 340). At 350 units a headset dot is 0.24 to 0.31 units, so a mesh true to 0.25 cannot be told apart. `slim()` in dressing.py makes them. No script uses frame B of these 21; the register, claw and poker cabinet do use frames, so leave those out.
```
MODELDEF.lounge, RSQAS_PropCouch2 (and the same for the others)
+	Model 1 "couch_far.md3"
+	Skin 1 "couch.jpg"
+	FrameIndex BAL1 B 1 0
toys.zs, RSQAS_Toys.WorldTick, last line (far: the props of those classes, gathered in Lay)
+		if (level.maptime % 8 == 0) for (int i = 0; i < far.Size(); i++) if (far[i]) { double d = far[i].Distance2D(mo); if (d > 370) far[i].frame = 1; else if (d < 340) far[i].frame = 0; }
```
- Saves (cone 70): break room north 560k to 234k, east 562k to 236k, posters 603k to 295k, bar room door 639k to 328k, lounge west 608k to 337k. The stool: 233k to 216k only.
- Sure: LIKELY (counts proven, the swap needs one look)

### RENDER-X3: the cards are drawn from most of the lounge, and a wall is in the way
- Severity: LOW
- Kind: optimization
- What happens: 500 pieces are drawn from 71 % of the lounge's places looking west. Of 501 places a card is in the line of sight from 1, at its western edge.
- Fix:
```
roomart.zs, new field and function; call Far() after RunWords() in WorldTick; set  gone1 = false;  in Fresh()
+	bool gone1;
+	void Far()
+	{
+		let mo = players[consoleplayer].mo;
+		bool f = mo && mo.pos.x > 1180;
+		if (f == gone1) return;
+		gone1 = f;
+		for (int i = 0; i < glyphs.Size(); i++) if (glyphs[i]) glyphs[i].RenderRequired = f ? 1 << 30 : 0;          // (not bInvisible: the tapes and Sink own that)
+	}
```
- Sure: PROVEN on the plan

### RENDER-X4: with the engine's default filter our big skins sparkle in the distance and cost more to read
- Severity: NEEDS ONE LOOK: `gl_texture_filter` in his console
- What happens: at 0 (the default, and the rig's) no small versions exist. A 2048 couch across the room is read at every eighth dot or so, a different one with each move of the head.
- Fix: his setting, not our pack. 6 keeps dots sharp close up and uses small versions far off. It adds a third to the memory (619 to 825 MB).

### RENDER-X5: the bar has the coarsest skin in the room
- Severity: LOW
- Kind: bug (looks)
- What happens: 2.7 dots a map unit, one dot 11 mm wide, against 20 on the chairs. It is one 2048 for 275,000 square units. About 24,000 of them are the back of the back wall, turned to the wall behind it, and 10,000 the top of the canopy.
- Fix: none now; worth knowing before anyone halves it. Lane wall memory given back (36 MB) would pay for a second 2048 for the counter.
- Sure: PROVEN

## Not settled without a run
- What any of this is worth in ms: `stat rendertimes` at the stand facing the cards, then turned east, then on a stool during a fight.
- His own `gl_texture_filter`.
