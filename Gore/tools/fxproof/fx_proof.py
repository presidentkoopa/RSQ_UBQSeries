"""TEST ONLY (never packed): RSQ FX phase 3 rig proof driver (Gore/docs/BUILD_AND_TOOLS.md). Work files go to work/.
  fx_proof.py list            -- the candidates (gen_fx with RSQFX_PROVE_ALL=1) -> work/list.txt + fxproof.pk3
  fx_proof.py run <tag> <0|1> -- one rig run, rsqgo_fx_combat 0 (BD's own) or 1 (our tracks) -> work/<tag>_<v>.log
  fx_proof.py cmp <tag>       -- compare the two runs per class -> work/<tag>_result.txt
  fx_proof.py proof <tag>     -- write Gore/tools/fx_combat_proof.txt from the result (gen_fx takes the 'pass' ones)
"""
import math, os, re, sys, zipfile, subprocess, collections, json

HERE = os.path.dirname(os.path.abspath(__file__))
WORK = os.path.join(HERE, 'work')
# the repo: this folder is Gore/tools/fxproof (the rig, game data and BD22 VR build paths below are the test machine's)
WT = os.path.abspath(os.path.join(HERE, '..', '..', '..')) if HERE.replace('\\', '/').endswith('Gore/tools/fxproof') \
    else '/home/claude/wt_fx2'
G = '/home/claude/gamedata'
PK3S = (G + '/brutal22test6.pk3', G + '/BD_VoxelPack.pk3', '/home/claude/tests/bd_new2.pk3')
GRID, WALL = 483, 96
BATCH_TICS = 390


def cards_info():
    os.environ['RSQFX_PROVE_ALL'] = '1'
    sys.path.insert(0, WT + '/Gore/tools')
    import gen_fx, fx_cards
    world, g, rows, skipped, models, li = gen_fx.build(PK3S)
    ch = fx_cards.STATE['cards'][0]
    return [c for c in ch if c.get('combat')], ch


def cmd_list(only=None):
    os.makedirs(WORK, exist_ok=True)
    combat, allc = cards_info()
    info = {}
    lines, life = [], []
    for c in combat:
        if only and c['name'] not in only:
            continue
        vs = [v for v in c['variants'] if not v.get('wet')]
        ex = any(v.get('exit') for v in vs)
        if len(vs) > 1:
            wmin = min(v['w'] for v in vs)
            reps = min(24, max(2, int(math.ceil(math.log(0.002) / math.log(max(1e-9, 1 - wmin))))))
        else:
            reps = 2
        if ex:
            reps = 2
            life.append(c['name'])
        # the classes it can show: itself and what it spawns, through child cards
        byk = {x['key']: x for x in allc}
        names, todo = set(), [c]
        while todo:
            x = todo.pop()
            if x['name'].lower() in names:
                continue
            names.add(x['name'].lower())
            for kd in x['kids']:
                names.add(kd['cls'].lower())
                y = byk.get(kd['cls'].lower())
                if y:
                    todo.append(y)
        info[c['name']] = {'names': sorted(names), 'reps': reps, 'vars': len(vs), 'exit': [v.get('exit') for v in vs if v.get('exit')],
                           'life': c['life'], 'speed': c['speed']}
        lines.append((c['name'], reps, c['speed']))
    out, g, w = ['B'], 0, 0
    for n, r, s in lines:
        if g + 4 * r > GRID or w + r > WALL:
            out.append('B'); g = w = 0
        out.append('%s %d %.3f' % (n, r, s)); g += 4 * r; w += r
    for n in life:
        out.append('LIFE %s 600' % n)
    open(os.path.join(WORK, 'list.txt'), 'w').write('\n'.join(out) + '\n')
    json.dump(info, open(os.path.join(WORK, 'info.json'), 'w'), indent=0)
    pk = os.path.join(HERE, 'fxproof.pk3')
    with zipfile.ZipFile(pk, 'w') as z:
        z.write(os.path.join(HERE, 'zscript.txt'), 'zscript.txt')
        z.write(os.path.join(HERE, 'MAPINFO.txt'), 'MAPINFO.txt')
        z.write(os.path.join(WORK, 'list.txt'), 'pflist.txt')
    nb = out.count('B')
    print('%d classes, %d batches, %d life classes -> %s' % (len(lines), nb, len(life), pk))


def cmd_run(tag, v, pk3):
    os.makedirs(WORK, exist_ok=True)
    nb = open(os.path.join(WORK, 'list.txt')).read().split('\n').count('B')
    life = 2400 if 'LIFE ' in open(os.path.join(WORK, 'list.txt')).read() else 0
    tics = nb * (BATCH_TICS + 1) + life + 200
    s = ('r_maxparticles 65535; rsqgo_fx_combat %s; god; notarget; wait 20; netevent pf_go %s; wait %d; quit' % (
        v, os.environ.get('PF_VIA', '0'), tics))
    sys.path.insert(0, '/home/claude/presidentkoopa/rsq_ubqseries/tools/rig')
    os.environ.update(dict(RSQ_GAMEDATA=G, B22_NOPROBE='1', B22_PK3='/home/claude/tests/bd_new2.pk3', QZ_RES='120'))
    import rig
    name = 'pf_%s_%s' % (tag, v)
    rc, t = rig.run(name, s, 7000, (pk3, os.path.join(HERE, 'rigfx.wad'), os.path.join(HERE, 'fxproof.pk3')))
    log = os.path.join(rig.OUT, name + '.log')
    os.replace(log, os.path.join(WORK, name + '.log'))
    print('rc', rc, 'PF END' in t)


# ------------------------------------------------------------------ compare
def texmap():
    """our texture name -> BD's sprite lump (fx_cards.zs AddTex lines: AddTex("RSQFXnnn");   // LUMP)"""
    m = {}
    for ln in open(WT + '/Gore/zscript/rsqgo/fx_cards.zs'):
        r = re.match(r'\s*AddTex\("(\w+)"\);\s*//\s*(\S+)', ln)
        if r:
            m[r.group(1).upper()] = r.group(2).upper()
    return m


def parse(path, tm):
    """{(batch, slot origin index): ...}: per tic, per class, the multiset of what is drawn; plus origins."""
    origins = []     # (batch, cls, case, rep, x, y, z)
    recs = collections.defaultdict(list)    # (batch, id) -> [(tic, kind, name, x, y, z, tex, flip, sx, sy, a, st, br)]
    batch = -1
    for ln in open(path, errors='replace'):
        if ln.startswith('PFO '):
            f = ln.split()
            origins.append((int(f[1]), f[2], int(f[3]), int(f[4]), float(f[5]), float(f[6]), float(f[7])))
        elif ln.startswith('PF BATCH'):
            batch = int(ln.split()[2])
        elif ln.startswith('PF '):
            f = ln.split()
            if len(f) != 15:
                continue
            t, kind, i, nm = int(f[1]), f[2], int(f[3]), f[4]
            tex = f[8].upper()
            if kind == 'V' and tex != '-':
                tex = tm.get(tex, tex)
            recs[(batch, i)].append((t, kind, nm.lower(), float(f[5]), float(f[6]), float(f[7]), tex, int(f[9]),
                                     float(f[10]), float(f[11]), float(f[12]), int(f[13]), int(f[14])))
    return origins, recs


def assign(origins, recs):
    """each object -> its instance (the nearest origin of its batch at its first record)."""
    byb = collections.defaultdict(list)
    for o in origins:
        byb[o[0]].append(o)
    inst = collections.defaultdict(list)    # (batch, cls, case, rep) -> [records]
    for (b, i), rs in recs.items():
        rs.sort()
        t0, x, y, z = rs[0][0], rs[0][3], rs[0][4], rs[0][5]
        d2 = lambda o: (o[4] - x) ** 2 + (o[5] - y) ** 2 + (o[6] - z) ** 2
        own = [o for o in byb.get(b, []) if o[1].lower() == rs[0][2] and d2(o) < 64 ** 2]
        best = min(own or byb.get(b, []), key=d2, default=None)
        if best is None:
            continue
        k = (b, best[1].lower(), best[2], best[3])
        # positions relative to the instance's origin (the reps stand at different places)
        inst[k].extend([r[:3] + (r[3] - best[4], r[4] - best[5], r[5] - best[6]) + r[6:] for r in rs])
    return inst


def signature(rs, upto=None):
    """per tic, the sorted visible things (name, rounded pos, frame, mirror, scale, alpha, style, bright)."""
    per = collections.defaultdict(list)
    for r in rs:
        t = r[0]
        if upto is not None and t >= upto:
            continue
        if r[6] == '-' or r[10] <= 0.0005:
            continue
        per[t].append((r[2], round(r[3], 1), round(r[4], 1), round(r[5], 1), r[6], r[7], round(r[8], 3), round(r[9], 3),
                       round(r[10], 3), r[11], r[12]))
    return tuple((t, tuple(sorted(per[t]))) for t in sorted(per))


def first_diff(a, b):
    da, db = dict(a), dict(b)
    for t in sorted(set(da) | set(db)):
        if da.get(t) != db.get(t):
            return t, da.get(t), db.get(t)
    return None


def cmd_cmp(tag):
    tm = texmap()
    info = json.load(open(os.path.join(WORK, 'info.json')))
    ob, rb = parse(os.path.join(WORK, 'pf_%s_0.log' % tag), tm)
    oo, ro = parse(os.path.join(WORK, 'pf_%s_1.log' % tag), tm)
    ib, io = assign(ob, rb), assign(oo, ro)
    byc = collections.defaultdict(lambda: collections.defaultdict(lambda: ([], [])))
    for k, rs in ib.items():
        byc[k[1]][k[2]][0].append(rs)
    for k, rs in io.items():
        byc[k[1]][k[2]][1].append(rs)
    lives = parse_lives(tag)
    out = []
    for name, inf in sorted(info.items(), key=lambda kv: kv[0].lower()):
        n = name.lower()
        cases = byc.get(n, {})
        upto = inf['exit'][0][1] if inf['exit'] else None     # an exit loop: its first pass only (lives: below)
        res, why = 'pass', []
        if not cases:
            res, why = 'fail', ['nothing recorded']
        keep = set(inf.get('names', [n]))
        for cs in range(5):
            bd, us = cases.get(cs, ([], []))
            # only what this class shows itself or spawns (a neighbour's wandering smoke is not its business)
            bd = [[r for r in rs if r[2] in keep] for rs in bd]
            us = [[r for r in rs if r[2] in keep] for rs in us]
            sb = collections.Counter(signature(r, upto) for r in bd)
            su = collections.Counter(signature(r, upto) for r in us)
            if inf['vars'] <= 1 or upto is not None:
                if sb != su:
                    res = 'fail'
                    a = next(iter(sb)) if sb else ()
                    b = next(iter(su)) if su else ()
                    d = first_diff(a, b)
                    why.append('case %d differs at tic %s: BD %s / ours %s' % (cs, d[0], str(d[1])[:160], str(d[2])[:160]) if d else 'case %d: %d vs %d traces' % (cs, len(bd), len(us)))
            else:
                if set(sb) != set(su):
                    res = 'fail'
                    why.append('case %d: %d BD outcomes, %d ours, %d shared' % (cs, len(set(sb)), len(set(su)), len(set(sb) & set(su))))
        if inf['exit']:
            lb, lu = lives.get(('A', n), []), lives.get(('V', n), [])
            ok, txt = life_test(lb, lu, inf['exit'][0])
            why.append(txt)
            if not ok:
                res = 'fail'
        out.append('%s\t%s\t%s' % (name, res, '; '.join(why) if why else 'per-tic identical in 5 cases x %d reps (position, frame, mirror, scale, alpha, style, bright)' % inf['reps']))
    p = os.path.join(WORK, '%s_result.txt' % tag)
    open(p, 'w').write('\n'.join(out) + '\n')
    c = collections.Counter(l.split('\t')[1] for l in out)
    print(p, dict(c))


def parse_lives(tag):
    out = collections.defaultdict(list)
    for v, kind in (('0', 'A'), ('1', 'V')):
        p = os.path.join(WORK, 'pf_%s_%s.log' % (tag, v))
        big = os.path.join(WORK, 'pf_life_%s.log' % v)     # life_run.sh: 2000 a class a side, preferred
        if os.path.isfile(big):
            p = big
        for ln in open(p, errors='replace'):
            r = re.match(r'PFL (\w) (\S+) (\d+)', ln)
            if r and r.group(1) == kind:
                out[(kind, r.group(2).lower())].append(int(r.group(3)))
    return out


def life_test(lb, lu, ex):
    """two-sample Kolmogorov-Smirnov on the lifetimes, and both against BD's law (first pass t1, pass per, tail)."""
    if len(lb) < 200 or len(lu) < 200:
        return False, 'lives: too few samples (%d BD, %d ours)' % (len(lb), len(lu))
    ch, t1, per, tail = ex
    p = ch / 256.0
    def cdf_law(x):
        if x < t1 + tail:
            return 0.0
        n = (x - t1 - tail) // per + 1
        return 1 - (1 - p) ** n
    def ks(a, F):
        # a discrete law: compare the two step functions at every point of its support and of the sample
        E = ecdf(a)
        pts = sorted(set(a) | {t1 + tail + per * k for k in range(0, 200)})
        return max(abs(E(x) - F(x)) for x in pts)
    def ecdf(a):
        a = sorted(a)
        import bisect
        return lambda x: bisect.bisect_right(a, x) / len(a)
    d2 = max(abs(ecdf(lb)(x) - ecdf(lu)(x)) for x in sorted(set(lb) | set(lu)))
    n, m = len(lb), len(lu)
    crit = 1.63 * math.sqrt((n + m) / (n * m))      # alpha 0.01
    db, du = ks(lb, cdf_law), ks(lu, cdf_law)
    crit1b, crit1u = 1.63 / math.sqrt(n), 1.63 / math.sqrt(m)
    mb, mu = sum(lb) / n, sum(lu) / m
    mlaw = t1 + tail + per * (1 / p - 1)
    ok = d2 < crit and db < crit1b and du < crit1u
    return ok, 'lives: BD %d samples mean %.1f, ours %d mean %.1f, BD law mean %.1f; KS ours-vs-BD %.3f (crit %.3f), BD-vs-law %.3f, ours-vs-law %.3f (crit %.3f/%.3f)' % (
        n, mb, m, mu, mlaw, d2, crit, db, du, crit1b, crit1u)


def cmd_proof(tag):
    rows = [l.rstrip('\n') for l in open(os.path.join(WORK, '%s_result.txt' % tag)) if l.strip()]
    head = ['# RSQ FX phase 3 rig proof -- WRITTEN by Gore/tools/fxproof/fx_proof.py from two runs of the QuestZDoom 17.3 rig',
            '# (fxproof.pk3 on rigfx.wad, Brutal Doom 22 + voxels + BD22 VR): every candidate class spawned in 5 cases (still,',
            '# flying, rising, into the floor, into a wall) x reps, once as BD\'s actor (rsqgo_fx_combat 0) and once as our card',
            '# (1); every tic, what is drawn (position, frame, mirror, scale, alpha, style, bright) compared. Random classes: the',
            '# same set of outcomes over enough reps; a loop with a random way out: its first pass, and its lifetimes (2000 a class',
            '# a side, life_run.sh) against each other and against BD\'s law (Kolmogorov-Smirnov, 1%). gen_fx.py takes over only result pass.',
            '# class<TAB>result<TAB>evidence']
    open(os.path.join(WT, 'Gore', 'tools', 'fx_combat_proof.txt'), 'w').write('\n'.join(head + rows) + '\n')
    print('wrote proof', len(rows))


if __name__ == '__main__':
    a = sys.argv[1:]
    if a[0] == 'list':
        cmd_list(set(a[1].split(',')) if len(a) > 1 else None)
    elif a[0] == 'run':
        cmd_run(a[1], a[2], a[3] if len(a) > 3 else '/home/claude/tests/p3/all.pk3')
    elif a[0] == 'cmp':
        cmd_cmp(a[1])
    elif a[0] == 'proof':
        cmd_proof(a[1])
