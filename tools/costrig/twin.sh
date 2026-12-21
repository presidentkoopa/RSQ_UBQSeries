#!/bin/bash
# twin.sh [frames] ["console script"] : twin run of fp/new against /tmp/old_world.fp
cd /home/claude/rig; python3 glt/twin.py /tmp/old_world.fp fp/new cntp/RSQ_GlowInTheDark_FIELD_EXPERIMENTAL.pk3; rm -rf dump_cnt; mkdir dump_cnt
DUMP=${DN:-8} RES=640 EXTRA="+vid_brightness 0 +vid_contrast 1 +vid_gamma 1 +vid_saturation 1 +gl_bloom 0 +gl_multisample 1 $EXTRA" SWAPDIR=$PWD/cntp INI=$PWD/his.ini ./run_g.sh cnt 500 "${2:-+wait 70; god; summon DoomImp; wait 70; +left; wait 35; quit}" | grep -v TierL; grep -aE "[0-9]+\([0-9]+\): error" logs/cnt.log logs/cnt.out | head -5; if [ -n "$DIFF" ]; then python3 glt/readdiff.py dump_cnt; else python3 glt/readtwin.py dump_cnt ${1:-3}; fi
