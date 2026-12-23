# Research brief: how he moves, from open source (2026-12-23 08:40)

The owner, 08:37: "WHY IS THIS GUESS WORK WHEN SO MUCH OPEN SOURCE IS AVAILABLE? ... WHY DID YOU TURN DOWN MY OFFER FOR A
RESEARCH PASS". This lane had told him at 08:02 not to send the animation research; that was the wrong call. This brief
replaces `ANIMATION_BRIEF.md` for a research lane. State when written: NOT SENT. The answer goes in
`Companion/notes/MOVEMENT_REPORT.md`, never the engine survey.

---

Research pass for the RSQ Companion (RSQ_UBQSeries Companion/). Read Companion/HANDOFF.md first.
Do not write code. Read SOURCE CODE, not blog posts, and give for every finding: the repo, its
licence, the file and function, the actual numbers in it, and whether it is fact from the code,
a secondary source, or your inference. Say what you could not find.

WHAT HE IS: a second marine who follows the player in stock QuestZDoom 17.3 (ZScript only, no
engine changes, 35 tics a second). His body is fifteen rigid pieces; each arm and leg is a
two-bone solver; a move is a table of where the hips, chest, ankles and wrists are each tic,
taken from Carnegie Mellon motion capture. He is seen in VR from 1 to 10 metres. He is about
56 map units tall and moves at 8 to 30 units a tic: five to ten times a real man's speed.

A. FEET. His feet slide because he covers ground far faster than the filmed man. How does open
   code tie leg motion to real ground speed, and what does it do when the speed is beyond the
   clip? Read at least: Half-Life SDK (StudioEstimateGait), Source SDK 2013 (ground speed and
   playback rate, pose parameters), Quake 3 (cg_players.c legs), orangeduck/Motion-Matching
   (foot locking, its half-lives), Advanced Locomotion System v4 and ALS-Refactored (stride
   blending, foot IK), O3DE's motion matching gem, ozz-animation's foot IK sample.
B. WEIGHT. The numbers real projects use for: lean from acceleration, landing compression,
   turn-in-place thresholds, start and stop. Read ALS (lean amount, landing, turn in place),
   Overgrowth (Wolfire, Apache 2.0: its character script), Holden's repo. Give the numbers.
C. A COMPANION WHO FOLLOWS AND FIGHTS. Read Source SDK 2013's npc_playercompanion.cpp,
   npc_citizen17.cpp, ai_behavior_follow.cpp (how Alyx and the citizens follow, keep out of
   the player's fire, pick a spot to stand, catch up), Half-Life SDK's talkmonster follow code,
   Quake 3's bot code for accompanying a team mate, MBF's helper dogs and ZDoom's own bots.
   For each: follow distances, when it runs, when it teleports, how it avoids blocking the
   player, what it does when stuck. Say what each licence allows a free mod to take.
D. VR. What shipped VR games and their talks say about a character standing near the player:
   personal space in metres, eye contact, what breaks presence. Name the talk or the source.

Hand back ONE file for RSQ_UBQSeries Companion/notes/MOVEMENT_REPORT.md (NOT the engine survey):
a table for each of A to D with repo, licence, file, function, numbers; then, for each, the one
change you would make to him first and why.
