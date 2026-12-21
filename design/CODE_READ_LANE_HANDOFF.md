# Handoff: the code-read lane

Written by the structure lane, 2026-12-21. For an agent that reads the RSQ mods against the engine survey, so that each can be rebuilt well.

## 1. The job in one paragraph

The owner wants every RSQ mod rebuilt, one at a time, to run as fast as this engine allows in VR, with **every feature and the look
unchanged**. A rebuild needs a blueprint: everything the mod does, and where it works against the engine. Nobody has written those.
You write them. One mod at a time, costliest first, one report per mod. **You read. You do not change code, build packs or run the game.**

## 2. Before you start

- Repo `presidentkoopa/RSQ_UBQSeries`, and `presidentkoopa/RSQ_BrutalDoom_Reloaded` (Brutal Doom VR, the owner's own pack).
- **Read the branch `structure-lane`, in both repos** (`git fetch origin structure-lane && git checkout structure-lane`), not `main`. It holds the
  structure lane's work of 2026-12-21, over 300 files. If `tools/namearg.py` is not in your copy, you have the old code. That lane is still
  adding to it: note the commit you read at the top of each report.
- Read first, in this order: `design/ENGINE_COST_RULEBOOK.md` (what costs what, measured), `WHO_OWNS_WHAT.md` (which mod does which job),
  `design/STRUCTURE_LANE_HANDOFF_2026-12-21.md` (what was just changed and why).
- `presidentkoopa/RSQ_EngineSurvey`, folder `QZD_17.3/surveys`: the engine, with file and line. Use the ones your mod touches (section 6).

## 3. What is already known (do not find it again)

Measured on the owner's PC and on a test rig. Sources are in the rulebook.

> **2026-12-21 14:00: in VR `gl_pipeline_depth` 2 freezes the menus (the cursor moves, the picture does not). Not for players, not for the owner. `STRUCTURE_LANE_HANDOFF_2026-12-21.md`, section 0.**

1. **Two engine settings were the largest cost of all**, and no menu shows them: `gl_pipeline_depth` and `r_ticstability`. Headset size, in a
   fight: 17 ms a frame as shipped, 11 with both changed.
2. **Asking for anything by name is slow here.** The engine holds about 90,000 names in 1,024 drawers. Text turned into a name is a long
   search. Most of the series' cases are fixed; say where one is left.
3. **Drawing code used to do the thinking.** HUDs worked their layout out again every frame. They now keep the answer for the tic.
4. **The lighting is paid per pixel.** Its cost is texture reads.
5. **All scripts of all mods together** are now a small part of a frame. A rebuild pays where a mod does work it need not do at all,
   or makes the engine do it (things alive in the map, draws, lights), not where a line could be shorter.

## 4. The order

Share of all play time spent in each mod's scripts, sampled on the rig in a fight, after the structure lane's work. The rig does not show
draws or graphics-card time. "Settings" are what a player can change, so they are the size of the promise to keep.

| # | Mod | Share | Lines | Settings | Why here |
|---|---|---|---|---|---|
| 1 | Tactical Rig | 3.4% | 13,900 | 105 | the largest single script cost, mostly holsters and markers |
| 2 | Brutal Doom VR (RSLD, RSR, counters, hands) | 3.5% | 41,000 | - | large; read its handlers first: `rsld`, `rsr`, `rsq/counters` |
| 3 | Texture Lights + Glow In The Dark (one pack when built) | 2.6% | 13,600 | 185 | also the graphics card's largest cost; read `FIELD_HANDOFF.md` |
| 4 | Miniboss | 1.1% | 19,600 | 288 | most settings of all |
| 5 | Melee | 1.1% | 12,300 | 70 | |
| 6 | Gun Bonsai VR | 1.0% | 10,700 | 39 | replaces files of another author's mod: note which |
| 7 | Distance Grab | 0.9% | 11,900 | 96 | |
| 8 | Optimization (folder `Gore`) | 0.8% | 118,400 | 50 | most lines are generated data; read the rest |
| 9 | SlowMo | 0.7% | 9,300 | 123 | |
| 10 | Score | 0.6% | 16,900 | 86 | |
| 11 | Gun Cards | 0.5% | 32,800 | 51 | |
| 12 | FlashFlare, Monsters, VisualRewards, Wheel | 0.3 to 0.5% each | | | |
| 13 | the rest | under 0.3% each | | | |

Startup is a second reason to rebuild: the whole order took about 150 seconds to start on the owner's PC. Note what a mod adds to the
load (classes, states, pictures, models, sounds, GLDEFS lines).

## 5. The report, one per mod: `design/codereads/<Mod>.md`

Write it so that someone who has never seen the mod could rebuild it and miss nothing. Cite `file:line` for every claim.

1. **What it does for the player.** Plain words, half a page.
2. **The feature list.** Every feature, numbered. For each: what the player sees, hears or feels; what starts it; its settings with their
   defaults and ranges; what it does in multiplayer, after a death, after a load, on a new map. **This is the part that matters most.**
   Comments in this code carry the owner's words with dates. They are decisions: quote them in the list.
3. **Every setting**: name, kind (`server`, `user`, `nosave`), default, who reads it, and whether another mod reads it too. Rebuilt mods keep
   the names, or players lose their settings.
4. **What others rely on**: services it answers, classes others look for by name, tokens it gives, network events. What it asks of others,
   and what it does when they are not there. (Every mod must load and play alone.)
5. **What runs when**: a table of every handler, `Tick`, `DoEffect`, HUD draw and per-pixel part: how often, over how many things, and what
   for. Mark what could be done once, less often, or only when something changes.
6. **Against the engine**: for each part, what the survey says the engine offers for that job, and whether the mod uses it, works around it or
   does it by hand. Give the survey's section. Three lists: *does it right*, *does by hand what the engine does*, *fights the engine*.
7. **Faults found.** Bugs, dead code, settings that do nothing. Report them; do not fix them.
8. **How to rebuild it**: the shape you would give it, in order of gain, with what each step risks. Mark each gain **measured**
   (with its source) or **expected**. Never write a number you did not measure or find written down.
9. **Not known**: what reading could not settle, and the one test that would.

## 6. Which survey for which mod

| Mod | Surveys (`QZD_17.3/surveys`) |
|---|---|
| Tactical Rig, Distance Grab | 06_GRAB_INTERACTION, 27_VR_LAYER, 11_HUD_MODELS, 21_INPUT |
| Melee, QuestSaber, ShieldSaw, Whip, Grapple | 01_MELEE, 07_SHIELDS_PARRY, 05_GRAPPLE_ROPES, 27_VR_LAYER; and the two VR_MELEE papers, the corrections last |
| Texture Lights, Glow In The Dark, Environment | 16_RENDERING_WORLD, 12_MODEL_LOOKS, 29_LUMPS |
| Score, Gun Cards, Gun Bonsai VR, Wheel, VisualRewards | 19_HUD_UI, 11_HUD_MODELS |
| Miniboss, Monsters | 13_ACTORS, 28_GAMEPLAY_CLASSES |
| Optimization, Droplets, Grenade, FlashFlare, Ballistics | 17_PARTICLES_FX, 13_ACTORS, 26_PHYSICS |
| SlowMo | 10_TIME |
| all of them | 14_ZSCRIPT_LANGUAGE, 15_EVENTS, 22_NETPLAY_SYNC, 23_SAVEGAMES, 24_CVARS, _BASELINE_FACTS, 99_OVERLOOKED |

The survey can be wrong. Where the engine's source and the survey differ, the source wins; note it in the report.
`25_QUEST_COST` was written for the Quest headset; the series is for PC VR only.

## 7. Rules

- Read only. The one thing you write is `design/codereads/`. Commit and push only when the owner asks.
- Never write into `__CurrentRotationDONOTDELETE`, the owner's play folder.
- No engine changes. Reading its source is fine.
- The look is the owner's. If a rebuild would change what is seen, say so and leave the choice to him.
- `GlowInTheDark/` is not that mod's source; `lab/fx_lab/experimental/gitd_experimental/` is.
- Files ending in `.fp` in Texture Lights are generated. Read `tools/field/*.glsl` instead.
- Do not start helper agents without asking the owner.
- Talk to him in plain words; he is not a programmer. Lead with what he can decide. American spelling.

## 8. How to work

Do **Tactical Rig** first, whole, and show the owner that one report before the next. If its shape does not suit him or the rebuild,
better to learn it once. After that, one mod at a time, each finished before the next is begun. If time runs out, a few complete reports
are worth more than many half ones.
