# mkshot.sh <order> <tag> <map>
cd /home/claude/rig; rm -rf dump_$2; mkdir dump_$2; MAP=$3 DUMP=6 RES=${RES:-900} EXTRA="+gl_bloom 0 +rstl_shadow 0 +crosshair 0 +fov 75 +r_drawplayersprites 0 +rstl_darkcorner 0 +screenblocks 12" INI=$PWD/data/qzdoom.ini ORDER=$PWD/$1 bash run_g.sh $2 900 "+wait 100; god; notarget; wait ${WT:-190}; quit" ${PB:-/tmp/mk.pk3} | head -1; grep -a "^MK" logs/$2.log; python3 - $2 <<'P'
import cv2,glob,sys
F=sorted(glob.glob('/home/claude/rig/dump_%s/*.ppm'%sys.argv[1])); print(len(F)); cv2.imwrite('/tmp/mk/%s.png'%sys.argv[1],cv2.imread(F[-1]))
P
