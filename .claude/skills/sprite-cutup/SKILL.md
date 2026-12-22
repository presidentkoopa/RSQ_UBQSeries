---
name: sprite-cutup
description: Cut one of our monster sprites into parts and animate it (breathe, stomp, roar, aim) at 35 frames a second, one set of cuts for all twelve tier colors. Use for living monsters in the halls, GAME OVER, title or any screen where a still sprite looks dead.
---

# Cutting up a sprite and making it move

One still sprite goes in, a moving monster comes out. The drawing stays ours, pixel for pixel: parts are only turned, bent and
moved. Done once, for the Cyberdemon: `tools/arcade/cutup/`. Read `design/SPRITE_CUTUP.md` for what the owner has seen and said.

| File | What it is |
|---|---|
| `cutrig.py` | The cutter. Part (mask, pins, mesh), poses, easing, painting. Knows no monster. |
| `cyberdemon.py` | One monster: its cuts, its pins, its rig, its moves. **Copy this for the next one.** |
| `film.py` | The film: one alone, then all twelve colors. |
| `arap.py` | The bending, from Meta's AnimatedDrawings (MIT, license beside it). Leave it alone. |

Needs `numpy scipy opencv-python pillow`, and `ffmpeg` for a film.

## Steps

1. **Pick the sprite.** Front view (`xxxxA1`), arms clear of the body, both feet seen. Good: Cyberdemon, Imp. Hard: arms or gun across
   the belly (Mancubus, Revenant, Baron), because what is behind the arm was never drawn. Check that it is the same size in every color:
   the cuts are by pixel position.
2. **See it big, with a grid.** `python3 cutrig.py red CYBRA1 out.png`. Read every position off that picture. Do not guess one.
3. **Cut.** One mask a part: body with legs, each arm, head, jaw. Follow the dark line between arm and body. A shoulder belongs to the arm
   **and** the body (`disc`), or a gap opens when it turns. An arm's shadow side goes with the arm.
4. **Fill what was hidden.** Behind the chin goes his own neck, mirrored. `close_holes` fills small gaps. Only his own pixels, never
   painted ones.
5. **Pin.** Shoulder, elbow, wrist, tip. Hips, knees, belly, chest, neck. Four to each foot, or the soles curl.
6. **Pose it six ways and look**, before any animation: rest, breathing, left foot up, right foot up, arms out with the jaw open,
   crouched. Fix cuts here. Every fault in a pose is worse in motion.
7. **Move it.** Use the three in `cyberdemon.py` as a start:
   - `idle`: chest, then shoulder, then elbow, then hand, each a little later than the last. That lag is what makes it alive.
   - `stomp`: the hips go over the foot that stays down. The body dips when a foot lands.
   - `roar`: crouch first (0.4 s), burst open in 0.16 s, hold, settle. Without the crouch it has no weight.
8. **Color it.** `frame()` gives a map of pixel positions, not a picture. `paint(map, load(color, NAME))` gives any color of it.
9. **Film it, look at the film, fix it, then show him.** Several together never move in step: give each its own time.

## Rules

- Nothing flashes. No flames, blood or smoke drawn by code: use our own sprites (`RSK6` smoke, `RSU1` gun burst).
- Draw at 3 to 5 output pixels to a sprite pixel. At 1, a move smaller than a pixel jumps.
- `RSU1` has a dark rim. Lay it on as light (brighter of the two), not as a picture.
- Shadow under the feet, shadow of the arms on the body. Without them the parts look like paper.
- One set of cuts is one viewing angle. A monster that walks round a map needs all of them. A figure that faces you needs one.

## Into the game: not done yet

Nobody has tried this on the engine. The plan, to be proven on the rig first:

- Save the frames as PNGs, with `scale` set so the bigger picture is the old size, and step `picnum` or the state frames.
- A sprite name holds 29 frames, A to `]`. `idle` is 161 tics long: every third tic is 54 frames, two names a color.
- Count the picture memory for the Quest before doing twelve colors.
