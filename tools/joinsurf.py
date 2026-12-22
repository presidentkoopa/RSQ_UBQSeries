#!/usr/bin/env python3
"""joinsurf.py -- join a model's surfaces that always wear the same skin (2026-12-22).

    python3 tools/joinsurf.py <mod folder> [...]          rewrite the .md3 files and the SurfaceSkin lines that name them
    python3 tools/joinsurf.py --check <mod folder> [...]  change nothing; exit 1 if something could still be joined
    python3 tools/joinsurf.py --list <mod folder> [...]   change nothing; print every model with its surfaces and draws

WHY (design/ENGINE_COST_RULEBOOK.md section 6; EngineSurvey: models_md3.cpp:353-379): QuestZDoom draws every surface of a
model with a call of its own, once for each eye, and nothing is batched. On his PC, in a fight, drawing is 88% of the
processor's time and models and voxels are 23% of it; all scripts together are 11%. The ShieldSaw's saw was 17 surfaces in
one skin: 17 calls an eye where 1 does.

WHAT IS JOINED: surfaces that stand NEXT TO EACH OTHER in the file and wear the same skin in EVERY MODELDEF block that
names the file (its SurfaceSkin line, else the block's Skin line, else the name written in the file). The joined surface
holds the same triangles in the same order, so the engine draws the same triangles in the same order with the same skin:
the picture cannot differ. That is proven for every file written, before it is written: the triangles of old and new
are laid out in drawing order, every frame, and compared number by number (Soup()).

WHAT IS LEFT ALONE: a file no MODELDEF of its own mod names (a script may dress it by surface number); surfaces apart
from each other (joining those would change the drawing order); files that are not MD3.
It prints every other place in the repo that names a changed file: look there for a surface number before you commit.
"""
import os, re, struct, sys

HUB = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SKIPDIR = re.compile(r'(^|/)(tools|docs|test|lab|design|original|rigtest|\.git)(/|$)')


def read_md3(p):
    d = open(p, 'rb').read()
    if d[:4] != b'IDP3':
        return None
    nf, nt, ns, nsk, of, ot, osf, oe = struct.unpack_from('<8i', d, 76)
    if not (108 <= of <= osf and ot <= osf and osf <= len(d)):
        return None
    surfs, o = [], osf
    for _ in range(ns):
        if d[o:o + 4] != b'IDP3':
            return None
        name = d[o + 4:o + 68]
        flags, snf, nsh, nv, ntri, otri, osh, ost, oxyz, oend = struct.unpack_from('<10i', d, o + 68)
        s = dict(name=name, flags=flags, nf=snf, nv=nv,
                 shaders=[d[o + osh + 68 * k:o + osh + 68 * k + 68] for k in range(nsh)],
                 tris=list(struct.unpack_from('<%di' % (3 * ntri), d, o + otri)),
                 st=d[o + ost:o + ost + 8 * nv],
                 xyz=[d[o + oxyz + 8 * nv * f:o + oxyz + 8 * nv * (f + 1)] for f in range(snf)])
        surfs.append(s)
        o += oend
    return dict(head=d[:108], mid=d[108:osf], surfs=surfs)


def write_md3(m):
    out = []
    for s in m['surfs']:
        nsh, nv, ntri = len(s['shaders']), s['nv'], len(s['tris']) // 3
        osh = 108
        otri = osh + 68 * nsh
        ost = otri + 12 * ntri
        oxyz = ost + 8 * nv
        oend = oxyz + 8 * nv * s['nf']
        out.append(b'IDP3' + s['name'] + struct.pack('<10i', s['flags'], s['nf'], nsh, nv, ntri, otri, osh, ost, oxyz, oend)
                   + b''.join(s['shaders']) + struct.pack('<%di' % len(s['tris']), *s['tris']) + s['st'] + b''.join(s['xyz']))
    body = b''.join(out)
    h = bytearray(m['head'])
    osf = 108 + len(m['mid'])
    struct.pack_into('<i', h, 84, len(m['surfs']))         # numSurfaces
    struct.pack_into('<i', h, 100, osf)                    # ofsSurfaces
    struct.pack_into('<i', h, 104, osf + len(body))        # ofsEnd
    return bytes(h) + m['mid'] + body


def soup(m, groups=None):
    """every triangle in drawing order, every frame: the corners' place, normal and skin point, as the file holds them"""
    out = []
    for s in m['surfs']:
        for f in range(s['nf']):
            x = s['xyz'][f]
            row = []
            for i in s['tris']:
                row.append(x[8 * i:8 * i + 8] + s['st'][8 * i:8 * i + 8])
            out.append((f, b''.join(row)))
    return out


def soup_joined(m, runs):
    """the old file's triangles as the joined file must hold them: each run's surfaces one after the other, frame by frame"""
    out = []
    for run in runs:
        nf = m['surfs'][run[0]]['nf']
        for f in range(nf):
            row = []
            for si in run:
                s = m['surfs'][si]
                x = s['xyz'][f]
                for i in s['tris']:
                    row.append(x[8 * i:8 * i + 8] + s['st'][8 * i:8 * i + 8])
            out.append((f, b''.join(row)))
    return out


def join(m, runs):
    new = []
    for run in runs:
        a = m['surfs'][run[0]]
        s = dict(name=a['name'], flags=a['flags'], nf=a['nf'], shaders=a['shaders'], nv=0, tris=[], st=b'', xyz=[b''] * a['nf'])
        for si in run:
            b = m['surfs'][si]
            s['tris'] += [i + s['nv'] for i in b['tris']]
            s['st'] += b['st']
            s['xyz'] = [s['xyz'][f] + b['xyz'][f] for f in range(a['nf'])]
            s['nv'] += b['nv']
        new.append(s)
    return dict(head=m['head'], mid=m['mid'], surfs=new)


STMT = re.compile(r'\b(Path|Model|Skin|SurfaceSkin)\b\s+([^\n]*)', re.I)


def strip_comment(line):
    i = line.find('//')
    return line if i < 0 else line[:i]


def parse_modeldefs(mod):
    """-> uses: {(path, file): [ {surface: skin key} per block that names it, 'all': key or None ]}, and the lines to rewrite"""
    files = sorted(f for f in os.listdir(mod) if f.upper().startswith('MODELDEF') and os.path.isfile(os.path.join(mod, f)))
    uses, sslines = {}, []
    for fn in files:
        p = os.path.join(mod, fn)
        lines = open(p, encoding='latin-1', newline='').read().split('\n')
        depth, path, blk, bid = 0, '', None, 0
        for ln, raw in enumerate(lines):
            line = strip_comment(raw)
            if depth == 0:
                if '{' in line:
                    depth, path, bid = 1, '', bid + 1
                    blk = dict(models={}, skins={}, ss={})
                    line = line[line.index('{') + 1:]
                else:
                    continue
            for mt in re.finditer(r'\b(Path|Model|Skin|SurfaceSkin)\s+((?:"[^"]*"|\S+)(?:\s+(?:"[^"]*"|\S+)){0,2})', line, re.I):
                kw = mt.group(1).lower()
                a = re.findall(r'"[^"]*"|\S+', mt.group(2))
                a = [x.strip('"') for x in a]
                if kw == 'path' and a:
                    path = a[0].replace('\\', '/').strip('/').lower()
                elif kw == 'model' and len(a) >= 2 and a[0].isdigit():
                    blk['models'][int(a[0])] = (path, a[1].lower())
                elif kw == 'skin' and len(a) >= 2 and a[0].isdigit():
                    blk['skins'][int(a[0])] = (path, a[1].lower())
                elif kw == 'surfaceskin' and len(a) >= 3 and a[0].isdigit() and a[1].isdigit():
                    blk['ss'][(int(a[0]), int(a[1]))] = (path, a[2].lower())
                    sslines.append((p, ln, int(a[0]), int(a[1]), a[2], blk, bid))
            if '}' in line:
                depth = 0
                for mi, key in blk['models'].items():
                    uses.setdefault(key, []).append((blk, mi))
    return uses, sslines


def runs_for(m, key, uses):
    n = len(m['surfs'])
    def kof(si):
        k = []
        for blk, mi in uses:
            if (mi, si) in blk['ss']:
                k.append(('ss',) + blk['ss'][(mi, si)])
            elif mi in blk['skins']:
                k.append(('skin',) + blk['skins'][mi])
            else:
                sh = m['surfs'][si]['shaders']
                k.append(('file', sh[0][:64].split(b'\0')[0].lower() if sh else b''))
        return (m['surfs'][si]['nf'], m['surfs'][si]['flags'], tuple(k))
    runs = [[0]] if n else []
    for si in range(1, n):
        if kof(si) == kof(runs[-1][0]):
            runs[-1].append(si)
        else:
            runs.append([si])
    return runs


def named_elsewhere(mod, fname):
    hits = []
    for dp, dn, fs in os.walk(HUB):
        rel = os.path.relpath(dp, HUB).replace(os.sep, '/')
        if SKIPDIR.search(rel) or rel.startswith('pk3') or rel.startswith('weaponsets'):
            dn[:] = []
            continue
        for f in fs:
            if not (f.upper().startswith('MODELDEF') or f.lower().endswith(('.zs', '.zsc', '.txt', '.zc'))):
                continue
            p = os.path.join(dp, f)
            if os.path.dirname(p) == os.path.abspath(mod) and f.upper().startswith('MODELDEF'):
                continue
            try:
                t = open(p, encoding='latin-1').read()
            except OSError:
                continue
            if fname.lower() in t.lower():
                hits.append(os.path.relpath(p, HUB))
    return hits


def main():
    args = sys.argv[1:]
    check = '--check' in args
    lst = '--list' in args
    mods = [a for a in args if not a.startswith('--')]
    todo = 0
    for mod in mods:
        mod = mod.rstrip('/')
        uses, sslines = parse_modeldefs(mod)
        before = after = 0
        remap = {}                                           # (path, file) -> {old surface: new surface}
        for key in sorted(uses):
            path, fname = key
            if not fname.endswith('.md3'):
                continue
            p = None
            d = os.path.join(mod, path)
            if os.path.isdir(d):
                for f in os.listdir(d):
                    if f.lower() == fname:
                        p = os.path.join(d, f)
            if not p:
                continue
            m = read_md3(p)
            if not m or not m['surfs']:
                continue
            runs = runs_for(m, key, uses[key])
            n, k = len(m['surfs']), len(runs)
            before += n
            after += k
            if lst:
                print('%-58s %2d surfaces -> %2d   (named in %d blocks)' % (p, n, k, len(uses[key])))
            if k == n:
                continue
            todo += 1
            if check or lst:
                if check:
                    print('could be joined: %s  %d -> %d surfaces' % (p, n, k))
                continue
            j = join(m, runs)
            data = write_md3(j)
            tmp = p + '.joinsurf.tmp'
            open(tmp, 'wb').write(data)
            back = read_md3(tmp)
            if back is None or soup(back) != soup_joined(m, runs):
                os.remove(tmp)
                sys.exit('NOT WRITTEN, the joined file does not hold the same triangles: ' + p)
            os.replace(tmp, p)
            remap[key] = {si: ri for ri, run in enumerate(runs) for si in run}
            print('joined %s: %d -> %d surfaces, %d triangles, every frame the same' % (p, n, k, sum(len(s['tris']) for s in j['surfs']) // 3))
            other = named_elsewhere(mod, os.path.basename(p))
            if other:
                print('   also named in: ' + ', '.join(other))
        # the SurfaceSkin lines of the changed files: new surface numbers, one line a surface
        if remap:
            byfile = {}
            for p, ln, mi, si, skin, blk, bid in sslines:
                key = blk['models'].get(mi)
                if key in remap:
                    byfile.setdefault(p, []).append((ln, mi, si, remap[key][si] if si in remap[key] else None, bid))
            for p, rows in byfile.items():
                lines = open(p, encoding='latin-1', newline='').read().split('\n')
                seen, drop = set(), []
                for ln, mi, si, new, bid in rows:
                    if new is None:
                        continue
                    if (bid, mi, new) in seen:
                        drop.append(ln)
                        continue
                    seen.add((bid, mi, new))
                    lines[ln] = re.sub(r'(\bSurfaceSkin\s+%d\s+)%d\b' % (mi, si), lambda q: q.group(1) + str(new), lines[ln], count=1, flags=re.I)
                for ln in sorted(drop, reverse=True):
                    if re.fullmatch(r'\s*SurfaceSkin\s+\d+\s+\d+\s+"[^"]*"\s*\r?', lines[ln], re.I):
                        del lines[ln]
                    else:
                        sys.exit('a SurfaceSkin line shares its line with something else, change it by hand: %s:%d' % (p, ln + 1))
                open(p, 'w', encoding='latin-1', newline='').write('\n'.join(lines))
                print('   %s: %d SurfaceSkin lines renumbered, %d dropped' % (p, len(rows) - len(drop), len(drop)))
        if before:
            print('%s: %d surfaces drawn by its MODELDEF models, %d %s' % (mod, before, after, 'possible' if (check or lst) else 'now'))
    if check and todo:
        sys.exit(1)


if __name__ == '__main__':
    main()
