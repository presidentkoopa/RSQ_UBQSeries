#!/bin/sh
# build.sh -- pack RSQ_TextureLights.pk3 (an explicit include list; tools/ stays out). RSTLDEFS.txt is written by
# tools/gen_lights.py from the IWAD's own textures; run it again for another IWAD or texture pack.
cd "$(dirname "$0")" && rm -f RSQ_TextureLights.pk3 && \
zip -q -r -X RSQ_TextureLights.pk3 zscript.txt MAPINFO.txt CVARINFO.txt MENUDEF.txt SNDINFO.rstl RSTLDEFS.txt GLDEFS.rstl GLDEFS.sheets GLDEFS.rstlballistics $(ls GLDEFS.rstlmodworld 2>/dev/null) ANIMDEFS.rstl TEXTURES.rstl MODELDEF.rstl README.md language.rstips zscript sprites sounds graphics brightmaps models textures shaders filter $(ls -d rstlbeat 2>/dev/null) 2>/dev/null; \
[ -f RSQ_TextureLights.pk3 ] && echo "built RSQ_TextureLights.pk3"
