#!/usr/bin/env python3
"""stamp.py -- THE SERIES' SHARED CORE (2026-11-24). One master copy of each piece many mods need, stamped into every mod
under that mod's class prefix, so the copies cannot drift (the saber threw on a flick while the axe wanted a hard
swing: the same idea, copied, then changed in some copies only). No new pk3 and no dependency: every mod still loads
alone.

    python3 tools/core/stamp.py           write every copy from its master
    python3 tools/core/stamp.py --check   exit 1 if any copy differs from what its master makes (build_all.py runs this)

Masters:
  tools/handsync/handsync_template.zs  the frame-to-tic hand correction, a whole file per mod
  tools/core/throw_template.zs         ONE STANDARD THROW (owner 2026-12-07): the measurement, the speed rule, the too-slow
                                       rule and the aim assist, a whole file per throwing mod (BD22 VR's copy too)
  tools/core/fling_template.zs         the older ONE THROW constants, the class block <P>_Fling inside a mod's own file, for
                                       the mods not yet moved onto throw_template.zs (it goes when the last one has moved)
  tools/gestcopy                       the gesture readers, checked by their own generator (gen_gestcopy.py --check)
Plus the values that once lived in other code and must agree with ONE THROW's MIN_MPS if they come back: the saber's
throw-speed row (QuestSaber CVARINFO) and BD22 VR's RSVR_Hand.THROW_MIN (both gone with ONE STANDARD THROW).

BD22 VR Reloaded lives in its own repo. It is found at $RSQ_BD22, else beside this repo as rsq_bd_vr_reloaded or
RSQ_BD_VR_Reloaded. Not found: its copies are NOT CHECKED, and this says so (it used to look only for ../wt_bd and skip
it without a word). --need-bd22 makes that a failure.
"""
import os, re, sys, subprocess

HUB = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))

HANDSYNC = os.path.join(HUB, 'tools', 'handsync', 'handsync_template.zs')
HANDSYNC_COPIES = [
    ('DistanceGrab/zscript/rsqdg/handsync.zs', 'RSQDG'),
    ('FlashFlare/zscript/rsqff/handsync.zs', 'RSQFF'),
    ('Grapple/zscript/rsqgr/handsync.zs', 'RSQGR'),
    ('GunCards/zscript/rsqgc/handsync.zs', 'RSQGC'),
    ('Melee/zscript/rsqml/handsync.zs', 'RSQML'),
    ('Miniboss/zscript/rsqmb/handsync.zs', 'RSQMB'),
    ('QuestSaber/zscript/ubqs_handsync.zs', 'UBQS'),
    ('ShieldSaw/zscript/ssq/handsync.zs', 'SSQ'),
    ('TacticalRig/zscript/rsqtr/handsync.zs', 'RSQTR'),
    ('PlayLog/zscript/rsqpl/handsync.zs', 'RSQPL'),
]

FLING = os.path.join(HUB, 'tools', 'core', 'fling_template.zs')
FLING_COPIES = [
]

# ONE STANDARD THROW: (path in this repo, class prefix), a whole file each
THROW = os.path.join(HUB, 'tools', 'core', 'throw_template.zs')
THROW_COPIES = [
    ('Grenade/zscript/rsqgn/throw.zs', 'RSQGN'),
    ('FlashFlare/zscript/rsqff/throw.zs', 'RSQFF'),
    ('ShieldSaw/zscript/ssq/throw.zs', 'SSQ'),
    ('QuestSaber/zscript/ubqs_throw.zs', 'UBQS'),
    ('DistanceGrab/zscript/rsqdg/throwcore.zs', 'RSQDGT'),	# RSQDGT: RSQDG_Throw is Distance Grab's own impact watcher
    ('Melee/zscript/rsqml/throw.zs', 'RSQML'),
    ('TacticalRig/zscript/rsqtr/throw.zs', 'RSQTR'),
]
# and in BD22 VR Reloaded's repo (path in that repo, prefix)
BD22_THROW_COPIES = [
    ('src/zscript/rsvr/throw.zs', 'RSVR'),
]

SABER_CVARINFO = 'QuestSaber/CVARINFO'
SABER_CVAR = 'ubqs_throw_min'


def bd22_root():
    env = os.environ.get('RSQ_BD22')
    up = os.path.dirname(HUB)
    cands = [env] if env else [os.path.join(up, n) for n in ('rsq_bd_vr_reloaded', 'RSQ_BD_VR_Reloaded', 'wt_bd')]
    for c in cands:
        if c and os.path.exists(os.path.join(c, 'src', 'zscript', 'rsvr', 'melee.zs')):
            return c
    return None


BD22 = bd22_root()
BD22_HAND = os.path.join(BD22, 'src', 'zscript', 'rsvr', 'melee.zs') if BD22 else None


def read(p):
    with open(p, encoding='utf-8', newline='') as f:
        return f.read()


def write(p, s):
    with open(p, 'w', encoding='utf-8', newline='') as f:
        f.write(s)


def fling_block(prefix):
    t = read(FLING)
    t = t[t.index('class @P@_Fling'):]
    return t.replace('@P@', prefix).rstrip('\n')


def class_span(text, cls):
    m = re.search(r'^class ' + re.escape(cls) + r'\b.*?^}', text, re.S | re.M)
    return (m.start(), m.end()) if m else None


def min_mps():
    m = re.search(r'const MIN_MPS = ([0-9.]+);', read(THROW))
    return float(m.group(1))


def throw_file(prefix):
    return read(THROW).replace('@P@', prefix)


def main():
    check = '--check' in sys.argv
    bad = []
    for rel, p in HANDSYNC_COPIES:
        path = os.path.join(HUB, rel)
        if not os.path.isdir(os.path.join(HUB, rel.split('/')[0])):
            continue   # a sparse checkout: that mod is not here
        want = read(HANDSYNC).replace('@P@', p)
        if not os.path.exists(path) or read(path) != want:
            if check: bad.append(rel + ' (hand sync)')
            else: write(path, want); print('wrote', rel)
    for rel, p in FLING_COPIES:
        path = os.path.join(HUB, rel)
        if not os.path.exists(path):
            continue
        text = read(path)
        span = class_span(text, p + '_Fling')
        if not span:
            bad.append(rel + ' (no %s_Fling)' % p); continue
        want = text[:span[0]] + fling_block(p) + text[span[1]:]
        if text != want:
            if check: bad.append(rel + ' (one throw)')
            else: write(path, want); print('wrote', rel)
    for root, copies, what in ((HUB, THROW_COPIES, ''), (BD22, BD22_THROW_COPIES, 'BD22 VR ')):
        if not root:
            continue
        for rel, p in copies:
            path = os.path.join(root, rel)
            want = throw_file(p)
            if not os.path.exists(path) or read(path) != want:
                if check: bad.append(what + rel + ' (one standard throw)')
                else: write(path, want); print('wrote', what + rel)
            # its sampler is a static event handler: without it in the mod's MAPINFO every reading is 0 (no throw ever)
            mods = rel.split('/')[0] if root == HUB else 'src'
            folder = os.path.join(root, mods)
            infos = [os.path.join(folder, f) for f in sorted(os.listdir(folder)) if f.upper().startswith('MAPINFO')] if os.path.isdir(folder) else []
            if not any(os.path.exists(f) and (p + '_ThrowSampler') in read(f) for f in infos):
                bad.append(what + rel + ': %s_ThrowSampler is not in its MAPINFO AddEventHandlers' % p)
    if not BD22:
        msg = 'BD22 VR Reloaded NOT CHECKED: not found (set RSQ_BD22, or clone it beside this repo as rsq_bd_vr_reloaded)'
        if '--need-bd22' in sys.argv: bad.append(msg)
        else: print('shared core: ' + msg)
    mps = min_mps()
    saber = os.path.join(HUB, SABER_CVARINFO)
    if os.path.exists(saber):	# (the row went with ONE STANDARD THROW: a saber with it again must agree)
        m = re.search(re.escape(SABER_CVAR) + r'\s*=\s*([0-9.]+)', read(saber))
        if m and abs(float(m.group(1)) - mps) > 1e-6:
            bad.append('%s: %s is %s, ONE THROW is %s' % (SABER_CVARINFO, SABER_CVAR, m.group(1), mps))
    if BD22_HAND and os.path.exists(BD22_HAND):	# (its own THROW_MIN went with ONE STANDARD THROW: one that comes back must agree)
        m = re.search(r'const THROW_MIN = ([0-9.]+);', read(BD22_HAND))
        if m and abs(float(m.group(1)) - mps) > 1e-6:
            bad.append('BD22 VR melee.zs: THROW_MIN is %s, ONE THROW is %s' % (m.group(1), mps))
    gest = os.path.join(HUB, 'tools', 'gestcopy', 'gen_gestcopy.py')
    if check and os.path.exists(gest):
        r = subprocess.run([sys.executable, gest, '--check'], capture_output=True, text=True)
        if r.returncode != 0:
            bad.append('gesture readers: ' + (r.stdout + r.stderr).strip().splitlines()[-1])
    if bad:
        print('SHARED CORE: these differ from their master:\n  ' + '\n  '.join(bad))
        print('run python3 tools/core/stamp.py (or fix the value) and build again')
        sys.exit(1)
    if check:
        print('shared core: every copy matches its master' + (' (BD22 VR at %s)' % BD22 if BD22 else ''))


if __name__ == '__main__':
    main()
