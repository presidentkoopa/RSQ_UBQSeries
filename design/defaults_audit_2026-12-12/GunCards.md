# RSQ Gun Cards: defaults audit

Sources: GunCards/CVARINFO.txt, MENUDEF.txt, README.md.

**Identity feature (must stay on):** the small ammo card beside the wrist of the gun hand (`rsqgc_card 1`, Always).

**Presets:** none.

## A. On screen / in the world all the time
| What | cvar = default | Menu label | How it lands | Rec |
|---|---|---|---|---|
| Small card at the main-hand wrist: AMMO/MAGAZINE, rounds and reserve. The count turns green, yellow and red as it runs low | `rsqgc_card 1`, `rsqgc_lowwarn 1` | Show Cards: Always | The most natural way to show ammo in VR | KEEP |
| An empty magazine with rounds in reserve switches between RELOAD in red and a red 0 every 52 tics until you reload | (no cvar) | (no row) | A clear prompt that only blinks slowly | KEEP |
| The cards breathe (opacity 82-100% every 2 s), in glass | `rsqgc_alive 1`, `rsqgc_look 1`, `rsqgc_alpha 0.85` | Cards Alive (T&D) / Material | The pulse is slight, right at the hand | KEEP |
| The same ammo is also on Gun Bonsai VR's bottom row and BD22's status bar | BD22 `rsq_hud_noammo` / `rsq_hud_nohp` (not this mod's) | Hide HUD Ammo / Hide HUD Health | The player sees the ammo in three places | Recommend the series turns one of them off by default (owner's call); TEACH |
| Off-hand small card, only for packs that ship one | (no cvar) | | | KEEP |

## B. Happens to you by itself
| What | cvar = default | Menu label | How it lands | Rec |
|---|---|---|---|---|
| Weapon Condition: big hits wear guns. Worn guns backfire, misfire and fire at a different rate | `rsqgc_cnd 0` | Weapon Condition | Off by default. Good: it would be the most punishing system for a new player | KEEP off |
| "+N" in the reserve's place after a pickup, 52 tics | `rsqgc_plus_tics 52` | Pickup Note (T&D) | Small and useful | KEEP |

## C. Fires from a gesture
| What | cvar = default | How it lands | Rec |
|---|---|---|---|
| Watch check: turning the back of either wrist toward your eyes shows the watch card. There is no hold and no stillness test (the README says it fires "meant or not": a fist with the back of the hand up, a canted gun) | `rsqgc_watch 1` (On Check), `rsqgc_linger 70` | It only shows a card for 2 s, so an accidental one does no harm. Miniboss's Start Fight card uses the pulse check (inside of the wrist), which is a separate test | KEEP, TEACH |

## D. VR comfort
No risks found. Everything is drawn at the hand. Card Glow is off and Tilt to Eyes is off.

## E. Difficulty / numbers
None while Weapon Condition is off. If it is turned on, its defaults (`_bighit 20`, `_wear 3`, Lose Gun at 0 off) are mild.
