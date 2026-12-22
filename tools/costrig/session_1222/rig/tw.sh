# tw.sh <maps...>: the lighting pack from the repo (sw8), its reads and answers against the last delivered-to-be shader (sw7) on the same pixels
cd /home/claude/rig; bash mkgd.sh /home/claude/sw8; rm -rf fp/new; mkdir -p fp/new; unzip -q /home/claude/sw8/*.pk3 -d fp/new
for m in "$@"; do echo "### $m"; DN=30 ORDER=$PWD/o9.txt MAP=$m bash /home/claude/rsq_ubqseries/tools/costrig/twin.sh 2 "${W:-+wait 330; god; wait 70; +left; wait 20; -left; wait 40; quit}" 2>&1 | grep -v "GLDEFS\|gldefs" | cut -c1-${CUT:-700}; done
