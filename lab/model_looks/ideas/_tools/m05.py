from lib import *
im = canvas()
y = title(im, 'LEGENDARY SHIMMER', 'amber', 2, 10)
text(im, (W // 2, y + 4), 'RSQ Miniboss\'s kiosk offers and the legendary gun itself. The rarity reads before you read the card.', (200, 200, 210), 13, 'Regular', 'ma')
rifle = key_gun(SRC + '/g_rifle.png')
rar = [('COMMON', (70, 200, 70), 150, 'Vampiric'), ('UNCOMMON', (70, 120, 240), 250, 'Ricochet'), ('RARE', (170, 70, 210), 500, 'Chain Lightning'), ('EPIC', (255, 150, 40), 900, 'Inferno')]
cw, ch = 140, 178; x0 = 20; cy = y + 40
text(im, (x0, cy - 16), 'KIOSK OFFERS (one rifle, four rarities)', GOLD, 13, 'Bold')
for i, (rn, rc, price, eff) in enumerate(rar):
    x = x0 + i * (cw + 8)
    card = Image.new('RGBA', (cw, ch), (22, 22, 30, 255)); im.alpha_composite(card, (x, cy))
    lvl = i
    if lvl >= 2:
        g = Image.new('RGBA', (cw + 40, ch + 40), (0, 0, 0, 0)); ImageDraw.Draw(g).rounded_rectangle((20, 20, cw + 20, ch + 20), 6, outline=rc + (255,), width=4 + 2 * lvl)
        im = add(im, g.filter(ImageFilter.GaussianBlur(5 + 2 * lvl)), (x - 20, cy - 20))
    box(im, (x, cy, x + cw, cy + ch), rc, 2 + (lvl >= 3), r=5)
    gun = rifle.resize((cw - 16, int((cw - 16) * rifle.height / rifle.width)), Image.LANCZOS)
    if lvl == 3:
        gun = tint(gun, (255, 190, 90), 0.18); gun = shimmer(gun, 70, 10, (255, 235, 170), 0.6, 1.1)
        gg, o = glow(gun, rc, 4, 0.9, 1); im = add(im, gg, (x + 8 - o, cy + 40 - o))
    elif lvl == 2: gun = shimmer(gun, 40, 8, (230, 190, 255), 0.6, 0.45)
    im.alpha_composite(gun, (x + 8, cy + 40))
    chip(im, (x + 8, cy + 8), rn, rc, 11)
    text(im, (x + cw // 2, cy + 106), 'Rifle', (235, 235, 240), 15, 'Bold', 'ma')
    text(im, (x + cw // 2, cy + 126), eff, rc, 12, 'SemiBold', 'ma')
    text(im, (x + cw // 2, cy + 150), '%d gold' % price, (255, 205, 80), 14, 'Black', 'ma')
    if lvl == 3:
        for (sx, sy, r) in [(x + 20, cy + 44, 7), (x + 120, cy + 70, 5), (x + 100, cy + 34, 4), (x + 132, cy + 14, 6), (x + 10, cy + 180, 5)]:
            l = Image.new('RGBA', (30, 30)); star(l, (15, 15), r, (255, 240, 200), 255); im = add(im, l, (sx - 15, sy - 15))
# hero: the legendary Titan
tit = key_gun(SRC + '/w_titan.png')
hero = tit.resize((240, int(240 * tit.height / tit.width)), Image.LANCZOS)
hx, hy0 = 662, cy + 22
text(im, (hx - 38, cy - 16), "THE GUN ITSELF", GOLD, 13, 'Bold')
hb = Image.new("RGBA", (316, ch), (22, 18, 14, 255)); im.alpha_composite(hb, (hx - 38, cy))
h2 = shimmer(tint(hero, (255, 200, 90), 0.1), 120, 20, (255, 240, 200), 0.5, 1.2)
g, o = glow(h2, (255, 150, 40), 8, 0.9, 2); im = add(im, g, (hx - o, hy0 - o)); im.alpha_composite(h2, (hx, hy0))
for (sx, sy, r) in [(hx + 30, hy0 + 8, 9), (hx + 210, hy0 + 26, 7), (hx + 160, hy0 + 80, 6), (hx + 250, hy0 - 6, 5)]:
    l = Image.new('RGBA', (40, 40)); star(l, (20, 20), r, (255, 240, 200), 255); im = add(im, l, (sx - 20, sy - 20))
text(im, (hx + 120, cy + ch - 46), 'TITAN  -  EPIC  -  Inferno', (255, 170, 60), 15, 'Black', 'ma')
text(im, (hx + 120, cy + ch - 24), 'gold tint + sweep + Add glow + sparkle particles', (190, 190, 200), 11, 'Regular', 'ma')
box(im, (hx - 38, cy, hx + 278, cy + ch), (255, 150, 40), 2, r=5)
# the sweep, 5 frames
sy0 = cy + ch + 14
text(im, (20, sy0), 'THE SWEEP: 5 frames of a 1 s loop (a timer-driven material shader on the legendary skin copy)', GOLD, 13, 'Bold')
small = tit.resize((150, int(150 * tit.height / tit.width)), Image.LANCZOS)
for k, pos in enumerate([-30, 40, 100, 160, 260]):
    x = 20 + k * 186; yy = sy0 + 20
    tb = Image.new('RGBA', (176, small.height + 12), (22, 18, 14, 255)); im.alpha_composite(tb, (x, yy))
    t = shimmer(tint(small, (255, 200, 90), 0.08), pos, 12, (255, 240, 200), 0.5, 1.2)
    im.alpha_composite(t, (x + 13, yy + 6))
    text(im, (x + 170, yy + 4), str(k + 1), (150, 140, 120), 10, 'Bold', 'ra')
cy = sy0 + small.height + 36 - ch - 22
# how box
hy = cy + ch + 22
for head, body in [('Card', 'Wheel cards are in-world quads whose skins are set per actor with A_ChangeModel (Wheel/MODELDEF.txt). A frame skin per band, an Add glow quad, and an ANIMDEFS-animated sweep texture shared by legendary cards only. No shader.'),
                   ('Model', 'LegenDoom says which gun is legendary; the stock way to make only that one shimmer is a SKIN SWAP (A_ChangeModel / SurfaceSkin, which BD22 VR Reloaded already uses 19 + 5 times) to rifle_legend.png, a texture whose GLDEFS material runs a timer-driven sweep shader. Shared skin = every copy shimmers, so the copy is the switch.'),
                   ('Per-instance', 'One shader with a per-gun rarity colour / sweep phase uniform needs REMA.')]:
    text(im, (20, hy), head, (255, 190, 60), 12, 'Bold'); hy = wrap(im, (110, hy), body, 830, (210, 210, 220), 12) + 4
stamp(im)
save(im, '05_legendary_shimmer.png')
