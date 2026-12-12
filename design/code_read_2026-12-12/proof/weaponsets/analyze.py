"""prints the numbers RESULT.md quotes, from runs/<set>_<ver>.log"""
import re, sys, os
R = os.path.join(os.path.dirname(os.path.abspath(__file__)), 'runs')
def secs(t):
    cur, out = 'START', {'START': []}
    for l in t.splitlines():
        m = re.match(r'MARK_(\w+)', l.strip())
        if m: cur = m.group(1); out.setdefault(cur, []); continue
        out[cur].append(l)
    return out
for name in sys.argv[1:]:
    p = os.path.join(R, name + '.log')
    if not os.path.exists(p): print(name, 'no log'); continue
    t = open(p, errors='replace').read(); S = secs(t)
    print('=====', name, '| script errors:', len(re.findall(r'Script error|VM abort|FATAL', t)), '| refused reloads:', len(re.findall(r'reload refused', t)))
    for k, L in S.items():
        out = [l for l in L if re.match(r'(PRFAMMO|PRFCOUNT|PRFSAW|PRF SWEEP done|PRF t\d+ (MAPSTART|REVVING|SPINSET|STATE RSQWS_Motorsaw)|RSQGW rifle|PRF t\d+ OFFMODE)', l)]
        st = [l for l in L if re.match(r'PRF t\d+ STATE RSQWS_Minigun (PreSpin|StockReload|Reload)', l)]
        tr = [l for l in L if l.startswith('PRFT ')]
        if tr:
            rm = [float(re.search(r'rawmv (\S+)', l).group(1)) for l in tr]; sm = [float(re.search(r'syncmv (\S+)', l).group(1)) for l in tr]
            onb = sum(1 for l in tr if ' onb 1 ' in l)
            out.append('trace: %d tics, on barrels %d, raw move max %.2f (>=2.5: %d tics), synced move max %.2f (>=2.5: %d tics)' % (len(tr), onb, max(rm), sum(x >= 2.5 for x in rm), max(sm), sum(x >= 2.5 for x in sm)))
        if out or st:
            print('--', k); [print('   ', l.strip()[:160]) for l in out + st[:12]]
