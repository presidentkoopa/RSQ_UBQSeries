#!/usr/bin/env python3
"""bake_dakkafire.py -- Dakka's revival fire, baked into a cylinder of wall-sprite panels (RSQ Score, dakkafire.zs).
(Tool only; Score/tools/ never ships.)

    python3 -I Score/tools/dakkafire/bake_dakkafire.py <dakka pk3 folder>

<dakka pk3 folder> is the `pk3` folder of github.com/0dot0repeating/dakka (ijon; WTFPL, and the owner has its
author's permission for anything). Its flame frames, sprites/minigun/DFLM[EILNO]0.png, are read from there.

THE ORIGINAL (decorate/main/scorestuff.dec, DakkaReviveExplosion), read rule by rule:
  - 71 times, once a tic (counter 1..71, FlameRevival: 16 spawns, then `TNT1 A 1 A_SetAngle(angle + 2.5)`), it spawns at
    8 points 80 units out at its angle + k*45 (A_SpawnItemEx offsets turn with the spawn angle), 32 below itself (the
    player's feet: it is spawned 32 above him):
      RevivalFlame       vel (frandom +-0.5, frandom +-0.5, 2.5) in the spawn angle's frame, x A_ScaleVelocity(0.9..1.1);
                         no gravity (Projectile). A visual every 2 tics from its age 1 (Spawn2: spawn, 1 tic, 1 tic), 24 of them.
      RevivalFlameGround vel (frandom +-0.2, frandom 0.8..1.2, 0): y is to the spawn angle's left, so it drifts round the
                         ring. A visual every tic from age 0, 12 of them.
  - then (FlameRevivalDone) 4 more RevivalFlames at each of the 8 points with z speed 2.0, and it ends 8 tics later.
  - RevivalFlameVisual: Add, alpha 0.35, scale 0.15, bright; vel z random(0,100)/50; ThrustThing(random byte angle,
    int(random(0,16)/4.0)) -> 0..4 units a tic sideways; ThrustThingZ(int(random(0,16)/4.0), up or down) -> 0..1 a tic
    (ACS z thrust is in quarter units); then DFLM E I L N O, a tic each.
  Each spoke's flames live 49 tics and rise 2.5 a tic, while the spokes turn 2.5 degrees a tic: each spoke leaves a
  rising helix 122 degrees long, longer than the 45 between spokes, so the trails overlap into one spinning cylinder of
  fire 80 units round the player and about 120 tall.

THE BAKE: the original's every flame and puff are simulated (seeded; emitters 4-7 replay 0-3's random numbers, so the
fire repeats every 180 degrees and its panels tile with no seam), each puff projected onto the cylinder (angle -> arc,
height -> height) in the frame that turns with the spokes, and drawn as the original draws it: its DFLM frame at scale
0.15 (nearest neighbour: Doom's hard pixels), additive, alpha 0.35. 180 degrees of cylinder = 8 panels of 32 x 160
pixels, one tic a frame, 127 tics. In game (dakkafire.zs) 16 wall sprites stand on the ring, panel j and j+8 the same
picture, turning 2.5 degrees a tic while the spokes would: about 16 sprites where the original had some 2,500 actors alive.
The soul fire (a revival that spends the last life) is the same bake with red and blue swapped.

Writes Score/sprites/dakkafire/ (VK** fire, VJ** soul fire) and Score/zscript/rsscore/dakkafire_data.zs (the frame
names and the Cache state that loads them).
"""
import math, os, random, struct, sys, zlib
import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
SCORE = os.path.dirname(os.path.dirname(HERE))
SPR_OUT = os.path.join(SCORE, 'sprites', 'dakkafire')
ZS_OUT = os.path.join(SCORE, 'zscript', 'rsscore', 'dakkafire_data.zs')

R = 80.0                  # the ring
EMIT = 71                 # emissions (tics 0..70)
STEP = 2.5                # degrees a tic
PANELS = 8                # per 180 degrees
PW, PH = 32, 160          # panel pixels; height in map units, 1 px a unit
MARGIN = 1                # each panel's picture carries 1 px of its neighbours each side: the engine pads a sprite
                          # with a clear border, and the overlap keeps that fade from drawing a dark seam between panels
SOFT = 1.4                # the additive sum rolled off as 1 - exp(-SOFT x): the hot core stays white, its puffs still show
ARC_PX = PANELS * PW / (math.pi * R)   # pixels per map unit of arc (256 px for 180 degrees)
TICS = 127                # 0..126: the last puff of the last flame is gone by 126
SCALE = 0.15
ALPHA = 0.35
SEED = 1993
EILNO = 'EILNO'


def load_frames(dakka):
    out = {}
    for L in EILNO:
        p = os.path.join(dakka, 'sprites', 'minigun', 'DFLM%s0.png' % L)
        im = Image.open(p).convert('RGBA')
        b = open(p, 'rb').read()
        gx, gy = im.width // 2, im.height
        i = 8
        while i < len(b):
            n, = struct.unpack('>I', b[i:i + 4])
            if b[i + 4:i + 8] == b'grAb':
                gx, gy = struct.unpack('>ii', b[i + 8:i + 16])
            if b[i + 4:i + 8] == b'IEND':
                break
            i += 12 + n
        # to the drawn size: the sprite at scale 0.15 is this many map units; across it is ARC_PX px a unit, up 1 px a unit
        w = max(1, round(im.width * SCALE * ARC_PX))
        h = max(1, round(im.height * SCALE))
        small = im.resize((w, h), Image.NEAREST)
        a = np.asarray(small).astype(np.float32) / 255.0
        rgb = a[..., :3] * a[..., 3:4] * ALPHA        # additive at alpha 0.35
        out[L] = (rgb, gx * SCALE * ARC_PX, gy * SCALE)
    return out


def simulate():
    """every puff: (tic it shows, world angle deg, height, DFLM letter)"""
    rnd = [random.Random(SEED + k) for k in range(4)]
    puffs = []

    def visuals(fx, fy, fz, vx, vy, vz, born, every, count, rr):
        for n in range(count):
            age = born + n * every                 # the flame's age when it spawns this puff
            px, py, pz = fx + vx * age, fy + vy * age, fz + vz * age
            th = rr.randint(0, 255) * 360.0 / 256
            f = int(rr.randint(0, 16) / 4.0)
            zt = int(rr.randint(0, 16) / 4.0) / 4.0 * (1 if rr.randint(0, 1) == 0 else -1)
            pvx, pvy = math.cos(math.radians(th)) * f, math.sin(math.radians(th)) * f
            pvz = rr.randint(0, 100) / 50.0 + zt
            yield age, px, py, pz, pvx, pvy, pvz

    def flame(t0, ang, vzbase, rr, ground):
        a = math.radians(ang)
        ca, sa = math.cos(a), math.sin(a)
        x0, y0 = R * ca, R * sa
        if ground:
            lx, ly, lz = rr.uniform(-0.2, 0.2), rr.uniform(0.8, 1.2), 0.0
            sc = 1.0
        else:
            lx, ly, lz = rr.uniform(-0.5, 0.5), rr.uniform(-0.5, 0.5), vzbase
            sc = rr.randint(90, 110) / 100.0
        vx, vy, vz = (lx * ca - ly * sa) * sc, (lx * sa + ly * ca) * sc, lz * sc
        vis = visuals(x0, y0, 0.0, vx, vy, vz, 0 if ground else 1, 1 if ground else 2, 12 if ground else 24, rr)
        for age, px, py, pz, pvx, pvy, pvz in vis:
            for i, L in enumerate(EILNO):
                k = i + 1
                X, Y, Z = px + pvx * k, py + pvy * k, pz + pvz * k
                puffs.append((t0 + age + i, math.degrees(math.atan2(Y, X)), Z, L))

    for t in range(EMIT):
        for k in range(8):
            rr = rnd[k % 4]
            ang = t * STEP + k * 45.0
            flame(t, ang, 2.5, rr, False)
            flame(t, ang, 0.0, rr, True)
    t = EMIT
    for k in range(8):
        rr = rnd[k % 4]
        for _ in range(4):
            flame(t, (EMIT - 1) * STEP + k * 45.0, 2.0, rr, False)
    return puffs


def main():
    if len(sys.argv) < 2:
        sys.exit(__doc__)
    frames = load_frames(sys.argv[1])
    puffs = simulate()
    W = PANELS * PW
    strips = np.zeros((TICS, PH, W, 3), np.float32)
    for (t, deg, z, L) in puffs:
        if t < 0 or t >= TICS:
            continue
        spin = min(t, EMIT - 1) * STEP                  # where the spokes are now: the panels turn with them
        rel = (deg - spin) % 180.0                      # the bake repeats every 180 degrees
        u = math.radians(rel) * R * ARC_PX               # px along the strip
        rgb, gx, gy = frames[L]
        h, w = rgb.shape[:2]
        x0 = int(round(u - gx))
        y0 = int(round((PH - 1) - z - gy))              # strip row 0 is the top; height 0 is the bottom row
        for dx in (-W, 0, W):                           # wrap round the strip
            xa, xb = max(0, x0 + dx), min(W, x0 + dx + w)
            ya, yb = max(0, y0), min(PH, y0 + h)
            if xa >= xb or ya >= yb:
                continue
            strips[t, ya:yb, xa:xb] += rgb[ya - y0:yb - y0, xa - (x0 + dx):xb - (x0 + dx)]
    strips = 1.0 - np.exp(-SOFT * strips)

    os.makedirs(SPR_OUT, exist_ok=True)
    for f in os.listdir(SPR_OUT):
        if f.endswith('.png'):
            os.remove(os.path.join(SPR_OUT, f))
    names = {}
    for pal, pre in (('fire', 'VK'), ('soul', 'VJ')):
        idx = 0
        for p in range(PANELS):
            for t in range(TICS):
                cols = [(p * PW + c) % W for c in range(-MARGIN, PW + MARGIN)]
                img = strips[t][:, cols].copy()
                img[:, :MARGIN] *= 0.5                      # the borrowed columns are drawn twice (here and by the
                img[:, -MARGIN:] *= 0.5                     # neighbour): half each, so the join is as bright as the rest
                if pal == 'soul':
                    img = img[..., ::-1]
                n, fr = divmod(idx, 26)
                nm = '%s%s' % (pre, np.base_repr(n, 36).rjust(2, '0'))
                names.setdefault(pal, [])
                if fr == 0:
                    names[pal].append(nm)
                lump = nm + chr(65 + fr) + '0'
                im = Image.fromarray((img * 255 + 0.5).astype(np.uint8), 'RGB')
                path = os.path.join(SPR_OUT, lump + '.png')
                im.save(path)
                add_grab(path, (PW + 2 * MARGIN) // 2, PH)  # bottom centre: the panel stands on the floor
                idx += 1
    # the generated data
    def slist(a):
        return ', '.join('"%s"' % s for s in a)
    cache = []
    for pal in ('fire', 'soul'):
        for nm in names[pal]:
            cache.append('\t\t%s ABCDEFGHIJKLMNOPQRSTUVWXYZ 0 Bright;' % nm)
    zs = '''// GENERATED by Score/tools/dakkafire/bake_dakkafire.py from Dakka's revival fire; do not edit. (dakkafire.zs plays it)
class RS_ScoreDakkaData
{
	const PANELS = %d;     // per 180 degrees; 16 stand on the ring, j and j + PANELS the same picture
	const TICS = %d;       // frames per panel, one a tic
	const EMIT = %d;       // the spokes turn for this many tics
	const STEP = %.1f;     // degrees a tic
	const RING = %.1f;     // the ring's radius
	const PANEL_W = %d;    // pixels, plus 1 of the neighbours' each side; drawn %.4f map units a pixel (22.5 degrees of the ring)
	const PANEL_H = %d;
	const XSCALE = %.4f;
	const NAMES = %d;      // sprite names per palette, 26 frames each
	static clearscope String Fire(int i) { static const String T[] = { %s }; return T[i]; }
	static clearscope String Soul(int i) { static const String T[] = { %s }; return T[i]; }
}

// names every baked frame in a state, so the engine loads them (sprites load only when a state names them)
class RS_ScoreDakkaCache : Actor
{
	States
	{
	Spawn:
		TNT1 A -1;
		Stop;
	Cache:
%s
		Stop;
	}
}
''' % (PANELS, TICS, EMIT, STEP, R, PW, 1 / ARC_PX, PH, 1 / ARC_PX, len(names['fire']),
       slist(names['fire']), slist(names['soul']), '\n'.join(cache))
    with open(ZS_OUT, 'w', encoding='utf-8', newline='\n') as fh:
        fh.write(zs)
    print('puffs %d, %d frames a palette, %d names; wrote %s and %s' % (len(puffs), PANELS * TICS, len(names['fire']), SPR_OUT, ZS_OUT))
    # a preview strip for people: the whole 360 degrees unrolled, every 6th tic
    prev = [np.concatenate([strips[t], strips[t]], 1) for t in range(0, TICS, 6)]
    Image.fromarray((np.concatenate(prev, 0) * 255).astype(np.uint8)).save(os.path.join(HERE, 'preview_unrolled.png'))


def add_grab(path, gx, gy):
    b = open(path, 'rb').read()
    data = b'grAb' + struct.pack('>ii', gx, gy)
    chunk = struct.pack('>I', 8) + data + struct.pack('>I', zlib.crc32(data) & 0xffffffff)
    i = 8 + 12 + struct.unpack('>I', b[8:12])[0]      # after IHDR
    open(path, 'wb').write(b[:i] + chunk + b[i:])


if __name__ == '__main__':
    main()
