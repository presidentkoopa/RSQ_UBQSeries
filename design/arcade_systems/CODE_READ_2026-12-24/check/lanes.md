# CHECK OF LANES (bowling, ski ball, cheer, poker)

Read again in full: bowling.zs, skiball.zs, cheer.zs, poker.zs, order.zs, cast.zs, toys.zs; in part bar.zs (RSQAS_BarFolk), handler.zs (RSQAS_Loaded, Enter), handboard.zs (RSQAS_Grips), hockey.zs (KindOf, Nature, Buzz), clutter.zs (Busy), room_lounge.py. Engine: p_map.cpp, p_mobj.cpp, player.zs, p_setup.cpp, hw_precache.cpp.
Tests in /home/claude/audit/tmp_check_lanes. The reader's C++ cores were made again from the source and are identical. The bowling and ski diffs below (all but LANES-9 and LANES-X3) were put into a copy of the two files, turned into C++ and run: 3 million tics of the toy and three seeds of the whole harness, no failure. They have not been compiled as ZScript or run in the engine.

CRASH 0, HIGH 0. CONFIRMED 13, PARTLY 1, NEEDS A RUN 1, WRONG 0. New: 3, all LOW.

| Finding | Verdict | Severity | Why |
|---|---|---|---|
| LANES-1 ball jumps back at release | CONFIRMED | MEDIUM | `Down` throws away b.p.y; nothing before it looks at how far past the line the hand was. Fix good, but misses a ball let go with no forward speed |
| LANES-2 gutter crawl | CONFIRMED | MEDIUM | no friction and no stop test in `ballSt == 2`; only the 1500 clock ends it. Better fix: one number, same as LANES-6 |
| LANES-3 climb the ski alley | CONFIRMED | MEDIUM | blocks 23 high, step 24, headroom 122 to 128; nothing checks the hand's place. Fix good |
| LANES-4 ball up the next alley falls through | CONFIRMED | MEDIUM | `Bit` returns at abs(x) > 16.2; 100% to the floor |
| LANES-5 let go in the next room | CONFIRMED | LOW | carry limits 330 and 460 reach through the doors; `Loose` and SK_FLOOR clamp the place |
| LANES-6 slow ball vanishes on the boards | CONFIRMED | LOW | same root as LANES-2 |
| LANES-7 stray ball stops at a bar that is up | CONFIRMED | LOW | `stops` never looks at barZ. The proposed fix makes the ball pass through standing pins |
| LANES-8 spare cheered and drawn as a strike | CONFIRMED | LOW | both halves |
| LANES-9 guests hop on | CONFIRMED | LOW | seen again: 4 cancelled meetings in 3,000,000 tics. Fix needs one change |
| LANES-10 bar down over the guests' ball | CONFIRMED, now PROVEN | LOW | it can hang all the way down, not half |
| LANES-11 harness does not build | CONFIRMED | LOW | same compiler error; runs with the reader's stand-ins |
| LANES-12 fewer pin steps | PARTLY | LOW (PC and Quest until measured) | the counts are right; "costs it little" is not: a seventh of the strikes go at middle speed |
| LANES-13 triangles | CONFIRMED | LOW | 612 a pin; walls 9,866 + 14,318 + 6,968 |
| LANES-14 texture memory | CONFIRMED | LOW | measured again: walls 96.0, bowling 32.5, ski 30.4, poker 78.2 MiB; ski0 to ski2 same md5 |
| LANES-15 first deal reads pictures | NEEDS A RUN | LOW | frame time over the first five hands on Quest. A better fix exists |

## Details

**LANES-1.** Path: `Him` > `Holds` (904 to 911) sets b.p to the hand > the same tic `Balls` > `Loose` (801) > `Down` (763): `d.Throw1(b.p.x - l.mid, FOULY - HEADY + 0.1, ...)`. No guard on b.p.y. Run again: let go 25 past the line, drawn 505.5 then 491.3. Two things the report leaves out: (a) a ball let go past the line with v.y at 0 or less does not go to `Down` at all: line 805 puts it back at 483.9; (b) without a headset the same happens when he stands at the line. With the diff: 505.5 then 518.2, never backward in 3,000,000 tics. Beyond 40 past the line (he walked down the lane) it still comes back; that is meant.

**LANES-2 and LANES-6: one fix.** Every ball gets onto a lane through `Down`, so its least speed settles both. min24.cpp, 60,000 dropped or nudged balls each:

| least speed | stops on the boards | over 700 tics | over 1500 | longest |
|---|---|---|---|---|
| 1.2 (now) | 7.12% | 19.27% | 0.74% | 1501 |
| 2.4 | 0 | 0 | 0 | 476 |

The gutter floor of 1.5 that LANES-2 proposes also works (longest 798) but leaves LANES-6. Guests (4.5 and up) and swung throws are not touched.

Diff for LANES-1, 2 and 6, bowling.zs:
```
-		d.Throw1(b.p.x - l.mid, FOULY - HEADY + 0.1, b.p.z - LANETOP, b.v.x, max(b.v.y, 1.2), b.v.z, b.turns);
+		d.Throw1(b.p.x - l.mid, clamp(b.p.y, FOULY + 0.1, FOULY + 40.0) - HEADY, b.p.z - LANETOP, b.v.x, max(b.v.y, 2.4), b.v.z, b.turns);
```
```
-				if (at >= 0 && b.v.y > 0) { Down(i, at); return; }
+				if (at >= 0 && b.v.y > -0.5) { Down(i, at); return; }
```

**LANES-3.** Engine path: P_CheckPosition keeps a blocker that is no more than MaxStepHeight above him as one to step on (p_map.cpp 1910-1911); P_TryMove refuses only if it is higher or the ceiling is too low (2383); then he is set on top of it (p_mobj.cpp, P_CheckOnmobj, `SetZ(onmo->Top())`). The recess is 122 to 128 high, he needs 79. The recess (1176 to 1344) leaves under 8 units beside the outer alleys and between alleys, so with the first block at 75 there is no way round it, and a jump cannot clear it. Hands and balls ignore blocks; the two middle blocks may stay 23. Blocks are laid anew on a load, so old saves are fine. That his hand reaches the hole with a lean is still only likely.

Diff, skiball.zs 177:
```
-			for (int k = 0; k < 4; k++) Block(a.mid, FRONTY + 16.5 + k * 32, 16.2, k < 3 ? 23 : 75);
+			for (int k = 0; k < 4; k++) Block(a.mid, FRONTY + 16.5 + k * 32, 16.2, k == 1 || k == 2 ? 23 : 75);
```

**LANES-4.** Confirmed with 20,000 rolls: all end on the floor. Handing the ball to the other alley would touch its count, its nine and its `left`. Smallest true fix: the ball goes back to its own trough, as when he walks off with it. The comment on 382 has to change too.

Diff, skiball.zs, `Holds`, after `b.t = b.rest = 0;` (381):
```
-		// it goes up whichever alley it is let go before
+		// over another alley: it is this one's ball, and back in its trough
+		if (at.y > FRONTY - 30 && abs(at.x - a.mid) > 20 && at.x > 1180 && at.x < 1340)
+		{
+			g.x = 12.6; g.y = TROUGHY; g.z = 19; Back(a, b); if (b.mo) b.mo.bInvisible = true;
+			return;
+		}
```

**LANES-5.** Fix is right. Put the test straight after `held[i] = -1;` in `Holds` and keep the ball's number first: `int n = held[i]; held[i] = -1; if (at.x < 640 || at.x > 1112 || at.y < 264) { Homeward(n); return; }`.

**LANES-7.** The bar is up in LN_ROLL and at the ends of LN_BAR and LN_CLEAR. With `l.barZ < 20` added, the second ball rolls on, but its own deck has no pins, so it goes through whatever still stands without touching it. One wrong picture for another. Leave it, or take the fix knowing that.

**LANES-8.** Better than remembering ball numbers: `Now()` already answers "all ten before it". In `Counted`, before the card is written: `int f, k; bool full; [f, k, full] = c.Now(); bool fresh = full;`, then `c.Add(n); Tally(l); [f, k, full] = c.Now();`, and `Tell(l.num, fresh ? 1 : 2, !l.folks);`. In `Tally`: `bool fresh = true;` beside `left = 10`, the mark is `fresh ? "RQLAX" : "RQLAS"`, and after it `left -= g; fresh = left <= 0; if (fresh) left = 10;`.

**LANES-9.** The reader's `does[0] = does[1] = DO_NOTHING` would also wipe a hop that `Bowled` has just given them (112), which is another way into that line. Use: `for (int s = 0; s < 2; s++) if (does[s] == DO_FIVE) does[s] = DO_NOTHING;`. By reading only.

**LANES-10.** guest.cpp: a ball let go down their lane at tic 20 of their swing. The bar went as low as 2.7 (37 is up) and stayed there while their ball rolled through it, about 160 tics a time. Fix: in LN_ROLL, before `d.Tic();`: `if (l.barZ != BARUP) BarTo(l, BARFRONT, min(BARUP, l.barZ + 3.0));`. Not "the same line as LN_WAIT": that one aims at BARDOWN while `guard` is on. With it the bar is up again 12 tics later.

**LANES-12.** Counts repeated exactly (359,226 worst, 54,686 mean; calls 8,692 to 5,481). But strikes at speed 7.5 go from 31.6% to 27.2%, at 11 from 41.5% to 39.9%: the game gets harder, and the pins' numbers were tuned. Without touching the game: test the distance in `Part` before calling `Meets` (260) and `BallMeets` (180). Identical results in the test, mean calls 1,205 to 1,007 (16% less), worst 8,692 to 8,152. Measure on Quest before taking the coarser steps.

**LANES-15.** A card shown behind the closed glass is only read if it is really drawn, so it depends on where he looks. The engine has a map option for this: `PrecacheTextures` in MAPINFO (g_mapinfo.cpp 1352, p_setup.cpp 224-228), which takes full paths and loads a texture's shader pictures with it. Cost: up to 78 MiB held and a longer load for every visit, so measure first.

**"Checked and fine", two lines overturned.** "over another lane it is that lane's" is true only up to the foul line (LANES-X1). "after a load the same two come back" is not true of a chaingunner (LANES-X3). Repeated and right: poker's 2,598,960 hands (0 wrong), the guest's return 0.971, the bowling score (2,000,000 games), tunnelling (0 of 40,000).

## New findings

### LANES-X1: A ball thrown at a slant through the air sails over the next lane or through the wall, then is sucked back
- Severity: LOW
- Kind: bug
- Where: bowling.zs:200-209 (`Part`, ballSt 1), 215
- What happens: past the foul line only a ball near the boards is looked at for the gutter (`bz < BALLR + 1.5`). In the air nothing holds it sideways. When it comes down it is pulled 45% a tic back to its own gutter.
- Proof: side.cpp. Let go 20 high at 30 degrees, 9 a tic: 45 from the lane's middle (the next lane is 52 off, the east wall 40 from lane 4), then back by up to 9 in one tic. 40 high at 40 degrees: 93, back by 25.
- Fix: first line after `bx += bvx * dt; by += bvy * dt;` in the ballSt 1 branch: `if (by < LASTY && abs(bx) > 22.0) { bx = bx < 0 ? -22.0 : 22.0; bvx = 0; }`. It drops into the gutter beside it. S.
- Sure: PROVEN; needs a wild throw let go at hip height or more.

### LANES-X2: After a strike of his, a guest may take a ball from the return without being there
- Severity: LOW
- Kind: bug
- Where: bowling.zs:1031-1040 (FK_GRAB), 1013; cheer.zs:166, 180
- What happens: he throws a strike in the 12 tics a guest stands at the return. The two run together. Then FK_GRAB goes on where it was, and the ball leaps up to 61 units from the return into the guest's hand.
- Proof: FK_GRAB never looks where the man is; `apart` only pauses it. far.cpp: 9 of 2,500 grabs from more than 45 away, 0 with the fix.
- Fix: after `if (fpt < 12) break;`: `if ((m.w - (RETX + side1 * 24, 436)).Length() > 1) { fph = FK_FETCH; fpt = 0; break; }`. S.
- Sure: PROVEN

### LANES-X3: A chaingunner who bowls is somebody else after a load
- Severity: LOW
- Kind: bug
- Where: bowling.zs:951
- What happens: the same two should come back when the room is laid again. `m.who > 0` stands for "he was here before", but who 0 is the chaingunner (hockey.zs:103, `KindOf` answers 0). Another is picked, and the first stays marked busy for the evening.
- Proof: `RSQAS_Person p = m.folk >= 0 && m.who > 0 ? RSQAS_Cast.Him(m.folk) : null;`. Cast people 8 and 9 are chaingunners and `Fits` lets them at POOL.
- Fix: `if (!man[s]) { man[s] = new("RSQAS_BowlMan"); man[s].folk = -1; }` and test only `m.folk >= 0`. Saves made before are fine. S.
- Sure: PROVEN by reading

## Looked for and not found
Script aborts: every index into ball, lane, man, toys, guest, folk, hand and deck followed to its source; no -1 reaches one. Null actors after a load: RSQAS_Loaded lays the toys again in WorldLoaded, before any tic. Endless loops: none. One ball in two hands, or one hand with a ball and a loose thing of clutter.zs: not possible (`st`, `Busy`). `guard` left on: every stray ends and clears it. Ski `left` out of step: not possible. Poker charging or paying gold: it does not. Nothing here can lose progress.
