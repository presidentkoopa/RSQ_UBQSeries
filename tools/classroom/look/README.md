# Looking at the training map without starting the game

Draws the walls, the boards and the models on show from the map file itself. It is no game start, and no headset:
it shows what stands in front of what, not how a room feels. Monsters, letters and the avatar are not drawn, and
see-through light beams come out solid. Needs `pip install moderngl shapely pillow numpy`.

    python3 charts.py <RSQCLASS.wad> <Controls folder> <out folder>    every controls board, one sheet
    python3 boards.py <RSQCLASS.wad> <Controls folder> <out folder>    every board with words, and a turn round every room
    python3 cut.py    <RSQCLASS.wad>,<Controls folder>                 how much of each board is hidden, from nine places
    python3 cross.py  <RSQCLASS.wad> [another]                         lines of the map that cross each other (there must be none)
