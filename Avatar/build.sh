#!/bin/sh
# build.sh -- pack pk3/RSQ_Avatar.pk3: this folder laid over RSQ Tactical Rig (tools/build_all.py, an "over" pack).
# Python, not zip: lumps both mods have (MAPINFO, zscript.txt, CVARINFO, MENUDEF, MODELDEF, CREDITS) are merged there.
cd "$(dirname "$0")/.." && python3 tools/build_all.py Avatar
