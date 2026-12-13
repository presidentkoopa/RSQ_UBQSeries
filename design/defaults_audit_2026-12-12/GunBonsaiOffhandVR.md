# RSQ Gun Bonsai VR (GunBonsaiOffhandVR): defaults audit

Sources: GunBonsaiOffhandVR/cvarinfo.txt, menudef.rsq, keyconf.txt, README.md, ca.ancilla.bonsai/PerPlayerStats.zsc and WeaponInfo.zsc (the level-up flash).
Gun Bonsai's own cvars (`bonsai_*`) live in Gun Bonsai's pk3, which is not in this repo. The defaults below that depend on them are marked "GB's".

**Identity feature (must stay on):** each hand's weapon has its own level and XP, with a gauge per hand (`bonsai_vr_dual_hud 1`).

**Presets:** none.

## A. On screen / in the world all the time
| What | cvar = default | Menu label | How it lands | Rec |
|---|---|---|---|---|
| Two XP gauges at the top corners (main hand right, off hand left): weapon name, level, XP bar, player XP bar | `bonsai_vr_dual_hud 1`, `_hud_main_x/y 0.99/0.02`, `_off 0.01/0.02` | Dual HUD | The core of the mod. Together with Score, SlowMo and Miniboss the whole top strip of the view is HUD | KEEP |
| The gauges' frames and bars cycle colours all the time (34 tics apart, rippling), and their brightness pulses | `bonsai_vr_hud_main_cycle 1`, `bonsai_vr_hud_off_cycle 1` (pulse: `rsq_ui_skin 1`) | Main / Off HUD Colour Cycle | Constant colour motion in both corners of the view. It also hides the one cycle that means something: a waiting level-up cycles twice as fast | SOFTEN: both `0`. Then cycling means "a level is waiting" |
| Bottom row: each hand's ammo, health, Doom face, armour (size 1.5). It sets Brutal Doom's `bd_sbartype` to 5 | `rsq_ui_bottom 1`, `rsq_ui_hud_scale 1.5` | Ammo and Health Row / Row Size | Fine. It repeats Gun Cards' ammo | KEEP |
| LegenDoom pickup card for about 3 s, its name flashing between two looks every 10 tics. A gauge row for the power | `rsqgb_ld_card 1`, `rsqgb_ld_row 1` | LegenDoom Card / Gauge Row (More Settings) | Only with LegenDoom. The flashing name is brief | KEEP |

## B. Happens to you by itself
| What | cvar = default | Menu label | How it lands | Rec |
|---|---|---|---|---|
| Level ready: Gun Bonsai's level-up flash, a sound and a message. VisualRewards also shows LEVEL UP! at the muzzle with a toast | GB's level-up flash setting (`TFLV_Settings.levelup_flash()`) | Gun Bonsai's own options | The flash is a **whole-view tint**: alpha 0.8 for 35-40 tics, then 0.4 for 105 tics on a player level. VisualRewards already shows the event | OFF BY DEFAULT: ship Gun Bonsai's flash off in the series' config. Its default lives in Gun Bonsai's pk3 and is not in this repo, so verify it |
| XP per level 2000 (Gun Bonsai's own is 1200) | `rsq_gb_level_cost 2000` | XP per Level | About 67% more XP per level, so rewards come more slowly on the first maps | KEEP (the owner's 12-07 pick). Flag it as the one number that makes the mod less arcade-like |

## C. Fires from a gesture / input you might do by accident
| What | cvar = default | How it lands | Rec |
|---|---|---|---|
| On a level-up screen, menu back **refuses the level and Gun Bonsai takes its XP**. The screen cannot be left any other way | (no cvar; GB's rule) | A VR player who presses back to close a menu loses a whole weapon level | TEACH now. Code: make back close the screen and keep the level waiting |
| The info key (`bonsai-show-info`, Gun Bonsai's) opens the screens. This pk3 binds nothing | (no bind here) | If the key is not bound, levels wait unseen and the gauges just cycle faster | TEACH; check the series' default binds |

## D. VR comfort
| What | cvar = default | How it lands | Rec |
|---|---|---|---|
| Level-up whole-view flash at 0.8 alpha | GB's | A strong full-view tint that is set off during combat | OFF (above) |
| Constant colour cycle and pulse in both top corners | `bonsai_vr_hud_*_cycle 1` | Movement in the peripheral view all the time | SOFTEN (above) |
| HUD inset 0.04 from the edges | `rsq_ui_inset 0.04` | Keeps it inside the lens | KEEP |

## E. Difficulty / numbers
| What | cvar = default | How it lands | Rec |
|---|---|---|---|
| XP rate | `rsq_gb_level_cost 2000` | Slower levelling (see B) | KEEP / owner's call |
| No upgrades of its own. Every upgrade is Gun Bonsai's | | | |
