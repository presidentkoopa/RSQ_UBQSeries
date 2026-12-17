# RSQ FX Lab: Guns (experimental)

Arcade, Doom-flavored pixel effects for BD22 VR Reloaded's guns, built for QuestZDoom 17.3 on PCVR. Owner: "feel free
to get wild, this is an experimental mod anyway". It changes no shipped mod: everything is added on top, found by
name. Build: `python3 lab/fx_lab/guns/build.py` (add `--gen` to redraw the art and skins first) writes
`pk3/RSQ_FXLab_Guns.pk3`.

**Load order: any.** It carries the series' Radiant Silvergun Options block like every RSQ pk3, and finds BD22 VR
Reloaded's guns by name while you play. Without SlowMo, the rsld legendaries or
RSQ Saber, their parts simply never fire.

## The effects

| Effect | What you see | How |
|---|---|---|
| Overheat | The Minigun, the MG42 and the Plasma Gun (and their Purist and off-hand copies) glow hotter the longer you fire: four heat steps creeping from the muzzle back, then smoke wisps and heat haze off the barrel after a long burst. The Minigun and the MG42 take about five seconds of steady fire to reach the top step and about one before the first shows; every gun cools over about two seconds at rest, put away too. | Each shot (ammo leaving that gun) adds heat; it cools after a pause, on the world's clock. The gun's model skin is swapped with `A_ChangeModel` (QZD 17.3 has it) through four copies, each with the **Overheat material shader** at a fixed `RS_HEAT_LEVEL` 0.25 / 0.5 / 0.75 / 1.0 and a heat mask drawn from the gun's own md3 (`tools/gen_skins.py`). The heat is also banded into the copies, so it shows with material shaders off. |
| Gold legendaries | A gun holding a LegenDoom legendary wears gold with the **Gold Shimmer** shader's sweeping glint (when it is not hot). | The same skin swap, to a 256-pixel gold copy of that gun's skin (25 skins). The legendary is asked of BD22 VR Reloaded's `RSLDP_Service` `"ld_legend"`. |
| Legendary trails | A legendary gun's projectiles leave a glow trail in the rarity's color (LegenDoom's green, blue, purple, orange); its hitscan shots draw a pixel tracer dash from the muzzle to the puff. The trail is short and thin (each piece about 8 tics). | Projectiles are followed (24 at most); hitscans come from the engine's `WorldHitscanFired`. Nothing at the sky: no tracer to a shot that ends on a sky ceiling, floor or sky wall, no trail piece near a sky or more than 128 units over the floor under an open sky. |
| Slow-mo trails | While RSQ SlowMo has time slowed: rockets and bullets leave smoke, plasma and BFG shots their glow, every projectile throws air ripples, and hitscan shots draw tracers that fly at the world's speed, so you can watch them go. Short, thin pieces (about 10 tics, no growing smoke). | `RSQSM_Service` `"scale"`, asked by name. The same sky rule as the legendary trails. |
| Saber extras (**off by default**) | An extra spark shower and white-hot star on RSQ Saber's clashes and blocked shots; extra arcs and crackle on Force Lightning. | Added on top of the saber's own effects, which stay exactly as they are (owner: "anything you make should be a second option not replacing the main"). Read from the saber's own actors by name (`UBQS_Ping` playing a clash sound, its `UXST` clash star, `UBQS_LightningBeam`); nothing of the saber is changed or hidden. |
| Force Lightning, new look (**off by default**) | Palpatine-style lightning on RSQ Saber's Force Lightning: a spray of forking violet bolts with a white core from your casting fingers, fanning out onto the target, arcs crawling over its body, sparks where it lands, a violet glow at the fingers. Drawn on top of the saber's own lightning, which stays as it is. | The owner's Force Lightning animation ("Animated Force Lightning" by Jiffy Goat), pixelized (`tools/gen_flightning.py`: 23 of its 46 frames, 64x139, a 6-step violet ramp) and drawn on a generated mesh of 3 crossed planes (`RSQFXG_FLSpray`, `MODELDEF.txt`), one per hop of the saber's bolt: it follows that hop's `UBQS_LightningBeam` every tic (angle, pitch, length up to the saber's 1024 range), each drawing held 2 tics and played forth and back. Gone with the beam when the cast ends. |

## Switches

Options > Radiant Silvergun Options > **RSQ FX Lab: Guns**. The master is on; every effect is off by default, to be turned on one at a time.

| Cvar | Default | |
|---|---|---|
| `rsqfxg_on` | on | master of the gun effects |
| `rsqfxg_overheat` | off | Overheat |
| `rsqfxg_legend` | off | legendary trails and tracers |
| `rsqfxg_gold` | off | gold legendaries |
| `rsqfxg_slowmo` | off | slow-mo trails |
| `rsqfxg_saber` | **off** | saber extras: their own switch, not under the master |
| `rsqfxg_flightning` | **off** | New Force Lightning: its own switch, not under the master or the saber extras |

## Cost

Every effect is one actor of one class (`RSQFXG_Fx`) with an empty `Tick`: the handler advances them all in one loop
a tic, on the world's clock (Melee's `RSQML_Clock` pattern), so they slow with SlowMo. **At most 150 alive; the oldest
goes first.** Pre-drawn frames only, lifetimes of 2 to 24 tics (trail pieces 8 to 10), no engine particles, no dynamic lights, nothing traced.
A skin is swapped only when its heat step changes. Shots are read one tic late (queued, then resolved), so the hand
that fired is known: the one whose gun lost ammo.

## The art

Pixel art per `lab/fx_lab/STYLE.md`: hard pixels at Doom scale, 6-7 step ramps, hot core and cool rim, smoke that
erodes, flash first. RS Combat FX frames (Monsters/sprites/combatfx) go through the shared pixelize step
(`lab/fx_lab/pixelize.py`); the rest is drawn by `tools/gen_art.py`. New Force Lightning is the owner's supplied
animation ("Animated Force Lightning", the Animated Force Lightning Vtube Asset by Jiffy Goat, free on Ko-fi:
https://ko-fi.com/s/f8fd40a708; `source/force_lightning/`, not shipped) through the same pixelize step, by
`tools/gen_flightning.py`, which also writes its mesh, `MODELDEF.txt` and its violet arcs, sparks and glow (`XGF*`). Sprites are `XG**` (no clash with the series,
BD22, BD22 VR Reloaded or doom2.wad). Contact sheet: `tools/gen_sheet.py`. Credits: `CREDITS.txt`.

## What stock could not do, and how it is done instead

- **A material shader cannot read a cvar, the heat, or which actor it is drawing.** So the heat is kept in script and
  the shader's level is fixed per skin copy; the copy is swapped (`A_ChangeModel`), which is the dial.
- **A skin override is per actor, not per MODELDEF block.** BD22 VR Reloaded's gun classes also key their fist, kick,
  grenade, hand and Gun Cards card meshes as model 0, and an override would paint them too. So the swap is made only
  while every layer the gun owns shows the gun's own mesh (the frames are listed per class in
  `zscript/rsqfxg_table.zs`, generated from BD22 VR Reloaded's MODELDEFs), and the gun's own skin is put back otherwise.
- **A billboard sprite cannot lie along a line.** The tracer dash is two sprites: a wall sprite turned along the
  heading and rolled to the shot's slope, and a flat sprite pitched along it, so one of the two faces you from any side.
- **A hitscan has no hand.** The hand that fired is the one whose gun lost ammo that tic.
