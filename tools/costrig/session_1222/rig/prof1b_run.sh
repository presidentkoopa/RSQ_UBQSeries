#!/bin/bash
# prof1.sh <tag> "<SUB classes>" <pk3 names...>: those packs of o2.txt timed inside; idle then a fight
cd /home/claude/rig; P=/home/claude/rsq_ubqseries/tools/costrig/prof4.py; t=$1; s=$2; shift 2; O=${O:-o2.txt}
rm -rf prof_$t; f=""; e=""; for p in "$@"; do f="$f $(grep "/$p.pk3" $O)"; e="$e; s#^.*/$p.pk3#/home/claude/rig/prof_$t/$p.pk3#"; done
SUB=$s python3 $P prof_$t $f | tail -1; sed -E "${e#;}" $O > order_$t.txt
FIRST=$PWD/prof_$t/OPTB_Prof.pk3 ORDER=$PWD/order_$t.txt INI=$PWD/data/qzdoom.ini timeout 560 bash /home/claude/rsq_ubqseries/tools/costrig/run.sh mp_$t 540 "+wait 140; god; optb_all 1; wait 70; echo OPTB PHASE idle; wait 700; echo OPTB PHASE fight; summon ZombieMan; wait 5; summon ShotgunGuy; wait 5; summon DoomImp; wait 5; summon Demon; +attack; wait 500; -attack; echo OPTB PHASE wait; kill monsters; wait 100; netevent rsqmb_fill 1000; wait 5; netevent rsqmb_callin 1; wait 250; echo OPTB PHASE boss; +attack; wait 700; -attack; echo OPTB PHASE end; wait 5; quit" | grep -v "gldefs\|GLDEFS" | head -6
python3 - $t ${N:-30} <<'F'
import json,re,sys
t,N=sys.argv[1],int(sys.argv[2])
ids=json.load(open(f'/home/claude/rig/prof_{t}/ids.json')); ph='pre'; D={}; n={}
for l in open(f'/home/claude/rig/logs/mp_{t}.log',encoding='latin-1'):
    m=re.search(r'OPTB PHASE (\S+)',l)
    if m: ph=m[1]; continue
    for k in('PLAY','UI'):
        if 'PROF '+k in l: n[ph,k[0]]=n.get((ph,k[0]),0)+1
    m=re.search(r'OPTB ([PU]) (\d+) ([\d.]+) ([\d.]+)',l)
    if m: e=D.setdefault(ph,{}).setdefault((m[1],int(m[2])),[0,0]); e[0]+=float(m[3]); e[1]+=float(m[4])
for ph in('idle','fight','boss'):
    r=sorted(((v[0]/n[ph,k[0]],k[0],v[1]/n[ph,k[0]],ids[k[1]]) for k,v in D[ph].items()),reverse=True)
    print('==',ph,'play %.3f ui %.3f'%(sum(x[0] for x in r if x[1]=='P'),sum(x[0] for x in r if x[1]=='U')))
    for a,b,c,d in r[:N]: print(f'  {a:.4f} {b} {c:6.1f}x {d}')
F
