# RSQ FX Lab: Hits (EXPERIMENTAL)

Arcade, Doom-flavored pixel-art hit and death effects for the RSQ series. Owner, 2026-12-14: "feel free to get wild,
this is an experimental mod anyway". Every piece is a pre-drawn sprite on a short-lived actor (no particles, no
dynamic lights, no per-tic searching), at most `rsqfxh_cap` (120) alive at once (the oldest goes), and every piece runs
on the world's clock (RSQ SlowMo's `RSQSM_Service "scale"`, the way RSQ Melee's RSQML_Clock reads it). The look follows
`lab/fx_lab/STYLE.md`.

Build: `python3 lab/fx_lab/hits/build.py` writes `pk3/RSQ_FXLab_Hits.pk3` (it runs `tools/gen_hits_art.py` first;
`tools/gen_hits_art.py --sheet` also writes the contact sheet `/mnt/user-data/outputs/firemock/fxlab_hits_art.png`).

## Load order

**Last**: after the series pk3s and BD22 VR (Brutal Doom 22, BD22 VR Reloaded, the RSQ pk3s, then this). Its menu row
goes into the series' Options > Radiant Silvergun Options menu, which the series pk3s make.

## The effects

| Effect | When | What you see |
|---|---|---|
| Tier deaths | An RSQ Monsters tiered monster dies (its tier asked from `RSQMN_RosterService "tier"`; without RSQ Monsters nothing) | Blue: lightning burst, bolts arcing to the floor. Cyan: shatters into ice shards, frost puff. Green: acid splash, a puddle of green PSX fire burning ~2 s. Yellow: PSX fire flare-up. Purple: plasma implosion, then the pop. Red: blood-red shockwave ring. Brown: healing-green motes rising. Gray: stone chunks, dust. Black: smoke burst. White: gold sparkle burst. Abyss: a short dark vortex. FireBlu: blue PSX fire. |
| Boss finale | RSQ Miniboss's boss dies (`RSQMB_Ward` on it and `RSQMB_Service "wasboss"`) | A brief quake, a big rainbow pixel wave (Melee's look), big floor cracks, a loot-beam pillar in the boss's color with a white core, a ring of PSX fire, rocks thrown up, a second wave and a dust ring. |
| Wall splat cracks | RSQ Melee's Wall Splat slams a monster into a wall (its `RSQ_SplatHit` slam, or the thrustless punch damage while the monster's `MovementBlockingLine` is set) | A crack decal on the wall, glowing hot then cooling; a dust puff and rock chips off the wall. |
| Explosions | A rocket or grenade explodes (Brutal Doom's `Explosive` missiles, Doom's Rocket/Grenade, anything named a rocket or grenade that is not a trail or casing), a barrel dies | Its own pixel look (not Ground Pound's rocks, cracks and dust ring): a fire-ramp flash, a fireball (CombatFX RSE1, pixelized), near the floor a fire column (RSE0), hot sparks, then black smoke that erodes low under the ceiling. Nothing is drawn where a missile meets the sky or vanishes into it. The Incendiary Launcher's rocket leaves PSX fire burning on the floor ~3 s. |
| Tier hit sparks | A player's bullet or punch hits a tiered monster | A small spark in the monster's tier color; at most one per monster every 4 tics; never at the sky. |

Per tic at most 4 tier deaths (more wait for the next tics, so a mass kill ripples), 2 explosions and 6 sparks are drawn.

## Switches

Options > Radiant Silvergun Options > RSQ FX Lab: Hits. The master is on; every effect is off by default, to be turned on one at a time.

| Cvar | Row |
|---|---|
| `rsqfxh_on` | FX Lab: Hits (master) |
| `rsqfxh_deaths` | Tier Deaths |
| `rsqfxh_boss` | Boss Finale |
| `rsqfxh_splat` | Wall Splat Cracks |
| `rsqfxh_boom` | Explosions |
| `rsqfxh_sparks` | Tier Hit Sparks |
| `rsqfxh_cap` | Piece Cap (40-300, default 120) |

## Files

- `zscript/rsqfxh/handler.zs` the events, the cap, the other mods asked by name; `fx.zs` the recipes; `finale.zs` the
  boss finale; `bit.zs` the piece and the finale's conductor; `art.zs` GENERATED (frame counts, sprite names).
- `tools/gen_hits_art.py` all the art (see its header and `CREDITS.txt` for where each piece comes from);
  `../pixelize.py` the FX Lab's shared pixelize step for CombatFX frames.
- Names: classes and cvars `RSQFXH`/`rsqfxh_`, sprites `HX**`, decals `RSQFXH*`, wall graphics `HXWC*`/`HXWG*`.
