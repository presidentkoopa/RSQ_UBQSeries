# Checker ROUTE: the arcade structure

Read by me in full: handler, run, pass, memcard, slots, stats, fallen, cast, halls, toys, continue, tally, stone, secret, routemap, handboard, roomart, stagecard, ambush, MAPINFO.txt, zscript.txt, CVARINFO.txt, MENUDEF.txt. In part, where a path led there: gameover, claw, gadgetmachine, gunkiosk, mainmenu, order, title, radio, bestiary; Score handler/gold/awards; Gadgets hand/weapon; Gun Bonsai reroll. Engine ("ENG" = /home/claude/esrc2/gzdoom): g_level.cpp, g_game.cpp, d_main.cpp, d_net.cpp, p_setup.cpp, p_openmap.cpp, p_saveg.cpp, p_spec.cpp, p_lnspec.cpp, p_tick.cpp, p_user.cpp, events.cpp, m_misc.cpp, the two VR devices, player.zs. Small test: /home/claude/audit/tmp_check_route/a.py. No game was launched, no repo file was changed. The diffs below were not compiled.

| Finding | Verdict | Severity | Why, in a line |
|---|---|---|---|
| ROUTE-1 rainbow hall, map not loaded | CONFIRMED | CRASH | no MapExists on the whole path; the engine frees the level, then I_Error. The fix leaves words in the air: a better one below |
| ROUTE-2 New Route in the room | CONFIRMED | CRASH (narrow), wrong wall always | `h.run.row` on null in Grips/Look/Step, `run.row` in Put; no guard. Fix incomplete |
| ROUTE-3 straight game taken over | CONFIRMED | HIGH | the only test is the map's name |
| ROUTE-4 config written only on quit | CONFIRMED | HIGH | no SaveConfig in the repo, no other write in the engine |
| ROUTE-5 SECRET EXIT FOUND! never | CONFIRMED | HIGH | the special runs WorldUnloaded before WorldLineActivated |
| ROUTE-6 a missing pack erases the run | CONFIRMED | HIGH | and he is then thrown into stage 1 of the new route without choosing |
| ROUTE-7 password backed out of | CONFIRMED | HIGH | nothing clears the cvar but the room |
| ROUTE-8 new room map kills the card's saves | CONFIRMED | HIGH | checksum I_Error. The fix must not darken good old saves |
| ROUTE-9 not turned in a headset | CONFIRMED | MEDIUM | A_SetAngle returns 0 for a VR player's own pawn |
| ROUTE-10 counts do not come back with a slot | CONFIRMED | MEDIUM | nothing writes `base` to the cvar after a load |
| ROUTE-11 finished route ranked twice | PARTLY | **HIGH**, not MEDIUM | true, but it needs no save at all: see ROUTE-X1 |
| ROUTE-12 score of before the quit is lost | CONFIRMED | MEDIUM | also on GAME OVER (gameover.zs:105), which the fix misses |
| ROUTE-13 Teleport_EndGame / NewMap | CONFIRMED | MEDIUM | NextMap is not used by either |
| ROUTE-14 hub clusters | CONFIRMED by reading | MEDIUM | but `forgetstate` on the room is half a fix |
| ROUTE-15 crane's gold | CONFIRMED | MEDIUM | the proposed fix pays 300 back after a prize was given, and after a miss |
| ROUTE-16 bench gun to the wrong hand | CONFIRMED | MEDIUM | the hand comes from bOffhandWeapon |
| ROUTE-17 continue on map 1 empties the counts | CONFIRMED | LOW | the fix alone lets an older route's counts in with a password |
| ROUTE-18 Pistol Start takes what was bought | CONFIRMED | LOW | ClearInventory after Leaving() |
| ROUTE-19 same password, other route | PARTLY | LOW | not only the order: the fifteen maps can differ too |
| ROUTE-20 special2 written | CONFIRMED | LOW | it writes; nobody found who suffers |
| ROUTE-21 closed hand after a load | CONFIRMED by reading | LOW | WorldLoaded is skipped for map handlers on a load |
| ROUTE-O1 halls' light | CONFIRMED, a detail wrong | MEDIUM | 32 swells yes; the rainbow's color goes by the sector's own y (18 different), not by bay |
| ROUTE-O2 menu opens every map | CONFIRMED path | MEDIUM | milliseconds need a run |
| ROUTE-O3 SecretMaps inflates our rooms | CONFIRMED | LOW | the two lines are in the wrong order |
| ROUTE-O4 19 reads for 15 maps | CONFIRMED | LOW | 2 + 2 + 15 counted in the code |
| ROUTE-O5 memory card unseen | CONFIRMED | LOW | small |
| **ROUTE-X1** old tally over the next route | NEW | HIGH | every new route after a finished one, with 40 maps or more read |
| **ROUTE-X2** resumed run: half the room is missing | NEW | MEDIUM | four places want CHOOSING, a resumed run is PLAYING |
| **ROUTE-X3** each continue hands out free gadgets | NEW | MEDIUM | the card says CHOOSING before the player is raised |
| **ROUTE-X4** the map ends while he lies fallen | NEW | MEDIUM | counted as won, and everything he carried is gone |
| **ROUTE-X5** board punched with the rainbow wall down | NEW | MEDIUM | the wall never comes up again |
| **ROUTE-X6** GAME OVER is escaped by leaving early | NEW | LOW | the card is cleared only after the last panel |
| **ROUTE-X7** ambush save, pack gone | NEW | CRASH (rare) | the same hole as ROUTE-1, at ambush.zs:609 |
| **ROUTE-X8** New Route on a route map comes back after a death | NEW | LOW | the autosave holds the old run |
| **ROUTE-X9** a ripped poster stays in the air | NEW | LOW | Smash forgets `loose[]` |
| **ROUTE-X10** GAME OVER's walk can meet a null state | NEW | LOW | one missing guard |

Verdicts on the reader's 26: CONFIRMED 24, PARTLY 2, WRONG 0, NEEDS A RUN 0.

---

## The findings, checked

### ROUTE-1 CONFIRMED, CRASH
handler.zs:624-638. Looked for a guard in Enter (533-556 checks only `more`), in RSQAS_Run.Load, and in secret.zs Step (198 lowers the wall on `run.open` alone): none. ENG g_level.cpp:749-762 keeps an unknown name; DoCompleted's `nextlevel` is a copy (1156, 1218); G_DoWorldDone 1573 loads it; p_setup.cpp:464 frees the level, 466-470 I_Error; d_main.cpp:1227 cleans up to the console. The card was saved PLAYING with hOn, which Enter turns into CHOOSING with the same hNext, so it does repeat.
The reader's fix calls EndPath(), which sets `open` to false while the wall is down: the next Signs() (he steps toward a lane) then types the lane boards' words into the air. Keep it open and take the missing maps out; the hall then leads nowhere, and the green or red one ends it as always.
```diff
--- handler.zs GoHidden
 		if (leaving || !run || !run.valid || !run.open || run.hNext >= run.hMaps.Size()) return;
+		bool less = false;
+		while (run.hNext < run.hMaps.Size() && !LevelInfo.MapExists(run.hMaps[run.hNext])) { Console.Printf("RSQAS hidden: %s is not loaded any more", run.hMaps[run.hNext]); run.hMaps.Delete(run.hNext); less = true; }
+		if (less) run.Save();
+		if (run.hNext >= run.hMaps.Size()) return;
```

### ROUTE-2 CONFIRMED, CRASH in a narrow window; the wrong wall every time
handler.zs:731-738. Every use of `h.run` in the room was followed: secret Mine(), stone, memcard, tally, fallen, window and kiosk guard null; handboard.zs:73, 204, 327, 397 and routemap.zs:91 do not. Null lasts from the net event to BuildStep's last tic (at most 20 tics after the menu closes), so a hand has to be within 8 units of a poster then, or the posters still coming in. A null read is a CVMAbortException, caught in D_DoomLoop, D_ErrorCleanup: the session is over.
The reader's fix has three gaps: a poster held in a hand would hang in the air (X9), the rainbow wall stays down (X5), and a tally on show stays (X1).
```diff
--- handler.zs NetworkProcess
-		if (inRoom && !leaving) { resume = false; BeginBuild(); }
+		if (inRoom && !leaving)
+		{
+			resume = false;
+			let tl = RSQAS_Tally(EventHandler.Find("RSQAS_Tally"));
+			if (tl && (tl.phase == 1 || tl.phase == 2)) { tl.Wipe(); tl.phase = 0; }
+			RSQAS_SecretToy.WallUp();                           // ROUTE-X5
+			let art = RSQAS_RoomArt(EventHandler.Find("RSQAS_RoomArt"));
+			if (art) { if (art.hands) art.hands.Down(); art.hands = null; art.Redo(); }
+			BeginBuild();
+		}
--- handboard.zs, new
+	void Free3() { for (int i = 0; i < 3; i++) if (loose[i]) { loose[i].Throw((0, 0, 0)); loose[i] = null; gripTile[i] = -1; } }
+	void Down()             // taken off the wall, without the smash
+	{
+		Free3();
+		if (big) { big.Clear(); big = null; }
+		for (int i = 0; i < words.Size(); i++) if (words[i]) words[i].Destroy();
+		for (int i = 0; i < bd.bits.Size(); i++) if (bd.bits[i]) bd.bits[i].Destroy();
+		for (int i = 0; i < lead.Size(); i++) if (lead[i]) lead[i].Destroy();
+		if (faceBack) faceBack.Destroy();
+		if (faceSun) faceSun.Destroy();
+		if (faceHim) faceHim.Destroy();
+	}
--- handboard.zs Step, after the `smashed` block (a belt as well)
+		if (!h.run) return;
```
(Redo() waits by itself: RoomArt lays itself out only when `building` is over.)

### ROUTE-3 CONFIRMED, HIGH
handler.zs:512; stagecard.zs:142-143 and gunkiosk.zs:19-21 read the card a second time by name. Looked for any "came through the room" mark: none.
The reader's worry-free claim about NewGame() needed a check: a death without an autosave also restarts by G_InitNew (ENG g_game.cpp:1891-1894), which does call NewGame(). On a route map continue.zs:441-445 takes PST_REBORN back in the same tic, so DoReborn is never reached there: the flag is safe. Setting the flag in the room itself is shorter than setting it in three places.
```diff
--- mainmenu.zs RSQAS_Session
 	ui int clock;
+	bool route;                     // this game has been in the break room (handler.zs Enter)
+	override void NewGame() { route = false; }      // (called for a new game and for the title, never for a load)
--- handler.zs Enter
 		inRoom = IsRoom(level.MapName);
+		let st = RSQAS_Session(StaticEventHandler.Find("RSQAS_Session"));
+		bool cold = !loaded && st && !st.route;             // (ROUTE-12)
+		bool ours = inRoom || RSQAS_Ambush.Here() || (loaded ? run && run.valid : st && st.route);
+		if (st) st.route = ours;
@@
-			if (run.valid && (run.state == RSQAS_Run.PLAYING || run.state == RSQAS_Run.CLEARED) && run.Current() ~== level.MapName)
+			if (ours && run.valid && (run.state == RSQAS_Run.PLAYING || run.state == RSQAS_Run.CLEARED) && run.Current() ~== level.MapName)
--- stagecard.zs Place
-		let run = RSQAS_Run.Load();
-		if (!run.valid || run.state != RSQAS_Run.PLAYING || !(run.Current() ~== level.MapName)) return;
+		let rh = RSQAS_Handler(EventHandler.Find("RSQAS_Handler"));
+		let run = rh ? rh.run : null;
+		if (!run || !run.valid || run.state != RSQAS_Run.PLAYING || !(run.Current() ~== level.MapName)) return;
--- gunkiosk.zs On
 		if (level.MapName.Left(4) ~== "rsqa") return 1;
+		let st = RSQAS_Session(StaticEventHandler.Find("RSQAS_Session"));
+		if (!st || !st.route) return 0;
```
Saves from before the fix: a route save holds a valid run and still counts, a straight one holds none. Gadgets asks at PlayerEntered, before WorldLoaded: right, the flag is still the room's.

### ROUTE-4 CONFIRMED, HIGH
M_SaveDefaults is called from d_main.cpp:2345, 4016 and m_misc.cpp:306, 318, 714, 720 only. `CVar.SaveConfig()` is a plain native static, allowed in play. No repo script calls it.
```diff
--- handler.zs
-	override void WorldLoaded(WorldEvent e) { Enter(false); }
+	override void WorldLoaded(WorldEvent e) { Enter(false); if (inRoom) CVar.SaveConfig(); }     // (hidden in the change of map)
--- handler.zs GoHidden and Go, just before level.ChangeLevel(m, 0, fl);
+		CVar.SaveConfig();
--- tally.zs StartTally, after `place = ...`
+		CVar.SaveConfig();
--- continue.zs phase OVER, after RSQAS_Run.Clear();
+			CVar.SaveConfig();
```
How long the write takes on Quest: one run with a stopwatch in the log.

### ROUTE-5 CONFIRMED, HIGH
ENG p_spec.cpp:169-171 (pre), 180 (special), 183 (event). LS_Exit_Secret, SecretExitLevel, ChangeLevel, WorldUnloaded, all inside line 180. No other place sets `secretExit`. Fix good as written: the pre event is per line and the unload follows it at once. It is the same event stats.zs already uses. The one thing left unseen is a script's own secret exit, as the comment says.
```diff
--- handler.zs
-	override void WorldLineActivated(WorldEvent e)
+	override void WorldLinePreActivated(WorldEvent e)       // (the special itself unloads the map: after it is too late)
 	{
-		if (!inRoom && run && e.ActivatedLine && e.ActivatedLine.special == 244 && e.Thing && e.Thing.player) secretExit = true;
+		secretExit = !inRoom && run && e.ActivatedLine && e.ActivatedLine.special == 244 && e.Thing && e.Thing.player;
 	}
```

### ROUTE-6 CONFIRMED, HIGH, and worse than told
After the drop `leaving` is false and he stands past LANE_GO. The new route takes at most 20 tics to build; on the next tic WorldTick finds him in the dark and calls Go(): he is on stage 1 of a route he never saw. Fix must not write anything and must not print 35 lines a second.
```diff
--- handler.zs Go
 		if (leaving || !run || !run.valid) return;
+		{
+			// the pack may be missing tonight: then nothing is touched, and the run waits for it
+			int c = resume ? run.col : run.row == 0 ? 0 : prevCol + (right ? 1 : 0);
+			String want = run.maps[RSQAS_Run.Index(run.row, c)];
+			if (!LevelInfo.MapExists(want)) { if (level.maptime % 70 == 0) Console.Printf("RSQAS route: %s is not loaded; the route waits for it", want); return; }
+		}
 		if (!resume) { run.col = run.row == 0 ? 0 : prevCol + (right ? 1 : 0); }
@@
-		if (!LevelInfo.MapExists(m))
-		{
-			Console.Printf("RSQAS route: %s is not loaded any more; the route is dropped", m);
-			RSQAS_Run.Clear();
-			BeginBuild();
-			return;
-		}
```
Coming from a slap on the board (`going` stays set) he sees the board dark and nothing happens; set `going = -1` when Go returns without `h.leaving`. If the pack is gone for good, New Route in the options is the way out. What the room says is his to word.

### ROUTE-7 CONFIRMED, HIGH
pass.zs:113, handler.zs:525-531. Only the menu in front ticks (ENG menu.cpp:885-890), so the reader's first fix is right. Its alternative (only when NewGame() was called) is not enough: back out of the password, then GAME START, Arcade Route to go on with his own run, and the run is still replaced.
```diff
--- pass.zs RSQAS_PassMenu
 		mine = RSQAS_Pass.Make(RSQAS_Run.Load());
+		Forget();
 	}
-	override void Ticker() { Super.Ticker(); if (no > 0) no--; }
+	static void Forget() { let cv = CVar.FindCVar("rsqas_pass"); if (cv && cv.GetString() != "") cv.SetString(""); }
+	override void Ticker() { Super.Ticker(); if (no > 0) no--; Forget(); }     // (this page in front again: the skill question was left)
```

### ROUTE-8 CONFIRMED, HIGH
ENG p_saveg.cpp:931-943; G_CheckSaveGameWads (g_game.cpp:2054-2076) looks at file names only. The run card is not touched by a failed load, so the route survives; the saves and the running session do not. All 13 rooms have the same TEXTMAP (hashed), so one mark serves all.
The reader's fix as worded ("a slot with another mark is dark") would darken every good save made before the fix, which has no mark. A record without a mark must stay as it is now.
```diff
--- slots.zs SlotOf
-		return f.Size() == 6 && n >= 1 && n <= RSQAS_SlotBoard.SLOTS ? n : 0;
+		return (f.Size() == 6 || f.Size() == 7) && n >= 1 && n <= RSQAS_SlotBoard.SLOTS ? n : 0;
--- slots.zs Title (one parameter more, `String mark`, last)
-... String.Format("  %s.%d.%d.%d.%d.%d", w, rank, lives, score, fam, tier);
+... String.Format("  %s.%d.%d.%d.%d.%d.%s", w, rank, lives, score, fam, tier, mark);
--- slots.zs Read
-		if (f.Size() != 6) return r;
+		if (f.Size() != 6 && f.Size() != 7) return r;
--- slots.zs Found
-... rec[slot] = RSQAS_SlotRec.Read(title, dark); }
+... { Array<String> f; title.Split(f, "."); rec[slot] = RSQAS_SlotRec.Read(title, dark || (f.Size() == 7 && f[6] != home.RoomMark())); } }
--- memcard.zs
+	transient String roomMark1;         // (one read of the room's map, kept)
+	String RoomMark() { if (roomMark1 == "") roomMark1 = LevelInfo.MapChecksum("RSQAR00").Left(6); return roomMark1; }
--- memcard.zs SaveTo: pass RoomMark() to Title
```
(The seed and the way hold no dot, so splitting the whole title gives 7 parts.) The title's own load screen still offers such a save, and a removed script class still breaks one: both stay.

### ROUTE-9 CONFIRMED, MEDIUM
p_actionfunctions.cpp:2904-2910. P_PlayerThink clears `player.resetDoomYaw` before WorldTick runs (p_tick.cpp:164-171, player.zs:1344), so set in WorldTick it lasts until the frames that read it (gl_openvr.cpp:2492-2504, hw_openxrdevice.cpp:554-566); the engine's own turn180 does the same. Good without a headset too.
```diff
--- handler.zs:699
-			mo.A_SetAngle(180);
+			mo.angle = 180; mo.player.resetDoomYaw = true;      // (A_SetAngle does nothing to a player in a headset)
--- fallen.zs:123
-		if (up && mo && !h.run.woke) mo.A_SetAngle(270);
+		if (up && mo && !h.run.woke) { mo.angle = 270; mo.player.resetDoomYaw = true; }
```

### ROUTE-10 CONFIRMED, MEDIUM
```diff
--- handler.zs RSQAS_Loaded, after h.Enter(true);
+		let sc = RSQAS_Stats(EventHandler.Find("RSQAS_Stats"));
+		if (sc && h.inRoom && h.run && h.run.valid) sc.Keep();
```
On a route map it is not needed (the map's own end writes base + now), so ask for the room.

### ROUTE-11 PARTLY: HIGH
What is written is true. But the cause is wider: BeginBuild() leaves `run` on the FINISHED route until the build is over, and tally.zs:179 does not ask `h.building`. No save is needed. See ROUTE-X1, with one fix for both.

### ROUTE-12 CONFIRMED, MEDIUM
RS_ScoreService "score" is `displayScore`, a field of an inventory item; a new pawn has 0. Kept over maps (startmode 3). gameover.zs:105 uses the bare running total too, so a GAME OVER after a restart is ranked too low as well. An offset set when he comes back by New Game is less work than a difference for each map, and keeps the points of a failed try as now.
```diff
--- run.zs
+	int sOff;                           // the score of the evenings before: RSQ Score begins at nothing with every new game
@@ Load
 				if (h.Size() > 8) r.amb = clamp(h[8].ToInt(10), 0, 2);
+				if (h.Size() > 9) r.sOff = h[9].ToInt(10);
@@ Save
-... String.Format("|%d,%d,%d,%d,%d,%d,%s,%d,%d", held, bought, found, open, hOn, hNext, hid, woke, amb));
+... String.Format("|%d,%d,%d,%d,%d,%d,%s,%d,%d,%d", held, bought, found, open, hOn, hNext, hid, woke, amb, sOff));
--- handler.zs Enter, in the room, after run = RSQAS_Run.Load() (`cold`: ROUTE-3)
+		if (inRoom && cold && run.valid && run.state != RSQAS_Run.CLEARED && run.sOff != run.tScore) { run.sOff = run.tScore; run.Save(); }
--- handler.zs 538 and 562
-			if (run.pScore >= 0) run.tScore = run.pScore;
+			if (run.pScore >= 0) run.tScore = run.sOff + run.pScore;
--- gameover.zs 105
 		int s = RSQAS_Handler.ScoreNow();
+		if (s >= 0 && run) s += run.sOff;
```
Old cards have nine fields there and load with 0.

### ROUTE-13 CONFIRMED, MEDIUM (rare maps)
p_lnspec.cpp:1111-1125 and 1203-1212; ChangeLevel(NULL) takes DefaultEndSequence unless NextMap is a sequence. Scripts that call ChangeLevel or Teleport_NewMap themselves do the same, and no line can catch those.
```diff
--- handler.zs Enter, in the route map's branch
+				// a line that ends the game leads to the room, as every other way out does
+				for (int i = 0; i < level.Lines.Size(); i++) if (level.Lines[i].special == 75) { level.Lines[i].special = 243; level.Lines[i].args[0] = 0; }
```
Turning 74 (Teleport_NewMap) into 243 the same way would make "one route map is one map" true for hub packs as well; args[0] has to be cleared or he starts at a spot that does not exist. That one is his to say.

### ROUTE-14 CONFIRMED by reading, MEDIUM
g_level.cpp:1241-1295. The reader's fix cures the room only. The route map's own snapshot is kept too: after a CONTINUE he goes back into a map whose monsters are as dead as he left them, its clock running on, where any other pack starts it afresh. Leave a hub by the room of cluster 0 and the engine drops every snapshot (G_ClearSnapshots, 1297). Keep `forgetstate` in the 13 blocks as a belt.
```diff
--- handler.zs
+	// (a hub's maps are kept as they were left while he stays in the hub's cluster, and the room with them: from those he goes to the room of no cluster)
+	static String RoomHere() { return RoomFor((level.clusterflags & Level.CLUSTER_HUB) ? 0 : level.cluster); }
-				String j = RoomFor(level.cluster);
+				String j = RoomHere();
--- continue.zs 464 and 543: RSQAS_Handler.RoomFor(level.cluster) -> RSQAS_Handler.RoomHere()
--- MAPINFO.txt, each RSQAR block
+	forgetstate
```
Cost: a hub cluster that has an exit text shows it.

### ROUTE-15 CONFIRMED, MEDIUM
claw.zs:240-248, 59. The reader's fix is wrong: in phase 5 the prize is already given and `won` is "" (Give, 284), and after a miss `won` is "" as well (265-266), so "else pay PRICE back" gives 300 gold for nothing in both. And Give() on leaving puts a gun on the floor of a room he is no longer in. Pay back whenever something was still owed.
```diff
--- claw.zs, new
+	// left, or loaded, in the middle of a grab: what it still owed him is paid back
+	void Settle()
+	{
+		if (!his && (phase == 1 || (phase >= 2 && phase <= 4 && won != "")))
+		{
+			let b = Bank();
+			if (b) b.GetInt("gold.add", "LUCKY CLAW", PRICE, 0, Me()); else if (grabs > 0) grabs--;
+		}
+		phase = 0; won = "";
+	}
+	static void Leaving()
+	{
+		let r = RSQAS_Toys(EventHandler.Find("RSQAS_Toys"));
+		if (!r || multiplayer) return;
+		for (int i = 0; i < r.toys.Size(); i++) { let c = RSQAS_CraneToy(r.toys[i]); if (c) c.Settle(); }
+	}
-	override void Wipe() { Hush(); ...
+	override void Wipe() { Settle(); Hush(); ...
--- handler.zs GoHidden and Go, beside the other two
+		RSQAS_CraneToy.Leaving();
```
(Wipe is called only from RSQAS_Toys.Again, after a load. Lay sets `free` from `grabs` afterwards.)

### ROUTE-16 CONFIRMED, MEDIUM
player.zs:514, 1972-1990. Hand 0 is always the main hand, left-handed too.
```diff
--- toys.zs 551-552
-			hand = -1;
-			if (carried && shown) mo.player.PendingWeapon = shown;
+			int by = hand;
+			hand = -1;
+			if (carried && shown && shown != mo.player.ReadyWeapon && shown != mo.player.OffhandWeapon) { shown.bOffhandWeapon = by == 1; mo.player.PendingWeapon = shown; }
```

### ROUTE-17 CONFIRMED, LOW
The fix `&& !run.tCont` alone is not safe: a password for stage 1 with a continue used has tCont > 0 and row 0, BuildStep empties the counts only for row > 0, so the counts of the route before would run on. Empty when a route is built, always (`RSQAS_Stats.Empty();` in place of handler.zs:339), and let Empty() also zero `base` and `now` of the handler, or ROUTE-10's Keep() would write the old ones back from a card save made on stage 1.

### ROUTE-18 CONFIRMED, LOW. player.zs:2394-2398 runs after Leaving(). Either way is his to choose.

### ROUTE-19 PARTLY, LOW
Not only the order. Scan (138) calls a map a boss map when its Cyberdemons are half of `d.health`, and `d.health` is the loaded monsters'. That flag feeds the limit of five boss maps in BuildStep, so another monster mod can change which fifteen are taken. A fixed table for sorting must be used in that line as well (the HP shown on the boards should stay the real one). It changes what every seed and password of today gives.

### ROUTE-20, ROUTE-21 CONFIRMED, LOW. Fixes good.

### Optimizations
- O1: counts right (88 + 88 + 57 + 57, 28 rings). The 57 rainbow sectors have 18 different middles, so keep their Hue by sector (or by those 18) and cache only the swell: 32 Swell, 48 Shade for the three halls, 18 Hue + 18 Shade for the rainbow. When it is skipped (he is east), RSQ Glow In The Dark's own colors go into the halls and are put right on the first tic back: nobody sees it.
- O2: P_CheckMapData opens a reader for each lump and drops it (p_openmap.cpp:114-260, 380). Keep the count in RSQAS_Session. The title's demo opens the ranking and the roll every 30 seconds, so it is paid there too.
- O3, O4, O5: right. For O4 the first read (Offer) is a counting one: it has to become a full one to be of use to the others.

---

## New findings

### ROUTE-X1: After a finished route, the next one begins with the old route's tally on its boards, and the old route goes on the ranking a second time
- Severity: HIGH
- Kind: bug
- Where: tally.zs:175-182; handler.zs:586, 240-263, 327
- What happens: he finishes a route and sees it out to the title. Later he picks Arcade Route again. The card says FINISHED, so a new route is drawn, three maps a tic. With 40 or more maps to read (two megawads, or one small pack and Doom 2's own) the drawing is not over at tic 12: the old route's ROUTE CLEAR, its figures and then the ranking come up over the two new cards and stay for the whole visit, and the route takes a second place of the five on the ranking. It happens every time.
- Proof: Enter: `else BeginBuild();		// no run, or a finished one`, and `run` stays what Load() gave until BuildStep's `run = new("RSQAS_Run")`. Tally: `if (level.maptime != 12) return; ... if (!h || !h.inRoom || !h.run || !h.run.valid || h.run.state != RSQAS_Run.FINISHED) return;`: `h.building` is not asked. RSQAS_Handler comes before RSQAS_Tally in the list, the first WorldTick is at maptime 0, so 13 steps = 39 maps are done by then (a.py: 40 is the fewest that shows it); SAMPLE is 60. RollOver(), the only way out of phases 1 and 2, is called only while the state is FINISHED. Rank() has no look at whether the route is there.
- Fix (ROUTE-11 with it):
```diff
--- tally.zs WorldTick
-			if (!h || !h.inRoom || !h.run || !h.run.valid || h.run.state != RSQAS_Run.FINISHED) return;
+			if (!h || !h.inRoom || h.building || !h.run || !h.run.valid || h.run.state != RSQAS_Run.FINISHED) return;
--- run.zs Rank, after Ranking(n, sc, sd, g);
+		for (int i = 0; i < sc.Size(); i++) if (sc[i] == score && sd[i] == seed && g[i] == goal) return i;      // (it is on it already: a save loaded)
--- handler.zs Enter, before `else BeginBuild();`
+		else if (loaded && run.valid && run.state == RSQAS_Run.FINISHED)       // a save made at a route's end: its tally again, then the title
+		{
+			uHead = "ROUTE CLEAR"; uSub = String.Format("SEED %06d", run.seed);
+			uLeft1 = ""; uLeft2 = ""; uLeft3 = ""; uRight1 = ""; uRight2 = ""; uRight3 = "";
+			building = false; endTic = level.maptime + END_WAIT;
+			Signs();
+		}
--- tally.zs, new; called from RSQAS_Loaded after h.Enter(true)
+	void Again()            // (its pictures are in no save)
+	{
+		Wipe();
+		if (phase == 3) { if (roll) roll.Wipe(); roll = null; phase = 4; }
+		else if (phase == 1 || phase == 2) StartRanking();
+	}
```
  Effort S.
- Sure: PROVEN by reading and arithmetic

### ROUTE-X2: When he comes back to a route he quit in the middle of a map, half the break room is missing
- Severity: MEDIUM
- Kind: bug
- Where: roomart.zs:427; secret.zs:28 (Mine, used by the tombstone too); fallen.zs:116; handler.zs:585
- What happens: he quits on a map, the usual way to stop, and later picks Arcade Route. The two lanes lead back to the map, but no cards on the north wall, no holograms, no route map on the west wall, no tombstone (he cannot buy a continue) and nobody in the violet hall.
- Proof: Enter leaves the state at PLAYING and sets only `resume`. All three ask `h.run.state != RSQAS_Run.CHOOSING`; RoomArt gives up after 40 tries. The memory card, which asks only for "not FINISHED", is there. No note in the handoffs says it is meant.
- Fix:
```diff
--- handler.zs Enter
-		else if (run.valid && run.state == RSQAS_Run.PLAYING) { resume = true; Offer(); }
+		else if (run.valid && run.state == RSQAS_Run.PLAYING) { resume = true; prevCol = run.row > 0 ? max(0, run.path[run.row - 1]) : 0; Offer(); }
--- roomart.zs WorldTick
-... || h.run.state != RSQAS_Run.CHOOSING) return;
+... || (h.run.state != RSQAS_Run.CHOOSING && !h.resume)) return;
-			Card(h.run.Offer(h.prevCol, false), -124, 0);
-			Card(h.run.Offer(h.prevCol, true), 124, 1);
+			Card(h.resume ? h.run.Current() : h.run.Offer(h.prevCol, false), -124, 0);
+			Card(h.resume ? h.run.Current() : h.run.Offer(h.prevCol, true), 124, 1);
-			oneMap = h.run.row == 0;
+			oneMap = h.run.row == 0 || h.resume;
--- handboard.zs Offered, first line
+		if (h.resume) return i == RSQAS_Run.Index(h.run.row, h.run.col);
--- secret.zs Mine and fallen.zs:116: `state == CHOOSING` becomes `(state == CHOOSING || h.resume)`
```
  Effort S. (Pulling the map he must go back to off the board would then swap it. Offered tiles can be swapped on any stage already; whether here too is his to say.)
- Sure: PROVEN by reading; one New Game on a card that says PLAYING shows it

### ROUTE-X3: Every continue fills his pockets with free gadgets
- Severity: MEDIUM (RSQ Gadgets with its own default, Start With Three of Each)
- Kind: bug
- Where: continue.zs:461-463; gunkiosk.zs:21; Gadgets/zscript/rsqga/hand.zs:192, 204
- What happens: he falls, presses fire, and stands in the break room with up to three of each gadget. The machine there sells them for 20 to 200 gold, and "nothing is given there" is Gadgets' own rule for a route. The end of a hidden path by a fall does it too.
- Proof: `r.state = RSQAS_Run.CHOOSING; r.Save();` and only then `players[who].Resurrect();`. ENG p_user.cpp:754 Resurrect calls PlayerRespawned; Gadgets: `override void PlayerRespawned(PlayerEvent e) { Equip(e.PlayerNumber); }`, stopped only by OnRoute(), which reads the card: state 0 is not PLAYING, the map is not one of ours, answer 0. rsqga_start is true by default. In the ambush hall the map's name saves it.
- Fix: raise him first.
```diff
--- continue.zs phase BACK
 			phase = GONE;
+			if (mo && mo.health <= 0) players[who].Resurrect();         // (while the card still says he is on the route: other mods ask as he gets up)
 			let hh = RSQAS_Handler(EventHandler.Find("RSQAS_Handler"));
@@
-			if (mo && mo.health <= 0) players[who].Resurrect();
 			level.ChangeLevel(...
```
  Effort S.
- Sure: PROVEN by reading

### ROUTE-X4: If the map ends by itself while he lies fallen, it counts as won and he loses everything he carries
- Severity: MEDIUM (Icon of Sin maps, and maps that end by a boss's death or a script)
- Kind: bug
- Where: handler.zs:589-605
- What happens: he kills the Boss Brain and dies in its last explosions, or a cube lands on him. The brain's death ends the map a few seconds later, in the middle of CONTINUE?. No continue is taken, the map is won, and in the room he has a pistol: guns, gold, lives and Gun Bonsai's levels are gone.
- Proof: bossbrain.zs:188-218 calls ExitLevel with no look at the player. ENG g_level.cpp:1613 `// Only living players travel. Dead ones get a new body`, 1406 PST_DEAD becomes PST_ENTER. WorldUnloaded marks CLEARED whatever his health; continue.zs has no WorldUnloaded.
- Fix:
```diff
--- handler.zs WorldUnloaded
 		if (!(run.Current() ~== level.MapName)) return;
+		// the map ended by itself while he lay there: he gets up, or the engine gives him a new body with empty pockets
+		if (!multiplayer && players[consoleplayer].mo && players[consoleplayer].mo.health <= 0) players[consoleplayer].Resurrect();
 		run.state = RSQAS_Run.CLEARED;
```
  The continue screen's own way (Resurrect, then ChangeLevel) does the same thing one line apart. GAME OVER has set `run` to null and is not touched. Effort S. Whether such a map should cost him a continue is his to say.
- Sure: PROVEN by reading

### ROUTE-X5: The board punched to pieces while the rainbow hall is open: the wall stays down for the new route
- Severity: MEDIUM
- Kind: bug
- Where: handboard.zs:178-188; handler.zs:731-738; secret.zs:147-157, 198
- What happens: the hall is open, he punches the board. The new route's boards and cards hang in the air where the wall was, and the rainbow hall leads nowhere for the rest of the visit.
- Proof: nothing raises sector tag 11 (grep for CreateFloor: secret.zs lowers it, ambush.zs has its own). The new run has `open` false, so Signs() writes the lane boards at y 256.5 and RoomArt starts again with `sunk = 0`; WorldTick lets nobody through without `run.open`.
- Fix:
```diff
--- secret.zs RSQAS_SecretToy, new
+	// a new route: the wall comes up again
+	static void WallUp()
+	{
+		let r = RSQAS_Toys(EventHandler.Find("RSQAS_Toys"));
+		for (int i = 0; r && i < r.toys.Size(); i++)
+		{
+			let t = RSQAS_SecretToy(r.toys[i]);
+			if (!t) continue;
+			t.opened = false; t.sinking = false;
+			let s = t.Slab();
+			double z = s ? s.floorplane.ZatPoint(s.centerspot) : TALL;
+			if (z < TALL - 0.5) level.CreateFloor(s, Floor.floorRaiseByValue, null, 8.0, TALL - z);
+		}
+	}
--- handboard.zs Step, before h.BeginBuild(true);
+			RSQAS_SecretToy.WallUp();
```
  A slab still on its way down refuses a second mover: the punch takes 40 tics and the way down about 120, so call it again from RoomArt's lay-out if `!h.run.open`. Effort S.
- Sure: PROVEN by reading; how it looks needs the rig

### ROUTE-X6: GAME OVER can be escaped by leaving before its last panel is gone
- Severity: LOW
- Kind: bug
- Where: continue.zs:524-537
- What happens: with no continue left he presses New Game, or quits, while the three panels stand. The card still says PLAYING: Arcade Route takes him back to the same map. If he had already put his letters in, the run is on the ranking and goes on.
- Proof: `if (ends && ends.Step()) return;` comes before `RSQAS_Run.Clear();`; HOLD is 5 seconds after the last letter, PATIENCE a minute.
- Fix: `RSQAS_Run.Clear();` right after `ends = RSQAS_GameOver.Begin(...)`; the handler's own `run` object goes on feeding the panels. S
- Sure: PROVEN

### ROUTE-X7: A save made in the ambush hall, loaded without the pack of the map he chose, drops to the console at the end of the fight
- Severity: CRASH (rare)
- Kind: bug
- Where: ambush.zs:601-609 (Onward)
- What happens: the save loads, since its map is ours. He wins the fight, walks on, "Unable to open map".
- Proof: `level.ChangeLevel(m, 0, CHANGELEVEL_NOINTERMISSION);` with no MapExists; G_CheckSaveGameWads asks for the IWAD and the file of RSQAMB only. The engine path is ROUTE-1's.
- Fix:
```diff
--- ambush.zs Onward
 		String m = run.Current();
+		if (!LevelInfo.MapExists(m)) { Console.Printf("RSQAS ambush: %s is not loaded: back to the room", m); m = RSQAS_Handler.RoomFor(0); }
```
  (The run stays PLAYING on that map; the room offers it again, and ROUTE-6's guard holds there.) S
- Sure: PROVEN by reading

### ROUTE-X8: New Route chosen on a route map is undone by the next death
- Severity: LOW
- Kind: bug
- Where: handler.zs:731-738, 499
- What happens: the card is emptied and the map goes on as an ordinary one. He dies; the engine loads its autosave of entering that map; the old route is back. Chosen in the ambush hall, he goes on to the old route's map as an ordinary map.
- Proof: OnRoute() is false without a run, so DoReborn runs (g_game.cpp:1885-1888); the autosave's handler has a valid run and Enter(true) saves it to the card.
- Fix: `else if (!multiplayer) level.MakeAutoSave();` at the end of NetworkProcess when he is on a map and alive. S
- Sure: PROVEN by reading

### ROUTE-X9: A poster held in one hand while the other punches the board stays in the air
- Severity: LOW
- Kind: bug
- Where: handboard.zs:407-437, 178-188
- What happens: from the punch on, Step returns early, so nothing calls Follow or Throw; after 40 tics the board is dropped. The held poster hangs where it was until he leaves the room.
- Proof: RSQAS_LooseTile.Tick ages and falls only `if (!held)`; Smash loosens the fifteen places, not `loose[]`.
- Fix: `Free3();` (ROUTE-2's diff) at the top of Smash. S
- Sure: PROVEN

### ROUTE-X10: GAME OVER's monster can run off the end of its frames
- Severity: LOW (a script abort, but it wants twelve empty frames in a row that end exactly there)
- Kind: bug
- Where: gameover.zs:199-215
- Proof: the loop's last act is `nx = nx.NextState;`; after the twelfth it is not looked at again: `act = nx; actTics = act.Tics ...`.
- Fix: `if (!nx) nx = see; if (!nx) return;` before `act = nx;`. S
- Sure: PROVEN by reading, never seen

---

## Looked at and found right
- A map pack with `clearepisodes` takes Arcade Route off the New Game list only when it is loaded after this pack. The README's order puts the map first.
- An autosave made while a new route is being drawn: the draw goes on from the save with the same dice, so it ends as the same route.
- Every index read from the card: `col <= row`, `prevCol + 1` at most the row's last place, hNext by OnPath().
- MemCard: slot numbers, the engine's new-file line put in and taken out, an overwrite by file name; no save is possible while he is dead.
- Cast: every array and place; the ambush's `amb` 0, 1, 2 through death, quit, save and load.
- The reader's "Checked and fine" list: the entries on G_InitNew, the ambush, the hidden path's fall and quit, NO MAPS and the card's limits were followed again and hold.
