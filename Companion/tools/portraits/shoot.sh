# shoot.sh <res> <poses...>
cd /home/claude/work/photo/pk && rm -f ../photo.pk3 && zip -qr ../photo.pk3 . ; R=$1; shift
cd /home/claude/bonerig; O=/home/claude/work/photo/f; rm -rf $O; mkdir -p $O; S="wait 60; "; for i in "$@"; do S="$S ph_n $i; wait 62; qz_state;"; done
env QZ_HMD="0 1.05 0 0 0 0" QZ_RHAND="0.2 0.3 0.6 30 0 0" QZ_LHAND="-0.2 0.3 0.6 30 0 0" QZ_RES=$R QZ_DUMP_EVERY=${EV:-4} QZ_DUMP_DIR=$O EGL_PLATFORM=surfaceless LIBGL_ALWAYS_SOFTWARE=1 timeout ${T:-280} ./qz -iwad /mnt/user-data/uploads/DOOMWork/doom2.wad -file /tmp/mw/pk3/RSQ_Companion.pk3 /home/claude/work/photo/photo.pk3 -nosound -nostartup +set qz_hz 12 +set rsqco_laser 0 +set rsqco_lamp 0 +set crosshair 0 +set screenblocks 12 +logfile $O.log -skill 1 +map RSQPHOTO "+$S quit" > $O.out 2>&1
tr '\r' '\n' < $O.log | grep -a "PHOTO [0-9]\|aborted\|cript error\|QZ\|qz" | cut -c1-150 | head -8; ls $O | wc -l
