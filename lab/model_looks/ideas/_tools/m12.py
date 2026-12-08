from lib import *
import kvx
im = canvas()
y = title(im, 'LOOT THAT LOOKS LIKE LOOT', 'lime', 2, 10)
text(im, (W // 2, y + 4), 'GNRC Reloaded\'s own voxel pickups (rendered from its .kvx files) and Visual Rewards\' kill bits, with the rarity spine on them.', (200, 200, 210), 13, 'Regular', 'ma')
V = '/tmp/wt_ubq/weaponsets/GNRC_Reloaded/voxels/'
items = [('MEDIA', 'Medikit', None), ('ARM2A', 'Mega Armor', None), ('CELPA', 'Cell Pack', None), ('SBOXA', 'Shell Box', None), ('BFUGA', 'BFG 9000', None)]
bands = [(175, 175, 185), (80, 210, 80), (70, 130, 250), (185, 80, 235), (255, 170, 40)]
pw = 560; py = y + 30
def row(yy, concept):
    global im
    bg = floor_bg(pw, 150, (14, 12, 22), (30, 26, 36), (70, 60, 90), 0.5); im.alpha_composite(bg, (20, yy))
    for i, (n, name, _) in enumerate(items):
        v = kvx.render(V + n + '.kvx', 2 if n != 'BFUGA' else 1)
        if v.width > 104: v = v.resize((104, int(104 * v.height / v.width)), Image.LANCZOS)
        cx = 20 + 56 + i * 112; base_y = yy + 118
        col = bands[i]
        if concept:
            im = ring(im, (cx, base_y), 46, 11, col, 3, 4)
            beam = Image.new('RGBA', (60, 130), (0, 0, 0, 0)); ImageDraw.Draw(beam).rectangle((22, 0, 38, 130), fill=col + (70,))
            im = add(im, beam.filter(ImageFilter.GaussianBlur(7)), (cx - 30, base_y - 128))
            g, o = glow(v, col, 6, 0.9, 1); im = add(im, g, (cx - v.width // 2 - o, base_y - v.height - 14 - o))
            im.alpha_composite(v, (cx - v.width // 2, base_y - v.height - 14))
            for k in range(3):
                l = Image.new('RGBA', (20, 20)); rr = random.Random(i * 7 + k); star(l, (10, 10), rr.randint(3, 6), (255, 255, 230)); im = add(im, l, (cx - 50 + rr.randint(0, 90), base_y - 80 + rr.randint(0, 50)))
        else:
            im.alpha_composite(v, (cx - v.width // 2, base_y - v.height))
        text(im, (cx, yy + 130), name, col if concept else (180, 180, 190), 11, 'SemiBold', 'ma')
chip(im, (28, py + 6), 'NOW', (150, 150, 160)); row(py, False); chip(im, (28, py + 6), 'NOW', (150, 150, 160))
row(py + 162, True); chip(im, (28, py + 168), 'CONCEPT: band ring + light shaft + glow + glints', GOLD)
wrap(im, (20, py + 322), 'Which band? By value: stimpack common .. megasphere / BFG legendary, or by what LegenDoom rolled. Ring and shaft are flat / Add sprites '
     'with a dynamic light only on epic and up (lights cost on Quest). Voxels are paletted, so a rarity recolour (a TRNSLATE translation) is clean on them, unlike true-colour model skins.', pw, (210, 210, 220), 12)
# kill bits
kx = 600; ky = py
text(im, (kx, ky), 'KILL BITS: SHAPE + TRAIL PER KIND', GOLD, 13, 'Bold')
bg = floor_bg(340, 300, (14, 12, 22), (38, 18, 26), (90, 40, 50), 0.6); im.alpha_composite(bg, (kx, ky + 20))
imp = sprite('green', 'TROOA1', 1); ox, oy = kx + 70, ky + 150
im.alpha_composite(tint(imp, (255, 255, 255), 0.5), (ox - imp.width // 2, oy - 30))
kinds = [((230, 50, 50), 'health', '+'), ((80, 220, 90), 'armour', 'shield'), ((255, 210, 60), 'ammo', 'pill'), ((170, 255, 170), 'off-hand ammo', 'pill'),
         ((255, 200, 50), 'GOLD', 'coin'), ((190, 200, 210), 'steel (Gun Cards)', 'bolt'), ((80, 200, 255), 'battery (FnF)', 'cell')]
target = (kx + 320, ky + 300)
rng = random.Random(3)
for k, (col, name, shape) in enumerate(kinds):
    ang = -1.25 + k * 0.4; r = 95 + (k % 2) * 60
    p = (ox + r * math.cos(ang) + 40, oy + r * math.sin(ang) * 0.8)
    L = Image.new('RGBA', im.size, (0, 0, 0, 0)); d = ImageDraw.Draw(L)
    for j in range(12):
        t = j / 12; q = (ox + (p[0] - ox) * t, oy + (p[1] - oy) * t - 18 * math.sin(math.pi * t)); rr = 1 + 3 * t
        d.ellipse((q[0] - rr, q[1] - rr, q[0] + rr, q[1] + rr), fill=col + (int(40 + 140 * t),))
    im = add(im, L.filter(ImageFilter.GaussianBlur(1)), (0, 0))
    G = Image.new('RGBA', (50, 50)); ImageDraw.Draw(G).ellipse((15, 15, 35, 35), fill=col + (255,)); im = add(im, G.filter(ImageFilter.GaussianBlur(6)), (int(p[0]) - 25, int(p[1]) - 25))
    d = ImageDraw.Draw(im); x_, y_ = p
    if shape == '+': d.rectangle((x_ - 6, y_ - 2, x_ + 6, y_ + 2), fill=(255, 255, 255)); d.rectangle((x_ - 2, y_ - 6, x_ + 2, y_ + 6), fill=(255, 255, 255))
    elif shape == 'shield': d.polygon([(x_ - 6, y_ - 6), (x_ + 6, y_ - 6), (x_ + 6, y_), (x_, y_ + 7), (x_ - 6, y_)], fill=col, outline=(255, 255, 255))
    elif shape == 'pill': d.rounded_rectangle((x_ - 3, y_ - 7, x_ + 3, y_ + 7), 3, fill=col, outline=(255, 255, 255))
    elif shape == 'coin': d.ellipse((x_ - 7, y_ - 7, x_ + 7, y_ + 7), fill=col, outline=(255, 250, 200), width=2); d.text((x_, y_), '$', font=font(10, 'Black'), fill=(120, 80, 0), anchor='mm')
    elif shape == 'bolt': d.polygon([(x_ - 6, y_ - 3), (x_ + 2, y_ - 7), (x_ + 6, y_ + 3), (x_ - 2, y_ + 7)], fill=col, outline=(255, 255, 255))
    elif shape == 'cell': d.rectangle((x_ - 4, y_ - 7, x_ + 4, y_ + 7), fill=col, outline=(255, 255, 255)); d.rectangle((x_ - 2, y_ - 9, x_ + 2, y_ - 7), fill=(255, 255, 255))
    text(im, (x_ + 12, y_ - 6), name, col, 11, 'SemiBold')
wrap(im, (kx, ky + 326), 'Today the bits are small orbs; one in five ammo bits is light green. A shape per kind reads at a glance in VR: sprite frames, no shader.', 340, (210, 210, 220), 12)
stamp(im, 'Pickups: GNRC Reloaded\'s .kvx voxels rendered isometric in PIL; imp from RSQ_BDXMTiers. Not engine output.')
save(im, '12_loot_pickups.png')
