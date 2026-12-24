# CHECK of read/screens.md

Read only. Nothing was run in the engine and no diff below was compiled. `zs/` = ArcadeSystems/zscript/rsqas/, `eng/` = /home/claude/esrc2/gzdoom/. Small offline sums: /home/claude/audit/tmp_check_screens/ (ep.py, start.py). ROUTE-n = read/route.md, which reports some of the same things.

| Finding | Verdict | Severity | Reason |
|---|---|---|---|
| SCREENS-1 letter key on the title | CONFIRMED | CRASH | the hotkey loop reads row 0 of an empty list; no guard on the way |
| SCREENS-2 New Route with a hand at the board | CONFIRMED | CRASH | `h.run` is null while the route is built, and the board is still stepped (same as ROUTE-2) |
| SCREENS-3 armed password | CONFIRMED | HIGH | nothing but the room clears `rsqas_pass` (same as ROUTE-7) |
| SCREENS-4 New Route from the title | CONFIRMED | MEDIUM | `netevent` returns when not in GS_LEVEL |
| SCREENS-5 old maps stay on the walls | CONFIRMED | MEDIUM | nothing resets RoomArt (same as ROUTE-2) |
| SCREENS-6 Dim lies under textures in VR | CONFIRMED | MEDIUM | both passes read; GL and GLES the same |
| SCREENS-7 another mod's main menu | PARTLY | LOW, not MEDIUM | true only when that mod loads after this one; the README order puts Brutal Doom first |
| SCREENS-8 ten or more episodes | CONFIRMED | MEDIUM | 9 rows = 187, 10 = 205, limit 190. The same function fails far more often: SCREENS-X1 |
| SCREENS-9 bare room after quitting in a map | CONFIRMED | MEDIUM | and the tombstone is missing too |
| SCREENS-10 "press any button" | CONFIRMED | LOW | the trigger is not turned into a menu key; the fix misses keyboard keys |
| SCREENS-11 tally over a new route | CONFIRMED | LOW | phases 1 and 2 have no check (ROUTE-11 has the wider case) |
| SCREENS-12 held map hangs in the air | CONFIRMED | LOW | Step returns before the hands once `smashed` is set |
| SCREENS-13 null state in GAME OVER | CONFIRMED | LOW | the path is real; no such monster was looked for |
| SCREENS-14 stretched on a flat screen | CONFIRMED | LOW | 2.4 across against 1.2 down at 1920 x 1080 |
| SCREENS-15 frame-timed tip panel | CONFIRMED | LOW | eased in Drawer |
| SCREENS-16 MapExists opens every map | CONFIRMED | MEDIUM | counts right; the fix as worded breaks on script scope |
| SCREENS-17 127 MB of title pictures | CONFIRMED | MEDIUM | PNG headers read again |
| SCREENS-18 340 models | CONFIRMED | MEDIUM | an upper limit: 170 a card at most |
| SCREENS-19 lookups every frame | CONFIRMED | MEDIUM | 558 letters at most, 371 on average; menu 118 |
| SCREENS-20 rising map loops | CONFIRMED | LOW | my own count: about 51,000 steps at worst |
| SCREENS-21 ring of fire constants | CONFIRMED | LOW | counts right |
| SCREENS-22 maps read again each visit | CONFIRMED | LOW | 17 full reads a visit, five visits |
| SCREENS-23 small ones | CONFIRMED | LOW | both |

New: SCREENS-X1 (HIGH), SCREENS-X2 (MEDIUM), SCREENS-X3 (LOW).

---
## Details

### SCREENS-1: CONFIRMED, CRASH
Path: a letter arrives as EV_GUI_KeyDown. M_Responder's `default:` hands it to the menu (eng/src/common/menu/menu.cpp:721-725), then RSQAS_MainMenu.OnUIEvent, then ListMenu.OnUIEvent. There `for (i = 0; i < mDesc.mSelectedItem; i++) mDesc.mitems[i]` runs with size 0. Reads of dynamic arrays are bounds checked (codegen.cpp, BOUND_R; vmexec.h).
Guards looked for and not found: a size test in ListMenu, a `mSelectedItem` reset, any row in our MENUDEF block. The first loop is safe (it tests the size); only the second aborts.
Fix: right. Menu.OnUIEvent returns false for a key anyway, so nothing is lost. Demo and mouse handling stay above it.
```diff
--- mainmenu.zs, RSQAS_MainMenu.OnUIEvent
 			if (demo) return Wake();
 		}
+		// (this page has no engine rows: the list menu's own hotkey search would read row 0 of an empty list)
+		if (ev.Type == UIEvent.Type_KeyDown) return false;
 		return Super.OnUIEvent(ev);
```

### SCREENS-2 and SCREENS-5: CONFIRMED, CRASH and MEDIUM
NetworkProcess runs even while the menu pauses the game (G_Ticker, RunNetSpecs); P_Ticker does not, so the build waits until the menu closes, and the window opens exactly then. Handlers tick in MAPINFO order: RSQAS_Handler, later RSQAS_RoomArt. With three or fewer maps to read the build ends before RoomArt's turn; with 32 maps the window is about 10 tics, with 60 about 20.
Reads of a null run: handboard.zs:73, :327, :397 (a map just ripped off; this one needs no hand), routemap.zs:91. `Him` alone tests it. No other room file reads it unguarded (memcard, secret, stone, fallen, window, gunkiosk all test).
The reader's fix is right but leaves the old board's actors: `art.hands = null` alone destroys none of them. A method that does:
```diff
--- handboard.zs, in RSQAS_HandBoard, before Step
+	// the whole board taken away at once: a new route was asked for from the menu (handler.zs NetworkProcess)
+	void Down()
+	{
+		if (at >= 0) Show(-1);
+		for (int i = 0; i < 3; i++) if (loose[i]) { loose[i].Throw((0, 0, 0)); loose[i] = null; }
+		for (int i = 0; i < bd.bits.Size(); i++) if (bd.bits[i]) bd.bits[i].Destroy();
+		for (int i = 0; i < lead.Size(); i++) if (lead[i]) lead[i].Destroy();
+		if (faceBack) faceBack.Destroy();
+		if (faceSun) faceSun.Destroy();
+		if (faceHim) faceHim.Destroy();
+	}
 	void Step()
 	{
+		if (!h.run || h.building) return;
 		int t = level.maptime;
--- handler.zs, NetworkProcess
-		if (inRoom && !leaving) { resume = false; BeginBuild(); }
+		if (inRoom && !leaving)
+		{
+			resume = false;
+			let art = RSQAS_RoomArt(EventHandler.Find("RSQAS_RoomArt"));
+			if (art && art.up) { if (art.hands) art.hands.Down(); art.hands = null; art.Redo(); }
+			BeginBuild();
+		}
```
`Redo` puts `hands` back as it found it (null), and RoomArt hangs a new board six tics after the new cards. In the punch's path `h.run` is still set for its 40 tics, so the new first line of Step does not stop it. Add SCREENS-X2's lines, or the new cards hang in the air when the rainbow wall is down.

### SCREENS-3: CONFIRMED, HIGH
Every use of `rsqas_pass`: CVARINFO, pass.zs (set), handler.zs:525-529 (read and cleared). Enter's test is "not a load", not "a new game", so any map change into the room takes it.
Fix: right. M_Ticker ticks only the menu in front (menu.cpp:885-890) and M_ClearMenus ticks none, so the password survives a skill that asks "are you sure" and the start itself. One gap: if every menu is closed at once over the skill page, that page never ticks again. Clearing it in Init as well does not close that; it is rare and I leave it.
```diff
--- pass.zs, RSQAS_PassMenu
-	override void Ticker() { Super.Ticker(); if (no > 0) no--; }
+	override void Ticker()
+	{
+		Super.Ticker();
+		if (no > 0) no--;
+		let cv = CVar.FindCVar("rsqas_pass");		// (this page is in front again: the skill question was left)
+		if (cv && cv.GetString() != "") cv.SetString("");
+	}
```

### SCREENS-4: CONFIRMED, MEDIUM
eng/src/events.cpp, CCMD(netevent), first test. The message is DMSG_SPAMMY only.
Fix: right. The label stays "New Route", so its tip key in language.rstips still fits.
```diff
--- mainmenu.zs, at the end
+// New Route: in a game the room is told; on the title there is only the card to clear
+class OptionMenuItemRSQASNewRoute : OptionMenuItemSafeCommand
+{
+	OptionMenuItemRSQASNewRoute Init(String label, String prompt = "") { Super.Init(label, 'none', prompt); return self; }
+	override bool MenuEvent(int mkey, bool fromcontroller)
+	{
+		if (mkey != Menu.MKEY_MBYes) return Super.MenuEvent(mkey, fromcontroller);
+		if (gamestate == GS_LEVEL) EventHandler.SendNetworkEvent("rsqas_new");
+		else RSQAS_Run.Clear();
+		return true;
+	}
+}
--- MENUDEF.txt
-	SafeCommand "New Route", "netevent rsqas_new", "Are you sure? The route in progress is thrown away."
+	RSQASNewRoute "New Route", "Are you sure? The route in progress is thrown away."
```

### SCREENS-6: CONFIRMED, MEDIUM
DoDim tags its quad with `vrmode->IsVR()` (v_draw.cpp, DoDim); FGLRenderer::Flush draws the tagged ones first, for each eye, then the rest; hw_draw2d.cpp skips by the tag; gles_postprocess.cpp has the same loop. IsVR is true for OpenVR and OpenXR. Textures are not tagged.
Small correction: by my sum a band goes when its top is at about y 52 and its foot at y 135; the letters stand at y 52 to 132. So it covers the whole heading.
Fix: right in idea. Do not use DTA_FillColor for it: white with full alpha is the engine's "not set" value (v_draw.cpp:1095). RQAC00.png is pure white (checked), so one picture does every color:
```diff
--- mainmenu.zs, Box
-		double sx = Screen.GetWidth() / PW, sy = Screen.GetHeight() / PH;
-		Screen.Dim(c, alpha, int(x * sx), int(y * sy), int(ceil(w * sx)), int(ceil(h * sy)));
+		// (a picture, not Screen.Dim: in a headset the engine draws every Dim before every picture)
+		let tx = TexMan.CheckForTexture("textures/rsqas/RQAC00.png", TexMan.Type_Any);
+		if (alpha <= 0 || w <= 0 || h <= 0 || !tx.IsValid()) return;
+		Screen.DrawTexture(tx, false, x, y, DTA_VirtualWidthF, PW, DTA_VirtualHeightF, PH, DTA_KeepRatio, true, DTA_DestWidthF, w, DTA_DestHeightF, h, DTA_Color, c, DTA_Alpha, alpha);
```
This cures the roll, the ranking and the password page. The title's own Dims (mainmenu.zs:334-344) must stay UNDER the marine and are right as they are. The tip panel lives in tools/rsmenu/rsmenu_template.zs and needs the same change there; it is a template for the whole series.

### SCREENS-7: PARTLY, LOW
The code does what the report says: `booted` and `song` are set only by RSQAS_MainMenu.Ticker. But it needs a later pack with its own unprotected `MainMenu`. I looked for one: Brutal Doom's MENUDEF has it (audit/tmp_arena/bd/MENUDEF.TXT:2). The order in the repo's README loads Brutal Doom long before the RSQ mods, and then ours wins. Nobody in that order meets this.
Fix: right, small, harmless.

### SCREENS-8: CONFIRMED, MEDIUM
doommenu.cpp:711-713, then the OptionMenuDescriptor. `mParam` and `mLabel` are readable by script. The owner's documented list has about six episodes, so it takes a few more map packs.
```diff
--- mainmenu.zs, FindEpisode
-		let d = ListMenuDescriptor(MenuDescriptor.GetDescriptor('EpisodeMenu'));
+		let md = MenuDescriptor.GetDescriptor('EpisodeMenu');
+		let od = OptionMenuDescriptor(md);			// (too many for the page: the engine makes an option menu of them)
+		if (od)
+		{
+			for (int i = 0; i < od.mItems.Size(); i++)
+			{
+				let s = OptionMenuItemSubmenu(od.mItems[i]);
+				if (s && StringTable.Localize(s.mLabel) ~== want) return s.mParam;
+			}
+			return -1;
+		}
+		let d = ListMenuDescriptor(md);
```
This is not enough without SCREENS-X1.

### SCREENS-9: CONFIRMED, MEDIUM
RoomArt.WorldTick's test is the only way to `up`, and nothing turns PLAYING into CHOOSING when the room is entered this way. More is missing than the report says: RSQAS_FloatToy.Mine (secret.zs:28) also wants CHOOSING, so the tombstone is not there either and no continue can be bought.
The reader's fix is right. Without the `Offered` line a slap on the neighbor poster would send him to the current map.
```diff
--- handler.zs, Enter
-		else if (run.valid && run.state == RSQAS_Run.PLAYING) { resume = true; Offer(); }
+		else if (run.valid && run.state == RSQAS_Run.PLAYING) { resume = true; prevCol = run.row > 0 ? max(0, run.path[run.row - 1]) : 0; Offer(); }
--- roomart.zs, WorldTick
-			if (!h || !h.inRoom || h.building || !h.run || !h.run.valid || h.run.state != RSQAS_Run.CHOOSING) return;
+			if (!h || !h.inRoom || h.building || !h.run || !h.run.valid || (h.run.state != RSQAS_Run.CHOOSING && !h.resume)) return;
-			Card(h.run.Offer(h.prevCol, false), -124, 0);
-			Card(h.run.Offer(h.prevCol, true), 124, 1);
+			Card(h.resume ? h.run.Current() : h.run.Offer(h.prevCol, false), -124, 0);
+			Card(h.resume ? h.run.Current() : h.run.Offer(h.prevCol, true), 124, 1);
-			oneMap = h.run.row == 0;
+			oneMap = h.run.row == 0 || h.resume;
--- handboard.zs, Offered
-		return r == h.run.row && (r == 0 || c == p || c == p + 1);
+		return r == h.run.row && (h.resume ? c == h.run.col : (r == 0 || c == p || c == p + 1));
--- secret.zs, Mine
-		return h && h.inRoom && !h.building && !h.leaving && h.run && h.run.valid && h.run.state == RSQAS_Run.CHOOSING ? h.run : null;
+		return h && h.inRoom && !h.building && !h.leaving && h.run && h.run.valid && (h.run.state == RSQAS_Run.CHOOSING || h.resume) ? h.run : null;
```
Left as it is: the middle panel and the board still frame two places of the row.

### SCREENS-10: CONFIRMED, LOW
M_Responder has no case for KEY_PAD_RTRIGGER. The fix must also cover OnUIEvent: a keyboard key in a menu comes as a UI event, not an input event. Sticks are already menu keys and never reach OnInputEvent, so "any KeyDown" does not close a page by accident.

### SCREENS-11: CONFIRMED, LOW
Local handlers get no WorldLoaded on a load (events.cpp, EventManager::WorldLoaded). ROUTE-11 describes the autosave case, where the route is also ranked twice; fix them together.

### SCREENS-12: CONFIRMED, LOW
The fix in Smash: `for (int i = 0; i < 3; i++) if (loose[i]) { loose[i].Throw(v); loose[i] = null; }`.

### SCREENS-13: CONFIRMED, LOW
If the twelfth step gives null the loop ends without the `if (!nx)` test at its top. `if (!nx) return;` before `act = nx` is enough.

### SCREENS-14, 15: CONFIRMED, LOW
For 15, `want` is only known in Drawer: keep it in a field, ease in Ticker, and draw between the last two values with System.GetTimeFrac(), or the panel will step at 35 Hz in the headset.

### SCREENS-16: CONFIRMED, MEDIUM (optimization)
vmthunks.cpp:2758-2768, p_openmap.cpp:378; READER_NEW opens the file again. The arcade cabinet in the room does it as well (toys.zs:590, 636 open the ranking).
The fix needs care: MapList and SecretMaps are `clearscope`, called from menus and from play, and may not write a field of a StaticEventHandler (play scope). Keep the lists in a plain class that the handler only holds:
```diff
+class RSQAS_MapCache { Array<String> maps; bool did; }
--- RSQAS_Session
+	RSQAS_MapCache cache;
+	override void OnRegister() { cache = new("RSQAS_MapCache"); }
--- handler.zs, MapList: first lines, and last
+		let ss = RSQAS_Session(StaticEventHandler.Find("RSQAS_Session"));
+		let mc = ss ? ss.cache : null;
+		if (mc && mc.did) { all.Copy(mc.maps); return; }
 		...
+		if (mc) { mc.maps.Copy(all); mc.did = true; }
```
CountMaps then takes the size of MapList. SecretMaps the same way.

### SCREENS-17 to 23: CONFIRMED
17: 48 x 590 x 720 and 16 x 800 x 896, four bytes a dot: 81.5 and 45.9 MB. 18: the count is a ceiling; small maps have fewer lines. If the drawing goes into a canvas, his line-by-line reveal changes, so he should see it first. 19: the reader's replay gives the same numbers again. 20: 260 walls with random starts: 51,000 steps in the worst tic.

---
## NEW

### SCREENS-X1: After starting the program, no password is accepted and TRAINING ROOM is missing until GAME START has been opened once
- Severity: HIGH (the password screen does not work from a cold start)
- Kind: bug
- Where: zs/mainmenu.zs:63, 85-98 (FindEpisode); zs/pass.zs MenuEvent (`ep < 0` is a refusal)
- What happens: start the game, PASSWORD, type a right one, take it. It goes red; the log says "made with other maps than are loaded here". TRAINING ROOM is not among the rows although RSQ Controls is loaded. Open GAME START as far as the episode list, go back, and the password is taken. TRAINING ROOM comes the next time the main menu is made.
- Proof: the engine fills the episode menu only when it is opened. M_StartupEpisodeMenu has one caller, M_SetSpecialMenu's `case NAME_Episodemenu` (eng/src/menu/doommenu.cpp:211, 226). At start-up M_CreateGameMenus calls BuildPlayerclassMenu and no episode builder (:1072-1077), and M_CreateMenus only the music and sound lists (menudef.cpp:1698). Until then the descriptor holds what MENUDEF gives it: one StaticPatch (eng/wadsrc/static/menudef.txt:197-213). FindEpisode finds no text item and returns -1. Nothing in our repo opens EpisodeMenu before that.
- Fix: have the engine build the list once, unseen, before our menu goes up, and again on demand in the password page. S
```diff
--- title.zs, UiTick
-		if (++bare > 4) { bare = 0; Menu.SetMenu('MainMenu'); }
+		if (++bare > 4)
+		{
+			bare = 0;
+			if (RSQAS_MainMenu.FindEpisode("Arcade Route") < 0) RSQAS_MainMenu.MakeEpisodes();
+			Menu.SetMenu('MainMenu');
+		}
--- mainmenu.zs, before FindEpisode
+	// the engine fills its episode list only when that menu is opened: opened and closed again, nothing of it is drawn
+	static void MakeEpisodes()
+	{
+		let was = Menu.GetCurrentMenu();
+		Menu.SetMenu('EpisodeMenu', -1000);
+		let m = Menu.GetCurrentMenu();
+		if (m && m != was) m.Close();
+	}
--- pass.zs, MenuEvent
 			int ep = FindEpisode("Arcade Route");
+			if (ep < 0) { MakeEpisodes(); ep = FindEpisode("Arcade Route"); }
```
  -1000 is the engine's own value for "no class was chosen" and leaves the player's class alone. One case to know: with a single episode in the whole load the engine goes straight on to the skill menu (which this closes), and with a single skill too it starts the game; Arcade Route beside the game's own episode makes two, so this needs a pack that clears both.
- Sure: PROVEN by reading. One look at a cold start with RSQ Controls loaded shows it (is TRAINING ROOM there?). The diff itself NEEDS A RUN.

### SCREENS-X2: With the rainbow wall down, a new route's cards hang in the open air before the hole
- Severity: MEDIUM
- Kind: bug
- Where: zs/roomart.zs:436 (`sunk = 0`), zs/handler.zs:454 (Signs), zs/handboard.zs:181-186 (Smash), zs/handler.zs:731 (New Route)
- What happens: he slaps the question ball, the wall and the three boards sink. Then he punches the route map to pieces (or takes New Route). The new route has no hidden path, so the new cards, the middle panel and the lanes' letters go up at full height where the wall no longer is, and the hall behind them leads nowhere (WorldTick wants `run.open`). ROUTE-2 names the New Route half; the punch does it today.
- Proof: the wall is lowered by SecretToy.Lower and nothing raises it. SecretToy.Step sinks the cards only while `sinking`, which became false when the wall reached the floor. Signs goes by `run.open`, false on a new run.
- Fix: remember that the wall is down, and keep boards and cards down with it, as they are while the path is open. (Raising the wall could shut him in the hall.) S
```diff
--- handler.zs
+	bool wallDown;              // the wall the boards hang on has gone down (secret.zs), whoever's route it is now
-		if (run && run.open) { Wipe(signLeft);
+		if (wallDown || (run && run.open)) { Wipe(signLeft);
--- handler.zs, Enter
-			if (!loaded) Darken();
+			if (!loaded) { Darken(); wallDown = false; }
--- secret.zs, Lower
-		if (h) h.Signs(false);
+		if (h) { h.wallDown = true; h.Signs(false); }
--- roomart.zs, WorldTick
 			up = true; clock = 0; lockedAt = 0; sunk = 0;
+			if (h.wallDown) Sink(208);
```
  (The Darken line stands one tab further left in the file.)
- Sure: PROVEN by reading

### SCREENS-X3: GAME OVER can be walked away from, and the same route ranked again
- Severity: LOW
- Kind: bug (exploit)
- Where: zs/continue.zs:521-537
- What happens: during GAME OVER, even after signing the ranking, he opens the menu and takes GAME START, Arcade Route. The card still says PLAYING, so the room offers the same map again; dying there signs a second time.
- Proof: the card is cleared only when `ends.Step()` is over, up to five seconds after the last letter and a minute if he does not sign. A new game calls WorldUnloaded only on static handlers (eng/src/g_level.cpp:567), so nothing else touches the card.
- Fix: call `RSQAS_Run.Clear();` where `phase = OVER` is set. The run object that GAME OVER reads is its own copy and stays. S
- Sure: PROVEN by reading

## Looked at and not reported
- WorldUnloaded marking a route map CLEARED on New Game or on a load: it cannot; the engine calls it there for static handlers only.
- A map at the very end of the lump list, read past its last lump (roomart.zs:99): GetFileShortName answers null past the end.
- Maps with lines and no vertexes: `ok` stays false and every drawing asks for it.
- A straight game taken over by the card, and a route lost with a pack missing: real, but ROUTE-3 and ROUTE-6 already have them.
