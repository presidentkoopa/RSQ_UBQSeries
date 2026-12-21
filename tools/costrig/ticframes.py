# ticframes.py <deep_X.json.gz> <qzdoom.exe> <phase> : frames with a game step against frames without, what each part of the program costs in them (ms a frame)
import sys,collections
src=open(__file__.replace('ticframes','deep')).read(); src=src[:src.index('T = collections.Counter(); self')]; exec(src)
ph=sys.argv[3]; R=[]
for t,p,m,off,st in S['samples']:
    if p!=ph: continue
    k=[fn(o)[0] for o in chain(st)]
    if m=='qzdoom.exe' and fn(off): k.append(fn(off)[0])
    R.append((t,k,m))
SW,TIC=0x4e4e70,0x213950; fr=[]; cur=[]; was=False
for i,(t,k,m) in enumerate(R):
    sw=SW in k
    if was and not sw and cur: fr.append(cur); cur=[]
    was=sw; cur.append(i)
dt=[min(R[i+1][0]-R[i][0],.02) if i+1<len(R) else 0 for i in range(len(R))]
C={True:collections.Counter(),False:collections.Counter()}; N=collections.Counter(); TT=collections.Counter()
for f in fr:
    tic=any(TIC in R[i][1] for i in f); N[tic]+=1
    for i in f:
        TT[tic]+=dt[i]
        for x in set(R[i][1]): C[tic][x]+=dt[i]
print(ph,'frames with a step',N[True],'without',N[False],'| ms a frame: with %.2f, without %.2f'%(1000*TT[True]/max(N[True],1),1000*TT[False]/max(N[False],1)))
d=sorted(((1000*C[True][x]/N[True]-1000*C[False][x]/N[False],x) for x in C[True]),reverse=True)
for a,x in d[:34]: print('  %+5.2f  with %.2f without %.2f  %s'%(a,1000*C[True][x]/N[True],1000*C[False][x]/N[False],nm(x)))
