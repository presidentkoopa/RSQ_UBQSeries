# RSQ Saber (QuestSaber): defaults audit

Sources: QuestSaber/CVARINFO, MENUDEF, README.md, zscript.txt (give/raise loop ~7000-7130, FlashAt 3286, haptics 881/3630).
Menu: Options > Radiant Silvergun Options > RSQ Saber. One page, with a Test and Debug sub page. The MENUDEF has no
preset rows ("no presets"). The Saber block in tools/rsmenu/presets.py is stale: it names cvars that no longer exist
(ubqs_glow_quality, ubqs_block, ...), so it should not be run against this mod.

**Identity feature, must stay on:** the main saber in slot 1 cuts from your real swing and blocks or turns shots you hold
it across (ubqs_on 1, ubqs_start 1, the swing cut plus the block).

## What a brand-new player meets (no Tactical Rig, no setup)

The main saber goes into inventory, slot 1, but is not selected. A **second, lit, humming red saber comes into the off
hand on its own** within 5 tics whenever the off hand is empty, even with a gun in the main hand (ubqs_dual_mode 2; the
"Put Away" start only works with Tactical Rig's holster, otherwise it sits in the off hand). So from tic 1 the off hand is
a live blade. It cuts, blocks, hums, lights the room, and also drives the grip outline and the flick reload.

### A. On screen / in the world all the time
| Item | Cvar = default (menu) | How it lands | Rec |
|---|---|---|---|
| Lit off-hand saber with its blade light and hum | ubqs_dual_mode 2 (Dual Sabers: On), ubqs_dual_start 0 (Second Saber Starts: Put Away, Test page), ubqs_lights_offhand 1 | You start with a lit sword in your off hand next to your pistol and didn't ask for it. Constant hum, and it takes the hand that flares, the shield, the grapple and grabs want | SOFTEN: raise the second saber by itself only while the main saber is drawn (small code change in the raise loop). Cvar-only fallback: ubqs_dual_mode 0 |
| Saber hanging at the main-hand hip | ubqs_show 1 (Show Sabers) | Useful "it's here" cue when looking down. Without the Rig it hangs at the main hip, the same hip as the Whip's coil (check they don't overlap) | KEEP |
| Force grip "could take" outline on a monster | no cvar (always on while the off hand is the off saber, Force hand or a fist) | A dim warm outline follows whatever the off hand points at. Easy to read as a bug. Also a perf cost (code read #2) | TEACH (better: show only while off alt fire is held) |
| Lock-on diamonds on monsters | ubqs_locks 5 (Lock On Targets, Test page) | Appear only while a saber hand's trigger is held. Gun-trained players hold triggers, so they show up a lot | TEACH |
| Hand on the hilt, Force hand mesh | ubqs_hilt_hand 1, ubqs_fhand_mesh 0 | Cosmetic, fine | KEEP |

### B. Happens to you by itself
| Item | Cvar = default (menu) | How it lands | Rec |
|---|---|---|---|
| Saber (and the Force) given and re-given | ubqs_start 1 (Start With Saber), ubqs_on 1 | Always carry it, slot 1 | KEEP |
| Off-hand saber auto-raised whenever the off hand empties | ubqs_dual_mode 2 | Drop a flare or holster a shield and a lit saber pops back. Surprising | SOFTEN (as in A) |
| Bare Force hand replaces an empty off hand while the saber is main | ubqs_force 1, ubqs_force_saber 1 (Force Only With Saber) | Fine once the off saber is put away | KEEP |
| Brutal Doom's sword and other mods' sabers swapped for this one | ubqs_bd_sword 1 (Sword Becomes Saber) | Invisible to most players | KEEP |
| Rumble on cut, clash, lock paint | ubqs_haptics 1 (Rumble: On) | Good feedback. It is sent through A_QuakeEx, which relies on r_quakeintensity being 0 in VR. A player with view shake on would get a camera shake on every cut. Verify the engine forces 0 | KEEP (verify) |
| Hit stop / parry slow motion | ubqs_hitstop 0, ubqs_parry_slowmo 0 | Already off | KEEP off |

### C. Fires from a gesture you might do by accident
| Item | Cvar = default (menu) | How it lands | Rec |
|---|---|---|---|
| Saber throw on trigger release while swinging (>= 2.2 m/s, within ~57 deg of gaze), or toward lock marks at >= 1 m/s | ubqs_locks 5; throw literals | Hold trigger, swing, let go: the saber leaves your hand. It comes back on its own and fire recalls it, so the cost is low, but it surprises people | TEACH |
| Force Push on main saber alt fire | ubqs_alt 1 (Force Push on Alt, Test page), ubqs_force 1 | An alt-fire press shoves the room back for 8 damage. Fun, cheap | KEEP / TEACH |
| Off-hand Push/Pull/Grip gestures while off alt fire is held | ubqs_force_gesture 2.0, ubqs_gesture_straight 0.55 | Only with alt fire held, so rarely accidental | KEEP |
| Flick reload: gun in main hand, off saber or Force hand in off, barrel flicked 45 deg down within 4 tics | no saber cvar (BD22's rsq_flick turns it off) | Lowering a gun sharply starts a reload. Shared with ShieldSaw | TEACH |
| Force jump: hold jump with a saber or Force hand | ubqs_force_jump 1 (Force Jump, Test page) | Jumps go higher and hold-to-float slows the fall. It changes how every jump feels. Stacks with Grapple's Double Jump Always | TEACH |
| Two blades crossed = clash / lock (crack, starburst, buzz) | no cvar | Happens whenever both hands come close, e.g. reaching for a holster | KEEP |

### D. VR comfort
| Item | Cvar = default | How it lands | Rec |
|---|---|---|---|
| Hit, block, clash and burn flashes: a white point light 56-80 radius for 3-4 tics, plus the white ClashFlash starburst sprite | no menu cvar (ubqs_flash fixed at 1) | They sit at the blade, often 30-60 cm from the eyes when blocking. Crossed blades in front of the face give the brightest pop | KEEP (TEACH crossing). Consider a dimmer starburst |
| Force Jump vertical boost / slow fall | ubqs_force_jump 1 | Gentle (slower fall), but it is an unexpected change to vertical motion | TEACH |
| Force Pull yanks monsters at you, Grip lifts them | ubqs_force 1 | Things fly at your face. Mild | KEEP |
| Smooth turning feeds false cuts (code read) | — | Not a comfort issue, a correctness one | (fix) |

### E. Difficulty
| Item | Cvar = default (menu) | How it lands | Rec |
|---|---|---|---|
| Cut damage | ubqs_damage 30 (Damage 15-60) | 15 for a slow swing, 30 at 20 u/tic, 60 for a hard one. A zombieman dies in one cut, an imp in 1-2. Arcade-strong | KEEP |
| Block width, bullet stop, return bolt 20 | ubqs_blade_width 1.5, ubqs_deflect_lead 3 | The blade stops hitscan too, so the off saber is a free shield. Generous, which suits arcade | KEEP |
| Swing to Cut | ubqs_swing_cut 8 (Test page) | About 8 m/s. Seated or small-room players may not reach it, though a sustained lean also cuts | KEEP, TEACH that lean/push cuts too |
| Training remote | ubqs_remote_level 2 | Menu button only | KEEP |
