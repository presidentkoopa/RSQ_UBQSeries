# RSQ Optimization: HANDOFF (2026-12-22, 13:00)

Read this page. It is enough to go on. Everything else is in `BUILD_AND_TOOLS.md`, last two sections.

## THE OWNER'S RULES FOR TESTING (his words, 12:46: "one check per game / mod batched at the end. godmode, spawn in whatever you need.")

1. Do the work first. **No checks while you work**, beyond that the pack starts.
2. **One run per game, all in one batch, once, at the very end:** `Gore/tools/restproof/one.sh <pack> all`. A few minutes. Every run: god mode, every
   item taken, every monster killed, save, load, every switch off and on, next map. It prints one line a game.
3. A line says FAIL: fix that game, run **that game only** (`one.sh <pack> <game>`). Do not run the batch again.
4. No tic-by-tic runs, no repeat timings, no picture series, unless he asks. `full.sh`, `hash.sh` and `ab2.sh` are old tools: leave them.
5. When he asks for his file, deliver it at once: `C:\Users\Command\Desktop\RSQTEST\RSQ_Optimization.pk3`, and attach it in the chat.
6. Never tell him to leave the pack out of a game. If it does little there, find out why with one sampled run (`prof.sh` + `prof2.py`).
7. Brutal Doom 21 is a waste of time (his words). Nothing more for it.

What he has answered already: small look changes are allowed, each with its own switch; blood and sparks "close match"; idle monsters may look less often
"far and unseen only"; commit and push everything without asking.

## WHERE IT STANDS

The pack of 12:55 is on **main**, and in RSQTEST. The one batch was run (30 set-ups): 26 passed at once. The other four:
- Unseen Evil: turning Light Fire Sky off in play broke the game's own fire script. Fixed, passes now.
- DOOM Infinite: one script error of the game's own (SwitchableLight.SpawnAmbientParticles after a load), there without the pack too.
- Blade of Agony crashed after the load, and Hocus Doom once out of two: the engine's own bug, `VRMode::SetUp` (hw_vrmodes.cpp:434, `r_viewpoint.camera` most likely still the old map's) from `RenderTextureView`, when a camera screen is
  drawn right after a load or map change. The same without the pack for Blade of Agony (earlier today). Only an engine change can mend it.

NOT tested: the headset, the Quest, netplay. The percentages are the bench's, of the game's logic, not of the whole frame.

| Game | logic saved: at rest / after a fight |
|---|---|
| Unseen Evil | 90 / 91 (and its sky burns in VR) |
| DN3DooM | 55 / 43 |
| Final Doomer | 47 / 52 |
| Paranoid | 45 / 71 |
| TTech | 37 / 40 |
| Combined Arms Gaiden | 34 / 45 |
| Combined Arms | 23 / 35 |
| DoomRL Arsenal | 22 / 3 |
| GMOTA | 20 / 21 |
| Shadow Warrior | 18 / 56 |
| Doom 64 Retribution | 17 / 9 |
| MeatGrinder | 16 / 36 |
| Duke Nukem 3D v6 | 16 / 34 |
| Doomablo | 9 / 0 |
| MetaDoom | 8 / 63 |
| ProDoomer | 7 / 51 |
| Hocus Doom | 7 / 11 |
| DOOM Infinite | 5 / 0 |
| Blade of Agony | 4 / 20 (load his BoA-EnginePatch_Quest.pk3) |
| Brutal Doom 64 | 2 / 30 |
| Pirate Doom 2 | 0 / 29 |

Since before: Brutal Doom 22, Brutal Wolfenstein, ZBloody Hell, Bloom, Castlevania, Venturous, Wardusted, Golden Souls 1 and 2, Aliens Eradication, the three
Ashes, LegenDoom. Brutal Doom 21 and Lite start and keep their own look.

## LEFT TO DO, in this order

1. What he reports from the headset. New and unseen there: Unseen Evil's sky (MAP21 and later), DN3DooM's heads and acid pools, dropping and using items.
2. Blade of Agony: 16% of its fight is its own ParticleManager.ConsolidateArray at every spawn; nothing built for it.
3. MetaDoom's first seconds of a fight cost up to 1 ms more (sleeping blood stains run a script every 35 tics, prests.zs).
4. Venturous and LegenDoom lack the carried-things list: their packs are not in his folders. One generator run when they are.
5. Never looked at, in `__Games`, he has not asked: HacX, Heretic, Hexen, LegendOfDoom, PT GZ, Punch_Out, QuakeStuff, Skulldash, Splatterhouse, SRB2,
   Wolf3D WolfenDOOM, Alien Ultimate Doom, ACM 2121.

## HOW

- **A new game:** one line in GAMES of `Gore/tools/gen_parent_rests.py` (key, title, packs, a class only it has); run it with the folder of packs, the engine's
  qzdoom.pk3 and lights.pk3 (games whose packs are absent keep their lists). Then sample it once: what costs most may not be lying around at all.
- **Pack:** `python3 -c "import sys; sys.path.insert(0,'tools'); import build_all; build_all.build('Gore')"` from the repo's root. It needs the full copy.
- **Bench:** `tools/rig/setup.sh` makes the engine; copy it to `rigbase`, put `Gore/tools/restproof/*.sh, *.py, games.txt` beside it. The probe:
  `Gore/tools/bloodproof/zscript.txt` + `MAPINFO.txt` zipped as `gp/out/gpprobe.pk3`. Which of his files is which name in `games/`: `games_files.txt`.
- **Three games need a bench-only file** (never shipped): `rigshaders.py` for Blade of Agony and Unseen Evil (stricter driver), `rigfix.py` for DOOM Infinite
  (zHUD.zsc: two `Push((int)(_tempTex))` become `Push(_tempTex)`).
- His folders are read only (`__Games`, `AHHHHHHHHHHHH`). Only `Desktop\RSQTEST` is written; keep the other chats' text in its README.
