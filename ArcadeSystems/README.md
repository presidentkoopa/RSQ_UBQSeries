<p align="center"><img src="../design/readme_art/mods/arcadesystems_title.gif" alt="RSQ Arcade Systems"></p>

# RSQ Arcade Systems

**Turn every map pack you own into one long arcade run.** Beat a map, walk back into the break room, pick the next one from two hallways, and see how deep you can get. Green is the lighter map, red is the heavier one.

Between maps, spend your gold, play pool, bet on monster fights, have a drink, or save on the memory card. Your whole route fits in an eighteen-letter password, so a friend can play the same run and chase your score.

**[Download RSQ_ArcadeSystems.pk3](https://github.com/presidentkoopa/RSQ_UBQSeries/raw/main/pk3/RSQ_ArcadeSystems.pk3)**. It needs no other mod, and maps you play the normal way are not touched. Single player only for now. The newest parts have only been checked on the test rig.

Plays on QuestZDoom 17.3. Part of [DOOM ARCADE VR](../README.md).

<p align="center"><img src="../design/readme_art/mods/arcadesystems_divider.png" alt=""></p>

<a name="contents"></a><img src="../design/readme_art/heads/arcadesystems/contents.gif" alt="Contents" height="44">

1. [Start](#start)
2. [Chase a friend's score](#chase-a-friends-score)
3. [Pick a map](#pick-a-map)
4. [The break room](#the-break-room)
5. [The bar, the lounge and the lanes](#the-bar-the-lounge-and-the-lanes)
6. [The bathrooms](#the-bathrooms)
7. [How a run goes](#how-a-run-goes)
8. [Options](#options)
9. [With other mods](#with-other-mods)
10. [What was tested](#what-was-tested)
11. [Credits](#credits)

<p align="center"><img src="../design/readme_art/mods/arcadesystems_divider.png" alt=""></p>

# The deep dive

<p align="center"><img src="../design/readme_art/mods/arcadesystems_divider.png" alt=""></p>

<a name="start"></a><img src="../design/readme_art/heads/arcadesystems/start.gif" alt="Start" height="44">

1. Load the pack with your map packs. At the start, the board check reads every map you have loaded and draws each one as a little plan. A press skips it. Mapsets that share map names (nearly all have a MAP01) hide each other in QuestZDoom; `tools/arcade/own_names.py` makes a pack that gives each map a name of its own, and then every one is found.
2. Pick **GAME START**, then Arcade Route.
3. The first time, enter your three letters. They go on the ranking.

<p align="center"><img src="../design/readme_art/mods/arcadesystems_divider.png" alt=""></p>

<a name="chase-a-friends-score"></a><img src="../design/readme_art/heads/arcadesystems/chase-a-friends-score.gif" alt="Chase a friend's score">

No server and no account. Your whole route fits in eighteen letters.

1. In the break room, smack the **PASSWORD** board beside the memory card. Your password comes up.
2. **SCREENSHOT** under it saves a picture to send. It goes where your other screenshots go.
3. Your friend picks PASSWORD on the title. A keyboard hangs in front of him: he points a controller at the keys and pulls the trigger. The difficulty is asked after that. On a flat screen it is the mouse or a real keyboard.
4. He starts **the same route from its first map**, with your name and score on his board and on the ranking.

You both need the same maps loaded. The password holds the route, your name, your score and how far you got: no guns and no gold.

<p align="center"><img src="../design/readme_art/mods/arcadesystems_divider.png" alt=""></p>

<a name="pick-a-map"></a><img src="../design/readme_art/heads/arcadesystems/pick-a-map.gif" alt="Pick a map" height="44">

Both maps stand in front of you as holograms, with their monsters, items and secrets counted. Take the **green** hallway for the lighter of the two or the **red** one for the heavier.
Either way, it is harder than the map you just beat.

The hallways turn. You walk on a steel grate over nukage or lava while the neon frames roll around you, each at its own pace. Your steps send rings of light through the floor.

<p align="center"><img src="../design/readme_art/mods/arcadesystems_divider.png" alt=""></p>

<a name="the-break-room"></a><img src="../design/readme_art/heads/arcadesystems/the-break-room.gif" alt="The break room" height="44">

| | What it does |
|---|---|
| **Memory card** | Slap it and eight save slots open beside it. Touch an empty one to save, or pull a full one out to load it |
| **Route map** | The whole route, your times and your kills. Touch a map to see it, slap one of the next two to go there, pull one off to swap it, punch the board to break it |
| **Radio** | Finds every music mod you have loaded. The right knob picks, the left one is the volume. OG MAP MUSIC gives you the maps' own songs |
| **Tombstone** | Sells continues: 1000 gold, twice as much each time |
| **Bestiary** | Every monster you have met, killed and been killed by |
| **Gun bench** | Turn your gun over in your hands, or change what is on it. With RSQ Companion, Rip's guns come after yours, and a gun you carry to his chest is his too |
| **Lucky Claw** | Lean the stick, push the red button. What it picks up is yours |
| **Air hockey** | Take the paddle. First to seven. With RSQ Companion, Rip takes the other end |
| **Gadget machine** (RSQ Gadgets) | Nineteen one-use gadgets, 750 to 2000 gold. Knock on the glass and the shelves turn to the rest |
| **Gun kiosk** (Gun Bonsai VR) | Swap one upgrade on your gun for another, 100 gold and up |
| **Knife switch** (RSQ Miniboss or Monsters) | Up: monsters one color harder, free. Down: one color easier, 150 gold |
| **Arcade cabinet** | The ranking |

<p align="center"><img src="../design/readme_art/mods/arcadesystems_divider.png" alt=""></p>

<a name="the-bar-the-lounge-and-the-lanes"></a><img src="../design/readme_art/heads/arcadesystems/the-bar-the-lounge-and-the-lanes.gif" alt="The bar, the lounge and the lanes">

Through the opening in the right wall.

**The bar** pours thirteen drinks, each with its own effect on the next map. Beside it are a pool table and a poker machine. With RSQ Companion, take a cue and Rip takes the other.

**The ring** lies under the windows. Two monsters fight. Lay a hand on the red or the blue coaster on the counter to bet gold.

**The lounge** has a jukebox, a table game, ski ball and a window over the highway. **The bowling room** is through the door in the bar.

<p align="center"><img src="../design/readme_art/mods/arcadesystems_divider.png" alt=""></p>

<a name="the-bathrooms"></a><img src="../design/readme_art/heads/arcadesystems/the-bathrooms.gif" alt="The bathrooms" height="44">

Two of them, one teal and one violet, for any monster, behind the doorway in the back wall between the two plants. A hell knight keeps the towels.

- **Stall doors** swing both ways: walk in, or push them with a hand.
- **Toilets** flush from the button on top.
- **Taps** run while your hands are under them. The bottle beside each one is soap.
- **The mirrors are real.** With RSQ Avatar loaded, you are in them.
- **WASH YOUR HANDS** glows over the door on your way out. Come out with wet hands and he holds out a towel. Come out without washing and he growls.

<p align="center"><img src="../design/readme_art/mods/arcadesystems_divider.png" alt=""></p>

<a name="how-a-run-goes"></a><img src="../design/readme_art/heads/arcadesystems/how-a-run-goes.gif" alt="How a run goes" height="44">

**A board is five maps.** Beat all five and a new board is up when you get back. Your gold, continues, score and guns stay with you.

**The world outside changes** with every board: clear, then rain and thunder, then a blackout, then the city on fire. The weather is RSQ Environment's; without it, the sky is plain.

**The monsters change color** the further you get (RSQ Miniboss or RSQ Monsters): Common to Blue on the first board, Purple to Brown on the second, Yellow to Gray on the third, then Red and Abyss.

**Everything you killed** on the last map lies in the hallway behind you. Once a board is done, that hallway turns turquoise. Walk in to end the run there, or pick a map and go on.

**Die, and you have ten seconds** to press fire and try the map again. Let it run out and the run is over.

**The ranking** goes by how many maps you beat, then the highest monster color you beat one at, then your score.

**Your map packs come first.** Doom's, Doom II's, TNT's and Plutonia's own maps only fill in when the packs run short, and their boss maps always come last.

<p align="center"><img src="../design/readme_art/mods/arcadesystems_divider.png" alt=""></p>

<a name="options"></a><img src="../design/readme_art/heads/arcadesystems/options.gif" alt="Options" height="44">

Options > Radiant Silvergun Options > RSQ Arcade Systems.

| Row | Default | What it does |
|---|---|---|
| New Route | | Throws the route away. The next one is new |
| Pistol Start | Off | On: every map starts with the pistol and full health. Off: you keep what you carry |
| Test and Debug > Seed | 0 | 0 gives a new route each time. Any other number gives the same route to everyone with the same maps loaded |

<p align="center"><img src="../design/readme_art/mods/arcadesystems_divider.png" alt=""></p>

<a name="with-other-mods"></a><img src="../design/readme_art/heads/arcadesystems/with-other-mods.gif" alt="With other mods" height="44">

- **RSQ Glow In The Dark** and **RSQ Environment** light the room and put weather over the title. Environment's weather is also outside the lounge's window on later boards.
- **RSQ Score** fills in the score.
- **RSQ Monsters**: the dead in the purple hallway keep their colors.
- **SynthDoom, Yamaha Overdrive, Soundscapes of Cosmic Horror** and other music mods show up on the radio. They keep quiet on the title and in the break room until you pick them.
- **Corruption Cards v6.3b**: load [RSQ_CorruptionCards_Patch.pk3](https://github.com/presidentkoopa/RSQ_UBQSeries/raw/main/pk3/RSQ_CorruptionCards_Patch.pk3) after it, and no cards are dealt in the break room.

<p align="center"><img src="../design/readme_art/mods/arcadesystems_divider.png" alt=""></p>

<a name="what-was-tested"></a><img src="../design/readme_art/heads/arcadesystems/what-was-tested.gif" alt="What was tested" height="44">

- **On the test rig, with doom2.wad:** a run from the title to the staff roll, the break room's games, a continue, GAME OVER, saving and loading, and passwords. Doom II's MAP01 to MAP06 played the normal way with nothing changed.
- **On the test rig, standing in them:** the turning hallways. The lights your steps throw have not been seen there, and the steel's light was changed afterwards.
- **Not run again since the hallways and the keyboard went in:** the whole run above.
- **Compiled only:** the keyboard you point at, and the bathrooms.
- **Not tested:** a Quest's speed, how it sounds, and the real music mods on the radio.

Single player only for now. In a net game the radio, the route map, the memory card and the continue screen do nothing. Games saved in the break room with an older version do not load, and passwords
of eleven letters no longer work.

<p align="center"><img src="../design/readme_art/mods/arcadesystems_divider.png" alt=""></p>

<a name="credits"></a><img src="../design/readme_art/heads/arcadesystems/credits.gif" alt="Credits" height="44">

[CREDITS.txt](CREDITS.txt). The staff roll in the game names everybody credited in the series.
