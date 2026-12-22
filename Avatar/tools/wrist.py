#!/usr/bin/env python3
"""THE WRIST, THE SAME WAY ON EVERY BODY.      python3 Avatar/tools/wrist.py <body> | --all   [--repo <folder>] [--check]

Run after a body's baker. Three things, each done once (a second run finds nothing to do):
  the hands are closed   every hand mesh ends open where the forearm begins, and a held hand is drawn over the world: looking down
                         your own arm you saw into it. Each open end gets a flat lid in one plain colour off its own rim.
  a wrist in the sleeve  the forearm piece carries a ball on the wrist joint, as thick as the hand's own end and in its colour. The
                         hand turns about that joint, so however far it bends there is wrist between sleeve and hand, not a gap.
  a light hand           a hand model with more than "tris" triangles is thinned to that many, every pose kept.
The body's config (tools/bodies/<body>.json) says where: "parts" the folder of the body's pieces, "skin" its picture, "consts" its
measurements, "hands" {held model: {"skin": picture, "tris": n}}, "ball" "hand" (default) or "arm": whose colour the wrist takes; "ballsize" its size against the hand's own end (.93: B.J.'s ends in a sleeve, his wrist is thinner).
"ballback": how far behind the joint it sits, in forearms: where the sleeve reaches over a bent wrist (own.zs SLEEVE_REACH) it brings the ball along.
"ballcloth": a piece of the skin the ball wears instead of one plain colour, its four corners in pixels, the first side round the wrist and the
second along the arm; "lidcloth" beside a hand's "skin": the same for that hand's lid (the Slayer's: the orange ribs of his undersuit. In plain brown it read as a hole between glove and gauntlet).
"""
import argparse, json, os, re, sys
import numpy as np
from PIL import Image
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import mesh, port


BALL = 96         # its points, the last ones of the piece


def rims(s):
    """the open ends: lists of point numbers, in order round each"""
    P = s['pos'][0]; _, w = np.unique(np.round(P * 64).astype(int), axis=0, return_inverse=True); w = w.ravel(); E = {}
    for t in s['tris']:
        if len({w[t[0]], w[t[1]], w[t[2]]}) < 3: continue
        for a, b in ((t[0], t[1]), (t[1], t[2]), (t[2], t[0])): E.setdefault((min(w[a], w[b]), max(w[a], w[b])), []).append((a, b))
    nx = {}
    for v in E.values():
        if len(v) == 1: nx.setdefault(w[v[0][0]], []).append(v[0])
    out, seen = [], set()
    for st in list(nx):
        if st in seen: continue
        loop, at = [], st
        while at not in seen and at in nx:
            seen.add(at); a, b = nx[at][0]; loop.append(a); at = w[b]
        if len(loop) >= 5: out.append(loop)
    return out


def plain(s, loop, tex):
    """the colour of a rim: the spot on the skin that is nearest its middle colour"""
    h, w = tex.shape[:2]; uv = s['uv'][loop]; c = tex[np.minimum((uv[:, 1] % 1 * h).astype(int), h - 1), np.minimum((uv[:, 0] % 1 * w).astype(int), w - 1), :3].astype(float)
    i = int(np.argmin(np.linalg.norm(c - np.median(c, 0), axis=1))); return uv[i], c[i]


def lid(s, loop, uv):
    P = s['pos'][0]; n = len(loop); nv = len(P); c = P[loop].mean(0); T = np.array([[nv + i, nv + (i + 1) % n, nv + n] for i in range(n)])
    a, b, d = P[s['tris'][:, 0]], P[s['tris'][:, 1]], P[s['tris'][:, 2]]; wind = np.sign((np.cross(b - a, d - a) * s['nrm'][0][s['tris'][:, 0]]).sum())
    pos, nrm = [], []
    for f in range(len(s['pos'])):
        Q = s['pos'][f]; c = Q[loop].mean(0); g = sum(np.cross(Q[loop[i]] - c, Q[loop[(i + 1) % n]] - c) for i in range(n)); g = g / max(np.linalg.norm(g), 1e-9)
        out = g if g @ (c - Q.mean(0)) > 0 else -g
        if f == 0 and wind * (g @ out) < 0: T = T[:, ::-1]
        pos.append(np.vstack([Q, Q[loop], c])); nrm.append(np.vstack([s['nrm'][f], np.tile(out, (n + 1, 1))]))
    return dict(s, pos=np.array(pos), nrm=np.array(nrm), uv=np.vstack([s['uv'], np.tile(uv, (n + 1, 1))]), tris=np.vstack([s['tris'], T]))


def ball(s, at, r, uv, squash=1.0, around=12, down=7):
    P, N = [], []
    for j in range(down + 1):
        for i in range(around):
            t, p = np.pi * j / down, 2 * np.pi * i / around; n = np.array([np.sin(t) * np.cos(p), np.sin(t) * np.sin(p), np.cos(t)]); N.append(n); P.append(at + n * r * (1, 1, squash))
    T = []
    for j in range(down):
        for i in range(around):
            a, b = j * around + i, j * around + (i + 1) % around; T += [(a, a + around, b), (b, a + around, b + around)]
    T = np.array([t for t in T if np.linalg.norm(np.cross(P[t[1]] - P[t[0]], P[t[2]] - P[t[0]])) > 1e-6])
    a, b, d = (s['pos'][0][s['tris'][:, k]] for k in range(3)); wind = np.sign((np.cross(b - a, d - a) * s['nrm'][0][s['tris'][:, 0]]).sum())
    a, b, d = (np.array(P)[T[:, k]] for k in range(3))
    if wind * (np.cross(b - a, d - a) * np.array(N)[T[:, 0]]).sum() < 0: T = T[:, ::-1]
    return mesh.join([s, dict(uv=np.tile(uv, (len(P), 1)), tris=T, pos=np.array(P)[None], nrm=np.array(N)[None])], s['name'] + '_w')


def cloth(s, q, tex, around=12, down=7):
    """the ball (the last points of a forearm) in a piece of the skin: twice there and back round the wrist, so it has no seam"""
    n = len(s['pos'][0]) - around * (down + 1); q = (np.array(q, float) + .5) / [tex.shape[1], tex.shape[0]]; uv = s['uv'].copy()
    for j_ in range(down + 1):
        for i in range(around):
            t = abs(i % 6 - 3) / 3; v = .04 + .92 * j_ / down; uv[n + j_ * around + i] = (q[0] * (1 - t) + q[1] * t) * (1 - v) + (q[3] * (1 - t) + q[2] * t) * v
    return dict(s, uv=uv)


def lidcloth(s, q, size):
    """a hand's lid (its last points, all on one spot of the skin) laid flat on a piece of cloth instead; None when there is no such lid"""
    uv = s['uv'].copy(); same = np.abs(uv - uv[-1]).max(1) < 1e-4; n = len(uv) - 1 - int(np.where(~same)[0].max())
    if n < 6: return None
    P = s['pos'][0][-n:]; P = P - P.mean(0); a = np.linalg.svd(P, full_matrices=False)[2][:2]; t = P @ a.T; t = .06 + .88 * (t - t.min(0)) / np.maximum(np.ptp(t, axis=0), 1e-6); u, v = t[:, 1:2], t[:, :1]
    q = (np.array(q, float) + .5) / np.array(size); uv[-n:] = (q[0] * (1 - u) + q[1] * u) * (1 - v) + (q[3] * (1 - u) + q[2] * u) * v; return dict(s, uv=uv)


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument('body', nargs='*'); ap.add_argument('--all', action='store_true'); ap.add_argument('--repo'); ap.add_argument('--check', action='store_true'); a = ap.parse_args(); bad = 0
    for n in (sorted(f[:-5] for f in os.listdir(port.BODIES)) if a.all else a.body):
        c = port.load(n); top = port.root(c, a.repo); j = lambda p: os.path.join(top, p)
        img = lambda p: np.asarray(Image.open(j(p)).convert('RGB')); tex = img(c['skin']); todo = []
        def put(p, s, what): todo.append('%s: %s' % (os.path.basename(p), what)); (None if a.check else mesh.write(j(p), [s]))
        end, full = {}, {}
        for side in 'rl':
            p = '%s/hand_%s.md3' % (c['parts'], side); s = mesh.join(mesh.read(j(p)), 'hand_' + side); L = rims(s)
            full[side] = s
            if L:
                k = max(L, key=len); end[side] = (float(np.linalg.norm(s['pos'][0][k] - s['pos'][0][k].mean(0), axis=1).mean()), plain(s, k, tex)); s = lid(s, k, end[side][1][0]); put(p, s, 'closed')
            else:                                                       # closed already: its lid is its last fan
                k = s['tris'][-1].max(); q = s['pos'][0]; m = s['tris'][(s['tris'] == k).any(1)]; e = np.setdiff1d(m, [k]); end[side] = (float(np.linalg.norm(q[e] - q[k], axis=1).mean()), (s['uv'][k], None))
        t = open(j(c['consts'])).read(); l2 = [float(x) for x in re.findall(r'return ([\d.]+);', t[t.index('double ArmL2('):])[:2]]
        for i, side in enumerate('rl'):
            p = '%s/farm_%s.md3' % (c['parts'], side); s = mesh.join(mesh.read(j(p)), mesh.read(j(p))[0]['name'])
            if s['name'].endswith('_w'):
                w = cloth(s, c['ballcloth'], tex) if c.get('ballcloth') else s; Q = w['pos'][:, -BALL:]; at = (Q[0].min(0) + Q[0].max(0)) / 2; want = -l2[i] * (1 - c.get('ballback', 0))
                if np.abs(at[:2]).max() > .3 or np.ptp(np.linalg.norm(Q[0] - at, axis=1)) > .2: print('  %s: its last %d points are not the ball' % (p, BALL)); continue
                if abs(at[2] - want) > .05: q = w['pos'].copy(); q[:, -BALL:, 2] += want - at[2]; w = dict(w, pos=q)
                if np.abs(w['uv'] - s['uv']).max() > 1e-3 or w['pos'] is not s['pos']: put(p, w, 'the wrist seated for a sleeve that reaches')
                continue
            uv = end[side][1][0]
            if c.get('hands') and c.get('ball') != 'arm':             # the colour of the hand he is seen with, found on the body's own picture among the hand's spots
                f, o = next(iter(c['hands'].items())); q = mesh.join(mesh.read(j(f))); sk = img(o['skin']); r = rims(q); want = (plain(q, max(r, key=len), sk) if r else (0, sk[tuple(np.minimum((q['uv'][-1][::-1] % 1 * sk.shape[:2]).astype(int), np.array(sk.shape[:2]) - 1))]))[1]
                hu = full[side]['uv']; h, w = tex.shape[:2]; px = tex[np.minimum((hu[:, 1] % 1 * h).astype(int), h - 1), np.minimum((hu[:, 0] % 1 * w).astype(int), w - 1)].astype(float); uv = hu[int(np.argmin(np.linalg.norm(px - np.asarray(want, float), axis=1)))]
            if c.get('ball') == 'arm': k = min(rims(s), key=lambda l: s['pos'][0][l][:, 2].mean()); uv = plain(s, k, tex)[0]
            w = ball(s, np.array([0, 0, -l2[i] * (1 - c.get('ballback', 0))]), end[side][0] * c.get('ballsize', .93), uv); put(p, cloth(w, c['ballcloth'], tex) if c.get('ballcloth') else w, 'a wrist in the sleeve')
        # THE VIEW CULL'S SPHERES (consts.zs SPH) were measured before the ball: the one nearest the wrist grows until it holds it
        i0 = t.index('double SPH[] = {'); i1 = t.index('};', i0); rows = [r for r in t[i0:i1].split('\n')[1:] if r.strip()]; at = [int(x) for x in re.search(r'SPH_AT\[\] = \{([^}]*)\}', t)[1].split(',')]; grew = False
        for i, side in enumerate('rl'):
            P = mesh.join(mesh.read(j('%s/farm_%s.md3' % (c['parts'], side))))['pos'][0]; rg = range(at[5 + i], at[6 + i]); S = np.array([[float(x) for x in rows[k].strip().rstrip(',').split(',')] for k in rg])      # EPart: 5 and 6 the forearms
            d = np.linalg.norm(P[:, None] - S[None, :, :3], axis=2) - S[None, :, 3]; o = d.min(1) > .002
            if not o.any(): continue
            k = int(np.argmin(np.linalg.norm(S[:, :3] - P[o].mean(0), axis=1))); S[k, 3] = np.linalg.norm(P[o] - S[k, :3], axis=1).max() + .01; rows[rg[k]] = '\t\t' + ', '.join('%.3f' % x for x in S[k]) + ','; grew = True
        if grew:
            todo.append('consts.zs: the view cull knows the wrist')
            if not a.check: open(j(c['consts']), 'w', newline='\n').write(t[:i0] + 'double SPH[] = {\n' + '\n'.join(rows) + '\n\t' + t[i1:])
        for p, o in c.get('hands', {}).items():
            s = mesh.join(mesh.read(j(p)), mesh.read(j(p))[0]['name']); what = []; was = len(s['tris'])
            if was > o.get('tris', 1e9) * 1.15: s = mesh.thin(s, o['tris'], prune=False, uv=o.get('uv', .6), nrm=.3); what.append('%d -> %d triangles' % (was, len(s['tris'])))
            sk = img(o['skin'])
            for k in sorted(rims(s), key=len, reverse=True)[:1]: s = lid(s, k, plain(s, k, sk)[0]); what.append('closed')
            w = lidcloth(s, o['lidcloth'], sk.shape[1::-1]) if o.get('lidcloth') else None
            if w: s = w; what.append('its lid in his own cloth')
            if what: put(p, s, ', '.join(what))
        print('%-7s %s' % (n, ('TO DO: ' if a.check else '') + '; '.join(todo) if todo else 'nothing to do')); bad += bool(todo)
    return int(a.check and bad > 0)

if __name__ == '__main__': sys.exit(main())
