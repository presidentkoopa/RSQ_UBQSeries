"""python headset.py <VR engine folder> <doom2.wad>: the REAL SteamVR driver (gl_openvr.cpp) on a pretend headset (tools/fakevr of RS_Engine_throw, built as openvr_api.dll), at 72, 90 and 120
pictures a second at once. The left hand swings at a known speed and way and its trigger opens a little after the top. What the game's scripts are told must be that swing."""
from hidden import launch
import math, os, shutil, subprocess, sys, zipfile
H = os.path.dirname(os.path.abspath(__file__)); E, W, DLL = map(os.path.abspath, sys.argv[1:4]); O = os.path.join(H, 'out_vr').replace('\\', '/'); shutil.rmtree(O, ignore_errors=True); os.makedirs(O)
T = os.path.join(O, 'engine')                                  # a test copy: the pretend dll must never lie beside a game he plays
shutil.copytree(E, T, ignore=lambda d, fs: [f for f in fs if os.path.isdir(os.path.join(d, f)) or not f.lower().endswith(('.exe', '.pk3', '.dll'))]); shutil.copy(DLL, T + '/openvr_api.dll')
with zipfile.ZipFile(O + '/netprobe.pk3', 'w') as z:
    for f in ('zscript.txt', 'mapinfo.txt'): z.write(os.path.join(H, 'netprobe', f), f)
SW = [(4.0, 0, 10, 0, 0), (8.0, 0, -5, 0, .03), (6.0, 25, 20, 0, .05), (6.0, 0, 0, 40, .03)]     # m/s, way left, way up, the HEAD turned left, seconds late
def script(hz):
    L = ['0 hmd 0 1.7 0 0 0 0', '0 right .2 1.2 -.35 0 0 0']; p = [-.2, 1.2, -.35]; t0 = 15.0; f = lambda t: round(t * hz)
    key = lambda t, trig: L.append('%d left %.5f %.5f %.5f 0 0 0 %.3f 0 0 0' % (f(t), *p, trig)); key(0, 0); key(t0 - 2, 0)
    for k, (v, left, up, head, late) in enumerate(SW):
        c = t0 + k * 1.5; w = math.radians(left + head); u = math.radians(up); d = (-math.sin(w) * math.cos(u), math.sin(u), -math.cos(w) * math.cos(u))
        L.append('%d hmd 0 1.7 0 %g 0 0' % (f(c - .9), head)); L.append('%d hmd 0 1.7 0 %g 0 0' % (f(c + .55), head)); key(c - .7, 1); n0 = f(c - .3)
        for n in range(n0, f(c + .3) + 1):
            t = n / hz - c; key(n / hz, max(0., min(1., 1 - (t - late) / .04)))
            for i in range(3): p[i] += d[i] * v * math.exp(-((t + .5 / hz) / .08) ** 2) / hz
        key(c + .4, 0); p[:] = [-.2, 1.2, -.35]; key(c + .5, 0)
    L.append('%d hmd 0 1.7 0 0 0 0' % f(30)); return '\n'.join(L) + '\n'
P = []
for hz in (72, 90, 120):
    open('%s/s%d.txt' % (O, hz), 'w').write(script(hz))
    env = dict(os.environ, FAKEVR_SCRIPT='%s/s%d.txt' % (O, hz), FAKEVR_HZ=str(hz), FAKEVR_SIZE='256', FAKEVR_OUT=O)
    P.append((hz, launch([T + '/qzdoom.exe', '-stdout', '-nostartscreen', '-iwad', W, '-file', O + '/netprobe.pk3', '-config', '%s/v%d.ini' % (O, hz), '-nosound', '-width', '400', '-height', '300', '-nomonsters', '+vid_fullscreen', '0', '+vid_preferbackend', '0',
        '+vid_vsync', '0', '+vr_mode', '10', '+i_pauseinbackground', '0', '+vr_throw_log', '1', '-warp', '1', '+wait 860; quit'], T, '%s/v%d.txt' % (O, hz), env)))
for hz, p in P:
    try: p.wait(55)
    except subprocess.TimeoutExpired: p.kill()
print('asked for (m/s, degrees left of the start, up):', [(v, l + h, u) for v, l, u, h, _ in SW], '\nMAP01 starts facing 90 degrees')
for hz, p in P:
    X = open('%s/v%d.txt' % (O, hz), errors='replace').read() if os.path.exists('%s/v%d.txt' % (O, hz)) else ''; N = [l.split() for l in X.splitlines() if l.startswith('NT:') and 'hand 1 control 1' in l]
    print(hz, 'Hz, exit', p.returncode, end=': ')
    for n in N: x, y, z = map(float, n[10:13]); print('%.2f m/s %+.1f %+.1f' % (math.sqrt(x*x+y*y+z*z), math.degrees(math.atan2(y, x)) - 90, math.degrees(math.asin(z / math.sqrt(x*x+y*y+z*z)))), end=' | ')
    print() if N else print('NO THROWS', X[-700:], '')
