# RSQ FnF (FlashFlare): defaults audit

Sources: FlashFlare/CVARINFO.txt, MENUDEF.txt, README.md, zscript/rsqff (burn.zs Lamp, battery.zs). Menu: RSQ FnF
(Flash and Flare). Main page: Flares (Flares, Light It By, Burn Time, Show Flare, Show Hand, Start With, Boxes in Levels,
Shoot Out Flares) and Flashlight (Flashlight, Show Flashlight, Beam Size, Beam Colour, Battery Never Drains, Bones Drop
Battery Bits). Test and Debug holds the rest. No presets.

**Identity feature, must stay on:** take a flare from the chest pocket, strike it (flick or trigger), throw it to light
the room (rsqff_on 1, rsqff_light_by 2).

## What a brand-new player meets
2 flares in the pocket (rsqff_start 2), a flare and a flashlight hanging at the chest, up to 2 boxes of 6 per map. The
flashlight sits on its clip, off. Nothing happens until the off hand grips at the chest. No keys.

### A. On screen / in the world all the time
| Item | Cvar = default (menu) | How it lands | Rec |
|---|---|---|---|
| Flare hanging at the chest pocket; flashlight on its clip | rsqff_show_flare 1, rsqff_show_torch 1 (Show Flare, Show Flashlight) | Good "reach here" cues when looking down | KEEP |
| Flare boxes in maps | rsqff_scatter 1, rsqff_boxes 2 | Fine | KEEP |
| Battery meter on the flashlight body; "No flares left" toast | rsqff_fl_batt 3 | Only while in use | KEEP |

### B. Happens to you by itself
| Item | Cvar = default (menu) | How it lands | Rec |
|---|---|---|---|
| Flashlight battery drains: 3 minutes from full, dims at half, narrows and flickers when low, clicks off empty | rsqff_fl_batt 3, rsqff_fl_batt_inf 0 (Battery Never Drains: Off) | A survival-horror chore in an arcade game. It recharges while off, but a first-timer just sees the light dying | SOFTEN: rsqff_fl_batt_inf 1 (Never Drains) for arcade, or at least rsqff_fl_batt 6 |
| Flare supply: 2 at start, no refill per level | rsqff_start 2, rsqff_pocket 0 (Refill Each Level: Off) | Scarce; players will hoard rather than throw | SOFTEN: rsqff_pocket 1 (top up to 4 each level) |
| Lit flare in hand burns down 60 s, then drops and the off hand gets back its weapon | rsqff_burn 60 | Fine | KEEP |
| Brutal Doom: thrown flare sets small monsters burning | rsqff_boost_pct 25 | Good | KEEP |

### C. Fires from a gesture you might do by accident
| Item | Cvar = default (menu) | How it lands | Rec |
|---|---|---|---|
| Off grip within 11 cm of the pocket (or 8 cm of the clip) takes a flare / the flashlight | rsqff_pocket_r 0.11, rsqff_fl_clip_r 0.08, rsqff_keys_off "443 436" | Gripping near the chest (two-hand steadying, Rig holsters) can pull a flare. The take waits out a steady. Low cost (grip again puts it back) | TEACH |
| Strike flick (>= 1.4 m/s down) lights an unlit flare | rsqff_light_by 2 (Either), rsqff_strike 1.4 | The intended move. Lighting by accident only costs a flare | KEEP |
| Throw on trigger release at >= 2.2 m/s | series throw | The trigger that lit it counts as "held", so lighting by trigger and then swinging throws it. Intended | TEACH |
| Grip and trigger are not eaten | — | They still do their other jobs | KEEP |

### D. VR comfort
| Item | Cvar = default | How it lands | Rec |
|---|---|---|---|
| Strike sputter: for 24 tics the light radius jumps randomly 0.25-0.95 every 2 tics (~17 Hz), at the hand | literal in burn.zs Lamp (sput); rsqff_flicker does not apply during it | A strong strobe of the whole room's light, from right in front of you, every time a flare is lit. 17 Hz is in the photosensitive band | SOFTEN (code): narrow it to 0.6-0.95 and step every 4 tics |
| Steady flicker: ±7% random walk every 4 tics, clamped 0.86-1.06 | rsqff_flicker 4, rsqff_radius 140 | Gentle, reads as fire | KEEP |
| Low-battery dim and flicker (every 35 tics, faster under 20%) | rsqff_fl_batt 3 | Mild | KEEP (gone if Never Drains) |
| Flashlight light jumps step to step at 35 Hz (README Limits) | — | Slight judder on fast hand turns | KEEP |

### E. Difficulty
| Item | How it lands | Rec |
|---|---|---|
| Flare hit 4 damage; with Brutal Doom, burn 90 over 5 s on small monsters | A utility, not a weapon | KEEP |
