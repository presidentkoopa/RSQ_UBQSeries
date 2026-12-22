# THE ARCADE LOOK

What Capcom, Konami and SNK put on a screen when nothing is happening, and how we do it with our own art. Part 1 of
`HANDOFF_ARCADE_LOOK_2026-12-22.md`. Everything under "Seen" was looked at as a picture on 2026-12-22.

**Not seen, so not claimed:** anything moving. Every screen was a still, so no frame count here is measured; the timings in the
moves table are our own choice. Also not found as pictures: the Metal Slug mission tally, the Sunset Riders bounty count, 3rd
Strike's grade screen, Vampire Savior, Marvel vs. Capcom, Forgotten Worlds, Radiant Silvergun.

## THE THEME IS THE NEON HALL. It is settled.

![](arcade_systems/look_2026-12-22/third_hall.jpg)

Owner, 2026-12-22 12:56, of the film of the green hall: "i like how you made this ... it's fucking upsetting you can't just settle on a theme. that was the
whole point of this lane".

**Everything still to be made in this mod is made of what the halls are made of**, and nothing else: OTEX panels with neon painted in
(`tools/arcade/hallart.py`), the honeycomb floor, posts and beams with a tube down each, rings with cut corners, real depth going away into
the dark, Doom's own figures standing or lying in it, and one slow swell of light running down it. One color to a place: green, red, violet.

- No numbers and no words where the figures can say it (owner 11:51).
- No new style, no other game's screen, no gold.

**The stat wall is out. In its place is a third hall, behind the stand, violet, with everyone he killed on the map lying in it**
(`zscript/rsqas/fallen.zs`): a few by the mouth, or a hall full. The two halls ahead hold what is alive in the maps to come; the one behind,
the dead of the last. Still in the old look and due for this one: GAME OVER's panels, the ranking, the tally, the stage card, the two boards.

Five walls were made before it and are out: the bars (last in commit `5e92c08c6`), and the four pictures in `look_2026-12-22/rejected/`: the heap, the bench,
the stage ("this is not a casino game") and the group portrait ("you saw one screen from Mystara ... and stole it").

## End of level screens, looked at in full playthroughs (archive.org, "Arcade Longplay")

| Game | What happens when the level ends |
|---|---|
| The Punisher (Capcom) | The picture goes dim. Both players stay where they stand, the boss's body stays on the floor, plain white words over it. About six seconds later the words are gone and the two of them talk. |
| Shock Troopers 2nd Squad | The level grays out and stops. The hero steps in front of it, half the screen. |
| Mutation Nation (SNK) | He stands in the room he cleared and points. One line of words slides in. |
| Burning Fight (SNK) | He poses in the street he cleared. One word. |
| Ninja Commando (ADK) | No words. They fly on through the way out. |
| The Simpsons (Konami) | No tally. She rides on, then a small game. |

**What they share: the level is never left.** The end of a level is the place you just fought in, gone quiet. The hero is still in it, the
bodies are still in it, and there is one line of words or none. Only The Punisher and Shock Troopers count anything.

## Seen

| Screen | What is there |
|---|---|
| Shadow over Mystara, shop | A room. The keeper, waist up, fills a third of the width behind a counter that runs the whole width. Goods lie on the counter at angles with shadows, no boxes. The cursor is your character's gauntlet. A name shows only under the thing touched. EXIT is a wooden signpost. |
| Mystara, player select | One painting of all six in a stone room, a storm in the window. The ones not picked are dimmed to the room's brown; the picked one gets full color. Names on small metal plates pinned over the picture. |
| Mystara, high scores | The four players stand in the scene with fists up over a burning plain. First place's number is about twice the size of the rest. |
| Mystara, game over | The stage stays, empty, two treasure chests left behind. Two words. The unused strips top and bottom are carved stone, never black. |
| Mystara, in play | Each status bar is made of its class's own material: brick, chainmail, stone. The portrait breaks out at the corner. Every figure has a hard shadow. |
| Red Earth, map | A parchment map fills the screen; real little objects stand on it. |
| Red Earth, boss arrives | The same map, closer, with the boss's giant see-through shadow over most of it. |
| Red Earth, level up | The hero twice: once huge and cropped, breaking out of the bars, over half the width; once small. Three lines of text; only the name and the number are colored. |
| Red Earth, continue | The beaten hero sits on a disc of dirt, half the screen. The count is the biggest thing after him. A ten-digit password, top left, overlaps him. |
| Red Earth, end of battle | The tally happens in the arena. The winner poses, the giant body still lies there, the number floats in the air. |
| Red Earth, game over | Two words over an emblem barely lit from above. |
| Metal Slug X, game over | The words are dug into dirt, in a pool of light, beside an empty helmet. **The words are the scene.** |
| Metal Slug X, soldier select | Four huge painted faces in iron. The one you are on is in full color, the others gray. |
| Metal Slug X, high scores | Plain names, but behind them the blueprint of a tank in dim green lines. |
| 3rd Strike, player select | One face takes the left half, cropped. The rest are small circles in a slanted cluster. One hot gradient. |
| 3rd Strike, game over | One red bar across a dimmed portrait; the letters are holes in the bar and you see him through them. |
| 3rd Strike, score ranking | Each row: slanted blade, name in fire colors, number in gold, grade, the fighter's face. |
| Sunset Riders, in play | The HUD is carved wood in each player's color. Bodies stay where they fell. A warning is a red burst standing at the danger. |
| Turtles in Time, select and scores | Four figures in mid-leap, no boxes. The turtle leans through the list, sword across the rows. |

## The rules. Yes or no, for every screen

1. Is it a **place**? Could you say where the camera is standing?
2. Does one thing own it, at least a third of the width or height?
3. Are the numbers small, and quieter than the figures?
4. Is every number **on or beside the thing it counts**, not in a column?
5. Is every surface a material? No flat color, no thin outline boxes.
6. Is all black on purpose?
7. Does something cross the frame?
8. Does everything standing or lying have a shadow?
9. Does one light come from one side, and touch every piece?
10. Do things sit at different angles?
11. Are the letters drawn for this world, not stamped on it?
12. Two letter colors at most for ordinary numbers, a third for the bad news?
13. Could half the words go? Take them out.
14. Is the thing that does not matter now dimmed instead of removed?
15. Do three things move after everything has landed?

## The moves

Timings are ours, to be tuned on film (35 tics a second).

| Move | Seen on | Tics | In this engine | Our picture |
|---|---|---:|---|---|
| Giant shadow of the boss behind it all | Red Earth map | 50 | one sprite at 3x, dark, a lit edge | the tier frames of the worst kill |
| Hero huge and cropped | Red Earth level up, 3rd Strike | 12 | model or sprite past the frame's edge | the marine's model, the gun models |
| Dim the rest, light the one | Mystara, Metal Slug | 8 | alpha and light per sprite | the tier's black picture |
| Goods lying at angles | Mystara shop | 6 each | real gun models on a real shelf | `GNRC_Reloaded/models` |
| Bodies stay | Sunset Riders, Red Earth | 5 each | death frames, turned with `roll`, flipped | `RSQ_BabelTiers_*`, the IWAD |
| Number floats in the scene | Red Earth end of battle | hold | sprites at the thing's depth | the same |
| Letters made of the scene | Metal Slug | none | baked picture | OTEX rock, wood, iron |
| Bar made of its owner | Mystara | none | baked picture | `OCHRM`, `OIRON`, `OWOOD`, `OBONE` |
| Sky that crawls | not seen moving; ours | always | texture scroll | `Environment/textures/rsenv/sky`, 14 skies, 64 frames each |
| Fire at the edges | Mystara scores | 2 a frame | sprite frames | `Score/sprites/revivefire`, `RVF1` to `RVF6` |
| Splat behind bad news | the red burst in Sunset Riders | 5 | sprite behind the number | `Score/sprites/rscrit/RCRE`, `RCRF` |
| Holes for letters | 3rd Strike game over | 10 | baked picture over a live sprite | any tier frame |

## Our screens

| Screen | Breaks rules | The one idea that fixes it |
|---|---|---|
| Stat wall | 1, 2, 4, 5, 6, 7, 8, 9, 10 | Done: the third hall. |
| GAME OVER | 1, 5, 6, 8 | The thing that killed him stands over him, a third of the screen or more, on real ground. The words are cut into that ground. |
| Boards over the halls | 1, 5, 7 | A window into the map: its own sky and walls, its worst monster leaning out over the frame. |
| Ranking | 1, 2, 5 | Iron slabs that drop and hit. Each row has the face of what killed that player.  |
| Stage card | 5, 9 | The giant shadow crosses it. |
| Tally | 1, 4 | It happens where he stands: the numbers come off the bodies. |

## What our own art turned out to be

- The guns are real 3D models. Rendered 640 pixels wide they are the best-looking thing we own, and the wall had them 40 wide.
- `Monsters/sprites/monsters/<kind>/T01..T13` holds different monsters, not just recolors, at up to 190 pixels.
- 25,022 of the repo's PNGs are **see-through placeholders** and hold no art: 10,204 of the 10,261 in `QuestSaber/sprites/ubqs`, all
  9,584 in `GunCards/sprites/ws`, all 5,234 in `gnrcblank` and `wosblank`. The other 57 in `ubqs` are good: lightning, blue
  electric balls, star bursts, rings, spark sprays.
- The IWAD has a hand-drawn name for every Doom 2 map (`CWILV00` on), and `WINUM`, `WITIME`, `WIOSTK`. A map that has no name picture
  needs another way.
- OTEX has bone, chains, straps, chimneys, tanks and fences: whole back walls without drawing one.

## The tools

`tools/arcade/look/`: `kit.py` (scale, turn, tint, rim light, outline, shadow), **`portrait.py`** (`DO=film` for the film), the rejected `heap.py`, `bench.py`, `stage.py`,
`marines.py` (poses). `tools/arcade/modelshot.py`: a lit picture of any MD3 at any angle and size.

## Links

- Mystara: shrines.rpgclassics.com/arcade/ddsom, gamesdb.launchbox-app.com/games/details/8397
- Red Earth: hardcoregaming101.net (Red Earth / Warzard)
- Metal Slug X: gamesdb.launchbox-app.com/games/details/9021
- 3rd Strike: gamesdb.launchbox-app.com/games/details/39183
- Sunset Riders: hardcoregaming101.net/sunset-riders
- Turtles in Time: gamesdb.launchbox-app.com/games/details/7689
