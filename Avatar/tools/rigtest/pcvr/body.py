import sys; sys.path.insert(0,'/home/claude/pcrig'); from jit import *
F=load('/home/claude/pcrig/log/walk_new.txt',95); d=[v[('W','RSQAV_ThighR')][:3,3]-v['cam'] for v in F.values() if ('W','RSQAV_ThighR') in v]; print('walking: hip from the eye (mm)',np.round(np.mean(d,0)*MM),'spread',np.round(np.std(d,0)*MM,1),'(standing: 98 -377 -140)')
for n in ('bj_old','bj_new'):
    F=load('/home/claude/pcrig/log/%s.txt'%n,105)
    for lay,e in ((71270,'UArmR'),(71272,'UArmL')):
        d=[]
        for v in F.values():
            a=next((v[k][:3,3] for k in v if isinstance(k,tuple) and k[0]=='H' and k[2]==lay),None); b=next((v[k][:3,3] for k in v if isinstance(k,tuple) and k[0]=='W' and k[1].endswith(e)),None)
            if a is not None and b is not None: d.append(np.linalg.norm(a-b)*MM)
        if d: print(n,e,'arm drawn with the gun starts %.0f mm from the shoulder, worst %.0f'%(np.mean(d),max(d)))
