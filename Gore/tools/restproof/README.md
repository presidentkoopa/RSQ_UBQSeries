# Rig kit for the games not built on Brutal Doom (2026-12-22). Test only, never packed

Paths are the cloud session's (`/home/claude/scratch`, the games linked under `games/`): adjust to rerun. The probe is
`../bloodproof/zscript.txt` + `MAPINFO.txt`, zipped as `gp/out/gpprobe.pk3`.

- `run.sh` one headless run; `hash.sh` a seeded run printing one number a tic over every actor; `hcmp.py <tagA> <tagB>`
  compares two sets tic by tic and names the first class that differs; `fin.sh` all of it, switches off against on.
- `tm.sh`, `ab.sh <tag> <pack>`, `absum.py <tag>`: cost, plain and with the pack side by side, cores swapped. `hs.py`:
  the same split into handlers and thinkers. `bdab.sh`: Brutal Doom 22, the released pack against the new one.
- `play.sh`, `cost.sh`: what ticks, what is still, what one tick of each class costs. `src.py`, `scan.py`: read a class
  out of a pack; count classes and names shared with Brutal Doom 22.

Since the second batch of games (2026-12-22, later the same day) the games stand in one table and every script takes its files from it:

- `games.txt`: name, map, IWAD (`-`: doom2.wad), files. `g.sh <script> <tag> <game,game|all> [pack]` runs a script over them, `JOBS` at once.
- `hash.sh` through `g.sh`, once with `CV="+rsqgo_up_still 0 +rsqgo_up_rests 0 ..."` and once with them on, THE SAME PACK BOTH TIMES (the number
  holds class name numbers, which change with the pack), then `hcmp.py <tagA> <tagB> <games>`. With Sleep Through Rests on, dice are rolled in
  another order: prove with it off, then look at what differs with it on.
- `tch.sh` (S=0, S=1): every pickup taken, twice and after a load; compare the GP TOUCH lines without the "(n asleep)".
- `sf.sh`: save, fight, load, the switches off and on in play, save, load, the next map; script aborts are counted.
- `ab2.sh <tag> <pack> <games> [repeats]` and `absum.py <tag> [games]`: cost. Nothing else may run: the box has two cores and it uses both.
- `shot3.sh` and `cmpt.py`: the same fight filmed plain and with the pack, set side by side by the moment of the kill.
- `samp2.py <samples> <qzdoom>`: where the engine's time goes in the tic, from `tools/costrig/samp.c` (build it with `gcc -O2 -shared -fPIC`,
  run the engine with it in LD_PRELOAD and SAMP_OUT set). It found MetaDoom's two costs, which no per-class count showed.
- Packs the rig cannot take as they are: `rigfix.py` (Blade of Agony, DOOM Infinite: lines QuestZDoom 17.3 refuses), `rigshaders.py` (Blade of
  Agony, Unseen Evil: GLES is stricter than a PC's GL), `packmerge.py` (Brutal Doom 21 with its patch), `packstrip.py` (Brutal Doom 64 out of its
  one folder). `dsrc.py` and `zsrc.py` print a class out of a pack's DECORATE or ZScript.
