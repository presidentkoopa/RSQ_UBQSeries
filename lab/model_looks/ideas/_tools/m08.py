from lib import *
im = canvas()
y = title(im, 'A SHADER FOR EVERY TIER', 'green', 2, 10)
text(im, (W // 2, y + 4), 'Each colour\'s painted frames are their own textures (rsrecolour/<colour>/...), so each tier can carry its own GLDEFS material: no per-actor data needed.', (200, 200, 210), 12, 'Regular', 'ma')
cw, chh = 152, 196; x0 = (W - cw * 6) // 2; y0 = y + 26
def jag(d, a, b, col, seed, w=2):
    rng = random.Random(seed); pts = [a]
    for k in range(1, 6):
        t = k / 6; pts.append((a[0] + (b[0] - a[0]) * t + rng.uniform(-7, 7), a[1] + (b[1] - a[1]) * t + rng.uniform(-7, 7)))
    pts.append(b); d.line(pts, fill=col + (255,), width=w)
fx = {}
def cell(i, tier, power, how):
    global im
    cx = x0 + (i % 6) * cw; cy = y0 + (i // 6) * chh
    tile = floor_bg(cw - 6, chh - 6, (18, 14, 26), (30, 22, 36), (55, 40, 70), 0.72); im.alpha_composite(tile, (cx, cy))
    s = sprite(tier.lower(), 'TROOA1', 2); sx, sy = cx + (cw - 6) // 2 - s.width // 2, cy + 30
    col = TC[tier.lower()]; L = Image.new('RGBA', (cw - 6, chh - 6), (0, 0, 0, 0)); d = ImageDraw.Draw(L)
    ox, oy = sx - cx, sy - cy; rng = random.Random(i); adds = []
    m = np.array(s)[..., 3] > 0; ys_, xs_ = np.nonzero(m)
    if tier == 'Green':
        for k in range(9):
            j = rng.randrange(len(xs_)); px, py = ox + xs_[j], oy + ys_[j]
            d.line((px, py, px, py + rng.randint(6, 18)), fill=(140, 255, 60, 230), width=2); d.ellipse((px - 2, py + 16, px + 2, py + 21), fill=(160, 255, 80, 255))
        s = add(s, silhouette(s, (40, 120, 0), 0.25), (0, 0))
    if tier == 'Blue':
        for k in range(5):
            a = (ox + rng.randint(0, s.width), oy + rng.randint(0, 40)); b = (a[0] + rng.randint(-30, 30), a[1] + rng.randint(20, 60)); jag(d, a, b, (160, 220, 255), k)
    if tier == 'Purple':
        echo = silhouette(s, (200, 90, 255), 0.35); L.alpha_composite(echo, (ox + 10, oy - 3)); L.alpha_composite(silhouette(s, (200, 90, 255), 0.18), (ox + 20, oy - 6))
    if tier == 'Cyan':
        a = np.array(s).astype(np.float32); top = m & ~np.roll(m, 2, 0)
        a[top, :3] = [235, 255, 255]; s = Image.fromarray(a.astype(np.uint8), 'RGBA')
        for k in range(10): star(L, (ox + rng.randint(0, s.width), oy + rng.randint(0, s.height)), rng.randint(3, 6), (220, 255, 255))
    if tier == 'Brown':
        for k in range(7):
            px, py = ox + rng.randint(-6, s.width + 6), oy + rng.randint(-10, s.height - 20)
            d.line((px - 4, py, px + 4, py), fill=(140, 255, 120, 255), width=2); d.line((px, py - 4, px, py + 4), fill=(140, 255, 120, 255), width=2)
    if tier == 'Yellow':
        for k in range(14):
            j = rng.randrange(len(xs_));
            if ys_[j] > 60: continue
            px, py = ox + xs_[j], oy + ys_[j]; h = rng.randint(8, 22)
            d.polygon([(px - 4, py), (px + 4, py), (px + rng.randint(-3, 3), py - h)], fill=(255, rng.randint(120, 210), 30, 220))
    if tier == 'FireBlu':
        g1, o = glow(s, (255, 110, 30), 6, 1.3); adds.append((g1, (sx - o - 5, sy - o))); g2, o = glow(s, (60, 140, 255), 6, 1.3); adds.append((g2, (sx - o + 5, sy - o)))
    if tier == 'Gray':
        a = np.array(s).astype(np.float32); n = noise(s.width, s.height, 2, 9)[..., None]
        l = a[..., :3].mean(-1, keepdims=True); a[..., :3] = l * (0.75 + 0.5 * n); s = Image.fromarray(np.clip(a, 0, 255).astype(np.uint8), 'RGBA')
        dd = ImageDraw.Draw(s)
        for k in range(4):
            p = (rng.randint(15, s.width - 15), rng.randint(20, s.height - 30)); jag(dd, p, (p[0] + rng.randint(-14, 14), p[1] + rng.randint(10, 22)), (40, 40, 44), k, 1)
        s.putalpha(Image.fromarray((m * 255).astype(np.uint8), 'L'))
    if tier == 'Red':
        a = np.array(s).astype(np.float32); r = a[..., 0] > 150
        hot = Image.fromarray(np.where(r[..., None], [255, 60, 40, 255], [0, 0, 0, 0]).astype(np.uint8), 'RGBA')
        g, o = glow(hot, (255, 40, 30), 4, 2.0, 0); adds.append((g, (sx - o, sy - o)))
    if tier == 'Abyss':
        a = np.array(s).astype(np.float32); band = ((np.arange(s.height) // 3) % 2 == 0)[:, None]
        a[..., 3] = a[..., 3] * np.where(band, 0.85, 0.35); s = Image.fromarray(a.astype(np.uint8), 'RGBA')
        for k in range(18):
            j = rng.randrange(len(xs_)); d.point((ox + xs_[j], oy + ys_[j]), fill=(230, 220, 255, 255))
    if tier == 'Black':
        sm = Image.new('RGBA', L.size, (0, 0, 0, 0)); ds = ImageDraw.Draw(sm)
        for k in range(16):
            px, py = ox + rng.randint(-10, s.width + 10), oy + rng.randint(-10, s.height); r = rng.randint(6, 14)
            ds.ellipse((px - r, py - r, px + r, py + r), fill=(70, 66, 80, 150))
        L.alpha_composite(sm.filter(ImageFilter.GaussianBlur(5)))
    if tier == 'White':
        g, o = glow(s, (255, 230, 150), 7, 1.4, 1); adds.append((g, (sx - o, sy - o)))
        d.ellipse((ox + s.width // 2 - 22, oy - 12, ox + s.width // 2 + 22, oy - 2), outline=(255, 230, 140, 255), width=2)
    if tier in ('FireBlu', 'White'):
        for g, p in adds: im = add(im, g, p)
    if tier in ('Black', 'Purple'): im.alpha_composite(L, (cx, cy))
    im.alpha_composite(s, (sx, sy))
    if tier == 'Red':
        for g, p in adds: im = add(im, g, p)
    if tier in ('Blue', 'Cyan', 'Brown', 'Yellow', 'White'): im = add(im, L, (cx, cy))
    if tier in ('Green', 'Abyss'): im.alpha_composite(L, (cx, cy))
    text(im, (cx + 6, cy + 4), tier.upper(), col if tier != 'Black' else (150, 150, 165), 13, 'Black')
    text(im, (cx + (cw - 6) - 6, cy + 6), power, (190, 190, 200), 10, 'Regular', 'ra')
    wrap(im, (cx + 6, cy + chh - 48), how, cw - 16, (200, 200, 210), 10, 'Regular', 2)
rows = [('Green', 'acid', 'drip mask scrolls down (timer)'), ('Blue', 'zap', 'arc texture flickers, Add'),
        ('Purple', 'extra shot', 'echo copy: offset UVs, alpha'), ('Cyan', 'ice', 'frost rim + glints from a noise map'),
        ('Brown', 'healing', 'green pulse + particles'), ('Yellow', 'fire', 'flame mask on top half, emissive'),
        ('FireBlu', 'twin shots', 'split hue rim, two-tone'), ('Gray', 'stone skin', 'desaturate x grain + crack map, no glow'),
        ('Red', 'rage', 'red channel pulses (veins glow)'), ('Abyss', 'phasing', 'scanline alpha + star field'),
        ('Black', 'call for help', 'smoke wisps (particles)'), ('White', 'boss', 'gold rim light + halo')]
for i, r in enumerate(rows): cell(i, *r)
wrap(im, (20, y0 + 2 * chh + 2), 'MonsterRecolour\'s bake already writes a GLDEFS line per frame (its brightmaps). Write a material block instead: brightmap + shader per colour. '
     'Fullbright parts stay fullbright. Cost: one extra texture read per pixel of that monster; test the GLES path on Quest before shipping all twelve.', W - 40, (210, 210, 220), 12)
stamp(im)
save(im, '08_tier_shaders.png')
