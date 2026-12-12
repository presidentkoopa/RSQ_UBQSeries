# proof/body: read runs/<name>.log; print the Tactical Rig table and the FnF lag numbers. argv: name [name...]
import re, sys, math
def V(a): return [float(x) for x in a]
def sub(a, b): return [x - y for x, y in zip(a, b)]
def add(a, b): return [x + y for x, y in zip(a, b)]
def mul(a, k): return [x * k for x in a]
def dot(a, b): return sum(x * y for x, y in zip(a, b))
def ln(a): return math.sqrt(dot(a, a))

def segments(text):
    seg = None; out = {}
    for l in text.splitlines():
        m = re.match(r'BPM (\S+)(?: (\S+))?', l)
        if m: seg = (m.group(1) + ' ' + (m.group(2) or '')).strip(); out.setdefault(seg, []); continue
        if seg and (l.startswith('BP_F') or l.startswith('BP_TR')): out[seg].append(l)
    return out

def tr_table(segs):
    rows = []
    for k, ls in segs.items():
        for l in ls:
            if not l.startswith('BP_TR'): continue
            g = lambda n: re.search(n + r' (-?[\d.]+)', l).group(1)
            rows.append((k, g('hmd'), g('eye_m'), g('k'), g('anchor'), g('rig_u'), g('stretch'), g('r4_u'), g('LSH'), g('RSH'), g('LCH'), g('LHIP'), g('RHIP'), g('POCKET'), g('TORCHCLIP'), g('RHAND'), g('RH-RSH'), g('LH-LSH'),
                         re.search(r'hover main (-?\d+) off (-?\d+)', l).groups()))
    print('| step | eye | eye_m | k | anchor | rig_u | stretch | r4_u | L shoulder | R shoulder | L chest | L hip | R hip | cig pocket | torch clip | R hand | R hand-R shoulder | L hand-L shoulder | hover main/off |')
    print('|' + '---|' * 19)
    for r in rows:
        eye = float(r[1])
        under = lambda v: '%s (%+.3f)' % (v, float(v) - eye)
        print('| %s | %s | %s | %s | %s | %s | %s | %s | %s | %s | %s | %s | %s | %s | %s | %s | %s | %s | %s/%s |' % (r[0], r[1], r[2], r[3], r[4], r[5], r[6], r[7], under(r[8]), under(r[9]), under(r[10]), under(r[11]), under(r[12]), under(r[13]), under(r[14]), r[15], r[16], r[17], r[18][0], r[18][1]))

def parse_f(ls):
    T = []
    for l in ls:
        m = re.match(r'BP_F t(\d+) fr (-?\d+) B (\S+) (\S+) (\S+) V (\S+) (\S+)(.*)', l)
        if not m: continue
        d = {'t': int(m.group(1)), 'fr': int(m.group(2)), 'B': V(m.group(3, 4, 5)), 'V': V(m.group(6, 7))}
        rest = m.group(8)
        for key, n in (('CP', 3), ('CN', 3), ('L', 3), ('SP', 3), ('SN', 3), ('H', 3)):
            mm = re.search(r' %s ((?:-?[\d.]+ ?){%d})' % (key, n), rest)
            if mm: d[key] = V(mm.group(1).split())
        T.append(d)
    return T

FR = [0, 0.25, 0.5, 0.75, 1.0]
def lag(T, prevk, posk, label, interp=True, fixf=0.5):
    """prevk/posk: the actor's Prev and Pos (or posk only: drawn at Pos all tic, as a light). Truth: body + rest offset + f * the body's move."""
    T = [d for d in T if prevk in d and posk in d]
    if len(T) < 10: print('  %s: not enough samples (%d)' % (label, len(T))); return None
    # move this tic = next tic's body - this tic's body
    for i in range(len(T) - 1): T[i]['m'] = sub(T[i + 1]['B'], T[i]['B']) if T[i + 1]['t'] == T[i]['t'] + 1 else None
    T[-1]['m'] = None
    rest = [d for d in T[:30] if d['m'] is not None and ln(d['m']) < 0.01]
    if not rest: print('  %s: no rest'); return None
    off = mul([sum(x) for x in zip(*[sub(d[prevk], d['B']) for d in rest])], 1.0 / len(rest))
    res = {'walk': [], 'fast': [], 'stop': []}
    lastdir = None; sinceMove = 99
    for d in T:
        m = d['m']
        if m is None: continue
        sp = ln(m[:2])
        errs = []
        for f in (FR if interp else [fixf]):
            drawn = add(d[prevk], mul(sub(d[posk], d[prevk]), f)) if interp else d[posk]
            true = add(add(d['B'], off), mul(m, f))
            errs.append(sub(drawn, true))
        e = mul([sum(x) for x in zip(*errs)], 1.0 / len(errs))       # mean error vector over the tic
        emag = sum(ln(x[:2]) for x in errs) / len(errs)               # mean distance over the tic (flat)
        if sp > 0.5:
            u = mul(m[:2], 1 / sp); lastdir = u; sinceMove = 0
            trail = -dot(e[:2], u)
            res['fast' if sp >= 20 else 'walk'].append((trail, emag, sp, max(-dot(x[:2], u) for x in errs)))
        else:
            sinceMove += 1
            if lastdir and sinceMove <= 6: res['stop'].append((dot(e[:2], lastdir), max(dot(x[:2], lastdir) for x in errs)))
    out = {}
    for k in ('walk', 'fast'):
        v = res[k]
        if v: out[k] = (sum(x[0] for x in v) / len(v), max(x[0] for x in v), sum(x[1] for x in v) / len(v), max(x[3] for x in v), sum(x[2] for x in v) / len(v), len(v))
    if res['stop']: out['stop'] = (max(x[0] for x in res['stop']), max(x[1] for x in res['stop']), len(res['stop']))
    return out

def show(label, o):
    if not o: return
    s = '  %-22s' % label
    for k in ('walk', 'fast'):
        if k in o:
            a = o[k]; s += ' | %s (%.1f u/tic, n%d): trail avg %.2f, worst tic-mean %.2f, dist avg %.2f, peak trail in a frame %.2f' % (k, a[4], a[5], a[0], a[1], a[2], a[3])
    if 'stop' in o: s += ' | stop: overshoot tic-mean max %.2f, peak %.2f' % (o['stop'][0], o['stop'][1])
    print(s)

for name in sys.argv[1:]:
    t = open('/home/claude/proof/body/runs/%s.log' % name, errors='replace').read()
    segs = segments(t)
    print('=== %s' % name)
    tr_table(segs)
    for hz in ('72', '30'):
        st = parse_f(segs.get('ff%s stowed' % hz, [])); he = parse_f(segs.get('ff%s held' % hz, []))
        frs = [d['fr'] for d in he if d['fr'] >= 0]
        fps = (frs[-1] - frs[0]) / ((he[-1]['t'] - he[0]['t']) / 35.0) if len(frs) > 2 else -1
        print(' %s Hz (measured %.1f frames/s over the held run)' % (hz, fps))
        show('cone (held, on)', lag(he, 'CP', 'CN', 'cone'))
        show('light (held, on)', lag([dict(d, LP=d['L']) for d in he if 'L' in d], 'LP', 'L', 'light', interp=False))
        show('raw hand field', lag([dict(d, HP=d['H']) for d in he], 'HP', 'H', 'raw', interp=False, fixf=0.0))
        show('stowed clip', lag(st, 'SP', 'SN', 'stowed'))
