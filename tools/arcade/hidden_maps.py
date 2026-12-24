#!/usr/bin/env python3
"""TOOL ONLY. THE MAPS THAT ARE LOADED AND CANNOT BE REACHED (owner 2026-12-24 15:31: "doesn't detect maps").

    hidden_maps.py <out.pk3> <map file> <map file> ...        the files in his load order

Two mapsets that both have a MAP01 have one MAP01 between them: the engine takes the last one loaded, and no script can ask for the other. This puts every map that a later file hides
into one more pack, under a name of its own (A1M01: the first file's MAP01, B2... and so on), with what its own MAPINFO says of it: its name, music, sky, who opens what. Loaded AFTER the
files it was made from, which stay loaded: their textures, monsters and sounds are used from there. For his own machine: it holds other people's maps and goes in no repo."""
import os, re, struct, sys, zipfile
PART = {'THINGS', 'LINEDEFS', 'SIDEDEFS', 'VERTEXES', 'SEGS', 'SSECTORS', 'NODES', 'SECTORS', 'REJECT', 'BLOCKMAP', 'BEHAVIOR', 'SCRIPTS', 'LEAFS', 'LIGHTS', 'MACROS', 'GL_VERT', 'GL_SEGS', 'GL_SSECT', 'GL_NODES', 'GL_PVS'}
def lumps(p):
    w = open(p, 'rb').read(); n, o = struct.unpack('<ii', w[4:12]); L = []
    for i in range(n):
        a, s, m = struct.unpack('<ii8s', w[o + i * 16:o + i * 16 + 16]); L.append((m.split(b'\0')[0].decode('latin1').upper(), w[a:a + s]))
    return L
def maps(L):
    out = {}
    for i in range(len(L) - 1):
        nx = L[i + 1][0]
        if nx == 'TEXTMAP':
            j = i + 1
            while L[j][0] != 'ENDMAP': j += 1
            out[L[i][0]] = L[i + 1:j + 1]
        elif nx == 'THINGS':
            j = i + 1; seen = set()
            while j < len(L) and L[j][0] in PART and L[j][0] not in seen: seen.add(L[j][0]); j += 1
            out[L[i][0]] = L[i + 1:j]
    return out
def wad(name, parts):
    d = b''; e = b''
    for n, b in [(name, b'')] + parts: e += struct.pack('<ii8s', 12 + len(d), len(b), n.encode()); d += b
    return b'PWAD' + struct.pack('<ii', len(parts) + 1, 12 + len(d)) + d + e
def blocks(t):
    """MAPINFO's own words of each map: {name: (title, what stands between the braces)}"""
    t = re.sub(r'//[^\n]*|/\*.*?\*/', '', t, flags=re.S); out = {}
    for m in re.finditer(r'(?im)^\s*map\s+"?(\w+)"?\s*((?:lookup\s+)?"[^"]*"|lookup\s*,?\s*"[^"]*")?\s*\{(.*?)\n\s*\}', t, re.S): out[m[1].upper()] = (m[2] or '"%s"' % m[1], m[3])
    return out
def main(out, files):
    packs = [(f, lumps(f)) for f in files]; have = [maps(L) for _, L in packs]; info = []; made = {}; num = 1000
    for k, (f, L) in enumerate(packs):
        gone = sorted(m for m in have[k] if any(m in h for h in have[k + 1:]))
        if not gone: continue
        say = {}
        for n, d in L:
            if n in ('MAPINFO', 'ZMAPINFO'): say.update(blocks(d.decode('latin1')))
        new = {m: '%s%dM%s' % (chr(65 + k), 1, m[3:] if m.startswith('MAP') else '%02d' % (gone.index(m) + 1)) for m in gone}
        info.append('// %s: %d of its maps are hidden by a file loaded after it' % (os.path.basename(f), len(gone)))
        for m in gone:
            title, body = say.get(m, ('"%s"' % m, '')); num += 1; keep = []
            for l in body.split('\n'):
                s = l.strip()
                if not s or re.match(r'(?i)(cluster|levelnum|warptrans)\b', s): continue
                g = re.match(r'(?i)(next|secretnext)\s*=\s*"?(\w+)"?\s*$', s)
                if g: s = '%s = "%s"' % (g[1], new.get(g[2].upper(), g[2]))
                keep.append('\t' + s)
            info += ['map %s %s' % (new[m], title), '{', '\tlevelnum = %d' % num] + keep + ['}']; made['maps/%s.wad' % new[m]] = wad(new[m], have[k][m])
        print(os.path.basename(f), len(gone), 'hidden maps:', ', '.join('%s was %s %s' % (new[m], m, say.get(m, ('', ''))[0]) for m in gone))
    with zipfile.ZipFile(out, 'w', zipfile.ZIP_DEFLATED) as z:
        z.writestr('MAPINFO.txt', '// Written by tools/arcade/hidden_maps.py\n' + '\n'.join(info) + '\n')
        for n, d in made.items(): z.writestr(n, d)
    print(out, len(made), 'maps')
if __name__ == '__main__': main(sys.argv[1], sys.argv[2:])
