# RSQ Optimization (folder Gore, formerly RSQ Gore): defaults audit

Sources: `Gore/CVARINFO.txt`, `MENUDEF.txt`, `README.md`, `zscript/rsqgo/manager.zs`. No presets (Gore is not in
`tools/rsmenu/presets.py`). The menu is Options > Radiant Silvergun Options > RSQ Optimization.

**Identity feature (must stay on):** `rsqgo_on` = true ("Gore Takeover"). This is Brutal Doom's look at a fraction of
the cost (on the rig, 71-75 fps where Brutal Doom's own gore ran at 46-56). Every other row depends on it.

**What a brand-new player meets with zero setup:** Brutal Doom's gore at full amount and a bit bloodier than Brutal
Doom plays it (`rsqgo_spray_level` = 2, Normal; BD itself plays Low on this setup). Blood stays on floors and ceilings.
Ceiling drips, blood splashes on the view, bullet impacts and holes, monster bullets as visible rounds. The **PC**
budget set is on, even on a Quest.

## A. On screen / in the world all the time

| Item | Cvar = default | Menu label | How it lands on a first-time player | Rec. |
|---|---|---|---|---|
| Meat and limbs from every death | `rsqgo_amount` = 2 | Gore: All | It's Brutal Doom, so this is expected. | KEEP |
| Blood sprays, mist, arterial jets | `rsqgo_fx` = 2 | Spray And Mist: All | Expected. Heavy in a big fight. | KEEP |
| Blood that stays (floor spots and pools, ceiling spots) | `rsqgo_residue` = 2, `rsqgo_drips` = on | Blood That Stays: All, Ceiling Drips | The map keeps a record of the fight. Drips keep moving overhead. | KEEP |
| Blood per hit | `rsqgo_spray_level` = 2 | Test and Debug: Blood Level Normal | More than Brutal Doom actually plays here (Low). The owner chose this on purpose. | KEEP |
| Bullet holes, sparks, smoke | `rsqgo_fx_impacts` = on, `rsqgo_fx_marks` = 512 | Bullet Impacts | Brutal Doom's look. | KEEP |
| Monster bullets and hitscans drawn as flying rounds | `rsqgo_rounds` = on, `rsqgo_rounds_hitscans` = on, speed 80 | Monster Rounds, Hitscans Become Rounds | You see the shot coming. This reads well in VR. | KEEP |

## B. Happens to you by itself

| Item | Cvar = default | Menu label | How it lands | Rec. |
|---|---|---|---|---|
| Blood splashes on your view when you stand near a hit | `rsqgo_screen` = on (user) | Screen Blood | Brutal Doom's BloodSplasher. Gore gives the splash item to any player within its radius who can see the hit (`manager.zs` GiveScreenBlood). In a headset the splat sits on your face. It hides the room in melee, and melee range is where VR players fight. | OFF BY DEFAULT |
| Bloody boots | `rsqgo_smear_all` = off | Smear Everyone | Only the first player. Harmless. | KEEP |

## C. Fires from a gesture

None. This mod has no keys and no gestures.

## D. VR comfort risks

| Item | Cvar = default | Menu label | How it lands | Rec. |
|---|---|---|---|---|
| Screen Blood (above) | `rsqgo_screen` = on | Screen Blood | A splat locked to your face, which comes back every close kill. In VR that is the classic thing that feels wrong. | OFF BY DEFAULT |
| PC budgets on a Quest | `rsqgo_platform` = 0 | Platform: PC | The series is built for standalone Quest (BD22 VR README: "built for standalone Quest"). At PC the budgets are 192 flying chunks, 512 floor spots and a 50% particle share, and the frame-time guard is off (`rsqgo_guard_pc` = off). Dropped frames in a 100-monster fight are a comfort problem in a headset. The README says Quest tuning "has not been tuned in a Quest headset". | SOFTEN: `rsqgo_platform` = 1 (Quest), until there is a check that detects the platform. PC VR players switch it up. |

## E. Difficulty / numbers

| Item | Cvar = default | Menu label | How it lands | Rec. |
|---|---|---|---|---|
| Monster hitscans become dodgeable rounds | `rsqgo_rounds_hitscans` = on, `rsqgo_rounds_hitscan_speed` = 80 | Hitscans Become Rounds, Hitscan Round Speed | Easier and fairer: you can step out of a chaingunner's line. Arcade-friendly. | KEEP and TEACH (show a round being sidestepped) |
| Hand-back distance | `rsqgo_rounds_near` = 448 | Hand Back Distance | Near you, every bullet is Brutal Doom's own, so ShieldSaw, Melee and Distance Grab can still catch it. Nothing to notice. | KEEP |

## Biggest comfort risks

1. Screen Blood: Brutal Doom's view splats, locked to your face in VR. It is on by default and fires on every close hit.
2. Platform defaults to PC on a Quest-first series. Frame drops in big fights are the comfort risk. The Quest set exists but is untuned.
