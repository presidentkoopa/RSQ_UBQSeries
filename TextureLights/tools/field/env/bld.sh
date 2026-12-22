#!/bin/sh
# bld.sh: builds both FIELD packs from ./TL into ./new (run from the folder that holds TL)
w="$(cd "$(dirname "$0")" && pwd)"; mkdir -p "$w/new"
cd "$w" && WORLD_EXTRA="/mnt/user-data/uploads/bb835ccc-MapsOfChaos_OVERKILL.wad" TL/tools/field/build_all.sh /home/claude/repos/RSQ_UBQSeries/pk3/RSQ_GlowInTheDark_EXPERIMENTAL.pk3 "$w/new" /mnt/user-data/uploads/af4a28a6-doom.wad /mnt/user-data/uploads/DOOMWork/doom2.wad "$w/his_list.txt" /home/claude/repos/RSQ_UBQSeries/pk3 2>&1 | tail -5
