#!/usr/bin/env python3
# make_weaponset_art.py <repo>: the README cards for the weapon sets and the front page. Drawn here; nothing comes from
# a pk3 or from another game's files.
#   python3 design/readme_art/make_weaponset_art.py .        (from the repo root)
# Writes design/readme_art/cards/:
#   wos_armoury.png    every Weapons of Saturn VR weapon, a side view drawn from the set's own meshes
#                      (weaponsets/WoS_Reloaded/models, placed by its MODELDEF at each gun's Ready frame; md3shot.py),
#                      framed by how it reloads (zscript/wos/*.zs, zscript/rsr/rsr_guns.bd.zs Index, rsq/alias.zs)
#   gnrc_armoury.png   the same for GNRC Reloaded VR (zscript/gnrc/*.zs; the rifle at its no-launcher frame, RG0U A,
#                      as the default Rifle Launcher Off wears it: MODELDEF.rsqgl, gnrc/gltwin.gen.zs)
#   series_map.png     every pk3 of the series by group (the front page's pk3 table), with its photo (mods/*_icon.png)
#                      and one line on what it does; the weapon packs under it
#   status_board.png   each pk3: when it was last committed (git log) and whether its source changed after that
# The card titles are readme_art_lib.py's lettering (the page headings' own); boxes and labels are arcade.py's.
import os, sys, glob, subprocess
from PIL import Image, ImageDraw
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
ROOT = os.path.abspath(sys.argv[1] if len(sys.argv) > 1 else '.')
sys.argv = [sys.argv[0], ROOT]
exec(open(os.path.join(HERE, 'readme_art_lib.py')).read().split("if __name__")[0])
import arcade as A
import md3shot as M

OUT = os.path.join(HERE, 'cards')
BG, PANEL = (14, 13, 18), (28, 26, 34)
GOLD, TEAL, PURPLE, GREY, RED, LIME = (255, 196, 70), (60, 200, 210), (190, 120, 255), (150, 150, 160), (235, 70, 60), (150, 220, 60)
KINDS = {'mag': (GOLD, 'magazine by hand'), 'shell': (TEAL, 'shells by hand'), 'box': (PURPLE, 'ammo box by hand'),
         'none': (GREY, 'no reload'), 'melee': (RED, 'melee'), 'nade': (LIME, 'thrown')}

# (class, ready sprite, frame, flip, name, slot, line, kind). The lines are from the code (the files named above).
WOS = [
    ('RSQ_GunSide', 'RQGF', 'A', 0, 'Knuckles', 1, 'punch with your arms', 'melee'),
    ('RSQWS_Motorsaw', 'SAWG', 'A', 1, 'Chain Saw', 1, 'alt: rev burst, 2x cut', 'melee'),
    ('RSQWS_Beretta', 'PIST', 'E', 1, 'Beretta', 2, '10 + 1', 'mag'),
    ('RSQWS_1911', 'PIST', 'E', 1, '1911', 2, '7 + 1, .45', 'mag'),
    ('RSQWS_MP40', 'MP40', 'A', 1, 'MP40', 2, '32, open bolt, auto', 'mag'),
    ('RSQWS_Riotgun', 'SHTN', 'A', 1, 'Riot Gun', 3, '9-shell tube, pump; slug', 'shell'),
    ('RSQWS_Coachgun', 'SHT2', 'A', 1, 'Coach Gun', 3, 'break-open; alt both', 'shell'),
    ('RSQWS_MachineRifle', 'RIFG', 'A', 1, 'Maschine Rifle', 4, '30 + 1; underbarrel', 'mag'),
    ('RSQWS_Minigun', 'CHAE', 'A', 1, 'Rotary Cannon', 4, '120-round belt', 'box'),
    ('RSQWS_SaturnV', 'MISG', 'A', 1, 'Saturn V', 5, '12 rockets; lock on 3', 'mag'),
    ('RSQWS_NovaRifle', 'RAIL', 'A', 1, 'Nova Rifle', 6, '60 cells; Nova Ball', 'mag'),
    ('RSQWS_TITAN', 'NKLG', 'A', 1, 'Titan', 7, '160 cells; Hyper Nova', 'mag'),
    ('WOSB_GN_Grenade', 'QGNH', 'A', 0, 'Frag', 0, "the set's own grenade", 'nade'),
]
GNRC = [
    ('RSQ_GunSide', 'RQGF', 'A', 0, 'Brass Knuckle', 1, 'free for your punches', 'melee'),
    ('RSQGW_ModChainsaw', 'SAWG', 'A', 1, 'Chainsaw', 1, 'the bar cuts in VR', 'melee'),
    ('RSQGW_Beretta', 'PIST', 'E', 1, 'Beretta', 2, '10 + 1; alt 3-round burst', 'mag'),
    ('RSQGW_ARifle', 'RG0U', 'A', 1, 'Assault Rifle', 2, '30 + 1; auto or burst', 'mag'),
    ('RSQGW_Riotgun', 'SHTN', 'A', 1, 'Riot Shotgun', 3, '8-shell tube, pump; slug', 'shell'),
    ('RSQGW_DoubleSG', 'SHT2', 'A', 1, 'Double-Barrel', 3, 'break-open; alt both', 'shell'),
    ('RSQGW_Minigun', 'CHAE', 'A', 1, 'Minigun', 4, '150-round belt', 'box'),
    ('RSQGW_Rlauncher', 'MISG', 'A', 1, 'Rocket Launcher', 5, '5 rockets', 'mag'),
    ('RSQGW_PlasRifle', 'PRSG', 'G', 1, 'Plasma Rifle', 6, '60 cells; alt rail', 'mag'),
    ('RSQGW_BFG9K', 'BFGN', 'A', 1, 'BFG 9000', 7, '40 cells from your reserve', 'none'),
    ('GNRCB_GN_Grenade', 'QGNH', 'A', 0, 'Frag', 0, "the set's own grenade", 'nade'),
]

def title_word(text, look, sc=2):
    return word(text, COL[look], sc)

def armoury(setdir, rows, cols, title, look, out):
    root = os.path.join(ROOT, 'weaponsets', setdir)
    blocks = M.modeldef_blocks(sorted(glob.glob(os.path.join(root, 'MODELDEF.*'))))
    TW, TH, GAP, MG, LAB = 200, 100, 12, 24, 58
    head = title_word(title, look, 3)
    W = 2 * MG + cols * TW + (cols - 1) * GAP; top = MG + head.height + 14
    nrow = (len(rows) + cols - 1) // cols
    H = top + nrow * (TH + LAB + GAP) + 70
    im = Image.new('RGBA', (W, H), BG + (255,)); A.frame_box(im, (0, 0, W - 1, H - 1), COL[look][0], w=3)
    im.alpha_composite(head, ((W - head.width) // 2, MG))
    for k, (cls, spr, frm, flip, name, slot, line, kind) in enumerate(rows):
        c, r = k % cols, k // cols; x, y = MG + c * (TW + GAP), top + r * (TH + LAB + GAP)
        col = KINDS[kind][0]
        A.frame_box(im, (x - 3, y - 3, x + TW + 2, y + TH + LAB - 6), col, w=3, fill=PANEL)
        tris = M.gun_tris(root, blocks, cls, spr, frm)
        if not tris: print('  ! nothing drawn for', cls, spr, frm)
        im.alpha_composite(M.shot(tris, TW, TH, flip=bool(flip)), (x, y))
        A.small(im, (x + 8, y + 12), 'SLOT %d' % slot, A.mix(col, (255, 255, 255), 0.2), cell=2, shadow=(0, 0, 0))
        A.small(im, (x + TW // 2, y + TH + 8), name, A.mix(col, (255, 255, 255), 0.45), cell=3, anchor='m', shadow=(0, 0, 0))
        A.small(im, (x + TW // 2, y + TH + 34), line, (205, 200, 195), cell=2, anchor='m')
    ky = H - 56; x = MG; used = []
    for _, _, _, _, _, _, _, kind in rows:
        if kind not in used: used.append(kind)
    for kind in used:
        col, txt = KINDS[kind]
        A.frame_box(im, (x, ky, x + 12, ky + 12), col, w=3); x += 18
        x += A.small(im, (x, ky + 7), txt, (230, 222, 205), cell=2) + 18
    A.small(im, (W - MG, ky + 32), "drawn from the set's own meshes (models/, MODELDEF), each at its Ready frame", (140, 134, 128), cell=1, anchor='r')
    im.convert('RGB').save(os.path.join(OUT, out), optimize=True)
    return im.size

# ---------------------------------------------------------------------------------------- the series map
# Groups and lines from the front page's pk3 table (README.md "The pk3s"); spot-checked against the code: Tactical
# Rig's six holsters (TacticalRig/zscript/rsqtr/rig.zs NAMES), Grenade's nine types (Grenade/zscript/rsqgn/kinds.zs:
# Frag + eight), Monsters' ladder (Monsters/MENUDEF.txt RSQMN_TierNames + the boss colours).
SERIES = [
    ('CONTROLS AND BODY', 'green', [('controls', 'Controls', 'Buttons, and How To Play (F1)'),
                                   ('tacticalrig', 'Tactical Rig', 'Six holsters, a belt, smokes')]),
    ('HANDS', 'red', [('questsaber', 'Saber', 'Lightsabers and the Force'),
                      ('shieldsaw', 'ShieldSaw', 'Shield with a saw rim; throw it'),
                      ('melee', 'Melee', 'Punches, shoves, the Headlock'),
                      ('whip', 'Whip', 'Wide Swing and Ground Crack'),
                      ('grenade', 'Grenade', 'Pin, cook, throw. Nine types'),
                      ('flashflare', 'FnF', 'A road flare and a flashlight')]),
    ('REACH', 'cyan', [('grapple', 'Grapple', 'Hook walls, ledges, monsters'),
                       ('distancegrab', 'Distance Grab', 'Flick things to your hand'),
                       ('lasersight', 'Laser Sight', 'A beam and dot from each gun')]),
    ('GAME', 'gold', [('slowmo', 'SlowMo', 'Crisis Dive, smokes, Last Stand'),
                      ('score', 'Score', 'Points, bonus rows, Score lives'),
                      ('miniboss', 'Miniboss', 'Boss fights you call in, kiosk'),
                      ('visualrewards', 'Visual Rewards', 'HP bars, damage numbers'),
                      ('guncards', 'Gun Cards', 'Ammo card on the wrist, watch'),
                      ('wheel', 'Wheel', 'A ring of weapon cards'),
                      ('glowinthedark', 'Glow In The Dark', 'Glowing walls, darker maps'),
                      ('gunbonsaioffhandvr', 'Gun Bonsai VR', 'Gun Bonsai for two hands *'),
                      ('monsters', 'Monsters', 'One 13-color monster ladder'),
                      ('graveyard', 'Graveyard', 'Gravestones where you died'),
                      ('gore', 'Optimization', "BD22's gore, far cheaper"),
                      ('playlog', 'PlayLog', 'A play recorder for tuning')]),
    ('FX LAB: LOAD LAST', 'pink', [('fxlabguns', 'FX Lab: Guns', 'Ammo, empty and head shot colors'),
                      ('fxlabhits', 'FX Lab: Hits', 'Pixel hits and tier deaths'),
                      ('fxlabenemies', 'FX Lab: Enemies', 'A shader for every monster tier'),
                      ('fxlabblastfx', 'FX Lab: BlastFX', 'Blasts, chain deaths, the revive'),
                      ('gitdexperimental', 'GITD Experimental', 'Neon edges, random colors')]),
]

def gun_icon(setdir, cls, spr, frm, w=96, h=60, flip=1):
    root = os.path.join(ROOT, 'weaponsets', setdir)
    blocks = M.modeldef_blocks(sorted(glob.glob(os.path.join(root, 'MODELDEF.*'))))
    return M.shot(M.gun_tris(root, blocks, cls, spr, frm), w, h, flip=bool(flip))

WEAPONS = [  # (picture, name, line)
    (lambda: gun_icon('WoS_Reloaded', 'RSQWS_MachineRifle', 'RIFG', 'A'), 'BD22 VR Reloaded', "BD22's guns in VR; own repo"),
    (lambda: Image.open(os.path.join(HERE, 'mods', 'wos_reloaded_icon.png')).convert('RGBA'), 'WoS Reloaded 1.3', 'Weapons of Saturn for VR'),
    (lambda: Image.open(os.path.join(HERE, 'mods', 'gnrc_reloaded_icon.png')).convert('RGBA'), 'GNRC Reloaded 1.0', "Led's Generic Weapons, for VR"),
    (lambda: Image.open(os.path.join(HERE, 'mods', 'vanillaplus_icon.png')).convert('RGBA'), 'Vanilla+ 0.8', 'Vanilla guns, rebuilt for VR'),
    (lambda: gun_icon('WoS_Reloaded', 'RSQWS_1911', 'PIST', 'E'), 'Brutal Wolf VR', 'Test build; needs Brutal Wolf II'),
]

def tile(im, x, y, w, h, pic, name, line, col):
    A.frame_box(im, (x, y, x + w - 1, y + h - 1), A.mix(col, BG, 0.45), w=2, fill=PANEL)
    if pic.width > 96 or pic.height > 60: pic = pic.copy(); pic.thumbnail((96, 60))
    im.alpha_composite(pic, (x + 6 + (96 - pic.width) // 2, y + (h - pic.height) // 2))
    A.small(im, (x + 108, y + 20), name, A.mix(col, (255, 255, 255), 0.5), cell=3, shadow=(0, 0, 0))
    A.small(im, (x + 108, y + 46), line, (205, 200, 195), cell=2)

def series_map():
    COLS, TW, TH, G, MG = 3, 330, 72, 10, 22
    W = 2 * MG + COLS * TW + (COLS - 1) * G
    head = title_word('THE SERIES', 'gold', 3)
    groups = SERIES + [('WEAPON PACKS: LOAD ONE', 'purple', None)]
    H = MG + head.height + 10
    for _, _, mods in groups:
        n = len(mods) if mods else len(WEAPONS); H += 34 + ((n + COLS - 1) // COLS) * (TH + G)
    H += 40
    im = Image.new('RGBA', (W, H), BG + (255,)); A.frame_box(im, (0, 0, W - 1, H - 1), (150, 110, 40), w=3)
    im.alpha_composite(head, ((W - head.width) // 2, MG)); y = MG + head.height + 10
    os.makedirs(os.path.join(OUT, 'series'), exist_ok=True)
    head.save(os.path.join(OUT, 'series', 'title.png'), optimize=True)
    for gname, look, mods in groups:
        col = COL[look][1]
        A.small(im, (MG, y + 14), gname, col, cell=2, shadow=(0, 0, 0))
        ImageDraw.Draw(im).line((MG + A.text_w(gname, 2) + 12, y + 15, W - MG, y + 15), fill=A.mix(col, BG, 0.6) + (255,), width=2)
        hd = Image.new('RGBA', (W - 2 * MG, 28), BG + (255,))
        A.small(hd, (0, 14), gname, col, cell=2, shadow=(0, 0, 0))
        ImageDraw.Draw(hd).line((A.text_w(gname, 2) + 12, 15, W - 2 * MG, 15), fill=A.mix(col, BG, 0.6) + (255,), width=2)
        hd.convert('RGB').save(os.path.join(OUT, 'series', 'h_' + gname.split(':')[0].lower().replace(' ', '_') + '.png'), optimize=True)
        y += 34
        items = [(Image.open(os.path.join(HERE, 'mods', '%s_icon.png' % k)).convert('RGBA'), n, l) for k, n, l in mods] if mods \
            else [(f(), n, l) for f, n, l in WEAPONS]
        for i, (pic, n, l) in enumerate(items):
            tile(im, MG + (i % COLS) * (TW + G), y + (i // COLS) * (TH + G), TW, TH, pic, n, l, col)
            # the front page draws the map as one linked picture per card (owner 2026-12-15: "should this be links?")
            one = Image.new('RGBA', (TW, TH), BG + (255,)); tile(one, 0, 0, TW, TH, pic, n, l, col)
            one.convert('RGB').save(os.path.join(OUT, 'series', ''.join(c for c in n.lower().replace('+', 'plus').rstrip(' .0123456789') if c.isalnum()) + '.png'), optimize=True)
        y += ((len(items) + COLS - 1) // COLS) * (TH + G)
    A.small(im, (MG, H - 24), '* needs Gun Bonsai 0.10.6. Every other pk3 plays alone and finds the others by name.', (170, 164, 156), cell=2)
    im.convert('RGB').save(os.path.join(OUT, 'series_map.png'), optimize=True)
    return im.size

# ---------------------------------------------------------------------------------------- the status board
PK3 = [('Controls', 'Controls', 'controls'), ('TacticalRig', 'TacticalRig', 'tacticalrig'), ('Saber', 'QuestSaber', 'questsaber'),
       ('ShieldSaw', 'ShieldSaw', 'shieldsaw'), ('Melee', 'Melee', 'melee'), ('Whip', 'Whip', 'whip'), ('Grenade', 'Grenade', 'grenade'),
       ('FnF', 'FlashFlare', 'flashflare'), ('Grapple', 'Grapple', 'grapple'), ('DistanceGrab', 'DistanceGrab', 'distancegrab'),
       ('LaserSight', 'LaserSight', 'lasersight'), ('SlowMo', 'SlowMo', 'slowmo'), ('Score', 'Score', 'score'),
       ('Miniboss', 'Miniboss', 'miniboss'), ('VisualRewards', 'VisualRewards', 'visualrewards'), ('GunCards', 'GunCards', 'guncards'),
       ('Wheel', 'Wheel', 'wheel'), ('GlowInTheDark', 'GlowInTheDark', 'glowinthedark'), ('GunBonsaiVR', 'GunBonsaiOffhandVR', 'gunbonsaioffhandvr'),
       ('Monsters', 'Monsters', 'monsters'), ('Graveyard', 'Graveyard', 'graveyard'), ('Optimization', 'Gore', 'gore'), ('PlayLog', 'PlayLog', 'playlog'),
       ('FXLab_Guns_EXPERIMENTAL', 'lab/fx_lab/experimental/fxguns', 'fxlabguns'), ('FXLab_Hits_EXPERIMENTAL', 'lab/fx_lab/experimental/fxhits', 'fxlabhits'),
       ('FXLab_Enemies_EXPERIMENTAL', 'lab/fx_lab/experimental/fxlab_enemies', 'fxlabenemies'), ('FXLab_BlastFX', 'lab/fx_lab/experimental/blastfx', 'fxlabblastfx'),
       ('GlowInTheDark_EXPERIMENTAL', 'lab/fx_lab/experimental/gitd_experimental', 'gitdexperimental')]
REV = os.environ.get('UBQS_REV', 'HEAD')
SRC_SKIP = [':!*.md', ':!*/docs/*', ':!*.png', ':!*.gif', ':!*.jpg', ':!*/tools/*', ':!*/renders/*', ':!*.pk3', ':!*/rigtest*']

def git(*a):
    return subprocess.run(['git', '-C', ROOT] + list(a), capture_output=True, text=True).stdout.strip()

def last(path, skip=False):
    out = git('log', '-1', '--format=%ct %cs', REV, '--', path, *(SRC_SKIP if skip else []))
    return (int(out.split()[0]), out.split()[1]) if out else (0, '?')

def status_board():
    rows = []
    for name, folder, key in PK3:
        f = 'pk3/RSQ_%s.pk3' % name; pt, pd = last(f); st, _ = last(folder, True)
        size = int(git('cat-file', '-s', '%s:%s' % (REV, f)) or 0)
        rows.append((key, 'RSQ_' + name, pd, size, st <= pt, 'up to date with its code' if st <= pt else 'code changed after this build'))
    for setdir, ver, key in (('WoS_Reloaded', '1.3', 'wos_reloaded'), ('GNRC_Reloaded', '1.0', 'gnrc_reloaded'), ('VanillaPlus', '0.8', 'vanillaplus')):
        f = 'pk3/%s_%s.pk3' % (setdir, ver); pt, pd = last(f); st, _ = last('weaponsets/' + setdir, True)
        size = int(git('cat-file', '-s', '%s:%s' % (REV, f)) or 0)
        rows.append((key, '%s %s' % (setdir, ver), pd, size, st <= pt, 'up to date with its code' if st <= pt else 'code changed after this build'))
    COLS, RW, RH, G, MG = 2, 520, 50, 6, 22
    n = (len(rows) + COLS - 1) // COLS          # no title: the page's own STATUS heading stands over it
    W = 2 * MG + COLS * RW + (COLS - 1) * 14; top = MG
    H = top + n * (RH + G) + 40
    im = Image.new('RGBA', (W, H), BG + (255,)); A.frame_box(im, (0, 0, W - 1, H - 1), (150, 110, 40), w=3)
    for i, (key, label, date, size, ok, note) in enumerate(rows):
        c, r = i // n, i % n; x, y = MG + c * (RW + 14), top + r * (RH + G)
        col = (110, 210, 90) if ok else (235, 160, 50)
        A.frame_box(im, (x, y, x + RW - 1, y + RH - 1), A.mix(col, BG, 0.55), w=2, fill=PANEL)
        pic = Image.open(os.path.join(HERE, 'mods', '%s_icon.png' % key)).convert('RGBA'); pic.thumbnail((34, 32))
        im.alpha_composite(pic, (x + 4 + (34 - pic.width) // 2, y + (RH - pic.height) // 2))
        A.small(im, (x + 44, y + 14), label, (235, 230, 220), cell=2, shadow=(0, 0, 0))
        A.small(im, (x + 44, y + 36), note, A.mix(col, (255, 255, 255), 0.3), cell=2)
        A.small(im, (x + RW - 10, y + 14), date, (200, 196, 190), cell=2, anchor='r')
        A.small(im, (x + RW - 10, y + 33), ('%.1f MB' % (size / 1048576.0)) if size >= 1048576 else '%d KB' % (size // 1024), (150, 146, 140), cell=1, anchor='r')
    A.small(im, (MG, H - 22), 'Date: the pk3\'s last commit. Green: no code in its folder changed after it.', (170, 164, 156), cell=2)
    im.convert('RGB').save(os.path.join(OUT, 'status_board.png'), optimize=True)
    return im.size, rows

if __name__ == '__main__':
    os.makedirs(OUT, exist_ok=True)
    print('wos', armoury('WoS_Reloaded', WOS, 5, 'WEAPONS OF SATURN VR 1.3', 'purple', 'wos_armoury.png'))
    print('gnrc', armoury('GNRC_Reloaded', GNRC, 4, 'GNRC RELOADED VR 1.0', 'gold', 'gnrc_armoury.png'))
    print('map', series_map())
    size, rows = status_board(); print('status', size)
    for r in rows: print('  ', r[1:])
    for f in sorted(os.listdir(OUT)): print(f, os.path.getsize(os.path.join(OUT, f)))
