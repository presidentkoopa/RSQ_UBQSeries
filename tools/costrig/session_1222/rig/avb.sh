python3 - <<'E' | tail -1
import sys; sys.path.insert(0,'/home/claude/av_wt/tools'); import build_all as b; b.OUT='/home/claude/b_av9'; import os; os.makedirs(b.OUT,exist_ok=True); b.build('Avatar')
E
cd /home/claude/rig; ORDER=$PWD/o6.txt INI=$PWD/data/qzdoom.ini timeout 100 bash /home/claude/rsq_ubqseries/tools/costrig/run.sh avc 95 "+wait 300; echo RBT_OK; quit" | head -1; grep -ac RBT_OK logs/avc.log; grep -aE "RSQ_Avatar.pk3:.*line" -A1 logs/avc.log | head; grep -a aborted -B3 -A6 logs/avc.log | head -12
