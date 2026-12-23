# What is waiting to be tested (opened 2026-12-23 14:20)

His words, 14:18: "code only, checks when i say so, keep me informed what you code" and "keep a log of what you want to test".
14:19: "USE A NEW FUCKING BRANCH FOR EACH FUCKING FEATURE YOU CODE".

So: no rig run of any kind until he says. Every feature is its own branch off `main`, pushed, its commit marked NOT
TESTED. `main` and `pk3/RSQ_Companion.pk3` stay as the last state that was checked (commit 71bbbc875, 14:17). This page
is the list of what each branch needs when he says "check". It lives on `main`.

A branch that has never been compiled may not even load: the first test of every branch is "does the pack start".

| Branch | What it adds | What I want to test, in one run where possible |
|---|---|---|
| `companion-fight-move` | B1. With a monster in sight he holds the distance his gun wants and sidesteps, gives ground now and then, flips sides when a step is blocked. Never into your line of fire, never beyond 320 units of you, never inside 40 | 1. The pack starts (it has never been compiled). 2. A walked fight on MAP01 with the log on: he moves while he shoots (his log's speed is not 0 in a fight), shots and kills are about what they were (16 shots, 11 kills in 50 s with his own shotgun), he is never DOWN more than before. 3. A close picture strip of a fight: his legs sidestep and his chest stays on the monster. 4. The 24-map sweep: no new catch-ups, average gap about the same (85 to 120) |
| `companion-reaction` | B2. At ease for 2 s, the next monster costs him 9 tics before his first shot. His aim closes 35% of what is left a tic, at most 10 degrees a tic (it was a flat 20) | 1. The pack starts. 2. The same walked fight: the first SHOT line of each new fight is at least 9 tics after the monster is picked; shots and kills over 50 s do not fall by more than a quarter; he is not DOWN more often. 3. A monster that circles him fast (a lost soul, a pinky): does he still get on it, or does the slower aim never catch up |
| `companion-break-room` | D1. He fires at nothing on Arcade Systems' break room maps (RSQAR00 to RSQAR09) | 1. The pack starts. 2. Get into the room (GAME START, Arcade Route: the rig would not go there by console, so this may need him or a walker that presses the menu) with the arena fighting: his shot count stays 0. 3. On any other map he still fights |
| `companion-laser` | C1. A line of particles from his muzzle to what he aims at, a dot at the end, his own colour (0x40FFC0); menu row His Laser | 1. The pack starts. 2. One picture of him aiming at a monster: the line starts at his muzzle, lies along his aim (not mirrored left to right: the y of a particle's offset is the thing to check), and ends on the monster. 3. It is gone when he lowers the gun, and with the menu row off. 4. Frame time with it on, in a fight |
| `companion-rifle-butt` | B5. A monster he faces within 20 units of him is struck with the gun (2 to 20, shoved back by its mass), every 30 tics; not with a pistol or the saw. The gun goes out 18 cm and back | 1. The pack starts. 2. A pinky let reach him (god off for him is how he is anyway): BUTT lines in the log, the pinky's health falls, it is shoved, he is DOWN less often than without. 3. A close strip of one blow: the gun goes out and comes back to his shoulder, his hands stay on it. 4. The sound: "skeleton/melee" is Doom II's; nothing was heard |
| `companion-that-one` | C2. A fifth order item, THAT ONE: the monster your gun hand points at is his first, for 20 s or its life, and he may finish it. Its icon and the mark over the monster are RSQ ShieldSaw's lock diamond in his colour (the icon first drawn by this lane was thrown out: his word, 14:28) | 1. The pack starts; the item is in the inventory and on RSQ Wheel's ITEMS ring with the diamond icon. 2. `use RSQCO_CmdThat` while looking at a far monster with a nearer one about: the diamond stands on the far one, his next SHOT lines are at it, and it dies by his hand though the player hurt it first; the diamond goes when it dies. 3. Pointed at nothing: he shakes his head. 4. Pointed at him: it looks past him. 5. With RSQ ShieldSaw loaded too: its green diamonds and his do not fight over a monster |
| `companion-down-crawl` | C5. Down, in sight and 56 to 640 units off, he moves toward you at 0.6 units a tic; inside 200 his left hand is held out to you | 1. The pack starts. 2. `tools/downtest`: his distance to the player falls while he is DOWN and stops at 56. 3. A close strip: what his legs do while he moves on one knee (they may walk; they should not), and the hand held out, open, toward the player. 4. Revive by Use still works from the new spot |

## Still unchecked on `main` (built and run, but not all of it seen)
- His kit (A4, A5): the double chosen up close on a big monster; rockets chosen far off; the BFG on a boss. Only the
  pistol and the chaingun were seen chosen.
- The saw (A3): never fired at anything; he does not close in.
- The hand reload (A8): the hand's path was logged for the pistol and the shotgun and is right by the numbers. NOT judged
  for looks on any gun; the chaingun's, plasma's, rocket's and BFG's reloads were not looked at at all.
- The gun rack (A2): one side only. His fingers on each grip and the pistol's second hand were not looked at closely.
- Outfits: seen standing, from the front. Not from behind, not moving.
- The break room: whether he shoots the arena's fighters.
- With every series pack loaded: him following and fighting (RSQ Controls held the rig's clock).

## Art made by this lane that should be series art instead (his word, 14:28)
- The four older order icons (`graphics/RQCIST`, `RQCICM`, `RQCIGO`, `RQCIFR`: a red, green, blue and yellow disc) were drawn by this lane on 12-23 morning. They are on `main`. To be replaced from the series' own art when he says which.
- The three footstep and landing sounds (`sounds/rsqco/`) were synthesised by this lane. Same.
