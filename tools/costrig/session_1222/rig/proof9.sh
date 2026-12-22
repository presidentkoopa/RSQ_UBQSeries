cd /home/claude/rig; export DIFF=1 DN=${DN:-4} ORDER=$PWD/o9.txt; T=/home/claude/rsq_ubqseries/tools/costrig/twin.sh
W="+wait 200; god; noclip; wait 25; +forward; +speed; wait 70; +left; wait 50; -left; wait 70; +right; wait 30; -right; wait 90; quit"
F="+wait 200; god; give all; use Rifle; wait 35; summon ExplosiveBarrel; wait 5; summon DoomImp; wait 10; +attack; wait 60; +left; wait 15; -left; wait 30; +lookdown; wait 10; -lookdown; wait 40; -attack; use RocketLauncher; wait 40; +attack; wait 30; -attack; wait 60; +left; wait 40; -left; wait 60; quit"
for m in ${FM:-E1M1 E1M4 E2M1}; do echo "fight $m: $(MAP=$m bash $T 3 "$F" 2>&1 | grep -E "ALL PIXELS|differ" | tail -5 | cut -c1-200)"; done
for m in ${WM:-E1M2 E1M4 E1M6 E2M1}; do echo "walk $m: $(MAP=$m bash $T 3 "$W" 2>&1 | grep -E "ALL PIXELS|differ" | tail -4 | cut -c1-200)"; done; echo PROOF_END
