# The structure lane: what changed on 2026-12-21, and why

**State when this was pushed (10:15): work in progress.** Branch `structure-lane`, here and in `RSQ_BrutalDoom_Reloaded`. The final account
follows. Goal: Maps of Chaos at a steady 72 frames a second at headset size, by changing how the mods do their work and nothing a player
sees or can do. The one visible change is the owner's own: shadows are off by default and marked experimental and not recommended.

## What was found, largest first
1. **Two settings QuestZDoom ships with** (`gl_pipeline_depth 0`, `r_ticstability true`). Headset size, a fight: 17 ms a frame as
   shipped (four runs, 16.8 to 17.3), 11 to 13 with both changed (five runs: 10.9, 11.0, 11.4, 11.4, 12.8), old packs and new alike. In no menu. Rulebook, section 1.
2. **Searches by name.** Text turned into a name at run time is a search through about 90,000 names. Fixed across the series.
3. **HUDs worked out their layout every frame**, and asked each other for it. Now once a tic, kept by its owner.
4. **The lighting's cost is texture reads.** A quarter to a third fewer now, the same picture. In a frozen fight the whole field is about 4 of the
   graphics card's 11 ms.
5. Twenty-two large lighting shaders are three (startup).

## What changed in the code
| Where | What |
|---|---|
| nearly every mod | settings read by bare name or through the mod's keeper (`X_CvKeep`); helper functions take a `Name`, not a `String`. Written by tools: `tools/barecv.py`, `tools/cvkeep/keep_all.py`, `tools/namearg.py`. Same names, same values |
| Score, Miniboss, SlowMo, FlashFlare, Gun Bonsai VR | HUD places and sizes worked out once a tic |
| Tactical Rig | what kind of thing a weapon is: once per class (`RSQTR_Kinds`) |
| Distance Grab | the voxel table built with a map, not a growing search (it ran at the start of every map) |
| Texture Lights, Glow In The Dark | shaders: `TextureLights/FIELD_HANDOFF.md`, last section. Glow's once-a-second look at 45 settings: two sums, no text |
| Gun Bonsai VR | now carries its own copy of Gun Bonsai's `settings.zsc`, with a keeper |
| Brutal Doom VR | as above; LegenDoom's nine weapon classes found once a map; each hand layer's state kept |

`WHO_OWNS_WHAT.md` still holds: nothing here makes one mod need another.

## Read next
`design/ENGINE_COST_RULEBOOK.md` (what costs what, how to measure), `design/CODE_READ_LANE_HANDOFF.md` (the reading that comes before the rebuilds).

## Known and open
- **Gun Bonsai VR, `RSQGB_BarLife.Tint`:** two arguments, `kick` and `flare`, hide constants of the same names, so the XP bar's flash fades too
  slowly. Left alone: fixing it changes what is seen. The owner decides.
- Environment's FIELD version stops at the start when loaded without the FIELD Glow In The Dark (they share the sky pictures). It did before.
- `RSQ_Controls` was not touched and never loaded in a test.
- How the two engine settings feel in the headset has not been tried.
