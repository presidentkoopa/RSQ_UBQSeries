# The RSQ look: style guide

One look for every README, card, mockup and gallery in the series. **Use the kit; don't invent a new style.**
Everything below is in this folder, so read the code if a value here and the code ever disagree. The code wins,
and this page gets fixed.

## The pieces

| Piece | What it is | Made by |
|---|---|---|
| **Big lettering** | Chunky pixel letters, 12 cells tall, the top 6 rows in one colour ramp and the bottom 6 lighter, a dark rim. Titles slant in, blink gold and colour, then hold. | `arcade.py` `rema_text` / `rema_frames` (ramps in `RAMPS`) |
| **Page titles** | Each mod's animated title, its monster walking on both sides | `make_mod_art.py` → `mods/<key>_title.gif` |
| **Section headers** | One animated word header per `## Heading`, in the page's colour, 44 px tall in the README | `apply_readme_art.py` → `heads/<page>/<slug>.gif`; front page `h_*.gif` |
| **Dividers** | The page's monster in the twelve tier colours, a still strip; the front page uses the walking imps | `mods/<key>_divider.png`, `divider_imps.gif` |
| **Icons** | A painted monster sprite, still, 64 x 60, transparent | `make_mod_art.py` → `mods/<key>_icon.png` |
| **Weapon-set icons** | A monster sprite on a gold panel: 104 x 84, rounded 8 px, fill `(52,38,12)`, 2 px edge `(176,128,40)` | `mods/*_icon_set.png`, `*_icon_sprite.png` |
| **Cards and boards** | Dark panels with coloured frames, the small font for labels, a legend row at the bottom | `make_weaponset_art.py` (armoury cards), `arcade.py` `plate`, `frame_box`, `bar`, `small` |
| **Small text** | Fira Sans SemiBold (DejaVu Sans Bold if missing), sizes 11, 15, 21, 27, 34, 42 by `cell` 1-6 | `arcade.py` `_font`, `small` |
| **Score fonts** | The series' own bitmap fonts, for numbers and score-style text | `Score/RSSCFON.fon2`, `RSSCFN2.fon2` via `readme_art_lib.py` |

## Colours

- **Background** `(14,13,18)`, **panel** `(28,26,34)`.
- **Frames by meaning** (armoury cards): gold `(255,196,70)` magazine reload; teal `(60,200,210)` shells;
  purple `(190,120,255)` ammo box; grey `(150,150,160)` no reload; red `(235,70,60)` melee; lime `(150,220,60)` thrown.
- **Lettering ramps:** gold, teal, green, orange, purple, amber, red, blue, lime, grey (`arcade.py` `RAMPS`).
  Header colours: gold, green, blue, purple, cyan, red, orange, steel, pink, lime (`readme_art_lib.py` `COL`).
- **Tier colours** (monsters, dividers): green, blue, purple, cyan, brown, yellow, fireblu, gray, red, abyss,
  black, white, in that order (`make_mod_art.py` `LADDER`).
- **Proposed rarity spine** (not adopted yet, from the 2026-12-07 ideas book): grey, green, blue, purple, gold,
  prismatic. If it is adopted, this section changes first.

## Page layout (every README)

1. The animated title.
2. A one-line pitch in bold, centred.
3. The hero picture (banner, armoury card or icon grid), with `<a name="contents"></a>` on it.
4. A centred link bar: the first four sections bold, the rest plain, joined by `&middot;`.
5. A small table: Download, Plays on, Needs, What it is.
6. The page's divider, then the sections. Each section opens with its animated header and ends with a
   right-aligned `contents ↑` link back to the top.
7. Credits last.

Write in plain, short sentences. Numbers come from the code, and the text says which file.

## Pictures: label what they are

- **Engine shots** say which engine and how they were taken: "QuestZDoom, headset", or "REMA rig, flat mirror
  capture, not a headset".
- **Drawings from the mod's own meshes** (armoury cards) say so in the caption.
- **Concept mockups** carry a bar along the bottom reading **CONCEPT MOCKUP** (white, bold, 14 px), with a short
  note saying where the art came from.
- **Look at every picture before it ships.** Nothing upside down, mirrored wrong, blank, or cut off. Use each
  model's own MODELDEF placement (`md3shot.py` does). Never guess a gun's orientation from its shape.
- **GitHub caches images by file name.** A changed picture gets a new name, or the page keeps showing the
  old one.

## What never goes in

- Another game's art that isn't already in the series (stand-ins must be labelled as stand-ins).
- Anything from Selaco, or a ROM, except README art the owner has okayed.
- Photos of real people.
