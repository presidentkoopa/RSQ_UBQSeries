#!/usr/bin/env python3
"""run_robot.py: one rig launch in which the robot off hand reloads every hand-reload gun of a set by hand,
right-handed and then left-handed (vr_control_scheme 10, hands swapped).

    python3 run_robot.py <name> <prefix> <guns.py dir> <pk3>... [--class Marine] [--only cls,cls] [--window tics] [--fireall] [--wheel] [--wheelonly]

The set's guns.py gives each gun (cls, parent, kind, cap, auto). Direct-feed guns have no hand reload and are skipped.
For each gun: give it, empty it, press Reload (drops the mag or opens the action), let the robot reload it, close a
port gun with Reload, then fire one shot. Each step prints RBT / RBTP lines; the summary at the end reads them."""
import sys, os, re, importlib, subprocess, tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
RIG = os.path.join(HERE, '..', '..', '..', 'weaponsets', 'rigws')


def guns_of(lib, only, every=False):
    sys.path.insert(0, lib)
    g = importlib.import_module('guns')
    out = []
    for k in g.ORDER:
        d = g.G[k]
        if (d['kind'] == 'direct' and not every) or (only and d['cls'] not in only):
            continue
        out.append(d)
    return out


def script(guns, window=700):
    hands = {False: ('qz_rhand "0.25 1.3 -0.3 30 0 0"', 'qz_lhand "-0.45 0.9 0.0 30 0 0"', 'vr_control_scheme 0'),
             True: ('qz_lhand "-0.25 1.3 -0.3 30 0 0"', 'qz_rhand "0.45 0.9 0.0 30 0 0"', 'vr_control_scheme 10')}
    s = 'wait 80; god; notarget; set rsr_reload 1; set rsr_pouch 0; '
    for lefty in (False, True):
        side = 'LEFT' if lefty else 'RIGHT'
        s += '%s; %s; %s; wait 20; ' % hands[lefty]
        for d in guns:
            c, cap = d['cls'], int(d.get('cap') or 1)
            give = d.get('parent') or c
            if d.get('auto'):
                empty = '+attack; wait %d; -attack; wait 20; ' % (cap * 4 + 60)
            else:
                empty = ''.join('+attack; wait 8; -attack; wait 25; ' for _ in range(cap + 1))
            # the robot opens and shuts break actions and drops magazines itself (the gun's own calls): no Reload press
            brk = d['kind'] in ('break', 'cylinder')
            close = ''
            s += ('give %s; wait 8; use %s; wait 50; give ammo; echo MARK_%s_%s; %s netevent rbtp; '
                  '%snetevent rbtp; set rbt_on 1; wait %d; set rbt_on 0; wait 5; '
                  '%s netevent rbtp; +attack; wait 20; -attack; wait 30; netevent rbtp; '
                  % (give, c, side, c, empty, '', window, close))
    return s + 'wait 15; echo MARK_END; quit'


def fire_all(guns, prefix, lead=True):
    """Every weapon fired for 70 tics in each look (Cube, then Original): the shot counter, ammunition and health before and after."""
    # god and notarget are toggles: the reload part of the same launch has set them already (lead=False)
    s = ('wait 80; god; notarget; ' if lead else '') + 'set vr_control_scheme 0; qz_rhand "0.25 1.3 -0.3 30 0 0"; qz_lhand "-0.45 0.9 0.0 30 0 0"; wait 20; '
    for d in guns:
        c = d['cls']; give = d.get('parent') or c
        s += 'give %s; wait 8; use %s; wait 50; give ammo; ' % (give, c)
        for look in (1, 0):
            # loaded first: the Reload button's whole reload (VR Reloading off) fills a break gun or a magazine gun for the test
            s += ('set %s_look %d; wait 10; give ammo; wait 5; netevent rbtq; wait 40; echo MARK_FIRE_%d_%s; netevent rbtp; '
                  '+attack; wait 70; -attack; wait 40; netevent rbtp; ' % (prefix.lower(), look, look, c))
    return s + 'wait 15; echo MARK_END; quit'


WHEEL = ('set wr_debug 1; set wr_ring_layout 0; wait 10; netevent rbtw; wait 5; echo MARK_WHEEL; wr_toggle_main; wait 40; wr_toggle_main; wait 20; ')


def wheel_only(guns):
    """RSQ Wheel (owner, 2026-12-17: every weapon on the Wheel): every gun given, the Wheel opened with a card per gun."""
    s = 'wait 80; god; notarget; '
    for d in guns: s += 'give %s; wait 8; ' % (d.get('parent') or d['cls'])
    return s + WHEEL + 'wait 15; echo MARK_END; quit'


def wheel_summary(log, n):
    after = False
    for ln in open(log, errors='replace'):
        if ln.startswith('MARK_WHEEL'): after = True
        m = re.match(r'WR open t\d+: (\d+) cards', ln)
        if after and m:
            k = int(m.group(1)); print('WHEEL %d cards for %d weapons given (+ the bare hand): %s' % (k, n, 'PASS' if k >= n else 'FAIL')); return k >= n
    print('WHEEL no open line: FAIL'); return False


def fire_summary(log):
    rows, cur = [], None
    for ln in open(log, errors='replace'):
        m = re.match(r'MARK_FIRE_(\d)_(\S+)', ln)
        if m: cur = dict(look='Cube' if m.group(1) == '1' else 'Original', gun=m.group(2), p=[]); rows.append(cur)
        elif cur and ln.startswith('RBTP'): cur['p'].append(ln)
    ok_all = bool(rows)
    for r in rows:
        g = lambda ln, k: int(re.search(r'%s (-?\d+)' % k, ln).group(1)) if ln else -1
        a, b = (r['p'] + [None, None])[:2]
        shots = g(b, 'shots') - g(a, 'shots') if a and b else -1
        ok = shots > 0; ok_all &= ok
        print('%-8s %-24s %s  %d shots, reserve %d -> %d, health %d -> %d' % (r['look'], r['gun'], 'PASS' if ok else 'FAIL', shots, g(a, 'reserve'), g(b, 'reserve'), g(a, 'hp'), g(b, 'hp')))
    return ok_all


def summary(log):
    side, gun, rows, cur = None, None, [], None
    for ln in open(log, errors='replace'):
        if ln.startswith('MARK_FIRE') or ln.startswith('MARK_END'): cur = None; continue
        m = re.match(r'MARK_(RIGHT|LEFT)_(\S+)', ln)
        if m:
            side, gun = m.groups()
            cur = dict(side=side, gun=gun, rbt=[], rbtp=[])
            rows.append(cur)
        elif cur and ln.startswith('RBTP'):
            cur['rbtp'].append(ln.strip())
        elif cur and ln.startswith('RBT '):
            cur['rbt'].append(ln.strip())
    ok_all = bool(rows)
    for r in rows:
        def loaded(ln):
            m = re.search(r'loaded (\d+)', ln)
            return int(m.group(1)) if m else -1
        before = loaded(r['rbtp'][0]) if r['rbtp'] else -1
        after = loaded(r['rbtp'][-2]) if len(r['rbtp']) >= 2 else -1
        shot = loaded(r['rbtp'][-1]) if r['rbtp'] else -1
        fail = any('FAIL' in x for x in r['rbt'])
        ok = not fail and after > before and shot < after
        ok_all &= ok
        print('%-5s %-24s %s  loaded %d -> %d by hand, %d after one shot%s' % (
            r['side'], r['gun'], 'PASS' if ok else 'FAIL', before, after, shot,
            ('  (' + [x for x in r['rbt'] if 'FAIL' in x][0] + ')') if fail else ''))
    return ok_all


if __name__ == '__main__':
    a = sys.argv[1:]
    cls = None
    only = None
    if '--class' in a:
        i = a.index('--class'); cls = a[i + 1]; del a[i:i + 2]
    window = 700
    if '--window' in a:		# heavy meshes slow the rig's software GL: the robot gets longer
        i = a.index('--window'); window = int(a[i + 1]); del a[i:i + 2]
    if '--only' in a:
        i = a.index('--only'); only = a[i + 1].split(','); del a[i:i + 2]
    name, prefix, lib, pk3s = a[0], a[1], a[2], a[3:]
    wheel = '--wheel' in a		# then RSQ Wheel opened with every weapon (the Wheel's pk3 among the pk3s)
    if wheel: a.remove('--wheel')
    wonly = '--wheelonly' in a		# only that: every weapon given, the Wheel opened
    if wonly: a.remove('--wheelonly'); wheel = True
    every = '--fireall' in a		# then every weapon fired in each look, in the same launch
    if every: a.remove('--fireall'); name, prefix, lib, pk3s = a[0], a[1], a[2], a[3:]
    guns = guns_of(lib, only)
    robot = os.path.join(tempfile.gettempdir(), 'robot_%s.pk3' % prefix.lower())
    subprocess.check_call([sys.executable, os.path.join(HERE, 'make_robot.py'), prefix, robot], stdout=subprocess.DEVNULL)
    if cls:
        os.environ['WS_PLAYERCLASS'] = cls
    sys.path.insert(0, RIG)
    import rig
    s = script(guns, window) if guns else 'wait 15; echo MARK_END; quit'
    if wonly:
        s = wheel_only(guns_of(lib, only, True))
    elif wheel and not every:
        s = s[:-len('wait 15; echo MARK_END; quit')] + ''.join('give %s; wait 8; ' % (d.get('parent') or d['cls']) for d in guns_of(lib, only, True)) + WHEEL + 'wait 15; echo MARK_END; quit'
    if every:
        s = s[:-len('wait 15; echo MARK_END; quit')] + fire_all(guns_of(lib, only, True), prefix, lead=not guns)
        if wheel: s = s[:-len('wait 15; echo MARK_END; quit')] + WHEEL + 'wait 15; echo MARK_END; quit'
    tics = s.count('wait') and sum(int(x) for x in re.findall(r'wait (\d+)', s))
    rig.run(name, pk3s + [robot], s, int(tics / 35 * 3) + 120)
    log = os.path.join(os.environ.get('WS_RUNS', '.'), name + '.log')
    ok = summary(log) if guns and not wonly else True
    if every: ok = fire_summary(log) and ok
    if wheel: ok = wheel_summary(log, len(guns_of(lib, only, True))) and ok
    sys.exit(0 if ok else 1)
