# Optimization plan: getting the frame rate back in Maps of Chaos

Draft written 2026-12-19, 08:35–11:35, by the optimization lane while the owner slept. **Nothing in the mods, the
engine or the rotation folder was changed.** Every item below waits for the owner's yes. Items that change any picture
get a before-and-after first and ship as a switch, with today's look as the default.

Target (the owner, this morning): 72 frames a second steady, 60 at the very least, no reprojection, no visuals lost.

---

## 1. What was measured, in one paragraph

His own game, his own settings file (a copy) and his own rotation folder, on his RTX 3080 Ti, hidden and silent, in
Maps of Chaos E1M1, in a staged fight: 8 monsters summoned in front of the player every 15 seconds, the player firing
without stop, a dozen waves in a row. "Headset size" means both eyes drawn side by side at about 8.8 million pixels
in all (`vr_mode 3`, `vid_scalefactor 1.7` on his 2736×1113 window), about what two 100% Index eyes are.

**The answer: in a live fight, at headset size, THE FIELD costs 4 to 13 ms a frame on the graphics card, depending
on how much of the fight is on screen. In the heaviest runs the same fight went from 80–94 frames a second without
it to 41–48 with it.** On the same fight frozen it costs about 3–4 ms, and
out of combat 3.2–3.6 ms (the quiet start of E1M1: 9.0–9.5 ms on, 5.8 off). No single feature is the cause: turning any one off saves 0–2.5 ms, and they add up to
the whole. The cost is the base work many features do on every pixel, including pixels where they show nothing,
and on every layer drawn close to the eye in a fight.

**A second, separate cost: his full stack has a processor floor of about 8 ms a frame** (it stays at tiny
resolution with every shader off), against about 3 ms for Brutal Doom 22 + XMVE alone. At 72 fps the whole frame
must fit in 13.9 ms, so both have to come down: THE FIELD first (Stage A), the floor second (Stage B5).

## 2. The numbers

All "ms" are the average time of a frame over 2-second windows (lower is better; 13.9 ms = 72 fps, 16.7 ms = 60 fps).

| Test (same fight, same run, back to back) | ms a frame | fps | Source |
|---|---|---|---|
| Headset size, late in the fight, lighting on | 21.7 | 46 | feat1 X13 |
| Headset size, late in the fight, lighting off (`rstl_field 0`) | **12.4** | 81 | feat1 X13 |
| Headset size, mid fight, lighting on (engine bench: 14.5 ms of 19 waiting for the card) | 20.8–23.9 | 42–48 | bench1 B5, B7 |
| Headset size, mid fight, lighting off (engine bench: 1.9 ms waiting for the card) | **10.7** | 94 | bench1 B6 |
| Headset size, **out of combat** (E1M1 start, nobody fighting), on / off, three rounds | 9.0–9.5 / 5.8 | 105–111 / 172 | calm C1–C3 |
| Headset size, early in a fight (about 1,200 things), on / off | 11.6 / 8.7 | 86 / 115 | vrpix V1, V2 |
| Headset size, the fight **frozen** (`freeze`: nothing moves, nothing new), on / off, twice | 10.8–11.1 / 8.1–8.5 | 91 / 120 | frz_full Z1f–g, Z2f–g |
| **E1M3** (Toxin Refinery, 433 monsters, ~2,000–2,300 things), headset size, live fight, three rounds: on / off | 13.3–18.5 / 11.4–16.0 | 54–75 / 62–88 | e1m3 M1–M3 |
| Same frozen scene, **every custom shader off** (`+gl_customshader 0`, every mod's) | 8.3–8.9 | 115 | frz_noshader Z1f, Z2f |
| Same frozen scene, both eyes at tiny size, no shaders (the processor floor) | 8.0–8.2 | 123 | frz_noshader Z1e, Z2e |
| Flat, his window size, fight, on / off | 10.1 / 9.2 | 99 / 109 | bench1 B1, B2 |
| Both eyes at tiny size (pixels taken out of the picture) | 8.9 | 112 | bench1 B4 |

What each lighting feature costs on its own, turned off for 6 s between two "on" stretches (headset size, fight):

| Off | Saves | | Off | Saves |
|---|---|---|---|---|
| Shadows (`rstl_shadow`) | ~2.5 ms | | Ledges (`rstl_gdledge`) | ~1.9 ms |
| Lit Pixel Glow (`rstl_pixglow`) | ~1.4 ms | | Line glow (`rstl_lineglow`) | ~1.7 ms |
| Room light (`rstl_room`) | ~1.5 ms | | Blend Room Colors (`rstl_blend`) | ~1.0 ms |
| Moving lights (`rstl_dyn`) | ~0.9 ms | | Smoke (`rstl_smoke`) | ~0.5 ms |
| Things cast shadows, flashlight, floor edges, relief | under the noise | | **All of it (`rstl_field 0`)** | **~9.3 ms** |

The same, by group, three rounds in one live fight at headset size (feat2; rounds 2 and 3, round 1 was noise):

| Off | Saves |
|---|---|
| The decorations together (ledges, line glow, blend, lit-pixel glow, room light, floor edges, relief) | 1–2 ms |
| The fight lights together (shadows, moving lights, smoke, flashlight) | 0–1 ms |
| Both groups | 1–2 ms |
| Everything (`rstl_field 0`) | **4–4.5 ms** |

**On the heavier map (E1M3) the lighting cost less (2.3–3.6 ms) and the rest of the frame more (11–16 ms with the
lighting off):** with 300+ monsters awake the processor side weighs as much as the lighting. Both stages matter.

So the **core** left when both groups are off (lamp and sky light, room glow, darkness, and the things' shader with
its ~33 reads on every sprite pixel) is the biggest piece: 2.5–4 ms. The lighting's total fight cost differed between
runs (4–4.5 ms here, 9–13 ms in bench1 and feat1) with how much of the fight was on screen; the split by group held.

The single-feature numbers are rough (±1 ms: the fight keeps changing; flashlight and relief read *slower* when
off, which is the fight drifting, not a real cost), but they add up to about the whole (~11.5 ms over eight
features).

**Why the cost swings from 3 to 13 ms.** The lighting cost 9–13 ms in the two runs that measured it mid-to-late in a
heavy fight (bench1, feat1), 4–4.5 ms in a lighter one (feat2), 0.5–3 ms early in a fight (vrpix), and only 2.7–4 ms
on the same fight frozen. So the big part comes while the fight is live: blasts, flashes, fresh blood and smoke
drawn over each other close to the eye, each layer running the full shader. **Far sprites are not it**: hiding
every sprite beyond 250 units (`gl_sprite_distance_cull 250`, test only) left the lighting's cost the same
(frz_sprites). What is left is walls and floors, and what is drawn close to the eye: muzzle flashes, blood spray and
smoke right in front of the gun, which are large, mostly empty and often full-bright. That is what A1 and A2 go
at, but their size must be measured, not assumed.

**Lighting off is the same as no shaders at all**: the other mods' material shaders (tier looks and the rest) cost
nothing measurable. So THE FIELD is the whole shader bill.

**The processor floor, split** (frozen fight, both eyes at tiny size so the card does almost nothing; two rounds each):

| Load | Floor, ms a frame | Things in the level |
|---|---|---|
| Brutal Doom 22 + XMVE only | 2.4 | ~1,830 |
| + the third-party packs (LegenDoom, Legion of Bones, SpawnAdjuster, GunBonsai, the small environment packs, RegenShield) | 2.7–2.9 | ~1,600–1,850 |
| Brutal Doom + the 24 RSQ mods that are not lighting or tiers (with GunBonsai) | **6.6–6.8** | ~900 |
| The full stack | 7.6–8.1 | ~1,350–1,800 |

| Brutal Doom + Score, VisualRewards, Miniboss, SlowMo, PlayLog, Wheel | 3.2 | ~1,990 |
| Brutal Doom + Melee, Optimization, Saber, ShieldSaw, TacticalRig, Whip, Ballistics | **4.3–4.4** | ~690 |
| Brutal Doom + Optimization, Ballistics, Saber | **3.9–4.0** | ~670 |
| Brutal Doom + Melee, ShieldSaw, TacticalRig, Whip | 2.9 | ~1,820 |
| Brutal Doom + the weapons and hands mods (DistanceGrab, Droplets, FXLab Guns/Hits, Grapple, Graveyard, Grenade, GunBonsai + GunBonsaiVR, GunCards, LaserSight) | 3.6–3.7 | ~1,870 |
| Brutal Doom + Optimization alone / + Saber alone / + Optimization and Ballistics | 2.7 / 2.55 / 2.9 | ~610 / ~1,820 / ~640 |

**So the 24 non-lighting RSQ mods add about 4.3 ms to every frame, even with the world frozen** (and with fewer
things, since RSQ Optimization clears gore). The lighting and tier packs add about 1 ms more; the third-party packs
about 0.4 ms. It is work done every frame (overlays, HUD, per-frame handlers, sprite setup), not monster thinking.
**No single mod is the culprit**: one at a time each adds 0.15–0.5 ms, but Optimization, Ballistics and Saber
*together* add 1.5 ms, more than the sum, and the 24 together add ~4.3 ms, about 0.18 ms a mod. **The number of
handlers is not the cause**: the series has about 175 event handlers (56 per-frame overrides, 37 on-spawn hooks), so
that was tested with a throwaway pack of 175 *empty* handlers (also with empty per-frame and per-spawn overrides) on
Brutal Doom alone: 2.38 ms, no cost at all. So it is real work, spread thinly over many mods, and partly mods acting
on each other's things. The largest group share sits in **Optimization, Ballistics and Saber**: +1.5 ms over Brutal Doom even though Optimization
leaves ~1,150 fewer things in the level (worth ~1.4 ms by the slope below), so their own per-frame work is nearer
3 ms. Melee, ShieldSaw, TacticalRig and Whip together add ~0.5 ms; Score, VisualRewards, Miniboss, SlowMo, PlayLog
and Wheel ~0.8 ms.

**Each mod's own on/off switch does not remove it.** On a calm scene (fight over, nothing firing), turning each of 16
RSQ mods off and on again moved the floor by at most 0.4 ms (Miniboss −0.4, Texture Lights −0.35, Grenade −0.3,
Tactical Rig −0.2, the rest nothing). So the floor is the cost of the mods being *loaded*, not of their features: code
that runs every frame before it checks its switch, handlers called every frame, HUD and overlay drawing.

**Every 1,000 things in the level cost about 1.2 ms a frame on the processor, even with nothing moving** (a frozen run
where things piled from 1,300 to 31,500 and the frame went from 9 to 44 ms, in a straight line). So whatever keeps the
count of bodies, gore, casings and helper things down pays back directly. A census of the things in a fight: RSQ adds
three helpers to every monster (Score's `RS_ScoreCritController` and `RS_ScoreCritBrain`, Monsters' `RS_BDKit`),
which stay on the corpse; RSTL adds 44 `RSTL_Bar` things.

**Other measurements of the rest of the frame:**
- Brutal Doom 22 + XMVE alone, same live fight: **2.7 ms flat, about 4 ms at headset size** (stk_bdonly), with even
  more things in the level.
- Game thinking (every monster, body, script) is about **1.5 ms a game tic** (`profilethinkers`), about 0.5 ms a
  frame. The lighting's own scripts: 0.1 ms a tic on average, spikes of 2–3 ms every couple of seconds (`rstl_debug`).
- LegenDoom 3.0 out: **no measurable gain** in a repeat with the frozen protocol (nold_frz against half_full); the
  first run's ~1.5 ms was noise. Its known cost is spawn churn in fights with legendary monsters, which these
  staged fights did not have.
- The 12 BDXMTiers packs and RSQ Monsters out: no gain (their per-frame cost is not the problem; startup is).
- `gl_pipeline_depth 2`: no measurable change.
- Drawing the second eye on the processor: about 0.5 ms. The processor's sprite work: 1.3–2.1 ms both eyes (bench).

## 3. The plan, ranked

### Stage A. THE FIELD, no picture change (do first; the lighting lane's files)

Every item here gives the identical picture. Each is proved by a pixel compare on the rig (before and after the
same frame) and then a timing on the PC rig. Counts are the shader helper's (`file:line` in
`OPTIMIZATION_FINDINGS_SHADERS.md`, beside this file); "reads" means texture reads a pixel.

| # | Change | Expected gain | Effort |
|---|---|---|---|
| A1 | **Sprites and model skins stop at an empty texel.** Today the whole thing shader (~33 reads, 50–130 in smoke) runs on every transparent pixel of every sprite, and the engine throws the pixel away afterwards. Sprites are often half empty, and BD fights stack 3–30 of them. | Likely the largest single item in fights, because it is the part that grows with the layers of gore and blasts. Size not measured yet: the first timing after it is built settles it. | 1 h |
| A2 | **Full-bright sprites skip the light** (fire, blasts, flares, plasma, lamps): the engine clamps their light to full, so the 26 reads of room and lamp light change nothing. | 1–2 ms in fights with blasts | 1 h |
| A3 | **The marker is read twice in the world shaders**, and the second read wipes the caches, so in every Wireframe World look all moving-light and shadow work is done twice. A bug, no picture change. | Large in Wireframe looks, none in others | 0.5 h |
| A4 | **Read each setting once a pixel** (some are fetched 4–5 times today). | wall ~91 → ~80 reads | 2 h |
| A5–A9 | Blend Room Colors reads each sector's palette once (26 → 14); same trick for floor glow (16 → 10); Lit Pixel Glow skips the texture where the brightmap is black (24 → 12); Ledges skip the ceiling read where the floor already says "wall"; the nearest corner worked out once. | wall ~80 → ~62, floor ~76 → ~61 | 3 h |
| A10–A17 | Smaller: darkness reuses the room light it just read; smoke reads the sun only after a cloud is hit; one bounding test for the shadow casters, for the sun shafts' windows, for bullet marks; two `pow` calls made plain multiplies. | 0.5–2 ms in fights and in sun | 5 h, some need the painter |

**What Stage A can buy, honestly:** with the lighting fully off, a live fight at headset size still took 10.7–14.6 ms
in these runs (about 70–90 fps). If Stage A takes 40–50% of the lighting's cost away (an estimate from the read
counts, to be checked by timing after each step), a heavy fight lands around 14.5–19 ms (53–69 fps) instead of
21–24. **72 steady also needs the processor floor down (B5).** Both are needed; neither alone gets there.

### Stage B. The processor, no picture change

| # | Change | Expected gain | Effort |
|---|---|---|---|
| B1 | Texture Lights' "Lamps That Are Things" scan: remember each class's answer (today: up to 22 string tests per class per actor, every 2 s, over every body). | Removes a 2–3 ms spike every 2 s that grows through a map | 0.5 h |
| B2 | Tier Colors pass: keep a list of live tiered monsters instead of walking every actor every second. | 0.3–1.5 ms spike once a second | 0.5 h |
| B3 | RS_BDArt (only matters above the Common tier): skip angle work on one-rotation frames, cache the color, a Map for the watch list; stop watching a body's kit once it is dead and still. | 0.5–3 ms a tic late in a map, above Common | 2 h |
| B4 | Warm the tier painted frames at map start (they are freed at every map start and loaded mid-fight). | Removes 1–5 ms hitches the first time each color fights | 3 h, needs a rig proof |
| B5 | **Shrink the ~4.3 ms RSQ processor floor.** Measured today: it is spread over the 24 non-lighting mods (0.15–0.5 ms each alone, more together), it is not the handler count (tested), and the mods' own switches do not remove it. Next step: a timing build that wraps each mod's per-frame and per-spawn handlers with a clock and prints the top 10 (a test-only change to a copy, never shipped), then fix the top few. Weapons and hands (~1.2 ms) and Optimization + Ballistics + Saber (~1.5 ms together) first. | Up to ~4–5 ms a frame, the second-largest prize after THE FIELD | 1–2 h of rig runs, then fixes |
| B6 | **Take the helpers off the dead**: Score's two crit things and Monsters' kit stay on every corpse (three things per monster killed). Remove or park them at death, and bring them back on a raise. | Up to about 1 ms a frame per 300 dead monsters (an upper bound from the 1.2 ms per 1,000 things slope, which was measured with things that may be drawn; invisible helpers cost less). Measure before building. | 2 h, both Score and Monsters, rig proof for raises |

### Stage C. Changes the owner decides (look or load order may change)

| # | Change | What changes | Gain |
|---|---|---|---|
| C1 | **Swap LegenDoom 3.0 for RSQ Miniboss's LegenDoom Lite** (the 11-27 decision #71, still open). | Possibly the legendary effects' look | Nothing measurable in ordinary fights today; up to 250 spawns a second in legendary fights (11-27 rig). Low priority. |
| C2 | No shadow walk for a light at the eye (helmet flashlight, your own muzzle flash): from the eye the shadow is almost all hidden behind what casts it. | Thin slivers of shadow beside pillar edges up close | Part of the ~2.5 ms shadows cost |
| C3 | Fewer shadow steps (40 → 24), or end the walk where the light is too faint to see. | Possible: a long ray that runs out of steps counts as lit | Up to 40% of the shadow cost |
| C4 | Sprites lit once per sprite, not once per pixel, past some distance (a far sprite is a few pixels anyway). | A far sprite's light becomes flat across it | Large in big fights; needs a before-and-after |
| C5 | Brutal Doom's own effect caps (`bd_lowgraphicsmode`, janitor, voxel decorations). | Yes, each removes something | Not proposed; listed so they are not forgotten |

### Stage D. Notes for his own engine (no engine work here; for later)

- The OpenVR path rebuilds the whole scene for each eye (BSP, sprites, draw lists, draw calls). One shared list
  would halve that processor work.
- Nothing is batched, and every material change rebinds 12 textures (4 + THE FIELD's 8 canvases). Binding the 8
  canvases once per frame would remove most of that.
- Every custom shader is compiled with `discard`, even on solid walls, which costs early depth tests on NVIDIA.
- Sprites are all drawn in the translucent pass with no depth writes, so empty texels never get rejected early:
  that is why A1 can matter.

## 4. What I recommend doing first

1. **A1, A2, A3** (about 2.5 hours, no picture change), then time the same fight on the rig. A1 and A2 go at the part
   that only shows in live fights; A3 is a plain bug.
2. **B5's timing build** (a test-only copy of the RSQ mods with a clock around each handler, run on the rig, never
   shipped): it names the handlers that make the ~4.3 ms floor and decides Stage B's order.
3. **A4–A9** and **B1, B2, B6**, time again.
4. Show the owner **C2** side by side; C1 (LegenDoom Lite) only if legendary fights still dip.
5. Only then look at C3–C4 if the headset still dips below 72.

Files needed by A and B, to hold the lighting lane off them while this runs: `TextureLights/tools/field/field.glsl`,
`torch.glsl`, `dark.glsl`, `TextureLights/tools/field/build_field.py`, `build_things.py`,
`TextureLights/zscript/rstl/things.zs`, `frames.zs` (A/B1–2); `Monsters/zscript/monsters/RS_BDArt.zs`,
`RS_BDTier.zs` (B3–4, B6); Score's crit controller (B6). Work on a branch from `field-experimental`.

## 5. How it was measured (so it can be repeated)

- **The rig**: `E:\DOOMWork\_tools\claude_bridge_UZDXREMA\work\optlane\` on his PC. `run_opt.py` starts his
  QuestZDoom 17.3 (`E:\DOOMWork\qzdoom-17-3-Windows-64bit\qzdoom.exe`) on its own hidden Windows desktop with
  `-nosound -nomusic`, on a copy of his `qzdoom.ini` in `%TEMP%`, with his rotation folder's files read-only (minus
  `RSQ_Controls.pk3`, the music WAD and the cheat menu), and the map WAD and doom.wad from his `DooM VR` folder.
  Runs are queued through his Claude bridge (`python` action). One engine at a time (the shared engine lock).
- **The timer**: `OPTB_Timer.pk3`, a 40-line add-on that measures only: in `RenderOverlay` (once a frame, after both
  eyes) it keeps each frame's time and every 2 s prints the frames, average, median, 95th percentile and slowest
  frame, and how many things, monsters and missiles exist. `bench` (the engine's) gave the breakdown of one frame.
- **Limits**: no headset. `vr_mode 3` draws both eyes the way the OpenVR path does (two full passes), but without
  SteamVR's compositor and frame pacing; SteamVR was running on the PC during the runs (its home scene shares the
  card), which adds noise. The fights are staged with summons and differ run to run by ±2 ms, so only back-to-back
  comparisons inside one run are trusted. Load order: his of this morning's log (2026-12-19 07:38).
- **The runs** (logs in `work\optlane\runs\`, one `run_<name>_<time>.stdout.txt` each): smoke, fight2, vrpix,
  cpu1 (`profilethinkers`, `rstl_debug`, `rsq_mon_art_debug`, `gl_pipeline_depth`), bench1 (engine `bench`
  snapshots, in `runs\benchmarks.txt`), stk_* (whole-stack variants), feat1/feat2 (features one by one and by group),
  frz_* (frozen scenes), e1m3, half_* / rsq_g* / one_* (splitting the processor floor), switches2 (each mod's switch),
  census (things by class), hcost_* (175 empty handlers). Plans: `plan_<name>.json` beside `run_opt.py`.
- **Test-only packs** (never in his rotation): `OPTB_Timer.pk3` / `OPTB_Timer2.pk3` (the timer, and a census of
  things by class with `optb_census 1`), `HCOST_plain.pk3` / `HCOST_hooked.pk3` (175 empty handlers).
- **His own Frame Rate Test** (`rstl_bench 1`) and **PlayLog** (`rsqpl_on 1`, then `RSQLOG ... FPS` lines) can
  confirm any of this in the headset.

## 6. Decisions for the owner

1. **Start Stage A1–A3?** (sprites stop at empty pixels, full-bright sprites skip the light, the doubled marker read.
   No picture change; about 2.5 hours; then a timing on the rig.) Recommended: yes.
2. **Build B5's timing copy?** (a test-only copy of the RSQ mods with a clock around each handler, to name what makes
   the ~4.3 ms floor; never shipped, never in the rotation folder.) Recommended: yes.
3. **LegenDoom 3.0 → RSQ Miniboss's LegenDoom Lite (C1)?** Load order only; the legendary effects may look different.
   It showed no gain in ordinary fights today, so this can wait.
4. **Your headset's refresh rate** (72, 80, 90, 120?): the target frame time depends on it, and it is still not
   written down anywhere.

## 7. Built after the owner's yes (2026-12-19, from 11:07)

**Now on branch `optimization-fixes-b34`** (pushed): the lighting lane shipped builds 32–34 while this was being built, so every
fix below was moved onto build 34 (two overlaps merged by hand, keeping build 34's changes; shaders regenerated). The
older branch `optimization-fixes` is build 31 and is kept only as a record. None of it is in his rotation folder yet. Test packs are in
`E:\DOOMWork\_tools\claude_bridge_UZDXREMA\work\optlane\` (`OPT*_RSQ_GlowInTheDark_FIELD_EXPERIMENTAL.pk3`: his rotation pack
with only the changed files swapped).

| Item | What | Status |
|---|---|---|
| A3 | One `RF_Begin()` per world pixel (the second one wiped the caches: Wireframe looks did moving lights, shadows and the lamp field twice) | built; the old generator reproduces his rotation's shaders byte for byte, the new one changes exactly one line in each of the 10 world shaders |
| A1 | Sprites and skins return at a pixel the engine's own alpha test throws away (`main.fp:878`; nothing in the field changes `Base.a`) | built |
| A2 | Sprites at full light (engine conditions repeated exactly: no light level, no fog, no glow map, vColor full) skip `RF_All` when Darkness is off; dust and smoke still run | built (not in the skins' program: there the light tints the skin) |
| A4 | `RF_Cut` and `RF_Power`'s switches read once a pixel | built |
| A5, A6 | Blend Room Colors and floor glow read each sector's palette once | built |
| A7 | Lit Pixel Glow reads the texture only where the brightmap is lit | built |
| A11a | Smoke reads the sun only after a cloud is hit | built (not yet in a timed pack) |
| B1 | Lamps That Are Things keeps each class's answer | built and **measured**: lighting scripts 0.10–0.15 → 0.04–0.05 ms a tic, worst tic 1.5–3.0 → 0.23–0.77 ms, same 106 lamps |
| C2 | Shadows skip the light that sits in the player's own face (within 64 units of the eye) behind a switch, `rstl_eyeshadow`, default on = today's look | built; before/after pictures still to be shown to the owner before the default can change |
| B2 | Door Numbers and Tier Colors walk one live monster list (kept from spawns, walked afresh every 30 s) instead of every thing in the map once a second each | built on build 34 (`frames.zs`, `field.zs`), being timed |
| Tiers | `build_tiers.py` rebuilt with A1–A7 (25 packs, 12 tier shaders) | built; his rotation's TierLights pack is an older build than the repo's |

**Measured, A1–A3 only** (headset size, same staged fight, unpatched against patched, two runs each where finished):
frozen fight 14.6–14.8 ms → 11.8–13.7 ms; quiet start 12.7 → 12.1–12.3 ms; live fight rounds too noisy to call
(unpatched 12.1–16.0, patched 12.2–15.9). 
**Fair A/B, full set (A1–A7 + B1) on build 31**, with one fixed Glow In The Dark look and a fixed random seed (the
earlier runs drew a random look each run, which made them unfair): quiet scene 12.15 → 11.00 ms; live fights within
±0.5 ms (the rig's noise); frozen fight about the same. So the shader items give about 1 ms on a quiet scene and do not
yet move the fight number. The fight cost is mostly in shadows and the processor floor (C2, B5).
The build-34 packs (`orig34_` unpatched, `OPT6_` everything above) are queued for the same test and a stress test
(an army of imps, cacodemons, knights and barons, god mode, no firing).

Skipped on purpose: A8 (ledges skip the ceiling read): the floor and ceiling pictures are painted on different passes,
so for a frame or two after a map loads they can disagree, and the picture would not be strictly identical.

## 8. Owner's decisions, 2026-12-19 13:00 (the plan from here)

1. **Shadows leave the normal set.** They stay as a high-end, experimental, not recommended feature (owner: "I'm
   willing to walk away from shadows, leave it as a high end experimental and not recommended feature"). This outranks
   "new features default on" for this one feature. The new lane makes that change.
2. **The processor floor is attacked by structure, not features.** The costliest RSQ mods, named by the profiler and
   not all 28, are redesigned: shared live lists instead of whole-map walks, event-driven instead of polling, answers
   cached per class, periodic work spread over tics, UI code that only draws, helpers taken off the dead. Built
   against the engine's real costs (`RSQ_EngineSurvey`), as Glow In The Dark was. A new **structure lane** takes this
   on: `design/STRUCTURE_LANE_HANDOFF.md` and `design/STRUCTURE_LANE_STARTING_PROMPT.txt`.
3. **Long term (2026-12-20): every RSQ mod is rebuilt against the engine teardown** (`RSQ_EngineSurvey`) once the
   measuring is done, costliest first: same features and look, new insides, one mod at a time, each timed against the
   old one (frame time and startup), the old one kept until the new one matches and is faster.
