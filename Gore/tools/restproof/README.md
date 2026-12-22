# Rig kit for the games not built on Brutal Doom (2026-12-22). Test only, never packed

Paths are the cloud session's (`/home/claude/scratch`, the games linked under `games/`): adjust to rerun. The probe is
`../bloodproof/zscript.txt` + `MAPINFO.txt`, zipped as `gp/out/gpprobe.pk3`.

- `run.sh` one headless run; `hash.sh` a seeded run printing one number a tic over every actor; `hcmp.py <tagA> <tagB>`
  compares two sets tic by tic and names the first class that differs; `fin.sh` all of it, switches off against on.
- `tm.sh`, `ab.sh <tag> <pack>`, `absum.py <tag>`: cost, plain and with the pack side by side, cores swapped. `hs.py`:
  the same split into handlers and thinkers. `bdab.sh`: Brutal Doom 22, the released pack against the new one.
- `play.sh`, `cost.sh`: what ticks, what is still, what one tick of each class costs. `src.py`, `scan.py`: read a class
  out of a pack; count classes and names shared with Brutal Doom 22.
