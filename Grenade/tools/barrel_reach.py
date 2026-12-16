#!/usr/bin/env python3
"""barrel_reach.py -- how far each explosion's art reaches, for the room fit (explosions.zs RSQGN_RoomFit).
(Tool only; Grenade/tools/ never ships.)

    python3 -I Grenade/tools/barrel_reach.py        writes zscript/rsqgn/barrel_reach.zs

Reads the generated tables (zscript/rsqgn/barrel_data.zs, flip_data.zs) and every sprite frame they name (its PNG
size and grAb offset), and measures, per sequence at k = 1 (the art's own size before Barrel Explosion Size and the
chain's growth):
  W   the widest the art reaches sideways from the blast point, in map units: |x offset| + the frame's far edge from
      its grab point, times the track's x scale. A rolled layer (random, pop or right-angle roll, or a fixed roll)
      reaches its circumscribed radius instead, since any side of it can point sideways.
  TOP the highest it reaches above the blast's foot: z offset + the frame's top above its grab point, times y scale.
Floor and ceiling layers (+FLATSPRITE) and wall sheets lie flat and are left out. Tics where a layer is fainter than
ALPHA_MIN are left out too: a fading smoke tail poking into a wall reads as nothing, the fireball does.
Run it again whenever barrel_export.py or flip_export.py runs.
"""
import os, re, struct, sys

HERE = os.path.dirname(os.path.abspath(__file__))
GREN = os.path.dirname(HERE)
DATA = os.path.join(GREN, 'zscript', 'rsqgn', 'barrel_data.zs')
FLIP = os.path.join(GREN, 'zscript', 'rsqgn', 'flip_data.zs')
SPR_DIRS = [os.path.join(GREN, 'sprites', 'rsqgn', d) for d in ('barrel', 'blast', 'flip')]
OUT = os.path.join(GREN, 'zscript', 'rsqgn', 'barrel_reach.zs')
ALPHA_MIN = 0.25


def tables(path):
    """every `static const <type> NAME_T[] = { ... };` in a generated file -> {NAME: [values]}"""
    src = open(path, encoding='utf-8').read()
    out = {}
    for m in re.finditer(r'static const (\w+) (\w+)_T\[\]\s*=\s*\{(.*?)\}\s*;', src, re.S):
        typ, name, body = m.groups()
        if typ == 'String':
            out[name] = re.findall(r'"([^"]*)"', body)
        else:
            vals = [v.strip() for v in body.split(',') if v.strip()]
            out[name] = [float(v) if typ == 'double' else int(v, 0) for v in vals]
    return out


_png = {}


def frame(name):
    """(w, h, grab x, grab y) of a sprite lump, from its PNG; None when it is not a PNG we can read"""
    if name in _png:
        return _png[name]
    res = None
    for d in SPR_DIRS:
        p = os.path.join(d, name + '.png')
        if not os.path.isfile(p):
            continue
        b = open(p, 'rb').read()
        if b[:8] != b'\x89PNG\r\n\x1a\n':
            break
        w = h = gx = gy = None
        i = 8
        while i + 8 <= len(b):
            n, = struct.unpack('>I', b[i:i + 4])
            t = b[i + 4:i + 8]
            if t == b'IHDR':
                w, h = struct.unpack('>II', b[i + 8:i + 16])
            elif t == b'grAb':
                gx, gy = struct.unpack('>ii', b[i + 8:i + 16])
            elif t == b'IEND':
                break
            i += 12 + n
        if w is not None:
            # no grAb: the engine centres x and puts the origin at the bottom (a sprite's default offsets)
            res = (w, h, w // 2 if gx is None else gx, h if gy is None else gy)
        break
    _png[name] = res
    return res


def lump(spr4, frm):
    return spr4 + chr(ord('A') + frm) + '0'


def barrels(t):
    seqs = len(t['Q_L0'])
    rows = []
    for s in range(seqs):
        l0, ln = t['Q_L0'][s], t['Q_LN'][s]
        W = TOP = 0.0
        for i in range(l0, l0 + ln):
            if t['L_FLAT'][i] != 0:
                continue                                 # floor/ceiling/wall: lies flat
            rolled = t['L_RMODE'][i] != 0 or t['L_ROLL'][i] != 0
            o, n = t['L_TOFS'][i], t['L_TLEN'][i]
            for k in range(o, o + n):
                sp = t['T_SPR'][k]
                if sp < 0 or t['T_A'][k] * 0.001 < ALPHA_MIN:
                    continue
                f = frame(lump(t['SPR'][sp], t['T_FRM'][k]))
                if not f:
                    continue
                w, h, gx, gy = f
                sx, sy = t['T_SX'][k] * 0.001, t['T_SY'][k] * 0.001
                x, z = abs(t['T_X'][k] * 0.01), t['T_Z'][k] * 0.01
                if rolled:
                    r = max(((max(gx, w - gx) * sx) ** 2 + (max(gy, h - gy) * sy) ** 2) ** 0.5, 0)
                    W = max(W, x + r)
                    TOP = max(TOP, z + r)
                else:
                    W = max(W, x + max(gx, w - gx) * sx)
                    TOP = max(TOP, z + gy * sy)
        rows.append((W, TOP))
    return rows


def flips(t):
    rows = []
    for q in range(len(t['Frames'])):
        sc = t['Scale'][q]
        a, c = t['NameFirst'][q], t['NameCount'][q]
        W = TOP = 0.0
        for fi in range(t['Frames'][q]):
            ni = fi // 26
            if ni >= c:
                break
            f = frame(lump(t['NameAt'][a + ni], fi % 26))
            if not f:
                continue
            w, h, gx, gy = f
            W = max(W, max(gx, w - gx) * sc)
            TOP = max(TOP, gy * sc)
        rows.append((W, TOP))
    return rows


def flip_tables(path):
    """flip_data.zs keeps its tables on one line each: `static clearscope T Name(int i) { static const T Name_T[] = {..}; ...`"""
    return tables(path)


def main():
    t = tables(DATA)
    need = ['Q_L0', 'Q_LN', 'L_FLAT', 'L_RMODE', 'L_ROLL', 'L_TOFS', 'L_TLEN', 'T_SPR', 'T_FRM', 'T_SX', 'T_SY',
            'T_A', 'T_X', 'T_Z', 'SPR']
    miss = [n for n in need if n not in t]
    if miss:
        sys.exit('barrel_data.zs: tables not found: %s' % ', '.join(miss))
    b = barrels(t)
    f = flips(flip_tables(FLIP))
    if any(w <= 0 for w, _ in b[:6]) or any(w <= 0 for w, _ in f):
        sys.exit('a sequence measured 0 wide: a sprite folder was not found')

    def arr(vals):
        return ', '.join('%.1f' % v for v in vals)

    zs = """// GENERATED by Grenade/tools/barrel_reach.py from barrel_data.zs, flip_data.zs and the sprites they name; do not edit.
// How far each explosion's art reaches at k = 1, in map units (explosions.zs RSQGN_RoomFit): W sideways from the blast
// point, TOP up from its foot. Barrel sequences in barrel_data.zs order, flipbooks in flip_data.zs order.
class RSQGN_Reach
{
	static clearscope double W(int i) { static const double W_T[] = { %s }; return W_T[i]; }
	static clearscope double TOP(int i) { static const double TOP_T[] = { %s }; return TOP_T[i]; }
	static clearscope double FlipW(int i) { static const double FlipW_T[] = { %s }; return FlipW_T[i]; }
	static clearscope double FlipTOP(int i) { static const double FlipTOP_T[] = { %s }; return FlipTOP_T[i]; }
}
""" % (arr(w for w, _ in b), arr(h for _, h in b), arr(w for w, _ in f), arr(h for _, h in f))
    with open(OUT, 'w', encoding='utf-8', newline='\n') as fh:
        fh.write(zs)
    names = ['#5 Snap', '#6 Heavy', '#7 Pillar', '#8 Groundbreaker', '#9 Slag Column', '#10 Neon Crescent',
             'Grenade Floor', 'Grenade Air', 'Grenade Skeet', 'Ceiling', 'Sky', 'Water Barrel', 'Water Grenade',
             'Wall Run', 'Nukage', 'Lava', 'Blood', 'Crowd Gib']
    for n, (w, h) in zip(names, b):
        print('%-18s W %6.1f  TOP %6.1f' % (n, w, h))
    for n, (w, h) in zip(['Rocket Floor', 'Rocket Air', 'Mega', 'Mushroom'], f):
        print('%-18s W %6.1f  TOP %6.1f' % (n, w, h))
    print('wrote', OUT)


if __name__ == '__main__':
    main()
