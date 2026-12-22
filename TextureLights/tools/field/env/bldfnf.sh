#!/bin/sh
# bldfnf.sh: packs ./FlashFlare into ./new/RSQ_FnF_FIELD_EXPERIMENTAL.pk3, with the repo's own include list for
# RSQ_FnF.pk3 (build_all.sh: docs/ and tools/ stay out) plus language.rstips, which the shipped pk3 carries.
w="$(cd "$(dirname "$0")" && pwd)"; mkdir -p "$w/new"; out="$w/new/RSQ_FnF_FIELD_EXPERIMENTAL.pk3"
cd "$w/FlashFlare" && rm -f "$out"
F=""
for f in zscript.txt MAPINFO.txt CVARINFO.txt MENUDEF.txt MODELDEF.txt SNDINFO.txt CREDITS.txt README.md VOXELDEF.txt MODELDEF.torch language.rstips zscript models sprites graphics voxels sounds; do
	[ -e "$f" ] && F="$F $f"
done
zip -q -r -X "$out" $F && ls -la "$out"
