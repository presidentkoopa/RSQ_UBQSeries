#!/bin/bash
# reel.sh <tag> [body 0|1|2] [secs]   a video of the show reel (tools/movetest mode 10) from the rig's frames (TEST ONLY)
tag=$1; body=${2:-0}; secs=${3:-30}
D=/home/claude/rigdata; C=/home/claude/rsq_ubqseries/Companion
rm -f $D/pk3/movetest.pk3; (cd $C/tools/movetest && zip -q -r -D $D/pk3/movetest.pk3 .)
rm -rf $D/dump_$tag; mkdir -p $D/dump_$tag
QZ_RES=${QZ_RES:-480} QZ_DUMP_EVERY=1 QZ_DUMP_DIR=$D/dump_$tag IWAD=$D/doom2.wad WARP=1 $D/run.sh reel_$tag $secs "rsqco_debug 1; rsqco_body $body; rsqco_mt 10; rsqco_mt_far ${FAR:-95}; rsqco_mt_half 150; kill monsters; god; notarget" $C/RSQ_Companion.pk3 $D/pk3/movetest.pk3 >/dev/null
n=$(ls $D/dump_$tag/*.ppm 2>/dev/null | wc -l)
last=$(grep -h "RSQCO MT [0-9]" $D/logs/reel_$tag.log | tail -1 | awk '{print $3}')
# drop a frame the engine was cut off in the middle of
lastf=$(ls $D/dump_$tag/*.ppm | tail -1); rm -f "$lastf"; n=$((n-1))
fps=$(python3 -c "print(round($n/max($last/35.0,1),2))")
echo "frames $n, last tic $last, so $fps frames a second"
ffmpeg -y -loglevel error -framerate $fps -pattern_type glob -i "$D/dump_$tag/*.ppm" -vf "crop=iw*0.62:ih*0.56:iw*0.19:ih*0.27,scale=960:-2:flags=neighbor" -c:v libx264 -pix_fmt yuv420p -crf 20 $D/shots/reel_$tag.mp4
rm -rf $D/dump_$tag
ls -la $D/shots/reel_$tag.mp4 | awk '{print $5, $9}'
