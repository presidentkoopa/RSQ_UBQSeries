#!/usr/bin/env python3
"""gen_chainwhip.py -- THE CHAIN WHIP'S LOOK (owner 2026-12-23: "replace RSQ Whip mesh logic and sound with RSQ Castlevania
whip, the chain form").

Tool only (tools/ is not packed). Run from Whip/:
    python3 tools/gen_chainwhip.py <a checkout of presidentkoopa/rsq_castlevania> [--res 1024]

The art is RSQ Castlevania's forged Vampire Killer (its forge/whip_in.py; vr/pk3/models/rscv), read from that checkout and
NOT redrawn: every triangle and every picture is the one made there. This tool only
  * MOVES the handle into this mod's hand. Castlevania draws it in its own block (Scale -1 1 1, Offset 0 -30 -5) with its
    butt at fit.json's whip butt; RSQ Whip draws BD22 VR's FBX hand in its block (Scale -1 1 1, Offset 0 -24 -10) round a
    handle whose butt is zscript/rsqwp/handfit.zs's, on the same line (50.339 degrees above the aim in both). So the
    handle is slid, butt onto butt, and nothing is turned: models/rsqwp/rsqwp_chandle.md3. handfit.zs stays as it is.
  * LAYS a second copy of the handle along +Z from its butt, 32 long (the rope tube's own way, hook.zs ROPE_L), for the
    handle the whip draws in the world when Hand on the Handle is off: models/rsqwp/rsqwp_chandle_w.md3.
  * COPIES the chain piece, the morning star and the wrist loop as they are: rsqwp_chain.md3, rsqwp_star.md3,
    rsqwp_loop.md3 (the strap that hangs from the ring under the pommel and swings: zscript/rsqwp/strap.zs).
  * SIZES the pictures the way Castlevania's own light pack does (vr/pack.py smaller(): from a 4096 sheet to --res, by
    area), the size the owner wore on 2026-12-22 (vr/WORN.md: "the 1K textures").
    THE WHIP IS ITS THIRD LEVEL, THE HOLY CHAIN (the owner's picture of 2026-12-23, whip_in_game_stage3: the chain glowing,
    the handle's jewels lit): rsqwp_chandle.png and its glow map rsqwp_chandle_b.png (whip1.png, whip1_b.png: the handle
    awake, the look Castlevania's weapon shows from level 3, its subweapons.zs), rsqwp_chain_wake.png and
    rsqwp_chain_red.png (the chain at rest and as it strikes), rsqwp_star_wake.png and rsqwp_star_red.png, rsqwp_loop.png
    (whip0.png: the loop's leather is in the calm handle's picture, Castlevania's MODELDEF.dangle).
    --res 4096 copies them untouched.
Left there: the leather whip, the dark chain (its second level), Simon's hand."""
import json, math, os, re, struct, sys
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.dirname(HERE)
OUT = os.path.join(ROOT, 'models', 'rsqwp')
CV_S = (-1.0, 1.0, 1.0); CV_O = (0.0, -30.0, -5.0)       # Castlevania's RSCV_VampireKiller block
RS_S = (-1.0, 1.0, 1.0); RS_O = (0.0, -24.0, -10.0)      # this mod's RSQWP_WhipWeapon block (BD22 VR's hand block)
CTRL = np.array([0.0, -30.0, -5.0])                      # the controller in the card frame (models.cpp:230)
HANDLEN_CM = 8.0 / 0.34                                  # whip.zs HANDLEN (map units) at vr_vunits_per_meter 34
ROPE_L = 32.0                                            # hook.zs
SHEET = 4096                                             # Castlevania's forged pictures are cut from sheets this size


def to_card(v, S, O): return np.stack([O[0] - S[1] * v[:, 1], O[1] + S[0] * v[:, 0], O[2] + S[2] * v[:, 2]], 1)
def from_card(c, S, O): return np.stack([(c[:, 1] - O[1]) / S[0], -(c[:, 0] - O[0]) / S[1], (c[:, 2] - O[2]) / S[2]], 1)


def surfaces(d):
    """each surface's (offset, name, vertex count, triangle count, offset of its vertices) in an md3's bytes"""
    nf, nt, ns = struct.unpack_from('<3i', d, 76)
    assert nf == 1, 'one frame expected'
    o = struct.unpack_from('<i', d, 100)[0]
    for _ in range(ns):
        nfr, nsh, nv, ntri, otri, osh, ost, oxyz, oend = struct.unpack_from('<9i', d, o + 72)
        yield o, d[o + 4:o + 68].split(b'\0')[0].decode(), nv, ntri, o + oxyz, o + osh, nsh
        o += oend


def unpack_n(n):
    lat = ((n >> 8) & 255) * (math.pi / 128); lng = (n & 255) * (math.pi / 128)
    return np.stack([np.cos(lat) * np.sin(lng), np.sin(lat) * np.sin(lng), np.cos(lng)], 1)


def pack_n(v):
    v = v / np.maximum(1e-9, np.linalg.norm(v, axis=1))[:, None]
    lng = np.rint(np.arccos(np.clip(v[:, 2], -1, 1)) / (math.pi / 128)).astype(np.int64) & 255
    lat = np.rint(np.arctan2(v[:, 1], v[:, 0]) / (math.pi / 128)).astype(np.int64) & 255
    return ((lat << 8) | lng).astype('<u2')


def remake(src, out, skin, move):
    """the md3 at src with every vertex and normal put through move(points, normals) -> (points, normals), its surfaces
    named for skin; written to out. Returns every moved point."""
    d = bytearray(open(src, 'rb').read())
    allp = []
    for o, name, nv, ntri, oxyz, osh, nsh in surfaces(bytes(d)):
        raw = np.frombuffer(bytes(d[oxyz:oxyz + nv * 8]), dtype='<i2').reshape(nv, 4)
        p, n = move(raw[:, :3] / 64.0, unpack_n(raw[:, 3].astype(np.int64) & 0xFFFF))
        assert np.abs(p).max() < 511.9, 'outside what an md3 can hold'
        new = np.empty((nv, 4), dtype='<i2')
        new[:, :3] = np.rint(p * 64.0).astype('<i2')
        new[:, 3] = pack_n(n).view('<i2')
        d[oxyz:oxyz + nv * 8] = new.tobytes()
        for k in range(nsh):
            d[osh + k * 68:osh + k * 68 + 64] = skin.encode().ljust(64, b'\0')
        allp.append(new[:, :3] / 64.0)
    allp = np.concatenate(allp)
    lo, hi = allp.min(0), allp.max(0)
    fo = struct.unpack_from('<i', d, 92)[0]            # the one frame's box, middle and radius
    struct.pack_into('<10f', d, fo, *lo, *hi, 0.0, 0.0, 0.0, float(np.linalg.norm(allp, axis=1).max()))
    open(out, 'wb').write(bytes(d))
    return allp


def picture(src, out, res):
    import cv2
    if res >= SHEET:
        open(out, 'wb').write(open(src, 'rb').read()); return
    im = cv2.imread(src, cv2.IMREAD_UNCHANGED)
    k = res / SHEET
    im = cv2.resize(im, (max(1, round(im.shape[1] * k)), max(1, round(im.shape[0] * k))), interpolation=cv2.INTER_AREA)
    cv2.imwrite(out, im)
    print('  %s -> %s %dx%d' % (os.path.basename(src), os.path.basename(out), im.shape[1], im.shape[0]))


def main():
    args = [a for a in sys.argv[1:] if not a.startswith('--')]
    if not args:
        sys.exit(__doc__)
    cv = args[0]
    res = int(sys.argv[sys.argv.index('--res') + 1]) if '--res' in sys.argv else 1024
    M = os.path.join(cv, 'vr', 'pk3', 'models', 'rscv')
    fit = json.load(open(os.path.join(cv, 'vr', 'fit.json')))['whip']
    b = fit['spots']['butt']                                   # (ahead, side, up) from the controller, cm
    cv_butt = CTRL + np.array([-b[1], -b[0], b[2]])            # card: X, -ahead, up (pack.py: BUTT_X = -side)
    zs = open(os.path.join(ROOT, 'zscript', 'rsqwp', 'handfit.zs')).read()
    num = lambda k: float(re.search(r'const %s\s*=\s*(-?[\d.]+)' % k, zs).group(1))
    rs_butt = CTRL + np.array([num('BUTT_X'), -num('BUTT_FWD'), num('BUTT_UP')])
    up = math.radians(num('GRIP_UP'))
    A = np.array([0.0, -math.cos(up), math.sin(up)])           # the handle's line, card (both mods: 50.339 above the aim)
    cv_up = math.degrees(math.atan2(fit['up'][2], fit['up'][0]))
    assert abs(cv_up - num('GRIP_UP')) < 0.01 and abs(fit['up'][1]) < 1e-6, 'the two handles no longer share a line: this tool only slides'
    slide = rs_butt - cv_butt
    print('butt, card: Castlevania (%.3f %.3f %.3f), RSQ Whip (%.3f %.3f %.3f); slid by (%.3f %.3f %.3f) cm' % (*cv_butt, *rs_butt, *slide))

    # 1. the handle in the hand
    def in_hand(p, n):
        return from_card(to_card(p, CV_S, CV_O) + slide, RS_S, RS_O), n
    P = remake(os.path.join(M, 'whip.md3'), os.path.join(OUT, 'rsqwp_chandle.md3'), 'rsqwp_chandle.png', in_hand)
    c = to_card(P, RS_S, RS_O) - rs_butt
    t = c @ A
    r = np.linalg.norm(c - np.outer(t, A), axis=1)
    grip = (t > 1.5) & (t < 10.5)                              # where the FBX hand's fingers are (gen_whiphand.py: 1.5 cm up, 9 wide)
    print('rsqwp_chandle.md3: %d points; along its line from the butt %.2f .. %.2f cm (whip.zs HANDLEN is %.2f); under the fingers its radius is %.2f .. %.2f (the old tube: 2.20, the hand\'s pocket 2.61)'
          % (len(P), t.min(), t.max(), HANDLEN_CM, r[grip].min(), r[grip].max()))
    assert abs(t.max() - HANDLEN_CM) < 0.5, 'the drawn handle\'s tip is not where the thong leaves it'
    assert r[grip].max() < 2.61, 'the handle is thicker than the hand\'s grip'

    # 2. the handle the whip draws in the world: its own shape (no mirror), laid along +Z from the butt, 32 long
    S = np.sin(up); C = np.cos(up)
    R = np.array([[S, 0.0, -C], [0.0, 1.0, 0.0], [C, 0.0, S]])     # rows: x', y', z' = the handle's line, in the md3's own axes
    assert abs(np.linalg.det(R) - 1.0) < 1e-9
    butt_md3 = from_card(cv_butt[None, :], CV_S, CV_O)[0]
    k = ROPE_L / HANDLEN_CM

    def in_world(p, n):
        return (p - butt_md3) @ R.T * k, n @ R.T
    W = remake(os.path.join(M, 'whip.md3'), os.path.join(OUT, 'rsqwp_chandle_w.md3'), 'rsqwp_chandle.png', in_world)
    print('rsqwp_chandle_w.md3: z %.2f .. %.2f (the grip starts at 0, the thong leaves at %.0f), widest %.2f from its line' % (W[:, 2].min(), W[:, 2].max(), ROPE_L, np.linalg.norm(W[:, :2], axis=1).max()))
    assert abs(W[:, 2].max() - ROPE_L) < 0.7

    # 3. the chain piece and the morning star, as they are
    same = lambda p, n: (p, n)
    for src, out, skin in (('chain.md3', 'rsqwp_chain.md3', 'rsqwp_chain_wake.png'), ('star.md3', 'rsqwp_star.md3', 'rsqwp_star_wake.png'), ('whip_loop.md3', 'rsqwp_loop.md3', 'rsqwp_loop.png')):
        Q = remake(os.path.join(M, src), os.path.join(OUT, out), skin, same)
        print('%s: %d points, x %.2f .. %.2f, y %.2f .. %.2f, z %.2f .. %.2f' % (out, len(Q), *np.stack([Q.min(0), Q.max(0)], 1).ravel()))

    # 4. the pictures
    print('pictures at %d:' % res)
    for src, out in (('whip1.png', 'rsqwp_chandle.png'), ('whip1_b.png', 'rsqwp_chandle_b.png'), ('chain_wake.png', 'rsqwp_chain_wake.png'), ('chain_red.png', 'rsqwp_chain_red.png'),
                     ('star_wake.png', 'rsqwp_star_wake.png'), ('star_red.png', 'rsqwp_star_red.png'), ('whip0.png', 'rsqwp_loop.png')):
        picture(os.path.join(M, src), os.path.join(OUT, out), res)


if __name__ == '__main__':
    main()
