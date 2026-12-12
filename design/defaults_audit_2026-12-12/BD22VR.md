# BD22 VR Reloaded (3.0.5.3): defaults audit

Repo `/home/claude/rsq_brutaldoom_reloaded`. Sources: `src/CVARINFO.rsq`, `.rsr`, `.rsb`, `.rsvr`, `.rsx`,
`.rsqdual`, `.rsqvox`, `.rsld`, `.rsld3`; `src/MENUDEF.rsq`, `.rsx`, `.rsqdual`, `.rsqvox`, `.rsld`; `README.md`; and
code: `zscript/rsq/flick.zs`, `recoil.zs`, `bash.zs`, `playerrounds.zs`, `ballistics.zs`; `zscript/rsg/grenade.zs`;
`zscript/rsvr/door.zs`; `zscript/rsld/handler.zs`. No presets. The menu is **Options > BD22 VR Weapons** (also in
Brutal Doom's own menu). It is not under Radiant Silvergun Options.

**Identity feature (must stay on):** VR hands with hand reloading: `rsq_hands` = true and `rsr_reload` = 1 ("VR
Reloading"). You pull the magazine and push a fresh one home. Everything else is built round it.

**Already right:** this pack has a standing rule that "nothing here touches the camera" (`recoil.zs`: recoil moves
the gun model only, never the view). LD mode switches LegenDoom's quakes off for the VR camera (`rsld/handler.zs`).
The risky two-handed butt strike ships off (`rsq_butt` = 0).

**What a brand-new player meets with zero setup:** VR hands on every gun. Hand reloading on 23 guns. True Bullets
(every shot a visible round with tracer dots, flying at 80 u/tic). Ballistics Low (surface debris, ricochets, echo).
3D brass. The VR Row HUD. Real punches with either fist. Pistol whips. Door lifting by hand. The point-down-and-shoot
reload gesture. VR grenade throwing. Rocket lock-on on alt fire. Live 3x scopes. Instant weapon switch. Voxel pickups.
With LegenDoom loaded: the Legendary Economy, and legendaries that scale with the colour.

## A. On screen / in the world all the time

| Item | Cvar = default | Menu label | How it lands on a first-time player | Rec. |
|---|---|---|---|---|
| VR hands holding each gun, finger on the trigger, support hand on the forend | `rsq_hands` = on, `rsq_hand_tone` = 0 | VR Hands, Hand Skin Tone | The whole point. It feels great. | KEEP |
| HUD: the VR Row (each hand's ammo on its side, the face between health and armour) | `bd_sbartype` = 6 (moved once from 1 by `bottomhud.zs`), `rsq_hud_ammo` = 0 | HUD Type: VR Row, HUD Ammo: Both | Clear and compact. With RSQ Gun Cards loaded, health and ammo may show twice. The off switches (`rsq_hud_nohp`, `rsq_hud_noammo`) live on Gun Cards' page. | KEEP (Gun Cards' review should settle the duplication) |
| True Bullets: every shot is a visible round with a trail of Dakka tracer dots | `sv_rsq_true_bullets` = on, `sv_rsq_tb_spacing` = 12, `sv_rsq_tb_maxdots` = 600 | True Bullets, Bullet Dot Spacing, Bullet Dot Limit | It looks great and arcade (the owner liked the Dakka look). A minigun fills the room with dots. Accuracy cost: see E. | KEEP the look. Speed: see E. |
| Ballistics Low: surface chips and dust, ricochets, impact sounds, gunshot echo indoors and out | `rsq_ballistics` = 1 | Ballistics: Low | It adds weight to every shot and is capped for Quest. | KEEP |
| 3D brass from the ejection port | `rsq_casing_models` = on | Casing Models | A tactile touch that fits VR. | KEEP |
| Voxel pickups, weapons, keys, decorations | `rsq_vox_*` = on (casings off) | Voxels page | Solid 3D pickups read better in VR than flat sprites. | KEEP |
| Live 3x scope picture in the Ruger's and Railgun's lens | `rsq_scope2_sniper` = 1, `rsq_scope2_railgun` = 1 | Sniper Scope: 3x, Railgun Scope: 3x | Magnification inside a small lens is comfortable. It costs a second view on Quest, and alt fire toggles it. | KEEP, TEACH (alt fire toggles the scope) |
| Legendary name at the top of the view | `rsld_screen_name` = off | Legendary Name | Off. Good. | KEEP (off) |

## B. Happens to you by itself

| Item | Cvar = default | Menu label | How it lands | Rec. |
|---|---|---|---|---|
| Recoil: the gun kicks and climbs in your hand | `rsq_recoil` = 1 | Recoil | Moves the model only, never your aim or view. Feels physical, and no comfort cost. | KEEP |
| Melee hit spark (about 38 cm, additive) at every blow | `rsq_bash_flash` = on, `rsq_bash_fx` = 0 | (no front-page row) | A small world-space spark. Not a screen flash. | KEEP |
| The same gun in the other hand comes free when you pick one up | `rsq_dual_*` = on for 10 guns (shotguns and railgun off) | Dual Wield page | It is a toy, and arcade. The off-hand gun's reload is the gesture or the button (see C). | KEEP |
| Legendary guns only from Boss fights, Boss kiosks, gold (with LegenDoom + Miniboss) | `rsq_ld_economy` = on, `rsld_bossfight_only` = on | Legendary Economy | It gives the series a loot loop. LegenDoom only. | KEEP |
| Legendary damage rises with the World Tier (+3% a colour x rarity; at Red +27% to +54%) | `rsld_scale` = on, `rsld_scale_step` = 0.03 | Scale With Colour | Keeps an early find worth holding as monsters get tougher. | KEEP |

## C. Fires from a gesture you might do by accident

| Item | Cvar = default | Menu label | How it lands | Rec. |
|---|---|---|---|---|
| Reload Gesture: point a gun 60 degrees or more below where you look (or 120 off your view) and pull its trigger, and it reloads instead of firing | `rsq_flick` = on, `rsq_reload_gesture` = 0, `rsq_offscreen_deg` = 60 | Dual Reload Gesture, Reload Gesture: Point Down, Shoot; Test and Debug: Point Down Angle | It runs with a gun in each hand (or an RSQ off-hand item). It is measured against the headset's view, so shooting a crawler you are looking at still fires. The accident is firing at something by your feet without looking at it, or behind you, and getting a reload instead. House of the Dead players know this rule. | TEACH |
| Real punches with either fist, and a punch on a switch works it | `rsq_punch` = 1, `rsq_punch_use` = on, `rsq_no_trigger_punch` = on | VR Punching | Swinging an empty hand hard punches. A punch that lands on a switch flips it, which in a fight next to a switch can start a trap. The trigger throws no canned punch in VR. | KEEP, TEACH (punch a switch) |
| Pistol whip: swing a pistol or revolver into something at 5 m/s | `rsq_pistol_whip` = on, `rsq_whip_speed` = 5.0 | (no front-page row) | Already raised from 3.2 because it was "too sensitive". 5 m/s is a deliberate swing. | KEEP |
| Butt strike with a two-handed rifle | `rsq_butt` = 0 | (no row) | Off, for good reason (two hands is the aiming pose). | KEEP (off) |
| Door lifting: an empty hand within 7 u of a manual door takes hold on the grip, Use, or a palm against it. Lift past 40% and it opens; let go sooner and it drops shut | `rsq_door` = on, `rsq_door_grip`/`_use`/`_palm` = on, `rsq_door_commit` = 0.40 | (no front-page row) | Pressing Use with an empty hand touching the door holds the door instead of opening it. Let go and it falls shut, which can puzzle someone who expects Use to open it. Only with an empty hand, never a gun hand. | TEACH (show "lift a door") |
| VR grenade: pin out, then a swing of 2.2 m/s or more throws it. Let go slower and the spoon flies: it cooks, and after 48 tics (1.4 s) it goes off in your hand. Teeth pin: hold it at your mouth and squeeze. | `rsg_vr` = 1, `rsg_face` = 1, `rsg_face_hold` = 12 | VR Throwing, Pin With Teeth | A soft or hesitant release blows the new player up. With the full series loaded, RSQ Grenade's `rsqgn_replace_bd` = true stands this grenade down, and the risk passes to RSQ Grenade's own rules. | TEACH. If BD22 VR runs alone, consider a soft release dropping the grenade pinned, not cooking. |
| Shoot your own thrown grenade out of the air | `rsg_shoot` = 1, `rsg_shot_r` = 0.35 | Shoot Grenades | Fun, and arcade. A grenade you shoot by mistake near you goes off there. | KEEP |
| Axe throw: hold alt fire, then let go into a swing | `rsvr_axe_hold` = 32 (alt fire) | (Test and Debug) | Needs a held button. Not accidental. | KEEP |
| Rocket lock-on: hold alt to mark up to three, let go to fire | `rsa_rl_lock` = on | Rocket Lock-On | Deliberate and arcade. | KEEP, TEACH |
| Grab ammo off the trigger (off hand, 20 cm from the gun) | `rsr_grab_with` = 0, `rsr_pouch` = 0 | Grab Ammo With: Trigger, Magazine From: Anywhere | Forgiving: no belt hunting. | KEEP |

## D. VR comfort risks

| Item | Cvar = default | Menu label | How it lands | Rec. |
|---|---|---|---|---|
| Camera | none | none | Nothing in this pack moves the view, by design. LegenDoom's quakes are forced off. | KEEP |
| Brutal Doom's own Screen Blood (face-locked splats) | owned by RSQ Optimization `rsqgo_screen` = on when that mod is loaded | Screen Blood (RSQ Optimization) | This pack does not touch it. See Gore.md: recommend off by default. | (see Gore.md) |
| Muzzle flash lights the room (Ballistics) | `rsq_ballistics` = 1 | Ballistics: Low | A short local light per shot. Mild, and Quest draws few dynamic lights. | KEEP |

## E. Difficulty / numbers

| Item | Cvar = default | Menu label | How it lands | Rec. |
|---|---|---|---|---|
| Player rounds fly at 80 u/tic (about 82 m/s) and must reach the target to hit | `sv_rsq_round_speed` = 80.0 | Test and Debug: True Bullet Speed | A shot at 1000 u takes about 13 tics. An imp moving 8 u a tic has gone about 100 u, about five times its own radius. A new player points at a strafing monster and misses at range, with no clue why. That is the opposite of arcade. Real rounds would be 330 to 874. | SOFTEN: `sv_rsq_round_speed` = 240, with `sv_rsq_tb_spacing` = 24 so the dot count stays near today's. Check the look in a headset. |
| Two hands tighten spread to half | `sv_rsq_twohand_spread` = 0.5, `sv_rsq_twohand_shotguns` = off | Two-Hand Spread (Test and Debug), Two-Hand Shotguns | It rewards the VR pose. | KEEP |
| Reload Assist | `rsr_assist` = 1.0 | Test and Debug: Reload Assist | The shipped feel. 3.0 is "very forgiving". The capture zones decide whether reloading under fire is fun or fiddly for a first-timer. | TEACH. Consider 1.5 if playtests show fumbling. |
| Shells per insert (pump) | `rsr_shell_credit` = 1 | Shells Per Insert | Eight inserts to fill the tube. Real, but slow under fire. | KEEP (top-off any time) |
| Instant weapon switch | `rsq_instant_switch` = on | Instant Switch | Arcade-friendly. | KEEP |
| Slugs on the Assault Shotgun and Shotvolver alt fire | `rsa_asg_slug` = on, `rsa_rev_slug` = on, `rsa_sg_slug` = off | Weapons block | More options, no penalty. | KEEP |

## Biggest comfort risks

1. True Bullets at 80 u/tic: the player's own shots miss moving targets at range. This is the biggest difficulty surprise in the pack.
2. The VR grenade cooks in your hand on a soft release and goes off in 1.4 s. On the series stack RSQ Grenade replaces it.
3. Reload Gesture: firing at something low or behind you without looking at it reloads instead.
4. Door lifting with Use or a palm can hold a door instead of opening it.
5. Comfort itself is clean: no camera movement, no screen flashes. Screen Blood comes from Brutal Doom and is switched by RSQ Optimization.
