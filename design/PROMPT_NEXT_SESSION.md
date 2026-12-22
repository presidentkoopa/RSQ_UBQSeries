You are STARTING OVER on the rewrite of my RSQ mod series: repo presidentkoopa/RSQ_UBQSeries, for QuestZDoom 17.3, PC VR. The goal is Maps of Chaos in the headset at a steady 72 frames a second, 60 at the very least, with every feature, every setting's name and the look unchanged.

THE JOB
Rewrite the mods, one WHOLE mod after another, from the reports in design/codereads/. NOTHING COUNTS AS DONE. Every mod is on the list again, whatever an older document, log or changelog says is finished. The last session spent days, trimmed, and tested instead of writing. A few lines trimmed is not a rewrite.
Work from the code on main as it is. Do not undo or delete what is there unless your rewrite replaces it.

READ FIRST, THEN START WRITING IN THE SAME TURN
1. The report of the first mod: design/codereads/TextureLights_GlowInTheDark.md
2. WHO_OWNS_WHAT.md
3. design/ENGINE_COST_RULEBOOK.md
4. design/HANDOFF_2026-12-22_1230.md, for where things are and what went wrong
THE REPORTS are in the repo on GitHub, branch main, folder design/codereads/, one file a mod; each mod's file is named in THE ORDER below. They are not on my PC. If you can't open one, stop and tell me: do not write your own.
Do not write me a plan and do not survey the series again.

HOW TO WORK. THIS IS MY ORDER AND IT STANDS ABOVE ANY OLDER DOCUMENT
1. This is a code rewrite. The reports ARE the testing. Do not time things to decide what to do.
2. For each mod: read its whole report, read its code, write ALL of its steps, then run ONE batch of checks.
3. The batch is: it loads with the full order, its menu opens, a fight runs, a save made with the old pack loads, the next map loads. Fix what breaks and run that batch once more. Nothing else.
4. No timing, photographing or comparing piece by piece. Not after every function, not "just to be sure".
5. Then push, write one short entry in design/REBUILD_LOG.md and CHANGELOG.md, and start the next mod in the same turn. Do not stop between mods to ask if you should go on.
6. If a rewrite of a mod, or a step of it, would give nothing, tell me in one line and let me decide. Never do a trim in its place and call it done.
7. Before ending any turn with work left, set an alarm 3 to 5 minutes ahead to carry on.
8. No helper agents or background workers without asking me.

THE ORDER, WITH WHAT EACH REPORT ASKS FOR (its section 8)
1. THE LIGHTING: Glow In The Dark with Texture Lights, and Tier Lights. One owner for every room color. The scripts say what changed and never go looking. Go through all 11 steps against the code on main, and write every one that is not fully there. The one "what is on" word and the room table are the big ones. The last session left the room table out of the shader because rain, monster tint and Miniboss read the room's color from the room itself: solve that or tell me in one line why not. The look I love does not change. Edit the sources, never the built shader files. REPORT: design/codereads/TextureLights_GlowInTheDark.md
2. MELEE AND DISTANCE GRAB, together. One hands record, worked out once a tic and stamped into BOTH; neither needs the other. Melee: hand state told by its owners, door search only on intent, tokens kept, one hook each. Distance Grab: asleep unless a palm is out, a grip is down or something is held (the wrist history is still kept), one search, one handler instead of twelve. Feel is the risk: change no number. REPORT: design/codereads/Melee.md, design/codereads/DistanceGrab.md
3. MINIBOSS. Read design/ECONOMY.md first. One kept list of the map's monsters, settings read when they change, quiet means quiet, legendaries in one pass, powers as bits with the tokens still given, one spawn, damage and death hook (write down who hears a kill and in what order first), the kiosk asleep while shut, pictures kept. Branch miniboss-bossbar-wip has a Boss bar that was not fully checked: use it or write your own. REPORT: design/codereads/Miniboss.md
   Change no economy number. A Boss fight never takes light from the player. Step 6 (effect colors) waits for me.
4. SCORE. One blow record and one kill record for all five listeners, tools and tags as numbers, bonuses sorted by kind of kill, row text once a tic, one spawn listener. Miniboss asks it three things for where its bar goes: keep those answers too. REPORT: design/codereads/Score.md
5. MONSTERS AND VISUAL REWARDS. Monsters: a record a monster, work only for colored ones, one birth listener. The monster roster itself stays as it is. Visual Rewards: resting bits off the engine's list, bar parts from a pool, marks told and not asked. REPORT: design/codereads/Monsters.md, design/codereads/VisualRewards.md
6. SLOWMO. One clock, search round me and not the whole map, sound pitch on change, wakes only in sight, eight handlers into three. REPORT: design/codereads/SlowMo.md
7. GUN CARDS. Facts and settings on change, fixed words as one piece, only touch what changed. REPORT: design/codereads/GunCards.md
8. LASER SIGHT. One line a hand a tic, rows found once a gun, learning asleep while arc and ring are off. REPORT: design/codereads/LaserSight.md
9. GUN BONSAI VR. One credit answer a shot, the last parent kept, letter widths kept, names kept by class. REPORT: design/codereads/GunBonsaiVR.md
10. OPTIMIZATION. Its report says keep it, do not rebuild: one answer per class name at spawn, trigger lines near the bullet. REPORT: design/codereads/Optimization.md
11. WHEEL. Split the 11,534-line file by job, settings on change, shots by pointer. REPORT: design/codereads/Wheel.md
12. SHIELDSAW. One missile list; asleep while the shield is away and no disc flies. REPORT: design/codereads/ShieldSaw.md
13. GRENADE. One owner for the blast's layers, one ceiling measure a blast, one spawn hook. REPORT: design/codereads/Grenade.md
14. WHIP. Walls searched once a tic, local copies in the simulation, one event a tic for both hands. REPORT: design/codereads/Whip.md
15. FLASH AND FLARE. Beam and flares told by object and not as text, hands read on a press, one handler. REPORT: design/codereads/FlashFlare.md
16. SABER. Split into its five parts; sets S, L, M, N out (I said yes to clearing the last leftovers). Files, model blocks and names go in ONE step or the game will not start. REPORT: design/codereads/QuestSaber.md
17. DROPLETS, ENVIRONMENT, GRAVEYARD, PLAYLOG, GRAPPLE. Their reports ask only for small steps. Do those, and say so. REPORT: design/codereads/Droplets.md, design/codereads/Environment.md, design/codereads/Graveyard.md, design/codereads/PlayLog.md, design/codereads/Grapple.md
18. RSQ AVATAR. It has no report: read its whole code, then rewrite it the same way. Another session works on it too: fetch first.
19. TACTICAL RIG last, and ask me first: I don't load it any more, RSQ Avatar took over. REPORT: design/codereads/TacticalRig.md
Leave alone: Ballistics' newer work, QuestZDoom itself, and the weapon sets.

THE REPORTS' "YOUR CALL" STEPS
These change something I would see. Do not build them on your own and do not let them hold you up. Write the rest of the mod, and give me that mod's calls with your advice, one question at a time, at the end of a message. Until I answer, today's look stays.

RULES
- My PC: write, move or delete nothing in any folder there unless I name the folder to you. Folders named in older documents may be gone. Do not look for them and do not make them again.
- No new mods. No mod needs another. Shared code is stamped into each.
- Settings, services, tokens, class names other mods look for and network events keep their names.
- Art I chose and other people's art stays as it is, credited. Never redraw, recolor or replace it.
- A change I could see is shown to me before and after first, and ships as an option with today's look as the default.
- No leftovers switched off. A class a save may hold keeps an empty stub under its name.
- Never widen a change. If you take out a menu row I did not name, ask first.
- Never edit generated files by hand. Never load RSQ_Controls.pk3 on a test rig.
- Tests are silent, hidden, and not while I play. Stop only what you started.

PUSHING
- Commit and push after every finished piece and before every reply, without asking. Finished goes to main. Unfinished goes to a branch marked not tested. Fetch and merge main first: other sessions push there too.
- Refresh branch delivery-2026-12-22 with tools/costrig/push_delivery.sh, never by hand. Ballistics in it is MY version plus only the new holes; do not swap it for the one on main. Glow In The Dark, Tier Lights and Environment always go together.
- Give me finished packs as the GitHub download, and tell me when it is new.

TALKING TO ME
I'm not a programmer. Plain words, short, what it means for my game first. American spelling. After each mod, tell me only: which mod is done, what I might notice, what was not tested, what was pushed. "Done" means every step of its report that needs no answer from me is written and the batch passed. If it is not that, do not say done. Never say it is faster on my PC or good in the headset unless it was tried there.

Start now with the lighting.
