# RSQ VisualRewards: defaults audit

Sources: VisualRewards/pk3/CVARINFO.txt, pk3/MENUDEF.txt, README.md, pk3/zscript/rsqvr (killrewards.zs, banners.zs).

**Identity feature (must stay on):** damage numbers that jet off each hit, over the monster's HP bar (`rsqthp_dmg 1`, `rsqthp_on 1`).
Kill Rewards bits are the series' health and ammo economy, so they also stay on (`rsqgb_kr_enabled 1`).

**Presets:** none. The owner removed them on 11-04.

Note: the CVARINFO comment on `rsqvr_kr_other` says "one ammo roll in three". The code (`OTHER_SHARE`) and the README both say one in five. The comment is out of date.

## A. On screen / in the world all the time
| What | cvar = default | Menu label | How it lands | Rec |
|---|---|---|---|---|
| HP bar over every monster you have hit, kept while it lives, growing up to 2x at range | `rsqthp_on 1`, `_scale 0.3`, `_far 2.0` | HP Bars / Bar Size; Far Size (T&D) | Clear. In a big room you get a field of bars | KEEP |
| Tier gem, Champion icon and status markers beside each bar | `rsqthp_tiericons 1`, `_markers 1` | (T&D) | Small icons that a new player cannot read yet | KEEP, TEACH the gem colours |
| Damage numbers: a pop with a white flash, then a jet. A running total and an "xN" combo that shakes from x5. A kill slam. Up to 12 at once | `rsqthp_dmg 1`, `_dmg_pop 1`, `_dmg_total 1`, `_dn_combo 1`, `_dn_shake 1`, `_dmg_slam 1`, `_dmg_max 12` | Damage Numbers (+T&D) | This is the fun of the mod. Four layers per monster (number, total, xN, slam) is a lot at once | KEEP. SOFTEN: `rsqthp_dn_shake 0` (shaking text in VR) |
| HEADSHOT word: gold, with a jolt, colour cycling and bobbing letters | `rsqthp_dmg_head 1`, `_dn_cycle 1`, `_dn_flash 1` | Headshot Word (+T&D) | Rewarding | KEEP |
| Bits on the floor that blink out after 7 s (fullbright flashes, faster and faster) | `rsqgb_kr_vanish 0`, `_kr_life 7` | Bits Vanish As (T&D) | Many small flashing lights on the floor after every fight. Flicker in the lower view | SOFTEN: `rsqgb_kr_vanish 1` (Fade Out) |
| "+N" for every health, armour or ammo gain, flying to your wrist | `rsqthp_dmg_gains 1` | Gains on You (T&D) | Nice, but it fires on every bit picked up. In a big pickup burst it adds a lot of motion | KEEP |
| Invulnerability bar (magenta, with the god face) in the top stack | `rsqvr_invbar 1` | (T&D) | Shows only while you are invulnerable. Useful after a revive | KEEP |
| Drop words over LegenDoom drops, and words over monsters (GUARD!, TARGET!) | `rsqvr_lddrop 1`, `rsqvr_words 1` | (T&D) | They tell the player useful things | KEEP |
| Numbers kept out of your face (never nearer than about 1 m) | `rsqthp_dmg_comfort 1` | Out of Your Face (T&D) | A good default | KEEP |

## B. Happens to you by itself
| What | cvar = default | Menu label | How it lands | Rec |
|---|---|---|---|---|
| Every kill bursts into bits. Bits within 2 m fly to you: +25 health, +10 armour, +5 ammo each | `rsqgb_kr_enabled 1`, `_kr_magnet 2.0`, `_kr_chance 50`, mix 15/20/65 | Kill Rewards / Bits Fly to Me | A generous arcade economy. A VR player who stands still still gets the pickups | KEEP |
| Fight Kill Rewards: close or quick kills in a Boss fight drop extra health and armour | `rsqvr_fkr 1` | (T&D) | Aggression refills you | KEEP |
| Reward words (REVENGE!, REVIVE!, LEVEL UP!, 1UP) as signs in the world plus a toast low in the view | `rsqvr_rewardwords 0` (World), `rsqvr_toasts 1` | Reward Words (T&D) | Each reward is said twice (sign and toast). Fine | KEEP |
| Banners: BOSS INCOMING! (with a siren at full volume, heard everywhere), BOSS DEFEATED!, BOSS WINS! | `rsqvr_banners 1` | Banners | The siren is loud and is the loudest sound in the series' set | SOFTEN: play the siren lower (no cvar; the volume is 1.0 in banners.zs) |
| Scene music crossfades over the level music (Boss fight, DOWN) | `rsqvr_scene_music 1`, `_scene_volume 1.0` | Scene Music | Good drama. The level music fades to silence under it | KEEP |
| Arrival beams for monsters another mod brings in | `rsqvr_beams 1` | Arrival Beams (T&D) | Tells the player where a monster will appear | KEEP |
| Level-up slow motion | `rsqthp_lvl_slow 0` | (T&D) | Off by default | KEEP off |

## C. Fires from a gesture
None. VisualRewards reads no key, button, grip or hand pose.

## D. VR comfort
| What | cvar = default | How it lands | Rec |
|---|---|---|---|
| Blinking bits | `rsqgb_kr_vanish 0` | Flicker. Mild photosensitivity concern | SOFTEN to Fade Out (above) |
| Combo shake | `rsqthp_dn_shake 1` | Shaking text in the world | SOFTEN to `0` (above) |
| Numbers that grow with distance | `rsqthp_dmg_grow 0` | Off by default | KEEP off |

## E. Difficulty / numbers
| What | cvar = default | How it lands | Rec |
|---|---|---|---|
| A health bit is always +25; an Imp drops about 3 bits | `rsqgb_kr_amount 1`, `_kr_ratio_health 15` | Generous: health is rarely short. Arcade, not punishing | KEEP |
| Bits vanish after 7 s (gold after 20 s) | `rsqgb_kr_life 7` | Short enough to push the player to move | KEEP |
