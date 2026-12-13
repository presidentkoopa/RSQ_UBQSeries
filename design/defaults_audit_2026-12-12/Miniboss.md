# RSQ Miniboss (menu: "RSQ Boss"): defaults audit

Sources: Miniboss/CVARINFO.txt, CVARINFO.ldlite, MENUDEF.txt, README.md, zscript (telegraph.zs, traits.zs, bigcard.zs, champions/handler.txt).

**Identity feature (must stay on):** the Boss fight you earn and call in. The meter fills, you press Use on the Start Fight
card, and the Boss lands with its thralls (`rsqmb_enabled 1`, `rsqmb_bf_callin 1`, `rsqmb_wristcard 1`).

**Presets:** none. The owner removed them on 11-04.

## A. On screen / in the world all the time
| What | cvar = default | Menu label | How it lands | Rec |
|---|---|---|---|---|
| Boss meter right of the Score bar. Full, it turns gold and beats, and RSQ Glow In The Dark's map glow beats red | `rsqmb_bf_hud 1`, `_bf_hud_size 1.5` | Show Meter / Meter Size (T&D) | Readable, but the beating map glow tints the whole world while you wait | KEEP the meter. TEACH what it means |
| "RANK nn" under the meter, flashing as it moves, plus RANK UP!/DOWN words and toasts | `rsqmb_rank_hud 1` | (no front row) | One more number at the top of the view, and it moves all the time | TEACH |
| Big Boss bar beside the meter | `rsqmb_ex 1` | Big Boss | A second bar the player cannot act on until four fights have happened | TEACH |
| Start Fight card on the inside of the off-hand wrist (shown at the pulse check) | `rsqmb_wristcard 1` | Wrist Card | Shows only when looked for. Grey until it can be used | KEEP |
| Champion icons, LegenDoom Lite after-images and pentagrams on legendaries | `champion_Icons 1`, `rsqmb_bossfx 0` (Light) | Boss Effects | Light is already the default | KEEP |

## B. Happens to you by itself
| What | cvar = default | Menu label | How it lands | Rec |
|---|---|---|---|---|
| The Boss comes by itself 60 s after the meter fills, even if you never call it | `rsqmb_bf_auto 60` | Arrives By Itself (T&D) | A new player who has never heard of the card gets a Boss fight on map 1 | KEEP (it is the mod), TEACH the card |
| The arrival: BOSS INCOMING! with a siren, 3 s of slow motion at 5% speed, the world dark (DarkDoomZ Black), 3+ thralls marked and landing at your sides and behind, the Boss landing in front at 1.25x size, Boss music crossfading over the level music | `rsqmb_arrival 1`, `_arr_stage 3`, `_bf_slowest 1`, `_bf_dark 1`, `_bf_music 1` | Arrival / Landing At Slowest / Landing In The Dark / Boss Music (T&D) | A great set piece, but very loud and it ends with monsters behind you | KEEP. SOFTEN: `rsqmb_bf_dark 0` (the slow motion and the markers are enough) |
| Telegraphed attack every 20 s (10 s at top Rank): a roar, the room goes red, a red fade on your view, 2 WEAK! points for 3 s | `rsqmb_tell 1`, `_tell_red 1`, `_tell_slow 20` | Telegraphed Attack | The wind-up is good arcade design. The whole-view red fade (A_SetBlend 0.25 for 24 tics) repeats all through the fight | KEEP the attack. SOFTEN the view fade: it shares the `rsqmb_tell_red` switch with the room glow, so it needs its own switch, or `0` |
| Camping pressure: stand within 4 m of one spot for 8 s and a thrall is sent straight at you | `rsqmb_camp 1`, `_camp_secs 8`, `_camp_radius 128` | Camping Pressure (T&D) | VR players who stand in place get punished for how they play | SOFTEN: `rsqmb_camp_secs 15` |
| Boss traits (SUMMONER!, CHARGER!, SHIELDED!, SPLITTER!) | `rsqmb_traits 1` + four switches | Boss Traits | One trait per Boss is fine, but CHARGER's stamps shake (A_Quake 3-4) | KEEP |
| VR Finisher: a melee strike on a downed or dazed monster gibs it, with a 1 s slow | `rsqmb_vrfin 1`, `_fin_slow 1.0` | (T&D) | A punch can cause slow motion you did not expect | KEEP |
| Champion poison gives a green view tint for 5 s at 0.33 | `champion_*` (only legendaries are champions: `champion_OverrideChance 0`) | (T&D) | Rare. A strong tint when it happens | KEEP (rare) |

## C. Fires from a gesture
| What | cvar = default | How it lands | Rec |
|---|---|---|---|
| Kiosk: pointing a hand at an offer takes over that hand's trigger, and a trigger pull buys | `rsqmb_kiosk 1`, `_kiosk_wait 2.0`, `_kiosk_range 3.0` | The kiosk opens only after you stand still for 2 s within 3 m, but then a reflex trigger pull spends gold | TEACH |
| Kiosk LUCKY: alt fire on an offer spends a **Score life** | (no cvar) | Losing a life to a stray alt fire is punishing | TEACH, and ask for a confirm (code) |
| Start Fight: Use while the gold card shows | `rsqmb_bf_callin 1` | It needs a deliberate Use, so the risk is low | KEEP |

## D. VR comfort
| What | cvar = default | How it lands | Rec |
|---|---|---|---|
| Arrival darkness (DarkDoomZ Black) plus 5% slow motion | `rsqmb_bf_dark 1`, `_bf_slowest 1` | A sudden change in brightness and in time together | SOFTEN `rsqmb_bf_dark 0` |
| Red view fade on every wind-up | `rsqmb_tell_red 1` | A repeated whole-view tint | SOFTEN (above) |
| Quakes: Big Boss card slam (A_Quake 7), CHARGER stamps (3-4) | (no cvar) | The code comment says QuestZDoom sends these to the controllers. Check on the headset that the view never shakes | Verify |
| Thralls land behind you | `rsqmb_arrival 1`, `_arr_front 60` | Forces you to turn round, which is good room-scale play. Snap-turn players will spin a lot | KEEP |

## E. Difficulty / numbers
| What | cvar = default | How it lands | Rec |
|---|---|---|---|
| Rank decides the difficulty: it rises with good play, and the map caps it from Green on map 1 up to Red | `rsqmb_rank_on 1`, `_rank_ceiling 1`, `_rank_start 0` | Adapts to the player. The ceiling stops a new player from climbing too fast | KEEP |
| Your damage +10% per colour, x1.5 for 10 s after a comeback | `rsqmb_power_step 0.10`, `_comeback_mult 1.5` | Keeps pace with tougher monsters | KEEP |
| Boss: 3 lives, each about 20 s of your damage. 3 thralls (plus up to 3 by tier), each thrall at x1.5 health and made legendary with LegenDoom | `rsqmb_lives 3`, `_boss_ttk 20`, `_thralls 3`, `_thrall_hp 1.5`, `_legend_thralls 1` | About a minute or more of fight. Legendary thralls (3x health, x2 damage once they transform) are a lot for a first fight | SOFTEN: `rsqmb_legend_thralls 0` |
| Big-attack damage 15 at tier 1; CHARGER hit 20 | `rsqmb_tell_dmg 15`, `_trait_chg_dmg 20` | Fair | KEEP |
| One Boss per map, never in the first 60 s, waits while your health is under 40 | `rsqmb_bf_cap1 1`, `_bf_first 60`, `_bf_minhp 40` | Good guard rails | KEEP |
| Fight Kill Rewards (VisualRewards) and finishers refill health in a fight | `rsqmb_fin 1` | Aggression pays, an arcade loop | KEEP |
