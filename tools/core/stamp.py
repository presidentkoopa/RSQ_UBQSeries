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
                                       rule and the aim assist, a whole file per throwing mod (BD22 VR's copy and the weapon
                                       sets' grenade too). It grew out of fling_template.zs (the <P>_Fling constants class,
                                       gone 2026-12-07 when the last mod moved onto it).
  tools/core/fakelight_template.zs     FAKE LIGHTS (2026-12-14): RSQ Glow In The Dark's "Fake Lights" switch, asked
                                       by name; a whole file per mod that makes a light (and BD22 VR's), plus its two sprites
                                       (tools/core/fakelight/QFKLA0.png, QFKLB0.png -> <mod>/sprites/qfkl/, gen_fakelight_art.py).
                                       --fakelight writes only these copies.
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
    ('Avatar/zscript/rsqtr/handsync.zs', 'RSQTR'),        # RSQ Avatar is its own mod and carries the rig's code under the rig's names (never loaded with Tactical Rig)
    ('PlayLog/zscript/rsqpl/handsync.zs', 'RSQPL'),
    ('VisualRewards/pk3/zscript/rsqvr/handsync.zs', 'RSQVR'),
    ('Score/zscript/rsscore/handsync.zs', 'RSSC'),
    ('SlowMo/zscript/rsqsm/handsync.zs', 'RSQSM'),
    ('Wheel/zscript/wheel/handsync.zs', 'RSQWR'),
]

# ONE STANDARD THROW: (path in this repo, class prefix), a whole file each
THROW = os.path.join(HUB, 'tools', 'core', 'throw_template.zs')
THROW_COPIES = [
    ('Grenade/zscript/rsqgn/throw.zs', 'RSQGN'),
    ('Gadgets/zscript/rsqga/throw.zs', 'RSQGA'),
    ('FlashFlare/zscript/rsqff/throw.zs', 'RSQFF'),
    ('ShieldSaw/zscript/ssq/throw.zs', 'SSQ'),
    ('QuestSaber/zscript/ubqs_throw.zs', 'UBQS'),
    ('DistanceGrab/zscript/rsqdg/throwcore.zs', 'RSQDGT'),	# RSQDGT: RSQDG_Throw is Distance Grab's own impact watcher
    ('Melee/zscript/rsqml/throw.zs', 'RSQML'),
    # the weapon sets' basic grenade (written by their tools/lib/basics.py with a GENERATED line on top, then renamed)
    ('weaponsets/WoS_Reloaded/zscript/wosb/gn_throw.zs', 'WOSB_GN'),
    ('weaponsets/GNRC_Reloaded/zscript/gnrcb/gn_throw.zs', 'GNRCB_GN'),
]
# and in BD22 VR Reloaded's repo (path in that repo, prefix)
BD22_THROW_COPIES = [
    ('src/zscript/rsvr/throw.zs', 'RSVR'),
]
# and in BrutalWolf Reloaded's repo (test35, 2026-12-20: its knife, axe and stick grenade throw by hand), found at $RSQ_BW,
# else beside this repo as rsq_brutalwolfenstein_reloaded or RSQ_BrutalWolfenstein_Reloaded; not found: NOT CHECKED
BW_THROW_COPIES = [
    ('pk3/zscript/rsqbw/throw.zs', 'RSQBW'),
]

# FAKE LIGHTS: (the copy's path, class prefix, the mod's sprites folder for QFKLA0 / QFKLB0)
FAKELIGHT = os.path.join(HUB, 'tools', 'core', 'fakelight_template.zs')
FAKELIGHT_ART = os.path.join(HUB, 'tools', 'core', 'fakelight')
FAKELIGHT_COPIES = [
    ('GlowInTheDark/zscript/rsqgd/fakelight.zs', 'RSQGD', 'GlowInTheDark/sprites/qfkl'),
    ('FlashFlare/zscript/rsqff/fakelight.zs', 'RSQFF', 'FlashFlare/sprites/qfkl'),
    ('TacticalRig/zscript/rsqtr/fakelight.zs', 'RSQTR', 'TacticalRig/sprites/qfkl'),
    ('LaserSight/zscript/rsqls/fakelight.zs', 'RSQLS', 'LaserSight/sprites/qfkl'),
    ('Wheel/zscript/wheel/fakelight.zs', 'RSQWR', 'Wheel/sprites/qfkl'),
    ('Gadgets/zscript/rsqga/fakelight.zs', 'RSQGA', 'Gadgets/sprites/qfkl'),
    ('QuestSaber/zscript/ubqs_fakelight.zs', 'UBQS', 'QuestSaber/sprites/qfkl'),
    ('Miniboss/zscript/rsqmb/fakelight.zs', 'RSQMB', 'Miniboss/sprites/qfkl'),
    ('Grenade/zscript/rsqgn/fakelight.zs', 'RSQGN', 'Grenade/sprites/qfkl'),
    ('SlowMo/zscript/rsqsm/fakelight.zs', 'RSQSM', 'SlowMo/sprites/qfkl'),
    ('Score/zscript/rsscore/fakelight.zs', 'RSSC', 'Score/sprites/qfkl'),
    ('Monsters/zscript/monsters/rsqmn_fakelight.zs', 'RSQMN', 'Monsters/sprites/qfkl'),
    ('GunCards/zscript/rsqgc/fakelight.zs', 'RSQGC', 'GunCards/sprites/qfkl'),
    ('Graveyard/zscript/rsqgy/fakelight.zs', 'RSQGY', 'Graveyard/sprites/qfkl'),
    ('Whip/zscript/rsqwp/fakelight.zs', 'RSQWP', 'Whip/sprites/qfkl'),
]
BD22_FAKELIGHT_COPIES = [
    ('src/zscript/rsvr/fakelight.zs', 'RSVR', 'src/sprites/qfkl'),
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


def bw_root():
    env = os.environ.get('RSQ_BW')
    up = os.path.dirname(HUB)
    cands = [env] if env else [os.path.join(up, n) for n in ('rsq_brutalwolfenstein_reloaded', 'RSQ_BrutalWolfenstein_Reloaded')]
    for c in cands:
        if c and os.path.exists(os.path.join(c, 'pk3', 'zscript', 'rsqbw', 'gun.zs')):
            return c
    return None


BW = bw_root()
BD22_HAND = os.path.join(BD22, 'src', 'zscript', 'rsvr', 'melee.zs') if BD22 else None


def read(p):
    with open(p, encoding='utf-8', newline='') as f:
        return f.read()


def write(p, s):
    with open(p, 'w', encoding='utf-8', newline='') as f:
        f.write(s)


def min_mps():
    m = re.search(r'const MIN_MPS = ([0-9.]+);', read(THROW))
    return float(m.group(1))


def plain(t):
    """a copy as it was stamped, before tools/cvkeep/keep_all.py pointed its settings at the mod's own keeper"""
    return re.sub(r'\b\w+_CvKeep\.Get\(', 'CVar.GetCVar(', re.sub(r'\b\w+_CvKeep\.Find\(', 'CVar.FindCVar(', t))


# THE ONE READER (2026-12-23) is in the master. The weapon sets' copies are not to be touched (owner: "the weapon sets are going in the trash,
# rebuilding them"), and BD22 VR Reloaded's and BrutalWolf Reloaded's are in their own repos: those four stay on the master as it was,
# throw_template_old.zs, until somebody restamps them on purpose (take the prefix out of this set). An old copy reads the hands for itself.
THROW_OLD = os.path.join(HUB, 'tools', 'core', 'throw_template_old.zs')
OLD_THROW_PREFIXES = {'WOSB_GN', 'GNRCB_GN', 'RSVR', 'RSQBW'}


def throw_file(prefix):
    return read(THROW_OLD if prefix in OLD_THROW_PREFIXES else THROW).replace('@P@', prefix)


def fakelights(check, bad):
    for root, copies, what in ((HUB, FAKELIGHT_COPIES, ''), (BD22, BD22_FAKELIGHT_COPIES, 'BD22 VR ')):
        if not root:
            continue
        for rel, p, spr in copies:
            if not os.path.isdir(os.path.join(root, rel.split('/')[0])):
                continue   # a sparse checkout: that mod is not here
            path = os.path.join(root, rel)
            want = read(FAKELIGHT).replace('@P@', p)
            if not os.path.exists(path) or read(path) != want:
                if check: bad.append(what + rel + ' (fake lights)')
                else: write(path, want); print('wrote', what + rel)
            for n in ('QFKLA0.png', 'QFKLB0.png'):
                src, dst = os.path.join(FAKELIGHT_ART, n), os.path.join(root, spr, n)
                art = open(src, 'rb').read()
                if not os.path.exists(dst) or open(dst, 'rb').read() != art:
                    if check: bad.append(what + spr + '/' + n + ' (fake lights)')
                    else:
                        os.makedirs(os.path.dirname(dst), exist_ok=True)
                        open(dst, 'wb').write(art); print('wrote', what + spr + '/' + n)


def main():
    check = '--check' in sys.argv
    bad = []
    fakelights(check, bad)
    if '--fakelight' in sys.argv:
        if bad: print('\n'.join(bad)); sys.exit(1)
        return
    for rel, p in HANDSYNC_COPIES:
        path = os.path.join(HUB, rel)
        if not os.path.isdir(os.path.join(HUB, rel.split('/')[0])):
            continue   # a sparse checkout: that mod is not here
        want = read(HANDSYNC).replace('@P@', p)
        if not os.path.exists(path) or read(path) != want:
            if check: bad.append(rel + ' (hand sync)')
            else: write(path, want); print('wrote', rel)
    for root, copies, what in ((HUB, THROW_COPIES, ''), (BD22, BD22_THROW_COPIES, 'BD22 VR '), (BW, BW_THROW_COPIES, 'BrutalWolf ')):
        if not root:
            continue
        for rel, p in copies:
            path = os.path.join(root, rel)
            want = throw_file(p)
            have = read(path) if os.path.exists(path) else None
            if have is not None and have.startswith('// GENERATED') and have.split('\n', 1)[-1] == want:
                want = have		# a generator's copy: its GENERATED line, then the master exactly
            if have is not None and plain(have.split('\n', 1)[-1] if have.startswith('// GENERATED') else have) == want:
                want = have		# the master, with its settings asked through the mod's keeper (tools/cvkeep/keep_all.py)
            if have != want:
                if check: bad.append(what + rel + ' (one standard throw)')
                else:
                    head = have.split('\n', 1)[0] + '\n' if have and have.startswith('// GENERATED') else ''
                    write(path, head + want); print('wrote', what + rel)
            # its sampler is a static event handler: without it in the mod's MAPINFO every reading is 0 (no throw ever).
            # The mod's folder: the nearest folder up from the copy that holds a MAPINFO lump.
            folder = os.path.dirname(path)
            if not os.path.isdir(folder):
                continue
            while folder.startswith(root) and folder != root and not any(f.upper().startswith('MAPINFO') for f in os.listdir(folder)):
                folder = os.path.dirname(folder)
            if root == BD22 and not any(f.upper().startswith('MAPINFO') for f in os.listdir(folder)):
                folder = os.path.join(root, 'src')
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
