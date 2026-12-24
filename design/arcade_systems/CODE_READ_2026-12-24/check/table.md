# CHECK OF LANE TABLE (read/table.md)
Checked by reading pool, hockey, claw, stone, secret, toys and cast.zs, the grips in handboard.zs, the callers in handler.zs, and the engine source. Nothing was run in the game, and no diff below has been compiled.

**My own trials** (/home/claude/audit/tmp_check_table: `lift.py` and `gen.py` turn the script into C++ again, `rt.hpp` is my runtime; nothing was taken from tmp_table). Traps on zero division, NaN and every index.
- Pool: 980,000 shots (monsters, wild sticks, hand paths with 0 to 50% late frames). No trap, no endless shot, no ball lost, no energy gained with a level cue. Longest shot 278 tics.
- Hockey: 64,000,000 tics, 298,000 goals. No trap, puck never over 6 a tic, longest time without a goal 152 s.
- I agree with "no CRASH".

| Finding | Verdict | Severity | Reason |
|---|---|---|---|
| TABLE-1 | PARTLY | MEDIUM (was HIGH) | Walking into the table lifts him. A lean alone does not. The fix alone would break ball in hand |
| TABLE-2 hockey | CONFIRMED (geometry); the reach NEEDS A RUN | HIGH | 0.63 m from the head's axis to take the paddle at rest, 0.90 m to hold the home line |
| TABLE-2 pool | WRONG as the code stands | none now | The 24-high blocks let a lean through, so he can reach the ball. It becomes true if TABLE-1 is fixed alone |
| TABLE-3 | CONFIRMED | MEDIUM | One or two false tics, 4.7 to 12.7 a tic; no other guard found |
| TABLE-4 | CONFIRMED, FIX TOO SMALL | MEDIUM | The stand-in tic is real, but the false swing comes without it too (TABLE-X1) |
| TABLE-5 | CONFIRMED | LOW (was MEDIUM) | 7 in 420,000 shots by a hand |
| TABLE-6 | CONFIRMED | LOW | The controller's angle is a true one; it is stretched a second time |
| TABLE-7 | CONFIRMED | LOW | In about half of such shots a stripe fell first and he got solids |
| TABLE-8 | CONFIRMED, FIX BAD | LOW | The fix makes the paddle hit the pinned puck every tic |
| TABLE-9 | CONFIRMED | LOW | 384 in 185,000 goals with my hand, 1 in 480; none between monsters |
| TABLE-O1 | CONFIRMED | LOW | Work seen in the code; the saving stays an estimate |
| TABLE-O2 | CONFIRMED | LOW | My worst tic was 24 steps, 2,880 pairs (reader: 23) |
| TABLE-O3 | CONFIRMED | LOW | Sizes read from the files |
| TABLE-X1 | NEW | MEDIUM | Hand movement during a menu, or across a load, is read as a swing |
| TABLE-X2 | NEW | LOW | The same gap can shoot the cue ball |
| TABLE-X3 | NEW | LOW | Life boxes can be paid out twice when a route's map is gone |

---
## Details

### TABLE-1: PARTLY, MEDIUM
True: Top() - Z() is exactly 24 and MaxStepHeight is 24. P_CheckPosition keeps such a blocker as one to step on (p_map.cpp:1910-1911), P_TryMove refuses only a higher one (2383), and the tic then sets him on top (p_mobj.cpp, `SetZ(onmo->Top())`). No guard found. It happens without a headset too.
Not true: "leans over a shot". The head's move is made in the frame, by its own P_XYMovement call. In the tic BlockingMobj is cleared first (p_mobj.cpp:4337), P_XYMovement returns at once at zero speed, and `Vel.Z != 0 || BlockingMobj || Z() != floorz` is false. So a lean takes him into the block at floor height, and he pops up only when he next touches the stick.
MEDIUM: he can walk off again and nothing is lost. LANES-3, the same fault, is MEDIUM as well.
**The fix (24 to 26) must not go in alone.** Today that leak is what lets him reach the cue ball. With solid blocks as large as the table the ball is 0.92 to 0.96 m away. Put in the diff under TABLE-2, which does both.

### TABLE-2: hockey HIGH, pool wrong today
Hockey: the blocks are 26 high, so they stop him: 20.5 + 26 + 16 = 62.5. I looked for anything that gives the reach back and found none. The hands are the pawn's place plus controller less headset (hw_openxrdevice.cpp:593; gl_openvr.cpp:1733-1735). The blocked part of a lean is lost, and leaning back then pushes him away from the table.
The paddle is only easy to take while a monster has it drawn right back (0.44 m to the hand). Once held it comes under his palm and is clamped to his goal line.
Shortest run: headset, hockey table's end, try to take the paddle and push it to the middle.
Fix: good. Checked against the meshes (hockey 27.5 by 47.0, pool 40 by 23.4): his middle comes to the rail's edge. The blocks leave no gap between them. They only stop the player, and they are laid anew after a load.

| Hand must come out | now | with the fix |
|---|---|---|
| paddle at rest | 0.63 m | 0.18 m |
| paddle at the home line | 0.90 m | 0.44 m |
| cue ball, from the end | through the leak only | 0.45 m |
| cue ball, from the side | through the leak only | 0.49 m |
```
hockey.zs:177
-		for (int i = -1; i <= 1; i++) Block(HKX, HKY + i * 20.5, 26, 26);
+		for (int i = -3; i <= 3; i += 2) Block(HKX, HKY + i * 6.7, 11, 26);          // (smaller than the table: he stands at the rail, his hands over the ice)
pool.zs:826
-		Block(PLX - 16.6, PLY, 22.8, 24); Block(PLX + 16.6, PLY, 22.8, 24);
+		for (int i = -3; i <= 3; i += 2) Block(PLX + i * 5.5, PLY, 6.8, 26);          // (over 24, or he steps up on it)
```

### TABLE-3: CONFIRMED, MEDIUM
Simulated (hands.py), hand 18 out: 4.7 at 30 degrees, 6.9 at 45, 12.7 at 90. The hands are written in the frame, the angle in the next tic, so the hands can come one tic after the angle; then there are two false tics and the excuse covers neither. No caller tests for it: Feel() takes anything over 1.25.
He wakes 62 from the stone, so he has to be near it for this to cost him gold.
The reader's fix works in both cases. The diff is under TABLE-X1, one change for TABLE-3, TABLE-4 and X1.

### TABLE-4: CONFIRMED, MEDIUM; fix too small
Path followed: SetUp() writes the stand-in every frame (hw_vrmodes.cpp:437-442). NetUpdate handles the key that closes the menu and the same TryRunTics runs the tic before a frame is drawn. The grip does stay shut through the menu: `shut` is the mod's own, and the engine's button reset does not touch it. So the paddle does drop.
After the TABLE-2 fix the paddle no longer drops from the table's end (he stands at 47.1, the limit is 55.6), but it still leaps.
The reader's fix begins the speed again only after a stand-in tic. About half the closings have none, and they give a false swing too.
Note for the fix: with `vr_override_weap_pos` and no headset both hands are always equal, so the wait needs a limit. The diff below has one.

### TABLE-5: CONFIRMED, LOW
FreeAt counts only B_ON; the first ball is already B_FLY. With wild raised sticks 131 of 400,000 shots left a pair at one place, with a hand's strokes 7 of 420,000, with monsters none of 120,000.
Fix: good. In 200,000 shots with it, 71 put two or more balls off and no pair was left.
```
pool.zs:396
-		for (int k = 0; k < 16; k++) if (k != but && bst[k] == B_ON && Gap2(k, x, y) < (BDIA + 0.1) * (BDIA + 0.1)) return false;
+		for (int k = 0; k < 16; k++) if (k != but && ((bst[k] == B_ON && Gap2(k, x, y) < (BDIA + 0.1) * (BDIA + 0.1)) || (bst[k] == B_FLY && (toX[k] - x) * (toX[k] - x) + (toY[k] - y) * (toY[k] - y) < (BDIA + 0.1) * (BDIA + 0.1)))) return false;
```

### TABLE-6: CONFIRMED, LOW
GetHandTransform squeezes first and turns after (gl_openvr.cpp:1294-1298), so the angle is the real one. The cue's model has CORRECTPIXELSTRETCH, so it is drawn at the angle it is given. Fix good. The rig's hand test has the same mistake and must be changed with it, or it will fail.

### TABLE-7: CONFIRMED, LOW
Fix good. The group must be taken from `firstDown` only while it is not yet given.

### TABLE-8: CONFIRMED, LOW; do not use the fix
Pinned 4,999 of 5,000 tics. With the reader's fix the paddle is set back each tic and his hand brings it in again: 5,001 knocks in 5,000 tics, so the sound and the buzz in his hand never stop. In play the longest pin was 24 tics. Leave it as it is.

### TABLE-9: CONFIRMED, LOW
More often than the reader found, because my hand draws back more. With the fix: 143 goals saved in 8,000,000 tics and no puck set to the middle.
```
hockey.zs, before line 528
+		if (abs(at.x) < MOUTH && abs(at.y) > HALFY + 1.5) { Goal(at.y < 0 ? 1 : 0, mo); return; }          // (a paddle pushed it in, in the last small step)
```

### Optimizations
O1: the stone may keep the bank for 9 tics, since Slapped() asks Spend() itself. In hockey the return has to come after Hum(). O2: `moved[]` is set inside the loop, so a list of moving balls must grow while it is gone through.

---
## NEW FINDINGS

### TABLE-X1: Whatever his hands did while a menu was open is read as one swing when it closes, and after a load too
- Severity: MEDIUM (beside the tombstone it can cost 1000 gold or more)
- Kind: bug
- Where: toys.zs:67-72; `hands` is kept in toys.zs:617-621 (Again)
- What happens: he opens the menu, moves his hand, closes the menu with the hand near the stone: a slap, and a continue is bought. The same after a load, against where the hand was when he saved.
- Proof: no tic runs in a menu, so `rel - rel2[i]` spans the whole time. A hand 5.7 away from where it was gives 2.8 a tic for two tics; a slap is 1.25. `good[]`, `rel1` and `rel2` are ordinary fields, so they are saved, and Again() lays the toys afresh but not the hands. I looked for a test of the time in Read(), Feel() and Slapped() and found none.
- Fix: `gametic` runs on in a menu (d_net.cpp:2033) and play code may read it (doombase.zs:14). A gap in it means no sample. This one change also mends TABLE-3 and TABLE-4. Fields new to an old save are 0, which reads as a gap. The toys do not run in a net game.
```
toys.zs, in RSQAS_ToyHands
+	int seen, held, calm;       // the last tic read; how long the engine's stand-in has been there; tics for which a hand has no speed
 	void Read(PlayerPawn who)
 	{
 		mo = who;
-		vr = mo.OverrideAttackPosDir;
 		for (int i = 0; i < 2; i++) if (wanted[i]) { wanted[i] = false; RSQAS_Grips.Ready(i, false); }
+		if (calm > 0) calm--;
+		if (gametic != seen + 1) calm = 3;                                      // a menu or a load came between
+		seen = gametic;
+		bool real = mo.OverrideAttackPosDir;
+		if (real && mo.AttackPos != mo.OffhandPos) held = 0;
+		else if (vr && held < 5)                                                // both hands in his middle: the engine's stand-in (hw_vrmodes.cpp 437)
+		{
+			held++; calm = 3;
+			for (int i = 0; i < 2; i++) { going[i] = (0, 0, 0); press[i] = false; }
+			return;
+		}
+		vr = real;
 		bool turned = abs(Actor.DeltaAngle(lastAngle, mo.angle)) > 6;
+		if (turned) calm = max(calm, 2);
...
-			if (!good[i]) { rel1[i] = rel; rel2[i] = rel; }
+			if (!good[i] || calm > 0) { rel1[i] = rel; rel2[i] = rel; }
```
- Sure: PROVEN in the code; the speeds were tried offline (hands.py), all zero with the change. How often it buys: hold a hand by the stone, open the menu, move the hand, close it.

### TABLE-X2: The same gap can shoot the cue ball
- Severity: LOW
- Kind: bug
- Where: pool.zs:991-1018
- What happens: he aims, opens the menu, closes it with the hand up to 14 units further on along the cue: a hard shot he did not make.
- Proof: the leap is shared out only over tics in which the hand was seen to stand still (`stale`). After a menu `took` is 1, and `step1.Length() > 14 * took` lets 14 through.
- Fix: with X1 in, first line of Stick(): `if (h.calm > 0) fresh = true;`. S
- Sure: PROVEN in the code

### TABLE-X3: Life boxes left lying can be paid out twice
- Severity: LOW
- Kind: bug
- Where: stone.zs:57-70, called at handler.zs:645 before the map is looked for
- What happens: he wakes by the stone, leaves the boxes, walks into a hall, and the route's map is no longer loaded. The route is dropped and he stays in the room. He has been given the lives, the boxes still lie there, and he can take them too or be given them again.
- Proof: Leaving() counts the boxes and does not remove them; handler.zs then does `BeginBuild(); return;`.
- Fix: in Leaving(), remember the boxes counted and destroy them once `givelife` has been asked. S
- Sure: PROVEN in the code; it needs a pack taken out in the middle of a route
