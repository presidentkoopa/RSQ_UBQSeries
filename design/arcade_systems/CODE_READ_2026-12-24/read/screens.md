# SCREENS: title, start-up, stage card, CONTINUE, GAME OVER, tally, staff roll, route map, posters, menus

**Summary**
1. Two script aborts: any letter key on the title once the highlight is below the first row, and "New Route" chosen in the break room while a hand is at the route map.
2. One loss of a route: a password typed and then backed out of stays armed, and wipes the next route that enters the room.
3. Five screens are wrong in plain use: "New Route" does nothing from the title; in the room it leaves the old maps on the walls; in VR the staff roll runs over its own title; a break room entered after quitting in mid-map has no cards, holograms or route map; with ten or more episodes no password is ever accepted.
4. The largest avoidable cost I found is `LevelInfo.MapExists` asked of every loaded map each time the menu opens, each time a poster is ripped off, and twice per new route. Next: 127 MB of title pictures; about 600 text lookups a frame in the staff roll; about 340 models for two flat map drawings.
5. Tic-based timing, play/ui scope, map change, death and most of save/load hold up. Nothing here was run: this is a code read against the engine source. Every cost figure is a count or arithmetic unless marked measured.

**Read in full:** title.zs, mainmenu.zs, stagecard.zs, continue.zs, gameover.zs, tally.zs, fallmap.zs, staffroll.zs, rollmenu.zs, routemap.zs, poster.zs, handboard.zs, rsmenu.zs, roomart.zs, MENUDEF.txt, MAPINFO.txt, CVARINFO.txt, language.rstips, every TEXTURES.*, ANIMDEFS.* and SNDINFO.*, GLDEFS.poster, shaders/rsqas/poster.fp.
**Read in part:** inkfont.zs (its functions and the start of its number tables). Also read because these screens stand on them: run.zs, handler.zs, hologram.zs, pass.zs in full; parts of memcard.zs, slots.zs, ambush.zs, stats.zs, bestiary.zs. There is no FONTDEFS and no separate GAMEINFO lump.

Paths: `zs/` = ArcadeSystems/zscript/rsqas/, `eng/` = /home/claude/esrc2/gzdoom/.

---
## CRASH

### SCREENS-1: On the title, any letter key pressed while the highlight is below GAME START stops the script engine and drops him to the console
- Severity: CRASH
- Kind: bug
- Where: zs/mainmenu.zs:151 (cause), :125-133 (passes the key on); MENUDEF.txt:69-72
- What happens: move the highlight down one or more rows, then press any keyboard key the menu does not use itself (S, W, space). Same over a game. Needs a keyboard, so it is mostly the player without a headset, or at the desk.
- Proof: our menu has no engine rows (`ListMenu "MainMenu" { Class "RSQAS_MainMenu" }`), but every tic writes our row number into the engine's field: `if (mDesc) mDesc.mSelectedItem = sel;`. OnUIEvent ends in `return Super.OnUIEvent(ev);`, and the engine's version runs `for(int i = 0; i < mDesc.mSelectedItem; i++) { if (mDesc.mitems[i].Selectable() ...` (eng/wadsrc/static/zscript/engine/ui/menu/listmenu.zs, OnUIEvent). The list has size 0, so `mItems[0]` aborts (eng/src/common/scripting/vm/vmexec.h:1021-1028). Letters reach it: eng/src/common/menu/menu.cpp:721-725; KeyChar is filled at eng/src/common/engine/d_event.cpp:229-232. An abort ends in `gameaction = ga_fullconsole` (eng/src/d_main.cpp:1338-1343, 1227-1240).
- Fix: in RSQAS_MainMenu.OnUIEvent do not call Super for `Type_KeyDown` (return false). S
- Sure: PROVEN. The ranking, the roll and the password screen keep `sel` at 0 and are safe.

### SCREENS-2: "New Route" chosen in the break room while a hand is at the route map stops the script engine
- Severity: CRASH
- Kind: bug
- Where: zs/handler.zs:731-738; zs/handboard.zs:327 (also :73, :193); zs/roomart.zs:462
- What happens: stand at the route map, open the menu, Options, New Route, Yes, close the menu with a hand within about 8 units of a poster. Without a headset: press USE on a poster in the same moment. Choosing it in the first two seconds of the room, while posters are still coming up, does it with no hand at all.
- Proof: the event does `run = null; ... BeginBuild();`. The new run exists only when BuildStep has read up to 60 maps at 3 a tic (handler.zs:59-60, 278, 327), so for up to 20 tics `h.run` is null. RoomArt goes on calling `if (hands) hands.Step();` with no test for building. Grips then reads `if (r < h.run.row || ...`, Offered reads `r == h.run.row`, and `bd.Step(h.run, ...)` hands null to Put, which reads `run.row`. A null read aborts (vmexec.h:134).
- Fix: on `rsqas_new` in the room, take the hand board down first (as Smash does) and set `art.hands = null`; and begin HandBoard.Step with `if (!h.run || h.building) return;`. S
- Sure: PROVEN by the code path; how often a hand is there is a guess.

## HIGH

### SCREENS-3: A password that was typed and then not used replaces the next route that reaches the break room
- Severity: HIGH
- Kind: bug
- Where: zs/pass.zs, RSQAS_PassMenu.MenuEvent (`cv.SetString(s)` before `Menu.SetMenu('Skillmenu', ep)`); zs/handler.zs:525-531
- What happens: type a valid password, get the skill question, go back. Later start Arcade Route to go on with the route on the card, or load a save and finish its map. On entering the room the password is taken: the route on the card is erased and another built.
- Proof: `rsqas_pass` is set before the skill question and cleared only in Enter: `if (!loaded && pw && pw.GetString() != "") { ... pw.SetString(""); if (p.good && p.sameMaps) { pass = p; RSQAS_Run.Clear(); ...`. No other line clears it; it lives until the program closes (CVARINFO: `nosave noarchive`).
- Fix: clear `rsqas_pass` in RSQAS_PassMenu.Ticker, which runs only while that page is in front, so backing out disarms it. S
- Sure: PROVEN

## MEDIUM

### SCREENS-4: "New Route" does nothing when it is used from the title
- Severity: MEDIUM
- Kind: bug
- Where: MENUDEF.txt:42
- What happens: title, OPTION, RSQ Arcade Systems, New Route, Yes. No message; the old route is still there when he starts.
- Proof: the row runs `netevent rsqas_new`. The engine returns first when `gamestate != GS_LEVEL` (eng/src/events.cpp:2433-2439), with a message only at the "spammy" debug level.
- Fix: a small menu item of our own that calls `RSQAS_Run.Clear()` outside a level and sends the event inside one. S
- Sure: PROVEN

### SCREENS-5: After "New Route" in the break room, the cards, the holograms and the route map still show the old route, and the lanes lead to the new one
- Severity: MEDIUM
- Kind: bug
- Where: zs/handler.zs:731-738; zs/roomart.zs:268-283
- What happens: he walks into the lane under one map's card and arrives in another map.
- Proof: the event calls only BeginBuild, which ends in Offer() and Signs(): the old boards, now behind the cards' black sheets. RoomArt draws only while `up` is false, and nothing resets it here. The only callers of `Redo()` are in handboard.zs (185, 402).
- Fix: the same as SCREENS-2, then `art.Redo()`. S
- Sure: PROVEN

### SCREENS-6: In the headset the title's staff roll runs over its own heading instead of going dark under it
- Severity: MEDIUM
- Kind: bug
- Where: zs/rollmenu.zs:299-301, through Box (zs/mainmenu.zs:226-230). The same cause: zs/mainmenu.zs:341-344, 410; zs/pass.zs Drawer; zs/rsmenu.zs:791-804
- What happens: names and monsters stay fully lit up to the top, cross the STAFF ROLL letters, then vanish at once. When these pages are opened over a game, status bar and other mods' HUD drawing is not covered by our black.
- Proof: Box is `Screen.Dim`. In VR every Dim is tagged "outside 2D" (eng/src/common/2d/v_draw.cpp:1740-1742), and each eye draws all tagged commands first and everything else after (eng/src/common/rendering/gl/gl_postprocess.cpp:131-143; hw_draw2d.cpp:125-132; GLES the same). So the black strip and its 16 fade steps lie under the bands. Teardown 19_HUD_UI, finding 4. Arithmetic: a band is removed when its foot passes the strip's edge (y 150), when its top is at about y 66; the heading's letters run from about y 52 to 132.
- Second place: the tip panel, when it has no room at the side, is laid over the rows as a "solid" panel (rsmenu.zs:789-792). In VR those rows show through it. Our own two pages have room at the side; this matters for long pages of other series mods, which carry the same template.
- Fix: draw Box as a texture (textures/rsqas/RQAC10.png exists and is black; a white one with DTA_Color serves the other colors), with DTA_Alpha. Textures keep their order. S
- Sure: PROVEN by reading; one look in the headset confirms it.

### SCREENS-7: With another mod's main menu loaded after this one, the title stays silent for good
- Severity: MEDIUM
- Kind: bug
- Where: zs/title.zs:10-15, 31; zs/mainmenu.zs:141, 145
- What happens: a pack that defines its own `MainMenu` and loads later wins. Our start never ends, so any title music is stopped again each tic. Whenever that menu is closed inside the first 9.5 seconds, our noise and check sum show.
- Proof: `booted` and `song` are set only in RSQAS_MainMenu.Ticker. Until then: `if (s && !s.booted && !s.song) { if (musplaying.name != "") S_ChangeMusic(""); return; }`. A later unprotected ListMenu replaces ours (eng/src/common/menu/menudef.cpp:715-761). `forcetextinmenus` in a pack's GAMEINFO does the same (eng/src/menu/doommenu.cpp:180-186).
- Fix: in RSQAS_Title.UiTick, when a menu is up that is not an RSQAS_MainMenu, or `clock` is past BOOT_END, set `booted = song = true`. S
- Sure: PROVEN by the code path. No MENUDEF in our repo does this; whether one of his other packs does was not checked.

### SCREENS-8: With ten or more episodes loaded, no password is ever accepted and TRAINING ROOM is missing from the title
- Severity: MEDIUM
- Kind: bug
- Where: zs/mainmenu.zs:85-98; used at :63 and in zs/pass.zs MenuEvent
- What happens: many map packs each add an episode. The password screen goes red for a right password, and the log says "made with other maps".
- Proof: FindEpisode does `ListMenuDescriptor(MenuDescriptor.GetDescriptor('EpisodeMenu')); if (!d) return -1;`. When the list does not fit, the engine puts an OptionMenuDescriptor in its place (eng/src/menu/doommenu.cpp:698-702, 762-800). Doom's numbers: the height is 25 + 18 a row and must stay under 190, so nine fit and ten do not. The password screen treats `ep < 0` as a refusal.
- Also: a pack loaded after ours that uses `clearepisodes` removes Arcade Route itself, with the same red answer.
- Fix: when the cast fails, walk the OptionMenuDescriptor's OptionMenuItemSubmenu rows (`mLabel`, `mParam`). S
- Sure: PROVEN

### SCREENS-9: After the game is quit in the middle of a route map, the break room comes up without cards, holograms or route map
- Severity: MEDIUM
- Kind: bug
- Where: zs/roomart.zs:424-427; zs/handler.zs:585
- What happens: quit in a map, come back, GAME START, Arcade Route. The two lanes work and lead back to that map, but only the first, plain boards are there.
- Proof: Enter: `else if (... state == PLAYING) { resume = true; Offer(); }`, and the state stays PLAYING. RoomArt returns unless `h.run.state == RSQAS_Run.CHOOSING`, 41 times, then gives up (`tries > 40`).
- Fix: let RoomArt build for `h.resume` too, with the current map on both cards and `oneMap` true. HandBoard would also need `prevCol`, which this branch does not set (path[row - 1], or 0). M
- Sure: PROVEN that it happens. That it was not wanted is my reading.

## LOW

### SCREENS-10: "PRESS ANY BUTTON" is not true: the trigger, the grips and the mouse do nothing
- Severity: LOW
- Kind: bug
- Where: zs/mainmenu.zs:401-406, 417 (ranking), :167-171 (start); zs/rollmenu.zs:78-83
- What happens: opened from its row, the ranking or roll closes only on A/Enter or B/Back. The start is skipped only by A/Enter. The mouse cannot pick a row on the title, because the rows are not engine items.
- Proof: with the default `vr_joy_mode` 1 the trigger is KEY_PAD_RTRIGGER (eng/src/rendering/gl/stereo3d/gl_openvr.cpp:1921-1924), which M_Responder does not turn into a menu key (menu.cpp:770-831). OnInputEvent acts on it only when `demo` is set.
- Fix: in the two pages, and during `boot`, treat any KeyDown in OnInputEvent, and a mouse press, as the press. S
- Sure: PROVEN

### SCREENS-11: The tally or ranking can stay on the wall over a new route's cards
- Severity: LOW
- Kind: bug
- Where: zs/tally.zs:184-199 (phases 1 and 2 have no check; phase 3 has, :169)
- What happens: a quicksave made during the tally and loaded, or New Route chosen while it stands. A new route is built, the tally counts on, RANKING goes up in front of the middle board and never leaves.
- Proof: map handlers get no WorldLoaded on a load (eng/src/events.cpp:658-664), so `phase` comes back from the save. RSQAS_Loaded resets RoomArt, not the Tally. Only `RollOver()` ends phase 2, and the handler calls it only while the run is FINISHED. The memory card is not up in that state (memcard.zs:213), so it takes the save key or that menu row.
- Fix: the phase 3 check for phases 1 and 2 as well, with Wipe(). S
- Sure: PROVEN

### SCREENS-12: A map held in one hand while the other punches the board hangs in the air until he leaves
- Severity: LOW
- Kind: bug
- Where: zs/handboard.zs:178-188, 407-437; RSQAS_LooseTile.Tick :468-490
- Proof: once `smashed` is set, Step returns before Feel, so Follow and Throw are never called; then `art.hands = null`. The tile's Tick removes itself only when `!held`.
- Fix: in Smash, throw every `loose[i]`. S
- Sure: PROVEN

### SCREENS-13: GAME OVER can abort on a modded killer with a long run of empty frames
- Severity: LOW (an abort if it happens; I expect almost never)
- Kind: bug
- Where: zs/gameover.zs:199-215
- Proof: the search for the next picture ends after 12 frames with `nx = nx.NextState`; then `act = nx; actTics = act.Tics`. If the twelfth empty frame in a row is followed by Stop, `act` is null.
- Fix: `if (!nx) return;` before `act = nx`. S
- Sure: LIKELY; the condition is real, no such monster was looked for.

### SCREENS-14: Without a headset the title pages are stretched to about twice their width
- Severity: LOW
- Kind: bug
- Where: every DTA_VirtualWidthF/HeightF + DTA_KeepRatio draw in zs/mainmenu.zs and zs/rollmenu.zs; Box :228
- Proof: the page is 800 x 900 and is stretched over the whole screen by design ("stretched to the panel"). At 16:9 that is 1.78 / 0.889 = 2.0. RQPAGE alone keeps its shape (:298-300).
- Fix: when the screen is wider than the panel, center the page at 8:9 with black at the sides. M
- Sure: PROVEN

### SCREENS-15: The tip panel slides at a speed that depends on the frame rate
- Severity: LOW
- Kind: bug
- Where: zs/rsmenu.zs:795 (`curY += (want - curY) * 0.35;` in Drawer)
- What happens: twice as fast at 120 Hz as at 60. The only frame-timed motion I found in these files.
- Fix: move the step to Ticker. The file is generated: change tools/rsmenu/rsmenu_template.zs. S
- Sure: PROVEN

---
## OPTIMIZATIONS

### SCREENS-16: Every opening of the menu asks the engine to open every loaded map
- Severity: MEDIUM
- Kind: optimization
- Where: zs/mainmenu.zs:72, 101-113; zs/handler.zs:197-237 (MapList, SecretMaps); zs/handboard.zs:353-355 (a rip); zs/pass.zs MapMark
- What happens: `LevelInfo.MapExists` is not a name lookup. It is P_CheckMapData, which runs P_OpenMapData (eng/src/p_openmap.cpp:378-384). For a map in a WAD that opens the file again for each of its lumps, about 11 (:169-201, READER_NEW). For maps/NAME.wad in a compressed pk3 it unpacks the whole map into memory (:270-272; files_decompress.cpp:983-990).
- Count, for n maps: menu opened over a game n; ranking, roll and every demo page n each (they inherit Init); password page 2n when he has a run; a new route 2n; one poster ripped off n, in the middle of the grab.
- With 300 maps in WADs, 3,300 file opens a time. Measured on this Linux box: 15 ms for that many opens with a warm cache. Windows and Quest open files more slowly; how much was not measured.
- Fix: work the list out once and keep it in a static handler (RSQAS_Session); it cannot change while the program runs. Count, MapList, SecretMaps and MapMark all read it. S
- Saves: all of it after the first time.
- Sure: PROVEN (counts); the milliseconds on his machine NEED A RUN.

### SCREENS-17: The title's pictures are 127 MB once unpacked
- Severity: MEDIUM
- Kind: optimization
- Where: graphics/rsqas/title; zs/mainmenu.zs:267, 336
- Numbers (from the PNG headers): 48 marine frames of 590 x 720 = 81.5 MB; 16 noise pictures of 800 x 896 = 45.9 MB; 5.9 MB on disk. Each is unpacked and uploaded the first time it is drawn: one noise picture a tic for the first 16 tics, one marine frame every 3 tics for his first breath. I found no code that frees them in play; FlushAll is called on renderer shutdown and filter changes.
- Fix: noise at 400 x 448 (it is noise) saves 34 MB. 24 marine frames at 6 tics saves 41 MB; or keep one still picture and animate only the part that moves. S (rerun of two tools), but the breathing's look is his to judge.
- Sure: PROVEN (sizes); any hitch NEEDS A RUN on Quest.

### SCREENS-18: Two flat map drawings on the room's cards cost up to 340 models
- Severity: MEDIUM
- Kind: optimization
- Where: zs/roomart.zs:306; zs/fallmap.zs RSQAS_Plan.Draw
- Numbers: up to 170 lines a card, each its own actor and its own draw per eye. My tally of one card is about 284 pieces, so about 60% of it. The posters already solve this: their outline is painted once into a 256 x 368 canvas (poster.zs:205-227).
- Fix: paint the drawing into a canvas by the same way: two more cells, two sheets. M
- Saves: about 340 draws per eye, 680 a frame, when both cards are in view; plus 340 actors.
- Sure: PROVEN (counts)

### SCREENS-19: The staff roll and menus look up every letter's picture by name on every frame
- Severity: MEDIUM
- Kind: optimization
- Where: zs/rollmenu.zs:243-258, 264-267; zs/mainmenu.zs:208-223, 244-251
- Numbers: a replay of the roll's scrolling with STAFFROLL.txt (79 credits, 40 rows) gives at most 558 letters in 18 bands, 371 on average. Each letter costs one or two String.Format, a MakeLower for colored ones, a lookup and a GetSize: about 600 lookups a frame, some 54,000 a second at 90 Hz. The main menu does about 118 a frame. A full-path name also misses the short-name hash first and is then searched in the file system (eng/src/common/textures/texturemanager.cpp:176-256). Script on Quest is interpreted (teardown 25, fact 6).
- Fix: resolve each line's TextureIDs once, in NewRow and in Init, and keep them in arrays. S to M
- Saves: nearly all of the script time of these pages; the draw calls stay.
- Sure: PROVEN (counts)

### SCREENS-20: The rising map on the CONTINUE screen does up to about 40,000 loop steps a tic
- Severity: LOW
- Kind: optimization
- Where: zs/fallmap.zs:571-579
- What happens: for each rising wall it searches the whole `at0` list for the wall's full height. With 260 walls and about 200 rising at once that is about 200 x 200 steps, for about 32 tics, at the moment the fire is lit.
- Fix: store the full heights in an array with the wall's own index (fill it in Stand). S
- Saves: 40,000 steps down to 260.
- Sure: PROVEN

### SCREENS-21: The ring of fire works out constants again for 230 flames every tic
- Severity: LOW
- Kind: optimization
- Where: zs/continue.zs:295-326; zs/gameover.zs:228-243
- Numbers: per flame up to 6 calls of Chance (a sine each), a String.Format with a texture lookup, a PointInSector and a SetOrigin; 230 flames, 44 embers, and 45 more small flames through all of GAME OVER. Chance(i, k) never changes, and there are only 96 flame pictures.
- Fix: work the Chance values and the 96 + 12 TextureIDs out once in LightFire. S
- Saves: up to about 1,400 sines and 274 text lookups a tic while the full ring burns.
- Sure: PROVEN (counts)

### SCREENS-22: The room reads all fifteen maps again on every visit
- Severity: LOW
- Kind: optimization
- Where: zs/routemap.zs:303; zs/roomart.zs:366; zs/handler.zs:473
- Numbers: per visit 15 full reads for the posters, 2 more for the cards (the same maps), and 2 counting reads for the signs. Over a route of five visits that is about 85 full reads for 15 maps. Each is a byte-by-byte parse in script, one map to a tic, and the two cards' share one tic.
- Fix: keep the RSQAS_MapData of the current route in a static handler by map name; RouteMap.Put takes dataL and dataR from RoomArt at the least. S
- Saves: about 80% of the reads.
- Sure: PROVEN (counts); the hitch on a big map NEEDS A RUN.

### SCREENS-23: Small ones
- Severity: LOW
- Kind: optimization
- zs/mainmenu.zs:253-258, 285: the check sum of every map's name is worked out again on every frame for 3 seconds (300 maps: about 7,500 letters a frame). Keep the four sums. S
- zs/rsmenu.zs:726-863: the tip panel builds its key, asks the string table up to 7 times, breaks its text and measures up to 16 labels on every frame. Do it when the highlight moves. S, in the template.

---
## Checked and fine
- **Tics, not frames:** the start, type-in, demo, CONTINUE count, tally, rolls and GAME OVER all count tics (M_Ticker, UiTick, WorldTick). Only SCREENS-15 does not.
- **Can every screen be left?** GAME OVER signs itself after 60 s without a button (gameover.zs:403), then leaves after its hold. The staff roll ends by itself. The menu over a game closes on B and on the menu button (mainmenu.zs:189-205). On the title there is nothing to go back to.
- **One press counted twice:** in `vr_joy_mode` 0 a press can reach the menu by two ways; `wasDemo` swallows the second for 10 tics. In the default mode each button sends one event.
- **USE as a fallen player:** DeathThink sets PST_ENTER; continue.zs puts PST_DEAD back in the same tic, before G_Ticker looks (g_game.cpp:1257).
- **A save while a card of letters stands:** RSQAS_CardGlyph and RSQAS_HoloPiece are NOSAVEGAME; pointers to them come back null (serializer.cpp:1274) and the loops test for null. RSQAS_Loaded lays the room out again.
- **RoomArt's 41 tries against the route build:** at most 60 maps at 3 a tic is 20 tics; 41 tries at one in 6 tics is about 240.
- **Rip, then slap, then the cards redone:** the redo stops HandBoard.Step for up to 6 tics and could have skipped `t - going == GO_IN`. It cannot: the refill comes 15 tics after the rip, the go 26 or more after it.
- **Grip released while a menu is open:** M_Responder hands key-ups on, so InputProcess still sees them; the hand does not stay shut.
- **Left-handed play:** hand 0 is AttackPos and the dominant trigger in either scheme; the key numbers in RSQAS_Grips match gl_openvr.cpp for `vr_joy_mode` 1.
- **Net play:** CONTINUE, the hand board and signing the ranking are off in multiplayer, so `consoleplayer` there is safe.
- **random in ui:** none in these files.
- **The posters' canvas in VR:** it avoids Canvas.Dim and sets its own transform; teardown 19 section 10.2 names both traps.
- **RQXHWL is defined twice** in TEXTURES.halls (128 x 64, then 256 x 261). The later one is the wall the maps want and it wins; the first line is dead.
- **Letters:** every sign used by our own fixed lines exists in the font it is drawn in. A map's name with other signs simply leaves gaps.
- **Division by zero:** map sizes, picture sizes and word lengths are guarded with max(1, ...) wherever a map can be empty.
