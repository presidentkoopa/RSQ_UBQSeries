# mkgd.sh <out dir>: the lighting pack from the repo
S=/mnt/user-data/uploads/DOOMWork/_tools/claude_bridge_UZDXREMA/work/structlane/newR1/RSQ_GlowInTheDark_FIELD_EXPERIMENTAL.pk3
mkdir -p $1; python3 /home/claude/rsq_ubqseries/tools/costrig/mklight.py $S $1/RSQ_GlowInTheDark_FIELD_EXPERIMENTAL.pk3 | tail -1
