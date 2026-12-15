# Dynamic lights audit (2026-12-14)

Every dynamic light the RSQ series and BD22 VR Reloaded make, per mod, ranked by likely cost. Cost here is roughly
(how many can be alive in a big fight) x (radius; the engine lights a sphere of 2x the radius it is given) x (how often
it is re-attached or moves: a moving or re-sized light re-links every surface it touches that tic). Brutal Doom's own
GLDEFS lights are not ours and are not listed.

"Fake" = what RSQ Glow In The Dark's **Fake Lights** (`rsqgd_fake_lights`, default Off) does with it: no light;
an additive full-bright halo in the light's colour sized to its radius, plus a flat glow circle on the floor under a light
near the floor; flicker and pulse carried by alpha (tools/core/fakelight_template.zs, stamped per mod by
tools/core/stamp.py; each mod asks GITD's `RSQGD_Service` "lights.fake" by name). Off: every light below is made exactly
as before.

## Ranked

| # | Mod | Light (id / class) | What it lights | Alive at once (big fight) | Radius | Moves / flickers | Fake Lights |
|---|-----|--------------------|----------------|---------------------------|--------|------------------|-------------|
| 1 | BD22 VR | `rsqflash` on `RSQ_Flash` (rsq/flash.zs) | muzzle flash, per gun | 1 per hand per tic while firing, 2-4 tics each: 2-8 near the player on full auto | 160-760 (SSG 760, shotgun 560) | re-made every shot | fake |
| 2 | BD22 VR | `rsqhit` on `RSQ_ImpactLight` (rsq/hit.zs) | bullet impacts on metal, tech, screens, lights, lava | 1 per hit, 2-5 tics: shotgun pellets on metal = 8-20 at once | 40-90 bullets; 400 rockets/grenade launcher; 500-640 BFG | short-lived | fake |
| 3 | Grenade | `RSQGNBlast` (explosions.zs) | every explosion (grenades, barrels, rockets with Grenade's FX) | capped at 8 (`LIGHT_CAP`) | 70-200 x blast scale (160 default) | stepped colour/strength beats | fake |
| 4 | BD22 VR | `rsld_illum` (rsld/g3_fx.zs, Illuminating legendary) | the legendary gun's projectiles | 1 per projectile in flight | rocket 96/144 flicker, plasma 192, BFG 800 | moves every tic | fake |
| 5 | Graveyard | `gy_grave_light` + `gy_gold_core` (gy_Stone.zs) | grave candles | capped at 12 stones (`LIT_MAX`), gold stones 2 lights each | 72 (gold 158 + 79) | re-attached most tics (flicker, fade, heartbeat) | fake (both) |
| 6 | Miniboss | `RSQMB_Tell` (telegraph.zs RedLight) | the Boss's red wind-up warning | 1 per Boss winding up | 300 +/- 80 | re-sized every tic (sine) | fake |
| 7 | Miniboss | `RSQMB_Boost` (boss.zs, bossfight.zs, bigacts.zs) | the miniboss/Boss and, with Boss Effects Light off, each thrall | 1 per group (Light on) or 1 per member | max(64, radius x 3) (~64-400) | static; stays on the corpse | fake |
| 8 | Miniboss | `RSQMB_Trait` (traits.zs Aura) | champion/trait aura at the feet, splitter copies too | 1 per traited miniboss + 1 per live copy | max(48, radius x 2.4), x1.5 pulsing on a flare | re-attached every 2-8 tics | fake |
| 9 | Miniboss | `RSQMB_WP` (telegraph.zs weak points) | each Boss weak point | a few per Boss (off with fewLights) | weak point radius x 5 | static | fake |
| 10 | Miniboss | `RSQMB_LDLGlow` (ldlite.zs, A_AttachLightDef of GLDEFS.ldlite) | LegenDoom Lite legendary monsters | 1 per legendary | 80/100 (Orange 50/140) | flicker / pulse each tic | fake (same colour, sizes, flicker, read off GLDEFS.ldlite) |
| 11 | SlowMo | `RSQSM_DownMark` (down.zs) | DOWN's marked targets | 1 per target (a few) | max(64, radius x 3) | static | fake |
| 12 | Score | `RSScoreRevive` (revive.zs) | the revive fire | 1 per revive (~3 s) | 160, easing out | static, steps out | fake |
| 13 | GlowInTheDark | `RSQGD_Light` (PointLight actors) | lights over the largest liquid pools | `rsqgd_liq_lights` (Quest 0, PCVR 4, up to 16) | 64-256 (Subdued x2) | static | fake (the floor glow only, no halo over the pool) |
| 14 | FlashFlare | `rsqff` on `RSQFF_Burner` (burn.zs) | burning flares, held or thrown | capped at 3 (`rsqff_cap`) | 140 (Subdued 280) | re-sized every 4 tics | fake |
| 15 | FlashFlare | `RSQFF_TorchPool` (PointLight actor; until 2026-12-15 `RSQFF_TorchSpot`, a SpotLight from the hand, this table's most expensive light, plus a DarkDoomZ Fancy spill light 128-384) | the flashlight: one pool where the beam lands | 1 per player with the torch on | 32 up to 96 / 128 / 160 by Beam Quality, grown with the distance (the engine lights 2x: 64-320; the old spot lit 896-1792 round the hand) | follows the beam, but only re-linked when it moves sideways 1.5+ units or its size steps by 6+ (a still hand: none); brightness changes freely; out when the beam meets nothing; no shadow map | **kept real** (it is the tool: a halo cannot light a dark room; one light no bigger than a Soft Light flare's) |
| 16 | Score | `RSQSC_Life` (lifecrate.zs) | the life crate | 1 per crate | 96 | static | fake |
| 17 | QuestSaber | `UBQS` on `UBQS_Light` / thrown saber | blade glow (`ubqs_lights` 1-3 per blade), hit/block/clash flash, a thrown saber | 2 blades x up to 3 + 1-2 flashes | ~26 + blade length x 0.85 (~100) | moves every tic with the hand | fake |
| 18 | BD22 VR | `rsld_illum_idle` (rsld/g3_core.zs) | idle glow on the player holding an Illuminating gun | 1 per player | 120/180 pulse | follows the player | fake (halo hidden near the view; the floor glow stays) |
| 19 | LaserSight | `RSQLS` on the dot | the laser dot's light (Glow 2-3) | 1 per hand | 6-160 by distance | every tic the dot moves | fake |
| 20 | GlowInTheDark | `RSQGDItem` | the most important items | `rsqgd_item_lights` (Quest 0, PCVR 6) | 48 (Subdued 96) | static | fake |
| 21 | Monsters | `RSTravelBeam` (chshared/RS_TravelBeam.zs) | a travelling rail beam | 1 per beam in flight | 48 | moves every tic | fake |
| 22 | Wheel | `wrcard` on `WR_CardLight` | the hovered card | 1 while the wheel is open | 44 (`wr_light_size`) | re-attached every tic | fake |
| 23 | GunCards | `RSQGC` on `RSQGC_GlowSpot` | the card at the wrist | 1 per hand | 24 | follows the hand | fake |
| 24 | TacticalRig | `rsqtr_ember`, `rsqtr_zippo`, `rsqtr_flick`, `rsqtr_cue` (cig.zs) | cigarette ember, zippo flame, flicked butt, cue | 1-3 | 2-10 | pulse / random flicker | fake |

## No dynamic lights (checked)

- **VisualRewards**: kill-reward bits, HP bars, damage numbers, banners: sprites only.
- **QuestSaber lightning** (`UBQS_LightningBeam`): an additive sprite, no light.
- **Melee, ShieldSaw, Whip, Grapple, DistanceGrab, PlayLog, Controls (code), GunBonsaiOffhandVR**: none.
- **Gore / RSQ_Optimization**: none of its own (GLDEFS.residue is materials only; BD's decorations keep BD's lights).
- **GLDEFS object/frame lights**: none in the series. GLDEFS.ldlite's lights are only attached by code (row 12).
  TacticalRig, QuestSaber, SlowMo and GlowInTheDark GLDEFS hold brightmaps, a shader and the glow list only.

## Not changed (listed)

- **FlashFlare's beam** (row 15): kept a real light with Fake Lights on. Since 2026-12-15 it is one small point light
  where the beam lands (FlashFlare torch.zs PlacePool), not a spot light from the hand: the engine links and lights a
  spot's whole sphere like a point light's (a_dynlight.cpp UpdateLocation, radius = 2 x intensity; the cone only darkens
  pixels in the shader), so the old 896-1792 sphere re-linked round the hand every tic. The DarkDoomZ spill light is gone.
  A halo cannot do the flashlight's job, and the owner turned the sprite-only hotspot down on 11-05.
- **GLDEFS-attached actor lights** cannot be skipped per cvar at run time on QZD 17.3: the engine re-attaches a class's
  GLDEFS associations on every state change (a_dynlight.cpp SetDynamicLights), there is no actor flag that turns them off,
  and A_RemoveLight only removes lights attached by name. The series has none of its own; BD's stay.
- **The Tutorial map** (Controls/maps/RSQCLASS.wad, tools/classroom): placed PointLight things (9800), a handful, 48-224.
- **Weapon sets** (separate products, not in the BD load order): WoS_Reloaded (GLDEFS.wos, 8 object lights; charge.zs
  `rsqwscharge`; rsq/hit.zs and rsq/flash.zs as in BD22 VR), GNRC_Reloaded (rsq/hit.zs, rsq/flash.zs), VanillaPlus
  (projectiles.zs `flame`, `burn`, `hit`). Same helper would fit them; not done in this pass.
- BD22 VR's rsq/hit.zs and rsq/flash.zs say GENERATED by tools/bd22_plus.py, which is not in either repo: the one-line
  change in each was made by hand and must be carried if that generator comes back.
