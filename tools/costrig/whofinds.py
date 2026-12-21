# whofinds.py <samples> <native name part> : which script asks for it (innermost < its caller), share of the step
import re,sys,collections
src=open('/home/claude/rig/tools/vsamp.py').read().split("leaf=collections")[0]; f0,w0=sys.argv[1:3]; sys.argv=['x',f0,'/home/claude/rig/r/qzdoom']; exec(src)
c=collections.Counter(); d=collections.Counter(); n=0; tot=0
for ns,v in R:
    if 'G_Ticker' not in ns and 'P_Ticker' not in ns: continue
    tot+=0.2 if isvm(ns[0]) else 1
    if not any(w0 in x for x in ns[:4]): continue
    n+=1; k=[x for x in v if not x.startswith(('Actor.CountInv','Actor.TakeInv','ScriptUtil'))]; c[(k or ['engine'])[0]]+=1; d[(k or ['engine'])[-1]]+=1
print(n,'of',round(tot)); print('ASKED BY', '; '.join('%s %d'%x for x in c.most_common(40))); print('FROM', '; '.join('%s %d'%x for x in d.most_common(20)))
