# TABLE: pool.zs, hockey.zs, claw.zs, stone.zs, secret.zs
1. No CRASH. The pool and hockey logic was lifted into C++ and fuzzed with traps on every zero division and every array bound: about 800,000 pool shots (monsters, random sticks, whole hand paths with late frames) and 228,000 hockey goals. No zero division, no index out of range, no NaN, no ball that never sleeps, no turn or game that never ends.
2. Two HIGH, both from the invisible blocks round the tables, not from the physics: he climbs onto the pool table when he leans over it, and in a headset the air hockey paddle and the cue ball in hand are about out of an arm's reach.
3. Three MEDIUM: every snap turn is read as a swing one tic later (it can buy a 1000 gold continue); one tic of false hands after a menu closes drops the paddle; two balls knocked off the table in one shot come back inside each other.
4. Four LOW: a one-handed cue points a fifth too steep; solids are always given when both kinds fall; a puck can be pinned under a paddle in a corner; about one goal in 2,900 is lost.
5. Worst pool tic: 23 small steps, 2,760 turns of the pair loop. It is rare (average 2.4 steps, 203 turns). Work saved is small here; the machines that keep working while he is in another wing are the better target.

**Read in full:** pool.zs, hockey.zs, claw.zs, stone.zs, secret.zs, toys.zs, cast.zs, handler.zs, order.zs, run.zs.
**In part:** fallmap.zs (RSQAS_Page), handboard.zs (RSQAS_Grips), memcard.zs and slots.zs (the hands), pets.zs (the cat at the table), bar.zs and gadgetmachine.zs (users of `going`), stats.zs (RSQAS_Look), roomart.zs (Read, Sink), tools/arcade/handtest/zscript.txt.
**Teardown used:** 14, 23, 25, 26, 27 (the parts on the VM, saves, cost, collision, the VR frame). **Not run:** the engine was never started.
**Scripts:** /home/claude/audit/tmp_table (pool.hpp, hockey.hpp, t1 to t5, h1, h2, snap.py, s1.py). The port leaves out pictures and sounds.

---
## BUGS

### TABLE-1: Leaning over the pool table, or walking into it, lifts him up onto it
- Severity: HIGH
- Kind: bug
- Where: pool.zs:826
- What happens: he goes up to the table, or leans over a shot in the headset (the room-scale move pushes the pawn). His body is let through the table's block and set on top of it, 24 units up. Eyes and hands rise with it, so the shot is gone. He has to walk off again.
- Proof: `Block(PLX - 16.6, PLY, 22.8, 24); Block(PLX + 16.6, PLY, 22.8, 24);`. The height is 24, and a player steps up 24:
  - actor.zs:423 `MaxStepHeight 24`; player.zs:113 `+CANPASS`.
  - p_map.cpp:1910-1911: a thing with `Top() - Z() <= MaxStepHeight` is something to step on. p_map.cpp:2383 refuses only when it is *greater* than MaxStepHeight.
  - p_mobj.cpp:4385-4396: `if (onmo->Top() - Z() <= MaxStepHeight) ... SetZ(onmo->Top());`.
  - The head's own movement goes the same way: gl_openvr.cpp:2618 and hw_openxrdevice.cpp:672-676 call P_XYMovement.
  - The hockey table's blocks are 26 high (hockey.zs:177), so it does not happen there.
- Fix: height 26 instead of 24. S (one number, twice). LANES-3 is the same fault at the ski ball.
- Sure: PROVEN in the code. A run to see it: walk into the table.

### TABLE-2: In a headset the paddle, and the cue ball in hand, are about out of reach: the tables keep his body too far away
- Severity: HIGH
- Kind: bug
- Where: hockey.zs:177 with 318-323, 347-350; pool.zs:826 with 944
- What happens: the blocks are as large as the tables, and his body (radius 16) stops outside them. In VR the hands are placed from the pawn, and a head that leans over a block does not move the pawn. So leaning gains nothing, and all the reach there is is the hand's distance from his own head.
  - Hockey: he stops 62.5 from the middle. The knob at rest is at 32, and a grip counts within 9: 21.5 units, 0.63 m from the head's axis, at 0.9 m high. For the paddle even to stand at its back limit (38.4) his hand must be 24.1 out (0.71 m); at the home line 30.5 (0.90 m); at the front of his half 59 (1.74 m). At best he slides it along his own goal line.
  - Pool: he stops 38.8 from the long middle line, or 55.4 from the middle at an end. Ball in hand flies to (-18, 0), and the free hand must come within 6 of it: 31.4 units (0.92 m) from the end, 32.8 from the side. He cannot pick it up. The game goes on, since he may shoot from there. The cue itself is long enough.
- Proof: `Block(HKX, HKY + i * 20.5, 26, 26)`: 20.5 + 26 + 16 = 62.5 (p_map.cpp:1416, radii added). The file's own numbers expect him nearer: `gone` is measured from `47.0` (341), and the monsters stand at `ENDY = 54.0`. Hands from the pawn: hw_openxrdevice.cpp:593-594; on PC gl_openvr.cpp:1282 with 1733-1735 (controller less headset). A blocked head move is lost: teardown 26 §16.4. Scale: 34 units a metre (hw_vrmodes.cpp:94).
- Fix: smaller blocks, so his body comes to the rail as a leaning man's does. S.
  - Hockey: `for (int i = -3; i <= 3; i += 2) Block(HKX, HKY + i * 6.7, 11, 26);` stops him at 47 and at 27 from the long line.
  - Pool: `for (int i = -3; i <= 3; i += 2) Block(PLX + i * 5.5, PLY, 6.8, 26);` stops him at the rail's edge (39.4 and 22.8).
- Sure: the geometry is PROVEN; how far he really reaches NEEDS A RUN: in the headset, stand at the hockey table's end and try to take the paddle.
- The rig's hand test could not show it: it puts the hands where the thing is, at any distance.

### TABLE-3: Every snap turn is a swing: one tic later both hands "move" at 5 to 13 units a tic
- Severity: MEDIUM (beside the tombstone it can cost 1000 gold or more)
- Kind: bug
- Where: toys.zs:57, 68-71; felt at stone.zs:120-137 and secret.zs:39-58, toys.zs:399-404 (the bag), bar.zs:573 and 653, clutter.zs:398, gadgetmachine.zs:242, slots.zs:287
- What happens: he snap turns with a hand near a thing that takes slaps. The tombstone sells him a continue; the bag gets a blow of about 430 and keeps it as his record (`rsqas_punch`); stools spin, glasses and coasters fly.
- Proof: a hand's speed is taken over two tics, but the turn is excused for one:
  ```
  going[i] = turned ? (0, 0, 0) : (rel - rel2[i]) * 0.5;
  rel2[i] = rel1[i]; rel1[i] = rel;
  ```
  In the tic after the turn `rel` is after it and `rel2` still before it. Worked out for a hand 18 from the body: 4.7 a tic at 30 degrees, 6.9 at 45 (the engine's default, hw_vrmodes.cpp:115), 9.0 at 60, 12.7 at 90. All pass the "tracking lost" test (14). A slap is 1.25, a punch 1.1. If the hands come a frame after the angle there are two such tics. memcard.zs does it right: after a skipped tic its Feel() begins afresh (`felt[i] == t - 1`).
- The stone needs the hand, or the last part of its false way, within 19 of its middle (`wide = 19`).
- Also: smooth turning (vr_snapTurn 10 or less) below 6 degrees a tic is not excused at all. With the hand 18 out, 4 degrees a tic (140 a second) is already a slap.
- Fix: keep the last tic's `turned`, and begin again in both: `if (!good[i] || turned || turnedLast) { rel1[i] = rel; rel2[i] = rel; }` before `going` is worked out. S. For smooth turns: take off what the turning explains (the angle's change times the hand's distance). S
- Sure: PROVEN for the snap turn; LIKELY for smooth turning.

### TABLE-4: For one tic after a menu closes, or after a save, both hands are in the middle of his body
- Severity: MEDIUM
- Kind: bug
- Where: toys.zs:51-77 (no test for it); seen at hockey.zs:347-349, stone.zs:120, toys.zs:399
- What happens: he holds the paddle, opens and closes a menu. The paddle drops from his hand though the grip is held, and he must let go and take it again (five seconds, or a monster has his place). A hand resting on the tombstone "leaves" and "comes back" at about 9 a tic: a slap, and a continue is bought.
- Proof:
  - While a menu is open the engine writes a stand-in pose every frame: `AttackPos = OffhandPos = PosAtZ(shootz)` with OverrideAttackPosDir true (hw_vrmodes.cpp:437-442). The real pose is written only with no menu (gl_openvr.cpp:2506; hw_openxrdevice.cpp:568).
  - The button that closes the menu is read in the next loop. When a tic is due there, NetUpdate handles it (d_net.cpp:1003) and that tic runs before the next frame is drawn (d_main.cpp:1314-1319). At 72 frames that is about every second time.
  - Hockey: his body is at least 62.5 out, so `abs(q.y) > HALFY + 14` (55.6) is true, or `abs(q.x) > HALFX + 14` at the side: `drop = true`.
  - After a save with a picture it is one tic with OverrideAttackPosDir false (teardown 27 §4.4), then the same leap back.
- Fix: in Read(), a tic is no sample when `mo.AttackPos == mo.OffhandPos` (only the stand-in makes them equal), or when `vr` was true last tic and is false now for less than, say, 5 tics: keep the last palms relative to him, `going` zero, grips as they were, and begin the speed again after it. S
- Sure: the code path is PROVEN; how often NEEDS A RUN: hold the paddle, open and close the menu ten times.

### TABLE-5: Two balls knocked off the table in one shot come back inside each other
- Severity: MEDIUM
- Kind: bug
- Where: pool.zs:467 and 471, with 394-408
- What happens: both are put back on the same point, usually the foot spot. He sees one ball, and one is missing. They lie so until something hits them, and then jump two balls' width apart. It also happens when one ball leaves the table on the break and the eight is potted in the same shot.
- Proof: `for (...) if (offs & (1 << i)) { ... [x, y] = FreeBy(FOOTX, 0, i, 31); Fly(i, x, y, 0); }`. FreeBy asks FreeAt, which counts only `bst[k] == B_ON`. The first ball is already B_FLY, so its place looks free. SetAt() does not look again. Two balls at one point have `rx = ry = 0`, so Pair() moves neither.
- Offline: of 47 random shots that put two or more object balls off, 41 left a pair at the very same place. In all, 41 in 92,800 shots with a raised cue, none in 32,000 with a flat one.
- Fix: in FreeAt, count a flying ball by where it is going: `|| (bst[k] == B_FLY && (toX[k] - x) * (toX[k] - x) + (toY[k] - y) * (toY[k] - y) < (BDIA + 0.1) * (BDIA + 0.1))`. S
- Sure: PROVEN

### TABLE-6: A cue held in one hand points a fifth steeper than the hand does
- Severity: LOW
- Kind: bug
- Where: pool.zs:993
- What happens: with one hand on it the stick's tilt is not the controller's: 10 degrees down gives 11.9, 20 gives 23.6, 30 gives 34.7. The tip is 1.3, 2.3 and 2.7 units off (4 to 8 cm). With both hands on it nothing is wrong.
- Proof: `d = (h.way[hand].x, h.way[hand].y, h.way[hand].z * TALLER)`. AttackPitch is the controller's own real angle (gl_openvr.cpp:2533 with 1319-1326; hw_openxrdevice.cpp:587; teardown 27 §5.3), so `way` is already a true direction. Only places are squeezed. ToyHands.Hold treats it so (`o.z / level.pixelstretch`, toys.zs:119).
- The rig test did not show it because it feeds the hands an angle worked out with the same mistake (handtest/zscript.txt: `w = (d.x, d.y, d.z / po.TALLER)`).
- Fix: drop `* TALLER` there. Without a headset Stick() is not used. S
- Sure: PROVEN

### TABLE-7: When a solid and a striped ball fall in one shot on an open table, the shooter always gets the solids
- Severity: LOW
- Kind: bug
- Where: pool.zs:474-480
- What happens: the file says "the first ball down after the break says who has the solids". The lowest number says it, whichever fell first.
- Proof: `for (int i = 1; ...) ... if (!group[s]) { ... group[s] = q; ...}`; `downs` is a set of bits and keeps no order.
- Fix: in Down(), remember the first: `if (firstDown < 0 && i > 0 && i != 8) firstDown = i;`, cleared in Launch(), and take the group from it. S
- Sure: PROVEN

### TABLE-8: A puck can be held under the paddle in a corner for as long as he likes
- Severity: LOW
- Kind: bug
- Where: hockey.zs:449-480
- What happens: he pushes the puck into a corner of his own end and stays there. The puck lies up to 5 units deep in the paddle and play stops until he moves. Two monsters free themselves within a few tics.
- Proof: a paddle may stand at (18.8, 38.4) and the puck no farther out than (19.3, 38.9), but they need 5.7 between them. Shove() tries 14 half steps each way round the paddle and then gives up. Offline, paddle held at (17, -36.5): puck under it 683 of 700 tics.
- Fix: when Shove ends without `clear`, put the paddle back, not the puck: `m[s] = at - n * BOTH` clamped by Mine(). S
- Sure: PROVEN offline. Not a soft lock: he lets go, and five seconds later the monster is back.

### TABLE-9: Now and then a puck pushed into his own goal jumps to the middle of the table and nobody scores
- Severity: LOW
- Kind: bug
- Where: hockey.zs:458, 519, 529
- What happens: his own paddle, drawn back against its rail, pushes the puck over the goal line in the last small step of a tic. The goal is not counted, and the puck stands in the middle.
- Proof: Shove() calls Walls() and throws its answer away. Then `!(abs(at.y) <= HALFY + 1.6)` takes the puck for lost: `at = (0, 0); vel = (0, 0.5);`. Offline: 79 times in 228,000 goals, in all ten looked at his paddle was at 37.6 or more.
- Fix: before the "whatever happens" line: `if (abs(at.x) < MOUTH && abs(at.y) > HALFY + 1.5) { Goal(at.y < 0 ? 1 : 0, mo); return; }`. S
- Sure: PROVEN offline

### Found here too, written down by others
- LOUNGE-3: the table's hum (hockey.zs:295, 302) sticks to his head after a load. Seen and agreed.
- CROSS-3: the claw's cyan button (claw.zs:189) and the bench's east pad share touch number 1. Agreed. ROUTE's cleared list says the two share a number harmlessly because they are 800 units apart. That is wrong: the claw writes its "no" from any distance.
- CROSS-6 and ROUTE-15 (the claw's buttons, and gold lost in mid-grab): agreed.
- `secret.zs` Open() with no map found: the words "FOUND ALL SECRETS!" come and no wall goes down. Only when every loaded map is on the route already.

---
## OPTIMIZATIONS

### TABLE-O1: Three machines work every tic wherever he is
- Severity: LOW
- Kind: optimization
- Where: stone.zs:172-214; claw.zs:220-223; hockey.zs:731-785
- What happens: only pool stops when he is far (pool.zs:1299, 640 units).
  - The stone, each tic: one EventHandler.Find, one new ServiceIterator object, one "gold" question to RSQ Score. 35 objects a second to be collected.
  - The claw, idle: SetOrigin on stick, claw, beam, trolley and cable, though none has moved: 175 a second.
  - Hockey: a whole game, at every second tic when he is far, for the whole visit, also when he is in the lanes or the arena.
- Fix: the stone asks for the gold every 9th tic (as the claw does) and only within 400 units; the claw skips the five moves while `phase == 0` and the stick is at rest; hockey returns after Hum() when `side < 0 && far > 1000`. S
- Saves: an estimate, not measured: some 2,000 to 3,000 script steps a tic. Tic time counts on every frame on Quest (r_ticstability, teardown 25 §3.3).
- Sure: PROVEN that the work is done; the saving is an estimate.

### TABLE-O2: Pool's pair loop looks at 120 pairs a step though most balls lie still
- Severity: LOW
- Kind: optimization
- Where: pool.zs:194-205
- What happens: counted offline over 2 million rolling tics: 203 pairs looked at a tic on average, 55 of them with a moving ball in them. Worst tic: 23 steps, 2,760 pairs, 50 calls of Edge().
- Fix: go through the moving balls only, each against all others (skip j < i when j moves too). M
- Saves: about 70% of the loop on an ordinary shot, nothing on a break. The worst tic is roughly 50,000 script steps, an estimate. Worth doing only if a break is seen to stutter on Quest.
- Sure: counts PROVEN, time not measured.

### TABLE-O3: His cue has a second full picture sheet of its own
- Severity: LOW
- Kind: optimization
- Where: MODELDEF.lounge:176-180, GLDEFS.neon:15
- What happens: RSQAS_PropCue2 (784 triangles) loads poolkit2.jpg (2048 x 2048), its glow (1024 x 1024) and its spill (512 x 512) only for another color: 22 MB uncompressed, 29 MB with mipmaps.
- Fix: cut the cue's part into a small sheet of its own (its UVs spread over 0.02 to 0.77 by 0.15 to 1.0, so it needs laying out again). M
- Saves: about 20 MB.
- Sure: sizes PROVEN (file sizes and formats read).

---
## Checked and fine

**Pool, the physics**
- Tunnelling: steps of 0.4 at most against a ball of 2.1; two balls are run back to where they touched. Fastest seen 9.1 a tic, so 23 steps; the cap of 26 is never met.
- Energy: never rises with a level cue. With balls in the air it rises by 0.2 at most in one tic (against 7 to 50 in play), from pushing two overlapping balls apart. It dies out.
- Sleep: longest shot 228 tics; from 260 on the cloth drags harder, so an end is certain. A ball on the rail's wood is pushed off it.
- Lost balls: none outside the table at rest. A ball off the table lies on the floor until the shot is judged and then comes back; the cue ball too.
- Overlap at rest otherwise: 0.04 units at most, not to be seen.
- Zero lengths: every division is guarded, or ruled out by the test before it (`b < 0` in Pair, `s >` in Cloth, `flat` in Strike). Vector divisions cannot raise an error in this engine (vmexec.h:1669-1778).

**Pool, his stick**
- Late frames: the leap is shared over the tics it took. With 0, 20 and 50% late frames the mean strength of a shot was 0.84, 0.81 and 0.76 of the ideal, so a hitch makes a shot softer if anything, and the hardest ones were no harder. A leap over 14 a tic begins afresh.
- A fast stroke cannot pass through the ball: the whole way of the tip is tested, not its end.
- Drawing back through the ball, or laying the tip against it, does not shoot.
- Two strikes in one turn cannot be: Launch() leaves PH_HIS at once.
- Either hand may hold it: index 0 is the engine's main hand throughout; the buzz is turned round for left-handed schemes.
- WF_TWOHANDSTABILIZED: does not reach it. Direction comes from the two places when both hands are on; on Quest the latch gives that same direction.

**Pool, the rules and the turns**
- Every ending was reached: eight at the right time, too soon, with a foul, off the table, on the break; cue ball down or off; nothing hit.
- A guest's turn always ends: setting down 260 tics, walking 420, racking 220, all with limits. Longest single phase seen: 238 tics. If a guest cannot be made (no pictures) the limits still carry the game on.
- Taking the cue in the middle of anything (rolling, racking, a guest's stroke, a guest being changed) starts a clean game. Dropping it: eight seconds, then the guest goes on. Walking off, over 260 units: at once. Leaving in mid-shot: the shot rolls out and is judged.
- The prize: `paid` is not cleared by Lay(), so once a visit also after a load. Without gold a box of bullets.
- Load in mid-shot: Wipe and Lay make a new table and a new game; no picture is left over (+NOSAVEGAME). The game in progress is lost, as the file says.

**Hockey**
- Tunnelling: both circles are swept against each other; 2 to 16 steps a tic. Tested apart (h3.cpp): 16.7 million free tics with hand leaps of 9 a tic, the puck never came through a paddle.
- The puck's speed is capped at 6 after every knock. It never lies still for good; longest time without a goal between two monsters 136 s, with a player 79 s.
- All ends: seven points with and without the cast, taking a paddle during a swap or after a match, leaving in mid-match. None hangs.
- `paid`: as in pool. Out of order: the puck, the score and the two players go once, and the hum fades out.

**Claw**
- A guest's grab always slips and gives nothing; `his` is cleared by the next paid grab. A guest who leaves in mid-grab leaves no prize behind.
- Gold is taken once a grab; a failed payment changes nothing. `phase == 0` guards both buttons.
- The bin cannot be empty for good: it is filled again after the last prize. The grabs without RSQ Score (3) survive a load.
- Arrays prize, tint, kind, rar are always pushed and deleted together. Division by a picture's size is guarded.

**Stone**
- Price 1000 doubled up to ten times: 1,024,000, no overflow. Nine continues at most; a second slap during the show does nothing.
- Bought and saved on the card in the same tic as the gold is taken. A loaded save brings back both its gold and its run.
- The life boxes: found by class name, none without RSQ Score; those left lying are given once, on the way out.

**Secret**
- phase 0 to 4 has no dead end; `run` gone at the burst is guarded. After a load with the wall down it is put down at once and the boards follow.
- `while (TryOne())` ends: each turn takes one map out of the pool. By the time he slaps, the maps are mostly read already (one every third tic).
