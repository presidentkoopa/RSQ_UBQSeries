#!/usr/bin/env python3
"""gen_rsqbw.py -- RSQ Brutal Wolf VR's guns (RSQBW_*), measured for the laser's BEAM.

    python3 tools/gen_rsqbw.py [--dry] <RSQBW.pk3>
    e.g. python3 tools/gen_rsqbw.py /home/claude/bwwork/out/RSQBW-test27.pk3

The laser's dot already follows RSQBW's shot line (RSQBW's own RSQBW_LaserMuzzleService). Its beam is a voxel rod per
(placement, length) drawn on a psprite layer the gun calls (beam.zs); muzzles.zs holds BD22's placements, sets.zs the
weapon sets' own. RSQBW draws its own meshes, so each of its guns gets placements of its own, measured here off its
MODELDEF exactly as gen_beams.py / gen_sets.py measure theirs (their functions).

  - which guns: every RSQBW_ class with a MODELDEF block that FIRES A SHOT (not Fists, Knife, Axe, Spear), and its
    RSQBW_Off_ copy (same placement, same mirrored flag, the frames its own blocks draw at that pose). No hard link: a
    class that is not loaded never matches, so the laser loads with or without RSQBW.
  - which pose: the Ready frame, sprite frame A (every RSQBW gun's MODELDEF: `FrameIndex <spr> A 0 0` is the rest pose).
  - sharing: a gun whose drawn muzzle is within REUSE_MM and barrel within REUSE_DEG of a placement already made
    (same Offset) draws that placement's rods.
  - which frames draw the beam: every frame of the class whose gun sits rigidly on the rest pose (gen_sets.py's test).

Writes zscript/rsqls/rsqbw.zs (RSQLS_RSQBW: CLASSES / PLACE / SPRITES, beam.zs numbers the placements after muzzles.zs's
and sets.zs's), VOXELDEF.rsqbw (rods models/rsqls/beam/bNNkMM.kvx, sprites LW00.., checked free in the load order
2026-12-05: LaserSight, BD22 VR, BD22, Brutal Wolfenstein, RSQBW) and docs/RSQBW.txt.
"""
import argparse, math, os, re, sys
HERE = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.dirname(HERE)
sys.path.insert(0, HERE)
import gen_beams as G
import gen_sets as S
import numpy as np

REUSE_MM = S.REUSE_MM
REUSE_DEG = S.REUSE_DEG
SPRITE_PREFIX = 'LW'
MELEE = {'rsqbw_fists', 'rsqbw_knife', 'rsqbw_axe', 'rsqbw_spear'}
SKIP = {'rsqbw_dropmag', 'rsqbw_debris'}     # props, not guns

def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--dry', action='store_true')
    ap.add_argument('pk3')
    a = ap.parse_args()
    nlen = len(G.LENGTHS)
    pk = [G.Pak(a.pk3)]
    table = G.read_modeldefs(pk)
    find = S.keep_find(pk[0], 'RSQBW')
    # class names as written (MODELDEF keys are lower case): from the zscript
    import zipfile
    rf = S.ready_frames(zipfile.ZipFile(a.pk3))
    proper = {c.lower(): c for c in rf}
    mains = sorted({k[0] for k in table if k[0].startswith('rsqbw_') and not k[0].startswith('rsqbw_off_')} - MELEE - SKIP)

    ports = zipfile.ZipFile(a.pk3).read('zscript/rsqbw/ports.zs').decode('latin-1')
    rmz = {m.group(1): tuple(float(x) for x in m.groups()[1:]) for m in
           re.finditer(r"s == '(\w{4})'\) \{ rMuzzle = \(([-\d.]+), ([-\d.]+), ([-\d.]+)\)", ports)}
    place, rows, report = [], [], []
    mesh_cache = {}
    for cls in mains:
        akeys = [k for k in table if k[0] == cls and k[2] == 'A']
        if not akeys:
            report.append('  %-26s no frame A block: no beam' % cls); continue
        snap = table[akeys[0]]; spr = akeys[0][1]
        q, d, note = G.measure(snap, find)
        alt = None
        if q is None:
            # the barrels drawn on a layer of their own (the Gatling: body.obj on A, barrels.obj on D, same Offset)
            for (c2, s2, f2), sn in sorted(table.items()):
                if c2 != cls or s2 != spr or f2 == 'A' or sn['off'] != snap['off'] or sn['scale'] != snap['scale']: continue
                q2, d2, n2 = G.measure(sn, find)
                if q2 is not None: q, d, alt = q2, d2, '%s%d (%s)' % (s2, ord(f2) - 65, n2); break
        if q is None:
            report.append('  %-26s %s0: not measured (%s): no beam' % (cls, spr, note)); continue
        # THE BEAM IS THE SHOT: RSQBW fires from its own muzzle point (ports.zs rMuzzle, tools/gen_ports.py: the front of
        # body + slide / barrels, which other layers draw: the Colt's slide, the M30's and the Gatling's barrels), so
        # the beam leaves exactly there, down the measured barrel. The mesh measurement is kept as a check.
        rm = rmz.get(spr)
        chk = ''
        if rm:   # model metres, x fwd y left z up -> the HUD frame (cm, x right y up z back)
            hq = (-rm[1] * 100, rm[2] * 100, -rm[0] * 100)
            chk = '; RSQBW rMuzzle (measured body tip %.1f mm off)' % (10 * math.sqrt(sum((x - y) ** 2 for x, y in zip(hq, q))))
            q = hq
        else: chk = '; no rMuzzle: measured body tip'
        if alt: chk += '; barrel measured on ' + alt
        off = G.offset_hud(snap)
        absq = G.add(off, q)
        j = None
        for i, (o2, q2, d2, owner) in enumerate(place):
            if max(abs(x - y) for x, y in zip(o2, off)) > 1e-3: continue
            dmm = 10 * math.sqrt(sum((x - y) ** 2 for x, y in zip(G.add(o2, q2), absq)))
            ddeg = math.degrees(math.acos(max(-1, min(1, G.dot(d, d2)))))
            if dmm <= REUSE_MM and ddeg <= REUSE_DEG: j = i; break
        shared = j is not None
        if j is None:
            place.append((off, q, d, cls)); j = len(place) - 1
        # frames on the rest pose (gen_sets.py's rigid test)
        frames = ['%s0' % spr] if alt else []
        pk0 = G.pose_key(snap)
        for (c2, s2, f2), sn in sorted(table.items()):
            if c2 != cls or alt: continue
            if G.mesh_id(sn)[:2] != G.mesh_id(snap)[:2]: continue
            fc = '%s%d' % (s2, ord(f2) - 65)
            if G.pose_key(sn) == pk0: frames.append(fc); continue
            m = G.rigid(mesh_cache, pk0, snap, G.pose_key(sn), sn, find, d)
            if m is None or m[2] > G.RIGID_RES: continue
            R, tr, res = m
            q2 = tuple(float(x) for x in R @ np.array(q) + tr)
            d2 = G.norm(tuple(float(x) for x in R @ np.array(d)))
            dq = G.sub(G.add(G.offset_hud(sn), q2), absq)
            along = G.dot(dq, d)
            pp = math.sqrt(max(0.0, G.dot(dq, dq) - along * along))
            ang = math.degrees(math.acos(max(-1.0, min(1.0, G.dot(d2, d)))))
            if ang <= G.ANGLE_TOL and pp <= G.PERP_TOL and abs(along) <= G.ALONG_TOL: frames.append(fc)
        frames = sorted(set(frames))
        mir = 1 if snap['scale'][0] < 0 else 0
        name = proper.get(cls, cls)
        rows.append((name, j, mir, frames))
        offc = 'rsqbw_off_' + cls[len('rsqbw_'):]
        offn = None
        if any(k[0] == offc for k in table):
            offn = proper.get(offc, offc)
            # the off copy draws the same blocks: its frames are the same codes where it has them
            ofr = sorted({'%s%d' % (s2, ord(f2) - 65) for (c2, s2, f2) in table if c2 == offc} & set(frames)) or frames
            rows.append((offn, j, mir, ofr))
        report.append('  %-26s %s0: muzzle %.2f %.2f %.2f cm from Offset, barrel %.4f %.4f %.4f -> placement %d%s, %d frames, mirrored %d%s'
                      % ((name, spr) + tuple(q) + tuple(d) + (j, ' (shared)' if shared else '', len(frames), mir,
                         (('; + %s' % offn) if offn else '') + chk)))
    nf = len(place) * nlen
    report.insert(0, 'RSQBW: %d guns, %d placements -> %d rods (%s00..)' % (len(set(r[0] for r in rows if 'Off_' not in r[0])), len(place), nf, SPRITE_PREFIX))
    print('\n'.join(report))
    if a.dry: return

    bdir = os.path.join(ROOT, 'models', 'rsqls', 'beam')
    for f in os.listdir(bdir):
        if f.startswith('b') and f.endswith('.kvx'): os.remove(os.path.join(bdir, f))
    sprites = []
    vd = ['// GENERATED by tools/gen_rsqbw.py -- edit that, not this. RSQ Brutal Wolf VR\'s guns\' beam placements, as',
          '// VOXELDEF.txt: one rod per (placement, length), sprites %s..' % SPRITE_PREFIX, '']
    for j, (off, q0, d, cls) in enumerate(place):
        theta, phi = G.rod_angles(d)
        t = G.mul(G.Ry(-theta, G.Rx(-phi, q0)), 1.0 / G.BEAM_S)
        pivot = (-t[0], t[2] + 0.5, t[1] + 0.5)
        vd.append('// rsqbw placement %d (%s): muzzle %.2f %.2f %.2f cm from Offset %.2f %.2f %.2f; yaw %.3f, pitch %.3f (layer y %.2f)'
                  % (j, cls, q0[0], q0[1], q0[2], off[0], off[1], off[2], theta, phi, -4 * phi))
        for k, L in enumerate(G.LENGTHS):
            g = j * nlen + k
            spr = SPRITE_PREFIX + G.b36(g // 26)
            if spr not in sprites: sprites.append(spr)
            fn = 'b%02dk%02d.kvx' % (j, k)
            G.write_kvx(os.path.join(bdir, fn), max(1, int(round(L / G.BEAM_S))), pivot)
            vd.append('%s%s = "models/rsqls/beam/%s" { Scale = %.4f AngleOffset = %.4f XOffset = %.4f YOffset = %.4f ZOffset = %.4f OverridePalette }'
                      % (spr, chr(65 + g % 26), fn, G.BEAM_S, -theta, off[0], off[2], off[1]))
    open(os.path.join(ROOT, 'VOXELDEF.rsqbw'), 'w').write('\n'.join(vd) + '\n')

    zs = ['// GENERATED by tools/gen_rsqbw.py from %s -- do not edit.' % os.path.basename(a.pk3),
          '// RSQ BRUTAL WOLF VR\'s guns: their own beam placements (they draw their own meshes). A class that is not loaded',
          '// never matches, so the laser loads with or without RSQBW.',
          'class RSQLS_RSQBW abstract', '{',
          '\t// as RSQLS_Muzzles.CLASSES: class, placement (in PLACE below; beam.zs numbers them after muzzles.zs\'s and',
          '\t// sets.zs\'s), mirrored, frames that draw it',
          '\tstatic const String CLASSES[] = {']
    if rows:
        zs += ['\t\t"%s", "%d", "%d", "%s",' % (c, j, m, ' '.join(fr)) for c, j, m, fr in rows]
        zs[-1] = zs[-1].rstrip(',')
    else:
        zs.append('\t\t"", "0", "0", ""')
    zs += ['\t};', '\t// per placement, as RSQLS_Muzzles.PLACE: turning point, muzzle from it, barrel, layer y', '\tstatic const double PLACE[] = {']
    if place:
        for off, q0, d, cls in place:
            th, ph = G.rod_angles(d)
            zs.append('\t\t%.4f, %.4f, %.4f,  %.4f, %.4f, %.4f,  %.6f, %.6f, %.6f,  %.4f,' % (tuple(off) + tuple(q0) + tuple(d) + (-4 * ph,)))
        zs[-1] = zs[-1].rstrip(',')
    else:
        zs.append('\t\t0, 0, 0, 0, 0, 0, 0, 0, -1, 0')
    zs += ['\t};', '\tstatic const String SPRITES[] = { %s };' % (', '.join('"%s"' % s for s in sprites) or '"TNT1"'), '}', '',
           '// every rod\'s sprite frame named in a state (VOXELDEF takes only a sprite some state names)',
           'class RSQLS_RSQBWRods : Actor', '{', '\tStates', '\t{', '\tSpawn: TNT1 A -1; Stop;', '\tRods:']
    for i, s in enumerate(sprites):
        n = min(26, nf - i * 26)
        zs.append('\t\t%s %s -1;' % (s, ''.join(chr(65 + k) for k in range(n))))
    if not sprites: zs.append('\t\tTNT1 A -1;')
    zs += ['\t\tStop;', '\t}', '}', '']
    open(os.path.join(ROOT, 'zscript', 'rsqls', 'rsqbw.zs'), 'w').write('\n'.join(zs))

    t = ['RSQBW -- GENERATED by tools/gen_rsqbw.py. RSQ Brutal Wolf VR\'s guns\' beam placements.', ''] + report + ['']
    for j, (off, q0, d, cls) in enumerate(place):
        t.append('rsqbw placement %d (%s): Offset %.3f %.3f %.3f, muzzle from it %.3f %.3f %.3f, barrel %.5f %.5f %.5f (HUD frame, cm)'
                 % ((j, cls) + tuple(off) + tuple(q0) + tuple(d)))
    for c, j, m, fr in rows:
        t.append('row %-28s placement %d, mirrored %d, %d frames: %s' % (c, j, m, len(fr), ' '.join(fr)))
    open(os.path.join(ROOT, 'docs', 'RSQBW.txt'), 'w').write('\n'.join(t) + '\n')
    print('wrote rsqbw.zs, VOXELDEF.rsqbw (%d rods), docs/RSQBW.txt' % nf)

if __name__ == '__main__':
    main()
