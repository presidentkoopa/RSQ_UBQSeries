#!/bin/sh
# zbh.sh <name> <script> [extra files]: doom2 + ZBloody Hell (0a-0d) + arena + probe [+ extra]
n=$1; s=$2; shift 2
cd /home/claude/scratch && ./run.sh $n 600 320 0 "$s" /home/claude/basemods/blood/_Blood_0a_ZBloody_Hell.wad /home/claude/basemods/blood/_Blood_0b_ZBloody_Hell_v1915.pk3 /home/claude/basemods/blood/_Blood_0c_ZBloody_Hell_Caleb.pk3 /home/claude/basemods/blood/_Blood_0d_ZBloody_Hell_Patch.pk3 gp/out/gparena.wad gp/out/gpprobe.pk3 "$@"
