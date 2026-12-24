# The training hall (RSQ Controls, map RSQCLASS, "RSQ Arcade Tutorial"): what Rip can and cannot do in it

The owner, 2026-12-24 11:02: "rsq controls has a tutorial room, we will need have him come with us if he is loaded and he will need to do everrything we do.
look over that training hall or whatever and note what he can and cannot to before we sennd him in." READ ONLY, 11:10: `Controls/zscript/rsqct/classes.zs`
(line numbers below), `tools/classroom/gen_classroom.py` (the boards). Nothing changed, nothing run at that hour; plan A since, below.
Twenty rooms in a row, 76 steps on their boards. A room's door opens when YOU have made its move. It reads players only (`Player()`, 353): Rip can stand in any room
and walk through any door that is open, and he sets nothing off by being there.

## PLAN A IS CODED (2026-12-24, branch `companion-hall`). NOT COMPILED, NOT RUN
`Companion/zscript/rsqco/hall.zs`, and one-line hooks where he acts. RSQ Controls is not changed and nothing had to be asked of it. Off this map
`InHall()` is false and every hook answers what it did before.

| | What he does in there | Where |
|---|---|---|
| A1 | His hits are his own, whatever His Kills Are Yours says. All nine places that deal damage now ask one function, `HitBy()`; a shot he turns and a grenade he throws ask `TurnedBy()`. No gadgets | hall.zs; bash, blade, hookkick, marine (2), melee, sawthrow, upper, whip; shield, bat, nades, gadget |
| A2 | He leaves alone what carries the hall's item `RSQCT_Held` or has 50,000 health or more, in choosing, striking, in a stray pellet, and in what he calls out. What he hits no longer turns on him. Grenades only in MONSTER TIERS | `HallSpares`, `HallNoNades` |
| A3 | HADOUKEN, SHIELDSAW, SABER: no shield, no bat, no dive; and a shot goes through him, so his body does not stop it either | `HallNoStop` |
| A4 | In DOWN's room he does not get you up, nor touch the monster, until that room's door is up. DOWN in any other room: he comes at once (else a DOWN elsewhere would have used up "the first time") | `HallLesson` |
| A5 | Empty hands, and no shot, in the twelve rooms that take your guns and give none: THE DOOR, HANDS, HEADLOCK, HADOUKEN, SHIELDSAW, SABER, THE FORCE, REACH, GRENADES, FLASHLIGHT, GRAPPLE, SMOKE BREAK. No fist either: nothing in those rooms is his to hit | `HallNoGuns` |
| A6 | Nothing in the hall can hurt him. You can not be hurt there either (god mode), so it is the same rule for both; and he can not go DOWN, so he can not be stuck DOWN | not SHOOTABLE, `DamageMobj` |
| A7 | He stands by the south wall, 120 west of the door you came in by (a second place 128 further west when you are standing there). Teacher, board and way out are north of it. With a monster to fight he comes up beside you | `HallTick` |
| Doors | He walks from his place through the next door by himself, never stops short in a doorway, and works no door until it has once been up. There is no lift and no teleporter to follow in the hall (the last pad ends the map) | `HallOnward`, `HallShut` |

Which room you are in is read off the map: the sector tag under you (100 + room; the Boss's plate 150), the last one kept in a doorway, as the hall does it.
A lesson is over when its door (tag 200 + room) has been up. Measured from the map file with a script, not in the game: both his places are flat, empty floor in
all twenty rooms, and 16 of the 19 ways on to the next room are straight and clear. HADOUKEN (its mound), GRENADES (its wall) and GRAPPLE (its acid) are not: there
he takes your trail, his hook, or the catch-up.

ALSO CHANGED, because the code showed it spoils a lesson and the list below did not have it: he throws you no ammo, stimpack or grenade in the hall; he hooks after you
only to where he can not climb (else at every kick in GRAPPLE); no 1 v 1, Hunt or Against; no gun check with empty hands (it would never have ended).

### What was wrong or missing in the reading below
- "Its death can never get him up: only your hand can" (4): not so. His own clock gets him up after 40 s (`marine.zs` DOWN_FOR, LATE_FOR). He was never stuck for good.
- "He can shoot the lesson done" in HANDS (1): three of its five steps. Ground Pound and Clear Out are RSQ Melee's own events and need you.
- SHIELDSAW's bash (1) counts his blow only while your off hand holds the shield.
- "His are not" taken (6): true, but eight rooms give you guns again (THE WHEEL, HOLSTERS, GUNS, TWO HANDS, SLOW, DOWN, MONSTER TIERS, THE BOSS).
- Missing: his BODY stopped the shots and bullets of the three lessons; he could open THE DOOR once the button was pressed, and SMOKE BREAK's with your key,
  and the hall counts a door that is up as the lesson done; a grenade of his at HANDS' teacher counted as your punch.
- The rest was checked against the code and is right.

### Not exact, and the one request that would make it so (NOT asked for)
THE BOSS: the hall keeps you "in" the room while any of the squad lives. RSQ Miniboss says only whether its miniboss does. Step out with the miniboss dead and a thrall alive, and
he is a room ahead: gun away. A service of RSQ Controls that answers its own room number would close it. For plan B the same service would say which steps are done.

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

## What goes wrong if he walks in as he is (before plan A)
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
