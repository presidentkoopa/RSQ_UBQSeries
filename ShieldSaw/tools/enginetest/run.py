"""python run.py <engine folder> <doom2.wad> <original ShieldSaw folder>: the scenes of probe/ in two games at once, hidden, each with an ini of its own.
 fixed     this ShieldSaw as it ships
 original  RSQ ShieldSaw, untouched, for comparison"""
import os, sys, struct, subprocess, zipfile, tempfile, shutil
H = os.path.dirname(os.path.abspath(__file__)); E, W, ORIG = map(os.path.abspath, sys.argv[1:4]); SRC = os.path.join(H, '..', '..')
O = os.path.join(H, 'out'); shutil.rmtree(O, ignore_errors=True); os.makedirs(O)
def room():
    v = [(-1500, -1500), (-1500, 1500), (1500, 1500), (1500, -1500)]
    t = 'namespace="zdoom";\n' + ''.join('vertex{x=%d;y=%d;}\n' % p for p in v) + ''.join('linedef{v1=%d;v2=%d;sidefront=%d;blocking=true;}\nsidedef{sector=0;texturemiddle="STARTAN3";}\n' % (i, (i + 1) % 4, i) for i in range(4))
    t += 'sector{heightfloor=0;heightceiling=512;texturefloor="FLOOR0_1";textureceiling="FLOOR0_1";lightlevel=200;}\nthing{x=0;y=0;angle=0;type=1;skill1=true;skill2=true;skill3=true;skill4=true;skill5=true;single=true;coop=true;dm=true;class1=true;}\n'
    L = [(b'TROOM', b''), (b'TEXTMAP', t.encode()), (b'ENDMAP', b'')]; d = b''; r = b''
    for n, b in L: r += struct.pack('<ii8s', 12 + len(d), len(b), n); d += b
    return b'PWAD' + struct.pack('<ii', 3, 12 + len(d)) + d + r
def pack(src, out):
    with zipfile.ZipFile(out, 'w', zipfile.ZIP_DEFLATED) as z:
        for d, ds, fs in os.walk(src):
            ds[:] = [x for x in ds if x not in ('tools', 'docs', '__pycache__')]
            for f in fs:
                n = os.path.relpath(os.path.join(d, f), src).replace(os.sep, '/'); b = open(os.path.join(d, f), 'rb').read()
                if not f.startswith('.'): z.writestr(n, b)
pack(os.path.join(H, 'probe'), O + '/probe.pk3')
with zipfile.ZipFile(O + '/probe.pk3', 'a') as z: z.writestr('maps/troom.wad', room())
pack(SRC, O + '/fixed.pk3'); pack(ORIG, O + '/original.pk3')
from hidden import launch
P = []
for n in ('fixed', 'original'):
    log = '%s/%s.log' % (O.replace('\\', '/'), n)
    P.append((n, log, launch([os.path.join(E, 'qzdoom.exe'), '-stdout', '-nostartscreen', '-nosound', '-iwad', W, '-file', '%s/%s.pk3' % (O, n), O + '/probe.pk3', '-config', '%s/%s.ini' % (O, n), '-width', '640', '-height', '400', '+vid_fullscreen', '0', '+vr_mode', '0', '+vid_preferbackend', '0',
        '+vr_testhands', '1', '+ssq_debug', '1', '+vr_throw_log', '1', '+i_pauseinbackground', '0', '+map', 'TROOM', '+wait 900; quit'], E, log)))
for n, log, p in P:
    try: rc = p.wait(45)
    except subprocess.TimeoutExpired: p.kill(); rc = 'stopped at 45 s'
    s = open(log, errors='replace').read().splitlines()
    print('=====', n, 'exit', rc, '| lines', len(s))
    if not any('T: DONE' in l for l in s): print('   NOT FINISHED. Its last words:', *s[-6:], sep='\n      ')
    for l in s:
        if l.startswith('T:') or any(k in l for k in ('trigger let go', 'rror', 'VM ', 'Unknown', 'THROW', 'VRTHROW')): print('  ', l[:190])
