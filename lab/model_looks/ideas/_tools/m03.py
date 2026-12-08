from lib import *
im = canvas()
y = title(im, 'HIT FLASH', 'teal', 2, 10)
text(im, (W // 2, y + 4), 'A Blue imp takes a shotgun blast, tic by tic. Top: today. Bottom: white flash, squash, tier-colour flash, crit and kill variants.', (200, 200, 210), 13, 'Regular', 'ma')
imp = sprite('blue', 'TROOA1', 2)
fw = 150; x0 = 30
def cell(x, yy, label, sub=None):
    bg = floor_bg(fw - 8, 160, (18, 14, 28), (34, 22, 40), (60, 40, 80), 0.75); im.alpha_composite(bg, (x, yy))
    text(im, (x + 6, yy + 4), label, (230, 230, 240), 11, 'Bold')
    if sub: text(im, (x + 6, yy + 18), sub, (160, 160, 175), 10, 'Regular')
def place(spr, x, yy, sx=1.0, sy=1.0):
    s = spr.resize((int(spr.width * sx), int(spr.height * sy)), Image.NEAREST)
    im.alpha_composite(s, (x + (fw - 8) // 2 - s.width // 2, yy + 154 - s.height)); return (x + (fw - 8) // 2, yy + 154 - s.height)
def dmg(x, yy, s, col, size=18):
    text(im, (x, yy), s, col, size, 'Black', 'ma')
r1 = y + 42; r2 = r1 + 188
text(im, (x0, r1 - 18), 'NOW', (170, 170, 180), 14, 'Bold')
labels = ['tic 0', 'tic 1', 'tic 2', 'tic 3', 'tic 4', 'tic 6']
for k in range(6):
    x = x0 + k * fw
    cell(x, r1, labels[k])
    p = place(imp, x, r1)
    if k in (1, 2, 3): dmg(p[0] + 34, p[1] - 4 - k * 6, '42', (255, 255, 255))
# concept row
seq = [('tic 0', 'white stencil, 1 tic', 'white'), ('tic 1', 'squash 1.08 x 0.92', 'squash'), ('tic 2', 'tier colour, 2 tics', 'tier'),
       ('tic 3', 'back to art', 'plain'), ('CRIT', 'cyan flash + star', 'crit'), ('KILL', 'white + 3 tic freeze', 'kill')]
global_im = None
for k, (lab, sub, mode) in enumerate(seq):
    x = x0 + k * fw; cell(x, r2, lab, sub)
    if mode == 'white':
        s = silhouette(imp, (255, 255, 255)); g, o = glow(imp, (255, 255, 255), 6, 0.8); p = place(imp, x, r2)
        im = add(im, g, (p[0] - imp.width // 2 - o, p[1] - o)); im.alpha_composite(s, (p[0] - imp.width // 2, p[1]))
        dmg(p[0] + 26, p[1] - 10, '42', (255, 255, 255), 22)
    elif mode == 'squash':
        p = place(tint(imp, (255, 255, 255), 0.35), x, r2, 1.08, 0.92); dmg(p[0] + 34, p[1] - 16, '42', (255, 255, 255))
    elif mode == 'tier':
        p = place(tint(imp, (90, 140, 255), 0.45), x, r2); dmg(p[0] + 34, p[1] - 22, '42', (200, 220, 255))
    elif mode == 'plain':
        p = place(imp, x, r2); dmg(p[0] + 34, p[1] - 28, '42', (160, 160, 180))
    elif mode == 'crit':
        g, o = glow(imp, (40, 230, 240), 10, 1.4); p = place(imp, x, r2)
        im = add(im, g, (p[0] - imp.width // 2 - o, p[1] - o)); im.alpha_composite(silhouette(imp, (120, 250, 255), 0.75), (p[0] - imp.width // 2, p[1]))
        for a in range(8):
            ang = a * math.pi / 4; ImageDraw.Draw(im).line((p[0] + 26 + 6 * math.cos(ang), p[1] + 40 + 6 * math.sin(ang), p[0] + 26 + 20 * math.cos(ang), p[1] + 40 + 20 * math.sin(ang)), fill=(200, 255, 255, 255), width=2)
        dmg(p[0], p[1] - 14, 'CRIT 84', (60, 240, 250), 18)
    elif mode == 'kill':
        g, o = glow(imp, (255, 255, 255), 14, 1.6, 4); p = place(imp, x, r2)
        im = add(im, g, (p[0] - imp.width // 2 - o, p[1] - o)); im.alpha_composite(silhouette(imp, (255, 255, 255)), (p[0] - imp.width // 2, p[1]))
        dmg(p[0], p[1] - 16, 'SLAM!', (255, 80, 60), 22)
text(im, (x0, r2 - 18), 'CONCEPT', GOLD, 14, 'Bold')
yy = r2 + 168
wrap(im, (x0, yy), 'How, stock 4.14: a WorldThingDamaged handler sets the monster\'s fillcolor and A_SetRenderStyle(1, STYLE_Stencil) for 1 tic, scale for 2, '
     'then a tiny thinker puts back what it found (style, alpha, scale), so Brutal Doom\'s own states are untouched. A translation (tier tint) can do the colour frame. '
     'Kill: Visual Rewards\' slam already exists; the 3-tic freeze is the hit stop RSQ Melee already does.', W - 60, (210, 210, 220), 12)
stamp(im)
save(im, '03_hit_flash.png')
