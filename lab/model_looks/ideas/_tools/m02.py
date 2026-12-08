from lib import *
im = canvas()
y = title(im, 'MINIBOSS AURA SHELL', 'red', 2, 10)
text(im, (W // 2, y + 4), 'The same Red Baron (RSQ_BDXMTiers art). Left: how a Boss reads today. Right: shell + aura + ground ring + embers.', (200, 200, 210), 13, 'Regular', 'ma')
pw, ph = 300, 360; py = y + 28
baron = sprite('red', 'BAROA1', 4)
def panel(x, label, col):
    bg = floor_bg(pw, ph); im.alpha_composite(bg, (x, py)); box(im, (x, py, x + pw, py + ph), col, 2)
    chip(im, (x + 8, py + 8), label, col, 12)
# NOW
x1 = 20; panel(x1, 'NOW', (150, 150, 160))
bx, by = x1 + pw // 2 - baron.width // 2, py + ph - baron.height - 20
im.alpha_composite(baron, (bx, by))
# hp bar as Visual Rewards draws it today (plain)
d = ImageDraw.Draw(im); d.rectangle((bx + 10, by - 24, bx + baron.width - 10, by - 16), fill=(0, 0, 0, 255)); d.rectangle((bx + 11, by - 23, bx + baron.width - 40, by - 17), fill=(200, 40, 40, 255))
# CONCEPT
x2 = 340; panel(x2, 'CONCEPT', GOLD)
bx2, by2 = x2 + pw // 2 - baron.width // 2, py + ph - baron.height - 20
fcx, fcy = x2 + pw // 2, by2 + baron.height - 6
im = ring(im, (fcx, fcy), 110, 22, (255, 170, 40), 3, 4)
im = ring(im, (fcx, fcy), 80, 15, (255, 90, 30), 2, 3, 180)
g, o = glow(baron, (255, 120, 30), 16, 1.4, 4); im = add(im, g, (bx2 - o, by2 - o))
sh, o = outline(baron, (255, 190, 60), 4); im.alpha_composite(sh, (bx2 - o, by2 - o))
# embers
rng = random.Random(4)
for k in range(46):
    ex = fcx + rng.gauss(0, 55); ey = by2 + rng.random() * baron.height
    r = rng.choice([1, 1, 2, 2, 3]); l = Image.new('RGBA', (16, 16)); ImageDraw.Draw(l).ellipse((8 - r, 8 - r, 8 + r, 8 + r), fill=(255, 150 + rng.randint(0, 80), 40, 255))
    im = add(im, l.filter(ImageFilter.GaussianBlur(1)), (int(ex) - 8, int(ey) - 8))
# nameplate + band gems
d = ImageDraw.Draw(im)
for k in range(5):
    gx = fcx - 26 + k * 12; gy = by2 - 40
    d.polygon([(gx, gy), (gx + 5, gy - 5), (gx + 10, gy), (gx + 5, gy + 5)], fill=(255, 170, 40, 255), outline=(0, 0, 0, 255))
text(im, (fcx, by2 - 32), 'RED BARON  -  MINIBOSS', (255, 205, 80), 12, 'Black', 'ma')
d.rectangle((bx2 + 4, by2 - 14, bx2 + baron.width - 4, by2 - 6), fill=(0, 0, 0, 255)); d.rectangle((bx2 + 5, by2 - 13, bx2 + baron.width - 34, by2 - 7), fill=(255, 170, 40, 255))
# pulse strip
x3 = 660; text(im, (x3, py), 'THE PULSE (4 of 16 frames)', GOLD, 13, 'Bold')
small = sprite('red', 'BAROA1', 2)
tile = Image.new('RGBA', (284, 160), (20, 16, 26, 255)); im.alpha_composite(tile, (x3, py + 22))
for k, (s, gs) in enumerate([(0.25, 6), (0.9, 9), (1.8, 12), (0.9, 9)]):
    cx = x3 + 3 + k * 70; cy = py + 22
    g, o = glow(small, (255, 120, 30), gs, s, 2); im = add(im, g, (cx - o, cy + 6 - o))
    sh, o = outline(small, (255, 190, 60), 2); im.alpha_composite(sh, (cx - o, cy + 6 - o))
    text(im, (cx + 29, cy + 152), 'glow %d%%' % int(s * 55), (170, 170, 180), 10, 'Regular', 'ma')
yy = py + 200
for head, body in [('Shell', 'a 2nd actor on the Boss each tic: same sprite frame, RenderStyle AddStencil / Stencil, fillcolor = band colour, scale x1.06, a hair further from the viewer. Models: an inverted-hull copy (winding flipped) in MODELDEF.'),
                   ('Aura', 'Add-style glow puff (VisualThinker or particle) with alpha on a sine; a dynamic light in the band colour, 1 per Boss.'),
                   ('Ring + embers', 'a flat decal sprite (FLATSPRITE) and SpawnParticleEx embers; RSQ Optimization\'s cheap path.')]:
    text(im, (x3, yy), head, (255, 190, 60), 12, 'Bold'); yy = wrap(im, (x3, yy + 16), body, 280, (210, 210, 220), 11) + 6
stamp(im)
save(im, '02_miniboss_aura.png')
