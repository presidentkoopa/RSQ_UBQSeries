# The rig runs behind the README's numbers (TEST ONLY, never ships)

- `tl_orig_timed/` (zip it): Marisa's Texture Lights and the "Extreme" table, unchanged but for two lines that time
  WorldLoaded and count the light actors. Load it alone on a map: the `TLORIG` line is the README's "original" column.
- RSQ_TextureLights.pk3 with `rstl_debug 1` prints the "rebuild" column (`RSTL built: ...`).
- `riglights.wad`: a room with lamp textures on its walls and ceilings (MAP01), for frame dumps.
- `shoot/` (load after RSQ_TextureLights): at tic 150 puts out the three showing wall lamps nearest the start.
- `run1.sh`: the one-run script (see Droplets/tools/rigtest).
