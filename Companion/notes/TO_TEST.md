# HUNTING YOU, AND AN EQUAL (`rival.zs`), 2026-12-24, branch `companion-brain-rival`. NOTHING LAUNCHED, NOTHING COMPILED

Only with He Thinks For Himself on. Log lines: "HUNT a hint", "HUNT he sees you", "he hears you", "he lost you", "the gauge is full", "he begins again"; "REMEMBERS"; "RIVAL".
1. HUNT ME, stand still out of the way: he comes to about where you were, looks about, goes on, finds you. Behind his back at 300 units he must not turn or shoot.
2. Fire once, or open a door, while he is about: he turns up near there. The same with a quiet gun: nothing.
3. Break his line in a fight: he goes to where you went out of sight; about one time in three he waits instead. After 17 s of seeing you he backs off, is gone, and comes back after 20 to 40 s.
4. 1 v 1 with the shotgun and the pistol: standing, sidestepping, running, near and far. Log: how long he takes. Modelled seconds are at the top of `rival.zs`.
5. Lose to him three times: his next first shot is late. Beat him twice: he comes nearer and shoots wilder. The same with sabers.
6. Go DOWN by a monster (RSQ SlowMo), get up, walk 800 units away, come back with him: he slows, looks at the place, at you, goes past it. The next of that kind (not the same one, five minutes later) is his.
7. HE THINKS FOR HIMSELF OFF: hunt and duel as before.
LEAST SURE OF: his way BACK along your trail (he never went backward before); whether his head's turn really covers the sides; `LastHeard` as his ears with a weapon pack's guns.
A SHOTGUN AT 200 UNITS brings down a man who stands still in 1.3 s, two shots, in the model. It did before too. Is that too much?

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
