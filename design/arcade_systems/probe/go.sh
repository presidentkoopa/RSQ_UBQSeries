#!/bin/bash
# go.sh name secs cmds files...
n=$1;t=$2;s=$3;shift 3;cd /home/claude/rigdata;rm -rf r_$n;cp -r rig r_$n
(cd r_$n;QZ_RES=200 EGL_PLATFORM=surfaceless LIBGL_ALWAYS_SOFTWARE=1 timeout $t ./qz -iwad /home/claude/rigdata/freedoom2.wad -file "$@" -nosound -skill 4 +logfile /home/claude/rigdata/logs/$n.log $s >/home/claude/rigdata/logs/$n.out 2>&1);echo rc=$?
grep -c . logs/$n.log;grep -E "^ICR|rror|bort|Unknown|could not" logs/$n.log|grep -v GL_|cut -c1-260|uniq|head -${LINES_:-40};cp r_$n/config/*.ini logs/$n.ini 2>/dev/null;ls r_$n|head -0;grep -rhoE "icr_card=.{0,30}" r_$n --include=*.ini|head -2;grep -rhoE "icr_card=.*" r_$n --include=*.ini|wc -c
