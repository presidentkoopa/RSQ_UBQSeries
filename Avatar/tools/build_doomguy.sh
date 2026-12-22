#!/bin/sh
# The second body, from RS_Avatar's model to finished pieces:   sh Avatar/tools/build_doomguy.sh <RS_Avatar checkout>
set -e; S=$(cd "$1" && pwd); cd "$(dirname "$0")"
python3 bake.py --doomguy "$S"; python3 doomguy.py; python3 armlayer.py doomguy; python3 wounds.py doomguy; python3 shine.py doomguy
