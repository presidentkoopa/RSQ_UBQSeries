# Where the RSQ mods' processor time goes: profile, 2026-12-20

Run: `run_prof3_20261220-141122.stdout.txt` (lines "OPTB PROF"). Every event handler, Tick and DoEffect in the 28 RSQ
pk3s (636 in all) was wrapped in a clock (`tools/prof_transform3.py`). Full rotation; Maps of Chaos E1M1; flat
1920×1080 (so the graphics card isn't the limit, about 86 fps); three fights of eight monsters each, then calm. Numbers
are **milliseconds of work per second**, averaged over 25 two-second reports in fights and 5 in calm.

**To read them:**
- **Per frame, HUD code (UI):** divide by the frame rate. At 72 fps, 72 ms/s is 1 ms a frame.
- **Per tic, game code (PLAY):** divide by 35. Per tic is the cost of the frame a tic lands on.
- **Clock overhead:** the clock adds a little to each call, so totals run slightly high. The order of the list holds.

## Totals

| | Fight | Calm |
|---|---|---|
| HUD drawing and UI ticks (UI) | **92 ms/s ≈ 1.07 ms a frame** | 83 ms/s |
| Game-side handlers (PLAY) | **62 ms/s ≈ 1.8 ms a tic** (≈ 0.9 ms a frame at 72 fps) | 58 ms/s |
| of PLAY: RSQ actors' Tick + DoEffect (corpse helpers included) | 3.9 ms/s (small) | 2.1 ms/s |

So **the RSQ scripts account for about 2 ms of the ~4.3 ms floor.** The rest is not in script: it is most likely the
engine's own work on the extra things the mods put in the world (effect actors, inventory, sprites). That share
is for the census and actor-count work, not the profiler.

**Helpers on corpses are not a big cost.** Every Tick and DoEffect together is 3.9 ms/s.

## By mod, in fights (ms/s, top entries)

| Mod | ms/s | Mostly |
|---|---|---|
| RSQ_Score | 27.4 | `RS_ScoreHUD.RenderOverlay` 27.3 |
| RSQ_FnF_FIELD_EXPERIMENTAL | 25.1 | `RSQFF_Meter.RenderOverlay` 22.5, `RSQFF_Shown.WorldTick` 2.6 |
| RSQ_SlowMo | 15.9 | `RSQSM_Countdown.RenderOverlay` 13.5, `RSQSM_Clock.WorldTick` 2.3 |
| RSQ_Miniboss | 12.8 | its meter's RenderOverlay 10.5, `RSQMB_Handler.WorldTick` 1.4, `champion_LDoomDelayer.Tick` 1.3 (4,150 calls/s) |
| RSQ_GunBonsaiVR | 10.8 | `RSQGB_LDHud` RenderOverlay 4.2 + UiTick 3.3, `RSQUI_Handler.RenderOverlay` 3.3 |
| RSQ_GlowInTheDark (THE FIELD) | 8.8 | three WorldTicks 2.5 + 1.9 + 1.4, UiTick 2.2 |
| RSQ_Optimization | 5.4 | `RSQGO_Manager.WorldTick` 4.4 (2.0 in calm) |
| RSQ_GunCards | 4.4 | a WorldTick, 4.4 every tic, fight or calm |
| RSQ_VisualRewards | 4.4 | banners RenderOverlay 1.5 (10.3 in calm), `RSQTHP_DnDriver.Tick` 1.3 |
| RSQ_LaserSight | 1.4 (4.4 in calm) | `RSQLS_Sight.WorldTick` |
| RSQ_TacticalRig, Melee, DistanceGrab, Ballistics, Droplets, Wheel, … | ≤ 2.5 each | WorldTicks around 1 ms/s each |

**Besides the top 20 listed each report, the long tail of about 600 handlers adds about 30 ms/s of PLAY.** Every
handler has a small cost, and there are hundreds.

## What it says

1. **The single biggest cost is five HUDs drawing every frame:** Score, Fight-or-Flight's meter, SlowMo's countdown,
   Miniboss's meter and Gun Bonsai's HUD. Together about **80 ms/s ≈ 0.9–1.1 ms a frame**.

   **Once a frame, not once per eye.** The headset-size run (`run_prof3_vr_20261220-161545`, `vr_mode 3`) gives two
   checks:
   - RenderOverlay's calls a second equal the frame rate: 70 calls/s at 70 fps. Score's HUD costs 22–23 ms/s there,
     about 0.32 ms a frame, the same as flat.
   - The engine source agrees: `EventManager::RenderOverlay` is called from `DBaseStatusBar::DrawTopStuff`
     (`shared_sbar.cpp:1234`), which `D_Display` calls once a frame (`d_main.cpp:1103-1110`), outside the per-eye scene
     loop.
2. **Why, from the code** (Score's `hud.zs`, the biggest). Every frame, RenderOverlay does all of this:
   - looks up a dozen CVars by name (`CVar.GetCVar(name, player)`);
   - finds its inventory item by name and its handler by name;
   - looks up fonts and font colors by name;
   - formats strings;
   - asks three other mods' services for their layout by string (`RSSC_Lookup.Find("RSQSM_Service")`,
     `GetIntUI("countdown.bottom")`, …). Those services work out their own layout to answer, and Gun Bonsai's gauges
     are asked the same way.

   The HUDs are chained together through per-frame string calls. None of it changes more than once a tic, and most of
   it only when a setting changes.
3. **The fix pattern:** work out layout, CVars, lookups and cross-mod positions once a tic (or when a setting
   changes) and keep them in fields. RenderOverlay only draws from those fields, with per-frame fades kept per frame.
   That is the same look, worth most of that ~1 ms a frame.
4. **Game-side work is spread thin:** a few always-on WorldTicks (GunCards 4.4, Optimization 2–4.4, LaserSight up to
   4.4, THE FIELD about 6 across three handlers, SlowMo 2.3). Most cost something every tic whether anything changed
   or not. They are next after the HUDs.
5. **Helpers on corpses and handler counts are not where the time goes.** Both are now measured.

## Rebuild order this gives (for the long-term rebuild against the engine teardown)

1. Score HUD, Fight-or-Flight meter, SlowMo countdown, Miniboss meter, Gun Bonsai HUD: **one shared HUD layout
   service**, computed once a tic, instead of five HUDs asking each other every frame.
2. The always-on WorldTicks: GunCards, Optimization's manager, LaserSight, THE FIELD's three, SlowMo's clock,
   TacticalRig.
3. The long tail: fold the hundreds of small handlers into fewer, event-driven ones as each mod is rebuilt.
