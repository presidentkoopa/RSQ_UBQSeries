# How Selaco's squads work, and what ours takes from it (read 2026-12-24)

READ: `BattleOverseer.zsc` and `BattleSquad.zsc` whole; the parts of the soldier, the friendly soldier, the route finder and the speech handler that decide where to go and what to do.
NOT READ: the rest of those files, the special enemies (sniper, engineer, juggernaut). Studied, not copied: no line of Selaco's is here, and its files stay in the private repo.
"Ours" was the plan; it is written now (`squad.zs`, branch `companion-squad`), not run.

## What it does
| | Selaco | Ours |
|---|---|---|
| Who is a squad | Soldiers woken within about 3.4 s of the squad forming. Later ones make a new squad | Fixed: Rip and up to two |
| What they share | One sees you, all know. A marker stays where you were last seen; you leave it by 300 units and you are lost. One soldier checks it, 15 s later they search, a minute later they walk home | The same for a monster that went out of sight: one marker, one man goes to look, the others hold |
| Not all by one way | A route somebody has already chosen costs the next man more, up to 5 times; twice that for a flanker. NOBODY ORDERS THEM APART: the cost does it | TAKE THIS FIRST. Cheap, and it does most of the work |
| Flanking | A die when he is spawned (35 in 100 for most; some kinds 0, 25, 75 or always). He goes to the farthest point within 800 units that can see you and is more than 45 degrees off where you look. As written the angle keeps its sign, so it is one side of you only | Chosen by the squad, not by a die: one flanks while another keeps the monsters' faces. Both sides |
| Pushing | You reload: now and then (about 1 in 5) the nearest one comes at you, at half his usual distance. The last man alive always does | On a monster that is hurt or busy with you |
| Buddying up | Rarely, out of sight of you: one waits, at most two come to him from within 700 units, and they go on together | At a door: gather, then in |
| A man down | A shout; 1 in 10 that those beside him dive | One covers, one goes to him |
| Bullets close by | They stumble or dive | No: he has his dodges |
| Voice | Every one of these is shouted, and some are answered. The shout is half of why they look clever | He has no voice: a hand sign, the head, the laser |
| Its friendly soldiers | NOT in the squad system at all. Each keeps his distance from you (close or scattered), takes the nearest target, and stops aiming when he stands beside another who is aiming | Ours are past this already |

## What was not found in it
Taking turns to shoot and move, falling back by halves, reloads one after another, one target for all by choice, use of cover (a comment says some day), a limit on how many attack at once.
Searched by word over its AI folder and the two squad files. So those stay from Days Gone and F.E.A.R. (`PARTNER_REPORT_2.md` A2).

## What cannot come over
Its routes run on points and lines placed by hand in every map, and each point knows whether it sees you. Doom's maps have none. Ours is `RSQCO_Floor` (`lounge.zs`): squares of 24 units he has felt out himself,
1920 units each way. It has never been run in a fight, and what it costs there is not measured.
