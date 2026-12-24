#!/bin/sh
# build.sh -- pack pk3/RSQ_Avatar.pk3: this folder alone (tools/build_all.py).
cd "$(dirname "$0")/.." && python3 tools/build_all.py Avatar
# the outfits, a file of their own
python3 Avatar/tools/fits_pack.py pk3/RSQ_Avatar_Skins.pk3
