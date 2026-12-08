from lib import *
im = canvas()
y = title(im, 'THE WHEEL SPEAKS RARITY', 'teal', 2, 10)
text(im, (W // 2, y + 4), 'RSQ Wheel\'s ring of cards, on the series\' own screenshot: each card framed in its gun\'s band, the legendary one shimmering, the laser in the same colour.', (200, 200, 210), 12, 'Regular', 'ma')
sc = Image.open(ART + '/screens/wheel_ring.jpg').convert('RGBA'); sc = sc.crop((5, 5, sc.width - 5, sc.height - 5))
k = 920 / sc.width; sc = sc.resize((920, int(sc.height * k)), Image.LANCZOS)
px, py = 20, y + 30
cards = [((143, 40, 228, 68), (175, 175, 185), 'FISTS: common'), ((348, 14, 434, 36), (80, 210, 80), ''), ((508, 77, 603, 104), (70, 130, 250), ''),
         ((44, 145, 150, 180), (185, 80, 235), 'FRAG: epic'), ((474, 197, 578, 232), (80, 210, 80), ''), ((208, 238, 325, 280), (255, 170, 40), 'RIFLE: legendary')]
L = Image.new('RGBA', sc.size, (0, 0, 0, 0)); d = ImageDraw.Draw(L)
for (x0, y0, x1, y1), col, lab in cards:
    b = tuple(int(v * k) for v in (x0, y0, x1, y1))
    d.rounded_rectangle(b, 5, outline=col + (255,), width=3)
g = L.filter(ImageFilter.GaussianBlur(6)); sc = add(sc, g, (0, 0)); sc = add(sc, g, (0, 0)); sc.alpha_composite(L)
# the legendary rifle card: a sweep across it and sparkles
x0, y0, x1, y1 = (int(v * k) for v in (208, 238, 325, 280))
reg = sc.crop((x0, y0, x1, y1)); reg = shimmer(reg, 50, 10, (255, 230, 160), 0.6, 0.9); sc.alpha_composite(reg, (x0, y0))
for (sx, sy, r) in [(x0 + 6, y0 + 4, 7), (x1 - 4, y0 + 10, 5), (x1 - 20, y1 - 2, 6)]:
    l = Image.new('RGBA', (30, 30)); star(l, (15, 15), r, (255, 240, 200)); sc = add(sc, l, (sx - 15, sy - 15))
# the data sheet's name in the band colour
dl = Image.new('RGBA', sc.size, (0, 0, 0, 0)); ImageDraw.Draw(dl).rounded_rectangle((int(196 * k), int(84 * k), int(474 * k), int(118 * k)), 8, outline=(255, 170, 40, 255), width=3)
sc = add(sc, dl.filter(ImageFilter.GaussianBlur(5)), (0, 0)); sc.alpha_composite(dl)
# laser in the band colour from the gun at right
ll = Image.new('RGBA', sc.size, (0, 0, 0, 0)); ImageDraw.Draw(ll).line((int(612 * k), int(150 * k), int(300 * k), int(262 * k)), fill=(255, 170, 40, 255), width=2)
sc = add(sc, ll.filter(ImageFilter.GaussianBlur(3)), (0, 0)); sc = add(sc, ll, (0, 0))
im.alpha_composite(sc, (px, py)); box(im, (px, py, px + sc.width, py + sc.height), (40, 200, 220), 2)
for (x0_, y0_, x1_, y1_), col, lab in cards:
    if lab: text(im, (px + int(x0_ * k), py + int(y1_ * k) + 4), lab, col, 12, 'Black')
yy = py + sc.height + 12
for head, body in [('Cards', 'each card is a quad actor whose skin the Wheel sets with A_ChangeModel: a band frame skin, an Add glow quad behind it, an ANIMDEFS sweep texture for legendaries. No shader, any headset.'),
                   ('Data sheet', 'the gun\'s name in its band colour; LegenDoom\'s effect line in the same colour (Gun Bonsai VR already shows LegenDoom powers in its style).'),
                   ('Laser', 'RSQ Laser Sight\'s beam and dot take the held gun\'s band (its beam is drawn by the mod, so the colour is a parameter, not a shader).')]:
    text(im, (20, yy), head, (90, 230, 250), 12, 'Bold'); yy = wrap(im, (110, yy), body, W - 130, (210, 210, 220), 12) + 3
stamp(im, 'Scene: the series\' own Wheel screenshot; frames, sweep and laser drawn over it in PIL. Not engine output.')
save(im, '14_wheel_rarity.png')
