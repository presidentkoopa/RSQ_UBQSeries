You are taking over the rewrite of my RSQ mod series: repo presidentkoopa/RSQ_UBQSeries, for QuestZDoom 17.3, PC VR. The goal is Maps of Chaos in the headset at a steady 72 frames a second, 60 at the very least, with every feature, every setting's name and the look unchanged.

THE JOB
Rewrite the mods, one WHOLE mod after another, from the reports in design/codereads/. A few lines trimmed is not a rewrite. The last session spent days, finished one, and tested instead of writing. Do not do that.

READ FIRST, THEN START WRITING IN THE SAME TURN
1. design/HANDOFF_2026-12-22_1230.md
2. design/codereads/Miniboss.md, and design/ECONOMY.md
3. WHO_OWNS_WHAT.md
4. design/ENGINE_COST_RULEBOOK.md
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

THE ORDER, WITH THE STEPS EACH REPORT GIVES (its section 8)
1. MINIBOSS. Start from branch miniboss-bossbar-wip: it holds the new Boss bar. Left to write:
   - one kept list of the map's monsters for DirTick, Guard and RelaxTick (rank.zs, bossfight.zs)
   - Champions' settings looked at a couple a tic and read again only when one changed
   - quiet means quiet: no fight on, no fight work
   - legendaries given in one pass
   - powers as bits, the tokens still given
   - one spawn, one damage and one death hook; write down who hears a kill and in what order first
   - the kiosk asleep while shut and nobody is near
   - the rest of the kept pictures
   Change no economy number. A Boss fight never takes light from the player. Step 6 (effect colors) waits for me.
2. MELEE AND DISTANCE GRAB, together. One hands record, worked out once a tic and stamped into BOTH; neither needs the other. Melee: hand state told by its owners, door search only on intent, tokens kept, one hook each. Distance Grab: asleep unless a palm is out, a grip is down or something is held (the wrist history is still kept), one search, one handler instead of twelve. Feel is the risk: change no number.
3. SCORE. One blow record and one kill record for all five listeners, tools and tags as numbers, bonuses sorted by kind of kill, row text once a tic, one spawn listener. Miniboss asks it three things for where its bar goes: keep those answers too.
4. MONSTERS AND VISUAL REWARDS. Monsters: a record a monster, work only for colored ones, one birth listener. The monster roster itself stays as it is. Visual Rewards: resting bits off the engine's list, bar parts from a pool, marks told and not asked.
5. SLOWMO. One clock, search round me and not the whole map, sound pitch on change, wakes only in sight, eight handlers into three.
6. GUN CARDS. Facts and settings on change, fixed words as one piece, only touch what changed.
7. LASER SIGHT. One line a hand a tic, rows found once a gun, learning asleep while arc and ring are off.
8. GUN BONSAI VR. One credit answer a shot, the last parent kept, letter widths kept, names kept by class.
9. OPTIMIZATION. Its report says keep it, do not rebuild: one answer per class name at spawn, trigger lines near the bullet.
10. WHEEL. Split the 11,534-line file by job, settings on change, shots by pointer.
11. SHIELDSAW. One missile list; asleep while the shield is away and no disc flies.
12. GRENADE. One owner for the blast's layers, one ceiling measure a blast, one spawn hook.
13. WHIP. Walls searched once a tic, local copies in the simulation, one event a tic for both hands.
14. FLASH AND FLARE. Beam and flares told by object and not as text, hands read on a press, one handler.
15. SABER. Split into its five parts; sets S, L, M, N out (I said yes to clearing the last leftovers). Files, model blocks and names go in ONE step or the game will not start.
16. DROPLETS, GRAVEYARD, PLAYLOG, GRAPPLE. Their reports ask only for small steps. Do those, and say so.
17. TACTICAL RIG last, and ask me first: I don't load it any more, RSQ Avatar took over.
Leave alone: Ballistics' newer work, QuestZDoom itself, the weapon sets, and the lighting, which is done.

THE REPORTS' "YOUR CALL" STEPS
These change something I would see. Do not build them on your own and do not let them hold you up. Write the rest of the mod, and give me that mod's calls with your advice, one question at a time, at the end of a message. Until I answer, today's look stays.

RULES
- Never write anything into __CurrentRotationDONOTDELETE. Delete nothing on my PC without a clear yes.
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
- If my PC is connected, put the packs in Desktop\RSQTEST, moving the old ones aside.

TALKING TO ME
I'm not a programmer. Plain words, short, what it means for my game first. American spelling. After each mod, tell me only: which mod is done, what I might notice, what was not tested, what was pushed. "Done" means every step of its report that needs no answer from me is written and the batch passed. If it is not that, do not say done. Never say it is faster on my PC or good in the headset unless it was tried there.

Start now with Miniboss.
