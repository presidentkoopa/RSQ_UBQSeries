# TestRig/ballistics: the ballistics lane's rig probes (never ship)

Throwaway test packs and scripts from 2026-12-19, kept so the next lane can repeat a result instead of rebuilding it.
Each folder zips into a pk3 (its `zscript.txt` and `MAPINFO.txt`, plus what else is in it). `run.sh` is one rig launch:
`run.sh <name> <secs> <resolution> <dump every N frames, 0 none> "<console script>" <files...>`; its paths are the cloud
session's (`/home/claude/scratch`, the IWAD in `/mnt/user-data/uploads/DOOMWork`): change them at the top.

| Folder | What it proves | netevents |
|---|---|---|
| `bpbase` | What one shot spawns: every actor made in the 12 tics after `bb_open:<tag>`, and each hitscan event | `bb_open:<tag>` |
| `ballprobe` | Body throw, a shot through a pillar, a ricochet, decals past the engine's limit, a stagger (rig01.wad) | `bp_time` `bp_pen` `bp_ric` `bp_stag` `bp_kill` `bp_decals` |
| `bpholes` | The first test of damage drawn by the surface's shader, on its own canvas (16-unit cells) | `bh_spray` `bh_scars` |
| `bpsmoke` | Smoke taking the lighting field's light: an actor, a VisualThinker and a particle with the field's sprite shader, one actor without | `bs_puffs` `bs_haze` |
| `bpnear` | Near misses: Brutal Doom's monster bullet fired past the head at set distances | `bn_fire` |
| `bpstub` | A stand-in for the lighting pack: the class `RSTL_Handler`, the canvas `RSTLRML` (512 x 256) with a marker in its left half, and a shader reading marks from its right half. Shows RSQ Ballistics painting there | none |
| `bltest` | Targets and monster bullets for RSQ Ballistics itself, and its mark count | `bt_zombie x y` `bt_check n` `bt_fire` `bt_marks` |
| `bltest2` | RSQ Ballistics' room features with no gun, on plain Doom 2: a light and a heavy shot, the computer panel, a ricochet, a monster's shot by the head, a flinch, three quick kills, thirty shots in two seconds, a monster's shots over ball03's wall of lamps | `bt2 <1-11>` (9 prints the counts) |

`make_ball01.py <out.wad> [light]`: the baseline room (a plain wall and a computer panel on the east wall, a water pool).
`make_ball02.py`: the same with a 10-unit wall to shoot through. `make_ball03.py`: ball01 with a west wall of lamps (LITE3). `make_lobby.py <out.wad> [empty]`: THE LOBBY, a 1024 x 768
hall with every surface RSQ Ballistics treats differently (marble pillars, brick, wood, pipes, screens, tech panels, a wooden
desk, dirt planters, tile, wall lamps, ceiling lamps) and 36 monsters at the far end (`empty`: none). Its AIM table says
where to stand to shoot each surface. `scripts/`: the console scripts of the runs that count.
`pick2.py`, `sheet.py`, `label.py`: find the frames of a shot in a frame dump and make labeled contact sheets.

TRAPS MET: the rig's config keeps cvars between runs (a run after one that set `sv_rsq_true_bullets 0` ran with it
off: set every setting a test depends on in its own script). A `netevent` just before `quit` never runs: wait a few
tics. Brutal Doom swaps a monster for another actor a few tics after it spawns and again when it dies: never hold a
pointer to one, look it up by place. `out` and `stop` are reserved words in ZScript. A shotgun needs a second trigger
pull to pump between shots.
