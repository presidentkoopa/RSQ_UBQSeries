import sys,re,collections
# every traced actor: after each state entry (seen at the end of tic t0 with r0 tics left), the next change must come at
# t0 + r0 -- unless something cut the state short (a landing in flight). Checked for frames of 4+ tics, at rest or not,
# seen on the tic they began (a sleeping actor's tics stand still, so one first seen mid-frame says nothing).
for f in sys.argv[1:]:
    ev=collections.defaultdict(list)
    for l in open(f,errors='replace'):
        m=re.match(r'GP TR (\d+) (\d+) (.*)',l)
        if m: ev[int(m.group(1))].append((int(m.group(2)),m.group(3).split()))
    stat=collections.Counter(); ex=[]
    for i,es in ev.items():
        for (t0,a),(t1,b) in zip(es,es[1:]):
            if a[0]=='gone': continue
            decl, r0 = int(a[3]), int(a[4])
            if decl < 4 or r0 <= 0: continue
            if r0 != decl and r0 != decl - 1: stat['seen mid-frame (not checked)'] += 1; continue
            if b[0]!='gone' and b[:2]==a[:2] and b[3]==a[3] and t1==t0: continue
            k='long' if decl>=20 else 'short'
            if t1-t0==r0: stat[k+' exact']+=1
            elif t1-t0<r0: stat[k+' cut short']+=1
            else:
                stat[k+' LATE']+=1
                if len(ex)<6: ex.append((i,t0,a,t1,b))
    life=[es[-1][0]-es[0][0] for es in ev.values()]
    fates=collections.Counter(es[-1][1][0]=='gone' for es in ev.values())
    print('%s: %d actors (%d gone by the end), mean life %.0f tics; %s' % (f.split('/')[-1], len(ev), fates[True], sum(life)/max(len(life),1), dict(sorted(stat.items()))))
    for e in ex: print('   late:', e)
