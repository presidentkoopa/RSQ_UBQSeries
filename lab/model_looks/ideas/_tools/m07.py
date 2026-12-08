from lib import *
im = canvas()
y = title(im, 'COMBO FEVER GRADE', 'orange', 2, 10)
text(im, (W // 2, y + 4), 'Visual Rewards\' xN combo already heats from white to red. Let the whole frame follow it, a little: saturation and warmth only.', (200, 200, 210), 13, 'Regular', 'ma')
base = screen('saber_two_sabers.jpg')
pw, ph = 452, 176
steps = [(1, 'x1', (255, 255, 255), dict(sat=0.95, mul=(1, 1, 1), lift=0, gamma=1, contrast=1)),
         (5, 'x5', (255, 230, 150), dict(sat=1.15, mul=(1.05, 1.0, 0.95), lift=0.0, gamma=0.97, contrast=1.04)),
         (10, 'x10', (255, 150, 60), dict(sat=1.35, mul=(1.12, 0.98, 0.88), lift=0.01, gamma=0.93, contrast=1.08)),
         (20, 'x20  FEVER!', (255, 50, 40), dict(sat=1.6, mul=(1.2, 0.95, 0.85), lift=0.02, gamma=0.88, contrast=1.12))]
for i, (n, lab, col, g) in enumerate(steps):
    x = 20 + (i % 2) * (pw + 16); yy = y + 30 + (i // 2) * (ph + 34)
    s = grade(fit(base, pw, ph), **g)
    if n >= 10:   # bloom-ish lift on the blades: the bright parts spread
        hi = np.array(s).astype(np.float32); l = hi[..., :3].mean(-1)
        m = Image.fromarray(np.clip((l - 170) * 3, 0, 255).astype(np.uint8), 'L').filter(ImageFilter.GaussianBlur(8))
        bl = Image.new('RGBA', s.size, col + (0,)); bl.putalpha(m.point(lambda v: int(v * (0.5 if n == 10 else 0.8))))
        s = add(s, bl, (0, 0))
    im.alpha_composite(s, (x, yy)); box(im, (x, yy, x + pw, yy + ph), col, 2)
    t = A.rema_text(lab, 'gold' if n < 10 else ('orange' if n == 10 else 'red'), cell=2); im.alpha_composite(t, (x + pw // 2 - t.width // 2, yy + ph - t.height - 8))
    text(im, (x + 4, yy + ph + 4), {1: 'combo x1: the map as you set it', 5: 'x5: +15% saturation, warm', 10: 'x10: +35%, warmer, highlights lift (Glow In The Dark walls brighten)', 20: 'x20: FEVER, +60%: hold 2 s after the chain breaks, then ease back'}[n], col, 11, 'SemiBold')
yy = y + 30 + 2 * (ph + 34)
wrap(im, (20, yy - 4), 'Stock: the same post-process as the Boss grade (one shader, the series can share it), strength = combo / 20, eased. Off by default for people who '
     'dislike screen grading; never past the Boss grade, which wins when both are on.', W - 40, (210, 210, 220), 12)
stamp(im, 'Scene: the series\' own Saber screenshot, graded in PIL. Not engine output.')
save(im, '07_combo_fever_grade.png')
