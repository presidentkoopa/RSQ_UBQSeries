#!/usr/bin/env python3
"""TOOL ONLY. Bowling and ski ball drawn from their own models by their own shaders (GLES 3.1 through EGL, no window, no game started).
    lanes_look.py out.png ex,ey,ez,tx,ty,tz,fov [bowl|ski|parts]      places in map units, heights true"""
import ctypes as C, math, os, re, struct, sys
import numpy as np
from PIL import Image
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE); import lanes as K
os.environ.setdefault('EGL_PLATFORM', 'surfaceless'); os.environ.setdefault('LIBGL_ALWAYS_SOFTWARE', '1')
E = C.CDLL('libEGL.so.1'); GL = C.CDLL('libGLESv2.so.2'); E.eglGetDisplay.restype = E.eglCreateContext.restype = E.eglCreatePbufferSurface.restype = C.c_void_p; E.eglGetProcAddress.restype = C.c_void_p
W, H = 1280, 760
def start():
    d = C.c_void_p(E.eglGetDisplay(None)); a, b = C.c_int(), C.c_int(); assert E.eglInitialize(d, C.byref(a), C.byref(b)); cf = C.c_void_p(); n = C.c_int(); at = (C.c_int * 13)(0x3033, 1, 0x3040, 0x40, 0x3024, 8, 0x3023, 8, 0x3022, 8, 0x3025, 24, 0x3038); assert E.eglChooseConfig(d, at, C.byref(cf), 1, C.byref(n)) and n.value
    E.eglBindAPI(0x30A0); x = C.c_void_p(E.eglCreateContext(d, cf, None, (C.c_int * 5)(0x3098, 3, 0x30FB, 1, 0x3038))); s = C.c_void_p(E.eglCreatePbufferSurface(d, cf, (C.c_int * 5)(0x3057, W * 2, 0x3056, H * 2, 0x3038))); assert E.eglMakeCurrent(d, s, s, x)
VS = """#version 310 es
precision highp float; layout(location=0) in vec3 P; layout(location=1) in vec3 N; layout(location=2) in vec2 U; uniform mat4 M, VP; out vec4 vTexCoord; out vec4 pixelpos; out vec4 vWorldNormal;
void main() { vec4 w = M * vec4(P, 1.0); pixelpos = vec4(w.x, w.z, w.y, 1.0); vec3 n = mat3(M) * N; vWorldNormal = vec4(n.x, n.z, n.y, 0.0); vTexCoord = vec4(U, 0.0, 1.0); gl_Position = VP * vec4(w.x, w.y, w.z * 1.2, 1.0); }"""
FS = """#version 310 es
precision highp float; precision highp sampler2D; in vec4 vTexCoord; in vec4 pixelpos; in vec4 vWorldNormal; uniform vec4 uCameraPos; uniform float timer; uniform sampler2D tex; uniform sampler2D glowmask; uniform sampler2D spill; out vec4 O;
struct Material { vec4 Base; vec3 Normal; }; vec4 getTexel(vec2 st) { return texture(tex, st); }
%s
void main() { Material m; SetupMaterial(m); if (m.Base.a < 0.1) discard; O = m.Base; }"""
PLAIN = 'void SetupMaterial(inout Material m) { m.Base = getTexel(vTexCoord.st); }'
PR, TX = {}, {}
def prog(f):
    if f in PR: return PR[f]
    p = GL.glCreateProgram()
    for k, src in ((0x8B31, VS), (0x8B30, FS % (open(os.path.join(K.MOD, f)).read() if f else PLAIN))):
        s = GL.glCreateShader(k); q = C.c_char_p(src.encode()); GL.glShaderSource(s, 1, C.byref(q), None); GL.glCompileShader(s); ok = C.c_int(); GL.glGetShaderiv(s, 0x8B81, C.byref(ok))
        if not ok.value: b = C.create_string_buffer(4000); GL.glGetShaderInfoLog(s, 4000, None, b); raise SystemExit('%s: %s' % (f, b.value.decode()))
        GL.glAttachShader(p, s)
    GL.glLinkProgram(p); PR[f] = p; return p
def tex(f):
    if f in TX: return TX[f]
    a = np.asarray(Image.open(f).convert('RGBA')); t = C.c_uint(); GL.glGenTextures(1, C.byref(t)); GL.glBindTexture(0xDE1, t); GL.glTexImage2D(0xDE1, 0, 0x8058, a.shape[1], a.shape[0], 0, 0x1908, 0x1401, a.ctypes.data_as(C.c_void_p)); GL.glGenerateMipmap(0xDE1); GL.glTexParameteri(0xDE1, 0x2801, 0x2703); GL.glTexParameteri(0xDE1, 0x2800, 0x2601); TX[f] = t.value; return t.value
def read(fn):
    b = open(os.path.join(K.OUT, fn + '.md3'), 'rb').read(); ns = struct.unpack('<i', b[84:88])[0]; so = struct.unpack('<i', b[100:104])[0]; o = []
    for _ in range(ns):
        nf, sh, nv, nt, ot, os_, ouv, ov, oe = struct.unpack('<9i', b[so + 72:so + 108]); t = np.frombuffer(b, '<i4', nt * 3, so + ot).astype('<u4'); u = np.frombuffer(b, '<f4', nv * 2, so + ouv).reshape(-1, 2); q = np.frombuffer(b, '<i2', nv * 4, so + ov).reshape(-1, 4); la, lo = (q[:, 3] >> 8 & 255) * 2 * math.pi / 255, (q[:, 3] & 255) * 2 * math.pi / 255
        o.append((np.concatenate([q[:, :3] / 64., np.stack([np.cos(la) * np.sin(lo), np.sin(la) * np.sin(lo), np.cos(lo)], -1), u], 1).astype('<f4').copy(), t.copy())); so += oe
    return o
def shader_of():
    o = {}
    for l in open(os.path.join(K.MOD, 'GLDEFS.lanes')):
        m = re.search(r'Texture "models/rsqas/(\w+)\.jpg" \{ Shader "([^"]+)"', l)
        if m: o[m[1]] = m[2]
    return o
def draw(items, cam, out):
    ex, ey, ez, tx_, ty, tz, fov = cam; start(); sh = shader_of(); f = np.array([tx_ - ex, ty - ey, tz - ez], float); f /= np.linalg.norm(f); r = np.cross(f, (0, 0, 1)); r /= np.linalg.norm(r); u = np.cross(r, f); V = np.eye(4); V[0, :3], V[1, :3], V[2, :3] = r, u, -f; V[:3, 3] = -V[:3, :3] @ (ex, ey, ez); n, fa = 2., 3000.; g = 1 / math.tan(math.radians(fov) / 2); P = np.array([[g, 0, 0, 0], [0, g * W / H, 0, 0], [0, 0, (fa + n) / (n - fa), 2 * fa * n / (n - fa)], [0, 0, -1, 0]]); VP = (P @ V).astype('<f4').T.copy()
    GL.glViewport(0, 0, W * 2, H * 2); GL.glClearColor.argtypes = [C.c_float] * 4; GL.glClearColor(.02, .018, .03, 1); GL.glEnable(0xB71); GL.glEnable(0xBE2); GL.glBlendFunc(0x302, 0x303); GL.glClear(0x4100); pt = lambda a: a.ctypes.data_as(C.c_void_p)
    GL.glUniform1f.argtypes = [C.c_int, C.c_float]; GL.glUniform4f.argtypes = [C.c_int] + [C.c_float] * 4
    for md, sk, at, rot, true in items:
        p = prog(sh.get(sk) if isinstance(sk, str) and '/' not in sk else None); GL.glUseProgram(p); L = lambda n: GL.glGetUniformLocation(p, n.encode()); M = np.eye(4); M[:3, :3] = rot if rot is not None else np.eye(3)
        if true: M[:3, :3] = np.diag((1, 1, 1 / 1.2)) @ M[:3, :3]
        M[:3, 3] = (at[0], at[1], at[2] / 1.2); m = M.astype('<f4').T.copy(); GL.glUniformMatrix4fv(L('M'), 1, 0, pt(m)); GL.glUniformMatrix4fv(L('VP'), 1, 0, pt(VP)); GL.glUniform4f(L('uCameraPos'), ex, ez / 1.2, ey, 0); GL.glUniform1f(L('timer'), float(os.environ.get('TIMER', 3)))
        fs = [os.path.join(K.OUT, sk + '.jpg')] if '/' not in sk else [sk]
        if os.path.exists(os.path.join(K.OUT, sk + '_glow.png')): fs += [os.path.join(K.OUT, sk + '_glow.png'), os.path.join(K.OUT, sk + '_spill.jpg')]
        for i, q in enumerate(fs): GL.glActiveTexture(0x84C0 + i); t = tex(q); GL.glBindTexture(0xDE1, t); GL.glUniform1i(L(('tex', 'glowmask', 'spill')[i]), i)
        for v, t in (read(md) if isinstance(md, str) else md):
            for i, (n_, o) in enumerate(((3, 0), (3, 12), (2, 24))): GL.glEnableVertexAttribArray(i); GL.glVertexAttribPointer(i, n_, 0x1406, 0, 32, C.c_void_p(v.ctypes.data + o))
            GL.glDrawElements(4, len(t), 0x1405, pt(t))
    a = np.zeros((H * 2, W * 2, 4), np.uint8); GL.glReadPixels(0, 0, W * 2, H * 2, 0x1908, 0x1401, pt(a)); assert GL.glGetError() == 0; Image.fromarray(a[::-1, :, :3]).resize((W, H), Image.LANCZOS).save(out)
def card(x, y, z, w, h):                                          # a picture hung up facing south, its left upper corner here
    v = np.array([(0, 0, 0, 0, -1, 0, 0, 0), (w, 0, 0, 0, -1, 0, 1, 0), (w, 0, -h / 1.2, 0, -1, 0, 1, 1), (0, 0, -h / 1.2, 0, -1, 0, 0, 1)], '<f4'); return [(v, np.array([0, 1, 2, 0, 2, 3], '<u4'))], (x, y, z)
LX = (884, 936, 1020, 1072)
def bowl(shut=()):
    o = [('bowlhouse', 'bowlhouse', (978, 774, 0), None, 0), ('bowlreturn', 'bowlreturn', (978, 449, 0), None, 0)]; pic = lambda n: os.path.join(K.PICS, n + '.png')
    for i, x in enumerate(LX):
        s = i in shut; o += [('bowllane', 'bowllaneoff' if s else 'bowllane', (x, 774, 0), None, 0), ('bowltubes', 'ltube_off' if s else 'ltube_' + ('vio', 'cya', 'pnk', 'amb')[i], (x, 774, 0), None, 0), ('bowlpit', 'bowlpitoff' if s else 'bowlpit', (x, 774, 0), None, 0), ('bowlboard', 'bowlboard', (x, 634, 80), None, 0)]
        for r in range(4):
            for c in range(r + 1):
                dn = i == 1 and (r, c) in ((0, 0), (1, 0), (2, 1), (1, 1), (3, 2)); m, at = card(x - 17.6 + (c - r / 2) * 4 + 5.4, 633.6, 80 + 11.5 + r * 3.5 + 3, 3, 3); o.append((m, pic('RQLP%d' % (not dn)), at, None, 0))
                if not dn: o.append(('bowlpin', 'bowlpin', (x + (c - r / 2) * 10, 1030 + r * 8.7, 2.4 + 5.6), None, 1))
        for k, ch in enumerate('128'[: 3]): m, at = card(x + 1 + k * 6, 633.6, 80 + 24.6, 5, 11); o.append((m, pic('RQLA' + ch), at, None, 0))
        for k, ch in enumerate('9S XD72S8'): 
            if ch != ' ': m, at = card(x - 19 + (k // 2) * 3.8 + (k % 2) * 1.7, 633.6, 80 + 5.4, 1.4, 2.5); o.append((m, pic('RQLA' + ch), at, None, 0))
    for k in range(5): a = k * 1.3; R = np.array([[math.cos(a), -math.sin(a), 0], [math.sin(a), math.cos(a), 0], [0, 0, 1]]) @ np.array([[1, 0, 0], [0, .5, -.866], [0, .866, .5]]); o.append(('bowlball', 'bowlball%d' % k, (978 + (-3.7 if k % 2 else 3.7), 426 + k * 6.6, 22.5), R, 1))
    return sorted(o, key=lambda q: not isinstance(q[0], str))
def ski():
    o = []; pic = lambda n: os.path.join(K.PICS, n + '.png')
    for i, x in enumerate((1200, 1240, 1280, 1320)):
        h = (0, 1, 1, 2)[i]; s = i == 1; o += [('ski', 'skioff' if s else 'ski%d' % h, (x, 432, 0), None, 0), ('skitubes', 'ltube_off' if s else 'ltube_' + ('cya', 'pnk', 'amb')[h], (x, 432, 0), None, 0), ('skirings', 'skiringsoff' if s else 'skirings', (x, 432, 0), None, 0), ('skibutton', 'skibuttonoff' if s else 'skibutton', (x + 15, 435, 27.3), None, 0), ('skicollar', 'skicollar', (x + 15, 435, 27), None, 0)]
        if s: continue
        for k in range(9 if i > 1 else 4): o.append(('skiball', 'skiball', (x - 12.2 + k * 3.05, 435.1, 17.05), None, 1))
        for k, ch in enumerate('340'): m, at = card(x - 10 + k * 5.4, 522.9, 84.4, 4.4, 13); o.append((m, pic('RQLD' + ch), at, None, 0))
        m, at = card(x + 8.4, 522.9, 78.2, 2.4, 6.6); o.append((m, pic('RQLD5'), at, None, 0))
    return sorted(o, key=lambda q: not isinstance(q[0], str))
if __name__ == '__main__': draw(ski() if 'ski' in sys.argv[3:] else bowl((0,) if 'shut' in sys.argv[3:] else ()), [float(x) for x in sys.argv[2].split(',')], sys.argv[1])
