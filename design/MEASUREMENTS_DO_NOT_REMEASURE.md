# RSQ series: what is already measured (2026-12-19). Do not remeasure.

Every number below came from a real run of QuestZDoom 17.3 on the owner's PC (RTX 3080 Ti, i9 9900KF), in Maps of
Chaos (MapsOfChaos_OVERKILL.wad, E1M1 unless noted), the full rotation loaded. **Headset size** = a side-by-side
stand-in (`vr_mode 3`, `vid_scalefactor 1.7` on his 2736×1113 window, about 8.8M pixels, the same as two Index eyes).
Times are milliseconds per frame (ms) unless marked "a tic". At 72 fps a frame must fit in **13.9 ms**; at 60, 16.7 ms.

Raw logs: `E:\DOOMWork\_tools\claude_bridge_UZDXREMA\work\optlane\runs\run_<name>_<time>.stdout.txt` (one per run;
lines starting "OPTB" are the timer's). Run names are given in brackets.

## 1. The two costs

| What | Result | Runs |
|---|---|---|
| THE FIELD (Glow In The Dark lighting), live fight | fight frame 20.8–23.9 ms with it, 10.7 ms without: **4–13 ms** | bench1 (B5/B7 vs B6) |
| same, second fight | 21.7 vs 12.4 ms | feat1 |
| same, smaller fight | 4–4.5 ms | feat2 |
| THE FIELD, frozen fight | 2.7–4 ms | frz_full, frz_noshader |
| THE FIELD, out of combat (calm) | 3.2–3.6 ms (calm 9.0–9.5 vs 5.8 ms) | calm |
| THE FIELD, E1M3 | 2.3–3.6 ms | e1m3 |
| All custom shaders off (`gl_customshader 0`) | about the same as THE FIELD off: the cost is the shaders | stk_noshader, frz_noshader |
| Far sprites | not the cause (`gl_sprite_distance_cull` made no difference) | frz_sprites |
| **Processor floor, full stack**, every frame | **7.6–8.1 ms** | stk_full, half_full, cpu1 |

## 2. THE FIELD by feature (each switched off alone)

| Feature | Saves | Runs |
|---|---|---|
| Shadows | about 2.5 ms | switches, switches2 |
| Ledges | 1.9 | switches |
| Line glow | 1.7 | switches |
| Room light | 1.5 | switches |
| Lit pixel glow | 1.4 | switches |
| Blend room colors | 1.0 | switches |
| Moving lights | 0.9 | switches2 |
| Smoke | 0.5 | switches2 |
| By group: decorations 1–2, fight lights 0–1, core 2.5–4 | | switches, switches2 |

**Owner's decision since:** shadows become high-end, experimental, not recommended (off by default).

## 3. The processor floor, split up (half-size window, so the graphics card is not the limit)

| Load order | Floor | Runs |
|---|---|---|
| Full stack | 7.6–8.1 ms | stk_full, half_full |
| Brutal Doom 22 + XMVE only | 2.4 | stk_bdonly, frz_bdonly |
| + third-party mods | 2.7–2.9 | half_third |
| Brutal Doom + the 24 RSQ mods that are not lighting | 6.6–6.8 (so the RSQ mods ≈ **4.3 ms**) | half_rsq |
| RSQ group 2 | 5.2 | rsq_g2 |
| group 2a | 3.2 | rsq_g2a |
| group 2b | 4.3 | rsq_g2b |
| group 2b1 (Optimization + Balance + Saber) | 3.9–4.0 | rsq_g2b1 |
| group 2b2 | 2.9 | rsq_g2b2 |
| group 1b (weapons and hands) | 3.6–3.7 | rsq_g1b |
| Single mods on Brutal Doom: Optimization 2.7, Saber 2.55, Optimization + Balance 2.9 | | one_opt, one_saber, one_optbal |

What the floor is **not**:
- **Not the number of event handlers.** 175 empty StaticEventHandlers: 2.38 ms, the same as none (hcost_plain vs
  hcost_hooked).
- **Not the features.** Every mod's own on/off switch moves the floor by 0.4 ms at most.
- **Not LegenDoom.** No measurable gain when removed, on a repeat run (stk_nolegendoom, nold_frz).
- **Not the engine's frame pipelining.** `gl_pipeline_depth 2` made no change.

What else was measured:
- **Thinkers:** about 1.5 ms a tic (`profilethinkers`).
- **Things in the map:** about 1.2 ms per 1,000 (census).

**The breakdown by handler, Tick and DoEffect is measured (prof3, 2026-12-20): see PROFILE_RESULTS_2026-12-20.md.**
RSQ scripts ≈ 2 ms of the floor; five HUDs drawing every frame ≈ 1 ms a frame of that.

## 4. Fixes built, and what they measured

Branch `optimization-fixes-b34` (on Glow In The Dark build 34). Not merged, not in his rotation.

| Fix | What | Measured |
|---|---|---|
| A1 | Things stop at a pixel the engine is going to throw away (alpha test) | A1–A7 together: calm scene **12.15 → 11.00 ms**; fights within ±0.5 ms (noise); frozen ≈ 0 (ab3_orig vs ab3_opt3, pinned look and seed) |
| A2 | Things at full light with no glow skip the lighting | (in the above) |
| A3 | The world wrapper ran setup twice; now once | (in the above) |
| A4 | Two switches read once a pixel, not once a light | (in the above) |
| A5, A6 | Room-color blend and glow keep the last sector's palette | (in the above) |
| A7 | Lit pixel glow reads the texture only where the brightmap is lit | (in the above) |
| A11a | Smoke reads the sun only when a cloud is hit | (in the above) |
| B1 | Lamps That Are Things: answer cached per class | script 0.10–0.15 → **0.04–0.05 ms a tic**; worst tic 1.5–3.0 → **0.23–0.77 ms**; same 106 lamps (b1check) |
| A12 | Shadows read their 8 casting things once a pixel, not once a light | not timed yet (queued) |
| B2 | Door Numbers and Tier Colors walk a live monster list instead of the whole map | not timed yet (queued) |
| C2 | Shadows skip the light in the player's own face (`rstl_eyeshadow`, default on) | not timed yet (queued) |

Correctness was checked by reading the code: screenshots are not pixel-identical between runs even with a pinned
look (28% of pixels differ run to run). The generator reproduces his rotation's build-31 shaders byte for byte and
build 34's cleanly.

## 5. Rig facts (so nobody relearns them)

- **Glow In The Dark picks a random look each run.** Fair A/B runs pin it: `+rsqgd_profile 2 +use_staticrng 1
  +rngseed 1`. The first "1–3 ms back" claim was wrong because of this.
- **Freezing a fight piles things up.** Compare switches on a calm unfrozen scene.
- **About one run in eight crashes at startup** with no readable message (ab_orig1, ab4_opt3). Re-run before blaming
  a change.
- **An exec'd cfg ignores `wait`.** Put commands inline in the `+map` group.
- **The data is in stdout.txt, not the engine log.**
- **RSQ_GunBonsaiVR needs its 4.01-GunBonsai base** in the load order (stk_bd_rsqother crashed without it).
- **"Unknown class name" lines** at load are normal.
- **The profiler's OPTB_Prof.pk3 must load first** (prof1 failed with 385 "Unknown identifier" when it loaded last).
- **A stuck game copy once held the queue for a day.** Now run_opt.py has a watchdog and keeps the bridge's pipes out
  of the game, and the bridge itself stops any python job after 2 hours.
- **The tier pack prints 4,956 GLDEFS "Script error" lines at every startup.** They are harmless; the runner only
  stops on ZScript errors.

## 6. Queued, not yet run (results land in `runs\` once the stuck qzdoom.exe is ended)

| Request | Run | Gives |
|---|---|---|
| opt058 | prof2 | cost of every RSQ event handler, per frame and per tic |
| opt059, opt065 | stress_orig34 (×2) | unpatched build 34 in a stress test (an army of imps, cacodemons, knights and barons, god mode, no firing) |
| opt060, opt064 | stress_opt5 / opt5b (OPT7 = all fixes) | the same with every fix |
| opt061 | c2_opt5 (OPT7) | the C2 switch on and off |
| opt062 | ab_orig34 | unpatched build 34, the fair A/B scene |
| opt063 | ab_opt5 (OPT7) | the same with every fix |
| opt066, opt067 | proftransform3, prof3 | every RSQ handler, Tick and DoEffect, top 20 by cost |

**prof3 is the reading list:** it names which mods and which code hold the 4.3 ms.

## 7. Measured 2026-12-20 (build 34; unpatched `orig34_` vs all fixes `OPT7_`)

| Test | Unpatched | All fixes |
|---|---|---|
| Stress, lighting on (phases 2, 3, final) | 12.7 / 13.7 / 13.7 ms | 11.9–12.4 / 11.9–12.4 / 11.8–11.9 ms |
| Stress, lighting off | 6.5–7.0 ms | 6.0 ms |
| Fair scene, calm (one run each) | 13.07 ms | 14.67 ms (re-runs queued: suspect, see A12) |
| Fair scene, fights | 13.5 / 15.1 / 16.6 ms | 14.7 / 14.9 / 15.3 ms |
| C2 (skip shadows of the light in the player's face), fights | | saves 2–2.7 ms |
| **Startup, launch to map running** | **217–219 s** (four runs) | **275–283 s** (three runs): +58 s, cause being found |
| ZScript parsing, full stack | about 15–16 s | same |
