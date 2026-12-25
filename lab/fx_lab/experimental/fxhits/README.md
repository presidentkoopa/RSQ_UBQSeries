<p align="center"><img src="../../../../design/readme_art/mods/fxlabhits_title.gif" alt="RSQ FX Lab: Hits"></p>

# RSQ FX Lab: Hits

An experiment: pixel-art effects for hits and deaths. Monsters burn away in their own color, quick ones leave a trail of ghosts, and a boss's weak points glint gold.

It is at its best with RSQ Monsters and RSQ Miniboss. The wilder effects are off until you turn them on.

**[Download RSQ_FXLab_Hits.pk3](https://github.com/presidentkoopa/RSQ_UBQSeries/raw/main/pk3/RSQ_FXLab_Hits.pk3)**. **Load it last.**

Plays on QuestZDoom 17.3. Part of [DOOM ARCADE VR](../../../../README.md).

<p align="center"><img src="../../../../design/readme_art/mods/fxlabhits_divider.png" alt=""></p>

<a name="contents"></a><img src="../../../../design/readme_art/heads/fxlabhits/contents.gif" alt="Contents" height="44">

1. [Overview](#overview)
2. [Load order](#load-order)
3. [The effects](#the-effects)
4. [More effects](#more-effects)
5. [Switches](#switches)
6. [Files](#files)

<p align="center"><img src="../../../../design/readme_art/mods/fxlabhits_divider.png" alt=""></p>

# The deep dive

<p align="center"><img src="../../../../design/readme_art/mods/fxlabhits_divider.png" alt=""></p>

<a name="overview"></a><img src="../../../../design/readme_art/heads/fxlabhits/overview.gif" alt="Overview" height="44">

Arcade, Doom-flavored pixel-art hit and death effects for the RSQ series. Owner, 2026-12-14: "feel free to get wild,
this is an experimental mod anyway". Every piece is a pre-drawn sprite on a short-lived actor (no particles, no
dynamic lights, no per-tic searching), at most `rsqhx_cap` (120) alive at once (the oldest goes), and every piece runs
on the world's clock (RSQ SlowMo's `RSQSM_Service "scale"`, the way RSQ Melee's RSQML_Clock reads it). The look follows
`lab/fx_lab/STYLE.md`.

Build: `python3 lab/fx_lab/hits/build.py` writes `pk3/RSQ_FXLab_Hits.pk3` (it runs `tools/gen_hits_art.py` first;
`tools/gen_hits_art.py --sheet` also writes the contact sheet `/mnt/user-data/outputs/firemock/fxlab_hits_art.png`).

The only FX Lab Hits build (the experimental one took the plain name 2026-12-15). Load it last. Its switches are
`rsqhx_*` and are saved between sessions. On by default: Dissolve Deaths, Glints, Cyan Echoes, Abyss Ghosts. Off by
default: Tier Deaths, Boss Finale, Wall Cracks, Explosions, Hit Sparks.

<p align="center"><img src="../../../../design/readme_art/mods/fxlabhits_divider.png" alt=""></p>

<a name="load-order"></a><img src="../../../../design/readme_art/heads/fxlabhits/load-order.gif" alt="Load order" height="44">

**Last**: after the series pk3s and BD22 VR (Brutal Doom 22, BD22 VR Reloaded, the RSQ pk3s, then this). Its menu row
goes into the series' Options > Radiant Silvergun Options menu, which the series pk3s make.

<p align="center"><img src="../../../../design/readme_art/mods/fxlabhits_divider.png" alt=""></p>

<a name="the-effects"></a><img src="../../../../design/readme_art/heads/fxlabhits/the-effects.gif" alt="The effects" height="44">

| Effect | When | What you see |
|---|---|---|
| Tier deaths | An RSQ Monsters tiered monster dies (its tier asked from `RSQMN_RosterService "tier"`; without RSQ Monsters nothing) | Blue: lightning burst, bolts arcing to the floor. Cyan: shatters into ice shards, frost puff. Green: acid splash, a puddle of green PSX fire burning ~2 s. Yellow: PSX fire flare-up. Purple: plasma implosion, then the pop. Red: blood-red shockwave ring. Brown: healing-green motes rising. Gray: stone chunks, dust. Black: smoke burst. White: gold sparkle burst. Abyss: a short dark vortex. FireBlu: blue PSX fire. |
| Boss finale | RSQ Miniboss's boss dies (`RSQMB_Ward` on it and `RSQMB_Service "wasboss"`) and Miniboss says the fight is over (`RSQMB_Service "bossfight"` reads 0), so a body the fight goes on past (Cybertron's first, before its head) gets nothing | A big rainbow pixel wave (Melee's look), big floor cracks, a ring of PSX fire, rocks thrown up, a second wave and a dust ring. No view shake, no light pillar. |
| Level-up | RSQ Companion asks for it when a gun of Rip's gains a level, or he does (`RSQFXH_Service "levelup"`). Its switch is his: Level Up Effect | A pixel wave in his color and gold sparks; larger, with a gold wave inside it, when he gains a level himself. |
| Wall splat cracks | RSQ Melee's Wall Splat slams a monster into a wall (its `RSQ_SplatHit` slam, or the thrustless punch damage while the monster's `MovementBlockingLine` is set) | A crack decal on the wall, glowing hot then cooling; a dust puff and rock chips off the wall. |
| Explosions | A rocket or grenade explodes (Brutal Doom's `Explosive` missiles, Doom's Rocket/Grenade, anything named a rocket or grenade that is not a trail or casing), a barrel dies | Its own pixel look (not Ground Pound's rocks, cracks and dust ring): a fire-ramp flash, a fireball (CombatFX RSE1, pixelized), near the floor a fire column (RSE0), hot sparks, then black smoke that erodes low under the ceiling. Nothing is drawn where a missile meets the sky or vanishes into it. The Incendiary Launcher's rocket leaves PSX fire burning on the floor ~3 s. |
| Tier hit sparks | A player's bullet or punch hits a tiered monster | A small spark in the monster's tier color; at most one per monster every 4 tics; never at the sky. |

Per tic at most 4 tier deaths (more wait for the next tics, so a mass kill ripples), 2 explosions and 6 sparks are drawn.

<p align="center"><img src="../../../../design/readme_art/mods/fxlabhits_divider.png" alt=""></p>

<a name="more-effects"></a><img src="../../../../design/readme_art/heads/fxlabhits/more-effects.gif" alt="More effects" height="44">

Added to this build (the monster effects left out of RSQ Monsters' Tier Looks, once FX Lab: Enemies):

| Effect | When | What you see |
|---|---|---|
| Dissolve Deaths | A tiered monster dies (RSQ Monsters' `"tier"`) | A solid copy of its own frame in its tier colour glows over the body and flickers out in steps, while a burning front walks down the body shedding square pixels (white-hot, tier colour, dark) that drift up. The corpse is never touched: Brutal Doom's gore and the stock corpse are what is left. |
| Cyan Echoes | Cyan's sideways hop (RSQ Monsters' `Hop`, a Thrust of 8) | An ice-blue trail of silhouettes of the monster's own frame, every 2 tics while it slides, fading in hard steps. |
| Abyss Phase Ghosts | Abyss blinks (RSQ Monsters' `Blink`), or is phased (hit while Abyss: drawn at 0.35) | A flickering violet ghost where it stood and a brief one where it lands; while phased, ghosts to its side slide back into its body. |
| Weak Point Glints | RSQ Miniboss's weak points (`RSQMB_WeakPoint`, by class name) | Gold glints on each live weak point; a hit pings gold; a break bursts (flash, star, sparkle spray). |

The copies are VisualThinkers drawing the monster's own texture (its painted RSQ Monsters frame, or its sprite frame),
the pixels are engine particles, and nothing touches a monster. At most 96 copies and 24 dissolves at once.

**What to look at first:** a room of Cyan or Abyss monsters (Options > Radiant Silvergun Options > RSQ Monsters: Monster
Tier). Shoot near a Cyan to make it hop, hit an Abyss until it blinks, and kill a few.

<p align="center"><img src="../../../../design/readme_art/mods/fxlabhits_divider.png" alt=""></p>

<a name="switches"></a><img src="../../../../design/readme_art/heads/fxlabhits/switches.gif" alt="Switches" height="44">

Options > Radiant Silvergun Options > RSQ FX Lab: Hits. On / Off rows only; every one On by default.

| Cvar | Row |
|---|---|
| `rsqhx_on` | FX Lab: Hits (master) |
| `rsqhx_tdeaths` | Tier Deaths |
| `rsqhx_dissolve` | Dissolve Deaths |
| `rsqhx_bossfin` | Boss Finale |
| `rsqhx_glints` | Weak Point Glints |
| `rsqhx_echo_cyan` | Cyan Echoes |
| `rsqhx_echo_abyss` | Abyss Phase Ghosts |
| `rsqhx_wsplat` | Wall Splat Cracks |
| `rsqhx_booms` | Explosions |
| `rsqhx_hsparks` | Tier Hit Sparks |
| `rsqhx_cap` | (no row) pieces alive at once, 120 |

<p align="center"><img src="../../../../design/readme_art/mods/fxlabhits_divider.png" alt=""></p>

<a name="files"></a><img src="../../../../design/readme_art/heads/fxlabhits/files.gif" alt="Files" height="44">

- `zscript/rsqfxh/more.zs` (EXPERIMENTAL) dissolve deaths, Cyan echoes, Abyss ghosts, weak point glints.
- `zscript/rsqfxh/handler.zs` the events, the cap, the other mods asked by name; `fx.zs` the recipes; `service.zs` what another mod may ask for; `finale.zs` the
  boss finale; `bit.zs` the piece and the finale's conductor; `art.zs` GENERATED (frame counts, sprite names).
- `tools/gen_hits_art.py` all the art (see its header and `CREDITS.txt` for where each piece comes from);
  `../pixelize.py` the FX Lab's shared pixelize step for CombatFX frames.
- Names: classes `RSQFXH`, cvars `rsqhx_`, sprites `HX**`, decals `RSQFXH*`, wall graphics `HXWC*`/`HXWG*`.
