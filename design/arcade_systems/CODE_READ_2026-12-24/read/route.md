# Reader ROUTE: the arcade structure

1. The route's normal way round (room, hall, map, room, tally, title) holds together on paper. No loop without an end, no index out of range on a card this mod wrote itself.
2. Two ways to stop the game with an engine or script error: walking into the rainbow hall when its map is no longer loaded, and choosing New Route while standing in the room.
3. The route's memory is weak at the edges: a straight playthrough is taken over by an old card, the card is only written to disk on a clean quit (Quest!), one walk with a pack missing erases the run, a backed-out password wipes the current run, and every update of the room's map kills the saves made in it.
4. SECRET EXIT FOUND! can never happen: the flag is set after the map has already been left.
5. Best optimizations: the halls' light (290 sectors worked out one by one every tic, 32 different answers), and `LevelInfo.MapExists` run over every loaded map each time a menu page opens.

Counts: CRASH 2, HIGH 6, MEDIUM 8, LOW 5, optimizations 5.

Read in full (ArcadeSystems/zscript/rsqas): handler, toys, run, pass, memcard, slots, stats, fallen, cast, halls. Also zscript.txt, MAPINFO.txt, CVARINFO.txt, MENUDEF.txt (there is no KEYCONF in ArcadeSystems). For the paths out of my files, also in full: ambush, continue, tally, stone, secret, stagecard, routemap, mainmenu, title, dark. In part: gameover, handboard, roomart, claw, poker, arena, gadgetmachine, gunkiosk, rollmenu, radio. Partner packs: GunBonsaiOffhandVR reroll.zs, Gadgets hand.zs and companion.zs, Miniboss rank.zs / bossfight.zs / mapchain.zs, Score handler/tracker/gold, Companion marine.zs, each where it names our maps or our service. maps/RSQAR00.wad and RSQAMB.wad were parsed offline (scripts in /home/claude/audit/tmp_route). Teardown: 23 (first half), 20, 24, 30, 27, 14, 25 where cited; I did not read those surveys whole.
Nothing was run in the engine. "ENG" below is /home/claude/esrc2/gzdoom.

---

### ROUTE-1: The rainbow hall sends him to a map that is no longer loaded, and the game drops to the console
- Severity: CRASH
- Kind: bug
- Where: handler.zs:624-638 (GoHidden); compare handler.zs:652 (Go, which does check)
- What happens: he opens the hidden path, quits, and later plays without one of the packs the path was drawn from. The card still says `open` and still lists the maps. He starts Arcade Route, the wall comes down by itself (secret.zs:198), he walks into the dark, and the engine cannot open the map. The level is already freed, so the session (guns, gold, lives) is gone. On the next start the hall is open again and does it again.
- Proof: GoHidden has no `LevelInfo.MapExists`; it goes straight to `level.ChangeLevel(m, 0, fl);`. For an unknown name `ChangeLevel` keeps it as it is (ENG src/g_level.cpp:749-762); `DoCompleted` takes `nextlevel` by value, so its "no such map" answer is lost (g_level.cpp:1156, 1182-1186); `G_DoWorldDone` loads the name (1573-1583); `P_SetupLevel` frees the old level, then `I_Error("Unable to open map '%s'\n")` (src/p_setup.cpp:464-471). `D_ErrorCleanup` runs `G_NewInit` and goes to the full console (src/d_main.cpp:1227-1240).
- Fix: at the top of GoHidden, `while (run.hNext < run.hMaps.Size() && !LevelInfo.MapExists(run.hMaps[run.hNext])) run.hNext++;` and, if none is left, `run.EndPath(); run.Save();` and return. S
- Sure: PROVEN by reading

### ROUTE-2: New Route chosen while he stands in the break room: the wall keeps showing the old route, and a hand on the board stops the game
- Severity: CRASH (the abort needs a short window); the wrong wall comes every time
- Kind: bug
- Where: handler.zs:731-738; handboard.zs:73, 193, 204, 327, 398; routemap.zs:91; roomart.zs:420-435
- What happens:
  - Always: the cards, the holograms, the stage picture, the seed and the fifteen posters on the west wall stay those of the route that was thrown away, while the halls lead to the new one. The old board also keeps its old `prev`. If the hidden wall was down it stays down, and the lane boards' new words are typed into the air where it stood.
  - Abort: `run` is null until the new route is built (up to 20 tics: 60 maps, 3 a tic). RoomArt goes on stepping the hand board. If a hand is within reach of a poster in that time, `Grips` reads `h.run.row`. If the posters are still coming in (15 posters, one each third tic, so about the first two seconds in the room), `bd.Step(null)` reads `run.row`. A map just ripped off the board (`Fill` waiting) does the same at line 397/398.
- Proof: `RSQAS_Run.Clear(); run = null; ... if (inRoom && !leaving) { resume = false; BeginBuild(); }`: nothing tells RSQAS_RoomArt (grep: only handboard.zs:185 and :402 call `Redo()`). handboard.zs:327 `if (tile >= 0) { RowCol(tile, r, c); if (r < h.run.row ...`. handboard.zs:193 `bd.Step(h.run, ...)` then routemap.zs:91 `bool took = r < run.row && ...`. Punching the board does it right: it takes the board away first, sets `art.hands = null`, calls `art.Redo()`, then builds.
- Fix: in NetworkProcess, in the room, use the punch's own path: if RoomArt has a hand board, destroy its pieces, `art.hands = null; art.Redo();`, before `run = null`. Guard `Feel`, `Look`, `Fill` and `bd.Step` with `if (!h.run) return;`. S
- Sure: wrong wall PROVEN; abort PROVEN by reading, only its frequency is a guess

### ROUTE-3: A straight playthrough is taken over when it reaches the map the old route stopped on
- Severity: HIGH
- Kind: bug
- Where: handler.zs:499-521 (Enter), 589-605; also continue.zs:110-115, stagecard.zs:142-143, gunkiosk.zs:19-24 (RSQAS_RouteService.On)
- What happens: he quits in the middle of a route map, which is the usual way to stop. The card now says PLAYING, MAP07. Later he plays the wad straight through from New Game, or loads an ordinary save on MAP07. On MAP07 the stage card appears, both exits lead to the break room, a death brings the CONTINUE screen, and GAME OVER throws him to the title. Gun Bonsai refuses Respec there. If the route stopped on MAP01, a plain New Game does it at once, and Gadgets gives no starting tools.
- Proof: the only test is the name: `if (run.valid && (run.state == PLAYING || run.state == CLEARED) && run.Current() ~== level.MapName)`. Nothing records that this game came through the room. For a loaded save, `if (loaded && run && run.valid) run.Save(); run = RSQAS_Run.Load();` replaces a saved "not ours" (null) with whatever the card says today. The file's own head (line 3-6) promises the opposite: "Any other map (a new game on MAP01, a save, a warp) is left exactly as the pack made it".
- Fix: a bool on a StaticEventHandler (RSQAS_Session is one): set in Go, GoHidden and Ambush.Onward; cleared in that handler's `NewGame()` (called for every new game, never for a load: ENG src/g_level.cpp:1450-1453). Enter treats a map as the route's only if the flag is set, or if `loaded` and the saved `run` was valid (then set the flag). RouteService.On asks the same flag. S
- Sure: PROVEN

### ROUTE-4: The route, the ranking and everything else kept in the config are only written on a clean quit
- Severity: HIGH (Quest above all)
- Kind: bug
- Where: run.zs:108-122 and every `nosave` cvar of CVARINFO.txt (card, rank, best, stats, slot, fallen, name, beast0-7, cast)
- What happens: on Quest he closes the game from the system menu, or the battery ends, or on either machine the game crashes: everything the route did since the program was started is gone, finished routes on the ranking too. CVARINFO.txt says "so a run is there again after the game is closed".
- Proof: the config is written only from `M_SaveDefaultsFinal` at shutdown (ENG src/d_main.cpp:2345), the wad restart (4016), `writeini`, `openconfig` and `CVar.SaveConfig()` (src/m_misc.cpp:303-319, 712-721). Teardown 24_CVARS.md:412-417: a system close on Quest makes no save call. No ZScript in the repo calls `SaveConfig` (grep).
- Fix: `CVar.SaveConfig();` (ENG wadsrc/static/zscript/engine/base.zs:697, not limited to ui) once at the end of Enter when a room was entered and the card changed, once in Go/GoHidden just before ChangeLevel, and after `Rank()`. It rewrites the whole file, so hide it there, in the change of map, and not in `Save()`. S
- Sure: PROVEN by reading; how long the write takes on Quest NEEDS A RUN

### ROUTE-5: SECRET EXIT FOUND! never comes, and a hidden map's own secret exit never adds a map
- Severity: HIGH (half of the hidden path's door is dead)
- Kind: bug
- Where: handler.zs:602, 607-611; dead because of it: handler.zs:541-546, secret.zs:185 (the "SECRET EXIT" words)
- What happens: he leaves a map by its secret exit without every secret found. No question ball waits in the room.
- Proof: `secretExit` is set in `WorldLineActivated`. The engine executes the special first and calls that event after it: ENG src/playsim/p_spec.cpp:180 `buttonSuccess = P_ExecuteSpecial(...)`, :183 `if ( buttonSuccess ) ...WorldLineActivated(...)`. Exit_Secret (p_lnspec.cpp:1093-1102) calls `SecretExitLevel` → `ChangeLevel`, which calls `WorldUnloaded` on the spot (g_level.cpp:911-915, 803-809). So `run.found = ... secretExit ? 2 : 0` is worked out and saved while `secretExit` is still false.
- Fix: `override void WorldLinePreActivated(WorldEvent e) { secretExit = !inRoom && run && e.ActivatedLine && e.ActivatedLine.special == 244 && e.Thing && e.Thing.player; }` in place of WorldLineActivated. It runs before the special (p_spec.cpp:169-171) and is set afresh by every line, so a refused exit does no harm. S
- Sure: PROVEN

### ROUTE-6: One walk into a hall with a pack missing erases the whole run
- Severity: HIGH
- Kind: bug
- Where: handler.zs:651-658
- What happens: stage 4 of 5. One evening he starts the game without that map pack (or with the other IWAD: Doom and Doom 2 share one config section) and picks Arcade Route. The room comes up with the missing maps' bare names on the boards. He walks into a hall: the card is emptied, and a new route is drawn. The only word about it is in the console. The next day, with the pack back, the run is not there.
- Proof: `if (!LevelInfo.MapExists(m)) { Console.Printf("... the route is dropped"); RSQAS_Run.Clear(); BeginBuild(); return; }`. By then the state is already PLAYING and `path` written (648-650). Nothing earlier compares the card with what is loaded, though `RSQAS_Pass.MapMark()` could. A map of the same name from another pack is played without a word.
- Fix: test the maps on offer in Offer(); if one is missing, do not let that hall take him and leave the card alone (New Route is in the options). In Go, move the MapExists test above every write to `run`. S. (What the room says then is his to word.)
- Sure: PROVEN

### ROUTE-7: A password typed and then backed out of wipes a later run
- Severity: HIGH
- Kind: bug
- Where: pass.zs:113-115; handler.zs:525-531
- What happens: he types a good password (from the title, or over a running game), is asked for the skill, and presses back. The password stays in `rsqas_pass`. He then loads his own route save, finishes the map, comes into the break room, and his run is replaced by the password's.
- Proof: `cv.SetString(s); ... Menu.SetMenu('Skillmenu', ep);`, and nothing else ever clears it but the room: `if (!loaded && pw && pw.GetString() != "") { ... pass = p; RSQAS_Run.Clear(); run = RSQAS_Run.Load(); }`. The test is not "a new game", only "not a load".
- Fix: only the menu in front ticks, so in RSQAS_PassMenu.Init and Ticker set `rsqas_pass` to "" (being ticked means the skill question was left). Or take the password only when this handler's own `NewGame()` was called. S
- Sure: PROVEN

### ROUTE-8: Every new build of the room's map makes the memory card's saves unloadable, and trying one ends the running game
- Severity: HIGH
- Kind: bug
- Where: memcard.zs:386-395, slots.zs:22-47 (nothing about the map is in the record); maps/RSQAR00-12.wad (made anew by mkroom.py)
- What happens: he saves on the card, gets a new pack with a changed room, pulls the slot out. The slot is lit as good. The load fails with "Savegame is from a different level", the room he stood in is already gone, and he is at the console. All saves made in the room are of this kind.
- Proof: ENG src/p_saveg.cpp:931-943: a different checksum or number of lines, sides or sectors is `I_Error`. The save list only checks the IWAD's name and the file that holds the map (g_game.cpp:2056-2076), so `bOldVersion || bMissingWads` stays false. Teardown 23 §8, row 19. Removing or renaming a script class that has live objects does the same.
- Fix: put a few letters of `LevelInfo.MapChecksum("RSQAR00")` (ENG doombase.zs:379) and the pack's version in the title's record; a slot with another mark is dark, and dark slots already are not loaded. S. To save the run itself: the title already holds way and seed, not the maps; writing the card's string along is M.
- Sure: PROVEN by reading that it fails

### ROUTE-9: In a headset he is not turned to face his stone, nor the hall of the dead
- Severity: MEDIUM
- Kind: bug
- Where: handler.zs:699 (`mo.A_SetAngle(180)`), fallen.zs:123 (`mo.A_SetAngle(270)`)
- What happens: after a continue he stands before the tombstone but looks north past it; after a map he comes in with his back to the violet hall. Both comments say otherwise ("it is the first thing he sees", "he comes in facing it").
- Proof: ENG src/playsim/p_actionfunctions.cpp:2906-2910: A_SetAngle returns 0 at once for a VR player's own pawn. The room's player start has angle 90 (parsed from RSQAR00.wad). Teardown 20 row 29, 27 §9.2.
- Fix: `mo.angle = 180; mo.player.resetDoomYaw = true;` in WorldTick, which runs after the pawn's own tic (ENG src/p_tick.cpp:166-171). Same with 270. S
- Sure: PROVEN

### ROUTE-10: A route's counts do not come back with its save slot
- Severity: MEDIUM
- Kind: bug
- Where: handler.zs:753-777 (RSQAS_Loaded), stats.zs:130-162
- What happens: slot 1 holds route A at stage 4. He plays route B for an hour, then loads slot 1. From the next map on, time, kills, damage and all the rest continue from B's numbers. GAME OVER shows them, and without RSQ Score the ranking score is taken from them.
- Proof: a loaded game puts only `run` back on its cvar. The room's saved RSQAS_Stats holds A's counts in `base`, but nothing writes them to `rsqas_stats`; the next map's WorldLoaded calls Fetch(), which reads the cvar.
- Fix: in RSQAS_Loaded, when `h.run && h.run.valid`: `RSQAS_Stats(...).Keep();` (in the room `now` is 0, so it writes `base`). S
- Sure: PROVEN

### ROUTE-11: Loading the save made on coming back from the last map ranks the finished route twice and leaves the tally on the boards
- Severity: MEDIUM
- Kind: bug
- Where: handler.zs:557-586; tally.zs:163-200
- What happens: the engine autosaves as he enters the room with the route won. Loaded later, Enter finds FINISHED and starts to build a new route. If more than about 30 maps are read (3 a tic, tics 3 to 12) `run` is still the finished one at tic 12, so the tally starts again and `Rank()` puts the route on the table a second time. Then the new route is offered with the tally, later the ranking, standing before its boards for the rest of the visit. A save made by hand while the tally or ranking stands does the last part always.
- Proof: tally.zs:177-181 `if (level.maptime != 12) return; ... h.run.state != FINISHED ... StartTally`. Only phase 3 looks whether the route is still finished (165-169); only RollOver() leaves phases 1 and 2, and it is called only while state is FINISHED (handler.zs:703-707).
- Fix: in Enter, a loaded room whose run is FINISHED shows ROUTE CLEAR and sets `endTic` as at line 569-573 instead of building; and in the tally keep a "ranked" mark on the run (or skip Rank when seed, score and goal are already there). For phases 1 and 2 use phase 3's test, with Wipe(). S
- Sure: PROVEN by reading; the exact tic of the autosave is LIKELY

### ROUTE-12: The final score forgets what was earned before the game was last closed
- Severity: MEDIUM
- Kind: bug
- Where: handler.zs:538, 562, 600
- What happens: with RSQ Score he wins three maps, quits, comes back by New Game, wins two. The tally and the ranking show the last two maps only.
- Proof: `if (run.pScore >= 0) run.tScore = run.pScore;` replaces, it does not add. The number is RSQ Score's running total, a field of an inventory item (Score/zscript/rsscore/tracker.zs:16, 25), and a new game gives a new pawn with 0. Kills and time are added up, so they stay right.
- Fix: note ScoreNow() when a route map begins, make pScore the difference, and `tScore += pScore`. One number more on the card, or in the handler, which is in the save. S
- Sure: PROVEN

### ROUTE-13: A map that ends by Teleport_EndGame or Teleport_NewMap throws him off the route
- Severity: MEDIUM (rare maps)
- Kind: bug
- Where: handler.zs:512-520, 589-605
- What happens: Teleport_EndGame (special 75, some GZDoom packs' last maps) goes to the title. Teleport_NewMap goes to the pack's next map, where nothing of the route is on and no exit leads back. In both cases the card says the map was won, so Arcade Route goes on from there, but his guns, gold and lives are gone. `changemap` does the same.
- Proof: special 75 calls `ChangeLevel(NULL)` (ENG p_lnspec.cpp:1203-1212), which takes the game's end sequence unless NextMap itself is one (g_level.cpp:732-744), so the room in `NextMap` is not used. WorldUnloaded does not look at `e.NextMap`.
- Checked at the same time: Exit_Normal, Exit_Secret, boss deaths, the Boss Brain (bossbrain.zs:218), the E1M8 floor and packs whose `next` is an end sequence all use NextMap/NextSecretMap and are right.
- Fix: for NewMap: when a map loads and the card is CLEARED for the map just left and ROUTE-3's flag is set, point its exits at the room and let its exit count. For EndGame: in WorldLoaded turn lines with special 75 into 243. S to M
- Sure: PROVEN by reading; which loaded packs do it is not known

### ROUTE-14: With a pack whose cluster is a hub, the break room comes back as it was left
- Severity: MEDIUM (only hub packs with cluster 1 to 12)
- Kind: bug
- Where: MAPINFO.txt (RSQAR01 to 12); depends on it: handler.zs:695, fallen.zs:114, tally.zs:177
- What happens: a pack that marks, say, cluster 1 as `hub`. RSQAR01 is in that cluster too, so the engine keeps the room's state between two maps of it. On the second visit `level.maptime` goes on from the last one. So everything asked at a fixed tic is skipped: waking at the stone (tic 2), the hall of the dead (tic 2), the tally and the ranking (tic 12; the room then leaves for the title with no ranking entry). `Darken()` lays a second set of its 48 sheets, a wall that was lowered stays down.
- Proof: ENG src/g_level.cpp:1251-1295: same cluster and CLUSTER_HUB gives FINISH_SameHub and SnapshotLevel(); src/p_saveg.cpp:977 `("maptime", maptime)`; the handlers come back from the snapshot and WorldLoaded is called with IsReopen (events.cpp:1754), which Enter does not ask.
- Fix: the word `forgetstate` in each RSQAR map block (g_level.cpp:1284-1294 then keeps no snapshot). S
- Sure: LIKELY (the reading is sure; no such pack was tried)

### ROUTE-15: The crane's 300 gold is lost if he leaves, or saves and loads, while the claw is moving
- Severity: MEDIUM
- Kind: bug
- Where: claw.zs:240-248, 43-62; handler.zs:627-628, 645-646 (only the stone and the gadget machine have Leaving())
- What happens: gold is taken as the claw starts (Pay). What it holds is handed over only at the chute, some 2 to 4 seconds later. The route map hangs next to it, and a slapped map takes him away in 26 tics. A card save in those seconds comes back with the claw at home, a new bin, and the gold spent.
- Proof: `Lay()` sets `phase = 0 ... held = null` and `Fill(0)`; Wipe gives nothing back. The arena does this right (ArenaGuard.WorldUnloaded → Leave).
- Fix: in Wipe() and in a static Leaving(): if `phase > 0 && !his`, call Give() if `won != ""`, else pay PRICE back. S
- Sure: PROVEN

### ROUTE-16: A gun carried off the bench with the off hand goes to the main hand
- Severity: MEDIUM
- Kind: bug
- Where: toys.zs:552
- What happens: he takes the turning gun with his left hand and carries it off ("and it is the gun in his hand"). The gun in his right hand is lowered and this one comes up there. If the gun shown is the one his off hand has, taking it with the main hand changes nothing on the main side.
- Proof: `if (carried && shown) mo.player.PendingWeapon = shown;` with no thought of `hand`. The engine picks the hand by the weapon: ENG player.zs:514 `hand = player.PendingWeapon.bOffhandWeapon ? 1 : 0;`, 1977.
- Fix: before it, `if (shown != mo.player.ReadyWeapon && shown != mo.player.OffhandWeapon) shown.bOffhandWeapon = hand == 1;`, and do nothing if the other hand has it. Keep `hand` until then: line 551 sets it to -1 first. S
- Sure: PROVEN for the flag; a headset run settles how it feels

### ROUTE-17: A continue used on the first map empties the counts
- Severity: LOW
- Kind: bug
- Where: handler.zs:644
- What happens: he falls on stage 1, continues, walks in again: time, kills, damage begin at 0, though stats.zs:5 says "every try at a map included".
- Proof: `if (run.row == 0 && !resume) RSQAS_Stats.Empty();` and a continue puts the state back to CHOOSING at row 0 (continue.zs:454-461).
- Fix: add `&& !run.tCont`. S
- Sure: PROVEN

### ROUTE-18: With Pistol Start on, the room sells him things that the next step takes away
- Severity: LOW
- Kind: bug
- Where: handler.zs:627-637, 645-662; gadgetmachine.zs:149
- What happens: tools bought for gold (and the ones lying in the hatch, handed over by Leaving()) are in his pockets one tic, then CHANGELEVEL_RESETINVENTORY clears them.
- Proof: ENG player.zs:2394-2398 ClearInventory; RSQGA_Tool has neither UNDROPPABLE nor UNCLEARABLE (Gadgets/zscript/rsqga/weapon.zs:25-41). Gold, score and lives are safe: RS_ScoreTracker is UNDROPPABLE.
- Fix: with Pistol Start on, have Leaving() pay back what lies in the hatch, and the machine shut (`shut`, as order.zs does). S. Which of the two is his to say.
- Sure: PROVEN

### ROUTE-19: The same password can give two players different routes
- Severity: LOW
- Kind: bug
- Where: pass.zs:4-10, 19-28; handler.zs:172-193, 325-326; roomart.zs:228-237
- What happens: the fifteen maps are the same, but their order on the tree is by health, and the health is that of the monsters loaded now (`Actor.GetReplacement`). With another monster mod the order differs, so "the same two maps" do not wait. Also: a seed typed in the console over 1,048,575 does not fit the 20 bits and gives a password for another seed (the menu stops at 999,999).
- Fix: for sorting, use fixed health numbers for the eighteen kinds (a table by editor number), not the loaded classes'. S
- Sure: PROVEN by reading

### ROUTE-20: The statistics write into other mods' projectiles
- Severity: LOW
- Kind: bug
- Where: stats.zs:291 (`mis[i].special2 = 7717`)
- What happens: the file says "Nothing here changes the game: it only looks", but each of his shots that has just burst without a hit gets special2 overwritten for one tic. A weapon set whose explosion states read special2 is upset by it.
- Fix: keep the mark in an `Array<int>` beside `mis`. S
- Sure: PROVEN that it writes; no set was found that suffers

### ROUTE-21: Closed hand after a load
- Severity: LOW
- Kind: bug
- Where: handboard.zs:515-556 (RSQAS_Grips), handler.zs:755-776
- What happens: the card saved with one hand while the other holds a trigger or grip on something: `shut` and `eaten` are in the save, and WorldLoaded, which resets them, is not called for a loaded map handler. After the load that hand counts as closed, and its next press is swallowed, until it has been pressed and let go once.
- Proof: ENG src/events.cpp:662; teardown 23 §4.1 (ui fields are saved too).
- Fix: in RSQAS_Loaded set `shut` and `near` to 0; `eaten` is ui, so clear it in UiTick when `level.maptime` was not seen before. S
- Sure: LIKELY

---

## Optimizations

### ROUTE-O1: The halls' light is worked out 290 times a tic for 32 different answers
- Severity: MEDIUM
- Kind: optimization
- Where: halls.zs:73-106, radio.zs:257-259
- Proof: parsed from RSQAR00.wad: 88 green + 88 red + 57 violet + 57 rainbow = 290 sectors. Each tic, for each: Swell (→ Beat → 4 × Volume while our song plays), 2 × Shade, 4 × SetGlow..., and Hue for the rainbow. With the 28 rings: about 318 Swell, 318 Beat, 1,270 Volume, 580 Shade and 1,160 native calls a tic, some 130,000 calls a second. It goes on while he is in the bowling room or the bar. Quest has no JIT (teardown 25, row 9).
- Fix: work out lo and hi once for each of the 4 halls × 8 bays (32 Swell, 128 Volume, 64 Shade), then only set them. Skip it all when he is east of x 448 (bar, lanes, lounge).
- Saves: about two thirds of the calls in the room's halls, all of them in the other rooms. Effort S. Sure: PROVEN counts; milliseconds NEED A RUN (`stat think`, `stat vm`)

### ROUTE-O2: Every menu page opens every loaded map again
- Severity: MEDIUM (big map collections kept as pk3)
- Kind: optimization
- Where: mainmenu.zs:72, 101-113 (CountMaps in Init; the ranking, the password and the staff roll inherit it); pass.zs:87, 102 (MapMark: one more pass on opening and one for each try)
- Proof: `LevelInfo.MapExists` is `P_CheckMapData` (ENG src/scripting/vmthunks.cpp:2758-2761) → P_OpenMapData, with READER_NEW (fs_filesystem.h:105-108). A map kept as maps/NAME.wad in a compressed pk3 is inflated whole (resourcefile.cpp:702-711, files_decompress.cpp:983-989); one in a WAD opens the file again for each of up to 11 lumps (resourcefile.cpp:690-692).
- Estimate: inflating our own 13 rooms, the ambush map and the title map (10.6 MB) took 61 ms on this machine, 5.8 ms a megabyte. A hundred 1.5 MB maps in a pk3 is most of a second at each opening of the menu, in a game too, and more on Quest. Maps in plain WADs cost next to nothing on PC.
- Fix: count once a session and keep the number, and MapMark's, in RSQAS_Session. Effort S. Sure: PROVEN path, the times are estimates

### ROUTE-O3: SecretMaps inflates our own rooms, only to throw them out
- Severity: LOW
- Kind: optimization
- Where: handler.zs:228-230
- Proof: `if (!li || !LevelInfo.MapExists(li.MapName)) continue;` stands before `if (IsRoom(a) || ...) continue;`. MapList (205-206) has it the right way round. 13 rooms of 793 KB each: about 60 ms here, in the same tic as BeginBuild, and once more when the question ball appears.
- Fix: swap the two lines. Also keep what MapList found instead of asking again for each `s`. Effort S. Sure: PROVEN

### ROUTE-O4: The two maps on offer are read three times on every entry
- Severity: LOW
- Kind: optimization
- Where: handler.zs:468-476 (Card), roomart.zs:366, routemap.zs:102; at stage 1 both halls are one map, read five times
- Proof: 2 (Card's Scan) + 2 (RoomArt) + 15 (posters) = 19 reads of whole maps for 15 maps, each cutting lumps into Strings.
- Fix: keep the last read RSQAS_MapData by name and skill in a transient array on RSQAS_Handler; poster and card take it from there. Saves 4 of 19 reads, and the two at one tic that hold up the entry. Effort S. Sure: PROVEN

### ROUTE-O5: The memory card is worked out in full while nobody can see it
- Severity: LOW
- Kind: optimization
- Where: memcard.zs:206-309
- Proof: each tic, from anywhere in the room: 2 texture lookups by name (one with a String.Format), 7 or 8 SetOrigin, 3 of them to the place the rings already have, and one dynamic light rewritten.
- Fix: return early when he is over 500 units away and `phase == IDLE` and no slots are open; set the rings' place once in Stand(). Effort S. Saves little; worth it on Quest only. Sure: PROVEN

---

## Checked and fine
- **New Game or `map` over a route map** does not mark it won: G_InitNew tells only static handlers (ENG g_level.cpp:565-567); map handlers get WorldUnloaded only from ChangeLevel. Loading a save does not either.
- **Death and restart on a route map**: CLEARED on leaving, PLAYING again when the same map loads. OK.
- **Dying in the ambush hall**: OnRoute counts RSQAMB; a continue goes to RSQAR00 (cluster 0) with `amb` 1, the room makes it 2, the same two maps are offered. Quitting there: the room makes it 2 and both halls lead to the chosen map. Saving and loading there: exits are pointed again, Again() lays the lights.
- **A fall on the hidden path**: ends the path, costs nothing, state CHOOSING at the same row. **Quitting on a hidden map**: hOn and PLAYING, so the same map is offered again.
- **Leaving in mid-game**: arena stakes come back; gadgets in the hatch are given or paid back; the kiosk's three offers are kept on the gun; poker is played for credits, not gold. (The crane is not: ROUTE-15.)
- **Finish**: the run stays FINISHED on the card, the next visit draws a new route. The halls take nobody while FINISHED. ExitLevel to EndTitle is right.
- **Cold `map RSQAR00`**: takes the card, or builds. No map readable: NO MAPS, no error.
- **Few maps**: fewer than 15 go round and round; `own > 0` guards the modulo.
- **The card's limits**: every index read from it is clamped or checked by `valid`; `hNext` by OnPath(). The ini reads and writes lines of any length (configfile.cpp:785-807), so the long `rsqas_fallen` is safe.
- **Reset All and Reset All RSQ Mods** touch only settings named by a menu row: card, ranking and best run stay.
- **RSQAS_RouteService** is read by Gun Bonsai (Respec) and Gadgets (starting tools) at single moments, never each tic. It is right on RSQAMB and in the room; wrong only through ROUTE-3. Miniboss, Gadgets and Companion name RSQAR/RSQAMB themselves and match all 13 rooms by their first letters (Companion's comment says 09; its code is right). Miniboss sees each room as a set of one map, so there is no Rank window in the room, and none is needed.
- **Cast**: letters, places, the weights and the twelve nights' table agree in number and order; the draw cannot run past the end; the memory string's signs go there and back (0-61).
- **RSQAS_HandsFull.Destroy() inside its own DoEffect**: the engine's walk goes on by `item->Inventory` (p_mobj.cpp:4005-4018), so the items behind it miss one tic. Harmless. After a map change or a load the hidden layers are given back within two tics.
- **RSQAS_ToyHands.on[32]**: numbers used are 0-10 and 12. The crane (0, 1) and the bench (1 to 10) share one number, but are 800 units apart.
- **Memory card**: the new-file line is put in and taken out in the right order; slot numbers come from the title; an older or incomplete save is dark and not loaded; a save that holds an open board closes it on load.
- **IWADs**: Doom 1's missing Doom 2 pictures are handled in Cast.Drawn, the bag and the cabinet.
- **`level.maptime == 2` on an autosave**: the save is asked for by a net command that asks for a second one (d_net.cpp:2525-2542), so by count it falls after tic 2 and the hall of the dead is already up in it. Read, not run.
- **zscript.txt order and MAPINFO handler list**: every handler in the list exists; toys are made by name, so later files are fine.
