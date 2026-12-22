import re,sys
t=sys.argv[1]; print('%-6s %-24s %-24s %-24s'%('game','idle ms  plain -> with','fight','after'))
import os
for g in (sys.argv[2].split(',') if len(sys.argv)>2 else [l.split()[0] for l in open('games.txt')]):
    R={}
    for v in 'AB':
        P={'idle':[],'fight':[],'after':[]}
        for r in '01234567':
            cur=None
            try: L=open(f'logs/{t}.{v}{r}.{g}.log',errors='replace')
            except OSError: continue
            for l in L:
                if re.match(r'GP \d+ idle',l): cur='idle'
                elif 'killall' in l: cur='fight'
                elif re.match(r'GP \d+ killed',l): cur='after'
                m=re.match(r'GP \d+ t(\d+) ms avg ([\d.]+) max ([\d.]+) thinkers ([\d.]+) actors (\d+) \(asleep (\d+)\)',l)
                if m and cur and not(cur=='idle' and int(m[1])<70): P[cur].append((float(m[2]),int(m[5]),int(m[6])))
        R[v]=P
    f=lambda v,p: sum(x[0] for x in R[v][p])/max(1,len(R[v][p]))
    s=lambda p:'%.2f -> %.2f (%+.0f%%)'%(f('A',p),f('B',p),100*(f('B',p)/max(f('A',p),1e-9)-1))
    b=R['B']['idle']; print('%-6s %-24s %-24s %-24s asleep %d of %d'%(g,s('idle'),s('fight'),s('after'),b[-1][2] if b else 0,b[-1][1] if b else 0))
