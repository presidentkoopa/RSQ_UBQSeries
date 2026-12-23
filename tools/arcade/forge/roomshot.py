#!/usr/bin/env python3
"""TOOL ONLY. Sets the bar room up for a still (show.py), out of the real models at the places bar.zs, lounge.zs and pool.zs put them, with monsters standing in.
    roomshot.py <out folder>"""
import json, math, os, shutil, struct, sys
import numpy as np
from PIL import Image
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
import neon as K
O = sys.argv[1] + '/'; W = os.environ['WORK'] + '/'; MOD = os.path.join(HERE, '..', '..', '..', 'ArcadeSystems'); M = MOD + '/models/rsqas/'; T = []; C = []; Z = 1.2


def md3(p, fr=0, k=1.2):
    d = open(p, 'rb').read(); o = struct.unpack_from('<i', d, 100)[0]; _, nf, _, nv, nt, ot, _, os_, ox, e = struct.unpack_from('<10i', d, o + 68); tri = np.frombuffer(d, '<i4', nt * 3, o + ot).reshape(-1, 3)[:, ::-1]; uv = np.frombuffer(d, '<f4', nv * 2, o + os_).reshape(-1, 2); x = np.frombuffer(d, '<i2', nv * 4, o + ox + fr * nv * 8).reshape(-1, 4)[:, :3] / 64.; return x * (1, 1, k), tri, uv


def put(k, x, y, turn=0, z=0, pic=None, src=None, **q):
    if not os.path.exists(O + k + '.npz') or os.path.getmtime(O + k + '.npz') < os.path.getmtime(W + k + '.npz'): shutil.copy(W + k + '.npz', O + k + '.npz')
    pic = pic or k + '_lit.png'
    if os.path.exists(W + pic): shutil.copy(W + pic, O + pic)
    T.append(dict(npz=k + '.npz', pic=pic, at=[x, y, z], turn=turn, **q))


def small(k, x, y, z, pic=None, turn=0, fr=0, true=1.2):
    v, t, uv = md3(M + k + '.md3', fr, true); np.savez(O + k + '_s.npz', names=np.array(['m']), m_0=v, m_1=v * 0, m_2=uv, m_3=t); pic = pic or k + '.png'; shutil.copy(M + pic, O + pic); T.append(dict(npz=k + '_s.npz', pic=pic, at=[x, y, z * Z], turn=turn))


def quad(n, pts, uv, pic, img=None):
    if img is not None: img.convert('RGB').save(O + pic)
    np.savez(O + n + '.npz', names=np.array(['m']), m_0=np.array(pts, float) * (1, 1, Z), m_1=np.zeros((4, 3)), m_2=np.array(uv, float), m_3=np.array([(0, 1, 2), (0, 2, 3)])); T.append(dict(npz=n + '.npz', pic=pic))


def who(tier, base, x, y, z=0, big=1.0, face=270, cut=0): C.append((tier, base, x, y, z, big, face, cut))


def turned(c, eye):                                  # the picture the engine would pick: which of the eight sides the eye sees
    tier, base, x, y, z, big, face, cut = c; k = int(((math.degrees(math.atan2(eye[1] - y, eye[0] - x)) - face + 22.5) % 360) // 45) + 1; m = k > 5; d = 10 - k if m else k
    im = None
    for n in ('%s%d' % (base, d), '%s%d%s%d' % (base, d, base[-1], 10 - d), '%s1' % base):
        try: im = K.art(tier, n); break
        except Exception: pass
    im = im.transpose(Image.FLIP_LEFT_RIGHT) if m else im; im = im.crop((0, 0, im.width, int(im.height * (1 - cut)))) if cut else im
    f = 'w_%s_%s%d_%d.png' % (tier, base, k, int(cut * 100)); im.resize((im.width * 6, im.height * 6), Image.NEAREST).save(O + f); return dict(pic=f, at=[x, y, z * Z], h=im.height * 1.1 * big, face=math.degrees(math.atan2(eye[1] - y, eye[0] - x)))


def main():
    H = MOD + '/graphics/rsqas/'; carpet = Image.open(H + 'hall/RQCARPET.png'); a = np.asarray(carpet.convert('RGB').resize((512, 512))); quad('floor_', [(448, 36, 0), (1136, 36, 0), (1136, 248, 0), (448, 248, 0)], [(0, 212 / 256), (688 / 256, 212 / 256), (688 / 256, 0), (0, 0)], 'r_carpet.png', carpet.resize((1024, 1024), Image.LANCZOS))
    wall = Image.open(H + 'hall/RQHVT.png').convert('RGB'); wall = Image.fromarray(np.clip(np.asarray(wall, np.float32) * .55 + np.array((8, 4, 22)), 0, 255).astype(np.uint8)); wall = wall.resize((512, 512), Image.LANCZOS)
    quad('north_', [(488, 248, 0), (1136, 248, 0), (1136, 248, 192), (488, 248, 192)], [(0, 3), (10, 3), (10, 0), (0, 0)], 'r_wall.png', wall); quad('east_', [(1136, 248, 0), (1136, 36, 0), (1136, 36, 192), (1136, 248, 192)], [(0, 3), (3.3, 3), (3.3, 0), (0, 0)], 'r_wall.png'); quad('west_', [(488, 150, 0), (488, 248, 0), (488, 248, 192), (488, 150, 192)], [(0, 3), (1.6, 3), (1.6, 0), (0, 0)], 'r_wall.png'); quad('pil_', [(448, 150, 0), (488, 150, 0), (488, 150, 192), (448, 150, 192)], [(0, 3), (.6, 3), (.6, 0), (0, 0)], 'r_wall.png')
    quad('sill_', [(1124, 36, 0), (460, 36, 0), (460, 36, 16), (1124, 36, 16)], [(0, .25), (10, .25), (10, 0), (0, 0)], 'r_wall.png'); quad('over_', [(1136, 36, 150), (448, 36, 150), (448, 36, 192), (1136, 36, 192)], [(0, .6), (10, .6), (10, 0), (0, 0)], 'r_wall.png'); quad('ceil_', [(448, 36, 192), (1136, 36, 192), (1136, 248, 192), (448, 248, 192)], [(0, 0), (10, 0), (10, 3), (0, 3)], 'r_wall.png')
    L = '/home/claude/lanes/'
    v = Image.open(L + 'arena_from_the_window.png').convert('RGB'); w, h = v.size; v = v.crop((0, int(h * .12), w, h)); quad('view_', [(1500, -330, -60), (84, -330, -60), (84, -330, 330), (1500, -330, 330)], [(0, 1), (1, 1), (1, 0), (0, 0)], 'r_view.png', v)
    for i, (x0, x1) in enumerate(((520, 616), (624, 720))): s = v.crop((int(w * (.22 + .1 * i)), int(h * .25), int(w * (.72 + .1 * i)), int(h * .82))); quad('scr%d' % i, [(x0, 246.4, 124), (x1, 246.4, 124), (x1, 246.4, 180), (x0, 246.4, 180)], [(0, 1), (1, 1), (1, 0), (0, 0)], 'r_scr%d.png' % i, s); [quad('sf%d%d' % (i, j), [(p[0], 246.8, p[1]), (p[2], 246.8, p[1]), (p[2], 246.8, p[3]), (p[0], 246.8, p[3])], [(0, 0)] * 4, 'r_vio%d.png' % i, Image.new('RGB', (4, 4), ((176, 110, 255), (80, 220, 255))[i])) for j, p in enumerate(((x0 - 2, 122, x1 + 2, 182),))]
    b = Image.open(L + 'arena_preview.png').convert('RGB') if os.path.exists(L + 'arena_preview.png') else None
    if b: bw = b.width; quad('board_', [(750, 246.6, 48), (862, 246.6, 48), (862, 246.6, 118), (750, 246.6, 118)], [(0, 1), (1, 1), (1, 0), (0, 0)], 'r_board.png', b.crop((0, 0, bw, int(bw * .75))))
    put('bar', 620, 170, 90); put('register', 510, 172, 90, 31 * Z, flats=dict(screen=[.02, .12, .07]))
    SIT = [('Yellow', 'POSSA', 561, 86), ('Green', 'SPOSA', 669, 282), ('FireBlu', 'TROOA', 705, 104)]; turn = {q[2]: q[3] for q in SIT}          # two watch the screens over the bottles, one has turned his stool to the window
    for x, t in ((525, 80), (561, 0), (597, 118), (633, 62), (669, 0), (705, 0)): put('stool', x, 140, turn.get(x, t))
    G = [526 + 13 * i for i in range(6)] + [649 + 13 * i for i in range(7)]
    for i, x in enumerate(G): small('glass%d' % i, x, 164, 31.1)
    for x in (830, 910, 990): put('booth', x, 72, 180); put('side', x, 48)
    put('pool', 880, 152); put('poolkit', 880, 152, part='lamp'); put('poolkit', 880, 247, 0, part='rack', less=[0, 120, 0]); put('arcade', 1084, 160, **{'not': ['screen']}); T.append(dict(npz='arcade.npz', part='screen', pic='', flats=dict(screen=[.05, .02, .16]), at=[1084, 160, 0])); put('chair', 1050, 160, -90); put('chair', 1118, 160, 90); put('couch', 1014, 222, 180); put('arc', 1062, 236, 180); put('lava', 784, 230); small('lavawax', 784, 230, 0, fr=4); put('monstera', 1112, 226, 120); put('cactus', 1112, 60); put('snake', 968, 236)
    if os.path.exists(W + 'jukebox_lit.png'): put('jukebox', 1118, 110, 90)
    r = np.random.RandomState(2); bz = 22.1 + 1.05 / Z; rows = [(i, j) for i in range(5) for j in range(i + 1)]; order = [1, 9, 2, 10, 8, 3, 11, 7, 14, 4, 5, 13, 15, 6, 12]
    for (i, j), n in zip(rows, order): small('poolball', 880 + 16.6 + i * 1.84, 152 + (j - i / 2) * 2.12, bz, 'poolball%d.png' % n, r.uniform(0, 360), true=1.0)
    small('poolball', 880 - 16.6, 152, bz, 'poolball0.png', true=1.0); put('poolkit', 880 - 18.2, 152, 0, 28.75, part='cue', less=[0, 60, 60])
    who('Purple', 'TROOA', 640, 206, face=265); who('Red', 'BOSSA', 806, 142, big=.95, face=8); who('Cyan', 'SKELA', 918, 206, face=240)
    for tr, n, x, f in SIT: who(tr, n, x, 138, 8, .92, f, .18)
    for tr, n, x, y, f in (('Green', 'BOS2A', 1070, 104, 10), ('Blue', 'TROOA', 1086, 84, 30), ('Yellow', 'CPOSA', 1062, 132, -20)): who(tr, n, x, y, face=f)
    S = [('room_from_the_door', (456, 62, 66), (700, 176, 52), 20), ('room_the_bar', (612, 70, 62), (624, 220, 74), 18), ('room_pool', (806, 92, 72), (886, 156, 30), 26), ('room_the_far_end', (930, 84, 66), (1110, 140, 40), 20), ('room_to_the_window', (690, 232, 78), (800, 20, 34), 18), ('pool_like_the_photo', (820, 108, 62), (884, 154, 22), 34),
         ('room_the_screens', (650, 58, 58), (622, 220, 104), 17), ('one_pool', (812, 96, 50), (878, 148, 20), 30, 'c'), ('one_jukebox', (1066, 92, 44), (1118, 110, 31), 34, 'c'), ('one_glasses', (688, 118, 45), (688, 166, 38), 30, 'cs'), ('one_bar', (786, 92, 62), (640, 176, 54), 22, 'c'), ('one_stools', (742, 108, 48), (650, 150, 26), 26, 'c'), ('one_booth', (862, 118, 48), (836, 60, 24), 28, 'c')]
    seen, pics = {}, set()
    for t_ in T:
        p = t_['pic']
        if p and p.endswith('.png') and os.path.getsize(O + p) > 200000:
            if p not in seen: Image.open(O + p).convert('RGB').save(O + p[:-4] + '.jpg', quality=93); seen[p] = p[:-4] + '.jpg'
            t_['pic'] = seen[p]
    for n, e, t, l, *no in S:
        cc = [turned(c, e) for c in C]; pics.update(c['pic'] for c in cc); json.dump(dict(size=[1800, 1000], sky=[.01, .005, .02], things=[q for q in T if not (no and 's' in no[0] and q['npz'] == 'stool.npz')], cards=[] if no else cc, shots=[dict(name=n, eye=e, to=t, lens=l)]), open(O + n + '.json', 'w'))
    import zipfile
    z = zipfile.ZipFile(O + '../shots.zip', 'w', zipfile.ZIP_DEFLATED); [z.write(O + f, f) for f in sorted({t_['npz'] for t_ in T} | {t_['pic'] for t_ in T if t_['pic']} | pics | {s[0] + '.json' for s in S})]; z.close(); print(os.path.getsize(O + '../shots.zip') // 1000, 'kB')
    print(len(T), 'things', [s[0] for s in S])
if __name__ == '__main__': main()
