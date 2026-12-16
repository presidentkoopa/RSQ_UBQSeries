#!/bin/sh
# build.sh -- pack RSQ_Droplets.pk3 (an explicit include list; tools/ stays out). Run tools/gen_stamps.py and
# tools/gen_data.py first if the art, the shapes or the tile count changed.
cd "$(dirname "$0")" && rm -f RSQ_Droplets.pk3 && \
zip -q -r -X RSQ_Droplets.pk3 zscript.txt MAPINFO.txt CVARINFO.txt MENUDEF.txt SNDINFO.rsdr ANIMDEFS.rsdr TEXTURES.rsdr GLDEFS.rsdr MODELDEF.rsdr README.md language.rstips zscript models textures shaders sounds graphics 2>/dev/null; \
[ -f RSQ_Droplets.pk3 ] && echo "built RSQ_Droplets.pk3"
