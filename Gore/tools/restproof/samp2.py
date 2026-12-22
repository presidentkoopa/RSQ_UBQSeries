# samp2.py <samples> <bin> [k]: the busiest stretch: self and inclusive time by engine function and by script function
import sys,subprocess,bisect,collections,re
f,bn=sys.argv[1:3]; S=[];V=[];F={};M=[]
for l in open(f,errors='replace'):
    p=l.split()
    if l.startswith('MAP '): a,b=[int(x,16) for x in p[1].split('-')]; M.append((a,b,int(p[3],16),p[6] if len(p)>6 else ''))
    elif l.startswith('V'): V.append(p[1:])
    elif l.startswith('F '): F[p[1]]=' '.join(x.split('=',1)[1] for x in p[2:] if '=' in x)
    else: S.append((float(p[0]),[int(x,16) for x in p[1:]]))
sy=[]
for l in subprocess.run(['nm','-C','-n','--defined-only',bn],capture_output=True,text=True).stdout.splitlines():
    p=l.split(' ',2)
    if len(p)==3 and p[1] in 'tTwWiu': sy.append((int(p[0],16),re.sub(r'\(.*','',p[2])))
A=[x[0] for x in sy]; base=min(m[0]-m[2] for m in M if m[3].endswith('/qzdoom')); M.sort(); MS=[m[0] for m in M]
def nm(x):
    i=bisect.bisect_right(MS,x)-1
    if i<0 or x>=M[i][1]: return '?'
    if M[i][3].endswith('/qzdoom'): return sy[bisect.bisect_right(A,x-base)-1][1]
    return M[i][3].split('/')[-1] or '?'
C={}
N=lambda x:C.setdefault(x,nm(x)) if x not in C else C[x]
sel=[]
for (t,st),v in zip(S,V):
    n=[N(x) for x in st]
    if any('RunThinkers' in x or 'P_Ticker' in x for x in n): sel.append((t,n,v))
print('samples in the game tic',len(sel),'of',len(S))
self_=collections.Counter(); inc=collections.Counter(); vm=collections.Counter()
for t,n,v in sel:
    k=[x for x in n if x not in('?','samp.so','libc.so.6')]; self_[k[0] if k else '?']+=1
    for x in set(k): inc[x]+=1
    for x in dict.fromkeys(F.get(q,q) for q in v): vm[x]+=1
T=len(sel) or 1
print('SELF',[(k,round(100*c/T)) for k,c in self_.most_common(16)]); print('INCL',[(k,round(100*c/T)) for k,c in inc.most_common(45)]); print('VM',[(k,round(100*c/T)) for k,c in vm.most_common(14)])
