"""python net.py <engine folder> <doom2.wad>: two games on this PC in one netgame. Player 1 (the guest) swings his off hand and lets go three times; both games must see the same throws on the
same tics, and their sync logs (tools/netplay/syncdiff.py) must agree."""
from hidden import launch
import math, os, subprocess, sys, zipfile, time
H = os.path.dirname(os.path.abspath(__file__)); E, W = map(os.path.abspath, sys.argv[1:3]); O = os.path.join(H, 'out_net').replace('\\', '/'); os.makedirs(O, exist_ok=True)
for f in os.listdir(O): os.remove(O + '/' + f)
with zipfile.ZipFile(O + '/netprobe.pk3', 'w') as z:
    for f in ('zscript.txt', 'mapinfo.txt'): z.write(os.path.join(H, 'netprobe', f), f)
def row(n, x, trig): return '%d 384 -128 704 0 0 0 %d 128 704 0 0 0 656 0 0 0 0 0 %d 1 %d 0 0 0 0 0' % (n, x, trig, 5 if trig > 127 else 1)
R = ['# vrreplay 1', '# three throws']; R.append(row(60, 200, 0))
for peak in (3, 6, 9):                                           # m/s: a bell, let go a tic past the top
    x = 200.; R.append(row(20, 200, 255))
    for t in range(-6, 7):
        x += peak * math.exp(-(t / 2.8) ** 2) * 34 / 35 * 16; R.append(row(1, round(x), 255 if t < 1 else 0))
    R.append(row(30, round(x), 0))
R.append(row(600, 200, 0)); open(O + '/hands.txt', 'w').write('\n'.join(R) + '\n')
P = []
for i in range(2):
    net = ['-host', '2', '-port', '5029', '-netautostart', '2'] if i == 0 else ['-join', '127.0.0.1:5029']
    P.append(launch([E + '/qzdoom.exe', '-stdout', '-nostartscreen', '-iwad', W, '-file', O + '/netprobe.pk3', '-config', '%s/p%d.ini' % (O, i), '-nosound', '-width', '400', '-height', '300', '-nomonsters', *net,
        '+vid_fullscreen', '0', '+vr_mode', '0', '+i_pauseinbackground', '0', '+cl_capfps', '1', '+vid_maxfps', '35', *(['+vr_replay_play', O + '/hands.txt'] if i else []), '+vr_throw_log', '1', '+vr_synclog', '%s/p%d.sync' % (O, i), '-warp', '1', '-skill', '3', '+wait 420; quit'], E, '%s/p%d.txt' % (O, i)))
    time.sleep(1.5)
for p in P:
    try: p.wait(55)
    except subprocess.TimeoutExpired: p.kill()
L = [[l.strip() for l in open('%s/p%d.txt' % (O, i), errors='replace') if l.startswith(('NT:', 'VRTHROW'))] for i in range(2)]
N = [[l for l in x if l.startswith('NT:')] for x in L]
for i in range(2): print('machine', i, *L[i], sep='\n   ')
print('BOTH SAW THE SAME', len(N[0]), 'THROWS' if N[0] and N[0] == N[1] else 'NO: THEY DIFFER')
if not N[0]: print(open(O + '/p0.txt', errors='replace').read()[-900:], '\n----\n', open(O + '/p1.txt', errors='replace').read()[-600:])
S = os.path.join(os.environ.get('RS_ENGINE', 'RS_Engine'), 'tools', 'netplay', 'syncdiff.py')
if os.path.exists(O + '/p1.sync'): print(subprocess.run([sys.executable, S, O + '/p0.sync', O + '/p1.sync'], capture_output=True, text=True).stdout[-500:])
