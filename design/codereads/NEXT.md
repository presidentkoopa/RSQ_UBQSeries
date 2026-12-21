# Start here next time: the weapon sets

Written 2026-12-21, when the owner paused the code read. The 29 reports beside this file cover the whole RSQ series. **The weapon sets are next. None has a report yet.** They were being worked on when this was written, so read each repo's newest commit first.

## The six sets, in this order

| # | Set | Repo (presidentkoopa/...) | Notes |
|---|---|---|---|
| 1 | Brutal Wolfenstein | RSQ_BrutalWolfenstein_Reloaded | Main branch is `qzd-reload`. Half read, see below |
| 2 | Brutal Doom | RSQ_BrutalDoom_Reloaded | Has other branches: `bugfix/code-read`, `structure-lane`, `voxel-options-fix`. Check what is merged |
| 3 | Weapons of Saturn | RSQ_WeaponsOfSaturn_Reloaded | |
| 4 | GNRC | RSQ_GNRC_Reloaded | |
| 5 | Castlevania | RS_Castlevania | |
| 6 | Vanilla VR Plus | RSQ_VanillaVRPlus_Reloaded | |

Owner's words, 2026-12-21: "bwolf, brutal doom, wos, gnrc, castlevania, vanillavr plus. just those for now". Bloom, Blood, Golden Souls and Aliens Eradication are not in this round.

**How:** one set at a time, same report shape as the files here, read only, no questions, deliver and go on to the next. An earlier read of four of them (Brutal Wolfenstein, GNRC, Vanilla+, Weapons of Saturn) is in `design/code_read_2026-12-12/`.

## Brutal Wolfenstein: found so far

Read at `6f569df` (test38). Counted from the files or read in the engine's source; nothing was timed.

1. **The gun models are text.** 280 OBJ files, 215 MB, in `pk3/models/`. The engine reads every one in full at start (`src/r_data/models.cpp:816`, `src/common/models/model.cpp:144`, `src/common/models/models_obj.cpp:38-112`), for both Gun Looks. It also draws an OBJ without sharing corners between triangles. It reads MD3 and IQM too, which are binary.
2. **The cube guns have more faces than they need.** 136 models, 3,643,496 triangles; the Leichenfaust's body alone has 520,408. `tools/cubetwin.py` (`greedy_parts`) joins faces only if they have the same color. With the colors in a small picture, one dot for each 2 mm cube face, the same shapes need 540,902 faces in place of 1,821,748. The picture must be drawn without smoothing. Try it on one gun first.
3. **A cube gun is probably built again the first time it is drawn on each map.** At a map's start the engine drops the shapes of classes that are not on the map (`src/rendering/hwrenderer/hw_precache.cpp:208-212`), and it does not know the cube twins (`pk3/zscript/rsqbwc/gunlook.zs`). Look for a stall when a gun is first drawn.
4. **50 gun names and 18 tokens are looked up by name every 5 tics** (`pk3/zscript/rsqbw/handler.zs:112-156`). The old branch `bugfix/code-read` (`e159aba`) looks them up once; that part never reached `qzd-reload`.
5. **7 settings are the `server` kind** (`pk3/CVARINFO.rsqbw`), so a loaded save undoes them.
6. In play the scripts are light. The weight is in 1 and 2.

**Check 1 and 2 in the other sets too.** The cube tool's notes say its method comes from GNRC's and Weapons of Saturn's.

## The old copies in this repo

Owner, 2026-12-21: "any weaponset data still in the series repo should be slated for removal". Nothing has been removed. In `weaponsets/`: Weapons of Saturn (4,404 files, 89 MB), GNRC (4,186 files, 78 MB), Vanilla+ (47 files, 2 MB), `BrutalWolf_VR`, `rigws` and two notes.

Before it goes:

1. Compare each copy with its own repo. This has not been done; something may exist only here.
2. Move `weaponsets/VR_WEAPONSET_LESSONS.md` first. Brutal Wolfenstein's `NEXT.md` and `HANDOFF.md` point at it.
3. `LaserSight/tools/gen_sets.py` and `LaserSight/tools/setprobe/batch.py` name the folder. Point them at the new repos.
4. The front `README.md` links into the folder for GNRC, Weapons of Saturn and Vanilla+. Point those links at the new repos too.
