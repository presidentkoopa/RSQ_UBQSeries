import re,sys
for g,tags in [(a.split(':')[1],a.split(':')[0].split(',')) for a in sys.argv[1:]]:
    for v in tags:
        P={}
        for r in '01':
            cur=None
            try: L=open(f'logs/{v}{r}.{g}.log',errors='replace')
            except OSError: continue
            for l in L:
                if re.match(r'GP \d+ idle',l): cur='idle'
                elif 'killall' in l: cur='fight'
                elif re.match(r'GP \d+ killed',l): cur='after'
                x=re.match(r'GP \d+ t(\d+) ms avg ([\d.]+) max ([\d.]+) thinkers ([\d.]+) actors (\d+) .* spawns (\d+)',l)
                if x and cur and not(cur=='idle' and int(x[1])<70): P.setdefault(cur,[]).append((float(x[2]),float(x[4]),int(x[6])))
        print(g,v,{k:'handlers %.3f thinkers %.3f spawns/tic %.0f'%(sum(a-b for a,b,c in q)/len(q),sum(b for a,b,c in q)/len(q),sum(c for a,b,c in q)/len(q)/35) for k,q in P.items()})
