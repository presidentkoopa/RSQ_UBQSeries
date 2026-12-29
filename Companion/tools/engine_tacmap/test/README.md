# tacmap_test

Runs the three files that know the level (`src/playsim/p_tacmap.cpp`, `p_tacpath.cpp`, `p_tacspots.cpp`) without the engine: on real WADs and on small levels drawn in code. What they say is held against a slow body that walks by the Doom rules one unit at a time and a slow ray that asks every line (`slowsim.cpp`), both written apart from the core.

## Building
`build.bat [folder]` makes `tacmap_test.exe` in the folder, or in `%TEMP%\tacmap_test`. It needs Visual Studio's `cl` and builds nothing of the engine.

## Running
| Command | What it does |
|---|---|
| `tacmap_test synth` | The drawn levels: two rooms, a door, a locked door, a lift, a ledge, a gap, a bridge, a pillar, a low wall, a ring for a flank, a teleporter with a floor that harms, and broken maps. Asks what is known by looking, then everything `check` does |
| `tacmap_test check <wad> <map or all>` | Everything that must hold, a PASS or FAIL line each |
| `tacmap_test all <wad>` | One line a map: what it costs |
| `tacmap_test picture <wad> <map> <out.ppm>` | A picture |
| `tacmap_test way <wad> <map> x y x y` | One way, step by step, once for a plain walker with all keys and once for one who also climbs and jumps |
| `tacmap_test big` | A field of a million cells |

`-threads n` before the command: how many threads for `all`, `big`, `picture` and `way`; 8 if not said. The exit code is 0 when nothing failed.

## The numbers of `all`
| Column | Meaning |
|---|---|
| tics | Tics until Ready, 35 to a second. The same on every machine |
| cells, areas, gates | Places to stand, rooms, ways between two rooms |
| worst ms | The longest single tic while building. A tic is 28.6 ms and the game needs most of it |
| whole ms | All of the building together |
| after ms | The longest of the 200 tics after Ready |
| hash | `Map::Hash` then. Two machines and two runs must show the same |
| exit | The way from the start to an exit line for somebody with all keys. `NOT REACHED`: none found, or only part of the way. `BAD WAY`: one was found and the slow body could not walk it |

The milliseconds are this machine's at that moment. When other work is running, take the best of a few runs.

## Reading `check`
- `FAIL ... n of m wrong`, with the first few. "Cut a corner by less than 4 units": a body 4 units narrower or wider would have made it. In the game one slides round such a corner, or slips off such a ledge.
- `NOT REACHED` is a note and no failure when a reason is known. The map is then read again with every far switch thrown; if that opens the way, the switch is why. Otherwise it says how many lines move floors for good, which is a guess and no proof.
- `nothing here to try it on`: the map has no such thing. It says nothing either way.
- Where the header leaves something open (slopes under a box, a lift at both heights) the point is left out and counted in a note.

## Colours of `picture`
Each area its own colour. Orange floor: a door. Blue: a lift. Green: harms. White bars: gates one walks through; orange bars: gates that are a door, a drop, a lift. Red: the way from the start to the exit; pink: a stretch of it that is not a walk. Magenta lines: teleporters. Dots at the edge of a cell, on the side it is covered from: black a wall, yellow a corner, cyan low cover.

## What the reader does not know
It stands in for the engine's bridge and is not it. Vanilla line numbers, Boom's generalised doors and lifts, and the common ZDoom ones. No scripts, no polyobjects, no Hexen things as props. A door or lift worked by a switch more than 256 units away is a wall to it. Locks are 1 red, 2 blue, 3 yellow, card or skull alike; the engine's own numbers for "either" are 129 to 131.
