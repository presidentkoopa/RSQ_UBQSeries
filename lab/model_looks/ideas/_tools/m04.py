from lib import *
im = canvas()
y = title(im, 'DISSOLVE DEATHS', 'purple', 2, 10)
text(im, (W // 2, y + 4), 'For monsters with no gore of their own (Colourful Hell, EX bosses, thralls leaving on a lost fight) or as a switch: burn away from the edges.', (200, 200, 210), 13, 'Regular', 'ma')
def load(c, n, k):
    s = Image.open(f'{SRC}/{c}_{n}.png').convert('RGBA'); s = s.crop(s.getbbox()); return s.resize((s.width * k, s.height * k), Image.NEAREST)
def field(s, mode, seed):
    n = noise(s.width, s.height, 11, seed); n = (n - n.min()) / (n.max() - n.min() + 1e-6)
    if mode == 'up':
        yy = np.linspace(1, 0, s.height)[:, None] * np.ones((1, s.width)); return np.clip(0.3 * n + 0.7 * yy, 0, 1)
    if mode == 'shards':
        n2 = noise(s.width, s.height, 14, seed + 7); return np.clip(0.3 * n + 0.7 * (np.floor(n2 * 6) / 6), 0, 1)
    return n
def dis(s, t, f, edge, ew=0.08):
    a = np.array(s).astype(np.float32); alive = (f > t) & (a[..., 3] > 0); rim = alive & (f < t + ew)
    a[..., 3] = np.where(alive, a[..., 3], 0)
    a[rim, :3] = np.clip(np.array(edge, np.float32) * 0.85 + 80, 0, 255)
    body = alive & ~rim
    a[body, :3] = a[body, :3] * (1 - 0.5 * t) + np.array(edge, np.float32) * 0.5 * t
    return Image.fromarray(a.astype(np.uint8), 'RGBA'), rim
rows = [('red', 'HEADA1', 'EMBER', 'any tier: edge in the tier colour, embers rise', (255, 140, 40), 'noise', 3),
        ('abyss', 'TROOA1', 'VOID', 'Abyss: edge violet, the hole shows stars', (150, 90, 255), 'shards', 5),
        ('white', 'BAROA1', 'ASCEND', 'White boss: burns from the feet up, gold', (255, 210, 90), 'up', 9)]
ts = [0.0, 0.25, 0.45, 0.65, 0.85, 1.0]
rh = 124; r0 = y + 42; fw = 136; x0 = 130
for ri, (c, n, name, sub, edge, mode, seed) in enumerate(rows):
    yy = r0 + ri * rh
    text(im, (20, yy + 30), name, edge, 18, 'Black'); wrap(im, (20, yy + 56), sub, 104, (190, 190, 200), 11)
    s = load(c, n, 2)
    if s.height > rh - 14: s = s.resize((int(s.width * (rh - 14) / s.height), rh - 14), Image.NEAREST)
    f = field(s, mode, seed)
    for k, t in enumerate(ts):
        x = x0 + k * fw
        tile = Image.new('RGBA', (fw - 6, rh - 6), (22, 18, 30, 255)); im.alpha_composite(tile, (x, yy))
        sx, sy = x + (fw - 6) // 2 - s.width // 2, yy + rh - 8 - s.height
        if mode == 'shards':   # stars through the holes
            d = ImageDraw.Draw(im); rng = random.Random(k)
            m = (np.array(s)[..., 3] > 0) & (f <= t)
            ys_, xs_ = np.nonzero(m)
            for j in range(0, len(xs_), max(1, len(xs_) // 25 + 1)):
                d.point((sx + xs_[j], sy + ys_[j]), fill=(220, 200, 255, 255))
        o, rim = dis(s, t, f, edge)
        if t < 1.0:
            g, gp = glow(silhouette(o, edge) if rim.any() else o, edge, 5, 0.25 + 0.9 * t, 0); im = add(im, g, (sx - gp, sy - gp))
            im.alpha_composite(o, (sx, sy))
        rng = random.Random(ri * 10 + k)
        for j in range(int(30 * min(1.0, t + 0.1))):
            ex = sx + rng.random() * s.width; ey = sy + s.height * (1 - rng.random() ** 0.6) - t * 30 * rng.random()
            if mode == 'up': ey = sy + s.height * rng.random() - 40 * t * rng.random()
            l = Image.new('RGBA', (8, 8)); ImageDraw.Draw(l).ellipse((2, 2, 5, 5), fill=edge + (255,)); im = add(im, l, (int(ex) - 4, int(ey) - 4))
        if mode == 'up' and 0.2 < t:
            col = Image.new('RGBA', (s.width, rh - 8), (0, 0, 0, 0)); ImageDraw.Draw(col).rectangle((s.width // 2 - 8, 0, s.width // 2 + 8, rh), fill=(255, 220, 140, int(90 * t)))
            im = add(im, col.filter(ImageFilter.GaussianBlur(6)), (sx, yy + 2))
        if ri == 0: text(im, (x + (fw - 6) // 2, r0 - 14), 't = %.2f' % t, (170, 170, 180), 10, 'Regular', 'ma')
yb = r0 + 3 * rh + 2
wrap(im, (20, yb), 'Stock: bake the dissolve into frames of the last death frame (as MonsterRecolour bakes colours), played by a corpse actor; or a GLDEFS material '
     'on those frames thresholding noise by timer. One shader with a per-actor "t" (any monster, any moment) needs REMA.', W - 40, (210, 210, 220), 12)
stamp(im)
save(im, '04_dissolve_deaths.png')
