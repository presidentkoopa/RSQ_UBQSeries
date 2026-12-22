# Arcade Systems: the test tools

Scripts and small test mods the Arcade lane used on the rig (the rig itself: `tools/rig/HANDBOOK_test_rig.md`). They were written for one cloud
machine, so the paths in them are fixed: `/home/claude/rigdata` (the rig, in `rig/`), `/home/claude/work` (these files), `/home/claude/look`
(pictures out), `/mnt/user-data/uploads/DOOMWork/doom2.wad`. Put them there again or change the paths. A `mod_x` folder is the source of
`/home/claude/work/x.pk3` (zip its contents).

| File | What it does |
|---|---|
| `shots.sh name secs "extra args" packs...` | The base of all of them: runs the game, keeps frames in `agent_cont/frames/<name>/`, prints script errors. `EVERY` = frames between pictures, `RES` = size, `SLOW=6` = slower game clock for smooth film (build `slowclk.c` to `slowclk.so`) |
| `hbv.sh` | The route map, turned to face the rig's camera |
| `rad.sh`, `rad8.sh`, `radf.sh` | The radio, turned to face the camera, with 3 or 7 stand-in music mods, or filmed |
| `radw.sh`, `radq.sh`, `radl.sh` | The radio on its own wall: other mods, the volume knob, loading a save |
| `mc.sh` | The memory card |
| `over.sh` | CONTINUE and GAME OVER |
| `win.sh`, `wl.sh` | Kill a crowd, leave the map, look down the purple hallway |
| `ld.sh` | Save in the break room, load in a fresh config |
| `mod_rt`, `mod_rk`, `mod_rl` | Radio: touch and next maps; the tune knob; volume, save and what hangs nearby |

The rig's camera only looks north, so anything on another wall is pictured by moving it in a copy of the mod. The rig has no sound. Its two
made-up hands also reach for things every tic: switch them off in the copy when a test moves a hand itself (see `rad.sh`).
The stand-in music mods are any small pk3 with two or more songs in `music/`, or a WAD with `SONG001` and up.
