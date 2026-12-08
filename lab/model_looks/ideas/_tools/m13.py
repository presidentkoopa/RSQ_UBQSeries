from lib import *
im = canvas()
y = title(im, 'LIT RIG AND HOT GRENADES', 'amber', 2, 10)
text(im, (W // 2, y + 4), 'RSQ Tactical Rig: ghosts of what each holster holds, bright when a hand comes near. RSQ Grenade: the fuse you can see.', (200, 200, 210), 13, 'Regular', 'ma')
# marine
mar = Image.open(ART + '/marine/PLAYA1.png').convert('RGBA'); mar = mar.resize((mar.width * 6, mar.height * 6), Image.NEAREST)
bg = floor_bg(470, 410, (14, 12, 22), (26, 20, 34), (60, 46, 80), 0.86); im.alpha_composite(bg, (20, y + 28))
mx, my = 20 + 235 - mar.width // 2, y + 50
im.alpha_composite(grade(mar, 0.5, (0.8, 0.8, 0.85)), (mx, my))
guns = {'riot': key_gun(SRC + '/g_riot.png'), 'rifle': key_gun(SRC + '/g_rifle.png'), 'beretta': key_gun(SRC + '/g_beretta.png'), 'nova': key_gun(SRC + '/w_nova.png'), 'mp40': key_gun(SRC + '/w_mp40.png'), '1911': key_gun(SRC + '/w_1911.png')}
slots = [('L shoulder', 'rifle', (mx + 10, my + 40), 0.42, False), ('R shoulder', 'nova', (mx + 190, my + 40), 0.42, False),
         ('L chest', 'beretta', (mx + 40, my + 110), 0.25, False), ('R chest', '1911', (mx + 170, my + 110), 0.25, False),
         ('L hip', 'mp40', (mx + 20, my + 210), 0.36, False), ('R hip', 'riot', (mx + 200, my + 205), 0.42, True)]
for name, gname, (cx, cy), sc, hot in slots:
    g = guns[gname]; g = g.resize((int(g.width * sc * 1.6), int(g.height * sc * 1.6)), Image.LANCZOS)
    col = (255, 200, 80) if hot else (70, 200, 255)
    sil = silhouette(g, col, 0.9 if hot else 0.2)
    gl, o = glow(g, col, 5 if hot else 3, 1.6 if hot else 0.3, 1)
    im = add(im, gl, (cx - g.width // 2 - o, cy - g.height // 2 - o))
    if hot: im.alpha_composite(g, (cx - g.width // 2, cy - g.height // 2))
    im = add(im, sil, (cx - g.width // 2, cy - g.height // 2))
    text(im, (cx, cy + g.height // 2 + 2), name, col, 10, 'SemiBold', 'ma')
# a hand near the R hip
d = ImageDraw.Draw(im); hx, hy = mx + 262, my + 196
d.ellipse((hx - 14, hy - 10, hx + 14, hy + 10), fill=(230, 180, 150, 255), outline=(0, 0, 0, 255))
arrow(im, (hx + 20, hy + 60), (hx + 4, hy + 14), (255, 200, 80))
text(im, (hx + 14, hy + 62), 'DRAW: Riot Shotgun', (255, 200, 80), 13, 'Bold', 'ma')
# belt items
for k, col in enumerate([(220, 40, 40), (60, 110, 235), (240, 200, 40)]):
    d.rectangle((mx + 100 + k * 9, my + 186, mx + 106 + k * 9, my + 196), fill=col + (255,), outline=(0, 0, 0, 255))
text(im, (mx + 112, my + 200), 'keyring', (190, 190, 200), 10, 'Regular', 'ma')
wrap(im, (30, y + 400), 'Ghost = the holstered gun\'s own model, Add style, alpha 0.3, brightened by hand distance (the Rig already measures it). Rarity colour on the ghost tells you the legendary at a glance.', 450, (210, 210, 220), 11)
# grenade cook
gx = 510; gy = y + 28
text(im, (gx, gy), 'COOKING: THE BODY HEATS WITH THE FUSE', GOLD, 13, 'Bold')
def grenade(heat, band, t):
    G = Image.new('RGBA', (90, 120), (0, 0, 0, 0)); d = ImageDraw.Draw(G)
    d.rounded_rectangle((22, 30, 68, 110), 16, fill=(52, 56, 60, 255), outline=(20, 20, 24, 255), width=2)
    for k in range(4): d.line((24, 45 + k * 16, 66, 45 + k * 16), fill=(30, 32, 36, 255), width=2)
    d.rectangle((22, 62, 68, 72), fill=band + (255,))
    d.rectangle((36, 16, 54, 32), fill=(90, 92, 96, 255)); d.arc((48, 6, 70, 28), 200, 520, fill=(170, 170, 175, 255), width=3)
    if heat > 0:
        hot = Image.new('RGBA', G.size, (0, 0, 0, 0)); ImageDraw.Draw(hot).rounded_rectangle((24, 32, 66, 108), 14, fill=(255, int(60 + 120 * heat), 20, int(200 * heat)))
        G = add(G, hot.filter(ImageFilter.GaussianBlur(2)), (0, 0))
    return G
types = [('Frag', (90, 160, 60)), ('Incendiary', (255, 110, 30)), ('Freeze', (100, 220, 255)), ('Charm', (255, 120, 200))]
for i, (heat, lab) in enumerate([(0, 'pin out'), (0.25, '1 s'), (0.5, '2 s: blink faster'), (0.95, '3 s: THROW!')]):
    x = gx + i * 108; G = grenade(heat, (90, 160, 60), i)
    tile = Image.new('RGBA', (100, 150), (20, 18, 26, 255)); im.alpha_composite(tile, (x, gy + 20))
    if heat:
        gl, o = glow(G, (255, 90, 20), int(6 + 6 * heat), 0.5 + 1.2 * heat, 1); im = add(im, gl, (x + 5 - o, gy + 30 - o))
    im.alpha_composite(G, (x + 5, gy + 30))
    text(im, (x + 50, gy + 152), lab, (255, 120, 60) if heat > 0.9 else (200, 200, 210), 11, 'SemiBold', 'ma')
ty = gy + 190; text(im, (gx, ty), 'TYPE COLOUR ALSO ON THE TRAIL AND THE BLAST RING', GOLD, 13, 'Bold')
bg2 = floor_bg(430, 150, (14, 12, 22), (30, 20, 30), (80, 50, 70), 0.55); im.alpha_composite(bg2, (gx, ty + 20))
for i, (n, col) in enumerate(types):
    x0, y0 = gx + 20 + i * 100, ty + 140; L = Image.new('RGBA', im.size, (0, 0, 0, 0)); d = ImageDraw.Draw(L)
    for j in range(20):
        t = j / 20; px = x0 + 70 * t; py = y0 - 100 * t + 110 * t * t; r = 1 + 3 * t
        d.ellipse((px - r, py - r, px + r, py + r), fill=col + (int(60 + 150 * t),))
    im = add(im, L.filter(ImageFilter.GaussianBlur(1.5)), (0, 0))
    im = ring(im, (x0 + 72, y0 + 4), 28, 7, col, 2, 3)
    G = grenade(0, col, 0).resize((24, 32), Image.LANCZOS); im.alpha_composite(G, (x0 + 60, y0 - 26))
    text(im, (x0 + 40, ty + 26), n, col, 12, 'Bold', 'ma')
wrap(im, (gx, ty + 178), 'Heat: a skin swap per fuse quarter (or one brightmapped skin + a pulsing Add shell copy). Trail: particles in the type colour the Grenade mod already answers to the Rig and the Wheel.', 430, (210, 210, 220), 11)
stamp(im, 'Marine: the series\' README sprite; guns cut from the armoury cards; the grenade is drawn as a stand-in. Not engine output.')
save(im, '13_rig_and_grenade.png')
