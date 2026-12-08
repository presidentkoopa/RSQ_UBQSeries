#!/bin/bash
# Flat (vr_mode 0) REMA capture run for RS_ModelLooksDemo, on the linux rig's prebuilt engine.
#   run.sh <name> <seconds> <scene> <first-shot-s> <interval-s> <count> [engine args...]
# Own HOME (does not touch the rig's run/home). Frames -> riglab/raw/<name>_NN.png (cropped game window).
L=/tmp/modellooks/riglab; RIG=/tmp/wt_zm/tools/linux_rig
N=$1; T=$2; S=$3; F=$4; I=$5; C=$6; shift 6
export DISPLAY=:77 SDL_AUDIODRIVER=dummy HOME=$L/home XDG_RUNTIME_DIR=/tmp/xdg
mkdir -p $HOME $L/raw /tmp/xdg; rm -f $L/raw/${N}_*.png
pgrep -f "Xvfb :77" >/dev/null || (setsid Xvfb :77 -screen 0 1920x1080x24 >/dev/null 2>&1 < /dev/null &); sleep 1
(cd $L/RS_ModelLooksDemo && rm -f ../RS_ModelLooksDemo.pk3 && zip -qr -X ../RS_ModelLooksDemo.pk3 . -x '*.swp')
( sleep $F; for k in $(seq -w 1 $C); do xwd -root -silent > /tmp/rl_${N}_$k.xwd; (convert xwd:/tmp/rl_${N}_$k.xwd ${CROP:--crop 1536x864+192+108} +repage $L/raw/${N}_$k.png; rm -f /tmp/rl_${N}_$k.xwd) & sleep $I; done; wait ) &
cd $RIG/bin
timeout -k 10 $T ./doomxr -iwad /usr/share/games/doom/freedoom2.wad -nosound -nomusic -nocrashdialog \
  +vr_mode 0 +vid_preferbackend 1 -warp 1 -skill 3 -file $L/RS_ModelLooksDemo.pk3 \
  +rs_demo $S +r_drawplayersprites 0 +screenblocks 12 +crosshair 0 +con_notifylines 0 "$@" > $L/raw/$N.stdout 2>&1
rc=$?; wait
grep -i -n "error\|warning\|unknown\|not found\|could not" $L/raw/$N.stdout | grep -v "ALSA\|OpenAL\|libopenal" | head -30
echo "exit $rc"
