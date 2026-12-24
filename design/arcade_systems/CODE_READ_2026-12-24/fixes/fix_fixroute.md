# fixroute: report (copy /home/claude/L/fixroute, detached HEAD, 8 commits on 83f9e04f8, nothing pushed)

Files are in ArcadeSystems/zscript/rsqas/. No map was run: every fix is compiled and loaded (check.sh), and its logic was tried offline, the bug before and the cure after, in /home/claude/audit/tmp_fixroute/trial.py (all as expected) and roommark.py. Nothing below was played.

### ROUTE-1: FIXED (commit 4a8e01cfd)
- handler.zs:637-646 (GoHidden).
- A map of the hidden path that is not loaded is taken off the path and the card saved, before the leaving presents and before ChangeLevel. With none left the rainbow hall takes nobody; the green or red hall ends the path as always. The run is never erased.
- Tried: trial.py (before: ChangeLevel to a missing map; after: the next loaded one, or he stays and nothing is given). Not tried: the room itself with a pack missing.
- With all its maps gone the hall stands open and leads nowhere, with no word in the room: what it should say is his.
- Other fixers: the same hole in ambush.zs Onward (ROUTE-X7) is already closed in fixambush's copy (f5150312e); it sends him to the room, where ROUTE-6's guard holds.

### ROUTE-6 with GOLD-11: FIXED; what the room says NEEDS HIS WORD (commit c5a41f5cf)
- handler.zs:664-669 (Go; the old "route is dropped" block at the old 652-658 is gone), handboard.zs:221-227.
- The chosen map is tested first, by the run's own Current()/Offer(). If it is not loaded, Go returns: nothing given (stone, gadget machine), nothing written, no counts emptied, the card untouched; a console line every two seconds. A board that was slapped comes back lit and can be used again.
- Tried: trial.py (before: card erased, presents given, new route; after: card kept, no presents, he stays; with the map loaded both the same; the map tested is the map gone to for every place on the tree). Not tried in the room.
- HIS WORD: with the pack missing both halls now take nobody and only the console says why. New Route in the options is the way out. A sign in the room needs his words.
- Other fixers: GOLD-11's second half, the dead hand at gadgetmachine.zs:219 (`holds[v.by]`), is fixgold's file. It can no longer be reached by this path (Leaving() is only called when he really leaves), so nothing there has to change with this.

### ROUTE-2 / SCREENS-2 / SCREENS-5: FIXED (commit 13ebbddbc)
- handler.zs:101, :455, :758-768 (NetworkProcess); handboard.zs:175-187 (new TakeDown), :203; roomart.zs:437; secret.zs:154.
- New Route in the room now takes down the old tally or ranking, the hand board (a held poster is let go, its hologram and words removed), the cards and holograms (RoomArt.Redo, which lays out again by itself once the new route is built), then builds. HandBoard.Step returns when there is no run.
- The wall: the two checkers disagree. ROUTE's diff raises the rainbow wall again (WallUp); SCREENS warns that raising it can shut him in the hall. I heeded the warning and took SCREENS-X2's lines: the handler remembers the wall is down (`wallDown`), and a new route's boards and cards are down with it instead of hanging in the air. Side effect: the same four lines also cure the punched-board half (ROUTE-X5 / SCREENS-X2), which I was not given.
- Deviation, small: the tally is also wiped when the staff roll has begun (phase 3), which the checker's diff left standing until the roll goes dark.
- Tried: trial.py (before: a hand on the board aborts on the first tic with 60 maps, the old board stays with 3; after: board down, new one hung). Not tried: how it looks, and the wall case, need the rig.
- Old saves: `wallDown` is a new saved field, false in an old save; a save with the path open sets it again through Lower().

### ROUTE-3 / GOLD-2: FIXED (commit ee761a319)
- handler.zs:501-505, :520 (Enter), :786-789 (RSQAS_Loaded); stagecard.zs:142-145; gunkiosk.zs:20-22.
- A flag `route` on RSQAS_Loaded (a static handler: outlives maps, is in no save; NewGame() clears it). Enter sets it in the room and the ambush hall, keeps it on the maps after, and for a loaded game takes it from the save's own run. A map is the route's only with the flag and the card. The stage card asks the handler's run, the route service asks the flag.
- I put the flag in RSQAS_Loaded (handler.zs), not in RSQAS_Session as the checker wrote, so mainmenu.zs needs no line. If the static handler were missing, everything behaves as before the fix.
- Tried: trial.py, five cases (old card + plain New Game; ordinary save on that map; the route by the room; a route save, old ones too; New Game on the map after a route): before all taken over, after only the two real route cases. Engine checked: g_level.cpp:1450-1452 (NewGame only for a new game), events.cpp:335 (static handlers are transient), info.cpp:415 (made once). Not tried in the engine.
- Old saves: a route save holds a valid run and still counts; an ordinary one holds none.
- GOLD-13 (the service says no on CLEARED) is in the gold checker's diff for the same line; not given to me, not done.

### ROUTE-4: FIXED (commit 5ef09e106)
- handler.zs:492-494 (WorldLoaded, in the room), :657 (GoHidden), :685 (Go); tally.zs:108; continue.zs:538.
- CVar.SaveConfig() at the five places the checker named. Engine: base.zs:697, m_misc.cpp:266-287.
- Tried: compiles and loads only. NOT tried: that the ini is written, and how long the write takes on Quest (the checker's open question; one run with a stopwatch).

### ROUTE-5: FIXED (commit 4a70fe1c4)
- handler.zs:616-621.
- WorldLineActivated became WorldLinePreActivated, the flag set afresh by every line, as the checker wrote.
- Tried: trial.py with the engine's order (p_spec.cpp:169-183): before found 0, after found 2. Not tried on a map. A script's own secret exit is still not seen, as before.

### ROUTE-7 / SCREENS-3: FIXED (commit 316ff5dda)
- pass.zs:89-97 (RSQAS_PassMenu.Ticker).
- The password page clears `rsqas_pass` whenever it is ticked, which happens only when it is in front again (menu.cpp:885-890). In Ticker only; the checker's extra call in Init does the same one tic earlier and was left out.
- Tried: trial.py (backed out: armed before, not armed after; skill chosen: armed in both). Not tried in the menu. The checker's known gap stays: all menus closed at once over the skill question.

### ROUTE-8: FIXED (commit 3f0bba8ce)
- slots.zs:30, :32-41, :47-48; memcard.zs:188.
- A new save's record has a seventh part, the first six letters of the room's checksum. A slot whose mark is not this room's is dark, and dark slots are not loaded. A record with six parts is read exactly as before, so no good old save goes dark.
- Deviation: the mark is `level.GetChecksum()`, the very value the engine tests on loading (p_saveg.cpp:931-943), not MapChecksum("RSQAR00"): no map is read again and no cache is needed.
- Tried: trial.py (old record lit, old dark one dark, new one lit in its own room and dark in another build, the slot number found in all); roommark.py: all 13 rooms have one checksum (3739c5...), so one mark serves all. Not tried: a real save and load.
- Stays as the checker said: old saves from an older room build still fail (they carry no mark), and the title's own load screen still offers every save.

### ROUTE-X1 with ROUTE-11: FIXED, by a smaller change than the checker's; one point NEEDS HIS WORD (commit 1ed6c8fa7)
- tally.zs:164-171 (new Again), :189-191; handler.zs:797-798 (RSQAS_Loaded).
- The tally does not start while a route is being drawn (`h.building`), which is the cause of both: the old tally over the next route and the second place on the ranking. A loaded game takes down a tally, ranking or staff roll that stood when it was saved.
- NOT taken from the checker's diff: (1) the new Enter branch that makes a loaded route-end save play its tally again and leave for the title. Today such a save comes back as a room with a new route (tally.zs says so itself), and saves made before the fix must mean the same; changing that is a rule of the game, so it is his to say. (2) the line in Rank() that skips a result already on the table: with the cause gone it is not needed, and it would also drop a second honest route with the same seed, goal and score.
- Tried: trial.py, every count of maps from 1 to 60 and every save tic 0 to 11: before, ranked again from 40 maps (from 7 after a load); after, never. Left: with no readable map at all (NO MAPS) and a finished card the tally can still show again; not reachable with an IWAD loaded.

### In other fixers' files
Nothing has to change in mainmenu.zs, ambush.zs, toys.zs 40-80 or gadgetmachine.zs for these fixes. fixgold's one line in gunkiosk.zs (:87) and mine (:20-22) do not touch.

### check.sh
`/home/claude/L/check.sh fixroute ArcadeSystems`, after the last commit: built (5135 files), no name clash, **load exit 0**, no script error. The 30 script warnings are the same as in the other lanes' loads. words.py prints its four old "NOT THE OWNER'S WORDS" lines (MENUDEF.txt:46, language.rstips:10, 13, 16), the same as on the untouched main copy; no word a player reads was added or changed.
