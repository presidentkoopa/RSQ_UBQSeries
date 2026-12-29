# TacMap: the engine works out any Doom map for whoever has to fight in it

A copy, to read, of this lane's engine code. The living one is on RS_Engine, branch `feature/tacmap` (3983abb8), which is not on GitHub yet. RS Engine is a GZDoom fork: GPL-3.0-or-later.

- `p_tacmap.h` first: its head explains all of it. `p_tacmap.cpp`, `p_tacpath.cpp` and `p_tacspots.cpp` use that header and the C++ library only, no engine.
- `p_tacbridge.cpp` is the engine's side. `hooks.patch` is every line changed in files that were there before (monsters and bots may use it too: `sv_tacfoes`, `sv_tacbots`, both off).
- `tacmap.zs`: what a script may ask, directly or by name through `TacMapService`. `tacfoe.zs`: legs for a monster moved by its own script.
- `test/`: runs the three core files on real WADs without a game. Not built since the changes of 12-29.
