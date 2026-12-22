BD="games/rot1.pk3 games/rot2.pk3 games/rot3.pk3 games/rot4.pk3 games/rot5.pk3 games/rot6.pk3"
OLD=/home/claude/rsq_ubqseries/pk3/RSQ_Optimization.pk3; NEW=/home/claude/rsq_ubqseries/Gore/RSQ_Optimization.pk3
r1() { XARGS="-rngseed 4711" taskset -c $1 ./run.sh $2 300 "wait 60; netevent gp_godonly; netevent gp_idle:130; netevent gp_killat:200:200:900; wait 1060; quit" $3 $BD $4 gp/out/gpprobe.pk3 >/dev/null 2>&1; }
for m in MAP15 MAP20; do for r in 0 1; do r1 $r bo$r.$m $m $OLD & r1 $((1-r)) bn$r.$m $m $NEW & wait; done; done
