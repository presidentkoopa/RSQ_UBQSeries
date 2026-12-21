# Flash and Flare (folder `FlashFlare`): code read

Read at commit `ce4990fd7327ddd8bf6c271abfaea374e68d5136` (branch `structure-lane`), 2026-12-21. Read only: nothing was built, run or changed. Files without a folder are in `FlashFlare/zscript/rsqff/`.

## The short version, for the owner

**What it costs today.** 0.3 to 0.5% of the game's logic time. The light itself is now the lighting mod's: the beam is worked out for each pixel there, and this mod only says where it is. Without the lighting mod it makes one small light where the beam lands, which is the cheap way too.

**So this is a small mod in good shape.** What can still be won:

1. **The beam told as numbers, not as text.** Every tic the flashlight is on, 15 to 18 numbers are written out as one line of text, handed to the lighting mod, and read back out of the text.
2. **Things on your chest that never think.** The flare and flashlight that hang there are looked after every tic, with your inventory searched for flares each time.
3. **A flare that lies still should say so once.** It burns with a puff a tic, always, also when nobody can see it.

**Your calls:**

| # | Question | What you gain | What changes for you | My advice |
|---|---|---|---|---|
| 1 | Show Cone and Beam Hotspot (both off by default) use the drawing that turned your voxels gray. Redraw them? | No gray voxels when either is on | A cone and spot with the same colors, made ahead of time in place of being tinted by the engine | Yes, or drop the hotspot |
| 2 | Flares lying out of sight: burn without flame, sparks and smoke? | A puff a tic and sparks for each flare you cannot see | Nothing. The light stays | Yes |

**A thing to fix soon:** the README gives the wrong battery time (section 7).

## 1. What it does for the player

Red flares hang at your chest. Take one, strike it with a flick of the hand or the trigger, and hold it up or throw it: it bounces, lies and burns for a minute, and sets small monsters on fire. Beside it hangs a flashlight, or it sits on your helmet. It runs on a battery you win back by killing in its beam.

There is also a flare gun.

## 2. Features

`FlashFlare/README.md:12-54` has every row for the player.

| # | What | Where | Settings (default) | Your words |
|---|---|---|---|---|
| 1 | Flares: take, light, throw, burn, go out | handler.zs:342-396, handler.zs:485-640, burn.zs:110-220 | Start With 2; Burn 60 s; Light It By either; Soft Light on | "needs to throw like grenade does"; "start with 2"; "why is it so hard to grab a flare or flashlight" |
| 2 | At most three give light at once | handler.zs:401-421 | 3 | |
| 3 | A lit flare sets a monster on fire | fire.zs | Boosted Ignite 25 | |
| 4 | Boxes of flares in levels | handler.zs:812-840 | 2 a map | |
| 5 | Flare gun, with a long shot | gun.zs | none | "can flare gun get an alt fire for double range?" |
| 6 | Flashlight in hand, on the chest or on the helmet | torch.zs:541-600 | Mount: on you (1) | "can we angle the head mounted flashlight down slightly so that shadows are cast?" |
| 7 | The beam: a real cone in the lighting mod, else one light where it lands | torch.zs:600-732, torch.zs:851-906, field.zs:68-78 | Warm White; Quality High | "feels like the light has some weight to it"; "the flashlight beam not lagging with the flashlight mesh" |
| 8 | Show Cone, hotspot, dust | torch.zs:734-824 | off | "if that means we lose the cool cone then so be it" |
| 9 | Battery, dimming, kills charge it | battery.zs:103-222 | 1 minute | "prevent battery from refilling every level" |
| 10 | Battery bar and bulb | meter.zs:104-181 | on | "only needs to be shown when the light is activated"; "ONE BAR" |
| 11 | Stowed flare and flashlight on your chest | stowed.zs:31-77 | on, on | |

Flares are ammo you carry. Battery charge is kept in an item. A flare lying in a map burns on after a load.

## 3. Every setting

| Setting | Kind | Default | Menu row (range) | Read by | Other mods |
|---|---|---|---|---|---|
| `rsqff_on` | nosave bool | true | Flares | stowed.zs:40, handler.zs:89 | TacticalRig |
| `rsqff_radius` | nosave int | 140 | Light Radius (48 to 480) | handler.zs:439, burn.zs:155 | - |
| `rsqff_cap` | nosave int | 3 | Most Lit at Once (1 to 12) | handler.zs:403 | - |
| `rsqff_flicker` | nosave int | 4 | Flicker Step (1 to 10) | burn.zs:137 | - |
| `rsqff_subdued` | nosave bool | true | Soft Light | handler.zs:439, burn.zs:162 | - |
| `rsqff_gun` | nosave bool | true | Flare Pocket | MODELDEF.txt:150, gun.zs:24 (+6), torch.zs:432, 1 more files | - |
| `rsqff_burn` | nosave int | 60 | Burn Time (10 to 180) | handler.zs:101 | - |
| `rsqff_sparks` | nosave bool | true | Sparks | burn.zs:199 | - |
| `rsqff_smoke` | nosave bool | true | Smoke | burn.zs:209 (+1) | - |
| `rsqff_sound` | nosave bool | true | Sounds | gun.zs:101 (+5), torch.zs:440 (+3), handler.zs:193 (+2), 1 more files | - |
| `rsqff_shootout` | nosave bool | true | Shoot Out Flares | burn.zs:367 | - |
| `rsqff_boost_pct` | nosave int | 25 | Boosted Ignite (0 to 100) | fire.zs:63 | - |
| `rsqff_start` | nosave int | 2 | Start With (0 to 24) | handler.zs:724 (+1) | - |
| `rsqff_scatter` | nosave bool | true | Boxes in Levels | handler.zs:817 (+3) | - |
| `rsqff_boxes` | nosave int | 2 | Boxes a Map (0 to 8) | handler.zs:818 | - |
| `rsqff_pocket` | nosave bool | false | Refill Each Level | handler.zs:802 | - |
| `rsqff_pocket_n` | nosave int | 4 | Refill To (1 to 24) | handler.zs:804 | - |
| `rsqff_light_by` | user int | 2 | Light It By | handler.zs:547 | - |
| `rsqff_strike` | user float | 1.4 | Strike Speed (0.5 to 4.0) | handler.zs:534 (+1) | - |
| `rsqff_hand` | user bool | true | Show Hand | torch.zs:75, items.zs:97 | - |
| `rsqff_show_flare` | user bool | true | Show Flare | stowed.zs:40 | TacticalRig |
| `rsqff_show_torch` | user bool | true | Show Flashlight | stowed.zs:51 | - |
| `rsqff_pocket_f` | user float | 0.12 | Forward (-0.10 to 0.40) | geo.zs:80 | - |
| `rsqff_pocket_l` | user float | 0.15 | Toward Main Hand (-0.40 to 0.40) | geo.zs:81 | - |
| `rsqff_pocket_u` | user float | -0.28 | Height (-0.90 to 0.10) | geo.zs:82 | - |
| `rsqff_pocket_r` | user float | 0.11 | Reach (0.04 to 0.30) | handler.zs:493 (+2) | - |
| `rsqff_keys_off` | user string | "443 436" | Off Grip Keys | handler.zs:130 | - |
| `rsqff_debug` | user bool | false | Debug Log | fire.zs:67, torch.zs:322, handler.zs:93 (+1), 1 more files | - |
| `rsqff_fl_on` | nosave bool | true | Flashlight | torch.zs:264 (+1), meter.zs:109 | - |
| `rsqff_fl_mount` | nosave int | 1 | Flashlight Mount | torch.zs:275 (+1), handler.zs:788, meter.zs:110 | - |
| `rsqff_fl_size` | nosave int | 0 | Beam Size (0 to 1) | torch.zs:334 (+1) | - |
| `rsqff_fl_color` | nosave int | 21 | Beam Color (0 to 1) | torch.zs:469 (+2), handler.zs:759 | - |
| `rsqff_fl_quality` | nosave int | 2 | Beam Quality | torch.zs:342 | - |
| `rsqff_fl_cone_m` | nosave float | 4.0 | Beam Length (1 to 15) | torch.zs:777 | - |
| `rsqff_fl_hot` | nosave bool | false | Beam Hotspot | torch.zs:799 | - |
| `rsqff_fl_style` | nosave int | 0 | Beam Size (0 to 1) | ddzlight.zs:53 | - |
| `rsqff_fl_ddz_type` | nosave int | 1 | DarkDoomZ Beam Type (0 to 0) | ddzlight.zs:54 | - |
| `rsqff_fl_cone` | nosave bool | false | Show Cone | torch.zs:742, handler.zs:773 | - |
| `rsqff_fl_weight` | nosave int | 2 | Beam Weight | torch.zs:348 | - |
| `rsqff_fl_batt` | nosave int | 1 | Battery Minutes (0 to 60) | torch.zs:1084, meter.zs:109, battery.zs:37 (+1) | - |
| `rsqff_fl_meter` | nosave int | 2 | Flashlight Meter | meter.zs:108 | - |
| `rsqff_fl_batt_inf` | nosave bool | false | Battery Never Drains | torch.zs:1084, meter.zs:109, battery.zs:37 | - |
| `rsqff_fl_bits` | nosave bool | false | Bones Drop Battery Bits | battery.zs:204 | - |
| `rsqff_fl_clip_f` | user float | 0.10 | Forward (-0.10 to 0.40) | torch.zs:1004 | - |
| `rsqff_fl_clip_l` | user float | 0.17 | Toward Off Hand (-0.40 to 0.40) | torch.zs:1004 | - |
| `rsqff_fl_clip_u` | user float | -0.22 | Height (-0.90 to 0.10) | torch.zs:1004 | - |
| `rsqff_fl_clip_r` | user float | 0.14 | Reach (0.04 to 0.30) | torch.zs:973, handler.zs:768 (+2) | - |
| `rsqff_cfgver` | user int | 0 | none | handler.zs:750 | - |

## 4. What others rely on

**`RSQFF_Service`** (handler.zs:866-960): `flare.count`, `flare.phase`, `flare.hit`, and for each place on the body (`torch`, `pocket` and more) four numbers `.x`, `.y`, `.z`, `.last`. The Tactical Rig asks these for its holsters; Distance Grab, Gun Cards and Controls the rest.

**`RSQFF_TorchService`** (torch.zs:1057-1089): `torch.phase`, `battery`, `battery.add`. Gun Bonsai VR, Gun Cards and VisualRewards.

**Class names others know:** `RSQFF_Flare` (Distance Grab pulls it), `RSQFF_Held`, `RSQFF_Torch`, `RSQFF_Ammo`.

**What it asks of others:** the lighting (`torch.ready`, `torch.beam`, `torch.beam.off`, `torch.flare`, `torch.flare.off`), Tactical Rig (is this hand busy, where is the holster, which way does the body face), SlowMo (`scale`), Score, Miniboss, VisualRewards (words). Missing ones are skipped.

## 5. What runs when

| When | What | Where | Mark |
|---|---|---|---|
| Every tic, flashlight on | Beam worked out, one line traced (kept while the hand is still) | torch.zs:600-732 | Right |
| Every tic, flashlight on | 15 to 18 numbers made into text for the lighting, and taken apart there | field.zs:68-78, `TextureLights/zscript/rstl/torch.zs:109` | Numbers |
| Every tic, on or off | Battery counted and put away in an item | battery.zs:103-146, battery.zs:77-86 | The item once a second and at a map's end |
| Every tic, always | Stowed models placed; flares counted | stowed.zs:31-77 | Count on change |
| Every tic, always | Both hands read for the pocket and the clip | handler.zs:485-495, torch.zs:951-990 | Only on a grip press |
| Every tic, each burning flare | A flame puff; a spark every third; smoke every fourth; the light every fourth | burn.zs:110-210 | In sight only |
| Every tic, each thrown flare | SlowMo asked for its speed | burn.zs:271-289 | One number for all |
| Each frame, battery shown | Bar and bulb; place kept a tic | meter.zs:104-181 | Good since 12-21 |
| Every key press | Is it the grip | handler.zs:106-146, torch.zs:397-404 | Two listeners for one key |

**What was measured** (earlier lanes)

- The stowed models 0.33 to 0.08 ms a tic, the hand handler 0.14 to 0.10 (`TestRig/proftool/README.md:186-187`).
- The Rig's four questions about a place are answered from one working-out (`TestRig/proftool/README.md:90-91`).

## 6. Against the engine

**Does it right.** The light's own notes (torch.zs:827-849) say why there is no spotlight from the hand: the engine lights a ball twice the size of the light, spot or not, and re-links it at each sideways move. The small light where the beam lands avoids both. The engine's own smoothing is used so that the beam leaves the hand without lag. Flame and sparks are particles.

**Does by hand what the engine does.** Handing numbers to another mod through text. A service can also take an object. An invisible thing carrying the beam in the fields every object has (place, speed, angle, pitch, size, color numbers) can be read by both mods without either knowing the other.

**Fights the engine.** `AddStencil` for the cone and the hotspot (torch.zs:154, torch.zs:177). See your call 1 and `TextureLights/zscript/rstl/frames.zs:26-32`.

## 7. Faults found

1. **README: Battery Minutes is given as 3** (`FlashFlare/README.md:39-40`); it ships as 1 (`FlashFlare/CVARINFO.txt:46`).
2. **README: Shoot Out Flares is given as off** (`FlashFlare/README.md:46`); it ships on.
3. **Cone and hotspot can turn voxels gray** while on. It follows from the lighting's finding; not seen.
4. **`rsqff_cfgver`** has no menu row. Right as it is.

## 8. How to rebuild it

**The shape.** One handler for you: the hand, the pocket, the clip, the flashlight, the flare gun. Flares in the world look after themselves. One reader of the grip key for the whole series would serve here too (Tactical Rig's report has the same step).

| # | Step | Gain | Measured or expected | Look |
|---|---|---|---|---|
| 1 | **Beam and flares told by object** | Making and taking apart a text of up to 18 numbers each tic, and one for each flare each fourth tic | Expected | Same |
| 2 | **Out of sight: no flame, sparks, smoke** (your call 2) | A particle a tic for each such flare | Expected | Same |
| 3 | **Hands read on a press only** | Two readings a tic | Expected | Same. The flick to strike still needs each tic while an unlit flare is held |
| 4 | **Cone and hotspot without stencil** (your call 1) | No gray voxels | Follows from the lighting's finding | Near the same |
| 5 | **Battery put away once a second** | An inventory search a tic | Expected; small | Same |
| 6 | **Three level handlers into one** | Small | Expected | Same |

**Risks**

- The lighting's reader must change with step 1. Keep the text door for one version.
- A flare or flashlight in the hand is a weapon in your off-hand slot. What was there before must come back whatever happens: a new map, a death, a load.

**Start-up weight**

| | |
|---|---|
| Script lines | 6,390 |
| Classes | 56 |
| Pictures, models, sounds | 116 (0.42 MB), 12 (0.39 MB), 3 (0.92 MB) |
| Settings | 48; 32 are the free kind |

**What a rebuild must not lose:** the take waits while both hands hold a gun; no strike while reaching for a holster; the throw is the series' one throw; only three lights; the weight of the beam; the warm-up at the click; the charge kept over maps.

## 9. Not known, and the one test

- What the text for the beam costs, made and read.

**The one test:** the idle map on the rig with the flashlight on and off, both mods timed. The difference in the two handlers is the whole price of the beam in script.

## 10. Parked for 3.0 on REMA (online play)

Not for now. Takes, lights and throws already travel as events. The beam's direction is read from the hands of each player and must be the same on each machine. The bug you marked for later (the place of the clip) was fixed on 12-07 (torch.zs:991).
