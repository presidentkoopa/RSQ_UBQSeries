# RSQ Optimization: the games list (hand-off, 2026-12-22, all done)

The eight games of this list and the eleven in `C:\Users\Command\Desktop\AHHHHHHHHHHHH` are done: see BUILD_AND_TOOLS.md, "The second batch".
The pack is in `C:\Users\Command\Desktop\RSQTEST` and on main.

## Known now

Aliens Eradication, the three Ashes, Bloom, Brutal Doom 22, Brutal Doom 64, Brutal Wolfenstein, Blade of Agony, Castlevania, Combined Arms and Gaiden,
DN3DooM, Doom 64 Retribution, Doomablo, DOOM Infinite, DoomRL Arsenal, Duke Nukem 3D v6, Final Doomer, GMOTA, Golden Souls 1 and 2, Hocus Doom, LegenDoom
3.0, MeatGrinder, MetaDoom, Paranoid, Pirate Doom 2, ProDoomer, Shadow Warrior, TTech, Unseen Evil, Venturous, Wardusted, ZBloody Hell.

## What he said (do not ask again)

- Small changes to the look are allowed, each with its own switch. Visible blood and sparks: "close match".
- Idle monsters may look less often: "yes, far and unseen only".
- Brutal Doom 21 is a waste of time (2026-12-22 10:21): nothing more for it. It is only kept from getting Brutal Doom 22's gore.
- Batched checks. Commit and push everything without asking. Deliver to RSQTEST. If something is needed from him, say so at once, first.

## Open

- The headset, Quest and netplay: untested, for every game.
- MetaDoom's first seconds of a fight cost up to 1 ms more with the pack (its sleeping blood stains run a script every 35 tics, prests.zs).
- ProDoomer's MAP15: 13,060 idle monsters, 5 ms a tic at rest. Resting them whole, not only their looks, is not built.
- The first Pirate Doom was never seen, only the second.
- In `__Games` and not looked at: HacX, Heretic, Hexen, LegendOfDoom, PT GZ, Punch_Out, QuakeStuff, SkulldashExpandedEdition, Splatterhouse, SRB2,
  Wolf3D WolfenDOOM. He has not asked for them.

## How a game is added

- `Gore/tools/gen_parent_rests.py`: one line in GAMES (key, title, packs, a class only it has). Run it with the game folder, the engine's qzdoom.pk3 and
  lights.pk3; games whose packs are not in the folder keep their lists. It writes `zscript/rsqgo/parents_rests.zs` and
  `generated/parent_rests_<key>.txt` (why each class sleeps or not). Read what it prints under "walks", "makers", "riders" and "drawn light".
- One line in `Gore/tools/restproof/games.txt`, then its scripts (README there): `hash.sh` + `hcmp.py`, `tch.sh`, `sf.sh`, `ab2.sh` + `absum.py`, `shot3.sh`.
- Pack: `python3 -c "import sys; sys.path.insert(0,'tools'); import build_all; build_all.build('Gore')"`, then check the tested pack is the shipped one.
