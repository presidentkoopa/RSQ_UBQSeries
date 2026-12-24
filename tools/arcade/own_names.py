#!/usr/bin/env python3
"""TOOL ONLY. A NAME OF ITS OWN FOR EVERY MAP HE HAS (owner 2026-12-24 16:01: "you said the scanner could load multiple mapsets, THAT WAS THE WHOLE POINT OF THIS").

    own_names.py <out.pk3> <engine's wadsrc/static> <doom2.wad> <map file> <map file> ...        every mapset he owns, once, in any order

QuestZDoom opens a map by name and takes the last MAP01 loaded: two mapsets have one MAP01 between them and no script can ask for the other. This writes ONE pack with a copy of every
such map under a name of its own (VAL01 is Valiant's MAP01), its MAPINFO words with it, and RSQ_MAPS.txt, which says what file each came from. The mapsets themselves are not touched and
are loaded as ever, whichever and in whatever order: their pictures, monsters and sounds are used from there. zscript/rsqas/names.zs shows only the maps whose own file is loaded, and
leaves out the MAP01 that a copy stands for. Holds other people's maps: for his own machine, in no repo."""
import csv, glob, os, re, struct, sys, zipfile
PART = {'THINGS', 'LINEDEFS', 'SIDEDEFS', 'VERTEXES', 'SEGS', 'SSECTORS', 'NODES', 'SECTORS', 'REJECT', 'BLOCKMAP', 'BEHAVIOR', 'SCRIPTS', 'LEAFS', 'LIGHTS', 'MACROS'}
SHARED = re.compile(r'(MAP\d+|E\dM\d+)$')
TOP = {'map', 'defaultmap', 'adddefaultmap', 'gamedefaults', 'cluster', 'clusterdef', 'episode', 'clearepisodes', 'skill', 'clearskills', 'gameinfo', 'intermission', 'doomednums', 'spawnnums',
       'conversationids', 'damagetype', 'automap', 'automap_overlay', 'include', 'end'}
# what he calls them -> the letters of its maps; the rest get letters from their file's name
CALLED = [('Valiant', 'VAL'), ('Unfamiliar', 'UNF'), ('RAMP2022', 'RMP'), ('RAMP2023', 'RM3'), ('ThresholdOfPainII', 'TP2'), ('ThresholdOfPain_', 'TP1'), ('UltimateDoom2', 'UD2'), ('AncientAliens', 'ANC'), ('AlienVendetta', 'AVD'),
          ('Back_to_Saturn_Ch_One', 'BS1'), ('Back_to_Saturn_Ch_Two', 'BS2'), ('Eviternity II', 'EV2'), ('Eviternity', 'EV1'), ('Sunder', 'SUN'), ('sunlust', 'LUS'), ('DMAX', 'DMX'), ('Summer', 'SOS'), ('TNT_Rev', 'TNR')]

def lumps(w):
    n, o = struct.unpack('<ii', w[4:12]); L = []
    for i in range(n):
        a, s, m = struct.unpack('<ii8s', w[o + i * 16:o + i * 16 + 16]); L.append((m.split(b'\0')[0].decode('latin1').upper(), a, s))
    return L
def wad(name, parts):
    d = b''.join(b for _, b in parts); e = struct.pack('<ii8s', 12, 0, name.encode()); at = 12
    for n, b in parts: e += struct.pack('<ii8s', at, len(b), n.encode()); at += len(b)
    return b'PWAD' + struct.pack('<ii', len(parts) + 1, at) + d + e
def fromwad(w, maps, text):
    L = lumps(w); cut = lambda q: w[q[1]:q[1] + q[2]]
    for i, (n, a, s) in enumerate(L):
        nx = L[i + 1][0] if i + 1 < len(L) else ''
        if nx in ('TEXTMAP', 'THINGS') and n not in PART and n not in ('ENDMAP', 'ZNODES', 'TEXTMAP') and (nx == 'THINGS' or any(q[0] == 'ENDMAP' for q in L[i:i + 12])):
            j = i + 1; seen = set()
            if nx == 'TEXTMAP':
                while L[j][0] != 'ENDMAP': j += 1
                j += 1
            else:
                while j < len(L) and L[j][0] in PART and L[j][0] not in seen: seen.add(L[j][0]); j += 1
            maps[n] = wad(n, [(L[k][0], cut(L[k])) for k in range(i + 1, j) if L[k][0] != 'SCRIPTS'])
        elif n in ('TEXTURE1', 'TEXTURE2'):
            d = cut((n, a, s)); k = struct.unpack('<i', d[:4])[0]; text.setdefault('WALLS', []).extend(d[o:o + 8].split(b'\0')[0].decode('latin1').upper() for o in struct.unpack('<%di' % k, d[4:4 + 4 * k]))
        elif n in ('MAPINFO', 'ZMAPINFO', 'LANGUAGE', 'DEHACKED'): text.setdefault(n, []).append(cut((n, a, s)).decode('latin1'))
def read(p):
    maps, text, inner, inc = {}, {}, [], {}
    if open(p, 'rb').read(2) != b'PK': fromwad(open(p, 'rb').read(), maps, text); return maps, text, inner, inc
    z = zipfile.ZipFile(p); root = os.path.commonpath([os.path.dirname(q) for q in z.namelist() if q[-1] != '/'])      # (one folder round everything does not count, as in the engine)
    for i in sorted(z.infolist(), key=lambda i: i.filename.lower()):
        n = i.filename; b = os.path.basename(n).rsplit('.', 1)[0].upper()
        if n.lower().endswith('.wad'):
            w = z.read(i)
            if w[:4] not in (b'PWAD', b'IWAD'): continue
            if n.lower().startswith((root + '/maps/').lstrip('/').lower()): maps[b] = w
            elif os.path.dirname(n) == root:
                had = len(maps); fromwad(w, maps, text)
                if len(maps) > had or any(q[0] == 'THINGS' for q in lumps(w)): inner.append(os.path.basename(n).rsplit('.', 1)[0])
        elif '/' not in n and b in ('MAPINFO', 'ZMAPINFO', 'LANGUAGE', 'DEHACKED'): text.setdefault(b, []).append(z.read(i).decode('latin1'))
        elif re.search(r'(?i)(mapinfo|\.txt$)', n) and i.file_size < 2e6: inc[n.lower()] = z.read(i).decode('latin1')
    return maps, text, inner, inc

def tokens(t):
    t = re.sub(r'"(?:\\.|[^"\\\n])*"|//[^\n]*|/\*.*?\*/|(?m:^\s*;[^\n]*)', lambda m: m[0] if m[0][0] == '"' else ' ', t, flags=re.S); out = []
    for k, l in enumerate(t.split('\n')): out += [(x, k) for x in re.findall(r'"(?:\\.|[^"\\])*"|[{}=,]|[^\s{}=,"]+', l)]
    return out
def mapinfo(t, inc, D, M):
    """every map's words, both the old way of writing MAPINFO and the new: M[name] = (title, [(key, [values] or raw text)])"""
    T = tokens(t); i = 0; un = lambda x: x.strip('"')
    def body(i):
        rows = []
        if i < len(T) and T[i][0] == '{':
            i += 1
            while i < len(T) and T[i][0] != '}':
                key, line = T[i]; i += 1; val = []; deep = 0
                while i < len(T) and (deep or (T[i][1] == line and T[i][0] != '}') or T[i][0] in '={' and not val or T[i - 1][0] in '=,'):
                    deep += (T[i][0] == '{') - (T[i][0] == '}'); val.append(T[i][0]); i += 1
                rows.append((key, val))
            return i + 1, rows
        while i < len(T) and un(T[i][0]).lower() not in TOP:            # the old way: a key and its values on one line, no braces ("cluster N" inside a map is its key, below)
            key, line = T[i]; i += 1; val = []
            while i < len(T) and T[i][1] == line: val.append(T[i][0]); i += 1
            rows.append((key, val))
        return i, rows
    while i < len(T):
        w, line = T[i]; k = un(w).lower(); i += 1
        if k == 'include' and i < len(T): mapinfo(inc.get(un(T[i][0]).lower(), ''), inc, D, M); i += 1
        elif k in ('defaultmap', 'adddefaultmap', 'gamedefaults'):
            i, r = body(i)
            while i + 1 < len(T) and T[i][0].lower() == 'cluster' and T[i + 1][1] == T[i][1] and not (i + 2 < len(T) and T[i + 2][0] == '{'): i, q = body(i + 2); r += q
            D[:] = (D if k == 'adddefaultmap' else []) + r
        elif k == 'map' and i < len(T):
            n = un(T[i][0]).upper(); i += 1; ti = ''
            if n.isdigit(): n = 'MAP%02d' % int(n)
            while i < len(T) and T[i][1] == line and T[i][0] != '{':
                if T[i][0].lower() == 'lookup': ti = '$'
                elif T[i][0] != ',': ti += un(T[i][0])
                i += 1
            i, r = body(i)
            # an old map's own "cluster 5" looks like the start of a cluster: it is one only with a brace, or words of a cluster's after it
            while i + 1 < len(T) and T[i][0].lower() == 'cluster' and T[i + 1][1] == T[i][1] and not (i + 2 < len(T) and (T[i + 2][0] == '{' or T[i + 2][0].lower() in ('entertext', 'exittext', 'flat', 'music', 'pic', 'hub'))):
                i, q = body(i + 2); r += q
            M[n] = (ti, D + r)
        else:
            i, _ = body(i)
    return M
def strings(text, stock):
    S = {}
    for t in text.get('LANGUAGE', []):
        for m in re.finditer(r'(?m)^\s*(\w+)\s*=\s*"((?:\\.|[^"\\])*)"', t): S[m[1].upper()] = m[2]
    back = {v.lower(): k for k, v in stock.items() if re.match(r'(HUSTR|THUSTR|PHUSTR)_', k)}
    for t in text.get('DEHACKED', []):
        for m in re.finditer(r'(?mi)^\s*(T?P?HUSTR_\w+)\s*=\s*([^\r\n]+)', t): S[m[1].upper()] = m[2].strip().strip('"')
        t = t.replace('\r\n', '\n')
        for m in re.finditer(r'(?m)^Text (\d+) (\d+)\s*\n', t):
            a = t[m.end():m.end() + int(m[1])]; b = t[m.end() + int(m[1]):m.end() + int(m[1]) + int(m[2])]
            if a.lower() in back: S[back[a.lower()]] = b
    return S

def walls(w):
    T = set()
    for n, a, s in lumps(w):
        if n == 'SIDEDEFS':
            for j in range(a, a + s - 29, 30): T |= {w[j + x:j + x + 8].split(b'\0')[0].decode('latin1').upper() for x in (4, 12, 20)}
    return T - {'-', ''}
def main(out, src, iwad, files):
    text = {}; fromwad(open(iwad, 'rb').read(), {}, text); doom2 = set(text['WALLS'])
    stock = {}
    for r in csv.reader(open(src + '/language.csv', encoding='utf8')):
        if len(r) > 1 and r[1] and r[1] != 'Identifier': stock.setdefault(r[1].upper(), r[0])
    for f in ('language.def', 'language.0'):
        for m in re.finditer(r'(?m)^\s*(\w+)\s*=\s*"((?:\\.|[^"\\])*)"', open(src + '/' + f, encoding='latin1').read()): stock.setdefault(m[1].upper(), m[2])
    game = {}
    for f in ('ultdoom', 'doom2'):
        inc = {('mapinfo/' + os.path.basename(p)): open(p, encoding='latin1').read() for p in glob.glob(src + '/mapinfo/*.txt')}
        for k, v in mapinfo(inc['mapinfo/%s.txt' % f], inc, [], {}).items(): game.setdefault(k, v)
    sets = []; size = set()
    for p in files:
        key = (os.path.getsize(p), open(p, 'rb').read(200000))
        if key in size: continue
        size.add(key); maps, text, inner, inc = read(p); sets.append((os.path.basename(p), maps, text, inner, inc))
    taken = {n for _, m, *_ in sets for n in m}; used = set(); info = []; rows = []; num = 2000; total = raw = 0; many = 0; z = None
    def close():
        z.writestr('MAPINFO.txt', '// Written by tools/arcade/own_names.py: every map under a name of its own\n' + '\n'.join(info) + '\n')
        z.writestr('RSQ_MAPS.txt', '\n'.join(rows) + '\n'); z.close(); print(z.filename, os.path.getsize(z.filename) >> 20, 'MB'); info.clear(); rows.clear()
    for file, maps, text, inner, inc in sets:
        mine = sorted((m for m in maps if SHARED.match(m)), key=lambda m: [int(x) for x in re.findall(r'\d+', m)])
        if not mine: print('%-46s every one of its %d maps has its own name' % (file, len(maps))); continue
        pre = next((c for k, c in CALLED if file.lower().startswith(k.lower())), None)
        if not pre:
            w = re.sub(r'(?i)^TUD_', '', file.rsplit('.', 1)[0]); q = re.match(r'(?i)dbp_?(\d+)', w); a = re.sub(r'[^A-Z0-9]', '', w.upper())
            pre = 'D' + q[1] if q else a[:3]
            for c in a[3:] + '23456789':
                if pre not in used and not any(re.match(pre + r'\d', t) for t in taken): break
                pre = pre[:2] + c
        assert pre not in used, (file, pre)
        if z and z.fp.tell() > 330 << 20: close(); z = None                # two files of a size the bridge to his PC can carry
        if not z: many += 1; z = zipfile.ZipFile(out if many == 1 else out.replace('.pk3', '_%d.pk3' % many), 'w', zipfile.ZIP_DEFLATED, compresslevel=6)
        used.add(pre); say = {}; D = []
        for t in text.get('ZMAPINFO') or text.get('MAPINFO') or []: mapinfo(t, inc, D, say)
        S = strings(text, stock); episodes = mine[0].startswith('E') and mine[0][1].isdigit()
        new = {m: (pre + 'E' + m[1] + m[3:] if episodes and m.startswith('E') else pre + ('M' if pre[-1].isdigit() else '') + m[3:].zfill(2)) for m in mine}
        assert not (set(new.values()) & taken) and max(map(len, new.values())) <= 8, (file, new)
        stems = [file.rsplit('.', 1)[0]] + [i for i in inner if len(i) > 4]
        # Doom 1's sets run on Doom 2 when they bring the walls Doom 2 has not: most do
        lack = set().union(*[walls(maps[m]) for m in mine]) - doom2 - set(text.get('WALLS', [])) if episodes else ()
        rows.append('set|%s|%s' % ('1' if len(lack) > 5 else '12' if episodes else '2', '|'.join(stems)))
        for m in mine:
            title, body = say.get(m) or game.get(m) or ('', [])
            if title.startswith('$'): k = title[1:].upper(); title = S.get(k) or stock.get(k) or ''
            if title.startswith('$') or not title: title = file.rsplit('.', 1)[0].replace('_', ' ').replace('TUD ', '')[:24] + ' ' + m
            title = re.sub(r'(?i)^(level \d+|MAP\d+|E\dM\d+)\s*[:.-]\s*', '', title.replace('\\n', ' ')).strip() or m
            num += 1; info += ['map %s "%s"' % (new[m], title.replace('"', "'")), '{', '\tlevelnum = %d' % num]
            for k, v in body:
                k = k.strip('"').lower(); v = v[1:] if v[:1] == ['='] else v
                if k in ('cluster', 'levelnum', 'warptrans', 'titlepatch', 'intertext', 'intertextsecret', 'interbackdrop'): continue
                if k in ('next', 'secretnext', 'secret') and v:
                    g = v[0].strip('"').upper(); g = 'MAP%02d' % int(g) if g.isdigit() else g
                    if g in new: v = ['"%s"' % new[g]]
                if '{' in v: info.append('\t%s = %s' % (k, ' '.join(v)))
                elif v: info.append('\t%s = %s' % (k, ', '.join(x if x[0] == '"' or re.match(r'-?[\d.]+$', x) else '"%s"' % x for x in v if x != ',')))
                else: info.append('\t' + k)
            info.append('}'); rows.append('%s %s' % (new[m], m)); d = maps[m]; raw += len(d); total += 1
            z.writestr('maps/%s.wad' % new[m].lower(), d)
        print('%-46s %3d maps: %s is %s "%s"' % (file, len(mine), new[mine[0]], mine[0], [l for l in info if l.startswith('map %s ' % new[mine[0]])][0].split('"', 1)[1][:-1]))
    close()
    print(total, 'maps of', len(used), 'mapsets,', raw >> 20, 'MB before packing')
if __name__ == '__main__': main(sys.argv[1], sys.argv[2], sys.argv[3], sys.argv[4:])
