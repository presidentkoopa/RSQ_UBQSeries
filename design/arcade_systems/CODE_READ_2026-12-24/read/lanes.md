# LANES: bowling, ski ball, the two bowlers' cheering, the poker machine

1. No script abort, endless loop or permanent lock was found by reading or by fuzzing 6 million tics of the bowling toy: balls always come home, the pin machine always finishes, the two guests always bowl on.
2. Poker is right: all 2,598,960 hands ranked against an independent ranker, 0 wrong. Nothing in these four files charges or pays gold, so no gold can be lost here.
3. Bowling scoring is right: 2,000,000 random legal games against an independent scorer, 0 wrong totals, 0 wrong frames. Two displays of it are wrong (a spare shown or cheered as a strike).
4. What he will notice: a ball let go past the foul line jumps back; a crawling ball in the gutter can hold a lane up to 43 seconds; ski ball can be walked up and scored by hand (900 a game).
5. Cost: one deck's worst tic is about 360,000 script instructions and 8,400 script calls (mean 55,000 and 1,150). On Quest that is interpreted. Pins are 24,480 triangles an eye, the lane walls 31,152.

CRASH 0, HIGH 0, MEDIUM 4, LOW 7, optimization 4 (counted apart).

**Read in full:** bowling.zs, skiball.zs, cheer.zs, poker.zs, toys.zs, order.zs, cast.zs; tools/arcade/forge/lanes_try.py and lanes_try/ (conv.py, stub.h, main.cpp, pins.cpp, rings.cpp); SNDINFO.lanes; shaders lane.fp, laneball.fp, lanewall.fp, pokercard.fp; tools/arcade/room_lounge.py.
**Read in part (only what these call):** handler.zs (1-400, 480-777), handboard.zs `RSQAS_Grips`, hockey.zs `RSQAS_HockeyBuzz`, fallmap.zs `RSQAS_Page`, clutter.zs `Busy`, lounge.zs (seats). bar.zs only by search: nothing in the four files calls it except order.zs's guests (`RSQAS_BarFolk`); lane "bar" has it.
**Tests** (throwaway, /home/claude/audit/tmp_lanes): deck.cpp, gut.cpp, long.cpp, back.cpp, ski.cpp, ski2.cpp, poker.cpp, cnt.cpp, calls.cpp, sub.cpp. They run the mod's own text turned into C++. They are not the engine.

---

### LANES-1: A bowling ball let go with the hand past the foul line jumps back toward him
- Severity: MEDIUM
- Kind: bug
- Where: bowling.zs:801-804 (`Loose`), 763 (`Down`)
- What happens: in VR the arm is still going forward when he lets go, so the ball is often past y 484 at that moment. The ball is then put at 484.1 whatever its place was, and rolls from there. Same tic, so what he sees is one step backward and then the roll.
- Proof: `if (b.p.y >= FOULY) { int at = LaneAt(b.p.x, 21); if (at >= 0 && b.v.y > 0) { Down(i, at); return; }` and `d.Throw1(b.p.x - l.mid, FOULY - HEADY + 0.1, ...)`. back.cpp, throw at 7.2 a tic: let go 10 past the line, drawn 490.5 then 491.3 (it stands still for a tic); 20 past, drawn 500.5 then 491.3 (9 units back, 27 cm); 25 past, 505.5 then 491.3 (14 back, 42 cm). Standing on the lane, more.
- Fix: start the roll where the ball is, held to a sane distance: `clamp(b.p.y, FOULY + 0.1, FOULY + 40) - HEADY`. S.
- Sure: PROVEN for the jump. How often his hand is past the line at release: NEEDS A RUN (one throw in the headset).

### LANES-2: A ball that creeps into the gutter can keep its lane shut for up to 43 seconds
- Severity: MEDIUM
- Kind: bug
- Where: bowling.zs:652, 655 (`LN_ROLL`), 211-217 (`Part`, gutter), 778 (`Stray`)
- What happens: a weak roll slows on the boards, then drops into the gutter at almost no speed. Nothing slows it further there and nothing calls it stopped, so it crawls until the 1500-tic limit. The lane takes no other ball meanwhile, and the pins and the card wait. The same ball on somebody else's lane holds that lane's bar down as long, and the guests stand and wait to bowl.
- Proof: line 652 looks only at a ball on the boards: `if (d.ballSt == 1 && v < 0.04) d.ballSt = 4;`. In the gutter `by += bvy * dt` has no friction. Example found: `ballSt 2 by -98 bvy 0.1288`. gut.cpp, 20,000 throws a band: speed 1.2 to 1.6, busy over 20 s in 20.7%, reaching the 1500 limit in 0.77%; 1.6 to 2.0, 2.1% and 0.01%; from 2.0 up, never over 617 tics. A swung throw is at least 2.6 (line 906), so this needs a dropped or nudged ball. long.cpp: longest lane phase 1499, longest stray 1499, guests waiting with the ball in hand up to 1191.
- Fix: in `Part`, keep a gutter ball at a least speed: `if (bvy < 1.5) bvy = 1.5;` in the `ballSt == 2` branch. S.
- Sure: PROVEN

### LANES-3: Ski ball: he can walk up onto the alley and put the balls in the hundreds by hand
- Severity: MEDIUM (it pays nothing, so only the game itself is spoiled)
- Kind: bug
- Where: skiball.zs:177 (`Lay`), 379-393 (`Holds`)
- What happens: the first three blocks of each alley are 23 high and a player steps up 24. He walks up the lane to y 512, and the 100 holes (y 547.8) are 35 units (1.04 m) from his middle, the 50 (y 544.7) 32. He holds a ball over a hole and lets go.
- Proof: `Block(a.mid, FRONTY + 16.5 + k * 32, 16.2, k < 3 ? 23 : 75)`. Engine: MaxStepHeight 24 (wadsrc/static/zscript/actors/actor.zs:423), players are CANPASS (player.zs:113), a solid actor whose top is no more than that above him is stepped onto (src/playsim/p_map.cpp:1910-1911, 2383; p_mobj.cpp:4385-4396). The fourth block's front is at 528.3, he is 16 wide. Release has no check of where the hand is. ski2.cpp: let go in the corner ring, 100 in 99% of 20,000; in the 50's ring, 50 in 100%. Nine balls, 900; rolling it as meant gave 130 to 450 in the harness.
- Fix: make the first block too high to step on (`k < 3 ? 23 : 75` to `k == 0 || k == 3 ? 75 : 23`), which still lets hands through; jumping is allowed in this map, so not 25. Or, in `Holds`, send any ball let go past y 60 back to the trough. S.
- Sure: PROVEN that he can climb and that the drop scores; the reach of 1.04 m with a lean is LIKELY (stand there once in the headset).

### LANES-4: A ski ball rolled up the alley beside its own falls through that lane
- Severity: MEDIUM
- Kind: bug
- Where: skiball.zs:382 (comment), 392 (`Holds`), 56 (`Bit`), 308 (`SK_FLOOR`)
- What happens: he takes a ball from one alley and rolls it up the next (40 units over). The ball goes through the lane to the floor, then jumps to the front of the alley and is put back in its own trough.
- Proof: the comment says "it goes up whichever alley it is let go before"; the code uses the ball's own alley, `g.Send(clamp(at.x - a.mid, -200, 400), ...)`, and `if (y < 0.5 || abs(x) > HALF + 2.4) return; // not over the alley: it falls on`. ski.cpp, 20,000 rolls at x 40: 100% end on the floor. On the floor `if (g.y > -SR) { g.y = -SR; ...` moves it to the front in one tic, from as far back as it got.
- Fix: either hand the ball over (find the alley under `at.x`; if it is free, run the ball there and count it there), or refuse the throw and call `Back`. The comment then has to say which. S to M.
- Sure: PROVEN

### LANES-5: A ball let go in the bar or the lounge flies through the wall
- Severity: LOW
- Kind: bug
- Where: bowling.zs:808-809 (`Loose`), 887 (`Holds`, 330 away); skiball.zs:309-310 (`SK_FLOOR`), 364 (460 away)
- What happens: he may carry a bowling ball 330 units from the return, which is into the bar room and the lounge. Let go there it is put inside the bowling room at once: from the bar at (1000, 150) it lands at y 270, 120 units on, through the wall; from the lounge at (1200, 400) at x 1106, 94 units. A ski ball let go in the bar at (900, 200) goes 242 units east.
- Proof: `if (b.p.x < 646 || b.p.x > 1106) { b.p.x = clamp(b.p.x, 646, 1106); ...}`, `if (b.p.y < 270) { b.p.y = 270; ...}`, `if (wx < 1142 || wx > 1554) { g.x = clamp(wx, 1142, 1554) - a.mid; ...}`. The rooms are x 640 to 1112, y 264 on (room_lounge.py).
- Fix: at release, if the hand is outside the room's box, `Homeward` (ski: `Back`) with a short sound in place of throwing. S.
- Sure: PROVEN

### LANES-6: A very slow bowling ball stops on the boards and vanishes there
- Severity: LOW
- Kind: bug
- Where: bowling.zs:652, 676, 715
- What happens: a ball that crosses the line at under about 1.8 stops before the pins (at 1.2 it stops 307 short of the head pin). The bar comes down, sweeps only the pins' end, and the ball disappears where it lies. It counts as a throw of nothing.
- Proof: the comment on 652 says "the bar takes it too", but `Sweep` moves only a ball that is at the pins: `d.by < y + 4.4 && d.by > -8`; then `Homeward` hides it. deck.cpp gives the stopping places.
- Fix: the least speed in `Down` is `max(b.v.y, 1.2)`; 2.4 is the least that reaches the pit in the test. S. This also removes most of LANES-2.
- Sure: PROVEN

### LANES-7: A second ball thrown at a lane that is still busy vanishes in the open before the pins
- Severity: LOW
- Kind: bug
- Where: bowling.zs:776-777 (`Stray`), 764 (`Down`)
- What happens: the ball that does not count is stopped "against its bar", but the bar is only let down when the lane is waiting. While the first ball rolls or the pins are being set the bar may be up, and the ball knocks on nothing and is gone.
- Proof: `if (!l.shut && l.ph == LN_WAIT) l.guard = true;` against `bool stops = !l.shut && d.by > BARFRONT - BR - 1;` which never looks at `l.barZ`.
- Fix: when the bar is up, let it roll on into the pit (its own deck has no pins): `stops = !l.shut && l.barZ < 20 && ...`. S.
- Sure: PROVEN

### LANES-8: All ten on the second ball is a spare, but it is cheered as a strike
- Severity: LOW
- Kind: bug
- Where: bowling.zs:729 (`Counted`); 585 (`Tally`, tenth frame only)
- What happens: (a) a gutter ball, then all ten: the two guests run together and slap hands as for a strike. (b) In the tenth frame the board shows the strike's X for it in place of the spare's mark; also for strike, nothing, ten. The count itself is right.
- Proof: (a) `Tell(l.num, l.upWas == 1023 ? 1 : 2, ...)`: after a gutter ball all ten still stand, so `upWas` is 1023. (b) `m = left == 10 && (k == 0 || f == 9) ? "RQLAX" : "RQLAS"`: after a 0, `left` is still 10.
- Fix: (a) take which ball it is from `Now()` before `Add`: a strike only when the rack was new. (b) remember whether the ball had a fresh rack (k 0, or the one before it cleared the pins). S.
- Sure: PROVEN

### LANES-9: Rarely, the two guests go on hopping on the spot for many seconds after his strike
- Severity: LOW
- Kind: bug
- Where: cheer.zs:160 (`Meet`), 195-197 (`One`)
- What happens: he throws a strike in the very tic the guest picks a ball up. The meeting is called off, but both stay in the "run together" action with its leaps, one with a ball in his hands, until the next strike, spare or gutter ball.
- Proof: `if (does[0] != DO_FIVE || ... || Carries(0) || Carries(1)) { meets = false; bowl.apart = 0; return; }` does not clear `does`; `met` stays below 0, so `if (met < 0) up = 4.5 * abs(sin(t * 15.0));` runs on. Order in the tic: `StepLane` tells cheer.zs, then `Bowlers` (apart is still 0) takes the ball, then cheer.zs steps. long.cpp: 2 times in 6,000,000 tics of steady play, 651 tics (19 s) each on average.
- Fix: `does[0] = does[1] = DO_NOTHING;` on that line. S.
- Sure: PROVEN (rare)

### LANES-10: The pin bar hangs half down while the guests' ball rolls under it
- Severity: LOW
- Kind: bug
- Where: bowling.zs:761 (`theirs`), 635-636, 1044
- What happens: a guest looks whether the lane is free, then swings for 36 tics. If the player rolls a ball down that lane in that second, the bar starts down; the guest's ball still counts, the lane leaves its waiting state, and the bar stays wherever it was while the ball passes through it.
- Proof: the check at 1044 has `!l.guard && l.barZ == BARUP`, `theirs` at 761 has only `l.ph == LN_WAIT`; only `LN_WAIT` moves the bar.
- Fix: in `StepLane` `LN_ROLL`, raise the bar with the same line as `LN_WAIT` uses. S.
- Sure: LIKELY (by reading)

### LANES-11: The trial harness no longer builds, and what its stand-ins hide
- Severity: LOW (tools only)
- Kind: bug
- Where: tools/arcade/forge/lanes_try/stub.h, main.cpp
- What happens: `lanes_try.py play` stops with `'struct RSQAS_Toy' has no member named 'Bowled'`. With that added it stops at a null `room`. So bowling.zs has not been tried whole since `Tell` and `apart` came in. `pins` and `rings` still run.
- Fix: `virtual void Bowled(int,int,bool){}` in the stand-in toy, the toys' list declared before it, and `B->room = K->room = TOYS` in main.cpp. With those three it passes on six seeds. S.
- What it cannot show even then: walking (blocks have no body: LANES-3), walls and floors (`IsPointInLevel` always true, floor always 0: LANES-5), what is drawn from tic to tic (LANES-1), `Dress` (its body is cut out) and the scaling of the guests, missing frames of a monster (`Go` always succeeds, `ended` never comes), cheer.zs, order.zs beyond `Mark`, the 700-unit rest, saves and loads, sounds that hang, script integers (`min`, `max` and `abs` give doubles there), the cost of anything.
- Sure: PROVEN

---

## Optimization

### LANES-12: The pins' reckoning is the heaviest script here; fewer steps cost it little
- Severity: LOW on PC, MEDIUM on Quest
- Kind: optimization
- Where: bowling.zs:252 (`Tic`), 226-242 (`Part`)
- What happens: a tic is cut into up to 26 steps, each trying up to 45 pairs. One deck, one tic: worst about 359,000 instructions and 8,400 script calls; mean while pins move 55,000 and 1,150; over 300,000 in 150 of 326,407 tics. Up to four decks can run at once (his free lanes and the guests'). On PC with compiled script this is nothing (a whole throw is 0.3 ms as C++). On Quest every call is interpreted and gets its own frame (teardown 25, section 1, points 6 and following).
- Fix: `clamp(int(most / 0.8) + 2, 4, 16)`. sub.cpp, 24,000 throws each way: calls worst 8,692 to 5,481, mean 1,205 to 869 (28% to 37% less); mean pins 6.76/8.40/8.84 to 6.68/8.37/8.81 at speeds 4/7.5/11; strikes 4.1/31.6/41.5% to 3.5/27.2/39.9%; nothing tunnelled that did not before. S.
- Sure: PROVEN for the counts (instructions are my count of operations and array reads, not the VM's own). Milliseconds on Quest: NEEDS A RUN (`stat vm` during a strike).

### LANES-13: Triangles: forty pins and the walls' neon
- Severity: LOW
- Kind: optimization
- Where: models/rsqas/bowlpin.md3 (612 triangles), lanewall_left/right/over.md3 (9,866 / 14,318 / 6,968 in 20 surfaces), bowling.zs:488, 500
- What happens: 40 pins are 24,480 triangles and 40 draws an eye, 550 units away from where he stands. With the walls, about 62,000 triangles an eye in this room, twice a frame.
- Fix: a pin of about 200 triangles saves 16,500 an eye; the walls at half save 15,500. M (the generators are lanes.py and lanewall.py).
- Sure: PROVEN for the numbers; whether it matters on Quest NEEDS A RUN.

### LANES-14: Texture memory
- Severity: LOW
- Kind: optimization
- Where: models/rsqas/lanewall_* (three 2048, six 1024), ski0.jpg, ski1.jpg, ski2.jpg
- What happens: as RGBA with mipmaps the lane walls are 96 MB, bowling 33, ski ball 30, poker 78 if every card has been seen (138 pictures). ski0, ski1 and ski2 are the same file three times (same md5); only their spill pictures differ.
- Fix: the lane walls at 1024 with 512 masks: 96 to 24 MB. One ski picture with the color given another way: 10.7 MB. S to M.
- Sure: PROVEN for sizes. Compression by the driver not looked at.

### LANES-15: A poker card's pictures are read the first time it is dealt
- Severity: LOW
- Kind: optimization
- Where: poker.zs:222-223 (`Draw`)
- What happens: each card is a skin of its own with a monster picture beside it. The first time each is drawn it has to be decoded and sent up; an ace's monster is 912 by 1084. The first hands of a visit may stutter on Quest.
- Fix: show each unseen card once behind the closed glass while the room is being laid, one a tic. M.
- Sure: NEEDS A RUN (watch the frame time over the first five hands)

---

## Checked and fine
**Bowling.** Tunnelling: 40,000 balls at 8 to 11 a tic (11 is the most a throw can have), none passed the pins; in the coarse steps before y -24 a ball moves 2.75 a step and cannot reach a pin. Pins that never settle: 3.3% of 60,000 throws end by the 150-tic clock, never later. No number went NaN, no pin sank, none came nearer than 33 before the head pin; one that would is taken away. Pin machine: longest busy without LANES-2 about 350 tics. `LN_WAIT` bar: it reaches `BARUP` exactly. Balls: each one on the return exactly once or in exactly one other state, checked every tic for 6,000,000; every state has an end. A ball off a lane bounces at the line; over another lane it is that lane's. Taken or shut lanes: ball home, no count. Both hands can hold a ball each; one ball cannot be in two hands. Two on a lane: the turn changes only when a frame is done, the tenth's extra balls included, and both cards are cleared together. The guests' `fball` coming home and being thrown by him while they still watch: 61 tics of machine against 110 of return, so it is let go first.
**Guests.** Every phase of theirs has a way out; they wait at most 300 tics for him at the return and 500 on the lane. `apart` is set to 2 anew each tic, so it cannot stick. The two are put in the cast's "busy" place for the whole visit; that is meant, the cast is made anew each room, and after a load the same two come back. Their lane can never be shut by order.zs (`Mark` answers false), so the "lane has gone dark" branch (1004-1012) only runs if somebody sets `shut` by hand.
**Loops that hang.** The toys rest when he is over 700 away, with a ball perhaps rolling; `lane_roll` is silent at 620 and `ski_roll` at 260 (SNDINFO.lanes), so he does not hear it, and it goes on when he is back.
**Throw detection.** Late frames: a hand that did not move is counted and the next step shared out; over 6 stale tics gives no throw; a snap turn or a leap over 14 is dropped. Two hands have a swing each. Left-handed: the hand index is the engine's main and off hand throughout, only the buzz looks at the scheme.
**Ski ball.** 180,000 balls: longest 122 tics, no NaN, none lodged. `left` counts every ball once. The button does nothing while balls are left. Overhand throws from the front score no better than rolls (mean 10 to 17 against 13).
**Poker.** Ranking and pay table right (4000 250 125 45 30 20 15 10 5 for 5). Shuffle fair (first card within 1% over 3,000,000). A draw uses at most 10 cards. Credits stay between 0 and 99,999 and the display has five digits. The red button during the count banks the rest once. Leaving mid-hand freezes it. A guest plays with his own hundred and the player's is given back. A guest's play returns 0.971 of a bet.
**Saves.** `Lay` builds all of it again and clears hands, balls and cards; `+NOSAVEGAME` actors read back as null (teardown 23, 4.4) and every use before `Lay` tests for null. A game under way is lost on a load, as the files say.
**Arrays and nulls.** `ball[l.ball]` is read only while a ball is on the lane; `lane[b.where]` only for a stray; the card holds 21 of 24. No division by a value that can be 0.
