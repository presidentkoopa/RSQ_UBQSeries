# Wheel: code read

Read at commit `ce4990fd7327ddd8bf6c271abfaea374e68d5136` (branch `structure-lane`), 2026-12-21. Read only: nothing was built, run or changed. Files without a folder are in `Wheel/zscript/wheel/`; `zscript.zs` is the main file there.

## The short version, for the owner

**What it costs today.** 0.3 to 0.5% of the game's logic time with the ring closed, which is nearly all the time. With the ring open time stands still, so its own work matters little for play, but each opening has to be quick.

**It has been cured of its worst already.** Your question "how do we stop it from lagging hard on opening?" led to a first opening of 5,446 ms being traced to one thing, reading all voxel files, and mended (wr_q_vox.zs:16-28).

**What is left:**

1. **A fifth of the script is for mods you do not play.** You parked them on 11-09 ("disable wheel mod support for now"). They still load at every start: 4,199 lines in 13 files, and more inside the main file.
2. **All 143 settings are of the kind that must be searched for by name.** Closed, it asks about a dozen a tic; open, far more.
3. **The ring is made of single objects, all born at once.** Every card is several of them, each given its picture by a call.

**Your calls:**

| # | Question | What you gain | What changes for you | My advice |
|---|---|---|---|---|
| 1 | Take the parked mod support out of the pk3 (kept in the repo)? | About a fifth of the script read at each start; a simpler data sheet | Nothing, unless you load DoomRL, Lithium, Final Doomer, Doom Infinite, Combined Arms and the like. Then their extra lines are missing from the sheet | Yes |
| 2 | Keep the cards alive after closing, hidden, for the next opening? | An opening that only moves and shows | Nothing | Yes |
| 3 | The Wheel's own wrist card (on, but it steps aside for Gun Cards' watch card): remove it? | One gesture check less a tic; one card design less to keep | Only if you ever play without Gun Cards | Remove |

**Faults worth knowing** (section 7): the beam and the glow use the drawing style that turned your voxels gray, so barrels may look pale while the ring is up.

## 1. What it does for the player

Press a key and a ring of cards stands before your hand, time frozen. Point and pull: the gun is in the hand that pointed, left or right. Cards group by slot, show the gun as it lies in the world, its rounds and its color. A sheet in the middle tells all there is to know about the one you point at: damage seen, hits, kills, level, legendary, and how it compares to what you hold.

With the ring closed, point at a gun on the floor and its sheet appears at your hand.

## 2. Features

`Wheel/README.md:12-48` has every row for the player.

| # | What | Where | Settings (default) | Your words |
|---|---|---|---|---|
| 1 | The ring: open, group, place, keep out of walls, turn with you | zscript.zs:1230-1300, zscript.zs:9001-9365 | Always Group; Folds After 140; Ring Follows Past 45 | "change default option to not group cards past a certain point" |
| 2 | Time frozen or slowed, you held still | zscript.zs:4850-4960 | Frozen; Hold Still on | "Freeze by default" |
| 3 | Point with either hand; swap; fists; off hand's alt fire | zscript.zs:1100-1200, zscript.zs:10800-10900 | Either Hand on | "just one button giving the correct fist to the selecting hand"; "Wheel uses the hand, not the laser" |
| 4 | Cards with the gun's own model or voxel | zscript.zs:5400-5700, wr_q_vox.zs | on | "use BD pistol pickup model in wheel for pistol" |
| 5 | Data sheet; two guns compared | zscript.zs:1590-2900 | on; off | "what is SH 99?" (gone) |
| 6 | Shot counts: hits, damage, kills, head shots | wr_stattracker.zs:274-691 | on | |
| 7 | Point at a Gun | zscript.zs:7960-8060 | on; 1.7 m; 18 tics | |
| 8 | Next and previous weapon through holsters | wr_web.zs | on | "next weapon prev weapon for all guns holstered or not" |
| 9 | Look: palette, fonts, gun colors, running lights | wr_q_look.zs, wr_q_gunlook.zs | | "the nice font"; "there is an animated square that runs around the cards, I'd like that out" |
| 10 | Wrist card | wr_q_watch.zs:54-81 | on; hidden while Gun Cards' is on | |
| 11 | Lines from other mods | 14 `wr_compat_` files | 13 parked, LegenDoom's alone works | "disable wheel mod support for now" |

Shot counts are carried in an item (saved, kept between maps). The slot order you make is a setting. An open ring closes when you die or leave.

## 3. Every setting

| Setting | Kind | Default | Menu row (range) | Read by | Other mods |
|---|---|---|---|---|---|
| `wr_wheel_mode` | user int | 1 | Weapon Wheel | KEYCONF:55, wr_web.zs:302, zscript.zs:769 (+1), 1 more files | - |
| `wr_either_hand` | user bool | true | Either Hand | KEYCONF:55, zscript.zs:1181 | - |
| `wr_ring_layout` | user int | 1 | Ring Layout | KEYCONF:55, zscript.zs:685 (+1) | - |
| `wr_group_slots` | user bool | true | none | zscript.zs:3764 | - |
| `wr_walls` | user bool | true | Keep Out of Walls | KEYCONF:55, zscript.zs:6947 | - |
| `wr_hold_tics` | user int | 9 | Hold to Pick (3 to 35) | KEYCONF:55 | - |
| `wr_palette` | user string | "Hell" | Palette | KEYCONF:55, wr_q_look.zs:91 | GunCards |
| `wr_weight_feel` | user float | 1.0 | Gun Weight Feel (0.0 to 1.0) | KEYCONF:55, zscript.zs:10475 | - |
| `wr_follow` | user float | 45.0 | Ring Follows Past (0 to 120) | KEYCONF:55, zscript.zs:7224 | - |
| `wr_slowmo_cancel` | user bool | false | Close Ends Slow Time | KEYCONF:55, zscript.zs:4904 | - |
| `wr_own_freeze` | user bool | false | none | zscript.zs:3779 | - |
| `wr_freeze` | user bool | true | none | zscript.zs:3777 | - |
| `wr_time` | user int | 2 | Time While Open | KEYCONF:55, zscript.zs:3780 (+1) | - |
| `wr_hold_still` | user bool | true | Hold Still While Open | KEYCONF:55, zscript.zs:1308 (+2) | - |
| `wr_cycle_skip_holstered` | user bool | false | Skip Holstered Guns | KEYCONF:55, wr_web.zs:193 (+1) | - |
| `wr_watch` | user bool | true | Wrist Card | MAPINFO.txt:16, KEYCONF:55, zscript.zs:3719, 1 more files | - |
| `wr_twohand_compare` | user bool | false | Two Hands Compare | KEYCONF:55, zscript.zs:3727 (+1) | - |
| `wr_pull_speed` | user float | 1.5 | none | zscript.zs:9505 | - |
| `wr_throw_speed` | user float | 2.6 | none | zscript.zs:9521 | - |
| `wr_watch_dwell` | user int | 8 | Wrist Card Hold (2 to 30) | KEYCONF:55, wr_q_watch.zs:65 | - |
| `wr_watch_scale` | user float | 0.6 | Wrist Card Size (0.5 to 2.0) | KEYCONF:55, wr_q_watch.zs:163 | - |
| `wr_fontset` | user string | "StatusBar" | none | KEYCONF:55, zscript.zs:3732 (+1) | GunCards |
| `wr_doubletap` | user int | 10 | Double Tap (0 to 20) | KEYCONF:55, zscript.zs:1074 | - |
| `wr_centre_held` | user bool | false | Open on Your Gun | KEYCONF:55, zscript.zs:7166 | - |
| `wr_level_stats` | user bool | true | Level Kills | KEYCONF:55, zscript.zs:2364 | - |
| `wr_slot_order` | user string | "" | none | zscript.zs:836 (+2) | - |
| `wr_look2` | user bool | true | Card Look | KEYCONF:55, wr_q_gunlook.zs:30 | - |
| `wr_web_view` | user int | 0 | Web View | KEYCONF:55, wr_web.zs:676 | - |
| `wr_breathe` | user bool | true | Hover Halo Breathes | KEYCONF:55, zscript.zs:3723, wr_q_gunlook.zs:128 | - |
| `wr_edge_sweep` | user bool | true | Edge Sweep | KEYCONF:55, zscript.zs:3727, wr_q_gunlook.zs:129 | - |
| `wr_panel_w` | user float | 4.2 | Card Width (1.0 to 12.0) | KEYCONF:55, zscript.zs:680 (+5) | - |
| `wr_panel_h` | user float | 3.0 | Card Height (1.0 to 12.0) | KEYCONF:55, zscript.zs:6149 (+3) | - |
| `wr_radius` | user float | 5.0 | Ring Radius (1.0 to 40.0) | KEYCONF:55, zscript.zs:678 (+3) | - |
| `wr_rise` | user float | 2.0 | Height Above Hand (-8.0 to 12.0) | KEYCONF:55, zscript.zs:6956 (+5) | - |
| `wr_constellation` | user bool | false | Crowded Slot Style | KEYCONF:55, zscript.zs:4637 (+1) | - |
| `wr_star_stagger` | user int | 2 | Star Line Stagger (0 to 12) | KEYCONF:55, zscript.zs:4666 | - |
| `wr_stars` | user int | 0 | Background Stars (0 to 200) | KEYCONF:55, zscript.zs:2938 | - |
| `wr_stars_alpha` | user float | 0.5 | Star Brightness (0.0 to 1.0) | KEYCONF:55, zscript.zs:3023 | - |
| `wr_tilt` | user float | 12.0 | Lean Toward You (-30.0 to 30.0) | KEYCONF:55, zscript.zs:7260, wr_q_gunlook.zs:278 | - |
| `wr_touch` | user float | 7.0 | none | KEYCONF:55, zscript.zs:1104 (+3) | - |
| `wr_autoopen` | user bool | false | Open at Level Start | KEYCONF:55, zscript.zs:3700 | - |
| `wr_roll` | user float | 0.0 | Wrist Roll Spin (0.0 to 1.0) | KEYCONF:55, zscript.zs:4782 (+2) | - |
| `wr_cfgver` | user int | 0 | none | zscript.zs:3715 | - |
| `wr_pop` | user float | 1.5 | Hover Step Out (0.0 to 6.0) | KEYCONF:55, zscript.zs:7506 | - |
| `wr_locktics` | user int | 140 | Folds After (35 to 700) | KEYCONF:55, wr_web.zs:229, zscript.zs:1295 (+3) | - |
| `wr_warn_tics` | user int | 25 | Fold Warning (0 to 105) | KEYCONF:55, zscript.zs:5045 (+2) | - |
| `wr_toggle_prefer_hand` | user int | 0 | Opens On | KEYCONF:55, zscript.zs:1186 (+1) | - |
| `wr_flash` | user bool | true | Flash on Pick | KEYCONF:55, zscript.zs:4604 (+2) | - |
| `wr_scale` | user float | 1.0 | Wheel Size (0.3 to 3.0) | KEYCONF:55, wr_web.zs:784, zscript.zs:700 (+2) | - |
| `wr_bullettime` | user bool | true | none | zscript.zs:3778 | - |
| `wr_stickdead` | user float | 0.2 | Stick Deadzone (0.05 to 0.9) | KEYCONF:55, zscript.zs:4777 | - |
| `wr_pulse` | user float | 0.06 | Hover Grow (0.0 to 0.5) | KEYCONF:55, zscript.zs:3723 (+2) | - |
| `wr_forward` | user float | 34.0 | Ring Distance Ahead (5.0 to 120.0) | KEYCONF:55, zscript.zs:7067 (+1) | - |
| `wr_sound` | user bool | true | Sound | KEYCONF:55, zscript.zs:9615 | - |
| `wr_volume` | user float | 0.65 | Volume (0.0 to 1.0) | KEYCONF:55, zscript.zs:9617 | - |
| `wr_haptics` | user float | 1.0 | Rumble (0.0 to 2.0) | KEYCONF:55, wr_web.zs:221 (+1), zscript.zs:9114 (+1) | - |
| `wr_growtics` | user float | 6.0 | Cards Grow In (0 to 20) | KEYCONF:55, zscript.zs:1331 (+4) | - |
| `wr_ammo` | user bool | true | Ammo Counts | KEYCONF:55, zscript.zs:4340 (+6) | - |
| `wr_debug` | user bool | false | Debug Log | KEYCONF:55, wr_web.zs:333 (+7), zscript.zs:798 (+29), 3 more files | - |
| `wr_vbeam` | user bool | true | Reset All | KEYCONF:55, zscript.zs:9707 | - |
| `wr_vbeam_inner` | user float | 1.2 | Reset All | KEYCONF:55, zscript.zs:9713 | - |
| `wr_vbeam_outer` | user float | 5.0 | Reset All | KEYCONF:55, zscript.zs:9714 | - |
| `wr_vbeam_density` | user float | 0.55 | Reset All | KEYCONF:55, zscript.zs:9716 | - |
| `wr_vbeam_dust` | user float | 0.5 | Reset All | KEYCONF:55, zscript.zs:9718 | - |
| `wr_sweep` | user float | 14.0 | Reset All | KEYCONF:55, zscript.zs:9738 | - |
| `wr_sweep_reach` | user float | 340.0 | Reset All | KEYCONF:55, zscript.zs:9747 | - |
| `wr_sweep_bright` | user float | 1.4 | Reset All | KEYCONF:55, zscript.zs:9751 | - |
| `wr_fog` | user float | 0.0 | Reset All | KEYCONF:55, zscript.zs:9814 | - |
| `wr_fog_rise` | user float | 6.0 | Reset All | KEYCONF:55, zscript.zs:9817 | - |
| `wr_fog_scatter` | user float | 0.8 | Reset All | KEYCONF:55, zscript.zs:9818 | - |
| `wr_sdf` | user bool | true | Reset All | KEYCONF:55, zscript.zs:6153 | - |
| `wr_plate_radius` | user int | 4 | Reset All | KEYCONF:55, zscript.zs:6162 | - |
| `wr_plate_border` | user int | 2 | Reset All | KEYCONF:55, zscript.zs:6163 | - |
| `wr_floor` | user float | 0.0 | Reset All | KEYCONF:55, zscript.zs:9776 | - |
| `wr_floor_kind` | user float | 5.0 | Reset All | KEYCONF:55, zscript.zs:9782 | - |
| `wr_floor_count` | user float | 8.0 | Reset All | KEYCONF:55, zscript.zs:9793 | - |
| `wr_floor_space` | user float | 46.0 | Reset All | KEYCONF:55, zscript.zs:9794 | - |
| `wr_floor_spin` | user float | 14.0 | Reset All | KEYCONF:55, zscript.zs:9795 | - |
| `wr_floor_thick` | user float | 0.18 | Reset All | KEYCONF:55, zscript.zs:9785 | - |
| `wr_floor_bright` | user float | 1.2 | Reset All | KEYCONF:55, zscript.zs:9786 | - |
| `wr_floor_seam` | user float | 0.5 | Reset All | KEYCONF:55, zscript.zs:9799 | - |
| `wr_canvas` | user bool | false | Reset All | KEYCONF:55, zscript.zs:1360 (+2) | - |
| `wr_canvas_bleed` | user float | 1.30 | Reset All | KEYCONF:55, zscript.zs:6322 | - |
| `wr_canvas_shadow` | user bool | true | Reset All | KEYCONF:55, zscript.zs:6374 | - |
| `wr_canvas_scan` | user float | 0.22 | Reset All | KEYCONF:55, zscript.zs:6424 | - |
| `wr_glow` | user float | 1.6 | Reset All | KEYCONF:55, zscript.zs:5025 (+1) | - |
| `wr_shimmer` | user float | 0.0 | Idle Shimmer (0.0 to 1.0) | KEYCONF:55, zscript.zs:7448, wr_q_gunlook.zs:130 | - |
| `wr_sparks` | user float | 18.0 | Sparks (0.0 to 80.0) | KEYCONF:55, zscript.zs:10003 | - |
| `wr_sparks_speed` | user float | 1.4 | Spark Speed (0.2 to 4.0) | KEYCONF:55, zscript.zs:10006 | - |
| `wr_spark_color` | user int | 0 | Spark Color | KEYCONF:55, zscript.zs:9968 | - |
| `wr_flip` | user float | 360.0 | Taken Card Spin (-720.0 to 720.0) | KEYCONF:55, zscript.zs:9049 | - |
| `wr_wave` | user float | 0.0 | Reset All | KEYCONF:55, zscript.zs:9680 | - |
| `wr_wave_len` | user float | 120.0 | Reset All | KEYCONF:55, zscript.zs:9684 | - |
| `wr_wave_speed` | user float | 1.6 | Reset All | KEYCONF:55, zscript.zs:9685 | - |
| `wr_wave_sharp` | user float | 1.4 | Reset All | KEYCONF:55, zscript.zs:9686 | - |
| `wr_dim` | user float | 0.55 | Others Fade To (0.05 to 1.0) | KEYCONF:55, zscript.zs:5022 (+1) | - |
| `wr_light` | user bool | true | Hover Light | KEYCONF:55, zscript.zs:10275 | - |
| `wr_light_size` | user float | 44.0 | Light Size (8.0 to 160.0) | KEYCONF:55, zscript.zs:10349 | - |
| `wr_light_grace` | user int | 3 | Light Grace (0 to 12) | KEYCONF:55, zscript.zs:10321 | - |
| `wr_marker` | user bool | true | Mark Guns You Hold | KEYCONF:55, zscript.zs:4411 (+1) | - |
| `wr_readout` | user int | 0 | Ammo Readout | KEYCONF:55, zscript.zs:9860 | - |
| `wr_subcards_max` | user int | 15 | Own Cards Up To (0 to 99) | KEYCONF:55, zscript.zs:1385 (+3) | - |
| `wr_subcards_grace` | user int | 6 | Fan Close Grace (0 to 20) | KEYCONF:55, zscript.zs:10379 | - |
| `wr_models` | user bool | true | Gun Models | KEYCONF:55, zscript.zs:10086 | - |
| `wr_model_scale` | user float | 0.16 | Model Size (0.02 to 1.0) | KEYCONF:55, zscript.zs:7445 (+2) | - |
| `wr_model_lift` | user float | 3.0 | Model Stand Off (0.0 to 12.0) | KEYCONF:55, zscript.zs:7446 | - |
| `wr_model_spin` | user float | 1.5 | Model Turn Speed (0.0 to 6.0) | KEYCONF:55, zscript.zs:7687 | - |
| `wr_shadow` | user float | 0.32 | Card Shadow (0.0 to 1.0) | KEYCONF:55, zscript.zs:4350 (+3) | - |
| `wr_shadow_offset` | user float | 0.35 | Shadow Offset (0.0 to 1.5) | KEYCONF:55, zscript.zs:5023 (+1) | - |
| `wr_slotnum` | user bool | true | Slot Numbers | KEYCONF:55, zscript.zs:6801 | - |
| `wr_facing` | user bool | true | Cards Face You | KEYCONF:55, zscript.zs:7534 | - |
| `wr_idle` | user float | 0.35 | Idle Breathing (0.0 to 2.0) | KEYCONF:55, zscript.zs:7431 | - |
| `wr_idle_speed` | user float | 1.7 | Breathing Speed (0.2 to 6.0) | KEYCONF:55, zscript.zs:7430 | - |
| `wr_parallax` | user float | 0.06 | none | KEYCONF:55, zscript.zs:7449 | - |
| `wr_scan_crawl` | user float | 1.0 | Reset All | KEYCONF:55, zscript.zs:6428 | - |
| `wr_sheet` | user bool | true | Data Sheet | KEYCONF:55, zscript.zs:3030 (+2) | - |
| `wr_sheet_scale` | user float | 1.0 | Data Sheet Size (0.5 to 4.0) | KEYCONF:55, zscript.zs:2863 | - |
| `wr_sheet_stats` | user bool | true | Condition and Fire Mode | KEYCONF:55, zscript.zs:2419 | - |
| `wr_sheet_bonsai` | user bool | true | Gun Bonsai Rows | KEYCONF:55, zscript.zs:1873 (+1) | - |
| `wr_tier_color` | user bool | true | Rarity Colors | KEYCONF:55, zscript.zs:5980 | - |
| `wr_ld_compat` | user bool | true | LegenDoom Rarity | KEYCONF:55, wr_compat_legendoom.zs:107 (+2) | - |
| `wr_ld_effects` | user bool | true | LegenDoom Effects | KEYCONF:55, wr_compat_legendoom.zs:188 | - |
| `wr_drla_compat` | user bool | true | none | KEYCONF:55, wr_compat_drla.zs:73 (+1) | - |
| `wr_drla_mods` | user bool | true | none | KEYCONF:55, wr_compat_drla.zs:167 | - |
| `wr_dbl_compat` | user bool | true | Reset All | KEYCONF:55, wr_compat_doomablo.zs:66 (+3) | - |
| `wr_pand_compat` | user bool | true | Reset All | KEYCONF:55, wr_compat_pandemonia_insurrection.zs:48, wr_compat_pandemonia_anarchy.zs:33, 1 more files | - |
| `wr_gc_compat` | user bool | true | Reset All | KEYCONF:55, wr_compat_guncaster.zs:31 | - |
| `wr_meta_compat` | user bool | true | none | KEYCONF:55, wr_compat_metadoom.zs:25 | - |
| `wr_bd_compat` | user bool | true | Reset All | KEYCONF:55, wr_compat_borderdoom.zs:91 | - |
| `wr_di_compat` | user bool | true | Reset All | KEYCONF:55, wr_compat_doominfinite.zs:92 (+12) | - |
| `wr_ca_compat` | user bool | true | none | KEYCONF:55, wr_compat_combinedarms.zs:59 | - |
| `wr_fd_compat` | user bool | true | none | KEYCONF:55, wr_compat_finaldoomer.zs:41 (+1) | - |
| `wr_suppress_native_wheel` | user bool | true | Reset All | KEYCONF:55, zscript.zs:772 | - |
| `wr_ms_compat` | user bool | true | none | KEYCONF:55, wr_compat_modelswapper.zs:36 | - |
| `wr_lith_compat` | user bool | true | none | KEYCONF:55, wr_compat_lithium.zs:58 (+1) | - |
| `wr_lith_acs` | user bool | true | none | KEYCONF:55, wr_compat_lithium.zs:992 | - |
| `wr_inspect` | user bool | true | Point at a Gun | KEYCONF:55, zscript.zs:7965 | - |
| `wr_inspect_reach` | user float | 1.7 | Inspect Within (0.5 to 10) | KEYCONF:55, zscript.zs:8002 | - |
| `wr_inspect_dwell` | user int | 18 | Inspect Rest (0 to 70) | KEYCONF:55, zscript.zs:8061 | - |
| `wr_inspect_delta` | user bool | false | Compare With Yours | KEYCONF:55, zscript.zs:3727 (+1) | - |
| `wr_stats_track` | user bool | true | Track Kills and Accuracy | KEYCONF:55, wr_stattracker.zs:264 (+3) | - |
| `wr_ring_art` | user int | 0 | Ring Plates | KEYCONF:55, wr_q_shim.zs:1012 (+1) | GunCards |
| `wr_unpark_mods` | user bool | false | none | KEYCONF:55, wr_modsupport.zs:11 | - |

## 4. What others rely on

**`wr_RigService`** (zscript.zs:163-240): `IsOpen`, `OpenHand`, `HasAnchor`, `AnchorX`, `AnchorY`, `AnchorZ`, `AnchorYaw`, `RingClearance`, `HoveredWeapon`, `offhand.pick`. Asked by Controls, Grapple, Laser Sight, Melee and ShieldSaw, mostly each tic, to stand still while the ring is up.

**`wr_StatLedger`** and `wr_StatTracker` (wr_stattracker.zs): shot counts; Gun Cards and Miniboss know the main class by name.

**Keys:** `+wr_wheel`, `wr_toggle`, `wr_toggle_any`, `wr_toggle_main`, `wr_toggle_off` are bound in Controls' layouts.

**It switches an engine setting** (`wr_suppress_native_wheel`) so that QuestZDoom's own wheel stays away.

**What it asks of others:** Gun Bonsai VR, LegenDoom's pack, Gun Cards (condition), Tactical Rig (which guns have holsters), SlowMo, Laser Sight. Missing ones leave their lines out.

## 5. What runs when

| When | What | Where | Mark |
|---|---|---|---|
| Every tic, ring closed | Fold-away, held keys, Point at a Gun: a short trace from each hand | zscript.zs:9001-9071, zscript.zs:7960-8060 | Traces every other tic; the reach is short since 12-12 |
| Every tic, ring closed | Did a gun fire: rounds of both hands compared | wr_stattracker.zs:274-294 | Needed |
| Every tic, ring closed | Is a wrist held up; five settings searched | wr_q_watch.zs:54-81 | Goes with your call 3 |
| Every hit by you | Which gun; its record found, then its class's record, each by an inventory search and a list | wr_stattracker.zs:535-640, wr_stattracker.zs:171-227 | Keep the pointers |
| Every birth | One name compared | wr_stattracker.zs:674-691 | Good |
| Every console event of any mod | Is it one of ours; one setting mirrored | zscript.zs:740-922 | On a tic in place of every event |
| Opening | Guns gathered, place solved, cards born, models set, sheet built | zscript.zs:1236-1262 | From a pool |
| Every tic, ring open | All cards laid out, beams, hover, sheet | zscript.zs:9124-9365, wr_q_shim.zs:1076-1160 | Fine: the world stands still. Cards that did not move are skipped since 12-12 |
| Map start | Sizes of your guns' voxels read | wr_q_vox.zs:260-279 | Good |

**What was measured** (earlier lanes)

- First opening 5,446 ms, 5,403 of them the voxel sizes, before the cure (wr_q_vox.zs:16-28).
- Nine settings by name a tic remained after the big sweep (`TestRig/proftool/README.md:175`).
- With `wr_debug` on the Wheel prints the milliseconds of each opening step itself (zscript.zs:1244-1262).

## 6. Against the engine

**Does it right.** Billboards that did not change are not touched. Voxel headers are read only for the guns on the ring and kept for the session. Time is frozen by the engine's own freeze.

**Does by hand what the engine does.** It draws flat boards in the world out of objects, letter strips and colored translations, since the engine of 17.3 has no such board for scripts. Nothing to gain by another way.

**Fights the engine.** `AddStencil` for the beam (wr_q_shim.zs:1313, wr_q_shim.zs:1405) and `AddShaded` for the glow (wr_q_shim.zs:1132). See `TextureLights/zscript/rstl/frames.zs:26-32`.

## 7. Faults found

1. **Voxels may look gray while the ring is open**, by the beam and the running glow. It follows from the lighting's finding; not seen. The world is frozen then, so it would be plain to see.
2. **The README gives the Wrist Card as off** (`Wheel/README.md:35`). It ships on.
3. **20 settings have no menu row.** Nine belong to parked mods; `wr_group_slots`, `wr_freeze`, `wr_own_freeze`, `wr_pull_speed`, `wr_throw_speed`, `wr_touch`, `wr_bullettime`, `wr_parallax` are left from features you removed or changed.

## 8. How to rebuild it

**The shape.** The main file is 11,534 lines and one class. Split it by job: *ring* (open, place, choose), *cards* (a pool of boards), *sheet* (lines from readers, each a small object: Doom, Gun Bonsai, LegenDoom), *stats*. Parked readers become an add-on pk3 with the same small object, so they can come back without touching the ring.

| # | Step | Gain | Measured or expected | Look |
|---|---|---|---|---|
| 1 | **Parked mods out** (your call 1) | 4,199 lines and their parts of the main file | Counted | None |
| 2 | **Settings on change**, or most of them the free kind | A dozen searches a tic closed | Expected | Same. The free kind forgets them once: do it with other mods |
| 3 | **Cards from a pool** (your call 2) | The births at each opening | Expected. The Wheel's own timer will show it | Same |
| 4 | **Records of shots by pointer** | Two inventory searches and lists at each hit | Expected | Same |
| 5 | **Beam and glow without stencil or shade** | No gray voxels | Follows from the lighting's finding | A colored picture in place of a tint |
| 6 | **The setting mirrored once a tic** | A check for each of about ten events a tic | Expected; small | Same |

**Risks**

- The ring has been tuned with you for two months. Move code, do not rewrite it.
- What a swap of two guns does with Brutal Doom's off-hand copies is the hardest part. Test each pair.

**Start-up weight**

| | |
|---|---|
| Script lines | 22,538; 4,199 in parked readers |
| Classes | 74 |
| Pictures, models, sounds | 232 (0.28 MB), 5, 8 |
| Settings | 143, all of the kind that must be searched for |

**What a rebuild must not lose:** no shot fired by the choosing pull; a stick turn handed back; a hand's fist found or given; keeping out of walls; the double tap; `wr_debug` timings.

## 9. Not known, and the one test

- How long an opening takes now with your full load order.

**The one test:** `wr_debug 1`, open the ring five times on a map. The lines it prints name the slowest step.

## 10. Parked for 3.0 on REMA (online play)

Not for now. Freezing the world for one player's ring cannot work online; Time While Open must be Normal there. The choice of a card already travels as an event.
