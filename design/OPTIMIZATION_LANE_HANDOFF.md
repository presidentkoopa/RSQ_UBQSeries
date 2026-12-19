# Optimization lane: handoff

Written 2026-12-19 by the lighting lane (the session that built THE FIELD), at the owner's request.

## What the owner asked for (his words, 2026-12-19 08:25)

> write a handoff for an optimization path [...] the goal is to organize and scope ways to optimize the hell out of
> this, to claw back performance. i hate to sacrifice any of the visuals, we already have dynamic lights off but we
> can't hit sub 60 in maps of chaos that's crazy. i might be willing to take 40 with asw but i really don't want that
> shit. [...] we have the engine survey, and feel free to get into the engine itself too if the survey seems unsure
> about this or that. you're welcome to use up to three agents total to coordinate this.

Read that as: the frame rate in Maps of Chaos is too low with the lighting on; get it back **without** taking visuals
away. 40 a second with reprojection is the fallback he does not want. Ask him what frame rate he sees now and what his
headset's own rate is; neither number is written down anywhere.

## The job, in order

1. **Measure before anything else.** Nobody has ever measured this lighting on the owner's graphics card. Every cost
   figure in this note is a count of work, not a time.
2. **Write a scoped, ranked plan** (`design/OPTIMIZATION_PLAN.md`): each idea with what it should gain, what it risks,
   and whether any picture changes. This is the deliverable he asked for first: "organize and scope".
3. **Then build, in the plan's order, after his yes.** A change that alters any picture is shown to him before and
   after, and ships as an option with today's look as the default.

## Standing rules (the owner's; they bind this lane too)

- **No engine work on QuestZDoom 17.3.** Reading the engine's source to understand a cost is welcome ("feel free to
  get into the engine itself"). Changing the engine he plays on is not: "we are not permitted to do engine work on
  QZD". If a fix needs an engine change, write it up as a note for his own engine and stop there.
- **PCVR only** ("fuck quest. pcvr all the way"). His machine: Windows, RTX 3080 Ti, i9 9900KF.
- **Agents:** he has allowed up to three in total for this lane. `RSQ_EngineSurvey/CLAUDE.md` still asks that before
  starting any, you say in plain words how many, what each does and roughly what it costs.
- **Plain words.** He is not technical. Questions go to him as selectable answers with a recommended one, in plain
  words. American spelling in anything a player reads.
- **Commit and push only when he asks.** Send no files unless he asks for one. Nothing is ever written into his
  `__CurrentRotationDONOTDELETE` folder.
- **Never load `RSQ_Controls.pk3` on a test rig** (its start screen cannot be clicked past).
- **Do not open useless pictures.** He sees every picture a session opens.
- New features default on. No darkness that takes light from the player in a boss fight. His skyboxes are only ever
  recolored.

## Where everything is

- Repo `RSQ_UBQSeries`, branch `field-experimental`. The lighting's source of truth is `TextureLights/`.
  - `TextureLights/FIELD_HANDOFF.md`: the whole history, feature by feature, with what was and was not checked.
  - `TextureLights/tools/field/field.glsl`, `torch.glsl`, `dark.glsl`: the shader source. The shipped shaders are
    GENERATED from these by `build_field.py` (walls, floors, liquids, screens: `shaders/rsqne/*.fp`), `build_things.py`
    (sprites, model skins: `shaders/rstl/field_thing.fp`, `field_skin.fp`), `build_world.py`, `build_tiers.py`. Never
    edit a generated `.fp`.
  - `TextureLights/zscript/rstl/*.zs`: the script side (what is worked out each tic and painted into canvases).
  - `pk3/RSQ_GlowInTheDark_FIELD_EXPERIMENTAL.pk3` (Glow In The Dark with the lighting merged in) and
    `pk3/RSQ_Environment_FIELD_EXPERIMENTAL.pk3`: what he plays.
- Repo `RSQ_EngineSurvey`, folder `QZD_17.3/`: the code-cited teardown of the engine. Its rule: every claim points
  to `file:line`.
- The engine he plays: his own desktop build of QuestZDoom 17.3, source at `E:\DOOMWork\QZD17-engine` on his PC.
- `TestRig/` and `tools/qzd_hidden_run.ps1`: a Windows headless rig that runs HIS engine build on HIS graphics card
  with the headset faked. **This is the one place real frame times can be measured without him in the headset.** The
  lighting lane never had it: its rig is a Linux build on a software renderer (about 8 frames a second), which can
  show a picture and count work but cannot time anything.

## What can already be measured

- **Frame Rate Test** (the lighting's menu, or `rstl_bench 1`): stands still about a minute, measures the frame rate
  as it is, then with each lighting feature off in turn, and prints a line each. `TextureLights/zscript/rstl/guard.zs`.
  In a headset the rate cannot rise above the display's own, so a feature can read "no cost" when it only costs less
  than the headroom. The owner has not sent numbers from it yet.
- **Test switches** (console): `rstl_field 0` (the whole field off), `rstl_nopaint 1` (no canvas painted) / `3` (the
  handler does nothing), `rstl_skip N` (leave out parts of the per-tic work: 1 windows, 2 lamp sheets, 4 the field's
  hand-over, 8 moving lights and glow, 16 darkness and frames, 32 thing lamps, 64 all), every slider at 0.
- The engine's own counters. Check in the survey or the source which of `stat fps`, `stat rendertimes`,
  `stat renderstats`, `vid_fps`, `stat think`, `profilethinkers` exist in this build before relying on one.
- **First split to make:** is he limited by the graphics card or by the processor? Lower the headset's render
  resolution a lot: if the frame rate rises, it is pixels (the shaders); if it does not, it is the processor
  (scripts, draw calls, his other mods). The two need different work, and nobody knows which it is.
- **Second split:** how much of the cost is the lighting at all? Maps of Chaos with Brutal Doom 22 and his other mods
  but WITHOUT the two FIELD packs, against with them.

## What the lighting costs, as counted (not timed)

**Per pixel, on every wall, floor and ceiling** (`shaders/rsqne/wall.fp` is 2,321 lines, 128 lines with a lookup):
a material binds 8 small pictures (canvases) and reads them with `texelFetch`. Rough lookups a pixel, when the
feature is on:

| Feature | Where | Lookups a pixel (rough) |
|---|---|---|
| The settings themselves | read from the numbers picture, many times a pixel | 30 or more |
| Lamp light and sky light | `RF_All`, `RF_Sky` | 8 to 16 |
| Soft room light, darkness | `RF_Room`, `RF_Dark`, `RD_Rooms` | 8 to 20 |
| Room glow on floors and ceilings | `RF_Glow` (now also `RF_FlatCol`: 9 x 4 inside the band) | 12 to 48 |
| Lit pixels glow | `RF_Halo` | 24 (two pictures, 12 taps) |
| Neon corners | `RF_Upright` | 4, more at a window's side (`RF_Opening`: up to about 40) |
| Neon ledges | `RF_Ledge` (`RF_WallEnds` 9, `RF_LedgeAt` twice: 9 to 27 each) | 30 to 60 on every wall pixel |
| Neon floor edges | `RF_FlatEdge` | 12 to 50 |
| Light from the lines | `RF_PostLight` | 4 to 8, about 40 more near a corner |
| Blend Room Colors | `RF_BlendGlow` | up to 28 on every wall pixel |
| Shadows, smoke, dust, rings, wet ground, relief, bullet marks | several | each its own |

Much of this was added on 2026-12-19 (builds 31 and after) with correctness first; the owner said at 08:02 "no
performance concerns right now, we can cut later we want to build now". So the newest features are the least tuned.

**Per pixel, on every sprite and model skin** (`field_thing.fp`, 960 lines): the things' shader is attached to every
sprite of the IWADs AND of his mods: `filter/doom/GLDEFS.rstlmods` is 22,729 material lines. In a Brutal Doom fight
the screen is full of see-through sprites (blood, smoke, flares) drawn over each other, each pixel of each running
that shader. A sprite drawn additive or see-through can be told apart in the shader (`uAlphaThreshold` under 0; see
`torch.glsl RT_Soft`) and could leave early; today it does not.

**Per tic, in scripts** (`zscript/rstl/`): work is budgeted and spread over tics (`GL_WORK` 8000 in `glow.zs`,
`RM_WORK` 2500 in `rooms.zs`, `WIN_LINES_A_TIC` 400), plus `FramesTick`, thing lamps, moving lights, the header.
Glow In The Dark itself writes every glowing sector each tic and can print its own cost (`rsqgd_debug 1`: "tic N:
x ms").

**Per frame, painting:** the canvases are painted with clip-rectangle fills, up to `rstl_fills` (300) x 6 a frame.
How the engine handles a canvas that changed (a render target, or an upload) is a question for the source.

**At start:** about 2 minutes to load on his machine (his figure). On the Linux rig his packs take 20 to 23 s and the
FIELD packs bring it to 27 s; the material lists are about half of that. What his card spends compiling 13 shader
files is not measured.

## Ideas to scope (none decided, none tested)

1. **Read each setting once a pixel**, into a variable, in place of fetching the same texel of the numbers picture
   again in every function. No picture changes.
2. **Leave early.** A pixel far from any edge, corner or lamp runs the full loops and finds nothing. The pictures
   could carry "nothing within reach here" marks so the loops are skipped. No picture changes.
3. **Give see-through and additive sprites a short path** in the things' shader. Likely the largest single win in a
   fight. A small picture change is possible (those sprites take almost no light today anyway): check.
4. **Fewer lookups for the same answer:** `RF_Ledge` and `RF_FlatEdge` search 9 texels where the answer is usually in
   1 or 2; `RF_Halo` takes 24 taps; `RF_BlendGlow` 7 places. Tighter searches, or more packed into one texel.
5. **Do less with distance.** Past some distance a line is a pixel wide and its glow cannot be seen; the canvases
   already fade out at 1,400 to 1,536 units. This one CAN change a picture: it needs before and after.
6. **Compile features out, not branch round them:** shader variants for the common setting combinations, so a
   feature that is off costs nothing. Costs load time and files; the engine allows only 8 pictures a material.
7. **The 22,729 sprite material lines:** which sprites need the shader at all? (Also the load time.)
8. **The script side:** time `WorldTick` by part with `rstl_skip`; look at what runs every tic that could run on
   change.
9. **From the engine's source:** what a custom material shader costs the engine beyond its own pixels (state changes
   per draw with 8 extra pictures bound; whether each eye is a whole second pass on his build; what a `discard`
   costs; how canvases reach the card).

## Working beside the lighting lane

The lighting lane is still changing `TextureLights/tools/field/*.glsl` and `zscript/rstl/*.zs` daily. To keep the two
from colliding: measure and write the plan first (no shared file is touched); when it is time to build, branch from
`field-experimental` and tell the owner which files you need, so he can have the lighting lane stop touching them.
Leave notes for the lighting lane in `design/NOTE_TO_LIGHTING_LANE_FROM_OPTIMIZATION.md`.

## What is NOT known (do not assume)

- The frame rate he gets now, where, and his headset's display rate.
- Whether he is limited by the graphics card or the processor.
- How much of the cost is the lighting and how much is Brutal Doom 22, the monster packs and his other mods.
- Any time for any feature on a real graphics card.
- Whether this lane's session can reach his PC to run the Windows rig.
