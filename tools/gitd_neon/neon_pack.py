#!/usr/bin/env python3
"""RSQ GITD Neon for a map pack's or texture pack's own textures.

GLDEFS can only give a texture a shader by its name (no wildcards), so RSQ GlowInTheDark's neon lists (rsqne/gldefs_*.txt
and filter/<game>/GLDEFS.rsqne) cover Doom's own textures. A pack that brings textures of its own gets the plain glow on
those walls and no neon. This writes a list naming that pack's textures, each with the shader GITD
gives Doom's:

  wall    shaders/rsqne/wall.fp     used mostly on walls (a texture pack alone: its textures)
  floor   shaders/rsqne/floor.fp    used mostly on floors and ceilings (a texture pack alone: its flats)
  screen  shaders/rsqne/screen.fp   monitors and terminals (by name)
  lava / toxic / water / blood      liquids (by name)

  python3 tools/gitd_neon/neon_pack.py [--game=doom1|doom2|tnt|plutonia|heretic|hexen] <Name> <file> [<file> ...]
      -> tools/gitd_neon/packs/<Name>.gldefs, then python3 tools/gitd_neon/bundle.py folds every pack into GITD
  --game: the IWAD the pack is played on (default doom2). GITD's Doom 2 list isn't loaded on Doom 1, so a Doom 1 pack that
  brings Doom 2's textures needs them in its list (and the reverse).

Each file can be a WAD (TEXTURE1/2, TEXTURES, TX_START..TX_END, F_START/FF_START flats, and its maps), a pk3 or a folder
(textures/, flats/, TEXTURES and TEXTURE1 lumps, maps/*.wad), or a .names list (name<TAB>subfolder, packs/). A pack in
two files (Back to Saturn X: one WAD of maps, one of textures) is given both. When the files hold maps, only the textures
the maps use are listed, wall or floor by how they're used; without maps, everything the pack brings.

Only the pack's own names that GITD doesn't already list, so with the pack loaded every name exists (GLDEFS logs a line for
one that doesn't). hires/ and filter/ replacements of Doom's own textures need nothing: GITD already names those. Skies are
left alone.
"""
import os, re, struct, sys, zipfile, collections

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.dirname(os.path.dirname(HERE))
GITD = os.path.join(REPO, 'lab/fx_lab/experimental/gitd_experimental/rsqne')

SCREEN = re.compile(r'^(Z?MONIT|MONITR|TRMNAL|COMPT|COMPST|COMPUTE|KEYBO|OCOMP)')
LIQUID = [  # (pattern, shader) checked in order (OTEX's liquids start 0 or O: 0LAVAA01, 0NUKEA01, 0BLODA01, 0WATER01)
    # Heretic and Hexen as the engine's terrain.txt and Hexen's ANIMDEFS have them: X_001-4 lava, X_005-8 water, X_009-11 sludge
    (re.compile(r'^[0O]?(LAVA|LFALL|LAVFALL|LAVAFL|FIRELAV|FIREMAG)|^(FLTLAVA|FLATHUH|X_00[1-4]$|X_FIRE)'), 'lava'),
    (re.compile(r'^[0O]?(SLIME|SLMFAL|SLUDG|NUKAGE|NUKE|GOOPY|GFALL|FHDS)|^(FLTSLUD|X_009$|X_01[01]$|X_SWMP)'), 'toxic'),
    (re.compile(r'^[0O]?(BLOOD|BLODGR|BLODRIP|BLODA|BFALL|FHDB)'), 'blood'),
    (re.compile(r'^[0O]?(FWATER|SWATER|WATER|WFALL|WF4LL|GRWAT|SFALL|FHDW)|^(FLTWAWA|FLTFLWW|WATRWAL|X_00[5-8]$|X_WATER)'), 'water'),
]
MAPLUMPS = {b'SIDEDEFS', b'SECTORS', b'TEXTMAP'}


class Pack:
    def __init__(self):
        self.names = {}                                   # NAME -> (subfolder, 'wall' / 'floor' / 'any')
        self.use = collections.defaultdict(lambda: [0, 0])  # NAME -> [wall uses, plane uses]
        self.maps = 0

    def add(self, n, folder, ns):
        n = n.upper()[:8]
        if n and n != '-':
            old = self.names.get(n)
            if old is None:
                self.names[n] = (folder.upper(), ns)
            elif old[1] != ns:
                self.names[n] = (old[0], 'any')

    # ---- definitions
    def texture1(self, d):
        for j in range(struct.unpack('<i', d[:4])[0]):
            off = struct.unpack('<i', d[4 + 4 * j:8 + 4 * j])[0]
            self.add(d[off:off + 8].rstrip(b'\0').decode('latin1'), '', 'wall')

    def textures_lump(self, text):
        for m in re.finditer(r'^\s*(texture|walltexture|flat)\s+(?:optional\s+)?"?([^",\s]+)"?\s*,', text, re.M | re.I):
            self.add(m.group(2), '', 'floor' if m.group(1).lower() == 'flat' else 'wall')

    # ---- maps
    def map_lump(self, nm, d):
        if nm == b'SIDEDEFS':
            for k in range(0, len(d) - 29, 30):
                for t in (d[k + 4:k + 12], d[k + 12:k + 20], d[k + 20:k + 28]):
                    self.use[t.rstrip(b'\0').decode('latin1').upper()][0] += 1
        elif nm == b'SECTORS':
            self.maps += 1
            for k in range(0, len(d) - 25, 26):
                for t in (d[k + 4:k + 12], d[k + 12:k + 20]):
                    self.use[t.rstrip(b'\0').decode('latin1').upper()][1] += 1
        elif nm == b'TEXTMAP':
            self.maps += 1
            for m in re.finditer(rb'(texture(?:top|middle|bottom|floor|ceiling))\s*=\s*"([^"]*)"', d):
                self.use[m.group(2).decode('latin1').upper()][1 if m.group(1) in (b'texturefloor', b'textureceiling') else 0] += 1

    # ---- containers
    def wad(self, w):
        if w[:4] not in (b'IWAD', b'PWAD'):
            return
        _, n, o = struct.unpack('<4sii', w[:12])
        ns = None
        for i in range(n):
            p, s, nm = struct.unpack('<ii8s', w[o + 16 * i:o + 16 * i + 16])
            nm = nm.rstrip(b'\0').upper()
            d = w[p:p + s]
            if nm in (b'F_START', b'FF_START'):
                ns = 'floor'
            elif nm == b'TX_START':
                ns = 'any'
            elif nm in (b'F_END', b'FF_END', b'TX_END'):
                ns = None
            elif ns and s > 0:
                self.add(nm.decode('latin1'), '', ns)
            elif nm in (b'TEXTURE1', b'TEXTURE2'):
                self.texture1(d)
            elif nm == b'TEXTURES':
                self.textures_lump(d.decode('latin1'))
            elif nm in MAPLUMPS:
                self.map_lump(nm, d)

    def archive(self, paths, read):
        tops = {p.split('/')[0] for p in paths}
        strip = len(tops) == 1 and all('/' in p for p in paths)   # one top folder: GZDoom reads it as the root
        for p in paths:
            parts = (p.split('/', 1)[1] if strip else p).split('/')
            base = parts[-1].rsplit('.', 1)[0].upper()
            top = parts[0].lower()
            if len(parts) == 1:
                stem = base.split('.')[0]
                if stem == 'TEXTURES':
                    self.textures_lump(read(p).decode('latin1'))
                elif stem in ('TEXTURE1', 'TEXTURE2'):
                    self.texture1(read(p))
                elif p.lower().endswith('.wad'):
                    self.wad(read(p))
            elif top in ('textures', 'flats'):
                self.add(base, '/'.join(parts[1:-1]), 'floor' if top == 'flats' else 'any')
            elif top == 'maps' and p.lower().endswith('.wad'):
                self.wad(read(p))

    def load(self, src):
        if src.endswith('.names'):
            for line in open(src, encoding='utf-8'):
                if line.strip() and not line.startswith('#'):
                    n, _, f = line.rstrip('\n').partition('\t')
                    self.add(n, f, 'any')
        elif os.path.isdir(src):
            paths = [os.path.relpath(os.path.join(r, f), src).replace(os.sep, '/') for r, _, fs in os.walk(src) for f in fs]
            self.archive(paths, lambda p: open(os.path.join(src, p), 'rb').read())
        elif zipfile.is_zipfile(src):
            z = zipfile.ZipFile(src)
            self.archive([p for p in z.namelist() if not p.endswith('/')], z.read)
        else:
            self.wad(open(src, 'rb').read())


GAME_FILTERS = {'doom1': ['doom.id.doom1'], 'doom2': ['doom.id.doom2'],
                'tnt': ['doom.id.doom2', 'doom.id.doom2.tnt'], 'plutonia': ['doom.id.doom2', 'doom.id.doom2.plutonia'],
                'heretic': ['heretic.heretic'], 'hexen': ['hexen.hexen']}


def gitd_listed(game):
    """every name GITD's own lists give a shader in this game: rsqne/ (every Doom IWAD, read through filter/doom) and the
    game's own filter/ folders"""
    listed = set()
    files = [os.path.join(GITD, f) for f in os.listdir(GITD) if f.startswith('gldefs_')] if game not in ('heretic', 'hexen') else []
    fdir = os.path.join(os.path.dirname(GITD), 'filter')
    files += [os.path.join(fdir, d, 'GLDEFS.rsqne') for d in GAME_FILTERS[game]]
    for f in files:
        if os.path.exists(f):
            listed |= {x.upper() for x in re.findall(r'material (?:texture|flat) "([^"]+)"', open(f).read())}
    return listed


def main():
    if len([a for a in sys.argv[1:] if not a.startswith('--')]) < 2:
        sys.exit(__doc__)
    args = sys.argv[1:]
    game = 'doom2'
    if args and args[0].startswith('--game='):
        game = args.pop(0).split('=', 1)[1]
    name, srcs = args[0], args[1:]
    pk = Pack()
    for s in srcs:
        pk.load(s)
    use = pk.use
    use.pop('-', None)
    listed = gitd_listed(game)
    pick = collections.defaultdict(list)
    todo = sorted(use.items()) if pk.maps else sorted((n, (0, 0)) for n in pk.names)
    for n, (walls, planes) in todo:
        if n not in pk.names or n in listed or 'SKY' in n or pk.names[n][0] in ('SKIES', 'SKY'):
            continue
        folder, ns = pk.names[n]
        kind = None
        for rx, sh in LIQUID:
            if rx.match(n):
                kind = sh
                break
        if kind is None and folder == 'LIQUIDS':
            continue                      # a liquid we can't place (unknown kind): no shader rather than the wrong one
        if kind is None:
            if SCREEN.match(n):
                kind = 'screen'
            elif pk.maps:
                kind = 'wall' if walls >= planes else 'floor'
            else:
                kind = 'floor' if ns == 'floor' else 'wall'
        pick[('flat' if ns == 'floor' else 'texture', kind)].append(n)
    lines = [f'// RSQ GITD Neon for {name}: its own textures (tools/gitd_neon/neon_pack.py). Load after RSQ_GlowInTheDark.pk3.']
    for (what, kind) in sorted(pick):
        for n in pick[(what, kind)]:
            lines.append(f'material {what} "{n}" {{ shader "shaders/rsqne/{kind}.fp" }}')
    # the pack's list, folded into RSQ_GlowInTheDark.pk3 by bundle.py (one file to ship, no add-on per pack)
    out = os.path.join(HERE, 'packs', f'{name}.gldefs')
    with open(out, 'w') as f:
        f.write('\n'.join(lines) + '\n')
    count = collections.Counter()
    for (what, kind), v in pick.items():
        count[kind] += len(v)
    print(f'{os.path.basename(out)}: {sum(count.values())} textures (' + ', '.join(f'{k} {v}' for k, v in sorted(count.items())) + ')')
    if pk.maps:
        tot = sum(a + b for a, b in use.values()) or 1
        covered = sum(sum(use[n]) for v in pick.values() for n in v)
        already = sum(sum(v) for n, v in use.items() if n in listed)
        print(f'  {pk.maps} maps: GITD already {100 * already / tot:.0f}% of their surfaces, this list {100 * covered / tot:.0f}%, '
              f'together {100 * (already + covered) / tot:.0f}%')


if __name__ == '__main__':
    main()
