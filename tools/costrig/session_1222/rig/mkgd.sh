# mkgd.sh <out dir>: the lighting pack and the tier lights' pack from the repo
S=/mnt/user-data/uploads/DOOMWork/_tools/claude_bridge_UZDXREMA/work/structlane
mkdir -p $1; python3 /home/claude/rsq_ubqseries/tools/costrig/mklight.py $S/newR1/RSQ_GlowInTheDark_FIELD_EXPERIMENTAL.pk3 $1/RSQ_GlowInTheDark_FIELD_EXPERIMENTAL.pk3 $S/newV/RSQ_TierLights_FIELD_EXPERIMENTAL.pk3 $1/RSQ_TierLights_FIELD_EXPERIMENTAL.pk3 | tail -3
