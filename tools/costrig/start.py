# start.py <samples> <binary> : a start by the engine's own steps (inclusive share of all samples)
import sys,re,collections
src=open('/home/claude/rig/tools/samp.py').read(); src=src[:src.index('incl=collections')]; src=src.replace("if l.startswith('MAP '):","if l[0] in 'VFN': continue\n    if l.startswith('MAP '):"); exec(src)
c=collections.Counter(); s1=collections.Counter(); n=0; T=[t for t,_ in S]
for t,s in S:
    ns=[name(x) for x in s[2:]]; n+=1
    for x in set(ns): c[x]+=1
    s1[ns[0] if ns else '?']+=1
print(n,'samples over %.1f s'%(T[-1]-T[0]))
print('INCL',', '.join('%s %.1f%%'%(a,100*b/n) for a,b in c.most_common(110) if len(a)>2))
print('SELF',', '.join('%s %.1f%%'%(a,100*b/n) for a,b in s1.most_common(25)))
