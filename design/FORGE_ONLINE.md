# The Forge, the online parts store and the rewards

Written 2026-12-30. **Nothing is built.** Beside it: `PARTS.md`, `arcade_systems/COLOR_TILE_GAME.md`.

## What the owner wants (2026-12-30)
- To use the Forge ourselves to make and store "shitloads" of parts online.
- That "always changing dumping ground" wired into our rewards.
- A more robust Forge app for OFFLINE use: a browser of its complete database of parts so far; ways to scan more WADs and pk3s (we support Quake now); more file
  types; making parts; uploading them to our server, wherever that is.

## What there is (read in RS_Forge2 `origin/main` 9defffdc and RS_Engine main, 2026-12-30)
| Piece | There | Missing |
|---|---|---|
| Parts | 117 kits; by its readme more than 1,700 parts, 1,600 carvings, nearly 800 charms; a book of 2,779 materials | One list of all of them that a program can search. They live in each kit's Python |
| The app | Works offline: gun bench, materials, Make it. A shelf of sets, by hand (`gui/shelf.py`) | A browser of everything; making one part by itself; upload |
| Scanning | `docs/LIBRARY_SCAN.md`: 465 files of his library, none left unopened. The app takes wad, pk3, zip, 7z | Scanning from the app in bulk. Quake's own files (pak, bsp, mdl; md2 was used by hand). Scans are looked at by a lane, not turned into parts by themselves |
| Engine | Small web fetch (one at a time, 256 KB list files, WinHTTP on Windows, the Android half untested) | For mods; big files; a part's model and picture loaded while playing |
| Game | Parts go on guns; bench and lockers (never seen in the game) | A part is a class of its own; two of a kind cannot differ |

## Proposals (NOT yet approved)
**The middle of it is one part file.** App, store and game must mean the same thing by "a part". One small file each: a number of its own, name, shape, material, where
it fits, what it changes, its color step, the kit and WAD it comes from, the date. The model and pictures lie beside it. Shapes and materials are stored apart, so a
thousand paints of one grip are one grip.

**The store** is files and a list, no program running: the app puts them there, the game reads the list. Only the owner's key can upload. It can start on GitHub
and move without the game noticing: its address is one line.

**Rewards.** The game fetches the list when it starts. A reward is rolled from it by color step and by what fits a gun you have; new parts of the week come up more often. A part
you own is copied to your PC: it stays yours when the store changes, and without internet you roll from what you have. In multiplayer the host's list counts.

**What goes up** is what the Forge made. Never the pictures, models or sounds out of somebody's WAD: the Forge's own rule already.

## Order
1. The part file, and a list of the 1,700 written out by a program. Everything else stands on it.
2. The app's browser: search, turn it in 3D, filter by kit, place and material; make one part; make a hundred in a row overnight.
3. The store and the Upload button.
4. Engine: fetch for mods, and a part loaded while playing. Then the rewards.
5. Readers for Quake and other games, and scanning a whole folder. Apart from 1 to 4, so it can be done at the same time.

Not measured: how big a baked part is, how many the PC makes in a night.

## The game talking to the Forge on the same PC
The owner asked 2026-12-30 whether his engine can reach the Forge, and whether the Forge knows. **No, and no: each has half of a link.** (He has not said to build it.)
- **Engine:** `src/common/engine/i_httpget.*` (one web fetch at a time, used only by the list of games to join), `i_wsclient.*` (a live line to a program on this PC,
  used only by `i_solarxr.cpp` for SlimeVR), and `net_getmods` (fetches pk3s from the host of a game). No mod can use the first two.
- **Forge:** `gui/window.py` already takes orders from its own window over 127.0.0.1, with a key. Its port and key stand in `window.json` in the app's folder, where the engine could
  read them. Nothing in it expects the game.
- **What it would give (proposal):** at the parts bench you pick a barrel, a grip and a finish and press PUSH; the Forge makes it while you play, and the bench tells you when it is ready.
- **Limits:** the Webley from nothing is about 7 minutes by the app's own estimates (`gui/jobs.py`), much less when its parts are baked already (not timed). A new pack is, as far as is
  known, loaded only when the game starts.
- **To build:** (1) engine: one general way for any mod to send a short message to a program on this PC and get the answer, off unless a mod asks; beside `i_httpget`, with one small script file.
  (2) Forge: one new order, "make this for the game". (3) Arcade: the order screen at the bench, in the owner's words.

## Where this stands
The owner, 2026-12-30: not to start yet, "but document all of this. these ideas are gold." Start only at his word. Step 1 belongs in RS_Forge2, on a branch of its own.
