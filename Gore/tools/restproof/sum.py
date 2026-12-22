import sys,re
for f in sys.argv[1:]:
    t=open(f,errors='replace').read(); parts={}; cur=None
    for l in t.splitlines():
        if re.match(r'GP \d+ idle',l): cur='idle'
        elif 'killall' in l: cur='fight'; k=l.split()[-2]
        elif re.match(r'GP \d+ killed',l): cur='after'
        m=re.match(r'GP \d+ t(\d+) ms avg ([\d.]+) max ([\d.]+) thinkers ([\d.]+) actors (\d+) \(asleep (\d+)\) vt (\d+) spawns (\d+)',l)
        if m and cur: parts.setdefault(cur,[]).append([float(x) for x in m.groups()])
    s=f.split('/')[-1][:-4].ljust(12)
    for p in('idle','fight','after'):
        r=parts.get(p,[]); r=r[1:] if len(r)>2 else r
        if r: s+=f" {p} {sum(x[1] for x in r)/len(r):.3f}ms act {r[-1][4]:.0f}/{r[-1][5]:.0f} |"
    c=re.findall(r'GP CENSUS.*',t); print(s, 'monsters',k if parts.get('fight') else '?')
    for x in c: print('    ',x[10:])
