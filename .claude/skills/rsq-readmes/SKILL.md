---
name: "rsq-readmes"
description: "Use when writing, cleaning up, checking or updating any README for PresidentKoopa's Doom VR repos (RSQ_UBQSeries, RSQ_ and RS_ mods), or the copy inside a pk3."
---

# RSQ readmes: the standard

The owner, 2026-12-25: "This is the standard" for readmes going forward. Live examples in RSQ_UBQSeries: `README.md` (front page), `Whip/README.md` (a mod page), `Companion/README.md` (the original model), `lab/fx_lab/experimental/gitd_field/README.md` (written from a full code read).

## The rules

1. **Players first, short.** One or two paragraphs on what it feels like and what you do. No settings, class names, rig notes or dates.
2. **The deep dive goes behind the Contents.** Technical, as long as it needs to be. Nothing useful is thrown away: it moves down.
3. **No photos, renders or screenshots on the series pages.** Only the monster graphics: animated titles, icons, monster dividers and word headers. The showpiece page (below) is the one exception.
4. **True to the code.** Read the code and the shipped pk3 before claiming anything. Handoff notes describe old builds in places. Never write that a mod is untested or has not been worn in a headset: the owner plays the whole series (his word, 2026-12-25). Doubts go to him, not on the page.
5. **No stale copies.** The page in the repo and the README.md inside the pk3 match.
6. **Plain words.** Short sentences, American spelling, no hype the code cannot back.

## A mod page, top to bottom

1. The title gif, centered: `design/readme_art/mods/<key>_title.gif`
2. `# RSQ <Name>`
3. One or two player paragraphs
4. `**[Download <pk3>](https://github.com/presidentkoopa/RSQ_UBQSeries/raw/main/pk3/<pk3>)**.` then what it needs, and what must not be loaded with it
5. `Plays on QuestZDoom 17.3. Part of [DOOM ARCADE VR](../README.md).`
6. Divider, the Contents header, a numbered list linking every section
7. Divider, `# The deep dive`
8. Each section: divider, word header, text. Usual order: Overview, How to play, Keys, Options, Works with, Limits, **Credits last**

Keep every credit and licence line. When sections are renamed, keep the old `<a name>` anchors.

## The front page

- The DOOM ARCADE VR banner, one line, then the monster icon grid as contents.
- Get started in a few numbered steps.
- Each mod: its title gif, a line or two, Download, Full page. Grouped by what it is for.
- Mods no longer in use: a red X over the icon (`make_retired_art.py`), in one small grid after the mods. Ask which are retired. Never guess.
- Offer only the weapon set the owner says is current. Check, since it changes.
- Load order, conflicts, buttons, flat-screen play and credits: folded in `<details>` under Technical.
- Its headings are `###` on purpose. Do not run `apply_readme_art.py` on it.

## The showpiece page

For the flagship and the weapon sets, when he asks for wow. Here the pictures do the talking.

1. **Open with movement.** A wide moving title, one line of what it is, one short line of what you do. Then one more moving picture that shows the whole range at once.
2. **One line a section, then pictures.** A joke or a plain fact, ten words or so. "Junk that shoots." "Five games. One fire." If a line explains, cut it or fold it away.
3. **Show it changing.** A gun that swaps its parts beats three pictures of it. One wall, one light, one place in the frame, so only the gun moves. Heat, sparks, a clean cut. No spinning.
4. **Rhythm.** One wide, then two, then three close-ups, then wide again. Never the same gun twice in a row.
5. **Look closer.** Find what somebody hid on the model: writing scratched in a stock, a sticker, a plug on a cord. Crop tight and let the caption be dry. Read the writing off the picture before quoting it.
6. **Names sit on the picture,** small, bottom left, in one style. No tables of specs.
7. **The strongest picture leads its section,** even when it is not the whole gun.
8. **Fold the rest.** "The other nine", and every technical word, go in `<details>` at the end. Alt text says what is in the picture.
9. **Where it stands:** a short table near the end, one plain line a set, checked against the repo that day. What plays, what is next.
10. **Only finished pictures from the repo.** Newest look only: when a gun gets a new look, every old picture of it goes. Keep the scripts that made them beside the pictures.

Budget: about 30 MB of pictures on the page, no single one over 2.5 MB. Cut frames first, then quality.

## The art

Read `design/readme_art/STYLE.md` and `NOTES.md` first. Titles and icons: `make_mod_art.py`. Banner and Vanilla Doom Guns: `make_front_art.py`.

One word header, run as `python3 h.py <full repo path> <key> <color> "<Title>"`. It writes the gif and prints the line to paste. It prints `../` for a page one folder deep; add more for deeper pages. Match the mod's title color.

```python
import sys, os
root, key, color, title = sys.argv[1:5]
sys.argv = ['x', root]
d = root + '/design/readme_art'
src = open(d + '/apply_readme_art.py').read().split("if __name__=='__main__'")[0]
exec(src.replace("HERE=os.path.dirname(os.path.abspath(__file__))", "HERE=%r" % d))
look = TXT.get(color, color); COL[look] = C2.get(look) or COL[look]
text, sc = art_text(title); name = slug(title)[:60]
os.makedirs(f'{d}/heads/{key}', exist_ok=True)
header(text, look, f'{d}/heads/{key}/{name}.gif', sc=sc)
print(f'<a name="{slug(title)}"></a><img src="../design/readme_art/heads/{key}/{name}.gif" alt="{title}"' + (' height="44"' if sc == 3 else '') + '>')
```

The divider: `<p align="center"><img src="../design/readme_art/mods/<key>_divider.png" alt=""></p>`

## The copy inside the pk3

Replace only that file, from the mod's own folder: `zip -q -X <full path to pk3> README.md`. Then compare name, CRC and size of every other entry before and after: all must be identical. If the pk3 is older than its source, do not rebuild it. Say on the page what the download lacks, and tell the owner.

## Before publishing

- Diff old against new: only photos, captions, old menus and replaced openings may be gone.
- Check every link, anchor and image path against the files on the branch.
- Render the page and look at it. A slanted or cut title is the slide-in animation caught mid-move.
- Fetch main first; other lanes push all day. After pushing, confirm the page itself is on the remote: in a sparse checkout `git add` skips new files without `--sparse`.

## Stay in the lane

A readme job changes readmes, their art and the README inside a pk3. It never edits game code, builds new code or launches the engine unless the owner plainly asks for that. Found a bug? Report it, with the file and line.

When reporting back: short, what is live, what needs his eye, one question at most.