# Model looks lab (2026-12-07)

How far a model can be pushed on stock QuestZDoom 17.3 (a GZDoom 4.14.2 base): recolours, skins, shaders, glow
and auras, for an arcade series. Four lanes did this work. **None of it is in a release pk3 yet.**

| Folder | What it is | What it proves |
|---|---|---|
| [`shaders/`](shaders/README.md) | 15 material shaders for models (rim glow, energy scroll, dissolve, hologram, hit flash, tier pulse, chrome, overheat, gold shimmer, toon, glitch, plasma veins, frost, hex shield, iridescent), their textures, and a test pk3 source (`summon RSLookGallery`). | Each compiles the way QZD 17.3 builds shaders, Quest's GLSL ES included (31 variants). **Not run in an engine yet.** The previews are offline imitations. |
| [`riglab/`](riglab/README.md) | `RS_ModelLooksDemo`: outline shell, hit flash, tier aura, dissolve and shatter deaths, recolours, a power-up gun. Source, tools and shots. | Runs on the REMA test rig with no script errors, using only features QZD 17.3 has (each cited). **Not run in QZD or a headset.** |
| [`ideas/`](ideas/IDEAS.md) | Look upgrades for every RSQ mod and weapon set, the 10 best bets, the proposed rarity spine, 14 concept mockups. | Ideas and concept mockups, drawn from the series' own art. |

The engine rules behind all of it, every line cited to the QZD 17.3 source, are in the teardown:
[RS_EngineSurvey `QZD_17.3/surveys/12_MODEL_LOOKS.md`](https://github.com/presidentkoopa/RS_EngineSurvey/blob/main/QZD_17.3/surveys/12_MODEL_LOOKS.md).
The look of these pages follows [`design/readme_art/STYLE.md`](../../design/readme_art/STYLE.md).

## Not in the repo

- The shaders' animated `.gif` previews (23 MB). `shaders/tools/preview.py` remakes them; the `.png` stills are here.
- The rig lab's `raw/` frames and run logs (213 MB). `riglab/tools/run.sh` remakes them.
- Built `.pk3` files. Zip `shaders/pk3src/` or `riglab/RS_ModelLooksDemo/` to make them.

## Before building on any of it, check on a Quest

- The defaults of `gl_lights`, `gl_customshader`, `gl_custompost` and `vid_preferbackend` on a fresh install.
- A material shader on the standalone renderer (the series has only shipped a post-process shader so far).
- How bad the first-use hitch is when a big skin is drawn with a new translation.
