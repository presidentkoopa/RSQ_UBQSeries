#!/bin/sh
# build.sh -- pack RSQ_LaserSight.pk3 (explicit include list; the Linux twin of build.ps1).
# tools/ and docs/ stay out: tools WRITE lumps, docs are prose. MODELDEF.rods, TEXTURES.rsqls, GLDEFS.rsqls and shaders/:
# the main hand's md3 beam and its looks (tools/gen_beams.py --rods).
cd "$(dirname "$0")" && rm -f RSQ_LaserSight.pk3 && \
zip -q -r -X RSQ_LaserSight.pk3 zscript.txt MAPINFO.txt CVARINFO.txt MENUDEF.txt MODELDEF.txt CREDITS.txt language.rstips \
	VOXELDEF.txt VOXELDEF.sets MODELDEF.rods TEXTURES.rsqls GLDEFS.rsqls zscript sprites graphics models/rsqls shaders && echo "built RSQ_LaserSight.pk3 ($(du -k RSQ_LaserSight.pk3 | cut -f1) KB)"
