# RSQ Score: defaults audit

Sources: Score/CVARINFO.txt, Score/MENUDEF.txt, Score/README.md, zscript/rsscore (handler.zs, crit.zs), tools/rsmenu/presets.py, SlowMo/zscript/rsqsm/clock.zs (how Score's slow-motion requests are let in).

**Identity feature (must stay on):** the score line with its named bonus rows and the reward bar that pays a Score life
(`rs_score_hide 0`, `rs_score_rewardtypes 3`, `rs_score_bonustime 35`).

**Presets:** Score's MENUDEF has no `// PRESETS` block, so presets.py writes nothing into it and the player sees no preset row.
The Score entries in presets.py are also out of date. "Large" sets `rs_score_scale 150`, which is the same as the default,
so Standard and Large are the same choice. The label "Top Right" is defined as the defaults (`x 50, y 13`), and that spot
is the top centre; the entry called "Top Centre" is `50/10`. Fix these before the block is added.

## A. On screen / in the world all the time
| What | cvar = default | Menu label | How it lands on a new player | Rec |
|---|---|---|---|---|
| Score line at the top centre: "Score:" and total, reward bar, one Doomguy face per life | `rs_score_hide 0`, `rs_score_scale 150`, `x 50 / y 13` | Show Score / Size | Easy to read. It sits between the two Gun Bonsai VR gauges, with SlowMo's bars on its left and the Boss meter on its right, so the top of the view is a crowded strip | KEEP |
| The word "Score:" breathes, blue to warm, every 2 s | `rs_score_alive 1`, `rs_score_letters 0` | Living Label (Test and Debug) | Constant colour movement in the middle of the view, and the player learns nothing from it | SOFTEN: `rs_score_alive 0` |
| Bonus rows in three columns under the bar, 35 tics each, growing while shown | `rs_score_bonustime 35` | Bonus Time (T&D) | This is the fun of the mod. In a fight with many modifiers several rows stack at once | KEEP, TEACH what the rows mean (the Glossary) |
| DMG readout (gun damage multiplier) above the status-bar face | `rs_score_dmg 1` | Damage Readout | On the first map it shows "DMG X1.00", a number that means nothing to a new player | TEACH (or OFF BY DEFAULT until Rank first moves) |
| CRIT readout (crit chance %) under it, with a red flash when the chance resets | `rs_score_dmg_crit 1` | Crit Readout | One more number to watch, and it flashes | SOFTEN: `rs_score_dmg_crit 0` (the crit shots themselves already show the system) |
| Critical shots fly in cyan, with a Blue Flash sprite where they land | `rs_score_crit_colour 4`, `rs_score_crit_effect 3` | Crit Colour / Crit Effect (T&D) | Reads well, and the flash is drawn in the world, not over the view | KEEP |
| Wrist score | `rs_score_wrist 0` | Wrist Score | Off by default | KEEP off |

## B. Happens to you by itself
| What | cvar = default | Menu label | How it lands | Rec |
|---|---|---|---|---|
| Random crits: 15% of shots at the start, up to 40% with Crit Boost. A crit does x2 damage and stuns the monster for 50 tics | `rs_score_crit_enabled 1`, `_random_chance 0.15`, `_boost 1`, `_boost_cap 0.40` | Critical Hits / Crit Boost | Fun and generous, and it makes the game easier | KEEP |
| A sound on every crit ("ZX Clash") at full volume | `rs_score_crit_sound 1`, `rs_score_crit_vol 1.0` | Crit Sound / Crit Volume (T&D) | One shot in seven to one in three plays the same clang, so it gets noisy fast with a chaingun or shotgun | SOFTEN: `rs_score_crit_vol 0.5` |
| "CRIT CHANCE MAX 40%" / "CRIT CHANCE RESET" toasts | `rs_score_crit_boost_toast 1` | Boost Messages (T&D) | Text that comes and goes during combat | SOFTEN: `0` (the CRIT readout and the crits themselves show it) |
| Big-moment slow motion: 600 ms at 35% speed (Fatality, Swan Song and similar) | `rs_score_slowmo 1`, `_cooldown 6` | Slow Motion | Short and rewarding. SlowMo's shared 25 s automatic cooldown also limits it | KEEP |
| Hit-stop (the world stops for a beat on big kills) | `rs_score_hitstop 0` | Hit Stop | Off by default | KEEP off |
| Filling the reward bar: reward sound, the bar lights, the life sound, and SlowMo slows the world for 2.5 s, your own walking included | `rs_score_flash 1`; SlowMo `rsqsm_trig_life 1` | Bar Flash; SlowMo "Score New Life" | The 2.5 s slow arrives with no warning, about every 10,000 points, and ignores the automatic cooldown | TEACH (SlowMo can SOFTEN it, see SlowMo.md) |
| Spending a life: a fire column round you, a blast (384 damage), 5 s invulnerable, magazines refilled, 5 s of slow motion | `rs_score_revivefire 1`, `_reviveflash 0` | Revival Fire / Revival Tint | A big, readable save. The fire is close to your face, but the whole-view tint is already off | KEEP |
| Whole-view tints for a reward or a revive | `rs_score_rewardflash 0`, `_reviveflash 0` (master `rs_score_screenflash 1`) | Reward Tint / Revival Tint (T&D), Screen Flash | Both are off by default. Only the master switch is on | KEEP |
| You start a new game with 1 Score life, and the map keeps your lives and total | `rs_score_start_lives 1`, `rs_score_startmode 2` | Starting Lives / New Map Keeps | Forgiving, arcade feel | KEEP |

## C. Fires from a gesture
None. Score has no keys and no gestures. The only buttons it reads are each hand's fire and alt fire, to tell which hand shot.

## D. VR comfort
| What | cvar = default | How it lands | Rec |
|---|---|---|---|
| Score's slow-motion requests (big moments, life up 2.5 s, life spent 5 s) | `rs_score_slowmo 1`; SlowMo `rsqsm_trig_score 1`, `rsqsm_trig_life 1` | Time slows and so does your own walking (SlowMo's Slow Me Too). See SlowMo.md | TEACH |
| The breathing label in the middle of the view | `rs_score_alive 1` | Constant motion in the centre of view | SOFTEN (above) |
| The revival fire column | `rs_score_revivefire 1` | A bright burst right round you | KEEP; check its brightness on the headset |

## E. Difficulty / numbers
| What | cvar = default | How it lands | Rec |
|---|---|---|---|
| Head shots: +30 damage on small monsters and the blow again on big ones, demons included | `rs_score_hs_bonus 1`, `_hs_headless 1` | Generous. Makes VR aiming pay off | KEEP |
| Crits: x2 damage, a 50-tic stun, x2 on every other blow while the monster is stunned | `rs_score_crit_factor 2.0`, `_factor_r 2.0` | Strong. Together with Miniboss's colour bonus the player hits hard | KEEP |
| Rank multiplier on score, x2 at Rank 100 | `rs_score_rank_top 2.0` | Changes only the points, not the danger | KEEP |
| Kill bonus cap: 3x base | `rs_score_cap_kill 300` | Not visible to the player | KEEP |
| Reward bar: a life about every 10,000 points | `rs_score_interval 10000` | The owner's recent number. A life is fairly rare on short maps | KEEP |
