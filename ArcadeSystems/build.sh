#!/bin/sh
# build.sh -- pack RSQ_ArcadeSystems.pk3 (explicit include list, as tools/build_all.py and build_all.sh).
# Run tools/arcade/mkroom.py first if the room changed: maps/ is generated.
cd "$(dirname "$0")" && python3 ../tools/arcade/words.py || exit 1     # every word a player reads has the owner's say behind it
rm -f RSQ_ArcadeSystems.pk3 && \
zip -q -r -X RSQ_ArcadeSystems.pk3 zscript.txt MAPINFO.txt CVARINFO.txt MENUDEF.txt README.md CREDITS.txt STAFFROLL.txt ANIMDEFS.txt MODELDEF.txt MODELDEF.props MODELDEF.hockey MODELDEF.crane MODELDEF.bar MODELDEF.lounge MODELDEF.stone GLDEFS.neon GLDEFS.rainbow SNDINFO.txt SNDINFO.room TEXTURES.txt TRNSLATE.txt TEXTURES.halls TEXTURES.ambush TEXTURES.rainbow models sprites language.rstips zscript maps textures flats graphics music sounds shaders && echo "built RSQ_ArcadeSystems.pk3"
