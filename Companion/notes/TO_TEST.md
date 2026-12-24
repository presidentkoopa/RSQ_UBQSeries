# OWED: WHERE HE STANDS (`place.zs`), branch `companion-brain-place`, 2026-12-24. NOT COMPILED, NOT RUN. WAITS FOR HIS WORD

Switch: He Thinks For Himself (`rsqco_brain`). Off, StandMove says false at once and FightMove and the trail are as they were. The log (`rsqco_debug 1`): lines "PLACE", with the traces a tic.
1. A fight in the open: he goes beside you and stays on that side, sidestepping. Turn your gun slowly onto him: he is out of it at once. Do it with the other gun too.
2. Walk sideways through him: he steps back and you pass in front of him. Run: he holds or comes after you. Reload in a fight: close beside you, standing, shooting.
3. Through a door (64 and 128 wide): half a second after you, the side you did not turn to, never stopped in the opening. Then the same with monsters in the room.
4. At ease, stand still: he comes from behind you to one side of your view, once in ten seconds at most. Use on him, a fist bump and your hand on his shoulder must still be easy.
5. THE 24 MAPS AGAIN with the brain on (the walker): the wait at doors and the step aside after one are new in his following.
Tried outside the game only (a Python model, thirteen small fights seen from above): about 0.7 traces a tic, 3 at worst.
LEAST SURE OF: how often a plain corridor's end is taken for a door; whether his guns' lines in the headset (angle 90 short, pitch turned over) are read right when a gun hangs;
that beside you is 70 to 90 degrees off your view when you look straight at them, so you see him only when you look his way; his sidestep in a narrow corridor (he stays behind you there);
floors laid over floors (3D floors) are not known to him here, as in Walkable: there he is as he was.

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
