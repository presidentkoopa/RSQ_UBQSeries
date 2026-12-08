from lib import *
im = canvas()
y = title(im, 'BLADES THAT SHOW THE HIT', 'purple', 2, 10)
text(im, (W // 2, y + 4), 'RSQ Saber and RSQ ShieldSaw: swing trails, a heat rim that grows while you grind, and ring marks in the target\'s band colour.', (200, 200, 210), 13, 'Regular', 'ma')
# ---- saber: trail ribbon on the series' screenshot
sc = screen('saber_two_sabers.jpg'); sc = fit(sc, 560, 200)
px, py = 20, y + 30
L = Image.new('RGBA', sc.size, (0, 0, 0, 0)); d = ImageDraw.Draw(L)
# the red blade runs about from (80,160) hilt to (205,75) tip in this crop; sweep the ribbon back along an arc
hilt = (92, 196)
for k in range(14, 0, -1):
    t = k / 14.0; ang0 = math.radians(-46 + 44 * t); ang1 = math.radians(-46 + 44 * (t - 1 / 14))
    r0, r1 = 70, 175
    p = [(hilt[0] + r0 * math.cos(ang0), hilt[1] + r0 * math.sin(ang0)), (hilt[0] + r1 * math.cos(ang0), hilt[1] + r1 * math.sin(ang0)),
         (hilt[0] + r1 * math.cos(ang1), hilt[1] + r1 * math.sin(ang1)), (hilt[0] + r0 * math.cos(ang1), hilt[1] + r0 * math.sin(ang1))]
    d.polygon(p, fill=(255, 50, 40, int(150 * (1 - t) + 20)))
sc = add(sc, L.filter(ImageFilter.GaussianBlur(3)), (0, 0)); sc = add(sc, L.filter(ImageFilter.GaussianBlur(10)), (0, 0))
# clash flash where the two blades would meet
c = Image.new('RGBA', (120, 120), (0, 0, 0, 0)); ImageDraw.Draw(c).ellipse((40, 40, 80, 80), fill=(255, 240, 255, 255)); c = c.filter(ImageFilter.GaussianBlur(12))
sc = add(sc, c, (370, 20)); sc = add(sc, c, (370, 20))
for a in range(10):
    ang = a * math.pi / 5 + 0.2; ImageDraw.Draw(sc).line((430 + 12 * math.cos(ang), 80 + 12 * math.sin(ang), 430 + 40 * math.cos(ang), 80 + 40 * math.sin(ang)), fill=(255, 230, 255, 255), width=2)
im.alpha_composite(sc, (px, py)); box(im, (px, py, px + 560, py + 200), (200, 80, 230), 2)
chip(im, (px + 8, py + 8), 'SABER: swing ribbon + clash star', (200, 80, 230))
text(im, (px + 6, py + 204), 'Ribbon: quads or Add particles along the tip path, alpha by tip speed. Only fast cuts draw.', (190, 190, 200), 11, 'Regular')
# blade colour by state
by = py + 228; text(im, (px, by), 'BLADE COLOUR FOLLOWS THE GAME (skin swap on the blade surface)', GOLD, 12, 'Bold')
states = [('idle', (80, 140, 255)), ('combo x10', (255, 150, 40)), ('SlowMo', (60, 230, 230)), ('Boss fight', (255, 40, 40)), ('legendary', (255, 210, 90)), ('Force Grip', (180, 80, 255))]
for i, (n, col) in enumerate(states):
    x = px + i * 94; bl = Image.new('RGBA', (90, 60), (0, 0, 0, 0)); dd = ImageDraw.Draw(bl)
    dd.line((10, 50, 80, 12), fill=col + (255,), width=9); g = bl.filter(ImageFilter.GaussianBlur(6))
    tile = Image.new('RGBA', (90, 60), (18, 16, 24, 255)); im.alpha_composite(tile, (x, by + 18)); im = add(im, g, (x, by + 18)); im = add(im, g, (x, by + 18))
    ImageDraw.Draw(im).line((x + 10, by + 68, x + 80, by + 30), fill=(255, 255, 255, 255), width=3)
    ImageDraw.Draw(im).line((x + 4, by + 72, x + 14, by + 66), fill=(120, 120, 130, 255), width=6)
    text(im, (x + 45, by + 82), n, col, 11, 'SemiBold', 'ma')
# ---- shieldsaw
sx = 600; sy = y + 30
text(im, (sx, sy), 'SHIELDSAW: HEAT RIM WHILE IT GRINDS', GOLD, 12, 'Bold')
def disc(r, heat):
    D = Image.new('RGBA', (2 * r + 40, 2 * r + 40), (0, 0, 0, 0)); dd = ImageDraw.Draw(D); c0 = r + 20
    hot = [(110, 110, 120), (200, 90, 40), (255, 150, 50), (255, 240, 200)][heat]
    for k in range(24):
        ang = k * math.pi / 12; ang2 = ang + math.pi / 24
        dd.polygon([(c0 + r * math.cos(ang), c0 + r * math.sin(ang)), (c0 + (r + 7) * math.cos(ang + 0.07), c0 + (r + 7) * math.sin(ang + 0.07)), (c0 + r * math.cos(ang2), c0 + r * math.sin(ang2))], fill=hot + (255,))
    dd.ellipse((c0 - r, c0 - r, c0 + r, c0 + r), fill=(60, 62, 70, 255), outline=hot + (255,), width=4)
    dd.ellipse((c0 - r * 0.62, c0 - r * 0.62, c0 + r * 0.62, c0 + r * 0.62), fill=(90, 92, 100, 255), outline=(40, 40, 46, 255), width=2)
    dd.ellipse((c0 - 8, c0 - 8, c0 + 8, c0 + 8), fill=(160, 40, 40, 255))
    return D, c0
for i, (lab, h) in enumerate([('cold', 0), ('revved', 1), ('grinding 1 s', 2), ('white-hot 3 s', 3)]):
    D, c0 = disc(30, h); x = sx + i * 88; yy = sy + 18
    tile = Image.new('RGBA', (84, 96), (18, 16, 24, 255)); im.alpha_composite(tile, (x, yy))
    if h:
        ringl = Image.new('RGBA', D.size, (0, 0, 0, 0)); ImageDraw.Draw(ringl).ellipse((c0 - 36, c0 - 36, c0 + 36, c0 + 36), outline=[(0, 0, 0), (255, 90, 30), (255, 150, 50), (255, 240, 200)][h] + (255,), width=6)
        im = add(im, ringl.filter(ImageFilter.GaussianBlur(4 + 2 * h)), (x + 42 - c0, yy + 44 - c0))
    im.alpha_composite(D, (x + 42 - c0, yy + 44 - c0))
    text(im, (x + 42, yy + 82), lab, (200, 200, 210), 10, 'SemiBold', 'ma')
# throw path through ringed monsters
ty = sy + 130; text(im, (sx, ty), 'RINGS IN THE BAND COLOUR, NUMBERED IN THROW ORDER', GOLD, 12, 'Bold')
bg = floor_bg(340, 196, (16, 12, 24), (40, 16, 24), (90, 30, 40), 0.42); im.alpha_composite(bg, (sx, ty + 18))
mons = [('green', 30, 150), ('blue', 120, 120), ('purple', 220, 140), ('red', 280, 100)]
pts = [(sx + 170, ty + 200)]
for k, (cname, mx, my) in enumerate(mons):
    s = sprite(cname, 'TROOA1', 1); X, Y = sx + mx, ty + 18 + my - s.height + 40
    im.alpha_composite(s, (X - s.width // 2, Y)); pts.append((X, Y + 25))
    col = TC[cname]; im = ring(im, (X, Y + s.height - 2), 22, 6, col, 2, 2)
    text(im, (X, Y - 16), str(k + 1), col, 14, 'Black', 'ma')
d = ImageDraw.Draw(im)
for a, b in zip(pts, pts[1:]):
    for t in np.linspace(0, 1, 14)[::2]: d.ellipse((a[0] + (b[0] - a[0]) * t - 2, a[1] + (b[1] - a[1]) * t - 2, a[0] + (b[0] - a[0]) * t + 2, a[1] + (b[1] - a[1]) * t + 2), fill=(255, 200, 120, 255))
D, c0 = disc(14, 2); im.alpha_composite(D, (pts[0][0] - c0, pts[0][1] - c0 - 6))
wrap(im, (sx, ty + 222), 'Heat: 4 skins (or a brightmap + Add rim actor), picked by grind time. Rings exist today; colour them from RSQ Monsters\' tier read.', 340, (190, 190, 200), 11)
stamp(im, 'Saber scene: the series\' own screenshot; ShieldSaw disc drawn as a stand-in for its model. Not engine output.')
save(im, '10_saber_shieldsaw.png')
