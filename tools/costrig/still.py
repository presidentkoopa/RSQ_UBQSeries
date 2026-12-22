import re,sys
for f in sys.argv[1:]:
    A={};p=None
    try: L=open(f,encoding='latin-1')
    except OSError: continue
    for l in L:
        m=re.match(r'OPTB PHASE (\S+)',l)
        if m: p=m[1]; continue
        m=re.match(r'OPTB t\d+ fps \S+ avg (\S+)',l)
        if m and p: A.setdefault(p,[]).append(float(m[1]))
    print('%-4s'%f.split('_')[-1][:-4],'  '.join('%s %.2f'%(k,sum(v[:3])/len(v[:3])) for k,v in A.items()))
