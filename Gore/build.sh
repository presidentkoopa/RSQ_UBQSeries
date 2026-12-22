#!/bin/sh
# build.sh -- pack RSQ_Optimization.pk3 (formerly RSQ_Gore.pk3) (explicit include list). tools/ and generated/ stay out: they are the generator's input
# and its review files. The pk3's generated content (zscript/rsqgo/cards.zs and graphics/rsqgo/, the baked frames the
# tracks show) is written by tools/gen_gore.py; run it (and tools/gore_lint.py) before packing.
cd "$(dirname "$0")" && rm -f RSQ_Gore.pk3 RSQ_Optimization.pk3 && \
zip -q -r -X RSQ_Optimization.pk3 zscript.txt MAPINFO.txt CVARINFO.txt MENUDEF.txt README.md MODELDEF.residue MODELDEF.residuebw MODELDEF.residueb21 MODELDEF.residueb64 MODELDEF.chunks MODELDEF.chunksbw MODELDEF.chunksb21 MODELDEF.chunksb64 MODELDEF.fx MODELDEF.rounds TEXTURES.residue ANIMDEFS.residue GLDEFS.residue TEXTURES.residuebw TEXTURES.residueb21 TEXTURES.residueb64 ANIMDEFS.residuebw ANIMDEFS.residueb21 ANIMDEFS.residueb64 GLDEFS.residuebw GLDEFS.residueb21 GLDEFS.residueb64 ANIMDEFS.paint TEXTURES.paint GLDEFS.paint GLDEFS.skins MODELDEF.paint zscript graphics models shaders && echo "built RSQ_Optimization.pk3"
