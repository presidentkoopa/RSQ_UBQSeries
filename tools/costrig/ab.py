# ab.py <a.samp> <b.samp>: samples in the game step, in drawing, and all, for two runs of the same script (same tics)
import re,sys,collections
src=open('/home/claude/rig/tools/vsamp.py').read().split("leaf=collections")[0]
for f in sys.argv[1:]:
    a=sys.argv; sys.argv=['x',f,'/home/claude/rig/r/qzdoom']; ns_={}; g=dict(globals()); g['sys']=sys; exec(src,g); sys.argv=a
    R=g['R']; isvm=g['isvm']; c=collections.Counter()
    for ns,v in R:
        c['all']+=1
        for x in ('G_Ticker','D_Display','AF_AActor_FindInventory'):
            if x in ns: c[x]+=1
    print(f,dict(c))
