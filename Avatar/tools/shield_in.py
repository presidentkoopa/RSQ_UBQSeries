#!/usr/bin/env python3
"""RSQ SHIELDSAW, BAKED IN beside the avatar (2026-12-24, the owner: "we treat avatar the player always has" the ShieldSaw; "looks like you have your orders").

    python3 Avatar/tools/shield_in.py <pack with the avatar in it> <out.pk3>        after into_pack.py and melee_in.py
    python3 Avatar/tools/shield_in.py --show <out.png>                              the hand on the handle, drawn, no game

Every file of ../ShieldSaw, its root lumps under names of their own; its classes keep their names, because other mods look for them: SO A PACK WITH IT IN IS NOT LOADED BESIDE
RSQ_ShieldSaw.pk3. What is changed on the way in:
  the hand     its own (Ermac's) gives way to the marine's: the avatar's held hand, turned so its fist is round the shield's handle (held_shield.md3, made here), in
               the colours the set has on its guns (handler.zs, the shield's hand); the arm goes to that wrist (RSQAVHND.ssq)
  the flick    ShieldSaw's own reload flick (SSQ_OffFlick) is left out where the set's guns have one: theirs reloads them already when the other hand is full
"""
import os, re, struct, sys, zipfile
import numpy as np
HERE = os.path.dirname(os.path.abspath(__file__)); SS = os.path.join(HERE, '..', '..', 'ShieldSaw')
ROOT = {'zscript.txt': 'zscript.ssq', 'CVARINFO.txt': 'CVARINFO.ssq', 'LANGUAGE.txt': 'LANGUAGE.ssq', 'MAPINFO.txt': 'MAPINFO.ssq', 'MENUDEF.txt': 'MENUDEF.ssq', 'MODELDEF.txt': 'MODELDEF.ssq', 'SNDINFO.txt': 'SNDINFO.ssq',
        'KEYCONF.txt': 'KEYCONF.ssq', 'RSQTRLAY.txt': 'RSQTRLAY.ssq', 'language.rstips': 'language.ssqtips', 'CREDITS.txt': 'credits/RSQ_ShieldSaw_CREDITS.txt', 'README.md': None, 'HANDOFF.md': None, 'build.sh': None}
# the handle of shield.md3 (a bar along z), and the held hand in the controller's frame, cm: the handle it was posed on goes through GRIP along K (bake.py)
BAR = np.array([4.7, 2.9, -1.2]); GRIP = np.array([-1.5, 0.0, -4.2]); u = np.radians(50.339); K = np.array([np.cos(u), 0, np.sin(u)]); FW = np.array([np.sin(u), 0, -np.cos(u)]); SIDE = np.array([0.0, 1, 0])
TO_CTL = np.array([-6.0, 0, -5.0])     # the shield's blocks have Offset 0 -24 -10, a held hand's 0 -30 -5: a point of the shield's mesh, in the controller's frame
R = np.array([FW, SIDE, K]); GRIP_POSE, FIST_POSE = 2, 3
def put(p): return (p - GRIP) @ R.T + BAR
def md3(d):
    nf, nt, ns = struct.unpack('<3i', d[76:88]); assert ns == 1 and nt == 0; ofr, _, osf = struct.unpack('<3i', d[92:104]); h = list(struct.unpack('<10i', d[osf + 68:osf + 108])); return nf, ofr, osf, h
def hand(d, wrist):
    """held_hand.md3 -> two frames of the same mesh (open is never seen: both the closed hand), on the shield's handle"""
    nf, ofr, osf, h = md3(d); nv = h[3]; V = np.frombuffer(d, '<i2', nf * nv * 4, osf + h[8]).reshape(nf, nv, 4)
    q = put(V[GRIP_POSE, :, :3] / 64.0); nn = V[GRIP_POSE, :, 3].astype(np.uint16); la, lo = (nn >> 8) * 2 * np.pi / 255, (nn & 255) * 2 * np.pi / 255; n = np.c_[np.cos(la) * np.sin(lo), np.sin(la) * np.sin(lo), np.cos(lo)] @ R.T
    la, lo = np.arctan2(n[:, 1], n[:, 0]) % (2 * np.pi), np.arccos(np.clip(n[:, 2], -1, 1)); e = (np.round(la * 255 / 2 / np.pi).astype(int) & 255) << 8 | (np.round(lo * 255 / 2 / np.pi).astype(int) & 255)
    v = np.zeros((nv, 4), '<i2'); v[:, :3] = np.round(q * 64); v[:, 3] = e.astype(np.uint16).view(np.int16)
    fr = b''.join(struct.pack('<10f', *q.min(0), *q.max(0), 0, 0, 0, float(np.linalg.norm(q, axis=1).max())) + b'grip'.ljust(16, b'\0') for _ in range(2))
    sf = bytearray(d[osf:osf + h[8]]); h[1] = 2; h[9] = h[8] + 2 * nv * 8; struct.pack_into('<10i', sf, 68, *h); sf += v.tobytes() * 2
    H = bytearray(d[:108]); o2 = 108 + len(fr); struct.pack_into('<i', H, 76, 2); struct.pack_into('<4i', H, 92, 108, o2, o2, o2 + len(sf))
    return bytes(H) + fr + bytes(sf), put(np.array(wrist)) + TO_CTL
def files(set_flicks):
    import json
    out = {}
    for d, ds, fs in os.walk(SS):
        ds[:] = sorted(x for x in ds if x not in ('tools', 'docs', '__pycache__'))
        for f in sorted(fs):
            n = os.path.relpath(os.path.join(d, f), SS).replace(os.sep, '/')
            if f.startswith('.'): continue
            if '/' not in n:
                assert n in ROOT, 'a root file of ShieldSaw this does not know: ' + n
                if not ROOT[n]: continue
            if n in ('models/hand/hand_ssq.md3', 'models/hand/hand.png'): continue      # (the marine's; hand_hero.md3 is what is seen with the body off, handler.zs ShieldBare)
            out[ROOT.get(n, n)] = open(os.path.join(d, f), 'rb').read()
    m = out['MODELDEF.ssq'].decode(); a = '	Path "models/hand"\n	Model 2 "hand_hero.md3"\n	Skin 2 "rsq_marine.png"\n'; k = m.count(a); assert k >= 12, k
    out['MODELDEF.ssq'] = m.replace(a, '	Path "models/rsqav"\n	Model 2 "held_shield.md3"\n	Skin 2 "rsqav.png"\n').encode()
    assert b'hand_hero' not in re.sub(rb'//[^\n]*', b'', out['MODELDEF.ssq'])
    held, wrist = hand(open(os.path.join(HERE, '..', 'models/rsqav/held_hand.md3'), 'rb').read(), json.load(open(os.path.join(HERE, 'hand.json')))['wrist_cm'])
    out['models/rsqav/held_shield.md3'] = held
    out['RSQAVHND.ssq'] = ('// the marine\'s wrist while he holds the ShieldSaw (tools/shield_in.py)\nSSQ_ShieldSaw off %.2f %.2f %.2f\n' % tuple(wrist)).encode()
    if set_flicks: t = out['MAPINFO.ssq'].decode(); assert t.count('"SSQ_OffFlick", ') == 1; out['MAPINFO.ssq'] = t.replace('"SSQ_OffFlick", ', '').encode()
    return out
def main(src, dst):
    z = zipfile.ZipFile(src); have = {i.filename.lower() for i in z.infolist()}; assert 'zscript/rsqav/signs.zs' in have, 'no avatar in this pack'
    g = [n for n in z.namelist() if re.fullmatch(r'zscript/\w+_gun\.zs', n)]; new = files(bool(g) and b'DippedDown' in z.read(g[0]))
    old = [n for n in new if n.lower() in have]; assert not old or 'zscript.ssq' in have, 'would be put over: %s' % sorted(old)[:5]
    with zipfile.ZipFile(dst, 'w', zipfile.ZIP_DEFLATED, compresslevel=6) as o:
        for i in z.infolist():
            if not i.is_dir() and i.filename not in new: o.writestr(i.filename, z.read(i))
        for n, d in new.items(): o.writestr(n, d)
    print(dst, len(new), 'files of RSQ ShieldSaw;', new['RSQAVHND.ssq'].decode().split('\n')[1])
def show(out):
    import cv2
    def mesh(d):
        nf, nt, ns = struct.unpack('<3i', d[76:88]); osf = struct.unpack('<3i', d[92:104])[2]; h = struct.unpack('<10i', d[osf + 68:osf + 108]); nv = h[3]
        return np.frombuffer(d, '<i2', nv * 4, osf + h[8]).reshape(nv, 4)[:, :3] / 64.0, np.frombuffer(d, '<i4', h[4] * 3, osf + h[5]).reshape(-1, 3)
    f = files(True); im = np.full((560, 1500, 3), 40, np.uint8); X, Y, Z = np.eye(3); w = np.array([float(x) for x in f['RSQAVHND.ssq'].decode().split()[-3:]]) - TO_CTL
    P = [(v[t], c) for (v, T), c in ((mesh(f['models/shieldsaw/shield.md3']), (150, 150, 150)), (mesh(f['models/rsqav/held_shield.md3']), (90, 220, 90))) for t in T]
    for i, (ax, s) in enumerate((((X, Z, Y), 9), ((X, Y, -Z), 11), (((X + Y) / 2 ** .5, Z, (Y - X) / 2 ** .5), 11))):
        for q, c in sorted(P, key=lambda q: (q[0] @ ax[2]).mean()):
            n = np.cross(q[1] - q[0], q[2] - q[0]); n = n / max(np.linalg.norm(n), 1e-9); cv2.fillConvexPoly(im, np.int32(np.c_[300 + i * 480 + s * (q @ ax[0]), 280 - s * (q @ ax[1])]), [int(v * (.45 + .55 * abs(n @ ax[2]))) for v in c])
        cv2.circle(im, (int(300 + i * 480 + s * (w @ ax[0])), int(280 - s * (w @ ax[1]))), 7, (60, 60, 255), -1)
    cv2.imwrite(out, im)
if __name__ == '__main__': show(sys.argv[2]) if sys.argv[1] == '--show' else main(*sys.argv[1:3])
