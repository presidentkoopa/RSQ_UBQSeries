#!/bin/bash
# fight.sh <name> <pk3 under test or - > [extra console]   -> logs/<name>.log ; prints the summary
n=$1; pk=$2; extra=$3
R=/home/claude/rigdata
files="/home/claude/x/gh/RSQ_UBQSeries/TestRig/maps/rig01.wad /home/claude/work/probes/fight.pk3"
[ "$pk" != "-" ] && files="$files $pk"
IWAD=/mnt/user-data/uploads/DOOMWork/doom2.wad $R/run1.sh $n 60 "god; notarget; $extra wait 120; profilethinkers 8 0; wait 100; profilethinkers 8 0; wait 140; profilethinkers 8 0; wait 240; profilethinkers 8 0; wait 400; profilethinkers 8 0; wait 20; quit" $files
python3 - "$R/logs/$n.log" <<'PY'
import re,sys
t=open(sys.argv[1],errors='replace').read()
t=re.sub(r'\x1c.','',t)
print('\n'.join(l for l in t.splitlines() if l.startswith('FIGHT t=') and (int(re.search(r't=(\d+)',l).group(1))%140==0 or 'RSDR' in l))[:1500])
for l in t.splitlines():
    if l.startswith('RSDR'): print(l)
# profile tables
tabs=re.split(r'Total, ms\s+Averg, ms\s+Calls\s+Actor class',t)[1:]
for i,tb in enumerate(tabs):
    rows=re.findall(r'^\s*([\d.]+)\s+([\d.]+)\s+(\d+)\s+(\S+)',tb,re.M)
    tot=sum(float(r[0]) for r in rows); calls=sum(int(r[2]) for r in rows)
    top=sorted(rows,key=lambda r:-float(r[0]))[:4]
    print('profile %d: thinkers %.3f ms, %d ticked; top: %s'%(i+1,tot,calls,', '.join('%s %.3f x%s'%(r[3],float(r[0]),r[2]) for r in top)))
PY
