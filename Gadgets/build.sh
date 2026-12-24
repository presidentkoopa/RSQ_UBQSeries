#!/bin/sh
# build.sh -- pack RSQ_Gadgets.pk3 (an explicit include list; tools/ stays out). Run tools/assets.py and tools/gadgets.py into first if a sprite, a sound
# or a model changed (tools/age.py writes the skins).
# tools/small.py after age.py: the small things' pictures at 512 (the full-size masters stay in tools/skins_full/, which is not packed).
cd "$(dirname "$0")" && rm -f RSQ_Gadgets.pk3 && \
zip -q -r -X RSQ_Gadgets.pk3 zscript.txt MAPINFO.txt CVARINFO.txt MENUDEF.txt KEYCONF.txt SNDINFO.txt \
	MODELDEF.txt MODELDEF.forged RSQAVHND.txt GLDEFS.txt GLDEFS.forged GLDEFS.looks GLDEFS.holo MODELDEF.holo TEXTURES.txt TEXTURES.looks CREDITS.txt README.md language.rstips zscript shaders models sprites sounds graphics && echo "built RSQ_Gadgets.pk3"
