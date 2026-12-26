# The squad room: what Rip's own code says about it (2026-12-25)

**THE OWNER, 2026-12-26 10:15: "none of this is right. nevermind." Every idea on this page is Claude's and is REJECTED. Do not build from it. What is read from the code, with a file named, still stands.**

**HE CORRECTED THIS, 21:12: "It's more about what to do with a modular arena / floor that can allow us to test him out in various ways. Maybe this is a dead end."**
So the room is for TESTING RIP. "Put him ACROSS from you" below is a game, not that: read it as a note on his kick, no more.

## Is it a dead end? Floors made up from nothing, yes. Places from the owner's own maps, no
MEASURED from the five sets in `WADs/`, 161 maps: the busiest fight in each that you can walk to, laid on 19 by 15 platforms of 64 (`tools/classroom/floorfit`; picture `floors.png` there). NOT TRIED IN THE ENGINE.
| | median of each set |
|---|---|
| Of the area, comes out at its own height | 89 to 94 of 100 |
| Ways a monster can walk that are still there | 97 to 98 of 100 |
| Blocked ways that open by mistake (thin walls) | 8 to 17 of 100 |
| Open floor within 192 above the commonest one | 59 to 86 of 100 |
LOST: thin walls, doors, ceilings, slants, anything taller than 192. So taking a door is tested on a real map, not here. And nothing can hurt Rip in that room (`hall.zs`), so he never goes DOWN there.
WHAT IT GIVES that a map does not: the same ten seconds again at once, with one thing changed (a ledge a step higher, other monsters, one marine or three).
FIRST PLACES, if he wants it: where he saw Rip grapple, kick off, shoot and throw the disc (he has not said which map); the window niche on MAP13 his hook took him up to, where he stood (`TO_TEST.md`).
WHEN THE REAL MAP IS ENOUGH: `testsquad` already runs him on MAP13 by itself. The room is worth it only for doing one moment over and over.

# What was read before that

READ: `main` at 0c7e15319, the same files as his folder. NOTHING HERE WAS RUN. The idea at the end is Claude's; he has not agreed to it.
It answers the handoff "what he wanted, and how I kept missing it", which left this open: "If the air is Rip's, what do you do that makes HIM look over?"

## That question was the wrong way round
| The handoff said | The code says |
|---|---|
| The ground is yours, the air is Rip's | Yours is the bigger hook: 1024 units, any height, kick after kick without landing (Grapple README). His takes a monster no more than 96 above or below him, once in 10 s (`hookkick.zs`), and he has no chain |
| What makes him look over? | Kick something. What you kick is worth +200 to him while it is off the floor and within 400 of you, and he may drop what he is on for it at once (`brain.zs` 298, 321; `tandem.zs`) |

And you need each other by the numbers: your kick does 30, an imp has 60. "Let him finish it" is the owner's word.
In the slow motion your kick starts (1.5 s, then 0.3 s less each kick) you hang and the monster falls slowly. Rip alone is at full speed.
It goes the other way too: what he uppercuts he will not touch until it lands (`upper.zs`). That one is OFF unless All His Toys is on.

## Why the room never showed it
- Any squad job switches off his hook and his thrown disc: `BNA_AWAY` wants `sqRole == 0` (`brain.zs` 371). "Stay" and "go there" switch off his hook (`hookkick.zs` 121).
- The lessons push his kick, disc, uppercut and headlock back every tic, on purpose (`lessons.zs` 124).
- In a fight he stands beside you, 70 to 90 degrees off where you look, never ahead: "ahead of you is no place at all" (`place.zs` 27, 319).
- He does not hook what you hurt in the last 5 s, nor what is straight in front of you (`hookkick.zs` 121 to 129).
So GO ROUND, HOLD, DOOR, plates and posts each take away the thing the owner liked.

## The idea: put him ACROSS from you
A kick sends a monster the way the kicker was flying. Beside you, he and you both kick them away. Across from you, what you kick goes to him and what he kicks comes to you, and all of it is in front of your eyes.
- The floor's job: platforms 64 to 72 high between you, 200 to 600 apart, a monster on each. Too high for them to step off, inside his reach, and a kicked one falls longer: about 1.7 s in the slow motion against 1.0 on the flat (worked out from the code's numbers for an imp, not tried).
- The floor changes only while you are off it. Then nothing under you ever moves, and leaving the ground is what turns the page.
- It is the same game with sides: his team across from yours.
- The man in the press box is at a match.

## What stands in its way
1. He must be let stand ahead of you in there. Today he may not.
2. HIS KICK IS NOT A PASS YET: nothing marks what he kicks as yours. Only his uppercut does.
3. `ThroughHim` (`marine.zs` 1035) looks from above and ignores height: he holds fire when you fly over his line.
4. A kicked imp only just leaves a 64 platform from its middle: about 66 units of travel, 52 needed. It drops off the edge, it does not fly.
5. The other marines never hook (`marine.zs` 373). More men means more guns, not more fliers.
6. A baron is Mass 1000: a kick moves it a tenth as much. It stays where it stands.

## The research report of the same evening
Nothing in it was watched or measured; it says so itself. Its first idea hangs on Rip pulling a baron off a pillar. His hook pulls HIM, and a kick does not shift a baron. Its other two give him a junction to hold and a place to stand. Of it, keep: Doom monsters step greedily and 24 units is a wall to them; change the room by what you do, not by a clock.
