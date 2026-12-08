from lib import *
im = canvas()
y = title(im, 'BOSS INTRO GRADE', 'red', 2, 10)
text(im, (W // 2, y + 4), 'A post-process pass like RSQ SlowMo\'s drain: colour only. No vignette, no warp, no aberration (they break stereo in VR).', (200, 200, 210), 13, 'Regular', 'ma')
base = screen('lasersight_pistol.jpg')
boss = Image.open(SRC + '/black_CYBRA1.png').convert('RGBA'); boss = boss.crop(boss.getbbox())
def scene(w, h, lit=None):
    s = fit(base, w, h).copy()
    b = boss.resize((int(boss.width * h / 150), int(boss.height * h / 150)), Image.NEAREST)
    bx, by = int(w * 0.30) - b.width // 2, int(h * 0.80) - b.height
    if lit:
        g, o = glow(b, lit, 8, 1.0, 2); s = add(s, g, (bx - o, by - o))
    s.alpha_composite(b, (bx, by)); return s
def boss_grade(s, mul, keep=0.62, sat=0.25, contrast=1.15):
    a = np.array(s).astype(np.float32) / 255; rgb = a[..., :3]; l = (rgb @ np.array([0.2126, 0.7152, 0.0722]))[..., None]
    k = np.clip((l - keep) / 0.25, 0, 1)            # highlights keep their colour
    sm = sat + (1 - sat) * k
    rgb = l + (rgb - l) * sm; rgb = (rgb - 0.5) * contrast + 0.5; rgb = rgb * np.array(mul)
    a[..., :3] = np.clip(rgb, 0, 1); return Image.fromarray((a * 255).astype(np.uint8), 'RGBA')
pw, ph = 452, 200; py = y + 28
a = scene(pw, ph); im.alpha_composite(a, (20, py)); box(im, (20, py, 20 + pw, py + ph), (150, 150, 160), 2); chip(im, (28, py + 8), 'NORMAL', (150, 150, 160))
b = boss_grade(scene(pw, ph, (255, 60, 40)), (1.25, 0.72, 0.7))
im.alpha_composite(b, (488, py)); box(im, (488, py, 488 + pw, py + ph), (220, 40, 40), 2); chip(im, (496, py + ph - 28), "BOSS INCOMING: 3 s", (220, 40, 40))
t = A.rema_text('BOSS INCOMING!', 'red', cell=2); im.alpha_composite(t, (488 + pw // 2 - t.width // 2, py + 20))
# small row
sw, sh = 296, 132; sy = py + ph + 30
text(im, (20, sy - 18), 'THE SAME PASS, OTHER BEATS', GOLD, 13, 'Bold')
cases = [('CRITICAL! (weak points broken)', boss_grade(scene(sw, sh, (255, 200, 60)), (1.2, 1.05, 0.7), 0.55, 0.45, 1.1), (255, 190, 50), 'CRITICAL!', 'amber'),
         ('BOSS WINS (a life spent)', boss_grade(scene(sw, sh), (0.75, 0.85, 1.15), 0.9, 0.05, 0.9), (110, 150, 255), 'BOSS WINS', 'blue'),
         ('BOSS DEFEATED (white bloom, 20 tics)', grade(scene(sw, sh, (255, 255, 255)), 1.1, (1, 1, 1), 0.28, 0.9, 0.8), (240, 240, 250), 'DEFEATED', 'grey')]
for i, (lab, img, col, word, ramp) in enumerate(cases):
    x = 20 + i * (sw + 12); im.alpha_composite(img, (x, sy)); box(im, (x, sy, x + sw, sy + sh), col, 2)
    tw = A.rema_text(word, ramp, cell=2); im.alpha_composite(tw, (x + sw // 2 - tw.width // 2, sy + 10))
    text(im, (x + 6, sy + sh + 4), lab, col, 11, 'SemiBold')
wrap(im, (20, sy + sh + 24), 'Stock: one GLDEFS HardwareShader PostProcess with uniforms (grade colour, saturation, highlight key, strength), '
     'driven from RenderOverlay as rsqsm_drain is. Highlights keep their colour so a fullbright Boss and its red dynamic light still pop. Runs per eye: on Quest standalone keep it to one texture read.', W - 40, (210, 210, 220), 12)
stamp(im, 'Scene: the series\' own Laser Sight screenshot; Boss: RSQ_BDXMTiers Black Cyberdemon. Composited and graded in PIL, not engine output.')
save(im, '06_boss_intro_grade.png')
