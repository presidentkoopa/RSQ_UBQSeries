# README art

**Style rules for every picture and page: [STYLE.md](STYLE.md).**

The front page's title banner, section headers, imp divider and the mod web. All drawn from the series' own files:
the Score fonts (`Score/RSSCFON.fon2`, `RSSCFN2.fon2`) and the painted monster art (`MonsterRecolour/rsrecolour/`).

Run from anywhere, with the repo root and an output folder:

    python design/readme_art/make_readme_art.py   <repo> design/readme_art    # title banner, divider, first headers
    python design/readme_art/make_readme_art_2.py <repo> design/readme_art    # the other headers
    python design/readme_art/mod_web_edges.py     <repo>                      # counts the strings, writes mod_web_edges.json
    python design/readme_art/make_mod_web.py      <repo> design/readme_art    # the corkboard (uses mods/*_icon.png)
    python design/readme_art/make_keys_art.py     <repo> design/readme_art/screens   # the two keys pictures
    python -I design/readme_art/make_readme_screens.py <uploads> <BD22 renders> design/readme_art/screens  # game pictures
    python design/readme_art/make_mod_art.py      <repo> design/readme_art/mods   # each mod README's title and divider

A string in the mod web from A to B means A's ZScript names (in quotes, so it can find it) a service B declares. Network
events and names read off other mods are not counted. The monster on each photo is decoration only.

The mod web, 2026-11-27: 117 strings between 20 mods. RSQ Accessibility is gone from it (being removed). The shared
options-menu code (rsmenu.zs) and the How To Play code being added (howto*.zs) are not counted. The folders Monsters and
MonsterRecolour are not read (owner's order): RSQ Monsters is a node with the strings other mods' code names to it
(RSQMN_ services), and make_mod_web.py draws each photo from `mods/<key>_icon.png`, not from MonsterRecolour.
`make_mod_art.py` still reads MonsterRecolour's sprites; it was not run for this.

## One presentation for every README

    python design/readme_art/make_mod_art.py     <repo> design/readme_art/mods   # every page's title and divider
    python design/readme_art/apply_readme_art.py <repo>                          # titles, word headers, dividers

`apply_readme_art.py` is the one to run after adding a section or a README (add a new README to its PAGES table and to
`make_mod_art.py`). On each page it puts the animated title above the first heading, turns every `## Heading` into an
animated word header in the page's colour (`heads/<page>/<slug>.gif`), and puts the page's still divider before each
header and in place of a `---` rule. Each header keeps an `<a name="slug">` in front of it, the same slug GitHub gave
the heading, so links to a section still work. `###` headings stay text. Run again, it only converts new `## ` lines.

The front page's own banner, its chain headers (`h_*.gif`) and the imp divider are made by `make_readme_art.py` and
`make_readme_art_2.py`.

## The front page (2026-11-16)

Intro, the contents grid (each mod's monster, `mods/<key>_icon.png`, linking to its section), In short, then one
section per mod: the mod's own animated title (a link to its page), a short introduction that hands off to the next
section, a few pictures, and a link to the mod's full page. The mod sections are not `## ` headings, so
`apply_readme_art.py` leaves them alone.

## The front page (2026-11-27)

Rewritten from the mods' new READMEs (each written from its code that day). Kept: the title banner and the contents
grid (7 across; RSQ Accessibility's cell gone, so the last row has 6). RSQ Monsters' section text is kept as it was.
New pictures in `screens/`: the owner's game screenshots (grenade types, the mega blast, the Wheel's ring and holster
screen, the watch card and the small card, two sabers, the lasers, the top of the view) cropped and framed by
`make_readme_screens.py`, BD22 VR Reloaded's reload renders, and the two keys pictures (`make_keys_art.py`: the buttons
of each hand, and where on your body). The keys pictures and the front page's Keys table carry the same lines: change
them together.

## The front page (2026-12-04)

Put in the order of the ModDB page (BD VR Reloaded 3.0 + RSQ Arcade 2.0), with the owner's words from it. Kept at the
top: the title banner, the one-line intro and the contents grid; the grid's Gore cell now reads Optimization (the
folder is still `Gore/`). Then: what it is and the download links, In short, Controls (the full button tables folded
into a details block), The mods one by one in the ModDB's order (each: its divider, its title, a Main Page link, the
owner's paragraph, and his ModDB screenshot for it, linked from media.moddb.com: the old front page's rig pictures
and clips are gone from here and stay on each mod's own page), Load order and install (the ModDB's example order), then the
old page's reference parts as they were (the pk3s, What needs what, It's all connected, Options), the owner's notes,
and Credits. Removed: Where it stands (the 2026-11-27 audit note). `RSQ_Gore.pk3` added to the old names to take out.

## The weapon sets' cards, the series map and the status board (2026-12-07)

    python3 design/readme_art/make_weaponset_art.py <repo>     # cards/: wos_armoury, gnrc_armoury, series_map, status_board

`md3shot.py` draws each gun from its set's own meshes: the MODELDEF block that has the gun's Ready frame, its MD3 at
that frame, flat-shaded, coloured from its skin (a surface on `rsr_clear.png` is left out, as the engine leaves it).
`arcade.py` is a copy of the series' README kit (boxes and labels); card titles use `readme_art_lib.py`'s lettering.
The status board reads git: each pk3's last commit, and whether any code in its folder changed after it. Run it again
after a pk3 is rebuilt. The weapon set pages' headings were made by `apply_readme_art.py` (those two pages only).

## The front page (2026-12-24)

Cut down to: the banner, the monster grid, Get started, then each mod as its title, a line or two, Download and Full page.
Reference (load order, what needs what, buttons, flat screen, credits) is folded under Technical at the foot. No photos
or screenshots: monster icons and titles only. The only weapon set on it is Vanilla Doom Guns.

    python3 design/readme_art/make_front_art.py <repo> design/readme_art    # doom_arcade_vr.gif, Vanilla Doom Guns' title and icon

Do not run `apply_readme_art.py` on this page: its headings are `###`, on purpose.

Mods no longer in use get a red X over the icon and sit in the grid at the end of the mods:

    python3 design/readme_art/make_retired_art.py <repo> tacticalrig_icon melee_icon shieldsaw_icon guncards_icon lasersight_icon \
        bd22_reloaded_icon_sprite wos_reloaded_icon_set gnrc_reloaded_icon_set vanillaplus_icon_set bwolf_reloaded_icon_sprite

## The mod pages (2026-12-24)

Every mod in use follows Companion's page: the title, one or two paragraphs for players, the download and what not to load
it with, Contents, then "The deep dive" with the reference (Overview, How to play, Keys, Options, Works with, Limits) and
Credits last. No photos or screenshots: titles, dividers and word headers only. New sections go in the deep dive and in Contents.
