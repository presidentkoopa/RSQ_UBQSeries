#!/usr/bin/env python3
"""TOOL ONLY. The gadgets' mileage (owner 2026-12-23 00:30: "they need some mileage"): tools/arcade/forge/grime.py over the forge's pictures.
    age.py [name ...]    WORK/<name>_raw.png and <name>_life.npz -> ../models/rsqga/<skin>.png"""
import os, sys
import numpy as np
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, os.path.join(HERE, '..', '..', 'tools', 'arcade', 'forge')); sys.path.insert(0, os.environ.get('FORGE2', '/home/claude/ref/forge2'))
import grime  # noqa: E402
W = os.environ.get('WORK', '/home/claude/ga'); OUT = os.path.join(HERE, '..', 'models', 'rsqga')
B = dict(dead=0, rings=[], runs=[], burns=0, gum=0, fine=500, deep=26, dents=34, rust=.55)
PLAN = dict(sentry=dict(unit=.42, tide=4, claws=[((-2, -7.6, 45), (1, 0, -.5), 8, 3, 1.0)], hands=[((-8, 0, 52), (5, 3, 3), 1)], blood=[((-14, 9, 6), (8, 8, 8), .7)]), case=dict(unit=.30, tide=2, hands=[((0, -9, 6), (5, 3, 3), 1), ((0, -6, 8), (12, 2, 3), .6)], claws=[((6, 1, 11), (-1, .5, 0), 7, 4, .8)]),
    shield=dict(unit=.28, tide=3, hands=[((0, 0, 19), (5, 5, 4), .7)]), remote=dict(unit=.28, tide=.01, hands=[((0, -9, 6), (4, 4, 6), 1), ((0, 9, 6), (4, 4, 6), 1), ((-2, 0, 4), (2, 8, 3), .5)], blood=[((-2, 8, 10), (3, 5, 6), .55)]), pad=dict(unit=.5, tide=1.6, claws=[((14, 14, 8), (-1, .4, 0), 9, 3, 1.1)]),
    disc=dict(unit=.42, tide=1.4), mine=dict(unit=.28, tide=1.5), headmissile=dict(unit=.40, tide=.01, claws=[((-1, 7.5, 44), (1, 0, -.6), 7, 3, .9)]), headflame=dict(unit=.40, tide=.01), headshock=dict(unit=.40, tide=.01), swarmer=dict(unit=.34, tide=.01, blood=[((6, 6, 4), (6, 6, 6), .7)]), mite=dict(unit=.2, tide=.01, blood=[((0, 0, 0), (9, 9, 3), .8)]), beacon=dict(unit=.28, tide=3, hands=[((0, 0, 14), (5, 5, 6), .7)]))
SKIN = dict(headmissile='sentry_missile', headflame='sentry_flame', headshock='sentry_shock')
if __name__ == '__main__':
    os.makedirs(OUT, exist_ok=True)
    for i, k in enumerate(sys.argv[1:] or PLAN):
        raw, life = os.path.join(W, k + '_raw.png'), os.path.join(W, k + '_life.npz')
        if os.path.exists(raw) and os.path.exists(life): grime.age(raw, life, os.path.join(OUT, SKIN.get(k, k) + '.png'), {**B, 'seed': 31 + i, **PLAN[k]}); print('aged', k, flush=True)
