# compare.py OLD.log NEW.log : PERF seg lines side by side
import re, sys
def load(f):
    d = {}; b = {}
    for l in open(f, errors='replace'):
        m = re.match(r'PERF seg=(\S+) n=(\d+) mean=([\d.]+) p50=([\d.]+) p95=([\d.]+) max=([\d.]+) maxtic=(-?\d+) \| handlers mean=([\d.]+) max=([\d.]+) \| actors=(\d+) liveMonsters=(\d+)', l)
        if m: d[m.group(1)] = m.groups()[1:]
        m = re.match(r'PERF seg=(\S+) buckets: (.*)', l)
        if m: b[m.group(1)] = m.group(2)
    return d, b
o, ob = load(sys.argv[1]); n, nb = load(sys.argv[2])
print('| segment | OLD mean / p95 / max ms | NEW mean / p95 / max ms | OLD handlers mean/max | NEW handlers mean/max | actors O/N | live mons O/N |')
print('|---|---|---|---|---|---|---|')
for k in o:
    if k not in n: continue
    a, c = o[k], n[k]
    print('| %s | %s / %s / %s | %s / %s / %s | %s / %s | %s / %s | %s / %s | %s / %s |' % (k, a[1], a[3], a[4], c[1], c[3], c[4], a[6], a[7], c[6], c[7], a[8], c[8], a[9], c[9]))
for k in ob:
    if k in nb: print('buckets %s\n  OLD %s\n  NEW %s' % (k, ob[k], nb[k]))
