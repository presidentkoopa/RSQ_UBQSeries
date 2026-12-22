from kit import *
random.seed(1221)
V=[m for m in MAPS if m['exit'] and m['title'] and m['mon']>=15]
V.sort(key=lambda m:m['hp']);n=len(V);used=set();T=[]
last=None
for s in range(5):
    row=[];cnt=collections.Counter()
    for j in range(s+1):
        pct=.03+s*.15+(j/max(s,1) if s else 0)*(.12+.055*s)
        i=int(min(pct,.985)*n)
        c=sorted([m for m in V if m['title'] not in used and abs(V.index(m)-i)<14],key=lambda m:abs(V.index(m)-i)*.5+cnt[m['motif']]*9+cnt[m['set']]*3)
        m=c[0];used.add(m['title']);cnt[m['motif']]+=1;cnt[m['set']]+=1;row.append(m)
    row.sort(key=lambda m:m['hp']);T.append(row)
L='ABCDEFGHIJKLMNO';k=0;R=[]
for s,row in enumerate(T):
    for j,m in enumerate(row):
        R.append(dict(z=L[k],s=s,j=j,set=m['set'],map=m['map']));print(L[k],s+1,m['set'],m['map'],m['title'],m['mon'],m['hp'],m['boss'],m['secrets'],m['motif'],'SECRET' if m['sexit'] else '');k+=1
json.dump(R,open('route.json','w'))
print(collections.Counter(m['motif'] for m in MAPS))
