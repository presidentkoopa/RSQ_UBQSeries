# The code read of RSQ Arcade Systems, 2026-12-24
Asked 02:20: "use agent for code read on all of our work regarding this room and our arcade structure. use the engine teardown. goal is bug identification and optimization suggestions."
Ten readers read every script file (23,000 lines), the maps, models, shaders and the partner packs' side of each contract, against `RSQ_EngineSurvey/QZD_17.3` and the engine's own source (gzdoom 9afc750). Ten checkers then tried to prove each finding wrong. **Nothing was run and nothing was changed. No fix below has been compiled.** `read/` has the findings, `check/` the verdicts and the corrected fixes: **where they differ, `check/` wins** (many first fixes were wrong).

182 findings, 38 more from the checkers; several are the same bug seen from two sides. None was thrown out whole; some were lowered.

## Stops the game
| # | What | Where |
|---|---|---|
| 1 | The hallway fight: the slab behind him never opens again. The Emergency Teleporter saves him from death into the hall behind it: locked in for good. A step back in the first seconds does it too | ARENA-1, ARENA-X1 |
| 2 | New Route chosen while in the break room: a hand near the route map aborts the script; the walls show the old route every time | SCREENS-2, ROUTE-2 |
| 3 | A letter key on the title with the highlight below GAME START | SCREENS-1 |
| 4 | The rainbow hall, or the hallway fight's exit, to a map that is no longer loaded | ROUTE-1, ROUTE-X7 |
| 5 | Gun Bonsai VR, not the room: Elemental Beam, Blast or Wave on the off-hand gun with fewer than two elements on the main gun | GOLD-X1 |

## Loses his run, his gold, or a whole machine
| # | What | Where |
|---|---|---|
| 6 | The route, ranking and card are written to disk only on a clean quit | ROUTE-4 |
| 7 | An old unfinished route takes over an ordinary game on the same map | ROUTE-3, GOLD-2 |
| 8 | A password typed and backed out of wipes the next route | ROUTE-7, SCREENS-3 |
| 9 | Walking into a hall with a pack missing erases the run | ROUTE-6 |
| 10 | Every rebuild of the room's map kills the memory card's saves | ROUTE-8 |
| 11 | After a finished route the next one opens with the old tally over it, and the old route is ranked twice | ROUTE-X1, ROUTE-11 |
| 12 | After a cold start no password is accepted and TRAINING ROOM is missing until GAME START was opened | SCREENS-X1 |
| 13 | SECRET EXIT FOUND! can never come | ROUTE-5 |
| 14 | Distance Grab takes the goods off the gadget machine for free, from across the room | GOLD-1 |
| 15 | With the patched Corruption Cards no fighter in the ring can be hurt: every fight is a 75 second draw. Do NOT just add RSQAMB to that patch (ARENA-3) | ARENA-2, ARENA-3 |
| 16 | The air hockey paddle is about out of reach in a headset (needs his word) | TABLE-2 |
| 17 | Running, a snap turn or closing a menu can count as a punch or slap: it can smash the route board or buy a 1000 gold continue | CROSS-2, TABLE-3, TABLE-X1 |

## Wrong, but playable
Medium and small ones by place: `check/*.md`. The ones he will meet first: drinks are used up by the hallway fight (BAR-1); reaching for the free drink can lay a bet (BAR-2); the green drink buzzes both hands (BAR-5); half the room is missing on a resumed run (ROUTE-X2, SCREENS-9); every continue gives free gadgets (ROUTE-X3); dancers and hall lights drift off the beat (LOUNGE-1, 2); dancers stand still seen from the bar (LOUNGE-6); the first room never shows dawn (LOUNGE-4); the window's light on the floor goes out when he turns his head (RENDER-7); one press can take two things, and machines sell to a full hand (CROSS-4 to 7, X2); a bowling ball let go past the line jumps back (LANES-1); the pool table lifts him up when he walks into it (TABLE-1).

## Proven right
Poker: all 2,598,960 hands. Bowling: 2,000,000 games scored. Pool: over 800,000 shots, hockey 228,000 goals, bowling 6 million tics: no lock, no ball lost for good. The ring's bets: paid once in every ending. The bartender has no dead end. The animals have none. No missing model, texture or map fault.

## Speed: free, looks the same (check/render.md, list A)
1. Lighter copies of the far furniture: about half of all triangles in the worst views. 2. The arena's two screens stop when he leaves the bar room: two hidden scenes a frame gone, two lines. 3. The halls' light: 318 sums a tic for 32 answers. 4. Pictures loaded with the map: no freeze at the first look at the bar. 5. Cars that cannot be seen through the glass. 6. The menu opens every loaded map each time it is opened. 7. Things parked when he is in another room.
List B there changes how things look and is his to decide; nothing in it is needed on his PC.

## His decisions
- The drinks: do they work in the hallway fight, or wait for the map after it?
- The fixes: write them all, or the first 17 only? They wait for his report on playing it.
