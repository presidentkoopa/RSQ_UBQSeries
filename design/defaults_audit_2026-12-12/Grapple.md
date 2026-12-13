# RSQ Grapple: defaults audit

Sources: Grapple/CVARINFO.txt, MENUDEF.txt, README.md, KEYCONF.txt, zscript/rsqgr/core.zs and input.zs, and the
2026-12-12 code read (G1, G3). Menu: RSQ Grapple. Main page: Aim Assist, Double Jump Always, Ledge: Floor Tops Count;
Controls: Hook Hand, Aim Dot, Fire Hook (key). Test and Debug: Aim Trim, Firing Line, Gun Bore, Range. The MENUDEF has
no preset rows. The Grapple block in presets.py is stale (rsqgr_reel_speed, rsqgr_pump, rsqgr_slide_speed and
rsqgr_mass_max no longer exist).

**Identity feature, must stay on:** hook a monster, fly to it, KICK and bounce up to chain the next one (Fire Hook).

## What a brand-new player meets
**Fire Hook is unbound** (KEYCONF: "No default bind"), so the hook itself never fires. Two things are still live with
zero setup: the Aim Dot and Double Jump Always.

### A. On screen / in the world all the time
| Item | Cvar = default (menu) | How it lands | Rec |
|---|---|---|---|
| Aim Dot: a cyan particle (gold on a monster) where the off hand's line bites, up to 780 units | rsqgr_aim_dot 1 (Aim Dot) | Drawn every tic the hook is idle (input.zs RSQGR_AimDot: no check for a bound key or a hook item). A brand-new player has a mystery dot on their off hand from the first tic, for a tool they can't fire. It also sits next to Laser Sight's green off-hand dot, two dots on one hand | OFF BY DEFAULT, or show it only once Fire Hook is bound (better) |
| Kick count, "KICK!", mark rings (with VisualRewards) | — | Only after hooking | KEEP |

### B. Happens to you by itself
| Item | Cvar = default (menu) | How it lands | Rec |
|---|---|---|---|
| Slow motion on each kick (1.5 s, then 0.3 s less per link), +0.5 s double jump, Chain Cancelled fall in slow motion | constants SLOW_FIRST 1.5, SLOW_STEP 0.3. No Grapple row | Core to the chain's fun, but only after a hook | KEEP (TEACH) |
| Kicked monster stunned | — | Good | KEEP |

### C. Fires from a gesture you might do by accident
| Item | Cvar = default (menu) | How it lands | Rec |
|---|---|---|---|
| Double Jump Always: one extra ~1.5 m jump on any jump press in the air | rsqgr_dj_always 1 (Double Jump Always) | Live with no bind. Tapping jump twice, or jump while Saber's Force Jump is holding you up, adds a surprise 1.5 m rise. Arcade-fun, but unasked | TEACH (it's arcade; keep it, and show it) |
| Air spike: both hands swung down >= 3 m/s while flying to / just after a kick | constants | Only mid-chain | KEEP |
| Fire Hook | unbound | No accident possible | — |

### D. VR comfort (all opt-in: they need Fire Hook bound, but they are the strongest forced movement in these six mods)
| Item | Cvar = default | How it lands | Rec |
|---|---|---|---|
| Fly-to-monster pull at max(20, dist/12) u/tic, up to 65 u/tic (~65 m/s) at Range 780 | rsqgr_range 780; PULL literal | Very fast forced locomotion | SOFTEN: cap the pull at ~30 u/tic (code literal), or ease it in |
| G1: a pull that ends without a kick (target dies, wall) keeps the full pull speed, with keepmomentum on, so you sail and skid | (bug) | Uncontrolled forced movement, the worst comfort case here | Fix before any default ships |
| Wall fling (harder the farther the bite), ledge snap (9 tics), kick bounce (~1.5 m up and away) | rsqgr_ledge_tops 1 | Expected, fun, short | KEEP / TEACH |
| Slow-motion fall after Chain Cancelled | constant | Long slow fall in VR | KEEP (TEACH) |
| 460 chain-link sprites per claw (G3), stackable | rsqgr_range 780 | Frame drops = comfort on Quest | (fix) |

### E. Difficulty
| Item | Cvar = default | How it lands | Rec |
|---|---|---|---|
| Kick 30 damage + stun; Aim Assist snaps the hook to a marked monster within 10 deg in the air | rsqgr_aim_assist 1 | Friendly | KEEP |
| Range 780 (~23 m) | rsqgr_range 780 | Fine | KEEP |
