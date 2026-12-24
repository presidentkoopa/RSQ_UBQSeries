# The training hall (RSQ Controls, map RSQCLASS, "RSQ Arcade Tutorial"): what Rip can and cannot do in it

The owner, 2026-12-24 11:02: "rsq controls has a tutorial room, we will need have him come with us if he is loaded and he will need to do everrything we do.
look over that training hall or whatever and note what he can and cannot to before we sennd him in." READ ONLY, 11:10: `Controls/zscript/rsqct/classes.zs`
(line numbers below), `tools/classroom/gen_classroom.py` (the boards). Nothing changed, nothing run.
Twenty rooms in a row, 76 steps on their boards. A room's door opens when YOU have made its move. It reads players only (`Player()`, 353): Rip can stand in any room
and walk through any door that is open, and he sets nothing off by being there.

## Room by room, in the order you walk them
YES: he does it now. OFF: it is coded and has run, and is behind All His Toys, off since 10:40. NO: he has no such move.

| Room | Step | Rip |
|---|---|---|
| THE DOOR | fist on the button | NO |
| | lift the door by hand | NO (he can work a door as Use does, once the button has given it back its special) |
| HOLSTERS | holster at the shoulder; draw with the off hand; both hands to the chest | NO, he has no holsters |
| THE WHEEL | four ways of taking a gun card | NO, the Wheel is a player's. He is given a gun by Use This |
| GUNS | shoot the lock 8 times | NO as he is: he fires only at monsters and the lock is not one |
| | reload | YES, by hand |
| | off hand on the gun | YES, always |
| | gun butt shove | YES, when his fists are off; with them on his fist comes first |
| | pistol whip | NO |
| TWO HANDS | dual, two locks | NO, one gun at a time |
| HANDS | jab | YES |
| | hook | NO |
| | uppercut | OFF |
| | ground pound, clear out | NO |
| HEADLOCK | hold, 3 punches, throw, human shield, wall splat, guard | NO, all six |
| HADOUKEN | punch the shot back; swat bullets | NO by hand. He turns a shot that is coming at HIM with the shield: YES |
| SHIELDSAW | block, bash | YES |
| | ring, perfect block | NO |
| | throw the disc, hit with it | OFF |
| SABER | cut, block | OFF |
| | throw it | NO |
| THE FORCE | push, pull, grip, jump | NO, all four |
| REACH | pull the key, carry, throw and punch a barrel | NO, all four |
| GRENADES | throw one; land it behind the wall | YES: Frag Out at the place. Whether his lob clears that wall is not known |
| | change the type; pin with the teeth | NO |
| FLASHLIGHT AND FLARE | all four | NO |
| GRAPPLE | hook a monster and kick | OFF |
| | chain, ground pound in the air | NO |
| | hook the wall, up on the ledge | YES: he comes up after you with his own hook. The ledge is 96, he can climb 67 |
| SLOW | cross the wrists | NO. A dive from a rocket slows time, and no rocket comes here |
| | hit it while slow | YES |
| | Crisis Dive | NO |
| DOWN | be put down, get up | YES, both ways |
| MONSTER TIERS | three waves | YES |
| THE BOSS | wrist card, start the fight | NO |
| | kill the thralls, kill the Boss | YES |
| SMOKE BREAK | six steps | NO, all six (the door: with your key, YES) |

## What goes wrong if he walks in as he is. He IS there today: nothing keeps him off this map
1. HIS HITS PASS FOR YOURS. His Kills Are Yours names you as the source of what he deals, and the rooms ask only "was it a player's blow?".
   HANDS (1645 on): any blow counts and eight give all three punches, so after your first jab he can shoot the lesson done. HEADLOCK's three punches (1636).
   SHIELDSAW's bash (1621). SLOW (1668) does not even ask whose hit it was. GRENADES' lock (LockHit) takes any RSQ Grenade blast, his too.
2. HIS SHIELD DOES YOUR LESSON. A shot he turns is given to you (`shield.zs` 99), and HADOUKEN, SHIELDSAW and SABER all read that as your own block.
3. DOWN IS OVER BEFORE IT IS TAUGHT. He gets you up in about a second and a half; the room opens as soon as you are up (DownTick), target never shot.
4. THE TEACHERS CANNOT DIE (100000 health, every tic). Once you hit one it is yours, and he shoots at it for five seconds after each blow. If one of them puts
   him DOWN (HADOUKEN's bullets, a fireball meant for you) its death can never get him up: only your hand can.
5. THE HARMLESS BOSS IS NOT HARMLESS TO HIM. The squad cannot see YOU (notarget, NEVERTARGET, and a player is dropped as its target every tic, SquadPin). He is no
   player: it will shoot at him.
6. YOUR GUNS ARE TAKEN AT EACH DOOR (FistsOnly). His are not. He would stand armed in HANDS and HEADLOCK.

## What it takes
A. HE BEHAVES (his side only): on this map his hits are his own; he shoots no teacher, only what the room means to be killed (the waves, the squad, your DOWN target);
   his shield is down in the three rooms where stopping a shot is your lesson; he lets you get up by yourself the first time; he puts his gun away in the fist rooms.
B. HE DOES IT WITH YOU: after your step goes green he does the same on the same teacher. What he has now, with his toys on in here: jab, uppercut, reload, block, bash,
   disc, cut, saber block, grenade, hook and kick, the ledge, a hit in slow motion, DOWN, the waves, the squad.
C. NEW MOVES, each a job of its own: the button, the lift, hook punch, ground pound, clear out, headlock and its five, guard, saber throw, barrel, flare, a smoke.
   Film for them must be found first (Carnegie Mellon's, as his others); where there is none he cannot do it.
D. NEVER HIS: holsters, the Wheel, the Boss's wrist card, the key behind the bars. They are the player's own menus and body. He waits.
For B the hall has to tell him that a step is done: one small request in RSQ Controls, or he reads its handler's `stepsDone` by name of class (they load apart, so a request).
