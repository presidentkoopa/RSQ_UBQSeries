# RSQ Environment: handoff (weather)

State as of 2026-12-17.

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

## The outside, for the series (experimental, owner 01:10-01:13)
- weather.zs Outside() works out every 8 tics: the daylight for open rooms (oLight, steps of 1/32), the sky colour, the
  sun (or moon) direction, colour and strength, the window spill, a repaint key; RSEnv_Service (doors.zs) answers them
  ("outside", "sky.light", "sky.color", "sun.color", "sun.yaw", "sun.pitch", "sun.strength", "spill.strength",
  "sky.key", "flash"), in play and ui.
- RSQ Glow In The Dark (lab/fx_lab/experimental/gitd_experimental, the shipping source) multiplies its DarkDoomZ
  darkness of sky rooms by "sky.light" (Daylight From the Weather, rsqgd_daylight), rewriting only sky rooms when it
  moves; its Sky Tint takes "sky.color". It stays the only writer of light levels.
- Without Glow In The Dark loaded, RSEnv_DayKeeper.Levels darkens the sky rooms itself (originals kept, saved).
- RSQ Texture Lights windows.zs: openings from a roofed room to a sky room light the floor sheets inside (spill traced
  from the opening; sun patches by a trace toward the sun that gets out: sky, or anything under open sky).
- Our skies are the default now for every place (Phobos and Deimos the moon's meteor sky, Hell Hell's).
- Rig: TestRig/maps/make_rig02.py writes rig02.wad (a dark room, a window and a doorway onto a courtyard);
  netevent RSEnvSun <yaw> sets the sun's compass, RSEnvTime 0 for a low dawn sun through the window.
- "day.time" (0 dawn .. 3 night, -1 map's own) is answered for Glow In The Dark's Reroll Colors: Each Dawn.
  Time of Day has After Dark (3: dusk or night) and Daytime (4: dawn or day). 2 is Next Each Map: the time holds all
  map, the next map has the next one (cycleSeen, weather.zs RollDay); the clock never runs inside a map.

## RSQ Global Style (owner 02:16-02:32; code names stay "look": rslook.zs, <P>_Looks, *_mylook)
- One Global Style row (plus Save My Style) at the top of the Glow In The Dark, Environment and Texture Lights pages: Standard,
  Arcade, Neon, Blackout, Daylight, My Style; Custom when changed. The table lives in tools/rsmenu/gen_rslook.py, which
  stamps tools/rsmenu/rslook_template.zs into each mod as <P>_Looks (rslook.zs). Edit the table there and run it.
- Standard is read from the CVARINFOs. Profile is in no Look on purpose (Shuffle and Randomize stay free).
- My Style is three string cvars (rsqgd_mylook, rsenv_mylook, rstl_mylook): one cvar cannot live in two pk3s.
- Glow In The Dark gained Night Indoors (rsqgd_nightin, ddz.zs) and Reroll Colors: Each Dawn (5, handler.zs Second).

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
