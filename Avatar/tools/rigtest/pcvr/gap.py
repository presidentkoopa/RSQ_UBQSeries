# gap.py <first tic> <log>...: how far each forearm's end parts from the hand the set draws (mm), and how each elbow shakes; says whether the arm was held (a layer) or in the world
import sys; sys.path.insert(0,'/home/claude/pcrig'); from jit import *
for n in sys.argv[2:]:
    F=load('/home/claude/pcrig/log/%s.txt'%n,int(sys.argv[1])); K=collections.Counter(k for v in F.values() for k in v if isinstance(k,tuple)); print('==',n,len(F),'frames')
    for s in 'RL':
        fa=[k for k in K if k[1].endswith('FArm'+s) and K[k]>len(F)*.4]; ua=[k for k in K if k[1].endswith('UArm'+s) and K[k]>len(F)*.4]
        hs=[k for k in K if k[0]=='H' and (k[2]<71000 or k[2]>=1000000) and K[k]>len(F)*.4]
        for a in fa:
            js=sorted(((joint(F,a,h),h) for h in hs if joint(F,a,h)),key=lambda x:x[0][1])[:1]
            for j,h in js: print('  %s forearm (%s) to %s %d: usually %.1f mm apart, worst %.0f'%(s,'held' if a[0]=='H' else 'WORLD',h[1],h[2],j[1],j[2]))
            q=shake(F,a,'cam'); print('  %s elbow shakes %.1f mm, worst %.0f'%(s,q[1],q[2]))
        for a in ua:
            for b in fa:
                j=joint(F,a,b); print('  %s elbow joint: %.1f mm apart, worst %.0f'%(s,j[1],j[2])) if j else None
