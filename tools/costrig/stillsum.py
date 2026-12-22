# stillsum.py <result_*.txt>...: the frame times of `still` runs, phase by phase
import re,sys,statistics as s
for p in sys.argv[1:]:
    ph='';d={}
    for l in open(p,encoding='latin-1'):
        m=re.search(r'OPTB PHASE (\S+)',l)
        if m: ph=m[1]; continue
        m=re.search(r'OPTB t(\d+) fps [\d.]+ avg ([\d.]+) ms',l)
        if m and ph: d.setdefault(ph,[]).append(float(m[2]))
    print(p.split('/')[-1][7:-4],{k:[round(x,1) for x in v] for k,v in d.items()},'full mean %.2f'%s.mean(d['full']))
