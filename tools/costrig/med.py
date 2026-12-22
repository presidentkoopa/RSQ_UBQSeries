import re,sys,statistics
ph='';v=[]
for l in open('/home/claude/rig/logs/%s.log'%sys.argv[1],encoding='latin-1'):
    m=re.search(r'OPTB PHASE (\S+)',l)
    if m: ph=m[1]
    m=re.search(r'OPTB PROF PLAY t\d+ total ([\d.]+)',l)
    if m and ph=='idle': v.append(float(m[1]))
print(sys.argv[1],len(v),'median %.3f mean %.3f min %.3f'%(statistics.median(v),statistics.mean(v),min(v)))
