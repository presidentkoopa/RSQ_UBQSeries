#!/usr/bin/env python3
"""TOOL ONLY. The original tools' sprites and sounds that RSQ Gadgets keeps, taken unchanged out of the eleven packs the owner sent
(2026-12-23 00:07) under names of our own, so no other mod's lumps are replaced.   assets.py [folder of the unpacked packs]"""
import glob, os, struct, sys, zipfile, zlib
SRC = sys.argv[1] if len(sys.argv) > 1 else '/home/claude/tools11'; TO = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')


def lumps(p):
    if p.endswith('.wad'):
        b = open(p, 'rb').read(); n, o = struct.unpack_from('<ii', b, 4); q = [(struct.unpack_from('<ii', b, o + i * 16), b[o + i * 16 + 8:o + i * 16 + 16].split(b'\0')[0].decode('latin1')) for i in range(n)]; return {k: b[a:a + s] for (a, s), k in q}
    z = zipfile.ZipFile(p); return {os.path.splitext(os.path.basename(i))[0]: z.read(i) for i in z.namelist() if '/' in i}


L = {k: lumps(glob.glob(os.path.join(SRC, k))[0]) for k in ('SentryGun/*.wad', 'HoloDecoy/HoloDoomguy.pk3', 'PortableTeleportDevice/*.pk3', 'DeployableShield/*.wad', 'SpringMine/*.wad', 'Beacon/*.wad', 'MissilePod/*.wad', 'FlameTurret/*.wad', 'ElectricPod/*.wad', 'Swarmers/*.wad')}
SE, HO, TE, SH, MI, BE, MP, FT, EP, SW = L.values()
chunk = lambda t, d: struct.pack('>I', len(d)) + t + d + struct.pack('>I', zlib.crc32(t + d))
CLEAR = b'\x89PNG\r\n\x1a\n' + chunk(b'IHDR', struct.pack('>IIBBBBB', 1, 1, 8, 6, 0, 0, 0)) + chunk(b'IDAT', zlib.compress(b'\0\0\0\0\0')) + chunk(b'IEND', b'')     # one clear pixel: a frame that is only ever a model
S = {'QGAIA0': SE['SENBA0'], 'QGAIB0': HO['VHDGA0'], 'QGAIC0': SH['DEPSA0'], 'QGAID0': MI['SPMNA0'], 'QGAIE0': TE['VPTDA0'], 'QGAIF0': TE['VPTEA0']}
for k, d in HO.items():
    if k[:4] == 'VHDG' and k[4] in 'FGH' and k[5].isdigit(): S['QGAV' + k[4:]] = d                       # the hologram: F and G are what it does with its hand, H stands
for i, c in enumerate('ABCDEF'): S['QGAX%s0' % c] = SE['XPL1%s0' % c]
for c in 'ABCDEFGH': S['QGAF%s0' % c] = SH['FHIT%s0' % c]
for c in 'ABCDE': S['QGAE%s0' % c] = SH['DEPS%s0' % c]
for i, c in enumerate('ABCDEFGH'): S['QGAM%s0' % c] = MI['SPMN%s0' % ('AD'[i] if i < 2 else 'B')]
S['QGAPA0'], S['QGAPB0'], S['QGADA0'], S['QGADB0'] = TE['VPTBA0'], TE['VPTBE0'], HO['VHDGA0'], HO['VHDGC0']
S.update({'QGAIG0': SE['SENBB0'], 'QGAIH0': MP['MSPDA0'], 'QGAII0': FT['FLTRE0'], 'QGAIJ0': EP['ELPDA0'], 'QGAIK0': SW['SHDDA0'], 'QGAIL0': BE['BEACA0'], 'QGAOA0': SW['SPMTA0']})
for c in 'ABCDE': S['QGAB%s0' % c], S['QGAU%s0' % c] = SW['SHDDA0'], FT['TFLM%s0' % c]
for k, d in MP.items():
    if k[:4] == 'PMSL': S['QGAR' + k[4:]] = d                       # the missile
for i in range(17): S['QGAS%s0' % chr(65 + i)] = SE['SENBA0'] if i < 10 else SE['SENTC0']
for n, k in (('QGAH', 14), ('QGAK', 4), ('QGAL', 3), ('QGAN', 3), ('QGAY', 1), ('QGAG', 12), ('QGAW', 7), ('QGAT', 1), ('QGAC', 1), ('QGAJ', 10)):
    for i in range(k): S['%s%s0' % (n, chr(65 + i))] = CLEAR


def mend(d):                                # the spring mine's pictures carry a wrong checksum on their offsets: the same chunks, summed again
    o, i = d[:8], 8
    while i < len(d): n = struct.unpack_from('>I', d, i)[0]; o += chunk(d[i + 4:i + 8], d[i + 8:i + 8 + n]); i += 12 + n
    return o


S = {k: mend(d) for k, d in S.items()}
W = {'QGAFIRE': SE['DSSENTFI'], 'QGAPING': SE['DSSENTID'], 'QGADIE': SE['DSSENTDI'], 'QGAHON': HO['VHDGON'], 'QGAHOFF': HO['VHDGOFF'], 'QGAGO': TE['VPTACTIV'], 'QGANO': TE['VPTFAIL'], 'QGASON': SH['DSFRCON'], 'QGASOFF': SH['DSFRCOFF'], 'QGASLOP': SH['DSFRCLOP'],
     'QGARKT': MP['VRKTLNCH'], 'QGAFLAM': FT['TRFLMS'], 'QGASHOK': EP['PODELECT'], 'QGABRST': SW['SHPODEXP'], 'QGAMITE': SW['SHDPFLY'], 'QGASLIC': SW['SHDPHIT'],
     'QGASET1': MI['SMNSET1'], 'QGASET2': MI['SMNSET2'], 'QGALEAP': MI['MINLNCH'], 'QGACLNK': MI['MINBNC'], 'QGAGET': MI['SMINGET'], 'QGABANG': MI['SPRNMNXP']}
for i in range(1, 8): W['QGAVOX%d' % i] = HO['VHDGVOX%d' % i]
for i in range(1, 4): W['QGAZAP%d' % i] = SH['DSZAPHT%d' % i]
for d, m in (('sprites', S), ('sounds', W)):
    f = os.path.join(TO, d, 'rsqga'); os.makedirs(f, exist_ok=True)
    for k, b in m.items(): open(os.path.join(f, k + ('.png' if d == 'sprites' else '.flac' if b[:4] == b'fLaC' else '.ogg')), 'wb').write(b)
    print(d, len(m))
