# samp.py <samples> <binary> : where the main thread's processor time goes in play
import sys,subprocess,bisect,collections,re
f,bn=sys.argv[1:3]; S=[];M=[]
for l in open(f):
    if l.startswith('MAP '):
        p=l.split(); a,b=[int(x,16) for x in p[1].split('-')]; M.append((a,b,int(p[3],16),p[6] if len(p)>6 else '','x' in p[2]))
    else:
        p=l.split(); S.append((float(p[0]),[int(x,16) for x in p[1:]]))
syms=[]
for l in subprocess.run(['nm','-C','-n','--defined-only',bn],capture_output=True,text=True).stdout.splitlines():
    p=l.split(' ',2)
    if p[1] in 'tTwWiu': syms.append((int(p[0],16),p[2]))
A=[s[0] for s in syms]; base=min(m[0]-m[2] for m in M if m[3].endswith('/qzdoom'))
M.sort(); MS=[m[0] for m in M]; C={}
def name(x):
    if x in C: return C[x]
    i=bisect.bisect_right(MS,x)-1; r='?'
    if i>=0 and M[i][0]<=x<M[i][1]:
        m=M[i]
        if m[3].endswith('/qzdoom'): r=syms[bisect.bisect_right(A,x-base)-1][1]; r=re.sub(r'\(.*','',r)
        elif m[3] in ('','[heap]') or 'anon' in m[3]: r='JIT'
        else: r='lib:'+m[3].split('/')[-1]
    C[x]=r; return r
incl=collections.Counter(); self=collections.Counter(); n=0; t0=t1=None; stacks=[]
for t,s in S:
    ns=[name(x) for x in s[2:]]    # handler and trampoline off
    if 'D_DoomLoop' not in ns: 
        if len(sys.argv)>3 and sys.argv[3]=='dbg' and n==0 and t-S[0][0]>40: print(ns); n=1
        continue
    t0=t0 or t; t1=t; n+=1; stacks.append(ns)
    self[ns[0]]+=1
    for q in set(ns): incl[q]+=1
print('samples',len(S),'in play',n,'span %.1f s'%((t1 or 0)-(t0 or 0)))
import pickle; pickle.dump(stacks,open(f+'.pk','wb'))
print('INCLUSIVE'); 
for k,v in incl.most_common(int(sys.argv[3]) if len(sys.argv)>3 and sys.argv[3].isdigit() else 90): print('%6.2f%% %s'%(100*v/n,k))
print('SELF')
for k,v in self.most_common(45): print('%6.2f%% %s'%(100*v/n,k))
