# under.py <samples> <outermost script name> [n]: what it spends, by innermost script and native
import os,sys,collections
os.environ['SKIP']='4'
src=open('/home/claude/rig/tools/vsamp.py').read().split("leaf=collections")[0]; f0,rt,n=sys.argv[1],sys.argv[2],int(sys.argv[3]) if len(sys.argv)>3 else 30; sys.argv=['x',f0,'/home/claude/rig/r/qzdoom']; exec(src)
L=collections.defaultdict(lambda:[0,0,0]); I=collections.Counter(); NT=collections.Counter()
for ns,v in R:
    if not v or v[-1]!=rt: continue
    j=next((i for i,x in enumerate(ns) if x.startswith('VMExec') or x=='VMCall'),None)
    if j is None: continue
    k=0 if isvm(ns[0]) else (1 if 'FName::NameManager::FindName' in ns[:j] else 2); w=W if k==0 else 1
    L[v[0]][k]+=1
    for q in set(v): I[q]+=w
    if k: NT[(v[0],ns[:j][-1])]+=1
print('innermost'); [print('  %6.1f vm %3d names %3d native %3d %s'%(c[0]*W+c[1]+c[2],*c,k)) for k,c in sorted(L.items(),key=lambda x:-(x[1][0]*W+x[1][1]+x[1][2]))[:n]]
print('inclusive'); [print('  %6.1f %s'%(c,k)) for k,c in I.most_common(n)]
print('natives'); [print('  %3d %s <- %s'%(c,k[1],k[0])) for k,c in NT.most_common(n)]
