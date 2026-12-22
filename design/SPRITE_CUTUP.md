# CUTTING UP OUR SPRITES SO THEY MOVE

2026-12-22. A tool, a film and a skill. **Not in the game yet. Not tried on the engine.**

Owner, 13:02: "you're telling me that there exists no software opensource on all of github that could allow you to slice up our
colored monster sprites and animate them?" It exists, and this is it. He saw the film at 13:12 and said to push it, with a skill and
a note. He has not said more about how it looks.

- **The film:** `arcade_systems/cutup_2026-12-22/cyberdemon.mp4` (19 s)

![](arcade_systems/cutup_2026-12-22/film_sheet.png)

- **The six test poses:** `arcade_systems/cutup_2026-12-22/poses.png`
- **The tool:** `tools/arcade/cutup/`
- **How to do the next monster:** `.claude/skills/sprite-cutup/SKILL.md`

## What it is

One still sprite, `CYBRA1`, 82 by 108 pixels, cut into body, head, jaw, hand arm and gun arm. Each part bends on a mesh. He breathes,
shifts his weight, stomps, roars with the jaw open, raises the gun and fires twice, at 35 frames a second. Every pixel is his own.

One set of cuts drives all twelve colors, because every color of the sprite is the same size with the same layout.

The storm, the hex floor, the smoke and the gun burst in the film are ours too. **They are a stand for the film, not a proposal for a
look.** The look is the neon hall (`ARCADE_LOOK.md`).

## Where it fits

- **The two halls ahead** hold what is alive in the maps to come. A figure that breathes and turns its head there is this.
- **GAME OVER:** the last enemy that killed him is already in the middle panel, from its own frames. This gives it a body that moves.
- **Not** the violet hall: those are dead.

These are suggestions. He has not picked one.

## What is left

1. One monster in one hall on the rig: saved frames, right size, right speed. That proves the way in.
2. Picture memory and speed on the Quest.
3. The next monsters. Each needs its own cuts. Arms across the body (Mancubus, Revenant, Baron) are harder: what is behind the arm
   was never drawn.
4. Only the front is cut. Enough for a figure that faces him, not for one walking round a map.

## Credit

The bending is `arap.py` from Meta's AnimatedDrawings, MIT license, kept beside it as `LICENSE.AnimatedDrawings`. It is a tool only and
goes in no pk3. Two lines were changed so it runs on today's numpy.

Other open source tools for this, looked up and **not tried**: COA Tools 2 (Blender), Bone-2D (in a browser), See-through (splits one
picture into layers and paints what was hidden; made for anime art).
