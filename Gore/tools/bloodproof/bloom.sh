#!/bin/sh
# bloom.sh <name> <script> [extra files]: doom2 + Bloom + rig-only pass-through shaders + arena + probe [+ extra]
n=$1; s=$2; shift 2
cd /home/claude/scratch && ./run.sh $n 900 320 0 "$s" /home/claude/basemods/bloom/BloomFINALVERSION.pk3 /home/claude/basemods/bloom/bloom_rigshaders.pk3 gp/out/gparena.wad gp/out/gpprobe.pk3 "$@"
