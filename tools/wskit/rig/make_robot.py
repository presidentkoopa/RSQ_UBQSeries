#!/usr/bin/env python3
"""make_robot.py: the rig's robot off hand (robot.zs.in) as a test pk3 for one set's gun class prefix.
    python3 make_robot.py RSQGS /tmp/robot_gs.pk3"""
import sys, os, zipfile
HERE = os.path.dirname(os.path.abspath(__file__))
P, out = sys.argv[1], sys.argv[2]
zs = open(os.path.join(HERE, 'robot.zs.in')).read().replace('__P__', P + '_')
with zipfile.ZipFile(out, 'w', zipfile.ZIP_DEFLATED) as z:
    z.writestr('zscript.txt', 'version "4.14"\n' + zs)
    z.writestr('MAPINFO.txt', 'GameInfo { AddEventHandlers = "RBT_Robot" }\n')
    # the rig reads these hooks only when a pack declares them (QuestZDoom 17.3 rig glue)
    z.writestr('CVARINFO.txt', 'server int rbt_on = 0;\nserver int rbt_debug = 0;\n'
               'user string qzt_lhand = "";\nuser string qzt_rhand = "";\nuser float qzt_ltrigger = -1;\nuser float qzt_rtrigger = -1;\n'
               'user float qzt_lgrip = -1;\nuser float qzt_rgrip = -1;\n')
print(out)
