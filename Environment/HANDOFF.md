# RSQ Environment: handoff (weather)

State as of 2026-12-17. Not yet felt in the headset by the owner: he is testing this build.

## What the weather is now
- `zscript/rsenv/weather.zs`: places (RSEnv_Profile: Phobos, Deimos, Mars, Earth, Hell; Auto), layers (RSEnv_Layer: FALL,
  GUST, RISE, STREAK), fronts (Front()), strikes (Lightning, Meteor, Hellfire; Unbelievable hits monsters as the player's
  kills), whirls (dust devils, fire whirls), Deimos' tears, weather skies (SetSky), Follows the Fight (RSQ Miniboss
  "director", "director.relax", "meter", "bossfight"), RSQ SlowMo "scale".
- `zscript/rsenv/day.zs`: kinds of day (Nice, Overcast, Snow, Storm, Dread), times (dawn, day, dusk, night), the sky for
  each, the open rooms' light colour, snow settling. RSEnv_DayKeeper (NON-static, saved) keeps every sector's own light
  colour and floor additive colour, and the day itself.
- Never written (owner 00:38, Glow In The Dark): sector light level, fog density, glow colours, wall additive colours.
- RSQ SlowMo's DOWN grey world shares Sector.SetColor: the day holds while "down.any" is 1; both adopt a colour changed
  since their own write as the other's.

## Art and how to rebuild it
- `tools/gen_weather_art.py <PLAYPAL or IWAD>`: wisps, plumes, flames, embers, ash.
- `tools/gen_meteor_art.py <PLAYPAL or IWAD>`: meteor, trail, burst, circles (sprites RSEG), PMD fireball and shockwave,
  from `tools/src/` (the owner's rips). Prints the head/foot anchors used as constants in weather.zs.
- `tools/gen_weather_skies.py <unzipped tools/src/eradrop_animated_skybox/Animated_SkyBox.zip> <PLAYPAL>`: 14 skies,
  64 frames each, and the ANIMDEFS block (pasted at the end of ANIMDEFS.rsenv).

## Testing on the Linux rig (tools/rig)
- `tools/rig/bin` lacks `res/qzdoom.pk3` and `res/game_support.pk3` in git: zip `wadsrc/static` (language CSVs padded by
  `engine/tools/pad_csv.py`) and `wadsrc_extra/static` from emawind84/gzdoom at the PINS commit.
- Pass `-file` ABSOLUTE paths: a relative one is dropped silently and the run "passes" without the mod.
- Menu (Test and Debug, Try It Now) runs the same netevents: RSEnvGoOut (stand in the biggest open-sky area), RSEnvStrike [1 lightning, 2 meteor, 3 hellfire],
  RSEnvDevil, RSEnvTear, RSEnvRandomDay, RSEnvTime 0-3, RSEnvState. Hold Storm Level (rsenv_weather_hold) for peaks.

## Open
- The owner said the weather felt too big in the rig's frames: sizes were cut about a third and Weather Size added.
  Tune from his headset notes.
- World's liquid pops near a wall in Freedoom MAP01 draw as big red blocks (pre-existing, World, not weather).
- Ideas not built: wet floors reflecting in rain (SetPlaneReflectivity: no getter, so the map's own value cannot be
  kept), a scene post-process grade per time of day, puddles as flat sprites, a SkyPicker parallax skybox.
