#!/bin/sh
# RSQ Ballistics: pack pk3/RSQ_Ballistics.pk3 and pk3/RSQ_Ballistics_Holes.pk3 (the Doom 2 material list; see tools/gen_holes.py).
set -e
H="$(cd "$(dirname "$0")" && pwd)"
OUT="${OUT:-$H/../pk3}"
mkdir -p "$OUT"
OUT="$(cd "$OUT" && pwd)"      # absolute: the second pack is zipped from another folder
cd "$H"
rm -f "$OUT/RSQ_Ballistics.pk3"
zip -q -r -X "$OUT/RSQ_Ballistics.pk3" zscript.txt MAPINFO.txt CVARINFO.txt MENUDEF.txt SNDINFO.txt ANIMDEFS.txt MODELDEF.rsqbl SURFACES.rsqbl language.rstips README.md zscript shaders textures sprites sounds graphics models
echo "built $OUT/RSQ_Ballistics.pk3"
cd "$H/holes_addon"
rm -f "$OUT/RSQ_Ballistics_Holes.pk3"
zip -q -r -X "$OUT/RSQ_Ballistics_Holes.pk3" filter
echo "built $OUT/RSQ_Ballistics_Holes.pk3"
