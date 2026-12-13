# RSQ Graveyards: defaults audit

Sources: `Graveyard/cvarinfo.txt`, `menudef.txt`, `keyconf.txt`, `README.md`. No presets (not in
`tools/rsmenu/presets.py`). The menu is Options > Radiant Silvergun Options > RSQ Graveyards.

**Identity feature (must stay on):** a gravestone where you died, kept between games, which you can read with Use.
It has no cvar of its own: it is the mod. The stones' total is capped by `gy_total_cap` = 2000, and 100 a map.

**What a brand-new player meets with zero setup:** on the first run, nothing at all, because no one has died yet.
After a death, the map's stones pop in at map start, breathe, and glow with a flickering candle whose colour breathes
from blue to yellow. With Legion of Bones loaded (it is in the series' stack, README "Doom Arcade stands on..."), 15
in 100 dead monsters get up again as undead.

## A. On screen / in the world all the time

| Item | Cvar = default | Menu label | How it lands on a first-time player | Rec. |
|---|---|---|---|---|
| Gravestones where players died | (the mod), `gy_total_cap` = 2000 | Remove Map / Remove All Gravestones | A personal history in the map. Good, and it does not keep score at you. | KEEP |
| Stones breathe (squash about every 7 s) and pop in at map start (over about 1 s) | `gy_anim_enabled` = on, `gy_popin_enabled` = on, `gy_bounce_amount` = 0.05 | Animate Gravestones, Pop In on Spawn | Small and toy-like, which suits arcade. | KEEP |
| Candle light within 640 u, flickering | `gy_light_enabled` = on, `gy_light_flicker` = on, radius 72, bright 210 | Grave Light, Candle Flicker | Draws the eye to the stone. Local and small. | KEEP |
| Living Stones: the light and tint breathe blue to yellow, one breath every 2 s, all together | `gy_living` = on, `gy_living_mode` = 0 | Living Stones | The 2 s colour cycle is busier than a candle. On a map with many deaths it is a lot of synchronised pulsing. | KEEP (Uniform is the calmest mode) |
| Gold stone where a Score extra life was spent | (no cvar; RSQ Score) | none | A nice "you nearly died here" mark. | KEEP |

## B. Happens to you by itself

| Item | Cvar = default | Menu label | How it lands | Rec. |
|---|---|---|---|---|
| Bones Bridge: a killed Brutal Doom / XMVE / Doom monster rises as Legion of Bones undead, with fire and the teleport sound, 0 to 20 s after its death, and comes for its killer. Nothing shows which corpse will rise. | `gy_bones` = on, `gy_bones_chance` = 15, `gy_bones_random` = on, `gy_bones_block` = 0 | Bones Bridge, Rise Chance, Test and Debug: Random Delay, What Stops a Rise | A room you cleared is not always clear. Up to 20 s later something can stand up behind you. In VR, being hit from behind by something you didn't see is the most punishing surprise. 15% is the owner's own number ("not all the time", 11-27). The fire and the teleport sound give a warning. | KEEP, and TEACH (the Training Room should show a corpse rise and that it is announced by fire and sound) |
| Stones appear only from the next load of a map | (behaviour) | none | It can puzzle a player ("where is my grave?"), but it doesn't hurt. | TEACH (one line) |

## C. Fires from a gesture

| Item | Cvar = default | Menu label | How it lands | Rec. |
|---|---|---|---|---|
| Use on a stone shows its obituary over it for about 4 s (with RSQ VisualRewards' Monster Words), else prints it in the console | (no cvar) | none | Use is the door key, so pressing it near a stone shows the words. They are harmless and float over the stone. | KEEP |

## D. VR comfort risks

| Item | Cvar = default | Menu label | How it lands | Rec. |
|---|---|---|---|---|
| Living Stones colour breath (2 s cycle) and candle flicker | `gy_living` = on, `gy_light_flicker` = on | Living Stones, Candle Flicker | Small lights at the stones only, never on the screen. Low risk. | KEEP |

Nothing in this mod moves the camera, tints the screen or changes the map's light.

## E. Difficulty / numbers

| Item | Cvar = default | Menu label | How it lands | Rec. |
|---|---|---|---|---|
| Extra enemies from corpses | `gy_bones_chance` = 15 | Rise Chance | About one kill in seven comes back once (a loser stays dead for good). A moderate bump in monster count. | KEEP |
| A corpse with something on it waits (up to 4 holds, then the nearest free spot) | `gy_bones_block` = 0 | What Stops a Rise: Something On It | Standing on a corpse delays its rise, which is a fair counter-play. | KEEP |

## Biggest comfort risks

1. Undead rising from corpses up to 20 s after a kill, possibly behind the player. It is fair because it is announced (fire and the teleport sound), but it needs teaching.
2. Otherwise low risk: no camera, screen or light changes. The Living Stones pulse is small and local.
