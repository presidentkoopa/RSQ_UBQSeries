# HANDOFF: RSQ Companion, 2026-12-23 11:08. ONE PAGE. The research batch is done; stopped; the next move is his

## What this is. His words: "Indidpently operating VR co op Doom companion". "no one has ever done this befor.e"
A second marine who goes through Doom with him in VR, in RSQ Avatar's body, on stock QuestZDoom 17.3 (script only).

## Where he is
- One pack: `pk3/RSQ_Companion.pk3`. Folder `Companion/`, prefix `RSQCO_` / `rsqco_`, on `main`, in the series' build and menu.
- **NOT WORN.** Everything below was seen on the rig in pictures or logs only. The rig has no sound: nothing was heard.

## What he does today
- Follows the player's own trail on any map; opens doors, rides lifts, takes teleporters; appears beside him only out of sight.
- Takes orders: Use on him, three hand signs, four items on RSQ Wheel's ring (stay, come, go there, hold fire).
- Fights with Doom II's shotgun: his target first, never through him, leaves him his kills. Goes DOWN instead of dying; up when
  what downed him dies or on Use. Grabs ledges, jumps where the trail jumped, dive-rolls from a monster's missile.
- Moves on motion capture (Carnegie Mellon): ready stance, walk, run, sideways, backing off, roll, rising. His legs go the way
  he travels, his chest faces what he faces. His feet hold where they are put when he stands and turns.
- Has weight: a run-up and braking, lean, a knee bend before a jump and on landing, a flinch when hit, footsteps.
- Looks about in glances, at the player one time in three; keeps facing where a monster went for five seconds.

## What is unproven or known bad
- **His feet at a run.** At a Doom marine's walk (8 units a tic) his feet now keep up with the ground. At a run of 16 they
  cover about half of it, and nothing in any engine read does better. His legs go up to 3 times their filmed pace: that may
  read as a scurry. JUDGE IT IN THE VIDEO (`renders/companion_reel.mp4`, 25 s, from the rig).
- **Sideways and backward** are walking-pace clips: at speed they slide the most. A filmed sideways RUN is not in yet.
- The three sounds are unheard (the rig has none). His glances cannot be seen in stills. The dive roll may read as a tangle.

## The research batch (his "go", 10:49). What was done with `notes/MOVEMENT_REPORT.md`; sources with file and line: `notes/MOVEMENT_SOURCES.md`
1. **Feet: DONE in part.** His legs may go to 3 times their filmed pace (ALS's cap; it was 1.3). NOT done: a longer stride.
   Measured: in every filmed stride his leg is already at full reach, so there is nothing to lengthen.
2. **Weight: DONE.** A landing presses him down only above a set fall speed (ALS). His lean was already the right shape;
   Overgrowth's own code, which the report could not open, was read and does the same four things he does.
3. **Following: DONE in part.** He keeps a monster he lost sight of for 5 seconds, facing where it went, then lets it go
   (Valve). Already there: he steps back when the player is in his face; his stuck ladder waits 1 s a rung (Valve: 1 to 3).
4. **VR: DONE.** He glances instead of staring: a look lasts 1 to 3 s, 3 to 5 once relaxed, 1 in 3 at the player (Valve's
   companion code, read for its numbers). Inside 3 metres of the player he moves no faster than a walk. His stand-off was
   not changed: 80 to 128 map units, which is what Doom's own helper code uses (128); the report's 1.5 to 2 m is nearer.
5. **Checked first: DONE.** Every number the report had only recalled was read in the real header and is right.
- **Checks:** a save and load with him in the game: fine, he walked on after it. The first marine's body: seen running.
  All 24 maps, a minute each, monsters alive: no script error; he took the catch-up on 4 of them, once each; on the whole he
  was 85 to 120 units from the player (MAP07 277: he was DOWN twice there).

## What is next
1. **He looks at the video**, or wears him. What to judge: his legs at a run, the sideways step, the glances, the footsteps.
2. On his word: a filmed sideways run and backward run; turning on the spot with a real step; his guns.
3. His guns are PARKED. `notes/FORGE2_BRIEF.md` is a question for his Forge2 lane that has NOT been sent. Nothing is waiting on it.

## Rules. His words; they bind
- **STOPPED AGAIN** after the batch he allowed at 10:49 ("go"). No reminder is scheduled. Do nothing until he says.
- **He does not do small steps** (10:48: "i have too many [propects to do incremental shit wiht you"): one batch, checked on the rig, one report.
- **A message for another lane means you wait.** Stop the work that depends on its answer, ask him whether it was sent, and do
  not build on that ground until the reply is in front of you. (Broken twice on 12-23: 09:09 "why the fcuk did you give me a
  research handoff and do a shitload of work withgout the results".) Never tell a lane to wait on an answer nobody is making.
- **Look it up or measure it before building it** (08:37: "WHY ARE YOU FUCKING GUESSING"). Say where each number came from.
  Measure with several runs. Never start anything that cannot open what it needs (09:56).
- **Nothing of this project goes in RSQ_EngineSurvey** (07:38). Its notes 11 to 14 there are this lane's, from before: do not touch.
- Commit and push before a reply ends; say what was pushed and where. No subagents or big jobs without asking, with a count and a cost.
- A missing file: stop and tell him. Testing on the rig is open (06:42); a run over a minute goes in the background.
- Do not edit `Avatar/`, `TacticalRig/`, `SlowMo/`, `Gadgets/`, any weapon set, VUOS, the pathfinding library, or Forge2.
- **This file stays one page** (10:02: "I AM OVERWHELMED AT THE AMOUT OF AND SIMOTANELOUS LACK OF DOCUMENTATION"). Short plain answers.

## `notes/`: he never has to open it, and nothing in it is an instruction
`BUILD_LOG.md` (everything built and checked, in detail, with the rig), `MOVEMENT_REPORT.md`, `MOVEMENT_SOURCES.md`, `WEAPONS_PLAN.md`,
the briefs (`MOVEMENT_`, `FORGE2_`, `ANIMATION_`, `RESEARCH_`, `BUILD_`), the rig skill's text.
