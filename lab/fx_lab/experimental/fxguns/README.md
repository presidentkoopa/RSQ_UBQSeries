# RSQ FX Lab: Guns EXPERIMENTAL

**This build replaces RSQ_FXLab_Guns.pk3: load one or the other, never both** (same classes). Load it last, after the
RSQ UBQ Series pk3s and BD22 VR Reloaded. Its settings have their own names (`rsqfxgx_`), so it starts with every gun
effect **on**; the two saber extras stay off unless you turn them on.

Options > Radiant Silvergun Options > **RSQ FX Lab: Guns (Experimental)**. Every row is On / Off.

## The gun's colours (owner 2026-12-15)

One meaning per colour, never shared. Legendaries own their colours: LegenDoom's bands and the gold skin (green, blue,
purple, orange, gold) are used for nothing else.

| Colour | Row | What you see | What it reads |
|---|---|---|---|
| orange | Heat | The barrel glows hotter the longer you fire, creeping back from the muzzle; smoke and shimmer after a long burst. Every gun, its own heat map. | shots: ammo leaving the gun |
| red | Low Ammo | Below half a magazine a red neon glitch starts breaking through the gun (slice tears, red neon blocks, a red neon rim), five steps from rare and calm to nearly constant at the last round. The gun keeps its own colours underneath. A reload calms it step by step as the magazine fills. Shader: the lab's `RS_Glitch.fp` (lab/model_looks), unchanged, in two reds. | the magazine: the gun's `AmmoType2` and its MaxAmount (BD22 VR Reloaded `actors/Weapons/Rifle.dec:5`, `:980-987`, `Pistol.dec:5`). A gun with no magazine shows nothing. |
| red | Empty | An empty magazine shows the red glitch skin (red copy + Gold Shimmer shader), steady, until you reload. | the same, at 0 |
| cyan | Headshot Pulse | One quick pulse on the gun that fired (2 tics strong, 3 soft), fullbright. | RS Score's verdict, asked by name one tic later: `RS_ScoreService` `"headshot"` (Score `zscript/rsscore/awards.zs:133-140`). Colour: Score's crit cyan #40E0F0 (`Score/TEXTCOLO.txt:84`). |
| white | Level-Up Sweep | One white band sweeps down the gun, muzzle to stock (4 frames, 2 tics each), fullbright. | Gun Bonsai's network event `"bonsai-level-up"` (the one VisualRewards reads, `rsqthp/damnums/events.zs:210-215`); the hand from `RSQGB_Service` `"level"` (`GunBonsaiOffhandVR/rsq/zscript/service.zs:17`, `:125`). White, because gold is a legendary's. |
| pale ice | Life-Up Pulse | One pulse on both guns (3 tics strong, 4 soft), fullbright. | RS Score `"lives"` going up (`awards.zs:248`); every life comes through it: Score's target, the life crate, any mod's `"givelife"` (`awards.zs:110-122`). Colour: Score's own +1UP flash, C0 E0 FF (`Score/zscript/rsscore/handler.zs:1115`). |

States are slow and steady; a beat plays once over them and is gone. Order: a beat, then the empty glitch, then Ammo
Red, then heat, then a legendary's gold. Streak, rarity, reload-flash and low-ammo colours are gone.

All of it is a skin swap (`A_ChangeModel`) while every layer the gun owns shows its own mesh. `tools/gen_skins_x.py`
makes the skins from BD22 VR Reloaded's pk3: Ammo Red's five skins are the gun's own, and its red neon glitch comes
from the lab's RS_Glitch.fp at five strengths; the sweep's band follows each gun's long axis from its own md3.

Checked in the QuestZDoom 17.3 rig with Score: boots clean; a stub gun with a magazine (`rigtest/`) ran from 30 rounds
down to 0 and back, and the handler chose Ammo Red 1 to 5, the empty glitch, then its own skin; the head-shot beat, Gun
Bonsai's own netevent and a Score life (`"givelife"`) each played their beat once. `shots/ammo_events.png`: four real
BD22 VR Reloaded guns drawn by the engine in each new look. Score's real head-shot verdict needs a real head hit and was
not produced in the rig.

---

## The shipped effects (RSQ FX Lab: Guns)

Arcade, Doom-flavored pixel effects for BD22 VR Reloaded's guns, built for QuestZDoom 17.3 on PCVR. Owner: "feel free
to get wild, this is an experimental mod anyway". It changes no shipped mod: everything is added on top, found by
name. Build: `python3 lab/fx_lab/guns/build.py` (add `--gen` to redraw the art and skins first) writes
`pk3/RSQ_FXLab_Guns.pk3`.

**Load order: last**, after the RSQ UBQ Series pk3s and BD22 VR Reloaded (its menu row goes into the series' Radiant
Silvergun Options menu, and its skin table names BD22 VR Reloaded's guns). Without SlowMo, the rsld legendaries or
RSQ Saber, their parts simply never fire.

## The effects

| Effect | What you see | How |
|---|---|---|
| Overheat | The Minigun and the Plasma Gun (and their Purist and off-hand copies) glow hotter the longer you fire: four heat steps creeping from the muzzle back, then smoke wisps and heat haze off the barrel after a long burst. | Each shot (ammo leaving that gun) adds heat; it cools after a pause, on the world's clock. The gun's model skin is swapped with `A_ChangeModel` (QZD 17.3 has it) through four copies, each with the **Overheat material shader** at a fixed `RS_HEAT_LEVEL` 0.25 / 0.5 / 0.75 / 1.0 and a heat mask drawn from the gun's own md3 (`tools/gen_skins.py`). The heat is also banded into the copies, so it shows with material shaders off. |
| Gold legendaries | A gun holding a LegenDoom legendary wears gold with the **Gold Shimmer** shader's sweeping glint (when it is not hot). | The same skin swap, to a 256-pixel gold copy of that gun's skin (25 skins). The legendary is asked of BD22 VR Reloaded's `RSLDP_Service` `"ld_legend"`. |
| Legendary trails | A legendary gun's projectiles leave a glow trail in the rarity's color (LegenDoom's green, blue, purple, orange); its hitscan shots draw a pixel tracer dash from the muzzle to the puff. The trail is short and thin (each piece about 8 tics). | Projectiles are followed (24 at most); hitscans come from the engine's `WorldHitscanFired`. Nothing at the sky: no tracer to a shot that ends on a sky ceiling, floor or sky wall, no trail piece near a sky or more than 128 units over the floor under an open sky. |
| Slow-mo trails | While RSQ SlowMo has time slowed: rockets and bullets leave smoke, plasma and BFG shots their glow, every projectile throws air ripples, and hitscan shots draw tracers that fly at the world's speed, so you can watch them go. Short, thin pieces (about 10 tics, no growing smoke). | `RSQSM_Service` `"scale"`, asked by name. The same sky rule as the legendary trails. |
| Saber extras (**off by default**) | An extra spark shower and white-hot star on RSQ Saber's clashes and blocked shots; extra arcs and crackle on Force Lightning. | Added on top of the saber's own effects, which stay exactly as they are (owner: "anything you make should be a second option not replacing the main"). Read from the saber's own actors by name (`UBQS_Ping` playing a clash sound, its `UXST` clash star, `UBQS_LightningBeam`); nothing of the saber is changed or hidden. |
| Force Lightning, new look (**off by default**) | Palpatine-style lightning on RSQ Saber's Force Lightning: a spray of forking violet bolts with a white core from your casting fingers, fanning out onto the target, arcs crawling over its body, sparks where it lands, a violet glow at the fingers. Drawn on top of the saber's own lightning, which stays as it is. | The owner's Force Lightning animation ("Animated Force Lightning" by Jiffy Goat), pixelized (`tools/gen_flightning.py`: 23 of its 46 frames, 64x139, a 6-step violet ramp) and drawn on a generated mesh of 3 crossed planes (`RSQFXG_FLSpray`, `MODELDEF.txt`), one per hop of the saber's bolt: it follows that hop's `UBQS_LightningBeam` every tic (angle, pitch, length up to the saber's 1024 range), each drawing held 2 tics and played forth and back. Gone with the beam when the cast ends. |

## Switches

In this build: the rows above, all On by default (cvars `rsqfxgx_on`, `_heatall` (Heat), `_ammored`, `_empty`,
`_hspulse`, `_lvsweep`, `_lifepulse`, `_legend`, `_gold`, `_slowmo`), and the two saber extras (`rsqfxgx_saber`,
`rsqfxgx_flightning`) Off, each their own switch outside the master.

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

## The standing look (2026-12-15)

A legendary gun wears its LegenDoom rarity as the base colour (Common green, Uncommon blue, Rare purple, Epic orange) with the
lab's shimmer and sweeping glint. Gun Bonsai's elements ride on top in Gun Bonsai's own colours: fire and lightning as crawling
veins, acid and poison as a creeping coat in patches (half strength, so it never reads as a rarity); two elements of one kind
take turns. One shader (`shaders/rsqfxg/RS_LegendFX.fp`) draws every combination: QZD shares a material shader between texture
blocks with the same file and defines (r_data/gldefs.cpp:1491-1499), so each combination is only a TEXTURES name on the gun's own
image (`TEXTURES.rsqfxg`, `RX<gun><rarity><veins><creep>`; model skins fall back to texture names, models/model.cpp:116-124) and a
1x1 code texture (`models/rsqfxg/fx/cRVC.png`). Low ammo, empty and the beats show over it.
