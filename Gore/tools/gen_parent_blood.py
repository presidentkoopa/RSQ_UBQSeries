#!/usr/bin/env python3
"""gen_parent_blood.py -- RSQ Optimization for the Blood family: ZBloody Hell and Bloom, read from their own packs.

Owner 2026-12-21: run RSQ Optimize over Bloom and Blood, as it was done for Brutal Wolfenstein. Neither mod is built on
Brutal Doom: their gore is ZBloody Hell's own small DECORATE set (Bloom grew from it and shares 431 of its class names):
Blood_, FlyingBlood, BloodTrail, RainBlood, HeadBlood, OrganDebris, Bloodliver and its gibs, casings, smoke and fire
trails. Brutal Doom's cards do not fit them (cards.py leaves FlyingBlood, Blood_ and HeadBlood: A_SpawnDebris, random
branches that spawn different things). The rig showed where their cost is: in ZBloody Hell a 40-monster fight leaves
about 7,000 actors that keep ticking for a minute or more -- BloodTrail's floor puddles fading 0.07 every 50 tics (750
tics), FlyingBlood's splats fading over 2,250 tics, and the engine's own invisible Hexen BloodPool (BDPL A -1, a sprite
neither mod has), which BloodTrail leaves once per puddle and which never goes away.

So this takes nothing over and replays nothing. It lists the classes of each mod that come to REST in a long frame
(a -1 frame, or one of 20 tics or more), so the manager can let them sleep there (zscript/rsqgo/prests.zs): the mod's
own actor, its own states, frames, fades and sounds, parked where it lies and woken on the very tic its frame would
have run out. Nothing about how they look or play changes.

WHICH CLASSES. A class the mod spawns from another actor (A_SpawnItemEx, A_SpawnItem, A_CustomMissile,
A_SpawnProjectile, A_SpawnDebris, A_TossGib, Spawn, A_FireCustomMissile, A_FireProjectile) or by replacement of the engine's Blood, that
  * reaches a frame of -1 or of at least 20 tics (its own or inherited States),
  * is no monster, player, inventory item or weapon (by its flags and its engine ancestor, read from the engine pk3),
  * is not SOLID in the blockmap (a decoration or a body) and never looks for or chases a target (A_Look, A_Chase...),
  * is not PUSHABLE (a sleeping actor cannot be pushed).
Engine classes the mod spawns by name are read from the engine's own zscript (BloodPool).

  usage: python3 -I Gore/tools/gen_parent_blood.py <_Blood_0b_ZBloody_Hell_v1915.pk3> <BloomFINALVERSION.pk3> <qzdoom.pk3>
  writes Gore/zscript/rsqgo/parents_blood.zs, Gore/generated/parent_rests_zbh.txt, Gore/generated/parent_rests_bloom.txt
"""
import os
import re
import sys
import zipfile

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import decorate  # noqa: E402

# A frame named by a backslash, written "\" (ZBloody Hell's and Bloom's HeadBlood: BLUD "\" 4), reads to decorate.py as
# an escaped quote that never closes, and the rest of the file vanishes into one string. Read here as a plain frame
# name (in this process only: decorate.py and Brutal Doom's tools are not changed).
if not getattr(decorate.Pk3, '_rsqgo_bs', False):
    _read = decorate.Pk3.read

    def _read_bs(self, lname):
        return _read(self, lname).replace('"\\"', '"#"')
    decorate.Pk3.read = _read_bs
    decorate.Pk3._rsqgo_bs = True

GORE = os.path.dirname(HERE)
OUT_ZS = os.path.join(GORE, 'zscript', 'rsqgo', 'parents_blood.zs')
REST_MIN = 20                   # prests.zs PR_MIN: a shorter frame is not worth a doze
SPAWN_RE = re.compile(r'\b(A_SpawnItemEx|A_SpawnItem|A_CustomMissile|A_SpawnProjectile|A_SpawnDebris|A_TossGib|Spawn|'
                      r'A_FireCustomMissile|A_FireProjectile)'
                      r'\s*\(\s*"([^"]+)"', re.I)
MONSTERISH_RE = re.compile(r'\bA_(Look|LookEx|Chase|Wander|FaceTarget)\b', re.I)
# (label, pack argument, marker class: one only that mod defines, report file)
MODS = (('ZBH', 'ZBloody Hell', 'ZBlood_GibGenerator', 'parent_rests_zbh.txt'),
        ('BLOOM', 'Bloom', 'BlooMClass', 'parent_rests_bloom.txt'))
ENGINE_KINDS = ('inventory', 'playerpawn')


def engine_classes(pk3, out=None):
    """The zscript classes of a pk3 (the engine's, or a mod's own: Bloom's base classes): name -> (parent, body, file),
    lower-case keys."""
    z = zipfile.ZipFile(pk3)
    out = {} if out is None else out
    for n in z.namelist():
        if not n.lower().endswith('.zs'):
            continue
        t = decorate.strip_comments(z.read(n).decode('utf-8', 'replace'))
        for m in re.finditer(r'(?m)^\s*class\s+(\w+)\s*(?::\s*(\w+))?[^{;]*\{', t):
            j = decorate.match_brace(t, m.end() - 1)
            out[m.group(1).lower()] = ((m.group(2) or '').lower(), t[m.end():j], n)
    return out


def engine_chain(eng, name):
    out, k = [], (name or '').lower()
    while k and k in eng and k not in out:
        out.append(k)
        k = eng[k][0]
    return out


def engine_is(eng, name, kind):
    return kind in engine_chain(eng, name)


def engine_monster(eng, name):
    for k in engine_chain(eng, name):
        if re.search(r'^\s*Monster\s*;|\+ISMONSTER\b', eng[k][1], re.M | re.I):
            return True
    return False


def engine_flag(eng, name, flag):
    """+FLAG or -FLAG in the Default block of the nearest engine ancestor that sets it (None: none does)."""
    for k in engine_chain(eng, name):
        m = re.search(r'([+-])%s\b' % flag, eng[k][1], re.I)
        if m:
            return m.group(1) == '+'
    return None


JUMP_CALL_RE = re.compile(r'\b(A_Jump\w*|A_Check\w*)\s*\(', re.I)


def jump_targets(action):
    """The state targets of the jumps in one action: ints (offsets) and quoted labels. A_Jump(chance, targets...):
    every argument after the chance; any other A_Jump*/A_Check* jump: its last argument."""
    out = []
    for m in JUMP_CALL_RE.finditer(action):
        j = decorate.match_brace(action, m.end() - 1, '(', ')')
        args = [a.strip() for a in re.split(r',(?![^(]*\))', action[m.end():j])]
        tg = args[1:] if m.group(1).lower() == 'a_jump' else args[-1:]
        for a in tg:
            if re.match(r'^-?\d+$', a):
                out.append(int(a))
            elif a.startswith('"') and a.endswith('"'):
                out.append(a.strip('"'))
    return out


def chain_states(w, k):
    """The states class k can actually be in: from every label it has (its own and inherited), through flow
    (fall-through, loop, goto) and every jump target. Brutal Doom-style dead states (Bloom's BloodTrail long fade,
    which its A_Jump(92, 2) now skips) are not counted."""
    def node(r):
        if r is None:
            return None
        d, ref = r
        if ref[0] == 'idx':
            return (d, ref[1])
        if ref[1][0] == 'goto':
            g = w.goto(d, ref[1][1])
            return None if g is None or g[0] == 'flow' else g
        return None
    todo, seen = [], set()
    for c in w.chain(k):
        st = w.cls[c].states
        if st is not None:
            for lb in st.labels:
                n = node(w.find_label(k, lb))
                if n:
                    todo.append(n)
    while todo:
        d, i = todo.pop()
        st = w.cls[d].states
        if (d, i) in seen or st is None or i < 0 or i >= len(st.S):
            continue
        seen.add((d, i))
        s = st.S[i]
        nx = st.nxt[i]
        if nx[0] == 'seq':
            todo.append((d, i + 1))
        elif nx[0] == 'loop':
            todo.append((d, nx[1]))
        elif nx[0] == 'goto':
            g = w.goto(d, nx[1])
            if g and g[0] != 'flow':
                todo.append(g)
        for tg in jump_targets(s.get('action', '')):
            if isinstance(tg, int):
                todo.append((d, i + tg))
            else:
                n = node(w.find_label(k, tg))
                if n:
                    todo.append(n)
    return [(d, w.cls[d].states.S[i]) for d, i in sorted(seen)]


def long_frames(w, k):
    fr = []
    for c, s in chain_states(w, k):
        lo, hi = s['tics']
        if lo == -1 or lo >= REST_MIN:
            fr.append('%s %s %s%s' % (s.get('sprite', '?')[:4], s.get('frame', '?') or '?', '-1' if lo == -1 else
                                      (str(lo) if lo == hi else '%d-%d' % (lo, hi)),
                                      (' ' + s['action'].strip()) if s.get('action', '').strip() else ''))
    return fr


def classify(path, eng0):
    w = decorate.World([(path, 'P')])
    eng = engine_classes(path, dict(eng0))     # the mod's own zscript classes too (Bloom's base classes)
    spawned = {}
    for k in w.order:
        st = w.cls[k].states
        if st is None:
            continue
        for s in st.S:
            for m in SPAWN_RE.finditer(s.get('action', '')):
                spawned.setdefault(m.group(2).lower(), set()).add(w.cls[k].name)
    for k in w.order:                       # the engine's Blood, replaced (Blood_ : Blood replaces Blood)
        r = (w.cls[k].replaces or '').lower()
        if r in ('blood', 'bloodpool'):
            spawned.setdefault(k, set()).add('(the engine, replacing %s)' % w.cls[k].replaces)
    rows, take = [], []
    for k in sorted(spawned):
        who = ', '.join(sorted(spawned[k]))[:80]
        if k not in w.cls:
            e = eng.get(k)
            if not e:
                rows.append((k, 'no', 'not defined (spawns nothing)', who)); continue
            m = re.search(r'States\s*\{(.*)\}', e[1], re.S)
            body = m.group(1) if m else ''
            frames = re.findall(r'^\s*([A-Z0-9_]{4})\s+(\S+)\s+(-?\d+)\s*;', body, re.M)
            if engine_is(eng, k, 'inventory') or engine_monster(eng, k) or 'pushable' in e[1].lower():
                rows.append((k, 'no', 'engine item or monster', who)); continue
            lf = ['%s %s %s' % f for f in frames if int(f[2]) == -1 or int(f[2]) >= REST_MIN]
            if lf:
                take.append(k)
                rows.append((k, 'yes', 'engine class (%s): %s' % (e[2], '; '.join(lf)), who))
            else:
                rows.append((k, 'no', 'engine class with no long frame', who))
            continue
        a = w.cls[k]
        fl = w.flags(k)
        ep = w.engine_parent(k)
        if fl.get('ismonster') or fl.get('countkill') or engine_monster(eng, ep):
            rows.append((a.name, 'no', 'monster', who)); continue
        if any(engine_is(eng, ep, x) for x in ENGINE_KINDS):
            rows.append((a.name, 'no', 'inventory, weapon or player (%s)' % ep, who)); continue
        solid = fl['solid'] if 'solid' in fl else bool(engine_flag(eng, ep, 'SOLID'))
        if solid and not fl.get('noblockmap'):
            rows.append((a.name, 'no', 'SOLID (a decoration or a body, not a throwaway effect)', who)); continue
        if any(MONSTERISH_RE.search(s.get('action', '')) for _, s in chain_states(w, k)):
            rows.append((a.name, 'no', 'looks for or chases targets', who)); continue
        if fl.get('pushable'):
            rows.append((a.name, 'no', 'PUSHABLE', who)); continue
        lf = long_frames(w, k)
        if not lf:
            rows.append((a.name, 'no', 'no frame of -1 or %d+ tics' % REST_MIN, who)); continue
        take.append(a.name)
        rows.append((a.name, 'yes', '; '.join(lf)[:300], who))
    return w, take, rows


def main(argv):
    if len(argv) < 4:
        print(__doc__.strip().split('\n\n')[-1]); return 2
    eng = engine_classes(argv[3])
    sets = []
    worlds = {}
    for (lab, title, mark, rep), path in zip(MODS, argv[1:3]):
        w, take, rows = classify(path, eng)
        worlds[lab] = w
        assert mark.lower() in w.cls, '%s: marker %s missing' % (title, mark)
        sets.append((lab, title, mark, take, os.path.basename(path)))
        L = ['# GENERATED by Gore/tools/gen_parent_blood.py from %s. Never hand-edit.' % os.path.basename(path),
             '# %s: every class it spawns, and whether its resting actors may sleep through their long frames' % title,
             '# (prests.zs). %d classes spawned, %d taken. Columns: class, taken, why / its long frames, spawned by.'
             % (len(rows), len(take))]
        L += ['\t'.join(r) for r in rows]
        open(os.path.join(GORE, 'generated', rep), 'w', encoding='utf-8', newline='\n').write('\n'.join(L) + '\n')
        print('%s: %d spawned classes, %d sleep through their long frames' % (title, len(rows), len(take)))
    # each marker must be the one mod's alone
    for lab, title, mark, _, _ in sets:
        for lab2, w2 in worlds.items():
            if lab2 != lab:
                assert mark.lower() not in w2.cls, 'marker %s is defined by %s too' % (mark, lab2)
    out = ['// GENERATED by Gore/tools/gen_parent_blood.py from %s. Never hand-edit.' % ' and '.join(s[4] for s in sets),
           '// The Blood family (ZBloody Hell, Bloom): the classes whose resting actors sleep through their long frames',
           '// while that mod is loaded (prests.zs). Each mod is known by a class only it defines.',
           'class RSQGO_ParentsBlood',
           '{']
    for lab, title, mark, take, _ in sets:
        out.append('\t// %s' % title)
        out.append('\tstatic const Name %s_MARK[] = { \'%s\' };' % (lab, mark))
        out.append('\tstatic const Name %s_RESTS[] = {' % lab)
        for i in range(0, len(take), 6):
            out.append('\t\t' + ', '.join("'%s'" % s for s in take[i:i + 6]) + ',')
        out[-1] = out[-1].rstrip(',')
        out.append('\t};')
    out += ['}', '']
    open(OUT_ZS, 'w', encoding='utf-8', newline='\n').write('\n'.join(out))
    return 0


if __name__ == '__main__':
    sys.exit(main(sys.argv))
