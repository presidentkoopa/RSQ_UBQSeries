# $1 outdir  $2 console script (after map load)  $3 res
cd /tmp/r; rm -rf $1; mkdir -p $1
timeout 2400 env EGL_PLATFORM=surfaceless LIBGL_ALWAYS_SOFTWARE=1 QZ_RES=${3:-1200} QZ_DUMP_EVERY=1 QZ_DUMP_DIR=$1 ./qz -iwad /home/claude/dl/doom2/doom2.wad -file $(cat /tmp/lu_files) /tmp/ltmap.pk3 +logfile $1/log.txt +notarget +god +crosshair 0 +r_drawplayersprites 0 +show_messages 0 +bd_tips 0 +rsqlt_lineup_class BaronofHell2 +map RSQLINE "+$2" >/dev/null 2>&1
echo "$1 exit $? frames $(ls $1/*.ppm 2>/dev/null | wc -l)"
