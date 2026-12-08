from lib import *
im = canvas()
y = title(im, 'WEAR YOU CAN SEE', 'grey', 2, 10)
text(im, (W // 2, y + 4), 'RSQ Gun Cards\' Weapon Condition (off by default) today lives on the watch card. Put it on the gun: four skins, swapped by band.', (200, 200, 210), 13, 'Regular', 'ma')
gun = key_gun(SRC + '/g_rifle.png'); gun = gun.resize((206, int(206 * gun.height / gun.width)), Image.LANCZOS)
m = np.array(gun)[..., 3] > 0
def scuff(g, amt, seed):
    a = np.array(g).astype(np.float32); rng = np.random.default_rng(seed); h, w = m.shape
    for k in range(int(40 * amt)):
        x, y_ = rng.integers(0, w), rng.integers(0, h); L = rng.integers(4, 14)
        for j in range(L):
            xx, yy = min(w - 1, x + j), min(h - 1, y_ + j // 3)
            if m[yy, xx]: a[yy, xx, :3] = a[yy, xx, :3] * 0.4 + 150
    return Image.fromarray(np.clip(a, 0, 255).astype(np.uint8), 'RGBA')
def rust(g, amt, seed):
    a = np.array(g).astype(np.float32); n = noise(g.width, g.height, 6, seed)
    r = (n > 1 - amt) & m; a[r, :3] = a[r, :3] * 0.35 + np.array([150, 70, 25]) * 0.65 * (0.7 + 0.6 * n[r, None])
    return Image.fromarray(np.clip(a, 0, 255).astype(np.uint8), 'RGBA')
def cracks(g, seed):
    L = Image.new('RGBA', g.size, (0, 0, 0, 0)); d = ImageDraw.Draw(L); rng = random.Random(seed)
    ys_, xs_ = np.nonzero(m)
    for k in range(9):
        j = rng.randrange(len(xs_)); p = (xs_[j], ys_[j]); pts = [p]
        for s in range(5): p = (p[0] + rng.randint(-8, 8), p[1] + rng.randint(-5, 5)); pts.append(p)
        d.line(pts, fill=(255, 90, 20, 255), width=2)
    L.putalpha(Image.fromarray((np.array(L)[..., 3] * m).astype(np.uint8), 'L')); return L
bands = [(100, 'NEW', (60, 200, 70), 'rifle.png', 'x1.00'), (62, 'WORN', (240, 220, 50), 'rifle_worn.png', 'x0.85, slower'),
         (31, 'RUSTED', (240, 130, 40), 'rifle_rust.png', 'x0.60, backfires'), (7, 'CRITICAL', (220, 40, 40), 'rifle_crit.png', 'x1.80, MISFIRE')]
cw = 230; x0 = 15; gy = y + 40
for i, (cnd, name, col, skin, eff) in enumerate(bands):
    x = x0 + i * cw
    tile = Image.new('RGBA', (cw - 10, 300), (20, 20, 28, 255)); im.alpha_composite(tile, (x, gy))
    g = gun
    if i >= 1: g = scuff(g, i, i)
    if i >= 2: g = rust(g, 0.25 + 0.2 * (i - 2), 5 + i)
    gx, gyy = x + 7, gy + 40
    if i == 3:
        c = cracks(g, 3); g = g.copy(); g.alpha_composite(c)
        gl, o = glow(c, (255, 80, 20), 5, 2.2, 0); im.alpha_composite(g, (gx, gyy)); im = add(im, gl, (gx - o, gyy - o))
        sm = Image.new('RGBA', (cw - 10, 90), (0, 0, 0, 0)); ds = ImageDraw.Draw(sm); rng = random.Random(2)
        for k in range(12):
            px, py = rng.randint(60, 200), rng.randint(0, 60); r = rng.randint(5, 12); ds.ellipse((px - r, py - r, px + r, py + r), fill=(120, 120, 130, 90))
        im.alpha_composite(sm.filter(ImageFilter.GaussianBlur(4)), (x, gy))
        for k in range(10):
            l = Image.new('RGBA', (20, 20)); star(l, (10, 10), random.Random(k).randint(2, 5), (255, 200, 80)); im = add(im, l, (gx + 150 + random.Random(k * 3).randint(0, 50), gyy - 10 + random.Random(k * 7).randint(0, 30)))
    else: im.alpha_composite(g, (gx, gyy))
    chip(im, (x + 6, gy + 6), name, col, 12)
    text(im, (x + cw - 18, gy + 8), skin, (150, 150, 165), 10, 'Regular', 'ra')
    # the watch card as it is today, with the CND line
    cy = gy + 160; box(im, (x + 10, cy, x + cw - 20, cy + 110), (40, 200, 220), 2, fill=(14, 30, 36), r=6)
    text(im, (x + 22, cy + 10), 'RIFLE', (210, 245, 250), 18, 'Black'); text(im, (x + cw - 30, cy + 14), '30 | 120', (210, 245, 250), 13, 'Bold', 'ra')
    text(im, (x + 22, cy + 44), 'CND', (180, 220, 230), 12, 'Bold')
    A.bar(im, x + 60, cy + 47, cw - 130, 10, cnd / 100, col, (30, 40, 46))
    text(im, (x + cw - 30, cy + 42), str(cnd), col, 14, 'Black', 'ra')
    text(im, (x + 22, cy + 72), 'damage ' + eff, (190, 200, 205), 11, 'Regular')
    if i == 3: text(im, (x + (cw - 10) // 2, gy + 128), 'BACKFIRE!', (255, 90, 40), 18, 'Black', 'ma')
yy = gy + 312
wrap(im, (20, yy), 'Stock: the four skins are baked once per gun (scratch, rust and crack masks over the gun\'s own texture). The condition band picks the skin with '
     'A_ChangeModel / SurfaceSkin on the weapon\'s model (PSprite models accept it). Crack glow = a brightmap on the crit skin; smoke and sparks are particles. '
     'With 23 BD guns, 10 GNRC, 13 WoS that is a lot of skins: start with one decal sheet shared by all guns via a second model surface.', W - 40, (210, 210, 220), 12)
stamp(im)
save(im, '09_weapon_wear.png')
