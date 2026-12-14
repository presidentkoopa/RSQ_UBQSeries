#!/usr/bin/env python3
"""throwrig.py -- TEST ONLY: every thrower in the series swung by ONE swing table on the real engine (QuestZDoom 17.3,
tools/rig/bin through weaponsets/rigws/rig.py), and what left the hand measured: the hand speed the mod read (its own
debug line, or the shared core's RSQTHROW line), the speed it left at, and where it landed.

    python3 tools/throwrig/throwrig.py <thrower> [<thrower> ...] [--hz 72] [--set A|B|all] [--tag name] [--pk3dir DIR]
    python3 tools/throwrig/throwrig.py --list
  throwers: core (the shared core alone), grenade, flare, disc, saber, dgrab, mlbarrel (DG + Melee), headlock, tacgun,
            bdaxe, bdnade (BD22 VR on brutal22test6)

  --set A    at the given qz_hz: 4 peaks x 3 lines standing, walking and turning (3.0, 4.0 and no swing), the late copy
  --set B    the clean and the late copy straight ahead, 4 peaks (run it at --hz 30)
  --set BB   BASEBALL (2026-12-14): overhand fastballs (released going forward and DOWN), overhand lobs, a long toss,
             sidearm, underhand tosses (forward-UP), flicks, a gentle lob, a fastball let go 1-2 tics late / early, a lob
             let go late, and two with the late copy; each against T_BALL, a real ball from that release (9.81 m/s^2)
  --pk3dir   where the series' pk3s are (default $TPR_PK3DIR, else this repo's pk3/); BD22 VR's newest pk3/03_* from $RSQ_BD22
             (default ../rsq_bd_vr_reloaded), or the file $TPR_BD22PK3 (a build not yet in pk3/)
Env: WS_IWAD (doom2.wad), RSQ_GAMEDATA (brutal22test6.pk3 for BD22 VR), RIG_LOCK (flock file, default /home/claude/rig.lock
when it exists). Logs: tools/throwrig/runs/<tag>.log; the table: tools/throwrig/runs/<tag>.txt.

The swing table and the logs are the probe's (probe/zscript.txt). One case = one swing, with a fresh grenade / flare /
disc first. A case's "read" is the hand speed the mod printed for that release (m/s), "leave" the thrown thing's speed
less the player's run (m/s), "dist" where it first touched something, across the ground from the release spot (m)."""
import os, re, sys, subprocess, zipfile, shutil

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.dirname(os.path.dirname(HERE))
sys.path.insert(0, os.path.join(REPO, 'weaponsets', 'rigws'))
os.environ.setdefault('WS_RIGBIN', '/tmp/tpr_rigbin')
os.environ.setdefault('WS_IWAD', '/mnt/user-data/uploads/DOOMWork/doom2.wad')
os.environ.setdefault('QZ_RES', '80')
os.environ.setdefault('WS_RUNS', os.path.join(HERE, 'runs'))
import rig  # noqa: E402

GAMEDATA = os.environ.get('RSQ_GAMEDATA', '/mnt/user-data/uploads/DOOMWork')
BD22 = os.environ.get('RSQ_BD22') or os.path.join(os.path.dirname(REPO), 'rsq_bd_vr_reloaded')

PRE = ['wait 20', 'god', 'notarget', 'vr_control_scheme 0', 'vr_snapTurn 45', 'crosshair 0', 'qz_hmd "0 1.6 0 0 0 0"',
       'qz_rhand "0.22 1.30 -0.25 30 0 0"', 'qz_lhand "-0.22 1.30 -0.25 30 0 0"', 'qz_lstick "0 0"', 'qz_rstick "0 0"']

# thrower -> pk3s (in the series' pk3 dir unless a path), hand, button, class filter, setup once, setup before each swing,
# the debug line that carries the hand speed the mod read (regex, group 1 = m/s), tics to wait after a swing
BDPRE = [os.path.join(GAMEDATA, '1.00_brutal22test6.pk3'), os.path.join(BD22, 'pk3', '02_BD22_VoxelPack.pk3')]
def bd22_pk3():
    if os.environ.get('TPR_BD22PK3'): return os.environ['TPR_BD22PK3']   # a build not yet in pk3/
    d = os.path.join(BD22, 'pk3')
    v = sorted(f for f in os.listdir(d) if f.startswith('03_BD22_VR-Reloaded_')) if os.path.isdir(d) else []
    return os.path.join(d, v[-1]) if v else os.path.join(d, '03_BD22_VR-Reloaded.pk3')

MOUTH = 'qz_rhand "0.02 1.50 -0.10 30 0 0"'
READY_R = 'qz_rhand "0.22 1.30 -0.25 30 0 0"'  # (the probe's own READY)
T = {
    'grenade': dict(pk3=['RSQ_Grenade.pk3'], hand=0, btn=1, cls='rsqgn_thrown',
                    once=['set rsqgn_debug 1', 'give RSQGN_Grenade', 'give RSQGN_Ammo 8', 'wait 2', 'use RSQGN_Grenade', 'wait 70'],
                    each=['give RSQGN_Ammo 2', 'netevent tpr_send:rsqgn_pin 0', 'wait 6'],
                    read=r'RSQGN release t\d+: swing ([0-9.]+) m/s', wait=170),
    'flare':   dict(pk3=['RSQ_FnF.pk3'], hand=1, btn=1, cls='rsqff_flare',
                    once=['set rsqff_debug 1', 'give RSQFF_Ammo 30', 'wait 5'],
                    each=['give RSQFF_Ammo 2', 'netevent tpr_send:rsqff_take', 'wait 12', 'netevent tpr_send:rsqff_light 0', 'wait 12'],
                    read=r'RSQFF release t\d+: swing ([0-9.]+) m/s', wait=130),
    'disc':    dict(pk3=['RSQ_ShieldSaw.pk3'], hand=1, btn=0, cls='ssq_disc',
                    once=['set ssq_debug 1', 'give SSQ_ShieldSaw', 'wait 5'],
                    each=['netevent tpr_ensure:ssq-draw:SSQ_ShieldSaw 1', 'wait 16'],
                    read=r'ssq: swing p\d speed ([0-9.]+) m/s', wait=170),
    'saber':   dict(pk3=['RSQ_Saber.pk3'], hand=0, btn=1, cls='ubqs_thrown',
                    once=['set ubqs_diag 1', 'give UBQS_Saber', 'wait 2', 'use UBQS_Saber', 'wait 70'],
                    each=['wait 4'],
                    read=r'UBQS throw release t\d+: hand ([0-9.]+) m/s', wait=170),
    'dgrab':   dict(pk3=['RSQ_DistanceGrab.pk3'], hand=1, btn=2, cls='barrel',
                    once=['set rsqdg_debug 1', 'set tpr_spawncls ExplosiveBarrel', 'wait 5'],
                    each=['netevent tpr_spawn 18 7', 'wait 6'],
                    read=r'released \S+ at [0-9.]+ m/s \(\w+(?: \w+)?; arm [0-9.]+, body [0-9.]+; hand (?:2-tic )?([0-9.]+)', wait=150),
    'mlbarrel': dict(pk3=['RSQ_DistanceGrab.pk3', 'RSQ_Melee.pk3'], hand=1, btn=2, cls='barrel',
                    once=['set rsqdg_debug 1', 'set rsqml_debug 1', 'set tpr_spawncls ExplosiveBarrel', 'wait 5'],
                    each=['netevent tpr_spawn 18 7', 'wait 6'],
                    read=r'threw \S+ at ([0-9.]+) m/s: handed to RSQ Melee', wait=150),
    'headlock': dict(pk3=['RSQ_Melee.pk3'], hand=1, btn=5, cls='zombieman',
                    once=['set rsqml_debug 1', 'set tpr_spawncls ZombieMan', 'wait 5'],
                    each=['netevent tpr_spawn 30 7', 'wait 6'],
                    read=r'RSQML headlock: tossed \S+ at [0-9.]+ m/s \(counted as [0-9.]+ kg of its [0-9.]+; hand ([0-9.]+)', wait=150),
    'tacgun':  dict(pk3=['RSQ_TacticalRig.pk3'], hand=0, btn=4, cls='',
                    once=['vr_secondary_button_mappings 0', 'set rsqtr_throw 1', 'set rsqtr_debug_throw 1', 'set rsqtr_messages 1', 'wait 5'],
                    each=['give Pistol', 'give Clip 20', 'use Pistol', 'wait 40'],
                    read=None, wait=130),
    # the weapon sets' grenade (weaponsets/, tools/lib/basics.py: RSQ Grenade's own code under the set's own names)
    'wosnade': dict(pk3=[os.path.join(REPO, 'pk3', 'WoS_Reloaded_1.0.1.pk3')], hand=0, btn=1, cls='wosb_gn_thrown',
                    once=['give WOSB_GN_Grenade', 'give WOSB_GN_Ammo 8', 'wait 2', 'use WOSB_GN_Grenade', 'wait 70'],
                    each=['give WOSB_GN_Ammo 2', 'netevent tpr_send:wosb_gn_pin 0', 'wait 6'], read=None, wait=170),
    'gnrcnade': dict(pk3=[os.path.join(REPO, 'pk3', 'GNRC_Reloaded_0.9.3.pk3')], hand=0, btn=1, cls='gnrcb_gn_thrown',
                    once=['give GNRCB_GN_Grenade', 'give GNRCB_GN_Ammo 8', 'wait 2', 'use GNRCB_GN_Grenade', 'wait 70'],
                    each=['give GNRCB_GN_Ammo 2', 'netevent tpr_send:gnrcb_gn_pin 0', 'wait 6'], read=None, wait=170),
    'bdaxe':   dict(pre=BDPRE, pk3=[bd22_pk3], hand=0, btn=1, cls='throwedaxe',
                    once=['set rsr_debug 1', 'give BrutalAxe', 'wait 2', 'use BrutalAxe', 'wait 90'],
                    each=['give RSVR_Axes 3', 'give BrutalAxe', 'use BrutalAxe', 'wait 50'],
                    read=None, wait=150),
    'bdnade':  dict(pre=BDPRE, pk3=[bd22_pk3], hand=0, btn=1, cls='handgrenade',
                    once=['set rsr_debug 1', 'give HandGrenades', 'give GrenadeAmmo 20', 'wait 2', 'use HandGrenades', 'wait 90'],
                    each=['give GrenadeAmmo 2', MOUTH, 'qz_rtrigger 1', 'wait 22'],
                    go2=['qz_rtrigger 0', READY_R],
                    read=None, wait=170),
    'core':    dict(pk3=['@core'], hand=0, btn=1, cls='tcore_ball', once=['wait 5'], each=['wait 4'],
                    read=None, wait=130),
}


def atomic(build, out):
    # built beside, then renamed over: an engine running from the old file keeps it (two runs share /tmp/tpr_work)
    tmp = out + '.%d.tmp' % os.getpid()
    build(tmp)
    os.replace(tmp, out)


def core_pk3(out):
    # the shared core alone: tools/core/throw_template.zs as TCORE, and coreprobe/'s thrower
    t = open(os.path.join(REPO, 'tools', 'core', 'throw_template.zs')).read().replace('@P@', 'TCORE')
    with zipfile.ZipFile(out, 'w', zipfile.ZIP_DEFLATED) as z:
        z.writestr('tcore_throw.zs', t)
        for f in sorted(os.listdir(os.path.join(HERE, 'coreprobe'))):
            z.write(os.path.join(HERE, 'coreprobe', f), f)


def probe_pk3(out):
    with zipfile.ZipFile(out, 'w', zipfile.ZIP_DEFLATED) as z:
        for f in sorted(os.listdir(os.path.join(HERE, 'probe'))):
            z.write(os.path.join(HERE, 'probe', f), f)


def arena(out):
    subprocess.run([sys.executable, os.path.join(HERE, 'mkarena.py'), out], check=True)


# BASEBALL: (kind, peak x 100, let-go offset in tics, late copy) -- probe/zscript.txt BASEBALL SWINGS
BB_NAMES = {10: 'fastball', 11: 'lob', 12: 'sidearm', 13: 'underhand', 14: 'flick', 15: 'steepUnder', 16: 'gentleLob', 17: 'longToss'}
BB_CASES = [(10, 1000, 0, 0), (10, 1200, 0, 0), (10, 800, 0, 0), (11, 400, 0, 0), (11, 300, 0, 0), (17, 900, 0, 0),
            (12, 700, 0, 0), (12, 500, 0, 0), (13, 400, 0, 0), (13, 600, 0, 0), (15, 300, 0, 0), (14, 250, 0, 0),
            (14, 200, 0, 0), (16, 160, 0, 0), (10, 1000, 1, 0), (10, 1000, 2, 0), (10, 1000, -1, 0), (10, 1000, -2, 0),
            (11, 400, 1, 0), (11, 400, 2, 0), (10, 1000, 0, 1), (11, 400, 0, 1)]


def cases(which):
    c = []
    if which in ('A', 'all'):
        for p in (200, 300, 400, 550):
            for d in (0, 1, 2):
                c.append(('stand', p, d, 0))
        for p in (0, 300, 400):
            c.append(('walk', p, 0, 0))
        for p in (0, 300, 400):
            c.append(('turn', p, 0, 0))
        for p in (200, 300, 400, 550):
            c.append(('late', p, 0, 1))
    if which == 'BB':
        for kind, p, off, m in BB_CASES:
            c.append(('bb', p, kind + 100 * (off + 2), m))
    if which == 'Q':
        c = [('stand', 400, 0, 0), ('stand', 200, 0, 0), ('stand', 550, 1, 0)]
    if which in ('B', 'all'):
        for p in (200, 300, 400, 550):
            c.append(('stand', p, 0, 0))
            c.append(('late', p, 0, 1))
    return c


def script(t, which):
    away = 'qz_lhand "-0.40 1.00 0.05 0 0 0"' if t['hand'] == 0 else 'qz_rhand "0.40 1.00 0.05 0 0 0"'
    s = list(PRE) + [away, 'set tpr_hand %d' % t['hand'], 'set tpr_btn %d' % t['btn'], 'set tpr_cls "%s"' % t['cls']] + t['once']
    go2 = t.get('go2', [])
    for i, (kind, p, d, m) in enumerate(cases(which)):
        s += ['echo TCASE %d %s %d %d %d' % (i, kind, p, d, m), 'netevent tpr_home 0 -3600', 'netevent tpr_clear', 'wait 4'] + t['each']
        go = ['netevent tpr_go %d %d %d' % (p, d, m), 'wait 3'] + go2
        if kind == 'walk':
            s += ['qz_lstick "0 1"', 'wait 12'] + go + ['wait 37', 'qz_lstick "0 0"', 'wait %d' % (t['wait'] - 40)]
        elif kind == 'turn':
            s += go + ['wait 26', 'qz_rstick "1 0"', 'wait 3', 'qz_rstick "0 0"', 'wait %d' % (t['wait'] - 40), 'qz_rstick "-1 0"', 'wait 3', 'qz_rstick "0 0"', 'wait 5']
        else:
            s += go + ['wait %d' % (t['wait'] - 3)]
    s += ['echo TEND', 'quit']
    return '; '.join(s)


def parse(log, t):
    rows = []
    cur = None
    for ln in log.splitlines():
        m = re.search(r'TCASE (\d+) (\w+) (\d+) (\d+) (\d+)', ln)
        if m and 'netevent' not in ln and not ln.startswith('echo'):
            cur = dict(kind=m.group(2), peak=int(m.group(3)) / 100.0, dir=int(m.group(4)), late=int(m.group(5)), read=None, core=None,
                       leave=None, lraw=None, elev=None, head=None, dist=None, why=None, cls=None, none=False, turned=None, a0=None, what='', bb=None)
            rows.append(cur)
            continue
        if not cur:
            continue
        m = re.search(r'T_BALL t\d+ kind (\d+) off (-?\d+) true ([0-9.]+) m/s elev ([-0-9.]+) heading ([-0-9.]+) from ([-0-9.]+) m up: lands ([0-9.]+) m', ln)
        if m:
            cur['bb'] = dict(kind=int(m.group(1)), off=int(m.group(2)), true=float(m.group(3)), elev=float(m.group(4)),
                             head=float(m.group(5)), h0=float(m.group(6)), lands=float(m.group(7)))
        m = re.search(t['read'], ln) if t.get('read') else None
        if m and cur['read'] is None:
            cur['read'] = float(m.group(1))
        m = re.search(r'RSQTHROW \S+ t\d+ hand \d (.+?) read ([0-9.]+)', ln)
        if m and cur['core'] is None:
            cur['core'] = float(m.group(2)); cur['what'] = m.group(1)
        m = re.search(r'T_GO .* ang ([-0-9.]+)', ln)
        if m:
            cur['a0'] = float(m.group(1))
        m = re.search(r'T_REL .* ang ([-0-9.]+)', ln)
        if m and cur['a0'] is not None:
            cur['turned'] = round(float(m.group(1)) - cur['a0'], 1)
        m = re.search(r'T_LEAVE t\d+ s\d+ (\S+) speed [0-9.]+ u/t = ([0-9.]+) m/s \(less the run ([0-9.]+) m/s\) elev ([-0-9.]+) heading ([-0-9.]+)', ln)
        if m and cur['leave'] is None:
            cur['cls'], cur['lraw'], cur['leave'], cur['elev'], cur['head'] = m.group(1), float(m.group(2)), float(m.group(3)), float(m.group(4)), float(m.group(5))
        m = re.search(r'T_LAND t\d+ (\w+) after \d+ tics .* dist ([0-9.]+) m', ln)
        if m and cur['dist'] is None:
            cur['why'], cur['dist'] = m.group(1), float(m.group(2))
        if 'T_NONE' in ln:
            cur['none'] = True
    return rows


def dir_err(e1, h1, e2, h2):
    import math
    r = math.radians
    a = (math.cos(r(e1)) * math.cos(r(h1)), math.cos(r(e1)) * math.sin(r(h1)), math.sin(r(e1)))
    b = (math.cos(r(e2)) * math.cos(r(h2)), math.cos(r(e2)) * math.sin(r(h2)), math.sin(r(e2)))
    return math.degrees(math.acos(max(-1.0, min(1.0, sum(x * y for x, y in zip(a, b))))))


def fmt_bb(rows, name):
    out = ['%-9s %-22s | %6s %6s %6s | %5s %6s %6s | %6s %6s %6s | %-7s' % ('thrower', 'swing', 'true', 'read', 'core', 'leave', 'elev', 'tElev', 'dirErr', 'ball', 'dist', 'miss')]
    f = lambda v, w='%6.2f': (w % v) if v is not None else '     -'
    for r in rows:
        b = r.get('bb') or {}
        lab = '%s %.1f%s%s' % (BB_NAMES.get(b.get('kind'), '?'), r['peak'], (' let go %+d' % b['off']) if b.get('off') else '', ' latecopy' if r['late'] else '')
        de = dir_err(r['elev'], r['head'], b['elev'], b['head']) if (b and r['elev'] is not None) else None
        miss = abs(r['dist'] - b['lands']) if (b and r['dist'] is not None and not r['none']) else None
        out.append('%-9s %-22s | %s %s %s | %s %s %s %s | %s %s %s | %-7s%s' % (
            name, lab, f(b.get('true')), f(r['read']), f(r['core']), f(r['leave'], '%5.2f'), f(r['elev'], '%6.1f'), f(b.get('elev'), '%6.1f'),
            f(de, '%6.1f'), f(b.get('lands')), f(r['dist'] if not r['none'] else None), f(miss), 'NOTHING' if r['none'] else (r['why'] or '?'),
            '  [%s]' % r['what'] if r['what'] else ''))
    return '\n'.join(out)


def fmt(rows, name):
    if rows and rows[0].get('bb') is not None:
        return fmt_bb(rows, name)
    out = ['%-9s %-6s %5s %4s | %6s %6s | %6s %5s %6s | %6s %-7s' % ('thrower', 'case', 'peak', 'line', 'read', 'core', 'leave', 'elev', 'head', 'dist', 'landed')]
    f = lambda v, w='%6.2f': (w % v) if v is not None else '     -'
    for r in rows:
        out.append('%-9s %-6s %5.2f %4s | %s %s | %s %s %s | %s %-7s%s' % (
            name, r['kind'], r['peak'], ('fwd', 'up20', 'side30')[r['dir']], f(r['read']), f(r['core']), f(r['leave']),
            f(r['elev'], '%5.1f'), f(r['head'], '%6.1f'), f(r['dist']), 'NOTHING' if r['none'] else (r['why'] or '?'),
            ('' if r['turned'] in (None, 0.0) else '  (turned %.0f)' % r['turned']) + ('  [%s]' % r['what'] if r['what'] else '')))
    return '\n'.join(out)


def main():
    a = sys.argv[1:]
    if '--list' in a:
        print(' '.join(T)); return
    hz = int(a[a.index('--hz') + 1]) if '--hz' in a else 72
    which = a[a.index('--set') + 1] if '--set' in a else 'A'
    tag = a[a.index('--tag') + 1] if '--tag' in a else None
    pk3dir = a[a.index('--pk3dir') + 1] if '--pk3dir' in a else (os.environ.get('TPR_PK3DIR') or os.path.join(REPO, 'pk3'))
    names = [x for i, x in enumerate(a) if not x.startswith('--') and (i == 0 or a[i - 1] not in ('--hz', '--set', '--tag', '--pk3dir'))]
    os.makedirs(os.environ['WS_RUNS'], exist_ok=True)
    work = '/tmp/tpr_work'; os.makedirs(work, exist_ok=True)
    atomic(probe_pk3, os.path.join(work, 'tpr_probe.pk3')); atomic(arena, os.path.join(work, 'tpr_arena.wad'))
    for n in names:
        t = T[n]
        files = []
        for p in t.get('pre', []):
            files.append(p)
        for p in t['pk3']:
            p = p() if callable(p) else p
            if p == '@core':
                p = os.path.join(work, 'tcore.pk3'); atomic(core_pk3, p)
            files.append(p if os.path.isabs(p) else os.path.join(pk3dir, p))
        files += [os.path.join(work, 'tpr_arena.wad'), os.path.join(work, 'tpr_probe.pk3')]
        for f in files:
            if not os.path.exists(f):
                sys.exit('missing %s' % f)
        name = tag + '_' + n if tag else '%s_hz%d_%s' % (n, hz, which)
        os.environ['WS_PRESET'] = 'qz_hz=%d' % hz + (',' + t['preset'] if t.get('preset') else '')
        sc = script(t, which)
        secs = 90 + len(cases(which)) * (t['wait'] + 40) * 3 // 35
        lock = os.environ.get('RIG_LOCK', '/home/claude/rig.lock')
        if os.path.exists(lock):
            import fcntl
            with open(lock, 'a') as lf:
                fcntl.flock(lf, fcntl.LOCK_EX)
                rig.run(name, files, sc, secs=secs)
        else:
            rig.run(name, files, sc, secs=secs)
        log = open(os.path.join(os.environ['WS_RUNS'], name + '.log.out'), errors='replace').read()
        errs = [l for l in log.splitlines() if re.search(r'Script error|VM abort|aborted|ZScript|^\s*Error', l) and 'engine OK' not in l]
        rows = parse(log, t)
        txt = fmt_bb(rows, n) if which == 'BB' else fmt(rows, n)
        with open(os.path.join(os.environ['WS_RUNS'], name + '.txt'), 'w') as fo:
            fo.write('# %s, qz_hz %d, set %s\n' % (n, hz, which) + txt + '\n')
            if errs: fo.write('# ERRORS\n' + '\n'.join(errs[:20]) + '\n')
        print('== %s (qz_hz %d, set %s)' % (n, hz, which)); print(txt)
        if errs: print('ERRORS:\n' + '\n'.join(errs[:20]))


if __name__ == '__main__':
    main()
