# RSQ Arcade Systems

The arcade layer of the Radiant Silvergun Quest series, for stock QuestZDoom 17.3. ZScript and lumps only; no engine
changes. **Stage 1: walk a route.** The words are placeholders.

The room and the title map are built for **RSQ Glow In The Dark** and **RSQ Environment**: every part has its own sector
tag (its own pair of glow colours), the liquids are real liquid flats (they glow and breathe), and the title is under
open sky (weather and an hour). Without them each part still has its own light colour.

A route is five maps picked from whatever map packs you loaded. After each map you stand in a small room and choose
the next one: the easier map on the left, the harder on the right. **A mapset played straight through is not touched**:
the mod only acts on a map when its own saved route says that map is the one being played.

## How to play

| Do this | What happens |
|---|---|
| New Game > **Arcade Route** | You start in the route room. The first time, it reads the loaded maps (a second or two) and draws a route |
| Walk into the **green** lane (left) or the **red** one (right), on into the dark | That map starts. The board beside each lane gives its map's name, monsters and health |
| Finish the map by any exit | The map's usual tally screen, then the room again with the next two maps |
| Finish the fifth map | ROUTE CLEAR: the tally, the ranking, then the STAFF ROLL (about two minutes; any button ends it), and the game returns to the title |
| Close the game in the middle | The route is kept. Arcade Route puts you back in the room with the map you were on |

## Options

Options > Radiant Silvergun Options > RSQ Arcade Systems.

| Row | Default | What it does |
|---|---|---|
| New Route | | Throws the saved route away. The next one is drawn fresh |
| Pistol Start | Off | On: every map of a route starts with the pistol and full health. Off: what you carry comes with you |
| Test and Debug > Seed | 0 | 0 draws a new route each time. Any other number gives the same route to everyone with the same maps loaded |

## With the rest of the series

No mod is required. With **RSQ Miniboss** loaded (a build from 2026-12-21 on), its map scanner measures each map, the
route runs from the least monster health to the most, and the room shows the numbers. Without it the maps are drawn but
not measured.

## What is not there yet

- The title map is not in the Tutorial's look yet (the route room is).
- The title map is a first pass: the scene and its colours. The marine, the boot intro and our own menu are not in yet.
- A secret exit leads to the same room as a normal one.
- Maps that jump to a named map by script (a few in the Compendium) are not left out yet.
- Net play: the route is kept on one machine only.

## Tested

On the series' test rig only (2026-12-21, doom2.wad): a full five-map route with and without RSQ Miniboss, Pistol Start
on and off, the same seed giving the same route, and Doom II MAP01 to MAP06 played straight with the mod loaded and
every "next map" unchanged. **Not tested: a headset, a Quest, the tally screen between a map and the room (the rig has
nobody to press a button on it), dying on a route map, saves, net play, any pack but Doom II.**
