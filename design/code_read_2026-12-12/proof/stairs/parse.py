# TEST ONLY: one row per stairs segment from runs/stairs_<B>.log
import re, sys
from collections import Counter
t = open(sys.argv[1], errors='replace').read()
errs = [l for l in t.splitlines() if re.search(r'Script error|VM execution aborted|Execution could not continue|Tried to read from address zero|^Error', l)]
print('%-16s %4s | %-34s | %-22s | %-24s | %s' % ('segment', 'fps', 'real let-gos (RSQTHROW of the thrower)', 'mod read >=2.2 (max)', 'probe tics>=2.2 (max)', 'other'))
for s in re.split(r'\nSEG ', t)[1:]:
    name = s.split('\n')[0].strip()
    b0, b1 = s.find('STP_BEGIN'), s.find('STP_SUM')
    body = s[b0:b1]
    fr = [(int(a), int(b)) for a, b in re.findall(r'T_F t(\d+) frames (\d+)', body)]
    fps = (fr[-1][1] - fr[0][1]) * 35.0 / (fr[-1][0] - fr[0][0]) if len(fr) > 1 else 0
    kind = name.split('_')[0]
    pre = {'disc': 'SSQ', 'saber': 'UBQS', 'grenade': 'RSQGN', 'flare': 'RSQFF', 'dgrab': 'RSQDGT', 'dgrel': 'RSQDGT'}[kind]
    thr = Counter(w for p_, w in re.findall(r'RSQTHROW (\S+) t\d+ hand \d (\S+(?: down)?) read', body) if p_ == pre)
    other = Counter(p_ + ':' + w for p_, w in re.findall(r'RSQTHROW (\S+) t\d+ hand \d (\S+(?: down)?) read', body) if p_ != pre)
    if kind == 'disc': reads = [float(x) for x in re.findall(r'ssq: swing p0 speed ([0-9.]+)', body)]; thr['THROW lines'] = len(re.findall(r'ssq: p0 THROW', body))
    elif kind == 'saber': reads = [float(x) for x in re.findall(r'UBQS throw release t\d+: hand ([0-9.]+)', body)]
    elif kind == 'grenade': reads = [float(x) for x in re.findall(r'RSQGN squeeze t\d+: hand \d trigger \d alt \d, swing ([0-9.]+)', body)]
    elif kind == 'flare': reads = [float(x) for x in re.findall(r'RSQFF release t\d+: swing ([0-9.]+)', body)]
    else: reads = [float(x) for x in re.findall(r'released \S+ at [0-9.]+ m/s \(\w+(?: \w+)?; arm [0-9.]+, body [0-9.]+; hand ([0-9.]+)', body)]
    m = re.search(r'%s h\d max ([0-9.]+) at y(-?\d+) z(-?\d+), tics>=2.2 (\d+) \(ahead (\d+)\)' % pre, s[b1:b1 + 2000])
    pr = '%s (%s at y%s)' % (m.group(4), m.group(1), m.group(2)) if m else '-'
    rd = '%d/%d (%.2f)' % (sum(x >= 2.2 for x in reads), len(reads), max(reads)) if reads else '0/0'
    sw = re.findall(r'swung \S+ hit \S+ at ([0-9.]+) m/s for (\d+)', body)
    hits = re.findall(r'STP_HIT \S+ t\d+ dummy at y(-?\d+) z(-?\d+) dmg (\d+)', body)
    caught = len(re.findall(r'CAUGHT', s[:b1]))
    end = re.search(r'end \((\S+) (\S+) (\S+)\)', s[b1:b1 + 200])
    ex = ''
    if kind == 'dgrab': ex = 'caught %d, swung-hit lines %d, dummy hits %d (at y %s), end y %s' % (caught, len(sw), len(hits), ','.join(h[0] for h in hits), end.group(2) if end else '?')
    if kind == 'dgrel': ex = 'catches %d' % caught
    if other: ex += ' others ' + str(dict(other))
    print('%-16s %4.0f | %-34s | %-22s | %-24s | %s' % (name, fps, dict(thr), rd, pr, ex))
print('engine errors:', len(errs)); [print('  ', e[:200]) for e in errs[:10]]
