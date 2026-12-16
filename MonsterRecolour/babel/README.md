# RSQ Babel Tiers: the tier packs for Project Babel's monsters

Owner 2026-12-16 04:24: "Scope the feasability of giving these monsters the full RSQ Treatment, for use with the WoS,
GNRC, and Vanilla+ Sets."

`pk3/RSQ_BabelTiers_<Colour>.pk3`, twelve packs: Project Babel's monsters (Enemies for Vanilla: Project Babel Monsters
Only 2.0) painted in the twelve tier colours, with each tier's look. Same method as the Brutal Doom and XMVE packs
(`RSQ_BDXMTiers_<Colour>.pk3`), and the same paths, so **load one set of tier packs or the other, never both**.

`pk3/RSQ_BabelTiers_Common.pk3` is Project Babel Monsters Only 2.0 itself, unchanged, under the Common tier's name
(owner 2026-12-16 05:05), so the thirteen files are the whole set.

Load order: weapon set (WoS Reloaded, GNRC Reloaded or Vanilla+), the thirteen `RSQ_BabelTiers_*.pk3`, the RSQ series
with `RSQ_Monsters.pk3`.

| Here | What |
|---|---|
| `rsrecolour/<colour>/<LUMP>.png` | the painted frames (1,311 a colour: Babel's 1,174 and the Doom frames of the same sprite names it leaves alone) |
| `death_frames.txt` | Babel's death-only frames; shipped in each pack as `rsrecolour/deadframes.txt`, which RSQ Monsters reads in place of Brutal Doom's table |
| `Monsters/tools/recolour/families_babel/` | the recipes: Brutal Doom's per monster, on Babel's sprite names, without the hand masks drawn for Brutal Doom's frames |

Build: `python3 tools/build_babel_art.py` (add `--bake DOOM2.WAD ProjectBabel_MonstersOnly.pk3` to paint again).
