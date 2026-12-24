# What the saber research found, checked against the code (2026-12-24 11:35)

The owner ran the research himself (his prompt: `SABER_BRIEF.md`); the whole report is in his chat with this lane. This page keeps what the build uses, where it
came from, and WHERE IT WAS WRONG FOR US. Second half: what this lane read itself in Jedi Academy's source. Nothing here is built yet.

## Kept from the report
| What | Number | From |
|---|---|---|
| A perfect defence lasts | 200 ms, 7 tics | Sekiro 12 frames (Fextralife wiki, second hand); For Honor 300 to 100 ms before the blow (forhonorinfohub, second hand) |
| Flailing shrinks it | 12 frames to 4 to 0; back after 30 frames | Sekiro, same page |
| Too fast to react to | 400 ms; 500 ms can be read | For Honor players (Steam forum, second hand) |
| A parried man is open for | 900 ms after a light blow, 31 tics | For Honor patch 1.19 (ubisoft.com) |
| A real swing counts | over a LOW speed for long enough, and far enough; steps of damage, not a slope | Until You Fall, GDC Summer 2020 slides, part 2 |
| Your swing can be read | in 8 directions, before half of it is done | Touche, CHI 2020 |
| His first rule of defence | his sword across the path of yours; answers along the line you struck; drops his attack when hit | Touche |
| Good manners | waits out of reach, steps in, strikes, steps out; never walks onto your blade; holds a guard long enough for a feint to work; learns a cut you repeat | DuelistAI for Blade and Sorcery (nexusmods 15033), its page |
| A clash | throws the two apart, not your arm stopped | Broken Edge (Meta blog) |
| Nobody has | a blade lock that works in VR; a published controller pulse | not found |

FILM. Touche's own data: a free mod may ship it changed (CC BY 4.0): two-handed, 30 frames a second, over 26,000 frames, 24 joints and both sword tips. The owner has to
fetch it (researchdata.bath.ac.uk/754, `animation_data.zip`, 77 MB); what moves are in it is NOT KNOWN until it is opened. ACCAD (Ohio State, CC BY 3.0; accad.osu.edu):
filmed martial arts: spinning back kick, push kick, ducks and side steps, blocks, taunts. Quaternius: hand-made, not filmed. NO: Mixamo, AMASS, ActorCore, LAFAN1.
Bandai Namco: non-commercial and its two copies disagree: left alone.

## Where the report was wrong for us (checked here)
- "His slash lands at 657 ms, already in range." NO: that is the film. In the game it plays 1.5 times as fast (`blade.zs` SB_RATE): tic 15, 0.44 s. In a duel it plays at
  the filmed pace or slower. (The prompt this lane wrote gave only the film's time: this lane's fault.)
- "Never nearer than 24 units." Cannot happen: your body and his are 16 each, so 32 is touching, and he steps back inside 40 already (SPACE).
- "600 ms open after an ordinary block, from For Honor." That number is for a PARRIED heavy blow. For a plain block there is no source.
- "The perfect window is your blade meeting his 7 tics before his blow lands." Two real blades meet when they meet. Ours has to be: your blade ARRIVED in the last 7 tics,
  moving. Held there since before: a plain block.
- NOT RESEARCHED, it says so: Blade Symphony, Open Jedi Project, partners up close (Part F2), footwork lengths.

## Read here in Jedi Academy (github JACoders/OpenJK, commit e0d2d8ed, `codemp/game`; GPL v2: numbers and ideas, no code)
| What | Where | Value |
|---|---|---|
| Cuts | `bg_saber.c` 158 to 171 | seven: every corner and side to its opposite, and straight down. None straight up |
| Parries | `bg_public.h` 1458 on | five: top, upper right, upper left, lower right, lower left |
| A cut stopped | `bg_saber.c` 293 on | bounces back from the corner it was stopped at, then goes on from there with another cut |
| He strikes when | `NPC_AI_Jedi.c` 4384 | the gap is under 64 units. Under -16 he backs off |
| HIS MOOD | 868 to 903, 4012 to 4222 | one number, 1 to 7 for a friend. UNDER 4 HE BACKS OFF, OVER 5 HE COMES IN, between he waits. Up 1 every 2 to 5 s while you have a saber out, up 2 if yours is off. Down 1 (one time in two) when he has hit you or parried you; down 1 (one in three) when blocked; down 2 when his blade is knocked away; up 1 when he knocks yours away. That is the ebb and flow of those fights |
| After a parry | 4349 on | only the good ones strike straight out of it, with their fastest cut |
| A blow coming | 3325 on | he tries to answer 90 times in 100; if you only walk at him, 30 |
| Is it coming at me? | 3155 on | your blade's own line and its last step, carried on, against a line up his middle: within five of his half widths |
| How long he thinks again | 2278 on | 200, 100 or 50 ms by difficulty, times 1 to 3 for the poor ones |
| Side steps | 4078 on, 4418 | one time in five he circles for 1 to 3 s, else not for 1 to 3 s; one attack in four has a side step in it |
| Blades locked | `w_saber.c` 1410 | 10 s at most |

## Read here in our own code
- YOUR SABER CANNOT TOUCH HIM, in a 1 v 1 either: RSQ Saber leaves friends alone (`ubqs_blade.zs` CutCandidate, bFriendly). He can stop being one for the length of a duel:
  his side only.
- YOUR SABER ALREADY STOPS A BLOW, by a line from his middle to yours (BladeInPath), not by where his blade is. For blade on blade he must be told where yours is:
  one question more in RSQ Saber's service. That changes RSQ Saber: THE OWNER'S YES IS NEEDED.
- What counts as a swing is RSQ Saber's own number: 8 units a tic to cut, 6 into the blow to parry.
- His arm is about 23 units and the blade 26, your body 16 across from its middle: his blow reaches from about 62 units between middles, at full stretch.
