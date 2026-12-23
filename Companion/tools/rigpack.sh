#!/bin/bash
# pack.sh: zip the companion as it stands, and the walker, for the rig (TEST ONLY)
C=/home/claude/rsq_ubqseries/Companion; P=/home/claude/rigdata/pk3
rm -f $P/RSQ_Companion_dev.pk3 $P/walker.pk3
(cd $C && zip -q -r -D $P/RSQ_Companion_dev.pk3 zscript.txt MAPINFO.txt CVARINFO.txt MENUDEF.txt MODELDEF.txt zscript models sprites)
(cd $C/tools/walker && zip -q -r -D $P/walker.pk3 .)
rm -f $P/scenario.pk3; (cd $C/tools/scenario && zip -q -r -D $P/scenario.pk3 .)
