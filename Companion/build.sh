#!/bin/sh
# build.sh -- pack RSQ_Companion.pk3 (explicit include list, as tools/build_all.py and build_all.sh).
# Run tools/wear_avatar.py first if RSQ Avatar's models, maths or measures changed: models/, MODELDEF.txt and gen_avatar.zs are made by it.
cd "$(dirname "$0")" && rm -f RSQ_Companion.pk3 && \
zip -q -r -X RSQ_Companion.pk3 zscript.txt MAPINFO.txt CVARINFO.txt MENUDEF.txt MODELDEF.txt MODELDEF.gun MODELDEF.lamp MODELDEF.wrist MODELDEF.std RSQCOSTD.txt MODELDEF.sets RSQCOSET.txt ANIMDEFS.txt TEXTURES.txt RQCMOVES.txt SNDINFO.txt CREDITS.txt README.md language.rstips zscript models sprites graphics sounds && echo "built RSQ_Companion.pk3"
