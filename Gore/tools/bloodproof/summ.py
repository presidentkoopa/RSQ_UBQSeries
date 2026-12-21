import sys,re
# summarize GP lines: fight window t<=231, after t>=266
for f in sys.argv[1:]:
    rows=[]
    for l in open(f, errors='replace'):
        m=re.match(r'GP \d+ t(\d+) ms avg ([\d.]+) max ([\d.]+) thinkers ([\d.]+) actors (\d+)(?: \(asleep (\d+)\))? vt (\d+) spawns (\d+)',l)
        if m: rows.append([float(x) if x else 0 for x in m.groups()])
    if not rows: print(f,'no data'); continue
    fi=[r for r in rows if r[0]<=231]; af=[r for r in rows if r[0]>=266]
    avg=lambda rs,i: sum(r[i] for r in rs)/max(len(rs),1)
    print('%-28s fight: %.2f ms (thinkers %.2f) | after: %.2f ms (thinkers %.2f) | peak actors %d, end %d (asleep %d) | spawns %d' % (
        f.split('/')[-1], avg(fi,1), avg(fi,3), avg(af,1), avg(af,3), max(r[4] for r in rows), rows[-1][4], rows[-1][5], sum(r[7] for r in rows)))
