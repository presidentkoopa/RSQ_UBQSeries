# TOOL ONLY. RSQ Arcade Systems' map builder, in the way the Tutorial's map is built (tools/classroom/gen_classroom.py,
# whose rectangle-to-line code this is, made a class): every sector is an axis-aligned rectangle, later rectangles
# paint over earlier ones, the rectangles are laid on the grid of all their edges, and every grid edge between two
# different rectangles (or a rectangle and the void) becomes a line. UDMF, namespace zdoom; the engine builds the nodes.
import glob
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
        xs = sorted({r[k] for r in rects for k in ('x0', 'x1')})
        ys = sorted({r[k] for r in rects for k in ('y0', 'y1')})
        xi = {x: i for i, x in enumerate(xs)}
        yi = {y: i for i, y in enumerate(ys)}
        cell = [[-1] * (len(ys) - 1) for _ in range(len(xs) - 1)]
        for n, r in enumerate(rects):
            for i in range(xi[r['x0']], xi[r['x1']]):
                for j in range(yi[r['y0']], yi[r['y1']]):
                    cell[i][j] = -1 if r.get('void') else n
        live = sorted({c for col in cell for c in col if c >= 0})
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

        def sidedef(n, other):
            r = rects[n]
            if other < 0:
                extra = ''
                if r.get('wscale'):
                    extra = ' scalex_mid = %.3f; scaley_mid = %.3f;' % (r['wscale'], r['wscale'])
                if r.get('woff') is not None:
                    extra += ' offsetx = %d;' % r['woff']
                return 'sidedef { sector = %d; texturemiddle = "%s";%s }' % (sec[n], r['wall'], extra)
            o = rects[other]
            return 'sidedef { sector = %d; texturetop = "%s"; texturebottom = "%s"; }' % (sec[n], o.get('sidetop') or o['side'], o['side'])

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
                S.append(sidedef(a, b))
                props = 'v1 = %d; v2 = %d; sidefront = %d;' % (v(*p), v(*q), len(S) - 1)
                if b < 0:
                    props += ' blocking = true;'
                else:
                    S.append(sidedef(b, a))
                    props += ' sideback = %d; twosided = true;' % (len(S) - 1)
                L.append('linedef { %s }' % props)
        out = ['namespace = "zdoom";']
        out += ['vertex { x = %d.0; y = %d.0; }' % p for p in V]
        out += L + S
        for n in live:
            r = rects[n]
            out.append('sector { heightfloor = %d; heightceiling = %d; texturefloor = "%s"; textureceiling = "%s"; lightlevel = %d;%s%s }' % (
                r['floor'], r['ceil'], r['ftex'], r['ctex'], r['light'], (' id = %d;' % r['tag']) if r['tag'] else '',
                ((' lightcolor = %d;' % r['tint']) if r.get('tint') else '') + ((' special = %d;' % r['special']) if r.get('special') else '') + r.get('extra', '')))
        for t in self.things:
            out.append('thing { x = %d.0; y = %d.0; height = %d.0; angle = %d; type = %d;%s skill1 = true; skill2 = true; skill3 = true; skill4 = true; skill5 = true; single = true; coop = true; dm = true; }' % (
                t['x'], t['y'], t['z'], t['angle'], t['type'], ((' id = %d;' % t['tid']) if t['tid'] else '') +
                ((' arg0 = %d; arg1 = %d; arg2 = %d; arg3 = %d;' % t['args']) if t.get('args') else '')))
        return '\n'.join(out) + '\n', len(V), len(L), len(live)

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
