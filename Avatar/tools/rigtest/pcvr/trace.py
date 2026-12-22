import sys; sys.path.insert(0,'/home/claude/pcrig'); from jit import *
# trace.py <log> <first tic> <layer>...: a layer model's origin from the eye, frame by frame, with its scale
n=sys.argv[1]; F=load('/home/claude/pcrig/log/%s.txt'%n,int(sys.argv[2])); ks=list(F); prev={}
for k in ks[:int(sys.argv[4]) if len(sys.argv)>4 else 400]:
    v=F[k]; o='%5d %4d %.2f'%(k,v['tic'],v['f'])
    for lay in map(int,sys.argv[3].split(',')):
        a=next((v[x] for x in v if isinstance(x,tuple) and x[0]=='H' and x[2]==lay),None)
        if a is None: o+='   -'; continue
        p=(a[:3,3]-v['cam'])*MM; d=p-prev.get(lay,p); prev[lay]=p; o+='  | %d: %6.0f %6.0f %6.0f  moved %5.1f  sz %.4f'%(lay,*p,np.linalg.norm(d),np.linalg.norm(a[:3,0]))
    print(o)
