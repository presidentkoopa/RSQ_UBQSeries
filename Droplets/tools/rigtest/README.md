# The rig runs behind the README's numbers (TEST ONLY, never ships)

The engine is the series' Linux rig (`tools/rig/bin`, QuestZDoom 17.3) copied to a scratch folder; the paths in the
two scripts are that session's (`/home/claude/rigdata`) and want changing.

- `run1.sh <name> <secs> "<console script>" <pk3...>`: one headless run; FAIL on any script error or VM abort.
  `IWAD=`, `WARP=`, `QZ_RES=`, `QZ_DUMP_EVERY=`, `QZ_DUMP_DIR=` as the rig's own.
- `fight/` (zip it to fight.pk3): eight monsters that stand still on `TestRig/maps/rig01.wad`, shot `rsxf_shots` times
  a tic for `rsxf_len` tics, three killed half way, the actor count printed every second.
- `fight.sh <name> <blood pk3 or ->`: the fight, with `profilethinkers` at tics 120, 220, 360, 600 and 1000, summed.
  Run it with `-`, with Droplets 1.3.1 and with RSQ_Droplets.pk3 (`rsdr_debug 1` adds the script timers).
- `marks/` (load after RSQ_Droplets): thirteen straight shots at walls, floor and ceiling; prints where each landed.
