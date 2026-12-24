#!/usr/bin/env python3
"""TOOL ONLY. EVERY SOUND OF THE ARCADE THAT IS A FILE OF OURS (ArcadeSystems/sounds/rsqas/*). The owner, 2026-12-24 16:21: "no generated audio in the fucking mod". So: cuts of real recordings, laid one
after another, played slower or faster, and nothing else. No tone, no noise, no echo is made here, and none may be added. The recordings are CC0, and are not in this repo:
  A  https://github.com/Robj1925/free-sfx-library     B  https://github.com/EternityForest/free-sfx
  FANS RETAIL SMOL TOOL FUZZ        Ben Burnes, abstractionmusic.com            EM   NazdyNate, for Ben Burnes (what a pickup coil hears of a monitor, a computer, a room)
  KIMP CASINO KRPG                  Kenney, kenney.nl                           DROPS garsipal (Red Eclipse)
  SFX1 SFX2 LOOPS CRE1 CRE2 RPG WET SMASH WM   rubberduck, opengameart.org      GHOST qubodup     LION MATRIXXX_ (freesound 516829)
    real_sounds.py <A> <B> [name ...]       writes them, and takes out any file that is not in the table"""
import glob, os, subprocess, sys, zlib
import numpy as np
from scipy import signal
R = 44100; HERE = os.path.dirname(os.path.abspath(__file__)); OUT = os.path.normpath(HERE + '/../../ArcadeSystems/sounds/rsqas'); L = 'sounds/lavender-cc0-sounds/'
PACK = dict(FANS=L + 'bb - Fans*', RETAIL=L + 'BB_Retail*', SMOL=L + 'bb - Smol*', TOOL=L + 'bb - Toolbox*', EM=L + '*Electromag*', FUZZ=L + '*Record Fuzzies', KIMP=L + 'kenney_impactsounds/Audio', DROPS='sounds/redeclipse-ambience', SFX1=L + '100-CC0-SFX',
    SFX2=L + '100-cc0-sfx-2', LOOPS=L + '30-cc0-sfx-loops', CRE1=L + '80-CC0-creature-SFX', CRE2=L + '80-CC0-creature-sfx-2', RPG=L + '80-CC0-RPG-SFX', WET=L + '40-cc0-water-splash-slime-sfx', GHOST='@qubodup/Ghost Moans', LION='@Freesound/Animals',
    SMASH='@rubberduck/BreakingFalling', WM=L + '100-CC0-wood-metal-SFX', CASINO=L + 'kenney_casinoaudio/Audio', KRPG=L + 'kenney_rpgaudio/Audio')
A = B = ''; CUT = {}
def find(pack, name):
    d = PACK[pack]; f = sorted(glob.glob(os.path.join(B if d[0] == '@' else A, d.lstrip('@'), name + '.*')))
    if not f: raise SystemExit('no %s/%s' % (pack, name))
    return f[0]
def rec(pack, name, a=0., b=None, p=1.):
    f = find(pack, name)
    if f not in CUT: CUT[f] = np.frombuffer(subprocess.run(['ffmpeg', '-v', 'error', '-nostdin', '-i', f, '-ac', '1', '-ar', str(R), '-f', 'f32le', '-'], capture_output=True, check=True).stdout, '<f4').astype(float)
    x = CUT[f]; x = x[int(a * R):None if b is None else int(b * R)]; x = x - x.mean()
    if p != 1.: x = np.interp(np.arange(0, len(x) - 1, p), np.arange(len(x)), x)
    x = x.copy(); k = min(len(x) // 4, int(.012 * R)); x[-k:] *= np.linspace(1, 0, k); return x / (np.abs(x).max() + 1e-9)
def hit(pack, name, p=1., b=None):                    # from where it begins to be heard
    x = rec(pack, name, 0, None, p); i = np.argmax(np.abs(x) > .04); x = x[max(0, i - 80):]; x = x if b is None else x[:int(b * R)].copy(); k = min(len(x) // 4, 500); x[-k:] *= np.linspace(1, 0, k); return x
def lay(*parts):
    n = max(int(a * R) + len(x) for a, g, x in parts); y = np.zeros(n)
    for a, g, x in parts: i = int(a * R); y[i:i + len(x)] += g * x
    return y
def ring(x, s, cross=1.):                              # a loop: its run-on over its beginning
    n, c = int(s * R), int(cross * R)
    while len(x) < n + c: k = min(len(x) // 4, c); w = np.linspace(0, np.pi / 2, k); x = np.concatenate([x[:-k], x[-k:] * np.cos(w) + x[:k] * np.sin(w), x[k:]])
    y = x[:n].copy(); w = np.linspace(0, np.pi / 2, c); y[:c] = y[:c] * np.sin(w) + x[n:n + c] * np.cos(w); return y
def soft(x, f): return signal.sosfilt(signal.butter(2, f, 'low', fs=R, output='sos'), x)
wood = lambda k, p=1.: hit('KIMP', 'impactWood_light_00%d' % k, p); metal = lambda k, p=1.: hit('KIMP', 'impactMetal_light_00%d' % k, p); glass = lambda k, p=1.: hit('KIMP', 'impactGlass_light_00%d' % k, p)
rng = np.random.default_rng(1); u = lambda a, b: rng.uniform(a, b)
pin = lambda q='medium', p=1.: hit('KIMP', 'impactWood_%s_00%d' % (q, rng.integers(5)), p)
def many(n, s, f, lo=.3, hi=1.): return [(u(0, s), u(lo, hi), f()) for _ in range(n)]
def crowd(n, s, lo, hi):
    T = [('CRE1', q) for q in 'grunt_01 grunt_02 grunt_03 grunt_04 burp_01 burp_02 howl monster_03 monster_06 monster_07 ooh roar_02 troll_01 troll_02 hurt_05'.split()] + [('CRE2', q) for q in 'grunt_06 grunt_08 grunt_09 human_02 human_06 human_07 monster_08 monster_09 monster_12 roar_04 roar_05 roar_06'.split()]
    return many(n, s, lambda: rec(*T[rng.integers(len(T))], p=u(lo, hi)), .25, 1)
EMR = 'NazdyNate - EM Room Noise 1'; MON = 'NazdyNate - Computer Monitor 1'
buzz = lambda at, l: (at, 1, rec('EM', MON, 1 + at, 1 + at + l))
# name: (how loud: the peak in dB, or a loop's loudness), a loop?, what it is
S = dict(
    hockey_hum=(-21, 1, lambda: ring(lay((0, 1, rec('FANS', 'Large Fan', 8, 19)), (0, .8, rec('FANS', 'Air Vent', 5, 16))), 9, 1.5)), hockey_slide=(-24, 1, lambda: ring(rec('RETAIL', 'Smooth Texture 1'), 2.4, .4)),
    hockey_hit1=(-3, 0, lambda: wood(0, 1.25)), hockey_hit2=(-3, 0, lambda: wood(1, 1.36)), hockey_hit3=(-3, 0, lambda: wood(3, 1.15)), hockey_rail1=(-5, 0, lambda: wood(2, .92)), hockey_rail2=(-5, 0, lambda: wood(4, 1.)),
    hockey_drop=(-5, 0, lambda: lay((0, .8, wood(1)), (.07, .6, hit('RETAIL', 'Plastic Thump 7')), (.2, .8, rec('RETAIL', 'Rolling Bin of Plastic 3', .1, 1.6, 1.35)))), hockey_goal=(-5, 0, lambda: hit('SFX1', 'bell_02')),
    claw_motor=(-20, 1, lambda: ring(rec('LOOPS', 'machine_06'), 2., .4)), claw_drop=(-5, 0, lambda: lay((0, .6, rec('SMOL', 'Ratchet Muted 4', 0, 1.)), (.96, .9, hit('RETAIL', 'Plastic Clatter 1', .85)))),
    claw_shut=(-4, 0, lambda: lay((0, .8, hit('RETAIL', 'Metal Lid 6', 1.2, .35)), (.045, .7, metal(2, .8)))), claw_slip=(-5, 0, lambda: lay((0, .75, metal(3, 1.1)), (.3, .8, hit('RETAIL', 'Plastic Clatter 3', 1.1)))),
    claw_win=(-6, 0, lambda: lay((0, .8, hit('SFX1', 'bell_01')), (.3, .8, rec('RPG', 'item_coins_04')))),
    glass_clink1=(-7, 0, lambda: hit('SFX2', 'sfx100v2_glass_01', .93)), glass_clink2=(-7, 0, lambda: hit('SFX1', 'glass_02', 1.12)), glass_smash=(-5, 0, lambda: lay((0, .8, hit('SMASH', 'bfh1_glass_breaking_06')), (.16, .4, hit('SMASH', 'bfh1_glass_falling_02')))),
    glass_pick=(-12, 0, lambda: glass(3, 1.3)), glass_set=(-7, 0, lambda: hit('KIMP', 'impactGlass_medium_004', 1.1)), drink_gulp=(-8, 0, lambda: lay(*[(k * .44, 1 - k * .1, hit('WET', 'bubble_02', .85 - k * .06, .4)) for k in range(3)])),
    register_ching=(-5, 0, lambda: lay((0, .7, hit('SFX1', 'bell_01')), (.13, .55, rec('TOOL', 'Drawer Move', .85, 1.7)), (.36, .8, hit('TOOL', 'Close Drawer 2')), (.38, .5, rec('RPG', 'item_coins_04')))), register_key=(-8, 0, lambda: lay((0, .7, hit('KIMP', 'impactTin_medium_001')), (.1, .5, hit('SMOL', 'Click Button 1', 1, .12)))),
    ice=(-8, 0, lambda: lay(*[(a, g, glass(k, q)) for a, g, k, q in ((0, 1, 2, 1.45), (.07, .5, 0, 1.9), (.21, .8, 4, 1.6), (.33, .3, 3, 1.75), (.52, .75, 3, 1.38), (.66, .25, 2, 2.))])), pour=(-10, 0, lambda: rec('LOOPS', 'water_flowing', 0, 2.6)),
    stool_creak=(-9, 0, lambda: lay((0, .8, rec('SFX1', 'spring_05', p=.7)), (.12, .5, rec('TOOL', 'Metal Hinge 2', 0, .8, .5)))), fridge_hum=(-24, 1, lambda: ring(rec('FANS', 'Refridgerator', 10, 21), 8, 1.5)),
    lava_bloop=(-9, 0, lambda: hit('WET', 'bubble_01', .5)), leaf_rustle=(-10, 0, lambda: lay((0, .8, rec('RETAIL', 'Crinkle Plastic 3', .4, 1.2, .8)), (0, .5, rec('KRPG', 'cloth2')))), lamp_click=(-9, 0, lambda: lay((0, .8, hit('SFX1', 'switch_01')), (.09, .6, hit('SFX1', 'switch_02', 1.2)))),
    table_bang=(-4, 0, lambda: lay((0, .9, hit('KIMP', 'impactPunch_medium_001')), (0, .5, hit('KIMP', 'impactGlass_heavy_001', .9)))), switch_throw=(-4, 0, lambda: lay((0, .8, hit('RETAIL', 'Metal Lid 6', .75, .5)), (.05, .9, hit('KIMP', 'impactMetal_heavy_001', .8)))),
    pool_click1=(-9, 0, lambda: soft(wood(2, 2.1), 5000)), pool_click2=(-6, 0, lambda: wood(2, 2.3)), pool_click3=(-3, 0, lambda: wood(2, 2.4)), pool_break=(-2, 0, lambda: lay((0, 1, wood(2, 2.)), *[(abs(rng.normal(0, .16)), u(.2, .8), wood(int(rng.integers(5)), u(2., 2.5))) for _ in range(22)])),
    pool_rail=(-6, 0, lambda: soft(hit('KIMP', 'impactSoft_medium_001', 1.3), 1500)), pool_pocket=(-5, 0, lambda: lay((0, .8, hit('KRPG', 'dropLeather')), (.24, .7, hit('KIMP', 'impactWood_medium_003', .85)))), pool_return=(-8, 0, lambda: rec('RETAIL', 'Muted Rolling 2', 0, 2.)), pool_chalk=(-14, 0, lambda: rec('RETAIL', 'Smooth Texture 7', .3, 1.2, 1.3)),
    pool_strike=(-6, 0, lambda: lay((0, .8, wood(2, 1.9)), (.001, .4, wood(4, 1.1)))), pool_rack=(-5, 0, lambda: lay(*many(26, .45, lambda: wood(int(rng.integers(5)), u(1.9, 2.4)), .15, .7), (1.2, .5, hit('RPG', 'item_wood_02', .8)))),
    crowd_low=(-23, 1, lambda: ring(soft(lay(*crowd(150, 21, .42, .9)), 900), 20, 2)), crowd_stomp=(-19, 1, lambda: ring(lay(*[(b * .56 + abs(rng.normal(0, .02)), u(.3, 1), hit('KIMP', 'impactPlank_medium_00%d' % rng.integers(5), u(.6, 1.))) for b in range(12) for _ in range(9)]), 4.48, .3)), crowd_cheer=(-5, 0, lambda: lay(*crowd(46, 1.6, .7, 1.2))), crowd_groan=(-6, 0, lambda: lay((0, 1, rec('GHOST', 'qubodup-GhostMoan05', p=1.7)), *crowd(16, 1., .45, .7))),
    bell=(-4, 0, lambda: hit('KIMP', 'impactBell_heavy_001', 1.6)), arena_bell=(-4, 0, lambda: lay(*[(k * .34, 1, hit('KIMP', 'impactBell_heavy_001', 1.5)) for k in range(3)])), arena_gate=(-4, 0, lambda: lay((0, .8, hit('KIMP', 'impactMetal_heavy_001', .5)), *[(.12 + k * .083, u(.25, .5), hit('KIMP', 'impactMetal_medium_00%d' % (k % 5), .56)) for k in range(25)], (2.28, 1, hit('WM', 'metal_slam_01', .62)))),
    coin_drop=(-8, 0, lambda: rec('RPG', 'item_coins_01')), coin_sweep=(-7, 0, lambda: lay((0, .8, rec('RPG', 'item_coins_04')), (.5, .6, rec('RPG', 'item_coins_03')))), coins_pay=(-6, 0, lambda: lay(*[(k * .078, .5, hit('CASINO', 'chipsStack%d' % (1 + k % 6))) for k in range(11)], (.88, .9, rec('RPG', 'item_coins_04')), (.94, .6, rec('RPG', 'item_coins_02')))),
    room_tone=(-22, 1, lambda: ring(lay((0, 1, soft(rec('FANS', 'Furnace Fan', 5, 35), 500)), (0, .6, soft(rec('FANS', 'Outdoor AC Unit', 5, 35), 250))), 26, 3)), neon_buzz=(-25, 1, lambda: ring(rec('EM', EMR, 2, 10), 6, 1.5)),
    neon_flicker1=(-10, 0, lambda: lay(buzz(.02, .05), buzz(.13, .04), buzz(.24, .28), buzz(.66, .14))), neon_flicker2=(-10, 0, lambda: lay(buzz(.01, .03), buzz(.09, .03), buzz(.22, .23))), neon_flicker3=(-10, 0, lambda: lay(buzz(.05, .25), buzz(.62, .03), buzz(.95, .3))),
    drip1=(-9, 0, lambda: rec('DROPS', 'water_drops', .68, .95, .9)), drip2=(-9, 0, lambda: rec('DROPS', 'water_drops', 2.93, 3.2)), drip3=(-10, 0, lambda: rec('DROPS', 'water_drops', 7.63, 7.9, .82)),
    pipe_knock1=(-9, 0, lambda: lay(*[(a, g, hit('KIMP', 'impactMetal_heavy_00%d' % k, .6)) for a, g, k in ((0, 1, 0), (.31, .7, 1), (.58, .85, 2))])), pipe_knock2=(-9, 0, lambda: lay(*[(a, g, hit('KIMP', 'impactMetal_heavy_00%d' % k, .5)) for a, g, k in ((0, .6, 3), (.12, 1, 4), (.95, .45, 0))])),
    distant_roar1=(-8, 0, lambda: soft(rec('LION', '516829*', .6, 2.9, .72), 900)), distant_roar2=(-8, 0, lambda: soft(lay((0, .8, rec('GHOST', 'qubodup-GhostMoan04', .3, 3.6)), (.5, .8, rec('CRE2', 'roar_05', p=.4))), 900)),
    step_carpet1=(-8, 0, lambda: step(0, 1.)), step_carpet2=(-8, 0, lambda: step(1, .92)), step_carpet3=(-8, 0, lambda: step(2, 1.)), step_carpet4=(-8, 0, lambda: step(0, .84)),
    lane_roll=(-20, 1, lambda: ring(soft(rec('RETAIL', 'Muted Rolling 1', p=.6), 700), 3, .5)), lane_drop=(-4, 0, lambda: hit('KIMP', 'impactPlank_medium_002', .62)), lane_pin1=(-9, 0, lambda: pin('light', 1.3)), lane_pin2=(-6, 0, lambda: pin('medium', 1.35)), lane_pin3=(-4, 0, lambda: pin('heavy', 1.4)),
    lane_crash=(-3, 0, lambda: lay((0, .9, pin('heavy', 1.3)), (.012, .8, pin('heavy', 1.4)), *[(.02 + abs(rng.normal(0, .2)), u(.2, .7), pin(('medium', 'heavy')[rng.integers(2)], u(1.15, 1.5))) for _ in range(30)])), lane_gutter=(-7, 0, lambda: lay((0, .8, hit('KIMP', 'impactWood_heavy_003', .6)), (.08, .5, soft(rec('RETAIL', 'Muted Rolling 2', 0, 1.), 900)))),
    lane_pit=(-7, 0, lambda: hit('KIMP', 'impactSoft_heavy_001', .7)), lane_bar=(-12, 0, lambda: lay(*[(.06 + k * .06, u(.2, .4), metal(k % 5, .7)) for k in range(18)], (1.24, .9, wood(3, .55)))), lane_set=(-12, 0, lambda: lay(*many(9, .05, lambda: pin('light', u(.95, 1.1))))), lane_return=(-10, 0, lambda: lay((0, .8, soft(rec('RETAIL', 'Muted Rolling 1', 0, 1.9), 1200)), (1.8, .7, wood(4, .75)))),
    ski_roll=(-22, 1, lambda: ring(soft(rec('RETAIL', 'Muted Rolling 2'), 1800), 2, .4)), ski_ramp=(-9, 0, lambda: wood(1, .6)), ski_knock=(-9, 0, lambda: wood(3, .95)), ski_drop=(-8, 0, lambda: lay((0, .6, wood(2, 1.1)), (.05, .9, wood(0, .7)), (.16, .4, wood(3, .6)), (.44, .25, wood(1, .58)), (.7, .35, wood(4, .52)))),
    ski_balls=(-8, 0, lambda: lay((0, .6, metal(1, .7)), *[(.18 + k * .115, u(.45, .8), wood(int(rng.integers(5)), u(.8, 1.))) for k in range(10)])), ski_button=(-13, 0, lambda: hit('SMOL', 'Click Button 1', 1, .12)),
    poker_press=(-10, 0, lambda: hit('SMOL', 'Click Button 2', 1, .14)), poker_card=(-9, 0, lambda: hit('CASINO', 'cardPlace1')), poker_hold=(-10, 0, lambda: hit('SMOL', 'Click Button 3', 1, .14)), poker_free=(-9, 0, lambda: hit('CASINO', 'cardShuffle', 1, 1.2)), poker_tick=(-13, 0, lambda: hit('CASINO', 'chipsCollide1')), poker_pays=(-7, 0, lambda: rec('RPG', 'item_coins_04')),
    bath_tap=(-20, 1, lambda: ring(rec('FANS', 'Sink and Faucet', 6, 11), 3, 1.)), bath_flush=(-8, 0, lambda: rec('SFX1', 'toilet_01')), scramble=(-8, 0, lambda: rec('EM', 'NazdyNate - Computer Monitor 2', 1, 2.43)), fan_hum=(-24, 1, lambda: ring(rec('FANS', 'Small Fan', 3, 9), 4, 1.)))
def step(k, p): f = sorted(os.path.basename(q).split('.')[0] for q in glob.glob(os.path.join(A, PACK['KIMP'], 'footstep_carpet_*'))); return hit('KIMP', f[k % len(f)], p)
def main():
    global A, B, rng
    A, B = (os.path.abspath(p) for p in sys.argv[1:3]); only = sys.argv[3:]
    for n, (lv, loop, f) in S.items():
        if only and n not in only: continue
        rng = np.random.default_rng(zlib.crc32(n.encode())); x = f(); x = x - x.mean(); e = np.sqrt((x ** 2).mean())
        if e < 1e-4: raise SystemExit('silent: ' + n)
        x = x * 10 ** (lv / 20) / (e if loop else np.abs(x).max())
        if loop: x = x * min(1, .89 / np.abs(x).max())
        o = os.path.join(OUT, 'dress' if n == 'fan_hum' else 'room', n + '.ogg')
        subprocess.run(['ffmpeg', '-v', 'error', '-y', '-f', 'f32le', '-ar', str(R), '-ac', '1', '-i', '-', '-map_metadata', '-1', '-fflags', '+bitexact', '-c:a', 'libvorbis', '-q:a', '4', o], input=x.astype('<f4').tobytes(), check=True); print('%s %.2f s%s' % (n, len(x) / R, ' loop' if loop else ''))
    for q in glob.glob(OUT + '/room/*.ogg') + glob.glob(OUT + '/dress/*.ogg'):
        if os.path.basename(q)[:-4] not in S: os.remove(q); print('gone:', q)
if __name__ == '__main__': main()
