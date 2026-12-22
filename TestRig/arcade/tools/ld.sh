# ld.sh savefile secs : loads a saved game in a fresh config, last picture to stills/ld.png
cd /home/claude/rigdata; A=/home/claude/RSQ_UBQSeries/ArcadeSystems/RSQ_ArcadeSystems.pk3; R=$PWD
rm -rf r_ld d_ld; cp -r rig r_ld; mkdir -p d_ld r_ld/saves/doom.id.doom2.commercial; cp $1 r_ld/saves/doom.id.doom2.commercial/save00.zds
(cd r_ld; QZ_RES=700 QZ_DUMP_EVERY=6 QZ_DUMP_DIR=$R/d_ld EGL_PLATFORM=surfaceless LIBGL_ALWAYS_SOFTWARE=1 timeout $2 ./qz -iwad /mnt/user-data/uploads/DOOMWork/doom2.wad -file $R/mb.pk3 $A $R/driver.pk3 -nosound -loadgame save00.zds +logfile $R/logs/ld.log $3 > $R/logs/ld.out 2>&1); grep "RSQA\|VM\|rror\|annot" logs/ld.log | grep -v GL_ | cut -c1-170 | tail -14; tail -2 logs/ld.out | cut -c1-160; grep -h "rsqas_card=" r_ld/config/*.ini | cut -c1-150; python3 -I -c "
from PIL import Image
import glob
b=sorted(glob.glob('$R/d_ld/*.ppm')); print(len(b)); Image.open(b[-3]).convert('RGB').save('/home/claude/stills/ld.png')"; rm -f d_ld/*.ppm
