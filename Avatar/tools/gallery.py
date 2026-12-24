#!/usr/bin/env python3
"""THE README'S PICTURES OF THE OUTFITS, drawn without the game from the pack's own pieces, skins and shaders (moderngl).
    python3 tools/gallery.py <a Companion folder> <out folder>        writes outfits_slayer.jpg, outfits_doomguy.jpg, outfits_hero.jpg
How he stands is RSQ Companion's own rule (its tools/look.py)."""
import os, re, struct, sys
import numpy as np, moderngl
from PIL import Image, ImageDraw, ImageFont
HERE = os.path.dirname(os.path.abspath(__file__)); j = lambda *p: os.path.join(HERE, '..', *p); CO = os.path.abspath(sys.argv[1]); OUT = sys.argv[2]; os.makedirs(OUT, exist_ok=True)
sys.path.insert(0, HERE); sys.path.insert(0, os.path.join(CO, 'tools'))
import look, looks, outfits
BG = (14, 13, 18); FONT = lambda s: ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf', s)
fits = open(j('zscript/rsqav/fits.zs')).read(); LIVE = [int(x) for x in re.search(r'static const int T\[\] = \{([^}]*)\}', fits)[1].split(',')]
NAMES = re.findall(r'\t(\d+), "([^"]+)"', re.search(r'OptionValue "RSQAV_Outfit"\n\{(.*?)\n\}', open(j('MENUDEF.txt')).read(), re.S)[1])
def md3(p, fr=0):
    d = open(p, 'rb').read(); o = struct.unpack('<i', d[100:104])[0]; ns = struct.unpack('<i', d[84:88])[0]; r = []
    for _ in range(ns):
        nf, nsh, nv, nt, ot, osh, ost, ox, oe = struct.unpack('<9i', d[o + 72:o + 108]); fr_ = min(fr, nf - 1)
        v = np.frombuffer(d, '<i2', nv * 4, o + ox + fr_ * nv * 8).reshape(nv, 4)[:, :3] / 64.0; T = np.frombuffer(d, '<u4', nt * 3, o + ot).reshape(-1, 3); uv = np.frombuffer(d, '<f4', nv * 2, o + ost).reshape(nv, 2); r.append((v, T, uv)); o += oe
    return r
def body(kind):
    """[(which skin: 'b' the body's, 'h' the hands')] with place, facing, picture spot"""
    P, sc, _ = look.pose(kind, 0.0, 0, 0, 0); G = {'b': ([], [], [], []), 'h': ([], [], [], [])}; n = {'b': 0, 'h': 0}
    for pc in P:
        name, at, ax, fr = pc[:4]; s = pc[4] if len(pc) > 4 else sc; k = 'h' if name[:5] in ('gaunt', 'hand_') else 'b'
        A = np.array([[a.x, a.y, a.z] for a in ax]); o = np.array([at.x, at.y, at.z])
        for v, T, uv in md3(os.path.join(CO, 'models/rsqco', 'dg' if kind else 'av', name + '.md3'), fr):
            w = v @ A * s + o; f = np.cross(w[T[:, 1]] - w[T[:, 0]], w[T[:, 2]] - w[T[:, 0]]); N = np.zeros_like(w); [np.add.at(N, T[:, i], f) for i in range(3)]
            N /= np.maximum(np.linalg.norm(N, axis=1), 1e-9)[:, None]
            if (N * (w - w.mean(0))).sum(1).mean() < 0: N = -N
            g = G[k]; g[0].append(w); g[1].append(N); g[2].append(uv); g[3].append(T + n[k]); n[k] += len(w)
    return {k: tuple(np.concatenate(x) for x in g) for k, g in G.items()}
ctx = moderngl.create_context(standalone=True, backend='egl', require=330); ctx.enable(moderngl.DEPTH_TEST); TEX = {}; PR = {}
def tex(f):
    if f not in TEX:
        i = Image.open(j(f)).convert('RGBA'); t = ctx.texture(i.size, 4, i.tobytes()); t.build_mipmaps(); t.anisotropy = 8; TEX[f] = t
    return TEX[f]
VS = '''#version 330
in vec3 p; in vec3 n; in vec2 u; out vec4 vTexCoord, pixelpos, vWorldNormal; uniform mat4 M;
void main() { vTexCoord = vec4(u, 0, 0); pixelpos = vec4(p.x, p.z, p.y, 1); vWorldNormal = vec4(n.x, n.z, n.y, 0); gl_Position = M * vec4(p, 1.0); }'''
def prog(l, k):
    if (l, k) in PR: return PR[l, k]
    head = '''#version 330
#define LOOK %d
#define HARD %d
struct Material { vec4 Base; vec4 Bright; vec4 Glow; vec3 Normal; vec3 Specular; float Glossiness; float SpecularLevel; };
in vec4 vTexCoord; in vec4 pixelpos; in vec4 vWorldNormal; out vec4 o; uniform float timer; uniform vec4 uCameraPos; uniform vec3 key; uniform sampler2D tex, BODYMAP, LOOKNOISE;
vec4 getTexel(vec2 st) { return texture(tex, st); }
void SetMaterialProps(inout Material m, vec2 st) { m.Base = getTexel(st); m.Normal = normalize(vWorldNormal.xyz); m.Bright = vec4(0.0); m.Glow = vec4(0.0); }
''' % (l, k)
    c = looks.code() if l else 'void SetupMaterial(inout Material m) { SetMaterialProps(m, vTexCoord.st); }'
    PR[l, k] = ctx.program(vertex_shader=VS, fragment_shader=head + c + '''
void main() { Material m; SetupMaterial(m); vec3 n = normalize(vWorldNormal.xyz); float d = max(dot(n, key), 0.0), f = max(dot(n, vec3(-key.x, 0.1, key.z)), 0.0), up = 0.5 + 0.5 * n.y; float lit = 0.42 + 0.70 * d + 0.18 * f + 0.14 * up; o = vec4(m.Base.rgb * max(vec3(lit), m.Bright.rgb * 1.1), 1.0); }''')
    return PR[l, k]
MESH = {}
def draw(kind, fit, W, H, yaw=-24.0, S=2, at=3.3):
    """one man in one outfit"""
    if dict(NAMES).get(str(fit)) == 'Glitch' and at == 3.3:            # (it tears now and then: the moment it tears most)
        C = [draw(kind, fit, W, H, yaw, 1, 4.01 + .23 * i) for i in range(40)]; D = [np.abs(np.asarray(c, float) - np.asarray(C[0], float)).sum() for c in C]; m = min(range(40), key=lambda i: sum(np.abs(np.asarray(C[i], float) - np.asarray(c, float)).sum() for c in C[::4]))
        D = [np.abs(np.asarray(c, float) - np.asarray(C[m], float)).sum() for c in C]; return draw(kind, fit, W, H, yaw, S, 4.01 + .23 * int(np.argmax(D)))
    if kind not in MESH: MESH[kind] = body(kind)
    n, stem = int(fit), re.search(r'T\[\] = \{([^}]*)\}', fits)[1].replace('"', '').replace(' ', '').split(','); live = LIVE[n - len(stem)] if n >= len(stem) else 0
    l, k = looks.LOOKS[live - 1][1:] if live else (0, 0); D = 'models/rsqavdg/doomguy' if kind else 'models/rsqav/rsqav'
    pic = {'b': D + '.png', 'h': 'models/rsqav/rsqav_dgh.png' if kind else D + '.png'} if n == 0 or live else {'b': 'models/rsqav/fit/rqf_%s_%s.jpg' % (stem[n], 'd' if kind else 'm'), 'h': 'models/rsqav/fit/rqf_%s_%s.jpg' % (stem[n], 'g' if kind else 'm')}
    fb = ctx.framebuffer([ctx.texture((W * S, H * S), 4)], ctx.depth_renderbuffer((W * S, H * S))); fb.use(); fb.clear(*[c / 255 for c in BG], 1)
    b = np.concatenate([MESH[kind][q][0] for q in 'bh']); lo, hi = b.min(0), b.max(0); mid = (lo + hi) / 2; a = np.radians(yaw); c, s = np.cos(a), np.sin(a); h = (hi[2] - lo[2]) * 1.06; w = h * W / H
    # he looks along +x; the eye is in front of him, a little to one side
    R = np.array([[-s, c, 0], [0, 0, 1], [c, s, 0]]); M = np.eye(4); M[:3, :3] = np.diag([2 / w, 2 / h, -1 / 200]) @ R; M[:3, 3] = -M[:3, :3] @ mid
    eye = mid + np.array([c, s, .15]) * 160; q = np.array([c, s, 0]) * .75 + np.array([s, -c, 0]) * .45 + np.array([0, 0, .55]); q /= np.linalg.norm(q)
    for g in 'bh':
        p = prog(l, k); P, N, U, I = MESH[kind][g]; put = lambda n_, v: n_ in p and setattr(p[n_], 'value', v)
        p['M'].write(M.T.astype('f4').tobytes()); put('timer', at); put('uCameraPos', (eye[0], eye[2], eye[1], 1)); put('key', (q[0], q[2], q[1])); put('tex', 0); put('BODYMAP', 1); put('LOOKNOISE', 2)
        tex(pic[g]).use(0); tex('models/rsqavdg/doomguy_m.png' if kind and g == 'b' else 'models/rsqav/rsqav_m.png').use(1); tex('models/rsqav/look_n.png').use(2)
        vb = ctx.buffer(np.hstack([P, N, U]).astype('f4').tobytes()); ctx.vertex_array(p, [(vb, '3f 3f 2f', 'p', 'n', 'u')], ctx.buffer(I.astype('i4').tobytes())).render()
    im = Image.frombytes('RGB', (W * S, H * S), fb.read(components=3)).transpose(Image.FLIP_TOP_BOTTOM).resize((W, H), Image.LANCZOS); fb.release(); return im
def thing(parts, pic, map_, l, k, W, H, R, S=3, at=3.3, k_=1.12):
    """some pieces (file, frame, moved by) seen along R's last row"""
    P, N, U, I, n = [], [], [], [], 0
    for f, fr, off in parts:
        for v, T, uv in md3(j(f), fr):
            w = v + off; q = np.cross(w[T[:, 1]] - w[T[:, 0]], w[T[:, 2]] - w[T[:, 0]]); m = np.zeros_like(w); [np.add.at(m, T[:, i], q) for i in range(3)]; m /= np.maximum(np.linalg.norm(m, axis=1), 1e-9)[:, None]
            if (m * (w - w.mean(0))).sum(1).mean() < 0: m = -m
            P.append(w); N.append(m); U.append(uv); I.append(T + n); n += len(w)
    P, N, U, I = map(np.concatenate, (P, N, U, I)); P = P @ R.T; N = N @ R.T; mid = (P.max(0) + P.min(0)) / 2; e = P.max(0) - P.min(0); s = 2 / (k_ * max(e[0] * H / W, e[1])); P = P - mid
    fb = ctx.framebuffer([ctx.texture((W * S, H * S), 4)], ctx.depth_renderbuffer((W * S, H * S))); fb.use(); fb.clear(*[c / 255 for c in BG], 1); p = prog(l, k); put = lambda n_, v: n_ in p and setattr(p[n_], 'value', v)
    M = np.diag([s * H / W, s, -1 / 200, 1]); p['M'].write(M.T.astype('f4').tobytes()); q = np.array([-.45, .6, .75]); q /= np.linalg.norm(q); put('timer', at); put('uCameraPos', (0, 60, 0, 1)); put('key', (q[0], q[2], q[1])); put('tex', 0); put('BODYMAP', 1); put('LOOKNOISE', 2)
    tex(pic).use(0); tex(map_).use(1); tex('models/rsqav/look_n.png').use(2)
    vb = ctx.buffer(np.hstack([P, N, U]).astype('f4').tobytes()); ctx.vertex_array(p, [(vb, '3f 3f 2f', 'p', 'n', 'u')], ctx.buffer(I.astype('i4').tobytes())).render()
    im = Image.frombytes('RGB', (W * S, H * S), fb.read(components=3)).transpose(Image.FLIP_TOP_BOTTOM).resize((W, H), Image.LANCZOS); fb.release(); return im
def turn(yaw, pitch):
    """the eye goes round the thing (x ahead of it, z up): rows are the picture's right, up, and toward the eye"""
    a, b = np.radians(yaw), np.radians(pitch); f = np.array([np.cos(a) * np.cos(b), np.sin(a) * np.cos(b), np.sin(b)]); r_ = np.cross([0, 0, 1], f); r_ /= np.linalg.norm(r_); return np.array([r_, np.cross(f, r_), f])
def roll(d): c, s = np.cos(np.radians(d)), np.sin(np.radians(d)); return np.array([[c, -s, 0], [s, c, 0], [0, 0, 1]])
def label(im, x, y, w, t, size=15, col=(226, 224, 214)):
    d = ImageDraw.Draw(im); t = re.sub(r" \(Doom's player \d\)", '', t); f = FONT(size)
    while d.textlength(t, font=f) > w - 6: size -= 1; f = FONT(size)
    d.text((x + (w - d.textlength(t, font=f)) / 2, y), t, font=f, fill=col)
if __name__ == '__main__':
    W, H, L = 176, 330, 28
    for kind, name in ((0, 'slayer'), (1, 'doomguy')):
        S = Image.new('RGB', (W * 9, (H + L) * 4 + 8), BG)
        for i, (n, t) in enumerate(NAMES): x, y = (i % 9) * W, (i // 9) * (H + L) + 4; S.paste(draw(kind, n, W, H), (x, y)); label(S, x, y + H + 4, W, t, col=(255, 196, 70) if int(n) >= 30 else (226, 224, 214))
        S.save(os.path.join(OUT, 'outfits_%s.jpg' % name), quality=90)
    hero = [(1, 0, 28), (0, 3, 22), (1, 17, 12), (0, 30, 5), (0, 0, 0), (1, 35, -5), (0, 21, -12), (1, 20, -22), (0, 25, -28)]; W, H = 178, 420; S = Image.new('RGB', (W * len(hero), H + 16), BG)
    for i, (kd, n, yw) in enumerate(hero): S.paste(draw(kd, n, W, H, yaw=yw), (i * W, 8))
    S.save(os.path.join(OUT, 'outfits_hero.jpg'), quality=92); P = Image.new('RGB', (560, 640), BG); [P.paste(draw(kd, 20, 280, 620, yaw=yw), (i * 280, 10)) for i, (kd, yw) in enumerate(((0, 18), (1, -18)))]; P.save(os.path.join(OUT, 'santa.jpg'), quality=92); print(os.listdir(OUT))
    A = [('Open', 0), ('At ease', 1), ('Fist', 3), ('Point', 4), ('Pinch', 7), ('The finger', 8), ('Thumbs up', 9)]; W, H = 228, 250; S = Image.new('RGB', (W * len(A), H + 34), BG)
    for i, (n, fr) in enumerate(A): S.paste(thing([('models/rsqav/hand_r.md3', fr, 0)], 'models/rsqav/rsqav.png', 'models/rsqav/rsqav_m.png', 0, 0, W, H, roll(118 if fr == 8 else 0) @ turn(-60, 20)), (i * W, 4)); label(S, i * W, H + 8, W, n)
    S.save(os.path.join(OUT, 'hand_poses.jpg'), quality=92)
    low = min(v[:, 2].min() for v, _, _ in md3(j('models/rsqav/uarm_r.md3'))) * .93; arm = [('models/rsqav/uarm_r.md3', 0, 0), ('models/rsqav/farm_r.md3', 0, np.array([0, 0, low]))]
    B = [('Berserk', 1, 1), ('Level up', 2, 0), ('Near death', 3, 1), ('Fire', 4, 1), ('Lightning', 5, 1), ('Acid', 6, 1), ('Invulnerable', 7, 0)]; S = Image.new('RGB', (W * len(B), 330 + 34), BG)
    for i, (n, l, k) in enumerate(B): S.paste(thing(arm, 'models/rsqav/rsqav.png', 'models/rsqav/rsqav_m.png', l, k, W, 330, turn(-60, 8)), (i * W, 4)); label(S, i * W, 338, W, n)
    S.save(os.path.join(OUT, 'arm_looks.jpg'), quality=92)
