#!/bin/sh
# corruption_cards_patch.sh <CorruptionCards-v6.3b.pk3> <out.pk3>: THE SMALL PATCH FOR RELEASE (owner 2026-12-24 16:10: "we need corruption cards as a standalone small patch for release, it isn't our mod").
# Three script files of the public v6.3b with the break room's lines in them (corruption_cards_patch.patch). Loaded after Corruption Cards they stand in for its own: the engine finds an
# #include by its full name and takes the last file loaded (zcc_parser.cpp). Without Corruption Cards nothing reads them.
set -e; H=$(cd "$(dirname "$0")" && pwd); O=$(realpath -m "$2"); T=$(mktemp -d); unzip -q "$1" 'zscript/corruptioncards/functions.zscript' 'zscript/corruptioncards/main.zscript' 'zscript/corruptioncards/ui.zscript' -d "$T"
sed -i 's/\r$//' "$T"/zscript/corruptioncards/*; (cd "$T" && patch -s -p1 < "$H/corruption_cards_patch.patch"); cp "$H/corruption_cards_patch.txt" "$T/README.txt"; rm -f "$O"; (cd "$T" && zip -qrX "$O" zscript README.txt); rm -rf "$T"; echo "built $O"
