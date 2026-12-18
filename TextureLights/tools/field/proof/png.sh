#!/bin/bash
# png.sh <run> [frame|last] -> /home/claude/work/<run>.png
d=/home/claude/rigdata/shots/$1; f=${2:-last}; [ "$f" = last ] && f=$(ls $d | tail -1)
python3 -c "
from PIL import Image
Image.open('$d/$f').save('/home/claude/work/$1.png'); print('$f')"
