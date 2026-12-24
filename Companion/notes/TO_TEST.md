# THE SABER DUEL, THE NEW MOVES AND THE HALL READ AGAINST THE ENGINE, 2026-12-24 (branch `companion-check-3-read`). NOTHING LAUNCHED, NOTHING COMPILED

Changed, still to be seen: his saber goes out when a duel ends, also when you beat him; in a duel of sabers he never fires or strikes with the gun he put away;
in the training hall his kicks and punch runs count as his. Scenes 90 to 93 changed: the hand was held the wrong way up, 92 now beats an upright blade
sideways into his cut, and 93's pinkies walk. 93 runs with `rsqco_bash 0`, so that every third blow is a kick.
LEAST SURE OF: 90 to 92 were tried only in a Python model of the duel, with his body and his steps simplified. If the rig draws fewer frames than tics the hand jumps.
TO FEEL: in that model a wide swing begun with his cut touches him almost every time, before his blade is on you. Is he too easy to beat that way?

# THE NEXT LAUNCH: `companion-check-3`, WITH HIS WORD (three are granted, "no checks until code is done and i give the word", 2026-12-24 11:37)

`room.sh <name> short` from that branch: 80, 78, 79, 81, 82, 73, 74, 93 (new moves), 90, 91, 92 (sabers), 59. It builds RSQ Saber from the tree too.
The hall (RSQ Controls) is never loaded in a check: that one is his to walk.
SABERS, LEAST SURE OF: how the hilt sits in his fist; whether his arm looks right going across his chest; whether 0.6 s is long enough to see a cut; the lock.
Tried outside the game (Python): his cuts reach to 50 units and strike from 46; a blade held on the side a line comes from stops it; read right he stops 6 or 7 of your 7 on Normal.

# OWED: THE TRAINING HALL, branch `companion-hall` (2026-12-24). NOT COMPILED, NOT RUN. WAITS FOR HIS WORD

Needs RSQ Controls, Melee, ShieldSaw, Saber, SlowMo, Grenade, Grapple and Miniboss with him; map RSQCLASS (`rsqct_training_debug 1`, `rsqco_debug 1`; `netevent rsqct_class_open <room>` opens a room).
1. He walks from room to room, stands by the south wall, is never in a doorway. The log: "HALL room N", and "HALL he could not get there" should not come up.
2. HANDS, HEADLOCK: empty hands. Hit the teacher: he does nothing. HADOUKEN, SHIELDSAW, SABER: the shot reaches you, he does not dive.
3. DOWN: he stays where he is and you get up by your own kill. MONSTER TIERS: he fights all three waves. THE BOSS: hit one of the squad, he joins in, and none turns on him.
4. ONE ORDINARY MAP with His Kills Are Yours on, and off: the score as before (all his hits now go through `HitBy`).
LEAST SURE OF: GRAPPLE (does he come up on the ledge in time, or only by the catch-up); how he looks turning off at each door; whether 120 west of the door is out of your way in the headset;
both fists up in HEADLOCK (the guard) is also his sign to pose; a stay order in there leaves him behind, as anywhere.

# OWED, 2026-12-24 11:00: LAUNCHES FOR `companion-hunt`, WHICH HOLDS EVERYTHING NOT YET ON `main`. WAITS FOR HIS WORD
