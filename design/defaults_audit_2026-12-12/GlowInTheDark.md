# RSQ Glow In The Dark: defaults audit

Sources: `GlowInTheDark/CVARINFO.txt`, `CVARINFO.ddz`, `MENUDEF.txt`, `MENUDEF.ddz`, `README.md`,
`zscript/rsqgd/ddz.zs`, `handler.zs`, `react.zs`. Also the requests from other mods: `Miniboss/zscript/rsqmb/bossfight.zs`
(the landing darkness) and `Score/zscript/rsscore/handler.zs` (the life flash). No presets (not in
`tools/rsmenu/presets.py`). The menu is Options > Radiant Silvergun Options > RSQ Glow In The Dark.

**Identity feature (must stay on):** the coloured wall glow: `rsqgd_enabled` = true with `rsqgd_planes` = true
("Floors and Ceilings"). Next in importance: switches, exits and locked doors lit (`rsqgd_things` = true). That is
what makes a dark map readable.

**What a brand-new player meets with zero setup:** every map darker (DarkDoomZ Compress / Dismal: each room's light
x0.625), every room's walls banded in random colours that change every map, liquids breathing, switches amber, exits
green, locked doors in their key's colour, keys and powerups drawn full bright. With the rest of the series loaded the
glow also reacts to events: a Boss (tint, heartbeat, darker map, and a full black-out on its landing), slow motion
(drain to grey), Score's kill chain (brighter), a Score life lost (grey/white flash), a Gun Bonsai level-up (gold wave).

## A. On screen / in the world all the time

| Item | Cvar = default | Menu label | How it lands on a first-time player | Rec. |
|---|---|---|---|---|
| Coloured glow bands on every room's walls (64 u up and down), random per tag group | `rsqgd_planes` = on, `rsqgd_profile` = 2 (Classic) | Floors and Ceilings, Profile | Striking, and it gives Doom an arcade look. | KEEP |
| Liquids glow and breathe in their own colour | `rsqgd_liquids` = on, `rsqgd_living` = on, `rsqgd_liquid_own` = 1 | Liquids Glow, Test and Debug | Pools read as danger or water at a glance. The breathing is slow (lava slow, water quick). | KEEP |
| Switches amber, exit switch green, locked doors in key colour, teleporters cyan, doors with a faint edge | `rsqgd_things` = on, `rsqgd_things_doors` = on | Switches and Exits | The best thing the mod does for a new player: you always know where to go. | KEEP |
| Keys and powerups drawn full bright | `rsqgd_items` = 1 | Keys and Pickups: Keys | Easy to find, and not noisy (health and ammo stay normal). | KEEP |
| Hurt floors throb red (40/min) | `rsqgd_hazards` = on | Test and Debug: Hurt Floors Throb Red | A clear warning. | KEEP |
| Secret rooms shimmer gold | `rsqgd_secrets` = off | Test and Debug | Off. Good: keeps secrets secret. | KEEP (off) |

## B. Happens to you by itself

| Item | Cvar = default | Menu label | How it lands | Rec. |
|---|---|---|---|---|
| New colours every map | `rsqgd_reroll` = 1 | Reroll Colours: Every Map | Each map looks fresh. Fine. | KEEP |
| Boss Tint: while a miniboss lives, every room's glow turns its colour and beats at 72 bpm (brightness 0.5 to 1.2, glow height 24 to 88 u), mixed in at 0.85 | `rsqgd_mb` = on, `rsqgd_mb_colour` = 1 | Boss Tint | It shouts "Boss fight", which is good. But the whole room pulses for the whole fight (see D). | KEEP the colour, SOFTEN the beat (see D) |
| The map darkens while the Boss lives | `rsqgd_mb_darken` = on, `rsqgd_mb_dark` = 48 | Test and Debug: Darken the Map, Darken By | Less light during the hardest fight, on top of Dismal. It makes the fight harder, and that is not arcade. | OFF BY DEFAULT (`rsqgd_mb_darken` = false) |
| Combo Glow: each kill within 4 s makes the glow 8% stronger, up to 10 | `rsqgd_combo` = on, `rsqgd_combo_gain` = 0.08 | Test and Debug | A subtle reward that fits arcade. | KEEP |
| SlowMo Drain: the glow drains to cold grey while time is slowed | `rsqgd_slowmo` = on | Test and Debug | It reads as "time is different". Mild. | KEEP |
| Level Up Wave: a gold wave rolls across the map's glow | `rsqgd_wave` = on | Test and Debug | A short reward. Fine. | KEEP |
| Splash flares when something dies in a liquid | `rsqgd_splash` = on | Test and Debug | 18 tics, local. Fine. | KEEP |

## C. Fires from a gesture

None. No keys. The three colour buttons (Shuffle Profile, Randomize Look, Randomize Colours) are menu rows.

## D. VR comfort risks

| Item | Cvar = default | Menu label | How it lands | Rec. |
|---|---|---|---|---|
| Base darkness | `ddz_mode` = 2, `ddz_preset` = 3 | Darkness Mode: Compress, Darkness Level: Dismal | Every room's light x0.625 (sky rooms too). Quest panels crush near-black, so dark rooms turn to mush and a monster in them is hard to read. The glow helps, but arcade wants to see the enemy. | SOFTEN: `ddz_preset` = 2 (Murky, x0.75) |
| Landing black-out: on a Boss's arrival the map goes to DarkDoom Black (light -256: everything black) for about 4.5 s, while SlowMo runs at its slowest (0.05) | Miniboss `rsqmb_bf_dark` = on asks for it. GITD hard-codes mode 12 (`react.zs` DropDark). Single player only. | Miniboss's "Landing In The Dark" | A sudden total black-out in a headset, with the world nearly frozen, is the biggest brightness jump in the series. The intent ("so the player can find the miniboss", owner 11-09) still works with less dark. | SOFTEN: hold DarkDoom Lite (mode 10, -96) instead of Black (12). That needs a code change in `react.zs` DropDark, or a new cvar for the mode. Otherwise set `rsqmb_bf_dark` = false. |
| Life flash: when a Score life is spent, the whole map goes grey and white, pulsing once a second for 3 s (mix 0.95, glow up to 200 u), then strong own colours to 5 s | no GITD cvar (Score asks `event.lifeflash`) | none | Full-room luminance strobing at 1 Hz, at the moment you nearly died. | SOFTEN: one grey fade with no white pulses, about 1.5 s. Needs a code change in `handler.zs` LifeFlash. |
| Boss heartbeat across every wall for the whole fight | `rsqgd_mb` = on | Boss Tint | A pulsing peripheral glow for minutes is tiring in VR. | SOFTEN: keep the colour and cut the beat depth (brightness 0.5+0.7·beat to about 0.85+0.3·beat; height swing 64 to 24 u). That is code (`handler.zs` around line 505). There is no cvar. |
| Boss darken (48 light) | `rsqgd_mb_darken` = on | Darken the Map | A brightness drop that lasts the fight. | OFF BY DEFAULT |
| DOWN red map (SlowMo's DOWN, drawn by this mod): every room deep blood red, beating at 60 bpm | SlowMo's setting (`down.redmap`) | (SlowMo) | Whole-world red pulse. This belongs to the SlowMo review. Listed because this mod draws it. | (see SlowMo) |

## E. Difficulty / numbers

| Item | Cvar = default | Menu label | How it lands | Rec. |
|---|---|---|---|---|
| Darkness makes monsters harder to see | `ddz_preset` = 3 | Darkness Level: Dismal | Harder than it looks on a monitor. | SOFTEN to Murky (2), as in D |
| Boss darken | `rsqgd_mb_darken` = on | Darken the Map | Harder Boss fights for no reward. | OFF BY DEFAULT |

## Biggest comfort risks

1. The landing black-out: about 4.5 s of DarkDoom Black, with the world at 0.05 speed, every Boss arrival (Miniboss `rsqmb_bf_dark`, GITD mode 12).
2. The Score life flash: whole-map grey/white pulses at 1 Hz for 3 s. There is no switch.
3. The Boss heartbeat (72 bpm, deep) on every wall for the whole fight, plus a 48-light darken.
4. Base darkness Dismal (x0.625) on Quest panels. Murky reads better.
