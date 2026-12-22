# RSQ Optimization: the next eight games (hand-off, 2026-12-22)

Owner, 2026-12-22 08:01: "let's go big, we've come this far why not do these ones". The chat that did the first ten games lost its link to
his PC and could not read the files. Everything it made is on main; this is what the next one needs.

## To do

1. Put `pk3/RSQ_Optimization.pk3` (main) in `C:\Users\Command\Desktop\RSQTEST`. The one there is from about 03:20 on 2026-12-22 and is old. Look
   at that folder's README.txt first: other chats write in it too, so add to it and keep their text.
2. The games, in `D:\SteamLibrary\steamapps\Common\DooM VR\__Games` (he also named `C:\Users\Command\Desktop\AHHHHHHHHHHHH`, contents
   never seen): **BrutalDoom, DooM_64_Res_Brut_UnseenEvil, Duke, HocusDoom, MeatGrinder, Paranoid, Pirate Doom, ShadowWarrior**.
   doom2.wad is in `E:\doomwork`. The game folders are read only: never write there.
3. Any that is built on Brutal Doom is the Brutal Doom part's work (cards), not the generator below: check first.

Done already: Aliens Eradication, the three Ashes, Brutal Doom 22, Bloom, ZBloody Hell, Brutal Wolfenstein, Castlevania, Venturous, Golden
Souls 1 and 2, Wardusted, LegenDoom 3.0.

## What he answered (do not ask again)

- Small changes to the look are allowed, each with its own switch. Visible blood and sparks: "close match".
- Idle monsters may look less often: "yes, far and unseen only".
- Batched checks. Commit and push everything without asking. Deliver to RSQTEST. If something is needed from him, say so at once, first.

## How a game is added

- `Gore/tools/gen_parent_rests.py`: one line in GAMES (key, title, packs, a class only it has). `restproof/gen.sh` runs it; it
  writes `zscript/rsqgo/parents_rests.zs` and `generated/parent_rests_<key>.txt` (why each class sleeps or not).
- Measure: `restproof/` (README there): `cost.sh` what ticks, `ab.sh` + `absum.py` plain against with, `arena2.sh` a fight in view, `hash.sh` +
  `hcmp.py` tic by tic with the look switches off, `touch.sh` take every pickup, `last.sh` all of it. Paths inside are the old cloud machine's.
- Pack: `python3 -c "import sys; sys.path.insert(0,'tools'); import build_all; build_all.build('Gore')"`, then check the tested pack is the shipped one.
- What was measured and why each rule exists: `Gore/docs/BUILD_AND_TOOLS.md`, from "Games not built on Brutal Doom" on.
