#!/usr/bin/env python3
"""Generate the original textures for the RS Model Looks shader lab.

All art is procedural (numpy). Nothing is taken from any game.
Outputs into ../textures/:
  RSL_BASE.png   256 RGB  test skin (sci-fi panels), shared by the test sphere and gun
  RSL_MASK.png   256 RGB  R = emissive channels, G = bare metal (chrome mask), B = grooves (vein mask)
  RSL_HEAT.png   256 RGB  R = 0 at breech .. 1 at muzzle, G = parts that can heat (barrel)
  RSL_FLOW.png   128 L    tileable energy streaks for RS_EnergyScroll
  RSL_NOISE.png  256 L    tileable, histogram-flat noise for dissolve / veins / frost
  RSL_MATCAP.png  256 RGB  chrome matcap (studio sky, dark horizon, warm floor, two softboxes)
"""
import os, sys
import numpy as np
from PIL import Image, ImageFilter

sys.path.insert(0, os.path.dirname(__file__))
from rsgeom import ATLAS, SKIN

OUT = os.path.join(os.path.dirname(__file__), "..", "textures")
os.makedirs(OUT, exist_ok=True)
rng = np.random.default_rng(1987)


def save(arr, name, mode="RGB"):
    a = np.clip(arr * 255.0 + 0.5, 0, 255).astype(np.uint8)
    Image.fromarray(a, mode if a.ndim == 3 else "L").save(os.path.join(OUT, name))
    print("wrote", name, a.shape)


def periodic_noise(n, sigma_u, sigma_v=None, seed=0):
    """Tileable noise: white noise filtered in frequency space (FFT is periodic)."""
    if sigma_v is None:
        sigma_v = sigma_u
    r = np.random.default_rng(seed)
    w = r.standard_normal((n, n))
    fy = np.fft.fftfreq(n)[:, None]
    fx = np.fft.fftfreq(n)[None, :]
    g = np.exp(-(fx ** 2) * (2 * np.pi * sigma_u) ** 2 / 2 - (fy ** 2) * (2 * np.pi * sigma_v) ** 2 / 2)
    out = np.real(np.fft.ifft2(np.fft.fft2(w) * g))
    out -= out.min()
    out /= out.max()
    return out


def rank_flat(a):
    """Histogram-equalise to a uniform 0..1 distribution (dissolve thresholds stay linear)."""
    flat = a.ravel()
    order = flat.argsort()
    ranks = np.empty_like(order)
    ranks[order] = np.arange(flat.size)
    return (ranks / (flat.size - 1)).reshape(a.shape)


def ss(e0, e1, x):
    t = np.clip((x - e0) / (e1 - e0), 0.0, 1.0)
    return t * t * (3 - 2 * t)


def in_rect(u, v, r, soft=0.0):
    u0, v0, u1, v1 = r
    if soft <= 0:
        return ((u >= u0) & (u < u1) & (v >= v0) & (v < v1)).astype(float)
    return ss(u0 - soft, u0 + soft, u) * (1 - ss(u1 - soft, u1 + soft, u)) * \
        ss(v0 - soft, v0 + soft, v) * (1 - ss(v1 - soft, v1 + soft, v))


def hash2(i, j, k=0):
    x = np.sin(i * 127.1 + j * 311.7 + k * 74.7) * 43758.5453
    return x - np.floor(x)


# ---------------------------------------------------------------- skin + masks
N = SKIN
px = (np.arange(N) + 0.5) / N
U, V = np.meshgrid(px, px)          # U across, V down (row 0 = top)
X = U * N
Y = V * N

fine = periodic_noise(N, 1.0, seed=1)
mid = periodic_noise(N, 6.0, seed=2)
coarse = periodic_noise(N, 20.0, seed=3)

metal = np.array([0.40, 0.43, 0.48])
skin = metal[None, None, :] * (0.80 + 0.12 * fine[..., None] + 0.16 * coarse[..., None])

# panels: 32 px bricks, odd rows shifted by 16
P = 32.0
row = np.floor(Y / P)
shift = (row % 2) * 16.0
col = np.floor((X + shift) / P)
lx = (X + shift) % P
ly = Y % P
pid_h = hash2(col, row)

# per-panel tone and paint
tone = 0.92 + 0.14 * hash2(col, row, 3)
skin *= tone[..., None]
paint_orange = (pid_h < 0.13)
paint_teal = (pid_h >= 0.13) & (pid_h < 0.27)
paint_dark = (pid_h >= 0.27) & (pid_h < 0.36)
stripe = ((X + Y) % 12.0) < 6.0
orange = np.where(stripe[..., None], np.array([0.95, 0.55, 0.08]), np.array([0.10, 0.09, 0.08]))
skin = np.where(paint_orange[..., None], orange * (0.85 + 0.15 * fine[..., None]), skin)
skin = np.where(paint_teal[..., None], np.array([0.12, 0.42, 0.46]) * (0.8 + 0.3 * mid[..., None]), skin)
skin = np.where(paint_dark[..., None], np.array([0.13, 0.13, 0.15]) * (0.85 + 0.3 * fine[..., None]), skin)

# grooves (dark) with a bevel highlight on the lower/right side
groove = ((lx < 1.6) | (ly < 1.6)).astype(float)
bevel = (((lx >= 1.6) & (lx < 3.0)) | ((ly >= 1.6) & (ly < 3.0))).astype(float) * (1 - groove)
skin = skin * (1 - 0.75 * groove[..., None]) + 0.10 * bevel[..., None]

# rivets at panel corners
rv = np.zeros_like(U)
for cx, cy in ((6, 6), (P - 6, 6), (6, P - 6), (P - 6, P - 6)):
    d = np.hypot(lx - cx, ly - cy)
    rv = np.maximum(rv, 1 - ss(1.2, 2.0, d))
    sh = np.hypot(lx - cx - 0.8, ly - cy - 0.8)
    skin *= (1 - 0.35 * (1 - ss(1.6, 2.6, sh)) * (1 - rv))[..., None]
skin = skin * (1 - rv[..., None]) + np.array([0.78, 0.80, 0.84]) * rv[..., None]

# region styles ------------------------------------------------------------
bar = in_rect(U, V, ATLAS["barrel"])
# barrel: darker blued steel, cooling rings across the shroud (u 0.56-0.75)
blued = np.array([0.24, 0.27, 0.33]) * (0.85 + 0.2 * fine[..., None] + 0.1 * coarse[..., None])
rings = (((X % 8.0) < 2.0) & (U > 0.5625) & (U < 0.75)).astype(float)
blued = blued * (1 - 0.6 * rings[..., None])
skin = skin * (1 - bar[..., None]) + blued * bar[..., None]
# grip: rubber with diamond knurl
grip = in_rect(U, V, ATLAS["grip"])
kn = (np.abs(((X + Y) % 6.0) - 3.0) + np.abs(((X - Y) % 6.0) - 3.0)) / 6.0
rubber = np.array([0.10, 0.10, 0.11]) * (0.7 + 0.6 * kn[..., None])
skin = skin * (1 - grip[..., None]) + rubber * grip[..., None]

# emissive channels (mask R) ------------------------------------------------
em = np.zeros_like(U)
em = np.maximum(em, in_rect(U, V, (0.05, 0.725, 0.45, 0.755), 0.004))            # body side channel
for cu in (0.08, 0.42):
    em = np.maximum(em, in_rect(U, V, (cu - 0.015, 0.565, cu + 0.015, 0.595), 0.003))  # body lights
em = np.maximum(em, in_rect(U, V, (0.52, 0.11, 0.98, 0.135), 0.004))             # barrel strip R side
em = np.maximum(em, in_rect(U, V, (0.52, 0.365, 0.98, 0.39), 0.004))             # barrel strip L side
em = np.maximum(em, in_rect(U, V, (0.275, 0.29, 0.475, 0.46), 0.006))             # energy cell window
em = np.maximum(em, 1 - ss(0.010, 0.016, np.hypot(U - 0.375, V - 0.125)))         # sight dot
for vv in (0.62, 0.74, 0.86):                                                     # sphere-only quadrant rings
    em = np.maximum(em, in_rect(U, V, (0.5, vv - 0.008, 1.0, vv + 0.008), 0.003))
for uu in (0.625, 0.875):
    em = np.maximum(em, in_rect(U, V, (uu - 0.006, 0.5, uu + 0.006, 1.0), 0.003))
em = np.clip(em, 0, 1)
glass = np.array([0.55, 0.80, 0.85])
skin = skin * (1 - em[..., None]) + glass * (0.85 + 0.15 * fine[..., None]) * em[..., None]

skin = np.clip(skin, 0, 1)
save(skin, "RSL_BASE.png")

metalmask = np.ones_like(U)
metalmask *= 1 - (paint_orange | paint_teal | paint_dark).astype(float) * 0.85
metalmask *= 1 - grip
metalmask *= 1 - em
metalmask *= 1 - groove * 0.7
grooves_soft = np.array(Image.fromarray((groove * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(1.2))) / 255.0
veins = np.clip(grooves_soft * 1.6, 0, 1)
save(np.stack([em, metalmask, veins], -1), "RSL_MASK.png")

# heat mask: R = progress along the barrel, G = barrel region
a = np.clip((U - 0.5) / 0.5, 0, 1)
heat = np.stack([a * bar, bar, np.zeros_like(U)], -1)
save(heat, "RSL_HEAT.png")

# ---------------------------------------------------------------- flow (scroll)
F = 128
f1 = periodic_noise(F, 1.2, 9.0, seed=11)    # streaks long along v
f2 = periodic_noise(F, 0.8, 3.0, seed=12)
fu = (np.arange(F) + 0.5) / F
FU, FV = np.meshgrid(fu, fu)
# bright travelling bands, integer frequencies keep it tileable
bands = np.exp(-((((FV * 3.0 + 0.12 * np.sin(2 * np.pi * FU * 2.0)) % 1.0) - 0.5) ** 2) / 0.0025)
flow = 0.55 * rank_flat(f1) ** 3 + 0.25 * f2 + 0.55 * bands * (0.4 + 0.6 * rank_flat(f2))
flow = np.clip(flow / flow.max(), 0, 1)
save(flow, "RSL_FLOW.png", "L")

# ---------------------------------------------------------------- noise
n = 0.55 * periodic_noise(256, 5.0, seed=21) + 0.3 * periodic_noise(256, 2.0, seed=22) + 0.15 * periodic_noise(256, 0.8, seed=23)
save(rank_flat(n), "RSL_NOISE.png", "L")

# ---------------------------------------------------------------- chrome matcap
M = 256
mp = (np.arange(M) + 0.5) / M
MX, MY = np.meshgrid(mp, mp)
nx = (MX - 0.5) * 2.0 / 0.98
ny = -(MY - 0.5) * 2.0 / 0.98       # image row 0 = top = normal pointing up
r2 = nx * nx + ny * ny
inside = r2 <= 1.0
nz = np.sqrt(np.clip(1.0 - r2, 0.0, 1.0))
# reflect the view ray (camera looks down -z, so V toward eye = +z)
Rx = 2 * nz * nx
Ry = 2 * nz * ny
Rz = 2 * nz * nz - 1
e = Ry
sky = np.stack([np.interp(e, [0, 0.25, 1], [0.80, 0.62, 0.30]),
                np.interp(e, [0, 0.25, 1], [0.84, 0.72, 0.45]),
                np.interp(e, [0, 0.25, 1], [0.90, 0.88, 0.80])], -1)
ground = np.stack([np.interp(-e, [0, 0.06, 0.3, 1], [0.05, 0.36, 0.22, 0.10]),
                   np.interp(-e, [0, 0.06, 0.3, 1], [0.05, 0.28, 0.17, 0.08]),
                   np.interp(-e, [0, 0.06, 0.3, 1], [0.06, 0.20, 0.12, 0.07])], -1)
env = np.where((e >= 0)[..., None], sky, ground)
# crisp dark horizon line: the classic chrome cue
env *= (1 - 0.85 * np.exp(-((e + 0.015) ** 2) / 0.0006))[..., None]
R = np.stack([Rx, Ry, Rz], -1)
for d, size, colr in (((-0.55, 0.55, 0.62), 0.965, (1.0, 1.0, 1.0)),
                      ((0.75, 0.25, 0.6), 0.985, (1.0, 0.85, 0.6))):
    d = np.array(d) / np.linalg.norm(d)
    k = R @ d
    env = env + np.array(colr) * ss(size, size + 0.01, k)[..., None]
# behind-the-object light (shows on the silhouette)
env = env + np.array([0.35, 0.45, 0.6]) * ss(0.2, 0.9, -Rz)[..., None] * 0.6
env = np.clip(env, 0, 1)
edge = np.array([0.30, 0.36, 0.45])
mat = np.where(inside[..., None], env, edge)
mimg = Image.fromarray((mat * 255).astype(np.uint8)).filter(ImageFilter.GaussianBlur(0.7))
mimg.save(os.path.join(OUT, "RSL_MATCAP.png"))
print("wrote RSL_MATCAP.png")
