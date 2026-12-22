# The rig as a PC headset sees it

The rig (tools/rig) is the Quest build: it asks the pawn for the hands the way OpenXR's code does. SteamVR's code (`gl_openvr.cpp`) does it another
way, and that is where the arms shook on his PC and nowhere on the rig. This makes the rig do both.

- `engine_pcvr.patch`: on QuestZDoom 17.3 (9afc750). With `QZ_PCVR=1` it is vr_mode 10 and fills AttackPos, OffhandPos and the angles in the PC's order
  and from the PC's sources (this frame's eye, last frame's controller, the controller's raw angles). `QZ_LOGM=<file>`: every drawn model's matrix, every frame.
- `rig_pcvr.patch`: on tools/rig/engine. `qz_motion` (1 hands, 2 head, 4 tracking noise): the head and hands move every frame, as a person's do.
- `vclock.c`: a clock that goes on by the same step each frame, so two runs are alike (`gcc -shared -fPIC -o vclock.so vclock.c -ldl`).
- `run.sh <name> <pc|quest> <motion> "<console>" <pk3...>`: one run. Then `cmpj.py <first tic> <names>` (the body's own arms), `cmph.py` (arms drawn with
  the gun, and the mirror), `body.py` (the hip from the eye), `trace.py <name> <first tic> <layers>` (frame by frame).

What to look at: a joint's gap in mm, how much it shakes (second difference from frame to frame), and that the hip is as far from the eye walking as
standing. Paths in the scripts are the session's: change `R=` and `/home/claude/pcrig`.
