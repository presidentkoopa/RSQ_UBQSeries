# RSQ SlowMo: defaults audit

Sources: SlowMo/CVARINFO.txt, SlowMo/MENUDEF.txt, SlowMo/KEYCONF.txt, SlowMo/README.md, zscript/rsqsm (clock.zs Trigger, start.reward and RSQSM_Buzz; down.zs DropK and LowView).

**Identity feature (must stay on):** your own slow motion, switched on and off with the wrist cross, while your hands and guns
stay at full speed (`rsqsm_gesture 1`, `rsm_depth 0.25`, `rsqsm_rounds 1`).

**Presets:** presets.py defines an Ease preset (`RSQSM_P_Ease`: Snap / Standard / Gradual), but SlowMo's MENUDEF has no
`// PRESETS` block, so the player never sees it.

**Keys:** Slow Motion and Crisis Dive have no default bind. With zero setup the wrist cross is the only way to start slow
motion yourself, and the Crisis Dive cannot happen at all.

## A. On screen / in the world all the time
| What | cvar = default | Menu label | How it lands | Rec |
|---|---|---|---|---|
| Adrenaline bar (blue) left of the Score bar, with a white tick at 25 | `rsqsm_storebar 1` | Stored Bar (T&D) | The new player does not know what it is, and it starts empty | TEACH |
| Green countdown bar with a cause word, during automatic slow motion only | `rsqsm_cdbar 1`, `_cdbar_anim 1`, `_cdbar_size 1.5` | Countdown Bar / Bar Animation | Useful, but the animation (sweeping band, breathing edge, glint) is more motion at the top of the view | SOFTEN: `rsqsm_cdbar_anim 0` |
| Shot trails, and wakes behind slowed missiles, while time is slowed | `rsqsm_trails 1`, `rsqsm_wakes 1` | Shot Trails / Missile Wakes (T&D) | They only show in slow motion and look cool | KEEP |

## B. Happens to you by itself
| What | cvar = default | Menu label | How it lands | Rec |
|---|---|---|---|---|
| **DOWN (Last Stand):** a monster's killing hit holds you at 1 HP. The world runs at 5% speed and you move at a third of your speed. The world turns grey with a blood-red fog (0.6), RSQ Glow In The Dark turns the map red, DarkDoomZ goes to Black, red-alert music and a heartbeat play, a 9 s DEATH IN clock runs with chevrons and a turn marker, and if the monster is out of range a copy of it is spawned in view | `rsqsm_down 1`, `_down_bw 1`, `_down_bw_red 0.6`, `_down_redmap 1`, `_down_ddz 1`, `_down_music 1`, `_down_audio 1`, `_down_clock 9` | Last Stand (+ the T&D rows) | It comes before any Score life, so it is the first thing that happens at the player's first "death". It is the heaviest sensory event in the series, and it arrives with no warning | KEEP, TEACH first. SOFTEN the parts: `rsqsm_down_ddz 0` (no forced darkness on top of the grey), `rsqsm_down_bw_red 0.3` |
| Heavy Hit Slowdown: 3 s of slow motion when one tic takes 75% of your max health from a big monster or a special hit | `rsqsm_trig_heavy 1`, `_heavy_pct 75`, `_heavy_cool 3` (No Limit) | Heavy Hit Slowdown | Rare and readable. With no cooldown it can repeat in a Boss fight | SOFTEN: `rsqsm_heavy_cool 0` (once per 20 s) |
| Barrel triggers: a barrel within 2 m, a barrel kill of 2 or more, or a chain reaction gives 3 s at quarter speed | `rsqsm_trig_barrel_near/_multi/_chain/_lock 1`, `rsqsm_blast_ms 3000` | Barrel Near You / Multi Kill / Chain Reaction / Locked Barrel (T&D) | Doom maps are full of barrels, so this is the most common surprise slow. The 25 s shared cooldown limits it | SOFTEN: `rsqsm_trig_barrel_near 0` (keep the kill and chain cues, which reward play) |
| Score's life up (2.5 s) and life spent (5 s) slow motion, with no shared cooldown | `rsqsm_trig_life 1` | Score New Life (T&D) | Comes at random from the player's point of view | KEEP the life spent (5 s, a save). SOFTEN the life earned to 1 s; there is no cvar for its length, so this needs a code change or the switch |
| Automatic triggers from other mods (Score's big moments, Gun Bonsai VR, Boss landing, others) | `rsqsm_trig_score/_gbvr/_auto_miniboss/_auto_other 1`, `rsqsm_auto_cooldown 25` | (T&D) | The 25 s cooldown keeps them from repeating | KEEP |
| Haptics: rumble on toggle, near misses and DOWN | `rsqsm_haptics 1` | Haptics | Good feedback. The rumble is sent through `A_QuakeEx` (QF_WAVE, small amplitude); see D | KEEP |
| Adrenaline: a new game starts with an empty meter, and 25 is needed to start | `rsqsm_adrenaline 1`, `_adr_min 25`, `_adr_kill 12` | Adrenaline | The player's first wrist cross gives a buzz and an "oof" and nothing happens. That is confusing | TEACH (3 kills fill enough) |

## C. Fires from a gesture
| What | cvar = default | How it lands | Rec |
|---|---|---|---|
| Wrist cross: hands crossed within 16 cm, 12-60 cm in front of the eyes, held 12 tics | `rsqsm_gesture 1`, `_gesture_gap 0.16`, `_gesture_hold 12` | It can fire by accident from a boxing guard (RSQ Melee) or a hand crossing to steady a gun. It is a toggle, so slow motion then stays on until the meter runs out | KEEP, TEACH |
| Reload slow motion | `rsqsm_reload 0` | Off by default | KEEP off |

## D. VR comfort
| What | cvar = default | How it lands | Rec |
|---|---|---|---|
| Slow Me Too: your walking, jumping and falling slow with the world | `rsqsm_me 1`, `_me_ratio 1.0` | Your locomotion changes speed without you choosing it, and a jump or fall gets floaty. Slower is less sickening than faster, but it is still vection you did not cause | SOFTEN: `rsqsm_me_ratio 0.5` |
| Slow Fall on going DOWN: you sink in slow motion for about 1 s | `rsqsm_down_slowfall 1` | Only your own speed changes. Lower View (the view dropping to 40%) is off | KEEP |
| Lower View when DOWN | `rsqsm_down_kneel 0` | Off by default (the owner's choice) | KEEP off |
| Grey world, red fog and DarkDoomZ Black while DOWN | see B | A large, sudden drop in colour and brightness over the whole view. Grey fades in over 1 s | SOFTEN DarkDoomZ to 0 (above) |
| Colour Drain while slowed | `rsqsm_drain 0` | Off | KEEP off |
| Crisis Dive: a forced leap, the world at 10%, about 3 s in the air | `rsqsm_trig_dodge 1`, `rsqsm_dodge_leap 16`, `_dodge_air 1.5` | Strong forced movement. It needs a key, and no key is bound by default | KEEP (opt-in through the bind); TEACH that it is strong |
| Rumble through `A_QuakeEx` | `rsqsm_haptics 1` | QuestZDoom sends quakes to the controllers. Check on the headset that the view never shakes | Verify |

## E. Difficulty / numbers
| What | cvar = default | How it lands | Rec |
|---|---|---|---|
| World speed in held slow motion: 0.25 | `rsm_depth 0.25` | Strong but clear | KEEP |
| Enemy hitscan becomes slow rounds you can dodge | `rsqsm_rounds 1`, `_round_speed 14` | Makes the game easier and plays to VR's strengths | KEEP |
| DOWN: 9 s clock (6 s, then 3 s on later DOWNs); getting up gives 100/66/33% health | `rsqsm_down_clock 9` | A forgiving second chance, but the 9 s are hard to use while learning the grey-world screen | KEEP (TEACH) |
