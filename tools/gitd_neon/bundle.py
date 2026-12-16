#!/usr/bin/env python3
"""Fold every map / texture pack's neon list (tools/gitd_neon/packs/*.gldefs, from neon_pack.py) into RSQ GlowInTheDark,
so one file covers them all and a player loads nothing extra.

THE TRICK. GLDEFS logs a line for every material naming a texture that isn't loaded, so naming 18,000 pack textures in GITD
would spam the log whenever those packs aren't loaded. So GITD also defines each of those names as a tiny MiscPatch graphic
(TEXTURES.rsqne_packs, "graphic"). The engine's name lookup (texturemanager.cpp CheckForTexture) takes a texture of the
asked type first, then any other type, and a MiscPatch only when nothing else has the name:
  - the pack is loaded: its own wall texture or flat wins every lookup, the material goes on it, maps draw it as always;
  - the pack is not loaded: the name finds GITD's graphic, the material goes on that (never drawn), and nothing is logged.
A graphic never replaces a wall texture or a flat (different type), so no map can lose a texture to it.

Writes (in lab/fx_lab/experimental/gitd_experimental):
  rsqne/gldefs_packs.txt     every pack's materials, one per name (a name two packs list goes to the kind most give it)
  TEXTURES.rsqne_packs       one graphic per name, 1 x 1, drawn from graphics/RSQNEDOT.png
  graphics/RSQNEDOT.png     the 1 x 1 patch

  python3 tools/gitd_neon/bundle.py
"""
import os, re, glob, collections, struct, zlib

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.dirname(os.path.dirname(HERE))
GITD = os.path.join(REPO, 'lab/fx_lab/experimental/gitd_experimental')
RX = re.compile(r'material (texture|flat) "([^"]+)" \{ shader "shaders/rsqne/(\w+)\.fp" \}')


def png_1x1():
    def chunk(t, d):
        return struct.pack('>I', len(d)) + t + d + struct.pack('>I', zlib.crc32(t + d) & 0xffffffff)
    return (b'\x89PNG\r\n\x1a\n' + chunk(b'IHDR', struct.pack('>IIBBBBB', 1, 1, 8, 6, 0, 0, 0))
            + chunk(b'IDAT', zlib.compress(b'\x00\x00\x00\x00\x00')) + chunk(b'IEND', b''))


def main():
    votes = collections.defaultdict(collections.Counter)   # (what, NAME) -> kind -> packs
    packs = sorted(glob.glob(os.path.join(HERE, 'packs', '*.gldefs')))
    for p in packs:
        for what, n, k in RX.findall(open(p).read()):
            votes[(what, n.upper())][k] += 1
    # a name GITD's own game lists already give (rsqne/gldefs_*.txt, filter/*/GLDEFS.rsqne) is the game's: a pack that
    # also uses it never overrides it (2026-12-16: Doom 2's RROCK05-08 and SLIME09-16 had taken a pack's kind)
    own = set()
    for f in glob.glob(os.path.join(GITD, 'rsqne', 'gldefs_*.txt')) + glob.glob(os.path.join(GITD, 'filter', '*', 'GLDEFS.rsqne')):
        if not f.endswith('gldefs_packs.txt'):
            own |= {n.upper() for _, n, _ in RX.findall(open(f).read())}
    for key in [k for k in votes if k[1] in own]:
        del votes[key]
    names = sorted({n for _, n in votes})
    with open(os.path.join(GITD, 'rsqne', 'gldefs_packs.txt'), 'w') as f:
        f.write(f'// RSQ GITD Neon: the textures of {len(packs)} map and texture packs (tools/gitd_neon/bundle.py from '
                f'tools/gitd_neon/packs/). Each name is also a 1 x 1 graphic in TEXTURES.rsqne_packs, so a pack that is not '
                f'loaded logs nothing.\n')
        for (what, n) in sorted(votes):
            f.write(f'material {what} "{n}" {{ shader "shaders/rsqne/{votes[(what, n)].most_common(1)[0][0]}.fp" }}\n')
    with open(os.path.join(GITD, 'TEXTURES.rsqne_packs'), 'w') as f:
        f.write('// RSQ GITD Neon: a 1 x 1 graphic for every pack texture name in rsqne/gldefs_packs.txt '
                '(tools/gitd_neon/bundle.py: why)\n')
        for n in names:
            f.write(f'graphic "{n}", 1, 1 {{ Patch "RSQNEDOT", 0, 0 }}\n')
    os.makedirs(os.path.join(GITD, 'graphics'), exist_ok=True)
    open(os.path.join(GITD, 'graphics', 'RSQNEDOT.png'), 'wb').write(png_1x1())
    print(f'{len(packs)} packs, {len(votes)} materials, {len(names)} names')


if __name__ == '__main__':
    main()
