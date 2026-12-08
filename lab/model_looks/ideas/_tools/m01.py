from lib import *
im = canvas()
y = title(im, 'ONE RARITY LANGUAGE', 'gold', 2, 10)
text(im, (W // 2, y + 4), 'Today the series ranks things in five colour systems. Proposal: one spine of six bands that every mod draws from.', (200, 200, 210), 13, 'Regular', 'ma')
# ---- TODAY
y0 = y + 28
text(im, (20, y0), 'TODAY', GOLD, 15, 'Bold')
rows = [
 ('Monster tiers (RSQ Monsters)', [c for _, c in TIERS], [n for n, _ in TIERS]),
 ('LegenDoom rarity / kiosk', [(70, 200, 70), (70, 120, 240), (170, 70, 210), (255, 150, 40)], ['Common 150', 'Uncommon 250', 'Rare 500', 'Epic 900']),
 ('Champions (Miniboss)', [(220, 40, 40), (120, 20, 20), (70, 200, 70), (20, 100, 30), (60, 110, 235), (255, 205, 60)], ['Red', 'Dark Red', 'Green', 'Dark Green', 'Blue', 'Gold']),
 ('Score / crits / Gun Cards', [(255, 205, 80), (40, 220, 230), (60, 200, 70), (240, 220, 50), (240, 130, 40), (220, 40, 40)], ['gold = money', 'crit cyan', 'CND 90+', 'CND', 'CND', 'CND <30']),
]
yy = y0 + 22
for name, cols, labels in rows:
    text(im, (20, yy + 3), name, (220, 220, 230), 12, 'SemiBold')
    x = 215; cw = min(84, int(728 / len(cols)))
    for c, l in zip(cols, labels):
        box(im, (x, yy, x + cw - 4, yy + 18), (0, 0, 0), 1, fill=c, r=3)
        f = font(9, 'SemiBold'); lum = 0.3 * c[0] + 0.59 * c[1] + 0.11 * c[2]
        if f.getlength(l) < cw - 6: ImageDraw.Draw(im).text((x + (cw - 4) // 2, yy + 9), l, font=f, fill=(0, 0, 0) if lum > 130 else (255, 255, 255), anchor='mm')
        x += cw
    yy += 26
text(im, (W - 20, y0 + 2), 'green means 3 things, gold means 3 things, cyan means 2', (255, 120, 120), 12, 'SemiBold', 'ra')
# ---- PROPOSED
y1 = yy + 10
ImageDraw.Draw(im).line((20, y1 - 4, W - 20, y1 - 4), fill=(80, 70, 50, 255), width=1)
text(im, (20, y1), 'PROPOSED: THE RSQ RARITY SPINE', GOLD, 15, 'Bold')
bands = [('COMMON', (175, 175, 185), 'Common', ['green', 'TROOA1'], 0),
         ('UNCOMMON', (80, 210, 80), 'Green, Blue', ['blue', 'TROOA1'], 1),
         ('RARE', (70, 130, 250), 'Purple, Cyan, Brown', ['cyan', 'TROOA1'], 2),
         ('EPIC', (185, 80, 235), 'Yellow, FireBlu, Gray', ['fireblu', 'TROOA1'], 3),
         ('LEGENDARY', (255, 170, 40), 'Red, Abyss', ['red', 'TROOA1'], 4),
         ('MYTHIC', (255, 255, 255), 'Black, White bosses', ['white', 'TROOA1'], 5)]
rifle = key_gun(SRC + '/g_rifle.png'); rifle = rifle.resize((rifle.width * 2 // 3, rifle.height * 2 // 3), Image.LANCZOS)
cw = 150; x0 = (W - cw * 6) // 2; top = y1 + 24
for i, (bn, bc, tiers, spr, lvl) in enumerate(bands):
    x = x0 + i * cw; cx = x + cw // 2 - 5
    chip(im, (x + 4, top), bn, bc if bn != 'MYTHIC' else (230, 230, 240), 12)
    text(im, (x + 4, top + 24), 'tiers: ' + tiers, (190, 190, 200), 10, 'Regular')
    # monster: body colour stays the tier; the band is the gem + shell
    s = sprite(spr[0], spr[1], 1)
    if bn == 'COMMON': s = grade(s, sat=0.15, mul=(1.05, 0.95, 0.8))
    if lvl >= 2:
        g, o = glow(s, bc if bn != 'MYTHIC' else (200, 220, 255), 4 + lvl, 0.5 + 0.25 * lvl)
        im = add(im, g, (x + 12 - o, top + 50 - o))
    if lvl >= 1:
        sh, o = outline(s, bc, 1 if lvl < 4 else 2); im.alpha_composite(sh, (x + 12 - o, top + 50 - o))
    else: im.alpha_composite(s, (x + 12, top + 50))
    # gem pips over the head
    for k in range(max(1, lvl + 0)):
        gx = x + 14 + k * 9; d = ImageDraw.Draw(im)
        d.polygon([(gx, top + 42), (gx + 4, top + 38), (gx + 8, top + 42), (gx + 4, top + 46)], fill=bc + (255,), outline=(0, 0, 0, 255))
    # gun card in the band frame
    gx, gy = x + 62, top + 50
    box(im, (gx, gy, gx + 80, gy + 46), bc, 2, fill=(24, 24, 32), r=3)
    rr = rifle.resize((74, int(74 * rifle.height / rifle.width)), Image.LANCZOS)
    if lvl >= 4:
        gl, o = glow(rr, bc, 3, 0.9); im = add(im, gl, (gx + 3 - o, gy + 6 - o))
    im.alpha_composite(rr, (gx + 3, gy + 6))
    text(im, (gx + 40, gy + 34), 'RIFLE', bc, 9, 'Bold', 'ma')
    # pickup orb
    ox, oy = x + 100, top + 120
    g = Image.new('RGBA', (60, 60), (0, 0, 0, 0)); ImageDraw.Draw(g).ellipse((18, 18, 42, 42), fill=bc + (255,))
    g = g.filter(ImageFilter.GaussianBlur(6)); im = add(im, g, (ox - 30, oy - 30)); im = add(im, g, (ox - 30, oy - 30))
    ImageDraw.Draw(im).ellipse((ox - 6, oy - 6, ox + 6, oy + 6), fill=bc + (255,)); ImageDraw.Draw(im).ellipse((ox - 3, oy - 4, ox + 1, oy), fill=(255, 255, 255, 255))
    text(im, (ox - 14, oy - 6), 'kill bit', (150, 150, 160), 10, 'Regular', 'ra')
    # banner word
    text(im, (x + 70, top + 150), ['+10', 'NICE!', 'GREAT!', 'AWESOME!', 'LEGENDARY!', 'GODLIKE!'][i], bc, 15, 'Black', 'ma')
    text(im, (x + 70, top + 172), ['no shell', 'thin rim', 'rim + glow', 'rim + glow', 'thick rim', 'prismatic'][i], (150, 150, 160), 10, 'Regular', 'ma')
yb = top + 196
wrap(im, (20, yb), 'Body colour stays the tier (identity, already painted). The BAND is the frame: gem pips over the head (RSQ Monsters\' Tier Icons), '
     'the shell, the gun card\'s border, the kiosk price tag, the kill-bit orb, the banner word. LegenDoom\'s own four are green, blue, purple, orange, '
     'so guns already fit the spine as they are.', W - 40, (205, 205, 215), 12)
stamp(im)
save(im, '01_rarity_spine.png')
