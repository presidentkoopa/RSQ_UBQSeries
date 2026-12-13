# RSQ Whip: defaults audit

Sources: Whip/CVARINFO.txt (most rows RETIRED 2026-11-27, "tone this thing down"), MENUDEF.txt, README.md,
zscript/rsqwp/lash.zs (the two moves and their constants). Menu: RSQ Whip. Main page: Whip, Whip in Slot 1, Whip In,
Show Whip. Test and Debug: Hand on the Handle and the thong physics. No presets.
Note: lash.zs's header says "Code only: not compiled, not run". Whether the two moves have been played in a headset
should be confirmed before the Training Room teaches them.

**Identity feature, must stay on:** the Wide Swing, a big level swing that hits everything in a 120-degree fan (no
cvar, always on while the whip is held).

## What a brand-new player meets
The whip is given in slot 1 within a second and they are not switched to it (rsqwp_on 1, rsqwp_whip_weapon 1). It
shares slot 1 with the Saber. It hangs coiled at the main-hand hip (rsqwp_show 1). Nothing else happens until they
choose it.

### A. On screen / in the world all the time
| Item | Cvar = default (menu) | How it lands | Rec |
|---|---|---|---|
| Coiled whip at the main-hand hip | rsqwp_show 1 (Show Whip) | Good affordance. Without the Rig, the Saber's hip saber hangs at the same main hip (21 cm out, 84 cm down), so check they don't overlap | KEEP (check overlap) |
| Thong following the handle (physics rope, 1.8 m) | rsqwp_whip_bend/damp/drag 1.0, rsqwp_whip_smooth 0.8 | Only while held. Hits nothing | KEEP |
| Hand on the handle | rsqwp_hand_handle 1 | Cosmetic | KEEP |

### B. Happens to you by itself
| Item | Cvar = default | How it lands | Rec |
|---|---|---|---|
| Slow motion on every Wide Swing that hits (0.5 s) and every Ground Crack that lifts (1 s), asked of RSQ SlowMo | constants SWEEP_SLOW_MS 500, SHOCK_SLOW_MS 1000. There is no Whip row; only SlowMo's "Other / Unknown Mods" (rsqsm_auto_other 1) stops it | In a crowd, nearly every swing hits, so the world keeps dropping into slow motion. The owner asked for "slomo", but on every swing it becomes noise and a repeated time-scale of the view | SOFTEN: keep the Crack's 1 s (the owner's "contextual slowmo"). For the Wide Swing, add a cooldown (e.g. once per 3 s) or ask SlowMo only when the swing hits 2+ monsters. Add a Whip-side On/Off row |
| Whip moved to the Whip In hand if it lands in the other | rsqwp_whip_hand 0 | Invisible | KEEP |

### C. Fires from a gesture you might do by accident
| Item | Cvar = default | How it lands | Rec |
|---|---|---|---|
| Wide Swing: 70 deg of hand bearing in 8 tics at >= 2 m/s | constants | It is the move, and with the whip out a casual arm sweep does it. Harmless to the player | KEEP / TEACH |
| Ground Crack: hand down >= 1.6 m/s then stopped within 4 tics | constants FLICK_MPS 1.6 | Dropping the arm sharply (e.g. to holster) launches every monster within 3 m into the air plus slow motion | TEACH |
| Snap/stick/head turns are ignored (8-tic skip) | TURN_SKIP 20 | Good | KEEP |

### D. VR comfort
| Item | How it lands | Rec |
|---|---|---|
| The slow-motion asks above (the view time-scales through SlowMo, with SlowMo's own look) | The main comfort item for this mod: frequent, short, player-triggered | SOFTEN as in B |
| No camera or player movement by the whip | — | — |

### E. Difficulty
| Item | How it lands | Rec |
|---|---|---|
| Wide Swing 8 damage, push 7 u/tic, flinch; Ground Crack 0 damage, lift ~1.5 m | Crowd control, not a killer. Fine as a utility weapon | KEEP |
