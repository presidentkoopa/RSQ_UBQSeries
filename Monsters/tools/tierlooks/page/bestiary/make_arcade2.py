"""RSQ BDXM Bestiary page 12 (v2): ARCADE FINISH, a different monster in every spot.
Hero: Cyan Cacodemon with Arcade Finish OFF vs ON (same on-page height), then the 12 tiers on 12 monsters (4x3).
Material: /tmp/cutarcf/<Class>_sNN_FF.png (with), /tmp/cutfam/<Class>_sNN_FF.png (without); frames 00..25."""
import sys, os
import numpy as np
from PIL import Image, ImageDraw
from scipy.ndimage import median_filter, label
sys.path.insert(0, '/tmp/pages')
sys.argv = ['x']
import reference_make_page as R   # big font, big_text, tier_name, Poppins (no page side effects)

W, H, BG, RED = R.W, R.H, R.BG, R.RED
pop, big_text, tier_name = R.pop, R.big_text, R.tier_name

SPOTS = [  # class file stem, tier, colour, monster
    ('Imp_s01', 'GREEN', (60, 220, 70), 'IMP'),
    ('BullDemon_s02', 'BLUE', (60, 120, 255), 'PINKY'),
    ('Arachnotron1_s03', 'PURPLE', (170, 70, 230), 'ARACHNOTRON'),
    ('Cacodemon__s04', 'CYAN', (60, 240, 240), 'CACODEMON'),
    ('PainElemental1_s05', 'BROWN', (176, 112, 52), 'PAIN ELEMENTAL'),
    ('HellKnight2_s06', 'YELLOW', (255, 200, 40), 'HELL KNIGHT'),
    ('TheCyberdemon_s07', 'FIREBLU', (40, 160, 220), 'CYBERDEMON'),
    ('ChaingunGuy1_s08', 'GRAY', (150, 150, 150), 'CHAINGUNNER'),
    ('Revenant1_s09', 'RED', (230, 40, 40), 'REVENANT'),
    ('Mancubus_s10', 'ABYSS', (120, 60, 220), 'MANCUBUS'),
    ('TehArchvile_s11', 'BLACK', (110, 110, 122), 'ARCH-VILE'),
    ('RifleZombie_s12', 'WHITE', (255, 255, 255), 'ZOMBIEMAN'),
]
GRAY_I = 7
HERO = 3                     # Cyan Cacodemon: round, so the outline runs all the way round it
NF = 26

def step(f): return (f * 8) // NF     # 8 shade steps per loop (a multiple of 4: the crawl loops clean)
def shades(col): return [tuple(int(c * k) for c in col) for k in (1.0, 0.76, 0.54, 0.34)]

def trim(im):
    return im.crop(im.getchannel('A').point(lambda v: 255 if v > 8 else 0).getbbox())

def clean_hero(a, on):
    """the rig's HUD marks on the hero only: a damage number and a tiny bar on the OFF capture,
    a floating bar above the ON one (same screen spot in every frame)"""
    a = a.copy()
    r, g, b = (a[..., i].astype(int) for i in range(3))
    if on:
        box = np.zeros(a.shape[:2], bool); box[28:46, 118:168] = True
        a[box & (r > b), 3] = 0           # the bar floats over empty space: clear it
        a[box & (r + g + b < 120), 3] = 0
    else:
        # the damage number: rebuild its box from the texel rows just above and below it
        y0, y1, x0, x1 = 405, 427, 351, 401
        mid = (y0 + y1) // 2
        a[y0:mid, x0:x1] = a[y0 - 1, x0:x1]
        a[mid:y1, x0:x1] = a[y1, x0:x1]
        # a tiny bar: thin strokes over big texels, a 9x9 median wipes it and keeps the texels
        y0, y1, x0, x1 = 121, 134, 260, 290
        for i in range(3):
            a[y0:y1, x0:x1, i] = median_filter(a[y0 - 6:y1 + 6, x0 - 6:x1 + 6, i], size=9)[6:-6, 6:-6]
    return a

def drop_specks(a):
    """the rig's floating HUD bits (health bars, stray pixels) sit apart from the monster: drop small islands"""
    a = a.copy()
    lab, n = label(a[..., 3] > 8, structure=np.ones((3, 3)))
    if n > 1:
        sz = np.bincount(lab.ravel())
        small = np.isin(lab, np.nonzero(sz < max(200, 0.01 * sz[1:].max()))[0]) & (lab > 0)
        a[small, 3] = 0
    return a

def load(d, stem, f, hero_on=None):
    a = np.asarray(Image.open('/tmp/%s/%s_%02d.png' % (d, stem, f)).convert('RGBA'))
    if hero_on is not None:
        a = clean_hero(a, hero_on)
    return Image.fromarray(drop_specks(a), 'RGBA')

def fit(im, w, h):
    im = trim(im)
    s = min(w / im.width, h / im.height)
    return im.resize((max(1, round(im.width * s)), max(1, round(im.height * s))),
                     Image.NEAREST if s > 1 else Image.LANCZOS)

# ---------------- layout
X0, X1 = 92, 1183
HY0, HY1 = 218, 218 + 450          # hero panels
GAP = 22
PW = (X1 - X0 - GAP) // 2
HH = 410                           # hero on-page height, both sides
GY0, CH = HY1 + 28, 265            # grid rows
CG = 11
CW = (X1 - X0 - 3 * CG) // 4       # 264: the grid spans the hero's width
MB_W, MB_H = 220, 178              # monster box in a card
BASE = 190                         # baseline in a card

def base():
    im = Image.new('RGBA', (W, H), BG + (255,))
    d = ImageDraw.Draw(im)
    d.rectangle((0, 0, W, 11), fill=RED)
    im.alpha_composite(big_text('ARCADE FINISH', 6, (246, 152, 14), (246, 226, 118)), (92, 92))
    for p in range(2):
        px = X0 + p * (PW + GAP)
        d.rounded_rectangle((px, HY0, px + PW, HY1), 10, fill=(17, 17, 21))
    fm = pop('Medium', 13)
    for k, (stem, tier, col, mon) in enumerate(SPOTS):
        cx, cy = X0 + (k % 4) * (CW + CG), GY0 + (k // 4) * CH
        d.rounded_rectangle((cx, cy, cx + CW, cy + CH - 12), 10, fill=(17, 17, 21))
        im.alpha_composite(tier_name(tier, col), (cx + 16, cy + BASE + 8))
        x = cx + 17
        for ch in mon:                      # small grey caps, a little tracked
            d.text((x, cy + BASE + 38), ch, font=fm, fill=(150, 150, 158))
            x += d.textlength(ch, font=fm) + 1.2
    fc = pop('Regular', 17)
    d.text((X0 + 26, HY1 - 44), 'The tier\'s own look.', font=fc, fill=(178, 178, 186))
    t2 = 'Plus the crawling outline.'
    d.text((X1 - 26 - d.textlength(t2, font=fc), HY1 - 44), t2, font=fc, fill=(178, 178, 186))
    ff = pop('Bold', 20)
    s = 'RSQ MONSTERS  ·  RSQ BDXMTIERS'
    d.text(((W - d.textlength(s, font=ff)) / 2, H - 92), s, font=ff, fill=(232, 178, 32))
    f2 = pop('Regular', 17)
    s2 = 'RSQ UBQ Series  ·  BD22 + XMVE  ·  QuestZDoom 17.3'
    d.text(((W - d.textlength(s2, font=f2)) / 2, H - 60), s2, font=f2, fill=(150, 150, 158))
    return im

def frame(b, f):
    im = b.copy()
    d = ImageDraw.Draw(im)
    st = step(f)
    stem, tier, hc, mon = SPOTS[HERO]
    for p in range(2):                     # OFF left (toward the middle), ON right
        m = load('cutfam' if p == 0 else 'cutarcf', stem, f, hero_on=(p == 1))
        m = trim(m)
        s = HH / m.height
        m = m.resize((round(m.width * s), HH), Image.NEAREST if s > 1 else Image.LANCZOS)
        px = X0 + p * (PW + GAP)
        mx = px + PW - m.width - 34 if p == 0 else px + 34
        im.alpha_composite(m, (mx, HY0 + 16))
    im.alpha_composite(big_text('OFF', 3, (150, 150, 150), (93, 93, 98)), (X0 + 26, HY0 + 24))
    lab = [tuple(int(c * k) for c in hc) for k in (1.0, 0.84, 0.68, 0.52)]
    on = big_text('ON', 3, lab[st % 4], lab[(st + 1) % 4])
    im.alpha_composite(on, (X1 - 26 - on.width, HY0 + 24))
    for k, (stem, tier, col, mon) in enumerate(SPOTS):
        cx, cy = X0 + (k % 4) * (CW + CG), GY0 + (k // 4) * CH
        m = fit(load('cutarcf', stem, f), MB_W, MB_H)
        im.alpha_composite(m, (cx + 126 - m.width // 2, cy + BASE - m.height))
        s4 = shades(col)                   # the four shades crawling up a strip (Gray's stays still)
        sx, sy = cx + CW - 24, cy + 14
        for j in range(4):
            c = s4[(j + (0 if k == GRAY_I else st)) % 4]
            d.rectangle((sx, sy + j * 13, sx + 9, sy + j * 13 + 9), fill=c)
    return im

if __name__ == '__main__':
    b = base()
    frames = [frame(b, f).convert('RGB') for f in range(NF)]
    frames[0].save('/tmp/pages/RSQ_BDXM_12_Arcade_Finish_v2.png')
    # one shared 255-colour palette, no dithering: the page's 96 commonest still colours (exact), plus 159
    # k-means colours from the moving pixels of a few frames, so the monsters keep their hues
    from sklearn.cluster import MiniBatchKMeans
    bb = np.asarray(b.convert('RGB'), int)
    u, c = np.unique(bb.reshape(-1, 3), axis=0, return_counts=True)
    stat = u[np.argsort(-c)[:96]]
    rng = np.random.default_rng(0)
    moving = np.concatenate([np.asarray(frames[i], int)[np.abs(np.asarray(frames[i], int) - bb).sum(2) > 0]
                             for i in (0, 4, 8, 13, 17, 21, 25)])
    still = bb[(np.abs(bb - np.array(BG)).sum(2) > 0) & (np.abs(bb - np.array((17, 17, 21))).sum(2) > 0)]
    smp = np.concatenate([moving[rng.choice(len(moving), min(200000, len(moving)), replace=False)],
                          still[rng.choice(len(still), 40000)]])
    km = MiniBatchKMeans(159, random_state=0, batch_size=4096, n_init=3).fit(smp)
    cols = np.concatenate([stat, np.round(km.cluster_centers_)]).clip(0, 255).astype(np.uint8)
    pal = Image.new('P', (1, 1)); pal.putpalette(list(cols.ravel()) + [0] * (768 - cols.size))
    q = [fr.quantize(palette=pal, dither=Image.Dither.NONE) for fr in frames]
    out = '/tmp/pages/RSQ_BDXM_12_Arcade_Finish_v2.gif'
    q[0].save(out, save_all=True, append_images=q[1:], duration=90, loop=0, optimize=False, disposal=1)
    print('ok', NF, os.path.getsize(out) / 1e6, 'MB')
