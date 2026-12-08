from lib import *
im = canvas()
y = title(im, 'SLOWMO AFTERIMAGES', 'teal', 2, 10)
text(im, (W // 2, y + 4), 'RSQ SlowMo already greys the world (rsqsm_drain) and turns monster shots into rounds you can dodge. Make the slow time visible in motion too.', (200, 200, 210), 12, 'Regular', 'ma')
base = Image.open(ART + '/screens/bd22_reload_by_hand.jpg').convert('RGBA').crop((342, 12, 654, 322))
pw, ph = 452, 250; py = y + 28
imp = sprite('yellow', 'TROOA1', 2); imp = imp.resize((imp.width * 3 // 4, imp.height * 3 // 4), Image.NEAREST)
def fireball(s, p, streak, col=(255, 140, 40), dirv=(0.75, -0.66)):
    L = Image.new('RGBA', s.size, (0, 0, 0, 0)); d = ImageDraw.Draw(L)
    if streak:
        for k in range(16):
            t = k / 16; cx_, cy_ = p[0] + dirv[0] * streak * t, p[1] + dirv[1] * streak * t; r = 7 * (1 - t) + 1
            d.ellipse((cx_ - r, cy_ - r, cx_ + r, cy_ + r), fill=col + (int(200 * (1 - t)),))
    d.ellipse((p[0] - 8, p[1] - 8, p[0] + 8, p[1] + 8), fill=(255, 230, 150, 255))
    g = L.filter(ImageFilter.GaussianBlur(5)); s = add(s, g, (0, 0)); s = add(s, L, (0, 0)); return s
def scene(concept):
    s = fit(base, pw, ph)
    ix, iy = 200, 52
    if concept:
        for k, a in enumerate([0.55, 0.38, 0.24, 0.12]):
            ghost = silhouette(imp, (60, 220, 255), a); s = add(s, ghost, (ix - 22 * (k + 1), iy + 2 * (k + 1)))
    s.alpha_composite(imp, (ix, iy))
    s = fireball(s, (150, 150), 90 if concept else 0)
    if concept:  # your rounds: tracer dots heading out
        d = ImageDraw.Draw(s)
        for k in range(3):
            for j in range(10):
                t = j / 10; x = 300 - 70 * t + k * 10; yy_ = 190 - 110 * t - k * 4
                d.ellipse((x - 2, yy_ - 2, x + 2, yy_ + 2), fill=(120, 255, 255, int(255 * (1 - t))))
        ring_ = Image.new('RGBA', s.size, (0, 0, 0, 0)); ImageDraw.Draw(ring_).ellipse((118, 124, 182, 176), outline=(255, 90, 60, 255), width=2)
        s = add(s, ring_, (0, 0)); text(s, (110, 180), 'DODGE', (255, 120, 90), 13, 'Black')
    return grade(s, sat=0.4)   # rsqsm_drain at 0.6 (it is a strength, 0..1)
a = scene(False); im.alpha_composite(a, (20, py)); box(im, (20, py, 20 + pw, py + ph), (150, 150, 160), 2); chip(im, (28, py + 8), 'NOW: drain only (0.6)', (150, 150, 160))
b = scene(True); im.alpha_composite(b, (488, py)); box(im, (488, py, 488 + pw, py + ph), (60, 220, 240), 2); chip(im, (496, py + 8), 'CONCEPT: ghosts, streaks, threat ring', (60, 220, 240))
yy = py + ph + 14
for head, body in [('Afterimages', 'every 3 tics while slowed, each monster in view leaves a copy of its current sprite frame: RenderStyle Add, fullbright, fillcolor cyan, alpha 0.55 fading to 0 over 12 tics. Cap it (the nearest 8 monsters) - the series counts every actor on Quest.'),
                   ('Streaks', 'a slowed missile draws a tail of particles behind it (it is slow, so the tail is short and cheap). Your own True Bullets keep theirs.'),
                   ('Threat ring', 'a missile that will hit you within 1 s gets a red ring: it tells you which one to step out of. A flat sprite, no shader.'),
                   ('Drain vs colour', 'the drain greys the ghosts too: keep drain under 1 (it is a strength today) or give the ghosts saturated, fullbright colour so they survive it.')]:
    text(im, (20, yy), head, (90, 230, 250), 12, 'Bold'); yy = wrap(im, (140, yy), body, W - 160, (210, 210, 220), 12) + 3
stamp(im, 'Scene: the series\' own BD22 reload screenshot, greyed in PIL as rsqsm_drain does; imp from RSQ_BDXMTiers. Not engine output.')
save(im, '11_slowmo_afterimages.png')
