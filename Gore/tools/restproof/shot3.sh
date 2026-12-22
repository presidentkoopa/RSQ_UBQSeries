# shot3.sh <name> <class> <n> <files...>: frames of a fight at close range, everything killed at tic 40
n=$1; c=$2; k=$3; shift 3; F=(); for f in "$@"; do F+=("$(realpath $f)"); done
R=/home/claude/scratch/rig_$n; rm -rf $R /tmp/sh_$n; cp -r rigbase $R; mkdir -p /tmp/sh_$n
(cd $R && env QZ_RES=700 QZ_DUMP_EVERY=1 QZ_DUMP_DIR=/tmp/sh_$n EGL_PLATFORM=surfaceless LIBGL_ALWAYS_SOFTWARE=1 LD_LIBRARY_PATH=$R timeout 280 ./qz -iwad /home/claude/scratch/doom2.wad -file "${F[@]}" -nosound -rngseed 4711 $XARGS +map GPARENA -skill 3 "+wait 70; netevent gp_god; netevent gp_fight:$c:$k:40:200; wait 110; quit" > /home/claude/scratch/logs/$n.out 2>&1); rm -rf $R; ls /tmp/sh_$n | wc -l
