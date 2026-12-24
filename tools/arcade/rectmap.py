# TOOL ONLY. RSQ Arcade Systems' map builder, in the way the Tutorial's map is built (tools/classroom/gen_classroom.py,
# whose rectangle-to-line code this is, made a class): every sector is an axis-aligned rectangle, later rectangles
# paint over earlier ones, the rectangles are laid on the grid of all their edges, and every grid edge between two
# different rectangles (or a rectangle and the void) becomes a line. UDMF, namespace zdoom; the engine builds the nodes.
#
# AND PLAIN POLYGONS (2026-12-23, the arena: "make it half octoagon off the bar"): RectMap.P([(x, y) ...], as R). A polygon paints over nothing and lies on no
# rectangle: where one's edge runs along another's, or along a rectangle's outer edge, the two are cut at each other's corners and the pieces they share become
# two-sided lines; every other piece is a wall. check() finds what that cannot mend: lines twice in one place, lines that cross, a corner in the middle of a line.
import glob
import math
import os
import shutil
import struct

POINTLIGHT = 9800       # GZDoom's dynamic point light: arg0..2 the colour, arg3 its radius


class RectMap:
    def __init__(self, wall='OCONCA49', floor='0HEXAA01', ceil='0CONCD01', height=192, light=128):
        self.wall, self.floor, self.ceil, self.height, self.lightlevel = wall, floor, ceil, height, light
        self.rects, self.things, self.used = [], [], set()
        self.tint = None        # the light colour (0xRRGGBB) of the sectors made from now on, None plain

    def R(self, x0, y0, x1, y1, floor=0, ceil=None, ftex=None, ctex=None, light=None, tag=0, wall=None, side=None, **k):
        """A sector. extra: more UDMF for it, as text (a floor's panning). wall: its one-sided walls. side: what its step faces show from outside (default: its wall)."""
        ceil = self.height if ceil is None else ceil
        light = self.lightlevel if light is None else light
        wall = wall or self.wall
        d = dict(x0=x0, y0=y0, x1=x1, y1=y1, floor=floor, ceil=ceil, ftex=ftex or self.floor, ctex=ctex or self.ceil,
                 light=light, tag=tag, wall=wall, side=side or wall, tint=self.tint if light < 255 else None)
        d.update(k)
        self.rects.append(d)
        self.used.update([d['ftex'], d['ctex'], wall, d['side']])
        return d

    def P(self, pts, run=None, **k):
        """A sector with any corners, in order either way round, no holes; the keys are R's. run: {corner: how far along its wall}, so that a picture goes on unbroken round
        a curve. post: what is seen of it begins its picture anew at every face. pegtop: the pictures over a way through hang from the ceiling, not from its lintel."""
        pts = [(round(float(x), 3), round(float(y), 3)) for x, y in pts]
        if sum(a[0] * b[1] - b[0] * a[1] for a, b in zip(pts, pts[1:] + pts[:1])) > 0:
            pts.reverse()                   # with the clock: a line's front is on its right
        d = self.R(0, 0, 0, 0, **k)
        d['pts'] = [p for i, p in enumerate(pts) if p != pts[i - 1]]
        d['run'] = {(round(float(x), 3), round(float(y), 3)): u for (x, y), u in (run or {}).items()}
        return d

    def void(self, x0, y0, x1, y1):
        """Solid again: a pillar."""
        self.rects.append(dict(x0=x0, y0=y0, x1=x1, y1=y1, void=True))

    def T(self, x, y, kind, angle=0, z=0, tid=0, args=None):
        """A thing. z is the height over the floor it stands on."""
        self.things.append(dict(x=x, y=y, type=kind, tid=tid, angle=angle, z=z, args=args))

    def light(self, x, y, z, rgb, radius):
        self.T(x, y, POINTLIGHT, z=z, args=((rgb >> 16) & 255, (rgb >> 8) & 255, rgb & 255, radius))

    def strip(self, x0, y0, x1, y1, tex, lo=98, hi=114, base=0, room_wall=None, over=None):
        """A piece of a colour line: a shallow recess in a wall, lit full, its back the colour texture."""
        self.R(x0, y0, x1, y1, floor=base + lo, ceil=base + hi, light=255, wall=tex, side=room_wall or self.wall, sidetop=over)

    def udmf(self):
        rects = self.rects
        boxes = [r for r in rects if not r.get('pts')]
        xs = sorted({r[k] for r in boxes for k in ('x0', 'x1')})
        ys = sorted({r[k] for r in boxes for k in ('y0', 'y1')})
        xi = {x: i for i, x in enumerate(xs)}
        yi = {y: i for i, y in enumerate(ys)}
        cell = [[-1] * (len(ys) - 1) for _ in range(len(xs) - 1)]
        for n, r in enumerate(rects):
            if r.get('pts'):
                continue
            for i in range(xi[r['x0']], xi[r['x1']]):
                for j in range(yi[r['y0']], yi[r['y1']]):
                    cell[i][j] = -1 if r.get('void') else n
        live = sorted({c for col in cell for c in col if c >= 0} | {n for n, r in enumerate(rects) if r.get('pts')})
        sec = {n: i for i, n in enumerate(live)}

        def at(i, j):
            return cell[i][j] if 0 <= i < len(xs) - 1 and 0 <= j < len(ys) - 1 else -1

        segs = {}
        for i in range(len(xs) - 1):
            for j in range(len(ys) - 1):
                a = cell[i][j]
                if a < 0:
                    continue
                for (b, axis, fixed, lo, hi, d) in ((at(i - 1, j), 'x', xs[i], ys[j], ys[j + 1], 1),
                                                    (at(i + 1, j), 'x', xs[i + 1], ys[j], ys[j + 1], -1),
                                                    (at(i, j - 1), 'y', ys[j], xs[i], xs[i + 1], -1),
                                                    (at(i, j + 1), 'y', ys[j + 1], xs[i], xs[i + 1], 1)):
                    if b == a or (b >= 0 and max(a, b) != a):
                        continue        # the pair's line is written once, by the later rectangle
                    segs.setdefault((a, b, axis, fixed, d), []).append((lo, hi))
        V, L, S, vi = [], [], [], {}

        def v(x, y):
            if (x, y) not in vi:
                vi[(x, y)] = len(V)
                V.append((x, y))
            return vi[(x, y)]

        def sidedef(n, other, start=None):
            r = rects[n]
            along = ''
            if start is not None and not (other >= 0 and rects[other].get('post')):
                along = ' offsetx_top = %.3f; offsetx_mid = %.3f; offsetx_bottom = %.3f;' % (start, start, start)
            if other < 0:
                extra = ''
                if r.get('wscale'):
                    extra = ' scalex_mid = %.3f; scaley_mid = %.3f;' % (r['wscale'], r['wscale'])
                if r.get('woff') is not None:
                    extra += ' offsetx = %d;' % r['woff']
                extra += along
                return 'sidedef { sector = %d; texturemiddle = "%s";%s }' % (sec[n], r['wall'], extra)
            o = rects[other]
            return 'sidedef { sector = %d; texturetop = "%s"; texturebottom = "%s";%s }' % (sec[n], o.get('sidetop') or o['side'], o['side'], along)

        edges = []
        for (a, b, axis, fixed, d), runs in sorted(segs.items()):
            runs.sort()
            merged = [list(runs[0])]
            for lo, hi in runs[1:]:
                if lo == merged[-1][1]:
                    merged[-1][1] = hi
                else:
                    merged.append([lo, hi])
            for lo, hi in merged:
                # the front (a) is on the line's right: a west edge runs north, an east edge south, a south edge west
                if axis == 'x':
                    p, q = ((fixed, lo), (fixed, hi)) if d == 1 else ((fixed, hi), (fixed, lo))
                else:
                    p, q = ((hi, fixed), (lo, fixed)) if d == -1 else ((lo, fixed), (hi, fixed))
                edges.append((p, q, a, b))
        for n, r in enumerate(rects):
            for p, q in zip(r.get('pts', ()), r.get('pts', ())[1:] + r.get('pts', ())[:1]):
                edges.append((p, q, n, -1))
        self.lines = []

        def start(n, p, q):
            """how far along its wall sector n's own edge through p and q begins at p, None when it has none"""
            run = rects[n].get('run')
            if not run:
                return None
            for c, d in zip(rects[n]['pts'], rects[n]['pts'][1:] + rects[n]['pts'][:1]):
                if c not in run or d not in run or c == d:
                    continue
                l = math.dist(c, d)
                t = ((p[0] - c[0]) * (d[0] - c[0]) + (p[1] - c[1]) * (d[1] - c[1])) / l
                far = lambda e: abs((e[0] - c[0]) * (d[1] - c[1]) - (e[1] - c[1]) * (d[0] - c[0])) / l
                if -.01 <= t <= l and far(p) < .02 and far(q) < .02 and (q[0] - p[0]) * (d[0] - c[0]) + (q[1] - p[1]) * (d[1] - c[1]) > 0:
                    return (run[c] if run[d] > run[c] else -run[c]) + t
            return None
        for p, q, a, b in self.join(edges):
            S.append(sidedef(a, b, start(a, p, q)))
            props = 'v1 = %d; v2 = %d; sidefront = %d;' % (v(*p), v(*q), len(S) - 1)
            if b < 0:
                props += ' blocking = true;'
                if rects[a].get('mirror') and p[1] == q[1] == rects[a]['mirror']: props += ' special = 182;'        # (Line_Mirror: the engine's own)
                if rects[a].get('fore') and not rects[a].get('forced'):        # (it is the solid of a walk that is not drawn itself: Sector_Set3DFloor, solid, seen and shot through, alpha 0)
                    props += ' special = 160; arg0 = %d; arg1 = 49; arg2 = 1; arg3 = 0;' % rects[a]['fore']; rects[a]['forced'] = True
            else:
                S.append(sidedef(b, a, start(b, q, p)))
                props += ' sideback = %d; twosided = true;' % (len(S) - 1)
                if rects[a].get('glass') or rects[b].get('glass'): props += ' blockeverything = true; blocksight = true; blocksound = true;'      # (the arena's window)
                if bool(rects[a].get('pit')) != bool(rects[b].get('pit')): props += ' blocking = true; blockplayers = true; blockeverything = true;'          # (nobody walks off the edge)
                if bool(rects[a].get('fence')) != bool(rects[b].get('fence')): props += ' blocking = true; blockplayers = true;'          # (furniture: nobody walks through it, a hand or a shot does)
                if rects[a].get('pegtop') or rects[b].get('pegtop'): props += ' dontpegtop = true;'
            L.append('linedef { %s }' % props)
            self.lines.append((p, q, a, b))
        out = ['namespace = "zdoom";']
        out += ['vertex { x = %s; y = %s; }' % (float(x), float(y)) for x, y in V]
        for r in rects: r.pop('forced', None)
        out += L + S
        for n in live:
            r = rects[n]
            out.append('sector { heightfloor = %d; heightceiling = %d; texturefloor = "%s"; textureceiling = "%s"; lightlevel = %d;%s%s }' % (
                r['floor'], r['ceil'], r['ftex'], r['ctex'], r['light'], (' id = %d;' % r['tag']) if r['tag'] else '',
                ((' lightcolor = %d;' % r['tint']) if r.get('tint') else '') + ((' special = %d;' % r['special']) if r.get('special') else '') + r.get('extra', '')))
        for t in self.things:
            out.append('thing { x = %d.0; y = %d.0; height = %d.0; angle = %d; type = %d;%s skill1 = true; skill2 = true; skill3 = true; skill4 = true; skill5 = true; single = true; coop = true; dm = true; class1 = true; class2 = true; class3 = true; }' % (
                t['x'], t['y'], t['z'], t['angle'], t['type'], ((' id = %d;' % t['tid']) if t['tid'] else '') +
                ((' arg0 = %d; arg1 = %d; arg2 = %d; arg3 = %d;' % (tuple(t['args']) + (0, 0, 0, 0))[:4]) if t.get('args') else '')))
        return '\n'.join(out) + '\n', len(V), len(L), len(live)

    @staticmethod
    def join(edges):
        """The rectangles' lines and the polygons' edges, cut at each other's corners; two one-sided pieces back to back become one line."""
        whole = [e for e in edges if e[3] >= 0]
        single = [e for e in edges if e[3] < 0]
        corners = sorted({p for e in edges for p in e[:2]})
        cut = {}
        for p, q, a, _ in single:
            dx, dy = q[0] - p[0], q[1] - p[1]
            n = dx * dx + dy * dy
            on = []
            for c in corners:
                t = ((c[0] - p[0]) * dx + (c[1] - p[1]) * dy) / n
                if 0 < t < 1 and c != p and c != q and abs((c[0] - p[0]) * dy - (c[1] - p[1]) * dx) < 0.01 * n ** 0.5:
                    on.append((t, c))
            path = [p] + [c for _, c in sorted(on)] + [q]
            for u, w in zip(path, path[1:]):
                assert (u, w) not in cut, 'two sectors on one side of %s %s' % (u, w)
                cut[(u, w)] = a
        out = list(whole)
        for (u, w), a in cut.items():
            b = cut.get((w, u))
            if b is None:
                out.append((u, w, a, -1))
            elif a > b:
                out.append((u, w, a, b))
        return out

    def check(self):
        """What is wrong with the last udmf()'s lines, as a list of words; empty when nothing is."""
        bad, seen = [], set()
        for p, q, a, b in self.lines:
            k = (min(p, q), max(p, q))
            if k in seen:
                bad.append('twice: %s %s' % k)
            seen.add(k)
        slant = [l for l in self.lines if self.rects[l[2]].get('pts') or (l[3] >= 0 and self.rects[l[3]].get('pts'))]
        corners = {p for l in self.lines for p in l[:2]}
        side = lambda p, q, c: ((q[0] - p[0]) * (c[1] - p[1]) - (q[1] - p[1]) * (c[0] - p[0])) / (((q[0] - p[0]) ** 2 + (q[1] - p[1]) ** 2) ** 0.5)
        for p, q, _, _ in slant:
            x0, x1, y0, y1 = min(p[0], q[0]), max(p[0], q[0]), min(p[1], q[1]), max(p[1], q[1])
            for c in corners:
                if c != p and c != q and x0 - .01 <= c[0] <= x1 + .01 and y0 - .01 <= c[1] <= y1 + .01 and abs(side(p, q, c)) < 0.005:
                    bad.append('a corner %s on the line %s %s' % (c, p, q))
            for u, w, _, _ in self.lines:
                if max(u[0], w[0]) < x0 or min(u[0], w[0]) > x1 or max(u[1], w[1]) < y0 or min(u[1], w[1]) > y1:
                    continue
                if side(p, q, u) * side(p, q, w) < -1e-6 and side(u, w, p) * side(u, w, q) < -1e-6:
                    bad.append('cross: %s %s and %s %s' % (p, q, u, w))
        return bad

    def wad(self, name):
        text, nv, nl, ns = self.udmf()
        lumps = [(name, b''), ('TEXTMAP', text.encode()), ('ENDMAP', b'')]
        pos, d, data = 12, b'', b''
        for n, body in lumps:
            d += struct.pack('<ii8s', pos, len(body), n.encode())
            pos += len(body)
            data += body
        return b'PWAD' + struct.pack('<ii', len(lumps), 12 + len(data)) + data + d, (nv, nl, ns)

    def copy_textures(self, pack, mod, anims=()):
        """Copy the OTEX textures and flats the map names into <mod>/textures/otex and <mod>/flats/otex (names kept).
        anims: flats that are the first frame of an eight-frame liquid; all eight are copied."""
        names = set(self.used)
        for a in anims:
            if a in names:
                names.update('%s%02d' % (a[:-2], k) for k in range(1, 9))
        missing = []
        for name in sorted(names):
            if name.startswith('RQ') or name == '-' or name == 'F_SKY1':
                continue
            kind = 'flats' if name[0] == '0' else 'textures'
            dst = os.path.join(mod, kind, 'otex', name + '.png')
            if os.path.exists(dst):
                continue
            src = glob.glob(os.path.join(pack, '*', name + '.png')) if pack else []
            if src:
                os.makedirs(os.path.dirname(dst), exist_ok=True)
                shutil.copyfile(src[0], dst)
            else:
                missing.append(name)
        return missing
