#!/bin/bash
# mkshaders.sh : regenerate the field's shaders from the repo's sources in a scratch copy (rig/fp/tl, rig/fp/g); the repo's own generated files are not touched
set -e; cd /home/claude/rig/fp; R=/home/claude/rsq_ubqseries; rm -rf tl g; cp -r $R/TextureLights tl; mkdir -p out g
python3 tl/tools/field/build_field.py $R/pk3/RSQ_GlowInTheDark_EXPERIMENTAL.pk3 out/g.pk3 /home/claude/rig/data/doom.wad /mnt/user-data/uploads/DOOMWork/doom2.wad | tail -1; cd g; unzip -q ../out/g.pk3
