# proof/combat: read a run's log; per MARK section, count each monster hitscan (PRB HS) and what met it next:
# "ssq: p0 ATE" (the shield's guard) or "RSQML bullet" (Melee's swat), split ORIG (the shot as first fired) / REFIRE
# (RSQ Optimization's re-fire with LAF_ABSPOSITION).
import re, sys, collections
for path in sys.argv[1:]:
    sec = 'pre'; cur = None
    C = collections.defaultdict(collections.Counter)
    for ln in open(path, errors='replace'):
        m = re.match(r'MARK (\S+)', ln)
        if m: sec = m.group(1); cur = None; continue
        m = re.match(r'PRB HS t(\d+) (\S+) (ORIG|REFIRE) aimed (\d)', ln)
        if m and m.group(2) == 'SSQ_Ricochet': C[sec]['shield return shots (own, not counted)'] += 1; continue
        if m:
            cur = m.group(3); aim = m.group(4) == '1'; C[sec][cur] += 1
            if m.group(4) == '1': C[sec][cur + ' aimed'] += 1
            continue
        if cur and 'ATE a hitscan' in ln: C[sec][cur + ' eaten by shield'] += 1; C[sec][cur + (' aimed' if aim else ' not-aimed') + ' eaten'] += 1; cur = None
        elif cur and ln.startswith('RSQML bullet'): C[sec][cur + ' swatted'] += 1; cur = None
    print(path)
    for s, c in C.items(): print('  %-8s %s' % (s, dict(sorted(c.items()))))
