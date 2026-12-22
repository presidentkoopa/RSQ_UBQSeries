# vsamp.py <samples> <binary> [top] [prefix filter for owner]: play time by script function; JIT weight for interpreter time (his PC compiles scripts)
import sys,subprocess,bisect,collections,re,json,glob,zipfile,os
f,bn=sys.argv[1:3]; top=int(sys.argv[3]) if len(sys.argv)>3 else 40; W=0.2; SK=float(os.environ.get('SKIP','4'))
S=[];V=[];M=[];F={}
for l in open(f):
    c=l[0]
    if c=='M':
        p=l.split(); a,b=[int(x,16) for x in p[1].split('-')]; M.append((a,b,int(p[3],16),p[6] if len(p)>6 else ''))
    elif c=='V': V.append([int(x,16) for x in l.split()[1:]])
    elif c=='F':
        p=l.split(); d=[x.split('=',1)[1] for x in p[2:] if x.startswith(('6=','7='))]; F[int(p[1],16)]=d[0] if d else '?'
    else: p=l.split(); S.append((float(p[0]),[int(x,16) for x in p[1:]]))
syms=[]
for l in subprocess.run(['nm','-C','-n','--defined-only',bn],capture_output=True,text=True).stdout.splitlines():
    p=l.split(' ',2)
    if p[1] in 'tTwWiu': syms.append((int(p[0],16),p[2]))
A=[s[0] for s in syms]; base=min(m[0]-m[2] for m in M if m[3].endswith('/qzdoom')); M.sort(); MS=[m[0] for m in M]; C={}
def name(x):
    if x in C: return C[x]
    i=bisect.bisect_right(MS,x)-1; r='?'
    if i>=0 and M[i][0]<=x<M[i][1]:
        m=M[i]; r=re.sub(r'\(.*','',syms[bisect.bisect_right(A,x-base)-1][1]) if m[3].endswith('/qzdoom') else 'lib:'+m[3].split('/')[-1]
    C[x]=r; return r
R=[]; t0=None
for (t,s),v in zip(S,V):
    ns=[name(x) for x in s[2:]]
    if 'D_DoomLoop' not in ns: continue
    t0=t0 or t
    if t-t0<SK: continue
    R.append((ns,[F.get(x,'?') for x in v]))
N=len(R); dt=(S[-1][0]-S[0][0])/len(S)
isvm=lambda x: x.startswith('VMExec') or x.startswith('VMFrameStack') or x=='VMCall'
leaf=collections.defaultdict(lambda:[0,0,0]); root=collections.defaultdict(lambda:[0,0,0]); incl=collections.Counter(); nat=collections.Counter(); eng=collections.Counter()
for ns,v in R:
    j=next((i for i,x in enumerate(ns) if x.startswith('VMExec') or x=='VMCall'),None)
    if v and j is not None:
        k=0 if isvm(ns[0]) else (1 if 'FName::NameManager::FindName' in ns[:j] else 2)
        leaf[v[0]][k]+=1; root[v[-1]][k]+=1
        for q in set(v): incl[q]+= W if k==0 else 1
        if k: nat[(ns[:j][-1])]+=1
    else:
        g=next((x for x in ns if x in('P_Ticker','GC::Step','D_Display','NetUpdate','G_Ticker')),'other'); eng[g]+=1
w=lambda c:c[0]*W+c[1]+c[2]
print('samples in play',N,'script',sum(sum(c) for c in root.values()),'(vm %d, name search %d, other native %d)'%tuple(sum(c[i] for c in root.values()) for i in range(3)),'engine alone',dict(eng))
tot=sum(w(c) for c in root.values())
def show(t,d):
    print(t); 
    for k,c in sorted(d.items(),key=lambda x:-w(x[1]))[:top]: print('  %5.1f%%  vm %4d  names %4d  native %4d  %s'%(100*w(c)/tot,*c,k))
show('BY OUTERMOST SCRIPT (what the engine called), interpreter time x%.1f'%W,root); show('BY INNERMOST SCRIPT',leaf)
print('NATIVES CALLED FROM SCRIPT'); [print('  %5.1f%%  %s'%(100*c/tot,k)) for k,c in nat.most_common(30)]
json.dump({k:v for k,v in incl.items()},open(f+'.incl','w'))
if os.environ.get('MORE'):
    nm=collections.Counter(); ci=collections.Counter(); fi=collections.Counter(); sf=collections.Counter()
    for ns,v in R:
        j=next((i for i,x in enumerate(ns) if x.startswith('VMExec') or x=='VMCall'),None)
        if not v or j is None: continue
        if 'FName::NameManager::FindName' in ns[:j]: nm[v[0]]+=1
        if v[0] in('Actor.CountInv','Actor.TakeInventory','Actor.CheckInventory') and len(v)>1: ci[v[1]]+=1
        elif 'AF_AActor_FindInventory' in ns[:j]: ci[v[0]]+=1
        if v[0]=='Service.Find' and len(v)>1: sf[' < '.join(v[1:3])]+=1
        if v[0].endswith('CvKeep.Handler') or 'AF_DEventHandler_Find' in ns[:j]: fi[' < '.join(v[:3])]+=1
    for t,c in (('NAME SEARCH IN',nm),('INVENTORY WALKS ASKED BY',ci),('SERVICE.FIND BY',sf),('HANDLER FIND BY',fi)):
        print(t,sum(c.values())); print('   '+'; '.join('%s %d'%(k,n) for k,n in c.most_common(int(os.environ['MORE']))))
