#!/bin/bash
# mkfield.sh <out dir>: the lighting pack from the rotation's own, today's shaders untouched: Texture Lights' scripts, settings and menu from the repo, Glow In The Dark's scripts as they are in his pack with the settings read bare
set -e; set -- $(realpath -m $1); cd /home/claude/rig/fp; R=/home/claude/rsq_ubqseries; rm -rf new; cp -r rot new
cp $R/TextureLights/zscript/rstl/*.zs new/zscript/rstl/; cp $R/TextureLights/CVARINFO.txt new/CVARINFO.rstl; cp $R/TextureLights/MENUDEF.txt new/MENUDEF.rstl; cp $R/TextureLights/language.rstips new/language.rstltips
cp $R/lab/fx_lab/experimental/gitd_experimental/zscript/rsqgd/rslook.zs new/zscript/rsqgd/rslook.zs; cp new/zscript/rsqgd/rslook.zs $R/TextureLights/tools/field/gitd_rslook.zs
for f in MENUDEF.txt language.rstips; do sed -i 's/Wireframe World, shadows, smoke, sky/Wireframe World, smoke, sky/; s/darkness, shadows, smoke and glow/darkness, smoke and glow/' new/$f; done
# 2026-12-21 (owner: Door Numbers deleted): the row and its tip leave the pack's own menu page (tools/field/neon_menu.txt no longer has them)
sed -i '/tip: Over each door, in red digits: how many monsters wait close behind it\./d; /Option "Door Numbers", "rstl_doornums", "OnOff"/d' new/MENUDEF.txt
grep -q 'rstl/cvkeep.zs' new/zscript.txt || sed -i '0,/#include "zscript\/rstl/s//#include "zscript\/rstl\/cvkeep.zs"\n&/' new/zscript.txt; python3 $R/tools/cvkeep/keep_all.py new RSQGD;  python3 $R/tools/barecv.py new | tail -3; python3 $R/tools/namearg.py new | tail -1; python3 $R/tools/costrig/gitdsig.py new/zscript/rsqgd/handler.zs
if [ -n "$SH" ]; then cp g/shaders/rsqne/*.fp new/shaders/rsqne/; cp tl/shaders/rstl/*.fp new/shaders/rstl/; [ -n "$NOMERGE" ] || python3 $R/TextureLights/tools/field/merge_programs.py new $JOIN; mkdir -p $1; python3 $R/TextureLights/tools/field/merge_tiers.py ${TL:-../rotfull/tl.pk3} $1/RSQ_TierLights_FIELD_EXPERIMENTAL.pk3 tl/shaders/rstl/field_thing.fp; fi
mkdir -p $1; O=$(realpath $1)/RSQ_GlowInTheDark_FIELD_EXPERIMENTAL.pk3; rm -f $O; (cd new && zip -q -r -X $O .); diff -rq rot new | sed 's/^Files rot/ /; s/ differ//' | awk '{print $1}'
