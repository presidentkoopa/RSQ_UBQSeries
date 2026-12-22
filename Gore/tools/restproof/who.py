import sys,collections
exec(open('samp2.py').read().split("sel=[]")[0])
pat=sys.argv[3]; C2=collections.Counter(); T=0
for (t,st),v in zip(S,V):
    n=[N(x) for x in st]
    if not any('P_Ticker' in x for x in n): continue
    T+=1
    k=[x for x in n if x not in('?','samp.so','libc.so.6')]
    if k and pat in k[0]:
        names=[F.get(q,q).split(' ')[0] for q in v]
        C2[names[0] if names else k[1]+' < '+(k[2] if len(k)>2 else '')]+=1
print(T,[(k,round(100*c/T,1)) for k,c in C2.most_common(9)])
