# prof2.py <samples> <bin> [top]: the game tic's samples by top script function (self = innermost script fn), RSQGO share, and engine self
import sys,re,collections
src=open('samp2.py').read().split("sel=[]")[0]
exec(src)
top=int(sys.argv[3]) if len(sys.argv)>3 else 22
sel=[]
for (t,st),v in zip(S,V):
    n=[N(x) for x in st]
    if any('RunThinkers' in x or 'P_Ticker' in x for x in n): sel.append((t,n,v))
T=len(sel) or 1
eng=collections.Counter(); inn=collections.Counter(); inc=collections.Counter(); rs=0; ei=collections.Counter()
for t,n,v in sel:
    k=[x for x in n if x not in('?','samp.so','libc.so.6')]; eng[k[0] if k else '?']+=1
    for x in set(k): ei[x]+=1
    names=[F.get(q,q) for q in v]
    if any('RSQGO' in x for x in names): rs+=1
    if names: inn[names[0]]+=1
    else: inn['(no script)']+=1
    for x in dict.fromkeys(names): inc[x]+=1
print('tic samples',T,'| pack',round(100*rs/T,1),'%')
print('SCRIPT self ',[(k,round(100*c/T,1)) for k,c in inn.most_common(top)])
print('SCRIPT incl ',[(k,round(100*c/T,1)) for k,c in inc.most_common(top)])
print('ENGINE self ',[(k,round(100*c/T,1)) for k,c in eng.most_common(top)])
print('ENGINE incl ',[(k,round(100*c/T,1)) for k,c in ei.most_common(top+18)])
