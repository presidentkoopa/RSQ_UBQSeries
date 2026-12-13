# RSQ ShieldSaw: defaults audit

Sources: ShieldSaw/CVARINFO.txt, MENUDEF.txt, README.md, zscript/ssq (guard.zs, shield.zs, props.zs).
Menu: RSQ ShieldSaw. The main page has Shield (Start With Shield, Start in Hand, Show ShieldSaw, Shield Size), Fighting
(Shield Blocks, Perfect Block, Blocked Shots, Shield Bash, Wall Slam, Catch on Return) and Controls (the key). A Test and
Debug page holds 84 rows. The MENUDEF has no preset rows. The ShieldSaw block in presets.py is partly stale
(ssq_speed_floor no longer exists; the throw rows went with ONE STANDARD THROW).

**Identity feature, must stay on:** the off-hand shield blocks and turns shots, and its swing-to-throw disc (ssq_guard 1,
ssq_deflect 1, ssq_catch 1).

## What a brand-new player meets
They carry the shield (ssq_start 1) but it is not in hand (ssq_start_drawn 0), and **the ShieldSaw key (ssq_draw) is
unbound**. Without RSQ Wheel's card or Tactical Rig's shoulder mount, a new player owns the ShieldSaw and has no way to
find or draw it. Zero setup = the mod is invisible.

### A. On screen / in the world all the time
| Item | Cvar = default (menu) | How it lands | Rec |
|---|---|---|---|
| Nothing while away | ssq_show 1 (Show ShieldSaw) draws it only when mounted on the Rig | Player never learns it exists | TEACH (Training Room must show the Wheel card / key) |
| Lock rings over monsters | ssq_locks 5, ssq_keep_marks 175 (Max Locks, Rings Kept) | Painted while off trigger is held, which also revs the saw. They stay 5 s after release, a bit long on screen | KEEP (SOFTEN Rings Kept to 105 if it feels cluttered) |
| Revved blades / spinning disc in hand | ssq_rev_tics 21 | Big moving object in the off hand while revving | KEEP |

### B. Happens to you by itself
| Item | Cvar = default (menu) | How it lands | Rec |
|---|---|---|---|
| Muzzle block: bullets crossing the plate are cancelled and fired back | ssq_hitscan_guard 1, ssq_hitscan_return 1 (Muzzle Block, Return Bullets) | Feels great. Strong defence | KEEP |
| Turned shots go Mirror Swing | ssq_deflect_aim 3 | Shots fly off at angles that depend on your walking and snap turns too (code read). Reads random to a new player; "Your Aim" (1) is more legible | SOFTEN: ssq_deflect_aim 1 (where you look) |
| Blocked melee: attacker stunned and shoved | ssq_melee 2 | Good | KEEP |
| Off Hand Switch: Keep Shield | ssq_yield_offhand 0 | Picking up an off-hand weapon puts the shield straight back, so the pickup seems to fail | TEACH |
| Block feedback buzz, spatial sound | ssq_feedback 1, ssq_spatial 1 | Good. Haptics go through A_QuakeEx (shield.zs:369), the same r_quakeintensity caveat as the Saber | KEEP (verify) |
| Hit stop, perfect-block slow motion | ssq_hitstop 0, ssq_perfect_slowmo 0 | Already off | KEEP off |

### C. Fires from a gesture you might do by accident
| Item | Cvar = default (menu) | How it lands | Rec |
|---|---|---|---|
| THROW with no button: an off-arm swing forward at >= 2.2 m/s within ~70 deg of gaze | (series throw; no row) | Any brisk forward swing of the shield arm, e.g. a punch-like block, sends the shield away. It returns and Catch on Return is on, so the cost is short, but it is the biggest "why did that happen" | TEACH (core move; don't hide it) |
| Bash on shove (1.3 m/s along the face, or a steady lean) | ssq_bash 1, ssq_bash_speed 45, ssq_bash_sustain 0.6 | Pushing the shield toward a monster to block bashes it. Always good for the player | KEEP |
| Perfect block on a 0.75 m/s move into the attack | ssq_perfect 1, ssq_perfect_speed 25 | A generous bonus | KEEP |
| Flick reload (gun main, shield off, barrel flicked down 45 deg) | none (BD22 rsq_flick) | Same as the Saber's | TEACH |
| Off trigger held = rev + paint, and the press clears old rings | — | Fine | KEEP |

### D. VR comfort
| Item | Cvar = default | How it lands | Rec |
|---|---|---|---|
| White additive bloom (SSQ_BlastBloom, scale 0.6) at the plate on a perfect block or a blast block | ssq_perfect 1; no visual cvar | The plate is 30-50 cm from the eyes. A bright white pop right in front of the face | KEEP, but consider a dimmer bloom when the contact point is within ~50 cm of the eyes |
| Wall slam / bash knockback | ssq_slam 1, ssq_bash_knock 1.35, ssq_bash_lift 2.5 | Moves monsters, not you | KEEP |
| No camera movement of the player by this mod | — | — | — |

### E. Difficulty
| Item | Cvar = default (menu) | How it lands | Rec |
|---|---|---|---|
| Disc tiers: <= 70 health bisected, <= 600 embedded and ground, else glance 40% | ssq_tiers 1, ssq_tier_fodder 70, ssq_tier_mid 600 | Zombies, shotgunners and imps die in one throw. Arcade | KEEP |
| Bash 10-40, grind 6 every 4 tics, wall slam 5-40 | ssq_bash_damage 1, ssq_grind_damage 6, ssq_slam_damage 1 | Strong melee | KEEP |
| Plate size (radius 29.2 cm, no padding) | ssq_plate_radius 29.2, ssq_sweep_pad 0, ssq_block_double 0 | Honest, small shield. New players will miss blocks | KEEP (TEACH) |
