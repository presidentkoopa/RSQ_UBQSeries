# RSQ STRUCTURE LANE: HANDOFF (from the optimization lane, 2026-12-19)

## The goal

Get Maps of Chaos to **72 fps steady at headset size** (60 at the very least, never into reprojection) on QuestZDoom
17.3, PCVR. Owner's PC: Windows, RTX 3080 Ti, i9 9900KF.

The optimization lane found the main cost is not any one feature. **It is how the RSQ mods are built**: each one pays on
its own to look at the whole world. This lane **redesigns the costliest mods' structure, not their features**. Every
feature stays, works the same and looks the same; only the way the code does its work changes.

Only RSQ Glow In The Dark (THE FIELD) was designed with the engine's costs in mind (from the owner's repo
`presidentkoopa/RSQ_EngineSurvey`, folder `QZD_17.3`). The other mods were not, and it shows.

## Owner's decisions (2026-12-19)

1. **Plan going forward: structural redesign of the mods that cost the most, measured first.** Not all 28 mods: the
   profile names the top ones (expected 3–5), those get redesigned, the rest are left alone.
2. **Shadows (THE FIELD's shadow walk) are dropped from the normal set.** They stay as a **high-end, experimental, not
   recommended** feature. This is the owner's own decision and outranks the standing rule "new features default on"
   for this one feature. This lane makes the change: the menu, the default (off) and the wording.

3. **Long term (2026-12-20): rebuild every RSQ mod against the engine teardown.** Most of the mods were written by feel,
   without the RSQ_EngineSurvey teardown. Once the measuring is done, each mod is rebuilt from what the teardown says
   the engine actually does: same features, same look, new insides. Order: the costliest first (the profiler's
   ranking), then the rest. Rules for each rebuild:
   - **Feature list first:** before touching a mod, write down everything it does (every switch, every visible effect,
     every edge case) and check the rebuild against that list.
   - **One mod at a time,** timed against the old one on the rig (pinned look and seed, two runs each), and the
     startup time too: ZScript parsing alone is about 15 s, so smaller, cleaner code also loads faster.
   - **Built on the shared base** (live lists, tic scheduler), not with each mod's own copy.
   - **The old mod stays in the rotation** until the new one matches it and is faster.

## What is measured (optimization lane, 2026-12-19; full detail in `design/OPTIMIZATION_PLAN.md`)

**Two separate costs. 72 fps needs both cut** (a frame must fit in 13.9 ms):

| | Cost |
|---|---|
| THE FIELD on the graphics card, live fight, headset size | 4–13 ms a frame (fight 20.8–23.9 ms with it, 10.7 without) |
| Of that, shadows | about 2.5 ms (now experimental, see above) |
| Other heavy lighting features | ledges 1.9, line glow 1.7, room 1.5, pixel glow 1.4, blend 1.0, moving lights 0.9, smoke 0.5 ms |
| **The processor floor**, every frame, full stack | **7.6–8.1 ms** |
| of which Brutal Doom 22 + XMVE | 2.4 ms |
| of which the 24 RSQ mods that are not lighting | **about 4.3 ms** (alone 0.15–0.5 ms each, more together) |
| of which third-party mods | the rest |
| Things in the map | about 1.2 ms per 1,000 |

What the processor floor is **not** (tested):
- **Not the number of event handlers.** 175 empty handlers cost 2.38 ms, the same as the base.
- **Not the features.** Turning the mods' own switches off moves it by 0.4 ms at most.
- **Not LegenDoom.** Removing it gave no measurable gain on a repeat run.
- **Not the engine's frame pipelining.** `gl_pipeline_depth 2` changed nothing.

What it **is**, from the code read and the one fix measured so far:
- **Whole-map walks.** Mods walk every thing in the map (thousands in a Maps of Chaos fight) to find the few they
  care about. Several mods do this, each on its own, some every second, some every tic.
- **Per-actor work that only needed doing once per type.** Lamps That Are Things ran up to 22 string tests per actor
  every 2 s. Caching the answer per class (fix B1) took that script from 0.10–0.15 to 0.04–0.05 ms a tic, and its
  worst tic from 1.5–3.0 ms to 0.23–0.77 ms, with the same 106 lamps found.
- **Helpers left on the dead.** Score's two crit items and Monsters' kit stay on every corpse and keep ticking for the
  rest of the map: three things per kill.
- **Periodic jobs that land on the same tic** and make hitches instead of an even cost.

## The redesign patterns (what "structure, not features" means here)

1. **One shared live-monster list** (and lists for other kinds of thing as needed), fed by spawn and death events,
   that every mod reads, instead of each mod walking the thinker list. Example already built: B2 in
   `TextureLights/zscript/rstl/frames.zs` (`mMon`, `MonSeed`, fed in `field.zs` WorldThingSpawned).
2. **Event-driven, not polling.** Work happens when something changes (spawn, death, damage, pickup), not every tic
   "in case".
3. **Cache per class, not per actor.** Answers that depend only on the class are worked out once (`Map<Name,int>`).
4. **Spread periodic work over tics**, with a per-mod tic offset, so no two jobs land on the same frame.
5. **Per-frame UI code (RenderOverlay, UiTick) only draws.** No world walks, no string building, no lookups there.
6. **Take helpers off the dead.** Remove or park them at death and bring them back on a raise.
7. **Know what each engine call costs** before using it in a hot path: the EngineSurvey repo is the reference.
   Write a short "what costs what" sheet from it first (ThinkerIterator, BlockThingsIterator, FindState,
   GetClassName and string compares, CountInv and inventory walks, A_SpawnItemEx versus particles, StaticEventHandler.Find,
   Console prints).

A **shared base** (one small RSQ core pack, or a service in an existing one, that holds the shared lists and the tic
scheduler) probably does more than tuning mods one by one. This lane owns all of it: build the shared base once and
move the mods onto it.

## Where things are

**Repo:** `presidentkoopa/RSQ_UBQSeries`.
- `optimization-plan`: `design/OPTIMIZATION_PLAN.md`, the findings (`OPTIMIZATION_FINDINGS_ENGINE/SHADERS/CONTENT.md`),
  and this handoff as `design/STRUCTURE_LANE_HANDOFF.md`.
- `optimization-fixes-b34`: every fix built so far, on Glow In The Dark build 34 (the latest). A1–A7, A11a and A12 (shader, same
  picture); B1 and B2 (scripts); C2 (`rstl_eyeshadow`, default on = today's look). **Not merged, not in his rotation.**
  This lane picks it up: time it (runs below), merge it, then build on it.
- `optimization-fixes`: the same work on build 31. Kept as a record only.

**Engine source** (read only, never changed): `presidentkoopa/RSQ_EngineSurvey`, `QZD_17.3/`.

**Test rig on his PC:** `E:\DOOMWork\_tools\claude_bridge_UZDXREMA\`
- The bridge runs `requests\*.req` oldest first (by last-write time), one at a time, and writes `responses\*.out`.
  A `python` request runs a script under `E:\DOOMWork`.
- `work\optlane\run_opt.py <plan.json>` starts the game **headless and silent**: on a hidden Windows desktop, with
  `-nosound -nomusic`, a copy of his ini, his rotation files read-only, and a mutex so only one copy runs. Logs and
  stdout go to `work\optlane\runs\`. It stops a run on a ZScript error or fatal window (the tier pack's 4,956
  GLDEFS "Script error" lines are harmless and ignored), and a watchdog kills the game at its time limit.
- **The bridge (since 2026-12-20) stops any python job after 2 hours**, with everything it started, and stops waiting
  for output 30 s after a script ends, so one stuck job can't freeze the queue. The old bridge is in `backups\`.
- Plans are `work\optlane\plan_*.json`. `mk.py` builds them. Console commands go inline in the `+map E1M1 "+wait N; ...;
  quit"` group: an exec'd cfg ignores `wait`.
- `OPTB_Timer.pk3` prints frame time (avg, median, p95, worst, actor counts) every 2 s; `echo OPTB PHASE x` marks phases.
- **Profiler** `prof_transform3.py <out dir> <pk3>...`: a test-only copy of each RSQ pk3 where every event handler,
  every Tick and every DoEffect is wrapped in a clock. `OPTB_Prof.pk3` prints the top 20 per-frame (UI) and per-tic
  (PLAY) costs every 2 s ("OPTB PROF ..."). **OPTB_Prof.pk3 must load first.**

**Queued on his PC when the optimization lane stopped** (they run once the stuck qzdoom.exe is ended):
- `opt058` **prof2**: handlers only.
- `opt059`–`opt065`: unpatched build 34 (`orig34_`) against all fixes (`OPT7_`), in a fight, a stress test and C2.
- `opt066`–`opt067` **prof3**: handlers, Tick and DoEffect.

**prof3 has run (2026-12-20): read `PROFILE_RESULTS_2026-12-20.md` (in the docs zip and the repo).** RSQ scripts are about
2 ms of the floor; five HUDs drawing every frame (Score, Fight-or-Flight's meter, SlowMo's countdown, Miniboss's meter,
Gun Bonsai's HUD) are about 1 ms a frame of that, chained to each other through per-frame string lookups. They come first.

## Startup time (measured 2026-12-20, MEASUREMENTS section 8)

Startup is about 166 s:
- **The lighting set** (Glow In The Dark, Tier Lights, FnF FIELD, Environment, tiers) is about 139 s of it.
- **Everything else** loads in under 30 s.

On NVIDIA, the engine compiles every shader at every startup; its own shader cache is Intel-only. The driver's cache
evidently keeps today's shaders and stores no new ones, so **any shader edit costs about 40–50 s of startup**, even a
comment.

When rebuilding the lighting:
- **Fewer shader variants and programs.**
- **Re-time startup after every shader change,** on a load-only plan (`+wait 140; quit`), two runs each.
- **Players can't be asked to change driver settings** (owner, 2026-12-20), so the fix ships in the mods: **fewer
  shader programs.**
  - **Tiers:** 12 tier programs become 1, with the color from a per-material 1-pixel texture. About 35 s.
  - **THE FIELD:** its 10 world programs become as few as possible.

  Details are in MEASUREMENTS section 8a.

## Rules (standing, from the owner)

- **No engine work** on QuestZDoom 17.3. Reading its source is fine.
- **PCVR only.**
- **Runs are headless and silent:** no window, no sound, nothing on his screen.
- **Commit and push only when he asks. Send no files unless he asks.**
- **Nothing is ever written into `__CurrentRotationDONOTDELETE`.**
- **Never load `RSQ_Controls.pk3` on a test rig:** its start screen can't be clicked past.
- **Don't open pictures he doesn't need:** he sees every picture a session opens.
- **New features default on.** Exception: shadows, as decided above.
- **No darkness that takes light from the player in a boss fight.** His skyboxes are only ever recolored.
- **A change that alters any picture** is shown to him before and after, and ships as an option with today's look as
  the default.
- **American spelling** in anything a player reads.
- **Never hand-edit generated `.fp` files.** Regenerate with `TextureLights/tools/field/build_field.py`. That script
  deletes the tracked `TextureLights/filter/doom/GLDEFS.rstlmods` (and `filter/doom.id.doom2/GLDEFS.rstlthing` if
  given a Doom 1 WAD twice): restore them with `git checkout --` every time.
- **Plain words with him. Questions as selectable answers.** He is not a programmer. He gives long jobs and expects them
  done, not questions: ask only what truly blocks, up front, then work. If his time runs out, he wants code finished,
  not just a plan.

## Lessons from the rig

- **Glow In The Dark picks a random look each run unless it's pinned.** Pin it, or A/B runs aren't fair:
  `+rsqgd_profile 2 +use_staticrng 1 +rngseed 1`.
- **Freezing a fight piles things up.** Compare switches on a calm unfrozen scene.
- **Screenshots aren't pixel-identical** run to run, even with a pinned look (28% of pixels differ). A "same picture"
  claim is argued from code, not a pixel compare.
- **About one run in eight crashes at startup** with no readable message. Re-run before blaming a change.
- **"Unknown class name" lines** at load are normal and not a runtime cost.
- **RSQ_GunBonsaiVR needs its 4.01-GunBonsai base** in the load order.

## Suggested order

1. **Read PROFILE_RESULTS_2026-12-20.md.** The top costs by mod are already listed there.
2. **Write the "what costs what" sheet** from RSQ_EngineSurvey for the calls those top items use.
3. **For each of the top 3–5 mods:** read its structure, write a one-page redesign (same features, same look), and
   show the owner the list of mods and the expected gain. One question, as a selectable answer. Then build.
4. **Build the shared base** (monster list, tic scheduler) once, and move the top mods onto it.
5. **Time each redesign** against unpatched on the rig: same plan, pinned look and seed, at least two runs each.
6. **Make the shadows change** (experimental, off by default, marked not recommended), and merge
   `optimization-fixes-b34` once its timing runs are read.
