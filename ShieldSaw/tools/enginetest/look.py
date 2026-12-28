"""python look.py <engine folder> <doom2.wad>: pictures of the shield in the real game, hidden: out_look/look.jpg"""
import os, shutil, subprocess, sys, zipfile; from hidden import launch
H = os.path.dirname(os.path.abspath(__file__)); E, W = map(os.path.abspath, sys.argv[1:3]); O = os.path.join(H, 'out_look').replace('\\', '/'); shutil.rmtree(O, ignore_errors=True); os.makedirs(O)
s = open('run.py').read(); ns = {}; exec('import struct\n' + s[s.index('def room'):s.index('def pack')], ns)
with zipfile.ZipFile(O + '/looks.pk3', 'w') as z:
    for f in ('zscript.txt', 'mapinfo.txt'): z.write('looks/' + f, f)
    z.writestr('maps/troom.wad', ns['room']())
at = [(60, 'front'), (112, 'front_open'), (150, 'back'), (194, 'back_open'), (247, 'disc_a'), (269, 'disc_b')]; cmd, t = '', 0
for k, n in at: cmd += 'wait %d; screenshot %s/%s.png; ' % (k - t, O, n); t = k
p = launch([E + '/qzdoom.exe', '-stdout', '-nostartscreen', '-nosound', '-iwad', W, '-file', H + '/../../../pk3/RS_ENGINESAW.pk3', O + '/looks.pk3', '-config', O + '/l.ini', '-width', '900', '-height', '700', '+vid_fullscreen', '0', '+vid_preferbackend', '0', '+vr_mode', '0', '+vr_testhands', '1', '+ssq_held_world', '1',
            '+i_pauseinbackground', '0', '+screenblocks', '12', '+crosshair', '0', '+con_notifytime', '0', '+wipetype', '0', '+gl_texture_filter', '4', '+fov', '70', '+map', 'TROOM', '+' + cmd + 'wait 5; quit'], E, O + '/log.txt')
try: print('exit', p.wait(45))
except subprocess.TimeoutExpired: p.kill(); print('stopped')
print([l.strip()[:200] for l in open(O + '/log.txt', errors='replace') if any(k in l for k in ('rror', 'abort', 'nknown', 'not found'))][:10]); print(os.listdir(O))
