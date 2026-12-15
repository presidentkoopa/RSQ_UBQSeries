# Tier Looks page (RSQ_BDXM_11_Tier_Looks)

How `Monsters/docs/bestiary/RSQ_BDXM_11_Tier_Looks.png/.webp` was made (2026-12-15):

1. `RSQLINE.wad` is a plain 3072x2048 room (put it in a pk3 under `maps/` with a MAPINFO `map RSQLINE "Lineup"`).
2. `slot.sh N dir "" 70` (with `run.sh`) loads BD22, VR Reloaded, XMVE, RSQ Monsters and the tier packs on the Linux rig,
   spawns the lineup (`rsqlt_lineup_class BaronofHell2`), stands 150 units in front of slot N and slows the clock
   (`i_timescale 0.15`) so every tic is drawn twice; one run per tier 1..12, and one run with no lineup as the plate.
3. Each frame minus the plate is the monster's cut-out; `make_page.py` lays the 12 out (30 frames for the WEBP).

The hit flash and the tier-up wipe are not on this page: a slowed clock leaves a tier-up job's art stuck on the old
colour in the capture, and Brutal Doom's hit sparks cover the shot.
