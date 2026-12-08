#!/usr/bin/env python3
"""Offline previewer for the RS Model Looks shaders.

THIS IS AN EMULATION, NOT AN ENGINE FRAME. Each look's SetupMaterial (and the toon light hook)
is ported line by line to numpy and run through a model of QZD 17.3's lighting:
    light = min(sector + Bright, 1)                       shaders/glsl/main.fp:756
    light = <light hook>(light)                            main.fp:762 (only RS_Toon overrides it)
    frag  = Base * clamp(light + dynlight, 0, 1.4)         shaders/glsl/material_normal.fp:108
Scene: sector light 0.6 grey, one dynamic light (0.35, N.L) from upper left, no fog.
Geometry: a lit sphere, a rocking flat swatch and a procedural gun (SDF ray-marched), all using
the same UV atlas as the OBJ test models in pk3src (rsgeom.py). 2x supersampled.
Writes previews/<key>.gif (30 frames, 3.0 s loop = 3.0 s of engine 'timer'), previews/<key>.png
(a still) and contact_sheet.png.
"""
import os, sys, math
import numpy as np
from PIL import Image, ImageDraw, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import rsgeom as G
from looks import LOOKS, TIERS

ROOT = os.path.join(HERE, "..")
TEX = os.path.join(ROOT, "textures")
OUT = os.path.join(ROOT, "previews")
os.makedirs(OUT, exist_ok=True)

NF = 30
LOOP = 3.0
PANEL = 200
SS = 2
RES = PANEL * SS
FONT = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", 15)
FONT_S = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf", 11)
FONT_H = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", 26)

SECTOR = 0.6
DYN_DIR = np.array([-0.55, 0.65, 0.55]); DYN_DIR /= np.linalg.norm(DYN_DIR)
DYN_COL = np.array([0.35, 0.34, 0.32])


def load(name, mode="RGBA"):
    return np.asarray(Image.open(os.path.join(TEX, name)).convert(mode), dtype=np.float64) / 255.0


SKIN = load("RSL_BASE.png")
MASK = load("RSL_MASK.png")
HEAT = load("RSL_HEAT.png")
FLOW = load("RSL_FLOW.png")
NOISE = load("RSL_NOISE.png")
MATCAP = load("RSL_MATCAP.png")


# ------------------------------------------------------------------ GLSL helpers
def fract(x): return x - np.floor(x)
def mix(a, b, t): return a + (b - a) * t
def clamp(x, a, b): return np.clip(x, a, b)
def step(e, x): return (x >= e).astype(np.float64)


def smoothstep(e0, e1, x):
    t = np.clip((x - e0) / (e1 - e0), 0.0, 1.0)
    return t * t * (3 - 2 * t)


def ex(a):  # scalar/array (H,W) -> (H,W,1) for colour math
    a = np.asarray(a, dtype=np.float64)
    return a[..., None] if a.ndim >= 2 else a


def sample(tex, u, v):
    """Bilinear, wrapping (models bind CLAMP_NONE, hw_models.cpp:130)."""
    h, w = tex.shape[:2]
    x = u * w - 0.5
    y = v * h - 0.5
    x0 = np.floor(x); y0 = np.floor(y)
    fx = (x - x0)[..., None]; fy = (y - y0)[..., None]
    x0 = x0.astype(np.int64) % w; y0 = y0.astype(np.int64) % h
    x1 = (x0 + 1) % w; y1 = (y0 + 1) % h
    a = tex[y0, x0]; b = tex[y0, x1]; c = tex[y1, x0]; d = tex[y1, x1]
    return (a * (1 - fx) + b * fx) * (1 - fy) + (c * (1 - fx) + d * fx) * fy


def hash12(px, py):
    p3x = fract(px * 0.1031); p3y = fract(py * 0.1031); p3z = fract(px * 0.1031)
    dd = p3x * (p3y + 33.33) + p3y * (p3z + 33.33) + p3z * (p3x + 33.33)
    p3x = p3x + dd; p3y = p3y + dd; p3z = p3z + dd
    return fract((p3x + p3y) * p3z)


def luma(c): return c[..., 0] * 0.299 + c[..., 1] * 0.587 + c[..., 2] * 0.114
def dot3(a, b): return (a * b).sum(-1)
def norm(a): return a / np.maximum(np.linalg.norm(a, axis=-1, keepdims=True), 1e-9)


# ------------------------------------------------------------------ geometry
def rot_y(a):
    c, s = math.cos(a), math.sin(a)
    return np.array([[c, 0, s], [0, 1, 0], [-s, 0, c]])


def rot_x(a):
    c, s = math.cos(a), math.sin(a)
    return np.array([[1, 0, 0], [0, c, -s], [0, s, c]])


def rot_z(a):
    c, s = math.cos(a), math.sin(a)
    return np.array([[c, -s, 0], [s, c, 0], [0, 0, 1]])


CAM_D = 110.0


def rays(tanh):
    px = (np.arange(RES) + 0.5) / RES * 2 - 1
    X, Y = np.meshgrid(px, -px)
    d = np.stack([X * tanh, Y * tanh, -np.ones_like(X)], -1)
    return norm(d)


def empty():
    z = np.zeros((RES, RES))
    return dict(hit=np.zeros((RES, RES), bool), P=np.zeros((RES, RES, 3)),
                N=np.dstack([z, z, z + 1]), u=z.copy(), v=z.copy())


def geo_sphere(t):
    R = rot_x(0.3) @ rot_y(0.5 * math.sin(2 * math.pi * t) + 0.25)
    d = rays(23.0 / CAM_D)
    o = np.array([0, 0, CAM_D])
    r = 16.0
    b = d @ o
    c = o @ o - r * r
    disc = b * b - c
    g = empty()
    hit = disc > 0
    tt = -b - np.sqrt(np.maximum(disc, 0))
    P = o + d * tt[..., None]
    N = norm(P)
    nobj = N @ R          # world -> object (R orthonormal: R^T n == n @ R)
    u, v = G.sphere_uv(nobj)
    g.update(hit=hit, P=P, N=np.where(hit[..., None], N, g["N"]), u=np.where(hit, u, 0), v=np.where(hit, v, 0))
    return g


def geo_swatch(t):
    R = rot_x(-0.25) @ rot_y(0.55 * math.sin(2 * math.pi * t))
    d = rays(27.0 / CAM_D)
    o = np.array([0, 0, CAM_D])
    n = R @ np.array([0, 0, 1.0])
    tt = -(o @ n) / (d @ n)
    P = o + d * tt[..., None]
    lp = P @ R
    hit = (np.abs(lp[..., 0]) <= 20) & (np.abs(lp[..., 1]) <= 20) & (tt > 0)
    g = empty()
    g.update(hit=hit, P=P, N=np.broadcast_to(n, P.shape).copy(),
             u=np.where(hit, (lp[..., 0] + 20) / 40, 0), v=np.where(hit, (20 - lp[..., 1]) / 40, 0))
    return g


def sd_box(p, h, rr=0.35):
    q = np.abs(p) - (np.array(h) - rr)
    return np.linalg.norm(np.maximum(q, 0), axis=-1) + np.minimum(q.max(-1), 0) - rr


def sd_cyl_x(p, cy, cz, r, x0, x1):
    dr = np.hypot(p[..., 1] - cy, p[..., 2] - cz) - r
    dx = np.abs(p[..., 0] - (x0 + x1) / 2) - (x1 - x0) / 2
    return np.hypot(np.maximum(dr, 0), np.maximum(dx, 0)) + np.minimum(np.maximum(dr, dx), 0)


BOXR = {k: rot_z(math.radians(b["roll"])) for k, b in G.GUN_BOXES.items()}
PARTS = list(G.GUN_BOXES) + list(G.GUN_CYLS)


def gun_parts(p):
    out = []
    for k, b in G.GUN_BOXES.items():
        lp = (p - np.array(b["c"])) @ BOXR[k]
        out.append(sd_box(lp, b["h"]))
    for k, c in G.GUN_CYLS.items():
        out.append(sd_cyl_x(p, c["cy"], c["cz"], c["r"], c["x0"], c["x1"]))
    return np.stack(out, -1)


def gun_sdf(p): return gun_parts(p).min(-1)


def geo_gun(t):
    R = rot_x(0.22) @ rot_y(-0.3 + 0.4 * math.sin(2 * math.pi * t))
    d = rays(24.5 / CAM_D)
    o = np.array([0, 0, CAM_D])
    # object space ray: p_obj = R^T p_world + C
    do = d @ R
    oo = R.T @ o + G.GUN_CENTER
    tt = np.full(d.shape[:2], CAM_D - 45.0)
    alive = np.ones(d.shape[:2], bool)
    hit = np.zeros(d.shape[:2], bool)
    for _ in range(110):
        p = oo + do * tt[..., None]
        dist = gun_sdf(p)
        hit |= alive & (dist < 0.01)
        alive &= ~hit & (tt < CAM_D + 60)
        tt = np.where(alive, tt + dist * 0.9, tt)
    p = oo + do * tt[..., None]
    e = 0.02
    nx = gun_sdf(p + [e, 0, 0]) - gun_sdf(p - [e, 0, 0])
    ny = gun_sdf(p + [0, e, 0]) - gun_sdf(p - [0, e, 0])
    nz = gun_sdf(p + [0, 0, e]) - gun_sdf(p - [0, 0, e])
    nob = norm(np.stack([nx, ny, nz], -1))
    part = gun_parts(p).argmin(-1)
    u = np.zeros(d.shape[:2]); v = np.zeros(d.shape[:2])
    for i, k in enumerate(PARTS):
        sel = part == i
        if k in G.GUN_BOXES:
            b = G.GUN_BOXES[k]
            lp = (p - np.array(b["c"])) @ BOXR[k]
            ln = nob @ BOXR[k]
            uu, vv = G.box_uv(k, lp, ln)
        else:
            uu, vv = G.cyl_uv(p)
        u = np.where(sel, uu, u); v = np.where(sel, vv, v)
    Pw = (p - G.GUN_CENTER) @ R.T
    Nw = nob @ R.T
    g = empty()
    g.update(hit=hit, P=Pw, N=np.where(hit[..., None], Nw, g["N"]), u=np.where(hit, u, 0), v=np.where(hit, v, 0))
    return g


GEOS = {"gun": geo_gun, "sphere": geo_sphere, "swatch": geo_swatch}
_cache = {}


def geo(kind, f):
    k = (kind, f)
    if k not in _cache:
        _cache[k] = GEOS[kind](f / NF)
    return _cache[k]


# ------------------------------------------------------------------ material model
class Ctx:
    def __init__(self, g, timer):
        self.g = g
        self.timer = timer
        self.uv = (g["u"], g["v"])
        self.P = g["P"]
        self.N = norm(g["N"])
        self.V = norm(np.array([0, 0, CAM_D]) - g["P"])
        self.eyeN = self.N           # camera axes == world axes in this scene
        self.discard = np.zeros(g["hit"].shape, bool)


def setmat(c, m, u, v):
    s = sample(SKIN, u, v)
    m["Base"] = s.copy()


def new_mat(c):
    m = {"Bright": np.zeros(c.P.shape), "Gloss": np.zeros(c.P.shape[:2])}
    setmat(c, m, *c.uv)
    return m


def fresnel(c, power):
    ndv = clamp(np.abs(dot3(c.N, c.V)), 0, 1)
    return (1 - ndv) ** power


def emit(m, col, amt):
    amt = clamp(np.asarray(amt, dtype=np.float64), 0, 1)
    m["Base"][..., :3] = mix(m["Base"][..., :3], col, ex(amt))
    m["Bright"] = np.maximum(m["Bright"], ex(amt))


def V3(*a): return np.array(a, dtype=np.float64)


# ---- the looks (ported from shaders/*.fp; keep in step) -------------------------
def sh_rim(c, m, o):
    col = o.get("color", V3(0.25, 0.85, 1.0))
    rim = fresnel(c, 2.5) * 1.0
    pulse = 1 - 0.35 * (0.5 - 0.5 * math.sin(c.timer * 4.18879))
    emit(m, col, rim * pulse)


def sh_scroll(c, m, o):
    u, v = c.uv
    mask = sample(MASK, u, v)[..., 0]
    su, sv = u * 2.0, v * 2.0
    t = c.timer
    e1 = sample(FLOW, su + t * 0.0, sv + t * -0.45)[..., 0]
    e2 = sample(FLOW, su * 0.71 + 0.37 - t * 0.0 * 0.63, sv * 0.71 + 0.11 - t * -0.45 * 0.63)[..., 0]
    e = e1 * 0.75 + e1 * e2 * 1.2 + e2 * 0.15
    col = V3(0.25, 1.0, 0.55) * ex(0.25 + 1.4 * e) + ex(np.maximum(e - 0.9, 0))
    emit(m, np.minimum(col, 1), mask)


def dissolve_progress(timer, fixed=None):
    if fixed is not None:
        return fixed
    t = fract(timer / 3.0)
    return smoothstep(0.12, 0.5, t) - smoothstep(0.6, 0.95, t)


def sh_dissolve(c, m, o):
    u, v = c.uv
    n = sample(NOISE, u, v)[..., 0]
    edge = 0.09
    thr = dissolve_progress(c.timer, o.get("fixed")) * (1 + 2 * edge) - edge
    d = n - thr
    c.discard |= d < 0
    glow = 1 - smoothstep(0, edge, d)
    col = mix(V3(1.0, 0.42, 0.06), V3(1.0, 0.95, 0.7), ex(glow ** 3))
    emit(m, col, glow)


def sh_holo(c, m, o):
    h = c.P[..., 1]
    t = c.timer
    slot = math.floor(t * 12.0)
    ev = float(hash12(np.float64(slot), np.float64(7.0)) >= 1 - 0.35 * 0.35)
    band = np.floor(h * 0.25)
    tear = ev * (hash12(band, slot) - 0.5) * 0.03 * step(0.6, hash12(band + 3.0, np.full_like(band, slot)))
    u, v = c.uv
    setmat(c, m, u + tear, v)
    lum = luma(m["Base"][..., :3])
    s = 0.5 + 0.5 * np.sin((h * 1.0 - t * 2.0) * 2 * math.pi)
    scan = smoothstep(0.25, 0.75, s)
    sweep = (0.5 + 0.5 * np.sin(h * 0.08 - t * 3.0)) ** 24
    rim = fresnel(c, 2.0)
    flick = 1 - 0.35 * (0.15 + 0.15 * math.sin(t * 37.0)) - ev * 0.45
    hc = V3(0.25, 0.95, 1.0)
    col = hc * ex((0.3 + 0.9 * lum) * (0.55 + 0.45 * scan)) + hc * ex(rim * 0.9) + ex(sweep * 0.6)
    col = col * flick
    if o.get("dither"):
        c.discard |= scan < 0.3
    emit(m, np.minimum(col, 1), np.ones_like(h))
    m["Base"][..., 3] *= clamp(0.7 * (0.45 + 0.4 * scan + 0.6 * rim + sweep) * flick, 0, 1)


def sh_flash(c, m, o):
    keep = 1 - 0.85
    detail = luma(m["Base"][..., :3]) * 1.5
    fc = V3(1, 1, 1)
    col = fc * ex(1 - keep + keep * detail)
    col = mix(col, fc, ex(fresnel(c, 2.0)))
    m["Base"][..., :3] = np.minimum(col, 1)
    m["Bright"][:] = 1.0


def sh_tier(c, m, o):
    tc = o.get("color", V3(0.25, 0.55, 1.0))
    p = 0.5 + 0.5 * math.sin(c.timer * 4.18879)
    p = p * p * (3 - 2 * p)
    amt = mix(0.12, 0.55, p)
    tinted = tc * ex(0.35 + 1.1 * luma(m["Base"][..., :3]))
    m["Base"][..., :3] = mix(m["Base"][..., :3], np.minimum(tinted, 1), amt)
    m["Bright"] = np.maximum(m["Bright"], 0.3 * (0.5 + 0.5 * p))
    rim = fresnel(c, 2.0)
    emit(m, np.minimum(tc * 1.2 + 0.15, 1), rim * (0.35 + 0.65 * p))


def sh_chrome(c, m, o):
    u, v = c.uv
    n = c.eyeN
    mu = 0.5 + 0.49 * n[..., 0]
    mv = 0.5 - 0.49 * n[..., 1]
    env = sample(MATCAP, mu, mv)[..., :3] * o.get("tint", V3(1, 1, 1))
    mask = 0.85 * np.ones_like(u)
    if o.get("mask", True):
        mask = mask * sample(MASK, u, v)[..., 1]
    chrome = env * ex(0.55 + 0.6 * luma(m["Base"][..., :3]))
    m["Base"][..., :3] = mix(m["Base"][..., :3], np.minimum(chrome, 1), ex(mask))
    m["Bright"] = np.maximum(m["Bright"], ex(mask * 0.35))


def heat_ramp(t):
    t = clamp(t, 0, 1)
    cc = np.broadcast_to(V3(0.55, 0.02, 0.0), t.shape + (3,))
    cc = mix(cc, V3(1.0, 0.25, 0.02), ex(smoothstep(0.0, 0.35, t)))
    cc = mix(cc, V3(1.0, 0.62, 0.12), ex(smoothstep(0.3, 0.7, t)))
    cc = mix(cc, V3(1.0, 0.95, 0.7), ex(smoothstep(0.7, 1.0, t)))
    return cc


def sh_overheat(c, m, o):
    u, v = c.uv
    hm = sample(HEAT, u, v)
    if o.get("level") is not None:
        level = o["level"]
    else:
        tt = fract(c.timer / 3.0)
        level = smoothstep(0.0, 0.6, tt) * (1 - smoothstep(0.75, 1.0, tt))
    soft = 0.18
    front = level * (1 + soft)
    cover = (1 - smoothstep(front - soft, front, hm[..., 0])) * hm[..., 1]
    temp = cover * level * (0.55 + 0.45 * hm[..., 0])
    wob = np.sin(c.P[..., 1] * 1.7 + c.timer * 11.0) * np.sin(c.P[..., 0] * 1.3 - c.timer * 7.0)
    setmat(c, m, u + wob * 0.004 * temp, v - wob * 0.004 * temp)
    temp = temp * (1 + 0.12 * np.sin(c.timer * 23.0 + hm[..., 0] * 40.0))
    m["Base"][..., :3] *= ex(1 - 0.35 * cover * level)
    emit(m, heat_ramp(temp * 1.25), clamp(temp * 1.8, 0, 1))


def sh_gold(c, m, o):
    u, v = c.uv
    gt = V3(1.0, 0.76, 0.28)
    l = luma(m["Base"][..., :3])
    gold = gt * ex(0.3 + 1.15 * l)
    m["Base"][..., :3] = mix(m["Base"][..., :3], np.minimum(gold, 1), 0.8)
    m["Bright"] = np.maximum(m["Bright"], 0.2)
    n = c.eyeN
    sd = V3(0.8, 0.6); sd = sd / np.linalg.norm(sd)
    ep = c.P - np.array([0, 0, CAM_D])       # ViewMatrix * pixelpos (camera at +z, looking -z)
    ex_, ey_ = ep[..., 0] / np.maximum(-ep[..., 2], 1), ep[..., 1] / np.maximum(-ep[..., 2], 1)
    s = (n[..., 0] * sd[0] + n[..., 1] * sd[1]) * 0.7 + (ex_ * sd[0] + ey_ * sd[1]) * 2.5
    pos = mix(-1.6, 1.6, fract(c.timer / 1.5))
    w = 0.14
    band = np.exp(-((s - pos) ** 2) / (w * w))
    cu, cv = np.floor(u * 96.0), np.floor(v * 96.0)
    h = hash12(cu, cv)
    sp = step(0.975, h) * (0.5 + 0.5 * np.sin(c.timer * 5.0 + h * 40.0)) ** 16
    rim = fresnel(c, 3.0)
    emit(m, np.minimum(gt * 1.3, 1), rim * 0.6)
    emit(m, V3(1.0, 0.96, 0.82), clamp(band * 0.9 + sp, 0, 1))


TOON_L = norm(V3(0.45, 0.8, 0.35))


def sh_toon(c, m, o):
    n = c.N
    lv = TOON_L
    col = m["Base"][..., :3]
    lu = luma(col)
    col = clamp(mix(ex(lu), col, 1.3), 0, 1)
    col = np.floor(col * 8.0 + 0.5) / 8.0
    m["Base"][..., :3] = col
    bands = 3.0
    ndl = clamp(dot3(n, lv) * 0.5 + 0.5, 0, 1)
    q = np.minimum(np.floor(ndl * bands) / (bands - 1), 1)
    m["Gloss"] = mix(0.45, 1.0, q)
    edge = step(1 - 0.3, fresnel(c, 1.0))
    hv = norm(lv + c.V)
    spec = step(0.995, dot3(n, hv)) * (1 - edge)
    emit(m, V3(1, 1, 1), spec * 0.85)
    m["Base"][..., :3] = mix(m["Base"][..., :3], V3(0.03, 0.02, 0.06), ex(edge))
    m["Bright"] = m["Bright"] * ex(1 - edge)


def light_toon(m, color):
    bands = 3.0
    mm = color.max(-1)
    qm = np.ceil(mm * bands - 0.001) / bands
    cc = np.where(ex(mm > 0.001), color * ex(qm / np.maximum(mm, 1e-6)), color)
    return cc * ex(np.maximum(m["Gloss"], m["Bright"][..., 0]))


def sh_glitch(c, m, o):
    t = c.timer
    seg = math.floor(t * 10.0)
    burst = float(hash12(np.float64(seg), np.float64(1.7)) >= 0.45)
    sl = np.floor(c.P[..., 1] / 3.0)
    torn = burst * step(1 - 0.35, hash12(sl, np.full_like(sl, seg)))
    shift = (hash12(sl * 1.3, np.full_like(sl, seg + 9.0)) - 0.5) * 0.25 * torn
    u, v = c.uv
    u2 = u + shift
    setmat(c, m, u2, v)
    split = 0.012 * (0.3 + torn) * burst + 0.003
    m["Base"][..., 0] = sample(SKIN, u2 + split, v)[..., 0]
    m["Base"][..., 2] = sample(SKIN, u2 - split, v)[..., 2]
    bx, by = np.floor(u * 16.0), sl
    bh = hash12(bx + seg * 0.37, by + seg * 0.37)
    sig = mix(V3(1.0, 0.15, 0.85), V3(0.1, 1.0, 0.95), ex(step(0.5, hash12(bx * 1.7 + seg, by * 1.7 + seg))))
    c.discard |= (torn > 0.5) & (bh < 0.12)
    emit(m, sig, torn * step(0.8, bh) * 0.85)


def sh_veins(c, m, o):
    u, v = c.uv
    t = c.timer * 0.08
    n1 = sample(NOISE, u * 0.6 + t, v * 0.6 + t * 0.6)[..., 0]
    n2 = sample(NOISE, u * 1.11 + 0.31 - t * 0.8, v * 1.11 + 0.57 + t * 1.1)[..., 0]
    n = n1 * 0.65 + n2 * 0.35
    vein = (1 - np.abs(n * 2 - 1)) ** 8.0
    pulse = 0.6 + 0.4 * np.sin(c.timer * 4.18879 - n1 * 12.0)
    mask = 1 - smoothstep(0.25, 0.55, luma(m["Base"][..., :3]))
    col = mix(V3(0.55, 0.1, 1.0), V3(1.0, 0.35, 0.85), ex(vein * pulse))
    col = mix(col, V3(1, 1, 1), ex(vein ** 3 * pulse * 0.6))
    emit(m, col, clamp(vein * pulse * 1.4, 0, 1) * mask)


def sh_frost(c, m, o):
    u, v = c.uv
    tt = fract(c.timer / 3.0)
    level = (smoothstep(0.05, 0.6, tt) * (1 - smoothstep(0.85, 1.0, tt))) * 1.1
    n = sample(NOISE, u * 1.5, v * 1.5)[..., 0]
    cover = 1 - smoothstep(level - 0.08, level, n)
    l = luma(m["Base"][..., :3])
    fc = V3(0.55, 0.85, 1.0)
    ice = mix(ex(l) * V3(0.6, 0.8, 1.0), fc, 0.4) + 0.08
    m["Base"][..., :3] = mix(m["Base"][..., :3], np.minimum(ice, 1), ex(cover))
    n2 = sample(NOISE, u * 9.0, v * 9.0)[..., 0]
    glint = step(0.94, n2) * (0.5 + 0.5 * np.sin(c.timer * 6.0 + n2 * 50.0))
    emit(m, V3(0.9, 0.97, 1.0), cover * clamp(fresnel(c, 2.0) * 0.9 + glint, 0, 1))
    front = (1 - smoothstep(0.0, 0.03, np.abs(n - level))) * (1.0 if level >= 0.02 else 0.0)
    emit(m, fc, front * 0.8)


def hexd(px, py):
    sx, sy = 1.0, 1.7320508
    hcx = np.floor(px / sx) + 0.5; hcy = np.floor(py / sy) + 0.5
    hcz = np.floor((px - 0.5) / sx) + 0.5; hcw = np.floor((py - 1.0) / sy) + 0.5
    hx, hy = px - hcx * sx, py - hcy * sy
    hz, hw = px - (hcz + 0.5) * sx, py - (hcw + 0.5) * sy
    first = hx * hx + hy * hy < hz * hz + hw * hw
    cx = np.where(first, hx, hz); cy = np.where(first, hy, hw)
    idx = np.where(first, hcx, hcz + 0.5); idy = np.where(first, hcy, hcw + 0.5)
    ax, ay = np.abs(cx), np.abs(cy)
    d = np.maximum(ax * sx * 0.5 + ay * sy * 0.5, ax)
    return 0.5 - d, idx, idy


def sh_shield(c, m, o):
    u, v = c.uv
    e, ix, iy = hexd(u * 14.0, v * 14.0)
    line = 1 - smoothstep(0.0, 0.07, e)
    ch = hash12(ix, iy)
    blink = step(0.85, fract(ch * 7.0 + c.timer * 0.7)) * 0.5
    rim = fresnel(c, 1.8)
    hd = norm(V3(-0.6, 0.3, 0.75))
    ang = np.arccos(clamp(dot3(c.N, hd), -1, 1))
    ph = fract(c.timer / 1.5)
    rd = (ang - ph * math.pi) * 5.0
    ring = np.exp(-rd * rd) * (1 - ph)
    amt = clamp((line * (0.35 + 0.65 * rim) + blink * (0.3 + rim) + rim * 0.45 + ring * (0.4 + line)) * 1.0, 0, 1)
    col = V3(0.3, 0.7, 1.0) * ex(0.8 + 0.6 * line) + ex(ring * 0.5)
    emit(m, np.minimum(col, 1), amt)


def sh_iri(c, m, o):
    f = 1 - clamp(np.abs(dot3(c.N, c.V)), 0, 1)
    l = luma(m["Base"][..., :3])
    tt = ex(f * 1.6 + c.timer * 0.333 + l * 0.4)
    sp = 0.5 + 0.5 * np.cos(2 * math.pi * (tt + V3(0.0, 0.33, 0.67)))
    pearl = ex(0.35 + 0.7 * l) * 0.75 + sp * 0.45
    m["Base"][..., :3] = mix(m["Base"][..., :3], np.minimum(pearl, 1), 0.7)
    m["Bright"] = np.maximum(m["Bright"], 0.15)
    emit(m, sp, f ** 2.5 * 0.85)


def sh_none(c, m, o):
    pass


SHADERS = dict(rim=sh_rim, scroll=sh_scroll, dissolve=sh_dissolve, holo=sh_holo, flash=sh_flash,
               tier=sh_tier, chrome=sh_chrome, overheat=sh_overheat, gold=sh_gold, toon=sh_toon,
               glitch=sh_glitch, veins=sh_veins, frost=sh_frost, shield=sh_shield, iri=sh_iri, none=sh_none)
TRANSLUCENT = {"holo"}


# ------------------------------------------------------------------ render
def background():
    y = np.linspace(0, 1, RES)[:, None, None]
    top = V3(0.10, 0.11, 0.15); bot = V3(0.03, 0.035, 0.05)
    bg = top * (1 - y) + bot * y
    bg = np.broadcast_to(bg, (RES, RES, 3)).copy()
    px = np.linspace(-1, 1, RES)
    X, Y = np.meshgrid(px, px)
    bg += ex(0.05 * np.exp(-(X * X + Y * Y) * 2.0)) * V3(0.5, 0.6, 1.0)
    return bg


BG = background()


def shade(key, kind, f, opts=None):
    opts = opts or {}
    g = geo(kind, f)
    timer = f / NF * LOOP
    c = Ctx(g, timer)
    m = new_mat(c)
    SHADERS[key](c, m, opts)
    color = np.minimum(SECTOR + m["Bright"], 1.0)
    if key == "toon":
        color = light_toon(m, color)
    dyn = DYN_COL * ex(np.maximum(dot3(c.N, DYN_DIR), 0))
    frag = m["Base"][..., :3] * clamp(color + dyn, 0, 1.4)
    frag = clamp(frag, 0, 1)
    vis = g["hit"] & ~c.discard
    a = m["Base"][..., 3] if key in TRANSLUCENT else np.ones(vis.shape)
    a = np.where(vis, a, 0)
    img = BG * (1 - ex(a)) + frag * ex(a)
    im = Image.fromarray((img * 255 + 0.5).astype(np.uint8)).resize((PANEL, PANEL), Image.LANCZOS)
    return im


def compose(title, sub, panels, captions):
    W = PANEL * len(panels)
    H = PANEL + 46
    canvas = Image.new("RGB", (W, H), (12, 13, 18))
    for i, p in enumerate(panels):
        canvas.paste(p, (i * PANEL, 30))
    d = ImageDraw.Draw(canvas)
    d.text((8, 6), title, font=FONT, fill=(235, 240, 255))
    d.text((W - d.textlength(sub, font=FONT_S) - 8, 9), sub, font=FONT_S, fill=(140, 150, 175))
    for i, cap in enumerate(captions):
        d.text((i * PANEL + 6, H - 14), cap, font=FONT_S, fill=(150, 160, 185))
    return canvas


def tier_rgb(s):
    return V3(*[float(x) for x in s[s.index("(") + 1:s.index(")")].split(",")])


FLASH_FRAMES = {4, 14, 24}


def render_look(lk):
    key = lk["key"]
    panels_spec = [("gun", {}), ("sphere", {}), ("swatch", {})]
    caps = ["gun", "lit sphere", "flat swatch"]
    shader_key = key
    if key == "tier":
        panels_spec = [("sphere", {"color": tier_rgb(c)}) for _, c in TIERS[:4]] + [("gun", {"color": tier_rgb(TIERS[4][1])})]
        caps = [n for n, _ in TIERS]
    frames = []
    for f in range(NF):
        ims = []
        for kind, o in panels_spec:
            k = shader_key
            if key == "flash" and f not in FLASH_FRAMES:
                k = "none"
            ims.append(shade(k, kind, f, o))
        sub = "%s.fp  |  offline emulation, not an engine frame" % lk["shader"]
        if key == "flash":
            sub = "%s.fp  |  2-tic flash on hit  |  offline emulation" % lk["shader"]
        if key == "holo":
            sub = "%s.fp  |  translucent actor  |  offline emulation" % lk["shader"]
        frames.append(compose("%s  (%s)" % (lk["title"], lk["skin"]), sub, ims, caps))
    gif = os.path.join(OUT, "%s.gif" % key)
    frames[0].save(gif, save_all=True, append_images=frames[1:], duration=int(LOOP * 1000 / NF), loop=0, optimize=False)
    still_idx = {"dissolve": 9, "flash": 4, "overheat": 15, "frost": 10, "holo": 6, "glitch": 9,
                 "gold": 6, "shield": 6}.get(key, 8)
    if key == "glitch":
        # pick a frame that is mid-burst for the still
        for f in range(NF):
            if hash12(np.float64(math.floor(f / NF * LOOP * 10.0)), np.float64(1.7)) >= 0.45:
                still_idx = f
                break
    frames[still_idx].save(os.path.join(OUT, "%s.png" % key))
    print("preview", key, "frames", len(frames), "still", still_idx)
    return frames[still_idx]


def contact(stills):
    cols = 3
    tw = PANEL * 3
    tiles = []
    for s in stills:
        if s.width != tw:
            h = int(s.height * tw / s.width)
            s = s.resize((tw, h), Image.LANCZOS)
        tiles.append(s)
    th = max(t.height for t in tiles)
    rows = (len(tiles) + cols - 1) // cols
    head = 64
    sheet = Image.new("RGB", (cols * tw + (cols + 1) * 10, head + rows * (th + 10) + 10), (8, 9, 12))
    d = ImageDraw.Draw(sheet)
    d.text((12, 10), "RS Model Looks  -  QZD 17.3 material shaders", font=FONT_H, fill=(240, 244, 255))
    d.text((14, 42), "Offline numpy emulations of each .fp on a lit sphere, a flat swatch and a procedural gun. Not engine frames.",
           font=FONT_S, fill=(150, 160, 185))
    for i, t in enumerate(tiles):
        x = 10 + (i % cols) * (tw + 10)
        y = head + (i // cols) * (th + 10)
        sheet.paste(t, (x, y + (th - t.height) // 2))
    sheet.save(os.path.join(ROOT, "contact_sheet.png"))
    print("contact sheet", sheet.size)


if __name__ == "__main__":
    if sys.argv[1:] == ["sheet"]:     # rebuild the contact sheet from the saved stills
        contact([Image.open(os.path.join(OUT, lk["key"] + ".png")).convert("RGB") for lk in LOOKS])
        sys.exit(0)
    only = sys.argv[1:]
    stills = []
    for lk in LOOKS:
        if only and lk["key"] not in only:
            continue
        stills.append(render_look(lk))
    if not only:
        contact(stills)
