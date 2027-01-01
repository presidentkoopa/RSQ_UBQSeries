#!/usr/bin/env python3
"""TOOL ONLY. The forged gun (RS_Forge2 examples/gadgets/portalgun) into the mod: skins, the parts that move as models of their own, both marines' hands closed on it, MODELDEF, sprites.

    FORGE2=<RS_Forge2 checkout> python3 PortalGun/tools/gun_in.py [quick] [bake=<folder with calm.npy ...>] [size=2048]        quick: no skins

The fingers close by themselves until they touch (Gadgets/tools/forge/holds.py). Everything is written in the controller's frame, cm: x ahead, y left, z up; a held block's Offset is 0 -30 -5.
GENERATED, never edited: MODELDEF.gun, TEXTURES.gun, RSQAVHND.txt, zscript/rsqpg/forged.zs"""
import math, os, sys
import numpy as np
HERE = os.path.dirname(os.path.abspath(__file__)); PG = os.path.abspath(os.path.join(HERE, '..')); GT = os.path.join(PG, '..', 'Gadgets', 'tools', 'forge')
ARG = dict(a.split('=', 1) for a in sys.argv[1:] if '=' in a); QUICK = 'quick' in sys.argv
sys.path[:0] = [GT, os.path.join(GT, '..')]; sys.argv = sys.argv[:1] + ['quick']
import forge_in as FI
from forge_in import surf, WIND, sign
from holds import *
import others as OT
HERE = os.path.dirname(os.path.abspath(__file__)); M = os.path.join(PG, 'models', 'rsqpg'); JOB = os.path.join(F, 'portalgun')
K = 1.12                                                        # how much bigger than it was drawn: it is held in one hand (true sizes look like toys)
G = OT.G; CARD, CX, TILT = np.array([7.0, 2.75, -1.35]), 17.6, 50.0
HAND_C = np.array([-3.25, 0, -5.9])                             # the grip: its middle
SPIN = 24; SW = 17; STEP = 6.5                                  # frames of a whole turn; the keys' swing: a side of the grid, degrees between two
RIDES = ('ring_lab', 'ring_line', 'ring_hell', 'claws', 'pins'); KEYS = ('links', 'card_red', 'card_blue', 'card_yellow'); LIT = ['spark', 'ring_line', 'fluid', 'ember', 'lamp_lab', 'lamp_hell', 'hide', 'ring_hell']
P = load('portalgun'); T = G - HAND_C * K                       # the grip's middle goes to the middle of the fist
def cat(names):
    V, Fc, U, N, o = [], [], [], [], 0
    for n in names: v, f, uv, nn = P[n]; V.append(v); Fc.append(f + o); U.append(uv); N.append(np.asarray(nn).reshape(len(f), 3, 3) if np.asarray(nn).ndim != 3 else nn); o += len(v)
    return np.concatenate(V), np.concatenate(Fc), np.concatenate([np.asarray(u).reshape(-1, 3, 2) for u in U]), np.concatenate(N)
def put(v): return np.asarray(v, float) * K + T
def move(R=np.eye(3), c=(0, 0, 0)): c = np.asarray(c, float); return lambda p, n: (put((p - c) @ R.T + c), n @ R.T)
def write(name, S): mesh.write(os.path.join(M, name + '.md3'), S); print('%-14s %3d frames %6d triangles %6d corners' % (name, len(S[0]['pos']), sum(len(s['tris']) for s in S), sum(len(s['uv']) for s in S)))

# ---------------------------------------------------------------- the parts
STILL = [n for n in P if n not in RIDES + KEYS + ('door', 'lamp_lab', 'lamp_hell', 'trigger')]
pull = move(rot((0, 1, 0), 16), (.2, 0, -2.6))                  # the trigger, pulled
two = lambda n, b=None: surf(n, P[n], None, [move(), b or move()])
write('gun', [surf('body', cat(STILL), None, [move(), move()]), two('trigger', pull), two('lamp_lab'), two('lamp_hell')])
AX = rot((1, 0, 0), TILT) @ np.array([0, 0, 1.])
write('ring', [surf('ring', cat(RIDES), None, [move(rot(AX, 360.0 * i / SPIN), (CX, 0, 0)) for i in range(SPIN)])])
# the door: it stands still in its turning ring, and looks at the one who holds it. Its picture upright, its right on the right
a = np.linspace(0, 2 * np.pi, 48, endpoint=False); r = 5.66; v = np.vstack([[CX, 0, 0], np.c_[0 * a + CX, r * np.cos(a), r * np.sin(a)]]); t = np.array([(0, 1 + i, 1 + (i + 1) % 48) for i in range(48)]); n = np.tile([-1., 0, 0], (49, 1))
write('door', [dict(name='door', skin='', tris=t if sign(v, n, t) == WIND else t[:, ::-1], uv=np.c_[.5 - v[:, 1] / (2 * r), .5 - v[:, 2] / (2 * r)], pos=put(v)[None], nrm=n[None])])
# the keys: a grid of swings, fore and aft by left and right
deg = [(i - SW // 2) * STEP for i in range(SW)]; tie = CARD + (0, .05, -.62)
write('keys', [surf('keys', cat(KEYS), None, [move(rot((1, 0, 0), s) @ rot((0, 1, 0), f), tie) for f in deg for s in deg])])
P['lug'] = P['lug']

# ---------------------------------------------------------------- the hands
# ONE hand, the avatar's own gauntlet, closed joint by joint until it touches (RS_Forge2 forge2/suit.py), its finger on the trigger; on Doomguy it is the same hand in his colours, as the forged sets do it
from types import SimpleNamespace as NS
from forge2 import gun as GU, suit as SU
from forge2.contract import Grip
solid = [('body', P[q][0] * K, P[q][1]) for q in ('grip', 'guard', 'lab', 'hide', 'trigger', 'spine')]
want = NS(name='Portal', works='handle', loading='belt', trigger=((.2 * K, 0, -2.6 * K), 16), wrist={}, strict=False, grips=dict(main=Grip(at=tuple(HAND_C * K), up=(.2, 0, 1), ahead=(1, 0, 0), trigger=(.78 * K, 0, -4.0 * K), slip=(-1.5, 2.2))))
gh = SU.SuitGame(SU.SuitHand()); os.makedirs('/tmp/pg_seat', exist_ok=True); (R_, t_), shut, left, rep = GU.seats(want, solid, '/tmp/pg_seat', gh)['main']; bad = [w for ok, w in rep['judged'] if not ok]; assert not bad, bad
fr = []
for c in (shut, GU.pulled(shut)): _, v, nn, uv, tr = gh.pose(c, GU.arm_bend(want, 'main', R_, left))[0]; fr.append((v @ R_.T + t_ + T, nn @ R_.T))
if sign(fr[0][0], fr[0][1], tr) != WIND: tr = tr[:, ::-1]
write('hand', [dict(name='hand', skin='', tris=tr, uv=np.asarray(uv, float), pos=np.array([f[0] for f in fr]), nrm=np.array([f[1] for f in fr]))])
w = R_ @ gh.hand.arm + t_ + T; line = lambda k: 'RSQPG_Gun %s %.3f %.3f %.3f\n' % (k, *w)
open(os.path.join(PG, 'RSQAVHND.txt'), 'w').write('// GENERATED by tools/gun_in.py: RSQ Avatar brings its forearm to this wrist (Avatar/docs/FOR_WEAPON_SETS.md)\n' + ''.join(map(line, ('main', 'mainglove', 'off', 'offglove'))))
import pickle; pickle.dump((None, {q: (put(P[q][0]), P[q][1]) for q in P}, {b: fr[0][0] for b in ('sl', 'dg')}, {b: tr for b in ('sl', 'dg')}), open('/tmp/pg_hold.pkl', 'wb'))

# ---------------------------------------------------------------- skins
if not QUICK:
    from forge2.forged.kit import surface; from PIL import Image
    job, size = ARG.get('bake', JOB), int(ARG.get('size', 2048)); to = os.path.join(M, 'gun.png'); surface.pictures(job, to, size); surface.lit(job, to, LIT, size // 2); os.replace(to[:-4] + '_g.png', to[:-4] + '_b.png')
    for x in os.listdir(M):
        if x.startswith('gun_') and x != 'gun_b.png': os.remove(os.path.join(M, x))
    im = Image.open(to).convert('RGB'); d = np.asarray(im, np.float32); Image.fromarray((d * .10).astype(np.uint8)).resize((256, 256)).save(os.path.join(M, 'gun_out.png'))      # the lamps when they are out
    print('skin', im.size)

# ---------------------------------------------------------------- MODELDEF, and a clear dot for every sprite
HELD = '\tScale -1.0 1.0 1.0\n\tOffset 0.0 -30.0 -5.0\n\tNoInterpolation\n'; TX, SPR = ['// GENERATED by tools/gun_in.py\n'], []
def block(models, frames, lines=HELD):
    TX.append('Model RSQPG_Gun\n{\n\tPath "models/rsqpg"\n')
    for i, (md, path, sk) in enumerate(models): TX.append('\tModel %d "%s.md3"\n' % (i, md) + (('\tPath "%s"\n\tSkin %d "%s"\n\tPath "models/rsqpg"\n' % (path, i, sk)) if path else ''.join('\tSurfaceSkin %d %d "%s"\n' % (i, j, q) for j, q in enumerate(sk))))
    TX.append(lines)
    for spr, fr, idx in frames: SPR.append(spr + fr); TX.extend('\tFrameIndex %s %s %d %d\n' % (spr, fr, i, f) for i, f in enumerate(idx))
    TX.append('}\n')
for spr, hand in (('PGGN', None), ('PGGS', ('hand', 'models/rsqav', 'rsqav.png')), ('PGGD', ('hand', 'models/rsqav', 'rsqav_dgh.png'))):
    for c in range(4):                                          # which of the portals are open: none, the lab's, Hell's, both; and four on, the same with the trigger pulled
        block([('gun', None, ['gun.png', 'gun.png', 'gun.png' if c & 1 else 'gun_out.png', 'gun.png' if c & 2 else 'gun_out.png'])] + ([hand] if hand else []), [(spr, 'ABCDEFGH'[c + 4 * q], (q, q) if hand else (q,)) for q in (0, 1)])
SPR += ['PGGM' + c for c in 'ABCDEFGH']                      # the Marine's hand: its blocks are written by RS_Forge2 forge2/herothings.py, run after this
block([('ring', None, ['gun.png'])], [('PGRG', chr(65 + i), (i,)) for i in range(SPIN)])
for spr, sk in (('PGDN', 'night.png'), ('PGDC', 'RSQPGCC')): block([('door', None, [sk])], [(spr, 'A', (0,))], HELD + '\tDONTCULLBACKFACES\n')
block([('keys', None, ['gun.png'])], [('PGK' + chr(65 + i // 26), chr(65 + i % 26), (i,)) for i in range(SW * SW)])
S = open(os.path.join(PG, 'MODELDEF.gun'), 'w'); S.write(''.join(TX)); S.write('Model RSQPG_Gun\n{\n\tPath "models/rsqpg"\n\tModel 0 "floor.md3"\n\tSkin 0 "gun.png"\n\tScale 1 1 1\n\tZOffset 6\n\tROTATING\n\tFrameIndex PGGF A 0 0\n}\n'); S.close(); SPR.append('PGGFA')
fl = surf('gun', cat([n for n in P]), None, [lambda p, n: ((p - (5, 0, -1)) * K * .42 / (1, 1, 1.2), n)]); write('floor', [fl])
SPR += ['PGPNA', 'PGPAA', 'PGPAB', 'PGPAC', 'PGPBA', 'PGPBB', 'PGPBC', 'PGRAA', 'PGRBA', 'PGBLA', 'PGBLB', 'PGXAA', 'PGXBA']
open(os.path.join(PG, 'TEXTURES.gun'), 'w').write('// GENERATED by tools/gun_in.py: a clear dot for every sprite a model stands on\n' + ''.join('Sprite "%s0", 1, 1 { }\n' % s for s in dict.fromkeys(SPR)))
names = ' '.join('PGK%s %s 0;' % (chr(65 + i), ''.join(chr(65 + j) for j in range(min(26, SW * SW - 26 * i)))) for i in range((SW * SW + 25) // 26))
q = lambda v: '(%.3f, %.3f, %.3f)' % tuple(v)
open(os.path.join(PG, 'zscript', 'rsqpg', 'forged.zs'), 'w').write('''// GENERATED by tools/gun_in.py: what the script has to know of the model, cm in the controller's frame
class RSQPG_Forged
{
	const SPIN = %d; const SWINGS = %d; const SWING = %.2f;
	static clearscope Vector3 Tie() { return %s; }          // where the keys hang
	static clearscope Vector3 Door() { return %s; }         // the middle of the ring
	const KEYLEN = %.2f;
}
extend class RSQPG_Gun
{
	States { Names: PGGN ABCDEFGH 0; PGGS ABCDEFGH 0; PGGD ABCDEFGH 0; PGGM ABCDEFGH 0; PGRG ABCDEFGHIJKLMNOPQRSTUVWX 0; PGDN A 0; PGDC A 0; %s Stop; }
}
''' % (SPIN, SW, STEP, q(put(tie)), q(put([CX, 0, 0])), 5.2 * K, names))
print('the bore at', put([CX, 0, 0]).round(1), 'the tie at', put(tie).round(1))
