# RSQ Monsters: defaults audit

Sources: `Monsters/CVARINFO.txt`, `CVARINFO.plusex`, `MENUDEF.txt`, `README.md`, and code where noted. No presets
(Monsters is not in `tools/rsmenu/presets.py`). The menu is Options > Radiant Silvergun Options > RSQ Monsters.

**Identity feature (must stay on):** the colour ladder: `rsq_mon_bdtier` = true ("Tiers"). It is what makes
`rsq_mon_worldtier` ("Monster Tier") mean anything, and RSQ Miniboss's Rank drives it.

**What a brand-new player meets with zero setup:** Brutal Doom's and XMVE's own monsters (`rsq_monster_set` = 1,
"BD22 XMVE") at Common (`rsq_mon_worldtier` = 1). At Common the tier kit changes nothing: no extra health, damage or
powers. The kits switch on only when the tier rises. With the default series load, RSQ Miniboss's Rank (`rsqmb_rank_on`
= true, Rank Ceiling on: Green on map 1) raises it after a Boss is won. Boss fights take their Boss and thralls from
Colourful Hell (`rsq_mon_bf_boss` = 1). So the first ColorfulHell monsters a player sees are in a Boss fight.

## A. On screen / in the world all the time

| Item | Cvar = default | Menu label | How it lands on a first-time player | Rec. |
|---|---|---|---|---|
| Monsters painted in their tier colour | `rsq_mon_art` = on, `rsq_mon_bdtier` = on | Painted Colour Art, Tiers | At Common: nothing to see. Once Rank moves the tier, a coloured monster tells you at a glance it is tougher. | KEEP |
| Tier gem floating over every monster | `rs_ch_colorblind` = 0 | Tier Icons | Off. Good: a gem over every head would be noise. | KEEP (off) |
| "A chill runs down your spine" in the log | (no cvar; `RS_EXAnnounce.zs`) | none | Only when an EX boss arrives. A single line is a good arcade warning. | KEEP |
| End of Time countdown (300, 200 ... 10..1) with a clock | (no cvar; `plus/RS_PlusEX.zs`) | none | Only the White Arch-vile EX (a Big Boss at the top of the ladder). A new player won't meet it. | KEEP |

## B. Happens to you by itself

| Item | Cvar = default | Menu label | How it lands | Rec. |
|---|---|---|---|---|
| The whole map changes colour after a Boss (tier step) | `rsq_mon_worldtier` (written by Miniboss Rank), `rsq_mon_bdtier` = on | Monster Tier / Tiers | Within 8 tics every monster flashes full bright in its new colour (every 3 tics for 5 to 25 tics, so the room ripples), then it is stronger. A good "level up the world" beat, as long as the player knows why it happens. | TEACH |
| Health on a tier change | `rsq_mon_retier_health` = 1 | On Tier Change: Instant Full | A monster you hurt keeps its lost share on a flashed change. Fair. | KEEP |
| Kit powers from Green up: acid patches (5 hp/s), Blue zap (8), Cyan ice (you at half speed for 1 s), Yellow sets you alight, FireBlu death blast (64), Red rage | (built into each tier) | none | These appear one colour at a time as Rank climbs, which teaches them. The Cyan slow (half speed for 1 s) and the FireBlu death blast are the ones that feel unfair if nobody warned you. | TEACH (Cyan slow, FireBlu blast) |
| Boss's monsters come from Colourful Hell | `rsq_mon_bf_boss` = 1, `rsq_mon_bf_thralls` = 0 | Boss From: ColorfulHell, Thralls From: As Boss | The Boss fight looks and plays different from the map (owner's call, 11-13: "CH stuff for encounters and minibosses"). It sets fights apart. | KEEP |
| Black / White bosses and EX bosses | `rs_ch_blackboss` = 1, `rs_ch_whiteboss` = 1, `rs_ch_exboss` = 1 | Black Boss, White Boss, EX Bosses: Rare | Only at the top of the ladder (a Boss is two colours above the Monster Tier). Not first-hour content. | KEEP |
| Extra colours (Cyan, Brown, Abyss, FireBlu, Gray) in ColorfulHell spawns | `rsq_mon_ch_extras` = 0 | Extra Colours: Off | Off. Fewer odd rules to learn. | KEEP (off) |
| Lead-aimed shots, Cyan dodge-hops | `rs_ch_intercept` = 0 (on), `rs_ch_cyanbounce` = 0 (on) | Test and Debug only | ColorfulHell monsters only (Boss fights). Harder, but the player only meets them in a set piece. | KEEP |

## C. Fires from a gesture

None. Monsters has no keys and no gestures. The Test and Debug spawn rows are menu buttons.

## D. VR comfort risks

| Item | Cvar = default | Menu label | How it lands | Rec. |
|---|---|---|---|---|
| Camera quakes from ColorfulHell monsters | no cvar. `A_Quake` in `RS_GreenDemon` (20, 12 tics, 64 u), `RS_FireBluImp2` and `RS_FireBluZombie2` (20, 12 tics), `RS_RedBaron3` (10, 30 tics), `RS_GrayCybie2` (8, 90 tics, 528 u), `RS_BlackCGuyEX` (2), and the White Arch-vile EX's End of Time (a quake every 10 s, radius 1200) | none | An A_Quake moves the VR camera. BD22 VR Reloaded's standing rule is "nothing touches the camera", and it turns LegenDoom's quakes off for that reason (`rsld/handler.zs` NoQuakes). Intensity 20 is a violent shake. These run in Boss fights (ColorfulHell is the Boss source by default). | SOFTEN: a series switch for monster quakes (or reuse a "quakes off" rule as BD22 VR does for LegenDoom), default off: rumble only (`vr_quake_haptic_level`), no view shake. Needs a code change. |
| Tier-change flash | (no cvar) | none | Monsters only, full bright for 5 to 25 tics, toggling every 3 tics (about 6 Hz). It is on sprites, not the screen, so it is mild. A room of 30 flashing monsters is busy, though. | KEEP (watch it in a headset) |
| End of Time "holds you still" | (no cvar) | none | Forced loss of movement, only in the White Arch-vile EX's final phase. Top-tier Big Boss only. | KEEP (not first-hour) |

## E. Difficulty / numbers

| Item | Cvar = default | Menu label | How it lands | Rec. |
|---|---|---|---|---|
| Starting tier | `rsq_mon_worldtier` = 1 | Monster Tier: Common | Brutal Doom as shipped. The right start. | KEEP |
| Kit scaling above Common | (built in) | none | Up to x2.5 health, x1.83 damage, x1.5 speed at Red. Steep, but reaching it depends on RSQ Miniboss Rank. Rank's ceiling (Green on map 1) keeps the first maps gentle. | KEEP |
| ColorfulHell spawn caps | `rs_roster_*` = 1 | Test and Debug | All caps sit at Common, so a ColorfulHell set (if picked) starts at Doom's own. | KEEP |

## Biggest comfort risks

1. ColorfulHell monsters' `A_Quake` view shakes (intensity up to 20) in Boss fights. No switch exists. This is the only thing in this mod that moves the camera.
2. Tier steps happen with no explanation. Every monster flashes and gets stronger after a Boss. The Training Room should show one.
3. Cyan's half-speed slow and FireBlu's 64-damage death blast are surprises. Teach them when Rank first reaches those colours.
