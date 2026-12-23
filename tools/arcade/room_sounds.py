#!/usr/bin/env python3
"""room_sounds.py -- every sound of the break room (ArcadeSystems/sounds/rsqas/room/*.ogg).

Owner, 2026-12-23 01:07: "source some low hum air hockeyt sounds, we need to think ambience for our break room."
        2026-12-23 00:30: "they've been in a dirty pocket dimension arcade for untold time" -- so nothing here is clean: motors slip,
        speakers are blown, tubes tick, and all of it stands in one concrete room (room() below).

Free recordings where there are any, cut, repitched and layered; the rest is made here. Every recording is CC0. They are NOT in this repo:
  A  https://github.com/Robj1925/free-sfx-library  (commit 813cc8a)  its LICENSE-NOTES.md and licenses/ carry each pack's own notice
  B  https://github.com/EternityForest/free-sfx    (commit 73c6ab9)  LICENSE is CC0 1.0
What is used, by whom:
  FANS    A  "Fans and Drones" (2021)               Ben Burnes, abstractionmusic.com      CC0 (pack _README.txt)
  RETAIL  A  "Retail Therapy Sample Pack"           Ben Burnes                            CC0 (pack _README.txt)
  SMOL    A  "Smol Mechanisms" (2021)               Ben Burnes                            CC0 (pack _README.txt)
  TOOL    A  "Toolbox Rummaging" (2021)             Ben Burnes                            CC0 (pack _README.txt)
  EM      A  "Electromagnetic Sounds"               NazdyNate, for Ben Burnes             CC0 (pack _README.txt)
  KIMP    A  "Impact Sounds"                        Kenney, kenney.nl                     CC0 (License.txt)
  CASINO KRPG  A  "Casino Audio", "RPG Audio"      Kenney                                CC0 (License.txt)
  DROPS   A  "A few ambient sounds": water_drops    garsipal (Red Eclipse)                CC0 (read.txt)
  SFX1 SFX2 LOOPS CRE1 CRE2 RPG WET SMASH WM        rubberduck, opengameart.org           CC0 (the packs' own titles; both collections CC0)
  GHOST   B  "Ghost Monster Voice"                  qubodup, opengameart.org              CC0
  LION    B  freesound 516829 "lion growl"          MATRIXXX_                             CC0
Made here from nothing: hockey_goal, claw_win, claw_attract, arcade_far (all tunes are original), and parts of most others.

  python3 tools/arcade/room_sounds.py <A's folder> <B's folder> [name ...]
"""
import glob, os, subprocess, sys, zlib
import numpy as np
from scipy import signal

R = 44100
HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.normpath(os.path.join(HERE, '../../ArcadeSystems/sounds/rsqas/room'))
A = B = ''
rng = np.random.default_rng(1)
LAV = 'sounds/lavender-cc0-sounds/'
PACK = dict(FANS=LAV + 'bb - Fans*', RETAIL=LAV + 'BB_Retail*', SMOL=LAV + 'bb - Smol*', TOOL=LAV + 'bb - Toolbox*', EM=LAV + '*Electromag*',
            KIMP=LAV + 'kenney_impactsounds/Audio', DROPS='sounds/redeclipse-ambience', SFX1=LAV + '100-CC0-SFX', SFX2=LAV + '100-cc0-sfx-2',
            LOOPS=LAV + '30-cc0-sfx-loops', CRE1=LAV + '80-CC0-creature-SFX', CRE2=LAV + '80-CC0-creature-sfx-2', RPG=LAV + '80-CC0-RPG-SFX',
            WET=LAV + '40-cc0-water-splash-slime-sfx', GHOST='@qubodup/Ghost Moans', LION='@Freesound/Animals', SMASH='@rubberduck/BreakingFalling',
            WM=LAV + '100-CC0-wood-metal-SFX', CASINO=LAV + 'kenney_casinoaudio/Audio', KRPG=LAV + 'kenney_rpgaudio/Audio')


# ---- tools
CUT = {}
def rec(pack, name, a=0.0, b=None, pitch=1.0):
    """a recording from a to b seconds, played `pitch` times as fast, no louder than 1"""
    d = PACK[pack]
    f = sorted(glob.glob(os.path.join(B if d[0] == '@' else A, d.lstrip('@'), name + '.*')))
    if not f: raise SystemExit(f'no {pack}/{name}')
    if f[0] not in CUT: CUT[f[0]] = subprocess.run(['ffmpeg', '-v', 'error', '-nostdin', '-i', f[0], '-ac', '1', '-ar', str(R), '-f', 'f32le', '-'], capture_output=True, check=True).stdout
    x = np.frombuffer(CUT[f[0]], '<f4').astype(float)[int(a * R):None if b is None else int(b * R)]
    x = x - x.mean()
    if pitch != 1.0: x = np.interp(np.arange(0, len(x) - 1, pitch), np.arange(len(x)), lp(x, min(20000, 20000 / pitch)) if pitch > 1 else x)
    if b is not None: k = min(len(x), int(.004 * R)); x = x.copy(); x[-k:] *= np.linspace(1, 0, k)
    return x / (np.abs(x).max() + 1e-9)


def onset(x, lead=0.002, at=0.04):                      # cut the silence before it
    i = np.argmax(np.abs(x) > at * np.abs(x).max())
    return x[max(0, i - int(lead * R)):]


def sos(x, kind, f, n, ring):
    s = signal.butter(n, f, kind, fs=R, output='sos')
    if not ring: return signal.sosfilt(s, x)
    p = min(len(x), R)                                  # a loop: filter it with its own end before it
    return signal.sosfilt(s, np.concatenate([x[-p:], x]))[p:]
def lp(x, f, n=2, ring=False): return sos(x, 'low', min(f, 21000), n, ring)
def hp(x, f, n=2, ring=False): return sos(x, 'high', f, n, ring)
def bp(x, a, b, n=2, ring=False): return sos(x, 'band', [a, b], n, ring)


def T(s): return np.arange(int(round(s * R))) / R
def noise(s): return rng.standard_normal(int(round(s * R)))
def rms(x): return np.sqrt((x ** 2).mean())
def unit(x, r=0.1): return x * (r / (rms(x) + 1e-12))
def peak(x, p=1.0): return x * (p / (np.abs(x).max() + 1e-12))
def sat(x, d=2.0): return np.tanh(x * d) / np.tanh(d)
def fade(x, a=0.002, b=0.02):
    x = x.copy(); i, o = max(1, int(a * R)), max(1, int(b * R))
    x[:i] *= np.linspace(0, 1, i); x[-o:] *= np.linspace(1, 0, o) ** 2
    return x


def mix(s, *parts):                                    # (seconds in, gain, sound)
    y = np.zeros(int(round(s * R)))
    for at, g, x in parts:
        i = int(at * R); n = min(len(x), len(y) - i)
        if n > 0: y[i:i + n] += g * x[:n]
    k = min(len(y), int(.006 * R)); y[-k:] *= np.linspace(1, 0, k)                     # (what runs over the end is not cut with a click)
    return y


def ringed(x, s, cross=1.0):
    """a stretch of a steady recording made into a loop of s seconds: its run-on is laid over its beginning"""
    n, c = int(round(s * R)), int(cross * R)
    while len(x) < n + c:                               # too short: laid end to end over itself
        k = min(len(x) // 4, c); w = np.linspace(0, np.pi / 2, k)
        x = np.concatenate([x[:-k], x[-k:] * np.cos(w) + x[:k] * np.sin(w), x[k:]])
    y = x[:n].copy(); w = np.linspace(0, np.pi / 2, c)
    y[:c] = y[:c] * np.sin(w) + x[n:n + c] * np.cos(w)
    return y


def ringnoise(s, a, b, tilt=0.0):                       # noise that has no seam: made in the spectrum
    n = int(round(s * R)); f = np.fft.rfftfreq(n, 1 / R)
    g = 1 / np.sqrt(1 + (a / np.maximum(f, 1)) ** 6) / np.sqrt(1 + (f / b) ** 6) * np.maximum(f, 20) ** (tilt / 6.02)
    return unit(np.fft.irfft(g * np.exp(2j * np.pi * rng.random(len(f))), n))


def slow(s, k, lo, hi):                                 # a wandering level between lo and hi that comes round again; k turns at most
    t = T(s) / s; y = sum(rng.random() * np.sin(2 * np.pi * (i * t + rng.random())) for i in range(1, k + 1))
    return lo + (hi - lo) * (y - y.min()) / (np.ptp(y) + 1e-9)


def onring(s, *parts):                                  # as mix, but what runs over the end goes on at the beginning
    n = int(round(s * R)); y = np.zeros(n)
    for at, g, x in parts: np.add.at(y, (np.arange(len(x)) + int(at * R)) % n, g * x)
    return y


def space(t60=1.1, dark=2500, pre=0.012):               # the concrete room, or a longer and darker one behind it
    st = np.random.default_rng(7).standard_normal(int(t60 * 1.2 * R)); t = np.arange(len(st)) / R
    h = lp(st, dark) * 10 ** (-3 * t / t60) + 0.8 * lp(st, 400) * 10 ** (-3 * t / (t60 * 1.3))
    h[:int(pre * R)] = 0
    for d in (0.007, 0.0113, 0.0171, 0.0233): h[int(d * R)] += 6 * rng.choice([-1, 1]) * (1 - d * 20)
    return h / np.sqrt((h ** 2).sum())
def room(x, wet=0.25, t60=1.1, dark=2500, tail=None):
    h = space(t60, dark); y = signal.fftconvolve(x, h); n = len(x) + int((t60 * 0.8 if tail is None else tail) * R)
    y = np.resize(y, n) if len(y) >= n else np.pad(y, (0, n - len(y)))
    y[:len(x)] = y[:len(x)] * wet + x * (1 - wet * 0.5); y[len(x):] *= wet
    return fade(y, 0.0005, 0.15)
def ringroom(x, wet=0.5, t60=1.6, dark=1500):
    n = len(x); h = space(t60, dark); H = np.zeros(n); np.add.at(H, np.arange(len(h)) % n, h)
    return x * (1 - wet) + wet * np.fft.irfft(np.fft.rfft(x) * np.fft.rfft(H), n)


def ping(s, modes):                                     # a struck thing: (Hz, seconds to die, how loud)
    t = T(s); return sum(g * np.sin(2 * np.pi * f * t + rng.random() * 0.6) * np.exp(-6.9 * t / d) for f, d, g in modes)
def square(f, s, duty=0.5, wob=0.0):
    t = T(s); f = np.broadcast_to(f, t.shape) * (1 + wob * np.sin(2 * np.pi * 5.3 * t)); ph = np.cumsum(f) / R % 1
    return np.where(ph < duty, 1.0, -1.0) - (2 * duty - 1)
def speaker(x, a=380, b=3600, d=2.5, ring=False):       # a small, blown arcade speaker: a hollow bump, paper rasp
    y = bp(x, a, b, 2, ring); y = sat(y / (np.abs(y).max() + 1e-9), d)
    return y + 0.7 * bp(y, 900, 1300, 1, ring)
def hz(n): return 440 * 2 ** ((n - 69) / 12)
def tune(notes, beat, duty=0.5, cut=0.86, wob=0.003, detune=1.0):
    """(midi note or None, beats) one after another, on a square wave that dies away a little on each"""
    out = []
    for n, b in notes:
        s = b * beat
        if n is None: out.append(np.zeros(int(s * R))); continue
        x = square(hz(n) * detune, s, duty, wob); t = T(s)
        out.append(x[:len(t)] * np.exp(-2.2 * t / max(s, 0.12)) * (t < s * cut) * np.minimum(1, t / 0.002))
    return np.concatenate(out)


MADE = {}
def sound(level=-6.0, loop=False, q=4):                 # level: the peak in dB, or a loop's loudness (RMS)
    def deco(f): MADE[f.__name__] = (f, level, loop, q); return f
    return deco


# ---- 1. AIR HOCKEY
@sound(-21, True, 5)
def hockey_hum():       # the big blower under the table: a tired motor, its slip, the air through thousands of holes, a loose panel
    s = 9.0; t = T(s); w = 2 * np.pi
    big = unit(lp(ringed(rec('FANS', 'Large Fan', 8, 20), s, 2), 260, 2, True))
    vent = unit(bp(ringed(rec('FANS', 'Air Vent', 5, 17), s, 2), 70, 900, 2, True))
    slip = 0.22 * np.sin(w * t * 2 / s) + 0.12 * np.sin(w * t * 5 / s)                  # (whole turns in the loop: no seam)
    mot = sum(g * np.sin(w * f * t + k * slip + p) for k, (f, g, p) in enumerate([(58, .75, 0), (174, .50, 2), (116, .90, 1), (232, .24, .4), (348, .12, 1.7)], 1))
    mot += 0.55 * np.sin(w * 59 * t + 1.1) + 0.25 * np.sin(w * 120 * t) + 0.12 * np.sin(w * 240 * t + 1)      # 58 beats on 59; the mains
    mot *= 1 + 0.10 * np.sin(w * t * 29)                                               # one blade is bent
    n = int(round(s * R)); f = np.fft.rfftfreq(n, 1 / R)                               # the holes: many thin whistles, none of them a note
    g = np.exp(-((np.log(np.maximum(f, 1)) - np.log(3300)) / 0.75) ** 2)
    for _ in range(140): c = rng.uniform(1500, 9000); g *= 1 + rng.uniform(0.3, 1.6) * np.exp(-((f - c) / rng.uniform(15, 60)) ** 2)
    air = unit(np.fft.irfft(g * np.exp(2j * np.pi * rng.random(len(f))), n)) * slow(s, 9, 0.8, 1.1)
    rat = np.zeros(n); tick = bp(noise(0.03), 700, 2600) * np.exp(-T(0.03) * 220)       # the panel, only while the motor leans on it
    lean = slow(s, 4, -0.7, 1.0)
    for k in range(int(s * 29)):
        i = int((k / 29 + rng.normal(0, 0.0012)) * R) % n; a = max(0, lean[i]) * rng.uniform(0.3, 1)
        rat[(np.arange(len(tick)) + i) % n] += a * tick
    return 1.0 * unit(mot) + 0.55 * big + 0.6 * vent + 0.34 * air + 0.16 * unit(rat)


@sound(-24, True)
def hockey_slide():     # the puck on its air: thin, a little gritty
    s = 2.4
    grit = unit(hp(ringed(rec('RETAIL', 'Smooth Texture 1'), s, 0.5), 900, 2, True))
    return ringnoise(s, 1800, 5200, -2) * slow(s, 5, 0.75, 1) + 0.45 * ringnoise(s, 240, 520, -3) + 0.4 * grit


def clack(hard, p=1.0, metal=0.0):
    s = 0.22
    modes = [(1130 * p, .10, .8), (1790 * p, .085, .9), (2670 * p, .06, .6), (4210 * p, .035, .4), (640 * p, .09, .35)]
    x = ping(s, modes) + 1.4 * noise(s) * np.exp(-T(s) * 1500)
    tock = onset(rec('KIMP', 'impactWood_light_00%d' % hard, pitch=1.25 * p)); thump = ping(s, [(172 * p, .11, 1), (261 * p, .07, .5)])
    y = mix(s, (0, .75, peak(x)), (0, .7, peak(hp(tock, 600, 4))), (0.001, .13, thump))
    if metal: y += mix(s, (0.001, metal, peak(onset(rec('KIMP', 'impactMetal_light_00%d' % hard, pitch=0.62)))))
    return sat(y, 1.3)
@sound(-3)
def hockey_hit1(): return room(clack(0, 1.0), 0.14, 0.7, tail=0.35)
@sound(-3)
def hockey_hit2(): return room(clack(1, 1.09), 0.14, 0.7, tail=0.35)
@sound(-3)
def hockey_hit3(): return room(clack(3, 0.92), 0.14, 0.7, tail=0.35)
@sound(-5)
def hockey_rail1(): return room(lp(clack(2, 0.74, 0.35), 5200), 0.16, 0.7, tail=0.35)
@sound(-5)
def hockey_rail2(): return room(lp(clack(4, 0.80, 0.30), 4600), 0.16, 0.7, tail=0.35)


@sound(-5)
def hockey_drop():      # into the slot, down the chute, back along the tray, against the stop
    roll = rec('RETAIL', 'Rolling Bin of Plastic 3', 0.1, 1.6, 1.35); r = len(roll) / R
    roll = hp(roll, 90) * np.interp(T(r)[:len(roll)], [0, .1, r * .6, r], [0, .7, 1, .25])
    y = mix(2.0, (0, .8, clack(1, .8)), (0.07, .6, peak(onset(rec('RETAIL', 'Plastic Thump 7')))), (0.19, .45, clack(3, .62)),
            (0.26, .85, peak(roll)), (1.36, .85, clack(2, .7)), (1.47, .35, clack(0, .74)), (1.55, .16, clack(4, .77)))
    return room(lp(y, 6500), 0.2, 0.8, tail=0.3)


@sound(-5)
def hockey_goal():      # the buzzer: a relay and a horn that were never good
    s = 0.95; t = T(s); f = 119 * (1 - 0.03 * np.exp(-t * 14)) * (1 + 0.006 * lp(noise(s), 30) * 8)
    ph = np.cumsum(f) / R; x = np.where(ph % 1 < 0.34, 1.0, -0.6) + 0.5 * np.where((ph * 1.498) % 1 < 0.5, 1, -1)
    x = x * (1 + 0.25 * np.sign(np.sin(2 * np.pi * 59.5 * t))) + 0.15 * noise(s)
    x = speaker(x * np.minimum(1, t / 0.012), 300, 3200, 3.0) * np.interp(t, [0, .02, .86, .95], [.6, 1, .95, 0])
    return room(mix(s + .03, (0, 1, x), (0, .6, clack(0, .5)), (s - .02, .3, clack(1, .5))), 0.28, 1.2, tail=0.9)


# ---- 2. LUCKY CLAW
@sound(-20, True)
def claw_motor():       # a small geared motor, dry, with one bad tooth
    s = 2.0; t = T(s); w = 2 * np.pi; m = 0.25 * np.sin(w * t * 3) + 0.4 * np.sin(w * t * 1)
    whine = sum(g * np.sin(w * f * t + k * m) for k, (f, g) in enumerate([(205, .7), (410, 1), (615, .45), (820, .4), (1230, .3), (2050, .16), (2870, .08)], 1))
    whine *= 1 + 0.22 * np.sin(w * 34 * t) + 0.12 * np.sin(w * 68 * t)
    tooth = bp(noise(.012), 1500, 6000) * np.exp(-T(.012) * 500)
    teeth = onring(s, *[(k / 34, (1.7 if k % 17 == 3 else rng.uniform(.5, .8)), tooth) for k in range(68)])
    real = unit(bp(ringed(rec('LOOPS', 'machine_06'), s, .5), 150, 4000, 2, True))
    y = unit(whine) + 0.4 * unit(teeth) + 0.7 * real + 0.18 * ringnoise(s, 900, 6000, -3)
    return y + 0.4 * bp(y, 420, 700, 1, True)
@sound(-5)
def claw_drop():        # the cable pays out, the claw goes into the balls
    s = 1.0; t = T(s); f = np.interp(t, [0, .08, s], [240, 560, 430]); ph = np.cumsum(f) / R
    wh = speaker(signal.sawtooth(2 * np.pi * ph) + .4 * signal.sawtooth(2 * np.pi * ph * 2.01), 300, 3000, 1.5) * np.interp(t, [0, .05, .93, 1], [0, 1, .8, 0])
    rat = hp(onset(rec('SMOL', 'Ratchet Muted 4', 0, 1.0)), 500)
    return room(mix(1.65, (0, .30, peak(wh)), (0.02, .55, rat), (0.96, .85, peak(onset(rec('RETAIL', 'Plastic Clatter 1', pitch=.85)))),
                    (0.99, .75, peak(rec('RETAIL', 'Rolling Bin of Plastic 1', 1.3, 2.0, 1.1))), (0.96, .6, ping(.2, [(120, .12, 1)]))), 0.18, 0.8, tail=0.3)
@sound(-4)
def claw_shut():
    return room(mix(.55, (0, .8, peak(onset(rec('RETAIL', 'Metal Lid 6', pitch=1.2)))[:int(.35 * R)]), (0.045, .7, peak(onset(rec('KIMP', 'impactMetal_light_002', pitch=.8)))),
                    (0, .6, peak(onset(rec('SMOL', 'Spring Loaded Plastic 3', .28)))), (0.11, .35, peak(onset(rec('KIMP', 'impactMetal_light_004', pitch=.9))))), 0.2, 0.8, tail=0.4)
@sound(-5)
def claw_slip():        # a prong lets go, and it is back among the others
    sc = hp(rec('RETAIL', 'Smooth Texture 7', .5, 1.0, .9), 500)
    return room(mix(1.2, (0, .5, fade(peak(sc), .02, .1)), (0.13, .75, peak(onset(rec('KIMP', 'impactMetal_light_003', pitch=1.1)))), (0.42, .8, peak(onset(rec('RETAIL', 'Plastic Clatter 3', 1.1)))),
                    (0.52, .6, peak(rec('RETAIL', 'Rolling Bin of Plastic 3', 1.2, 1.9, 1.2)))), 0.2, 0.8, tail=0.3)
@sound(-6)
def claw_win():         # C minor climbing out into C major: original
    b = 0.075
    up = [(60, 1), (63, 1), (67, 1), (72, 1), (70, 1), (74, 1), (77, 1), (82, 1), (79, 2), (None, 1), (79, 1), (84, 6)]
    lo = [(48, 2), (55, 2), (46, 2), (53, 2), (55, 2), (None, 1), (55, 1), (52, 1), (55, 1), (60, 1), (52, 1), (55, 1), (60, 1)]
    x = tune(up, b, .25, 1.0, .004) ; y = tune(lo, b, .5, .9, .002, 1.004); n = max(len(x), len(y))
    x = np.resize(np.pad(x, (0, n)), n) + .6 * np.resize(np.pad(y, (0, n)), n)
    coins = hp(rec('RPG', 'item_coins_04', pitch=.8), 900)
    return room(mix(n / R + .6, (0, 1, peak(speaker(x, 300, 5200, 1.8))), (.55, .35, coins), (.95, .3, coins)), 0.2, 1.0, tail=0.6)
@sound(-8)
def claw_attract():     # what it plays to an empty room: a merry-go-round that has gone round too long. Original
    b = 0.155
    a = [(74, 1), (77, 1), (81, 1), (80, 1), (77, 1), (74, 1), (73, 1), (76, 1), (79, 1), (77, 2), (None, 1),
         (74, 1), (77, 1), (82, 1), (81, 1), (79, 1), (76, 1), (73, 2), (69, 1), (74, 3)]
    o = []
    for r, c in ((50, 53), (50, 53), (49, 52), (50, 57), (46, 53), (45, 52), (45, 49), (50, 50)): o += [(r, 1), (c + 12, 1), (c + 12, 1)]
    x, y = tune(a, b, .125, .8, .006), tune(o, b, .5, .45, .003, .994); n = len(y)
    y = .55 * y + np.pad(x, (0, max(0, n - len(x))))[:n]
    t = np.arange(n) / R; drag = 1 - .012 * (1 - np.cos(2 * np.pi * .41 * t)) - .05 * np.clip((t - n / R + .8) / .8, 0, 1) ** 2      # its clock sags
    y = np.interp(np.clip(np.cumsum(drag) - 1, 0, n - 1), np.arange(n), y)
    y = speaker(y, 520, 3400, 3.2) + .02 * bp(noise(n / R)[:n], 1000, 4000)
    return room(fade(y, .002, .1), 0.3, 1.0, tail=0.7)


# ---- 3. THE BAR
@sound(-7)
def glass_clink1(): return room(mix(.6, (0, 1, onset(rec('SFX2', 'sfx100v2_glass_01', pitch=.93))), (0.012, .4, onset(rec('KIMP', 'impactGlass_light_001', pitch=1.6)))), 0.2, 0.9, tail=.4)
@sound(-7)
def glass_clink2(): return room(mix(.6, (0, 1, onset(rec('SFX1', 'glass_02', pitch=1.12))), (0.05, .25, onset(rec('SFX2', 'sfx100v2_glass_01', pitch=1.21)))), 0.2, 0.9, tail=.4)
@sound(-5)
def glass_smash():      # (the bar asks for it: a glass let go of in the air)
    return room(mix(1.3, (0, .7, peak(onset(rec('SMASH', 'bfh1_glass_breaking_06', pitch=.9)))), (0, .5, peak(onset(rec('KIMP', 'impactGlass_heavy_003')))), (.16, .4, peak(onset(rec('SMASH', 'bfh1_glass_falling_02'))))), .22, .9, tail=.4)
@sound(-12)
def glass_pick():       # its foot leaves the wood
    return room(mix(.5, (0, .35, fade(peak(hp(rec('RETAIL', 'Smooth Texture 8', .6, .85), 700)), .02, .08)), (.10, .8, onset(rec('KIMP', 'impactGlass_light_003', pitch=1.3)))), .15, .7, tail=.25)
@sound(-7)
def glass_set():        # down on wet wood
    return room(mix(.45, (0, .8, onset(rec('KIMP', 'impactGlass_medium_004', pitch=1.1))), (0, .35, hp(onset(rec('KIMP', 'impactPlank_medium_000', pitch=1.3)), 140)), (.004, .5, onset(rec('SFX2', 'sfx100v2_glass_01', pitch=.72))[:int(.12 * R)]), (.055, .25, onset(rec('KIMP', 'impactGlass_light_000')))), .16, .7, tail=.3)
@sound(-8)
def drink_gulp():
    def g(n, p):        # the throat shuts (a soft knock), and what went by it rises after
        t = T(.24); f = (250 + 330 * np.exp(-((t - .05) / .045) ** 2) + 420 * t) * p; v = np.sin(2 * np.pi * np.cumsum(f) / R) * np.sin(np.pi * np.minimum(1, t / .24) ** .6) ** 2
        wet = peak(lp(onset(rec('WET', 'bubble_0%d' % n, pitch=.85 * p)), 1500))
        return peak(mix(.42, (0, .55, ping(.12, [(145 * p, .09, 1), (310 * p, .05, .5)])), (.03, .6, v), (.02, .8, wet), (.03, .10, bp(noise(.2), 500, 1600) * np.exp(-T(.2) * 18))))
    return room(mix(1.75, (0, .7, g(2, 1.0)), (.44, .9, g(2, .90)), (.86, .75, g(2, .82)), (1.30, .28, peak(hp(rec('CRE2', 'breath_02', pitch=.8), 300)))), .1, .6, tail=.2)
@sound(-5)
def register_ching():   # the bell, the drawer against its stop, the coins in it
    bell = ping(1.5, [(2093, 1.3, 1), (2110, 1.1, .5), (4312, .7, .55), (5870, .45, .4), (8120, .25, .25)])
    y = mix(1.7, (0, .5, clack(1, .7)), (.05, .55, bell), (.05, .35, onset(rec('SFX1', 'bell_01', pitch=.55))), (.13, .55, peak(onset(rec('TOOL', 'Drawer Move', .85, 1.7)))),
            (.34, .8, peak(onset(rec('TOOL', 'Close Drawer 2')))), (.36, .5, rec('RPG', 'item_coins_04', pitch=.85)), (.36, .5, ping(.2, [(110, .14, 1)])))
    return room(lp(y, 9500), .18, .9, tail=.3)
@sound(-8)
def register_key():     # a long key, its lever
    return room(mix(.4, (0, .7, clack(2, .85)), (.015, .5, onset(rec('KIMP', 'impactTin_medium_001'))), (.11, .5, peak(onset(rec('SMOL', 'Click Button 1')))[:int(.12 * R)])), .15, .7, tail=.25)
@sound(-8)
def ice():              # three lumps into a glass
    p = [(0, 1, 2, 1.45), (.07, .5, 0, 1.9), (.21, .8, 4, 1.6), (.25, .4, 1, 2.1), (.33, .3, 3, 1.75), (.52, .75, 3, 1.38), (.57, .45, 0, 1.85), (.66, .25, 2, 2.0), (.74, .15, 1, 1.7)]
    y = mix(1.0, *[(a, g, onset(rec('KIMP', 'impactGlass_light_00%d' % k, pitch=q))) for a, g, k, q in p])
    return room(y + mix(1.0, *[(a, .5 * g, ping(.3, [(3350 * q / 1.5, .16, 1), (5480 * q / 1.5, .1, .5)])) for a, g, k, q in p[::3]]), .15, .8, tail=.35)
@sound(-10)
def pour():             # the note climbs as the glass fills
    s = 2.6; t = T(s); w = ringed(rec('SFX2', 'sfx100v2_loop_water_02'), s, .6); w2 = ringed(rec('LOOPS', 'water_flowing'), s, .3); y = np.zeros(len(t))
    H = 512; win = np.hanning(H * 2); src = unit(hp(w, 150)) + .5 * unit(w2)
    for i in range(0, len(t) - H * 2, H):              # a resonance that moves
        f0 = 480 * (3.1 ** (i / len(t))); g = src[i:i + H * 2] * win; F = np.fft.rfft(g); fr = np.fft.rfftfreq(H * 2, 1 / R)
        y[i:i + H * 2] += np.fft.irfft(F * (.35 + 2.6 * np.exp(-((fr - f0) / (f0 * .22)) ** 2) + 1.1 * np.exp(-((fr - 2.7 * f0) / (f0 * .4)) ** 2)))
    blub = [(rng.uniform(.1, 2.2), rng.uniform(.1, .35), ping(.06, [(rng.uniform(500, 1400), .04, 1)])) for _ in range(34)]
    y = unit(y) * np.interp(t, [0, .12, 2.2, 2.45, 2.6], [0, 1, .85, .15, 0])
    return room(y + .35 * mix(s, *blub), .1, .6, tail=.3)
@sound(-9)
def stool_creak():
    return room(mix(1.5, (0, .8, rec('SFX1', 'spring_05', pitch=.7)), (.12, .5, peak(rec('TOOL', 'Metal Hinge 2', 0, .8, .42))), (.62, .45, rec('SFX1', 'spring_02', pitch=.55))), .15, .7, tail=.3)
@sound(-24, True)
def fridge_hum():       # its compressor, and the shelf that answers
    s = 8.0; t = T(s); w = 2 * np.pi
    y = unit(lp(ringed(rec('FANS', 'Refridgerator', 10, 22), s, 2), 1400, 2, True)) + .5 * unit(lp(ringed(rec('FANS', 'Dehumidifier', 10, 22), s, 2), 300, 2, True))
    hum = np.sin(w * 60 * t) * .4 + np.sin(w * 120 * t + .4) + .4 * np.sin(w * 240 * t) + .2 * np.sin(w * 360 * t + 1) + .3 * np.sin(w * 119.5 * t)
    buzz = bp(np.sign(np.sin(w * 60 * t)) * ringnoise(s, 300, 4000), 900, 2400, 2, True) * np.maximum(0, slow(s, 3, -.8, 1))
    return y + .6 * unit(hum) + .10 * unit(buzz)


# ---- 4. THE ARENA. They are not people
THINGS = [('CRE1', n) for n in ('grunt_01 grunt_02 grunt_03 grunt_04 burp_01 burp_02 howl monster_03 monster_06 monster_07 misc_04 misc_09 ooh roar_02 troll_01 troll_02 weird_02 weird_05 hurt_05'.split())] + \
         [('CRE2', n) for n in ('grunt_06 grunt_08 grunt_09 human_02 human_06 human_07 misc_11 monster_08 monster_09 monster_12 monster_15 monster_20 roar_04 roar_05 roar_06 snore_02 weird_07'.split())]
def babble(s, many, lo, hi, dark, ring=True):
    p = []
    for _ in range(many):
        k, n = THINGS[rng.integers(len(THINGS))]; x = fade(rec(k, n, pitch=rng.uniform(lo, hi)), .03, .08)
        p.append((rng.uniform(0, s), rng.uniform(.25, 1), unit(x, .1)))
    y = onring(s, *p) if ring else mix(s, *p)
    return lp(y, dark, 2, ring)
@sound(-23, True)
def crowd_low():        # a murmur of... things: ten rows of them, wide, going up into the dark, and a pane of glass between
    s = 20.0; talk = np.zeros(int(s * R)); t = T(s)
    for _ in range(44):                                 # throats: a low buzz through a mouth that moves, in and out of speech
        f = rng.uniform(46, 112); k = int(round(f * s)); ph = 2 * np.pi * k / s * t + slow(s, 40, -3, 3)
        v = signal.sawtooth(ph) + .4 * ringnoise(s, 200, 2000) * 8; a, b = rng.uniform(260, 440), rng.uniform(600, 1200)
        syl = np.maximum(0, slow(s, int(s * 3.2), -1.2, 1)) * np.maximum(0, slow(s, 7, -.5, 1))
        talk += rng.uniform(.4, 1) * syl * (bp(v, a * .8, a * 1.25, 1, True) + .6 * bp(v, b * .85, b * 1.2, 1, True))
    near = unit(babble(s, 60, .42, .8, 900)); far = unit(ringroom(babble(s, 26, .6, 1.1, 2200), .92, 3.4, 1300))       # some shout, from high up at the back
    y = ringroom(unit(lp(talk, 1000, 2, True)) + .8 * near, .62, 2.6, 1100) + .55 * far
    return unit(lp(y, 850, 2, True)) + .35 * unit(bp(y, 150, 330, 1, True))          # the pane: dull, and it hums a little with them
@sound(-19, True)
def crowd_stomp():      # feet on the benches, in time, more or less
    b = .56; s = 8 * b; p = []
    for i in range(8):
        for _ in range(30):
            k = rng.integers(5); x = rec('KIMP', ('impactPlank_medium_00%d' if rng.random() < .6 else 'impactSoft_heavy_00%d') % k, pitch=rng.uniform(.6, 1.05))
            p.append(((i * b + rng.normal(0, .013 + .005 * (i % 2))) % s, rng.uniform(.2, 1) * (1 if i % 2 == 0 else .72), x))
    y = onring(s, *p); rat = unit(bp(ringed(rec('RETAIL', 'Rattling Cheap Wood 1'), s, .5), 200, 1800, 2, True)) * (.3 + (np.cos(np.pi * T(s) / b) ** 2) ** 3)
    y = ringroom(unit(lp(y, 1700, 2, True)) + .16 * rat, .24, 1.5, 900); return sat(y / np.abs(y).max(), 1.2)
def shout(s, many, lo, hi, dark, env):
    p = []
    for _ in range(many):
        k, n = THINGS[rng.integers(len(THINGS))]; x = fade(rec(k, n, pitch=rng.uniform(lo, hi)), .02, .1); a = rng.choice(env)
        p.append((max(0, rng.normal(a, .16)), rng.uniform(.3, 1), unit(x, .1)))
    return lp(mix(s, *p), dark)
@sound(-5)
def crowd_cheer():
    y = shout(2.6, 95, .6, 1.1, 5200, [.15, .3, .45, .7, .9, 1.2, 1.6]); st = [(i * .19 + rng.normal(0, .012), .5, peak(lp(rec('CRE2', 'stomp_01', pitch=rng.uniform(.8, 1.1)), 300))) for i in range(3, 12)]
    return room(sat(.9 * peak(y) + .5 * peak(mix(2.6, *st)), 1.6), .4, 1.8, 2400, 1.2)
@sound(-6)
def crowd_groan():      # all of it sinks
    y = shout(2.4, 46, .5, .7, 1300, [.1, .2, .35, .6]); n = len(y); t = np.arange(n) / R
    y = np.interp(np.clip(np.cumsum(1.12 - .22 * t), 0, n - 1), np.arange(n), y)
    m = mix(2.4, (0, 1, fade(peak(rec('GHOST', 'qubodup-GhostMoan05', pitch=1.7)))), (.1, .7, fade(peak(rec('GHOST', 'qubodup-GhostMoan02', .8, 3.4, 2.0)))))
    return room(fade(peak(y) + .55 * lp(m, 900), .02, .5), .5, 1.8, 1300, 1.2)
@sound(-4)
def bell():             # the ring bell: a brass dish and a hammer
    d = ping(2.4, [(612, 2.4, .8), (617, 2.1, .5), (1236, 1.9, 1), (1249, 1.6, .6), (1920, 1.1, .6), (2710, .8, .5), (3640, .5, .4), (5150, .3, .3)])
    return room(sat(mix(2.4, (0, .8, peak(d)), (0, .5, onset(rec('KIMP', 'impactBell_heavy_001', pitch=2.4))), (0, .5, clack(0, 1.3))), 1.3), .25, 1.4, 3000, .8)


@sound(-4)
def arena_bell():       # three strikes, the fight is over
    d = lambda: ping(2.2, [(612, 2.2, .8), (617, 1.9, .5), (1236, 1.7, 1), (1249, 1.5, .6), (1920, 1.0, .6), (2710, .7, .5), (3640, .45, .4), (5150, .28, .3)])
    y = mix(3.0, *[(i * .34, g * .8, peak(d())) for i, g in enumerate((.85, .9, 1))], *[(i * .34, .4, clack(i, 1.3)) for i in range(3)])
    return room(sat(y, 1.3), .3, 2.2, 3000, 1.0)
@sound(-4)
def arena_gate():       # a gate of iron goes up on its chains, and stops
    s = 2.5; t = T(s); f = np.interp(t, [0, .25, 2.1, 2.3], [38, 62, 70, 40]); mot = speaker(signal.sawtooth(2 * np.pi * np.cumsum(f) / R) + .3 * noise(s), 60, 900, 2) * np.interp(t, [0, .1, 2.15, 2.35], [0, 1, .9, 0])
    link = [(.12 + i * .083 + rng.normal(0, .006), rng.uniform(.25, .5), onset(rec('KIMP', 'impactMetal_medium_00%d' % (i % 5), pitch=rng.uniform(.5, .62)))) for i in range(25)]
    drag = mix(s, *[(.2 + i * .42, .5, fade(rec('WM', 'metal_sheet_0%d' % (3 + 3 * (i % 2)), pitch=.33), .15, .3)) for i in range(5)])
    y = mix(3.2, (0, .8, peak(onset(rec('KIMP', 'impactMetal_heavy_001', pitch=.5)))), (0, .33, peak(mot)), (0, .6, lp(drag, 1600)), *link,
            (2.28, 1, peak(onset(rec('WM', 'metal_slam_01', pitch=.62)))), (2.28, .8, ping(.7, [(58, .6, 1), (91, .5, .6), (203, .35, .4)])), (2.42, .35, onset(rec('KIMP', 'impactMetal_heavy_003', pitch=.6))))
    return room(sat(lp(y, 5200), 1.4), .22, 2.0, 1600, 1.4)
def coin(p, s=.5): return ping(s, [(3010 * p, .34, 1), (3042 * p, .28, .6), (5630 * p, .22, .7), (8260 * p, .12, .5), (11200 * p, .06, .3)]) + .8 * mix(s, (0, 1, hp(noise(.003), 2500)))
@sound(-8)
def coin_drop():        # one, on the counter: it falls, and rings itself flat
    at = [0, .13, .225, .295, .345, .38, .404, .422, .436, .447]
    return room(mix(.95, *[(a, .8 * .74 ** i, coin(1 + .02 * i, .4)) for i, a in enumerate(at)], *[(a, .35 * .7 ** i, clack(0, .8)) for i, a in enumerate(at[:3])]), .12, .7, tail=.25)
@sound(-7)
def coin_sweep():       # the pile pulled over the wood with the side of a hand, off the edge and into the other
    s = .75; g = hp(rec('RETAIL', 'Smooth Texture 1', .3, 1.0), 600); p = [(rng.uniform(.03, .62), rng.uniform(.1, .4), coin(rng.uniform(.9, 1.15), .18)) for _ in range(34)]
    return room(mix(1.3, (0, .35, fade(peak(g), .08, .2)), (0, .55, hp(rec('RPG', 'item_coins_04', .0, .8), 700)), *p, (.68, .8, rec('RPG', 'item_coins_03')), (.72, .4, rec('CASINO', 'chipsHandle5', pitch=1.2))), .14, .7, tail=.25)
@sound(-6)
def coins_pay():        # counted out quick, then the rest of it all at once
    p = [(i * .078 + rng.normal(0, .005), rng.uniform(.5, .8), coin(rng.uniform(.93, 1.1), .3)) for i in range(11)] + [(i * .078, .3, onset(rec('CASINO', 'chipsStack%d' % (1 + i % 6)))) for i in range(11)]
    p += [(.90 + rng.exponential(.16), rng.uniform(.15, .55), coin(rng.uniform(.9, 1.15), .3)) for _ in range(30)]
    return room(mix(2.1, *p, (.88, .8, rec('RPG', 'item_coins_04', pitch=.95)), (.94, .6, rec('RPG', 'item_coins_02')), (.9, .35, clack(1, .6))), .15, .8, tail=.3)


# ---- 4b. THE LOUNGE
@sound(-9)
def lava_bloop():       # wax lets go of wax
    def blob(d, a, b): t = T(d); return np.sin(2 * np.pi * np.cumsum(a + (b - a) * (t / d) ** 2) / R) * np.sin(np.pi * (t / d) ** .5) ** 1.5
    y = mix(1.2, (0, .9, blob(.26, 105, 210)), (.05, .5, peak(lp(rec('WET', 'bubble_01', pitch=.48), 700))), (.42, .55, blob(.15, 170, 330)), (.62, .3, blob(.10, 240, 430)))
    return room(bp(y, 70, 900, 1) + .25 * bp(y, 380, 520), .22, .8, tail=.35)
@sound(-10)
def leaf_rustle():      # big dusty leaves. (Plastic, probably)
    x = rec('RETAIL', 'Crinkle Plastic 3', .4, 1.2, .8); k = peak(rec('KRPG', 'cloth2'))
    puff = bp(noise(.7), 1300, 6000) * np.interp(T(.7), [0, .06, .2, .3, .42, .7], [0, 1, .3, .7, .25, 0]) * (.5 + np.maximum(0, lp(noise(.7), 40) * 12))
    return room(mix(.95, (0, .4, fade(lp(peak(x), 5200), .02, .3)), (0, .5, k), (.02, .5, peak(puff))), .1, .6, tail=.2)
@sound(-9)
def lamp_click():       # a pull cord: down, up, and its beads against the pole
    bead = [(.17 + i * .045 + rng.normal(0, .008), .22 * .75 ** i, ping(.05, [(5200 * rng.uniform(.9, 1.1), .02, 1), (3300, .02, .5)])) for i in range(6)]
    return room(mix(.5, (0, .8, peak(onset(rec('SFX1', 'switch_01')))), (.09, .6, peak(onset(rec('SFX1', 'switch_02', pitch=1.2)))), *bead), .12, .6, tail=.25)
@sound(-4)
def table_bang():       # the flat of a big hand on the glass of a game
    return room(mix(.7, (0, .9, peak(onset(rec('KIMP', 'impactPunch_medium_001')))), (0, .6, onset(rec('KIMP', 'impactGlass_heavy_001', pitch=.9))), (.005, .5, onset(rec('KIMP', 'impactWood_medium_002', pitch=.8))),
                    (.05, .35, peak(hp(rec('RETAIL', 'Plastic Rattle 1', 0, .4), 400))), (.09, .2, onset(rec('KIMP', 'impactGlass_light_002')))), .2, .8, tail=.35)


# ---- 4c. POOL. Balls are phenolic: two hard short notes, more of the high ones the harder they meet
def ball(hard, p=1.0):
    s = .14; m = [(1980 * p, .055, 1), (2870 * p, .045, .9), (4460 * p, .032, .25 + .6 * hard), (6900 * p, .02, .1 + .6 * hard), (9800 * p, .012, .5 * hard)]
    tick = lp(noise(.004), 3000 + 12000 * hard) * np.exp(-T(.004) * 900)
    tap = peak(hp(onset(rec('KIMP', 'impactWood_light_002', pitch=2.3 * p)), 900))
    return peak(mix(s, (0, .8, ping(s, m)), (0, .7 + .8 * hard, tick), (0, .35, tap)))
def felt(s, p=1.0): return ping(s, [(96 * p, .16, 1), (158 * p, .11, .6), (247 * p, .07, .3)])       # the slate and what stands under it
@sound(-9)
def pool_click1(): return room(mix(.2, (0, .9, lp(ball(.05, .97), 4200))), .1, .6, tail=.2)
@sound(-6)
def pool_click2(): return room(mix(.2, (0, .9, ball(.45)), (.001, .03, felt(.2))), .12, .6, tail=.25)
@sound(-3)
def pool_click3(): return room(mix(.24, (0, 1, ball(1.0, 1.03)), (.001, .06, felt(.2))), .15, .7, tail=.3)
@sound(-2)
def pool_break():       # the pack goes everywhere
    p = [(.004 + rng.exponential(.045), rng.uniform(.25, .9), ball(rng.uniform(.4, 1), rng.uniform(.93, 1.07))) for _ in range(22)] + [(rng.uniform(.18, .95), rng.uniform(.08, .3), ball(rng.uniform(.05, .4), rng.uniform(.95, 1.05))) for _ in range(12)]
    rail = [(a, g, cushion(q)) for a, g, q in ((.21, .4, 1), (.29, .3, 1.1), (.47, .25, .95), (.70, .15, 1.05))]
    return room(sat(mix(1.3, (0, 1, ball(1)), (0, .45, felt(.3)), *p, *rail), 1.4), .16, .8, tail=.4)
def cushion(p): return mix(.25, (0, .9, ping(.25, [(118 * p, .13, 1), (205 * p, .09, .7), (390 * p, .05, .35)])), (0, .5, peak(lp(onset(rec('KIMP', 'impactSoft_medium_001', pitch=1.3 * p)), 900))), (0, .1, bp(noise(.03), 500, 2000)))
@sound(-6)
def pool_rail(): return room(cushion(1.0), .12, .6, tail=.2)
@sound(-5)
def pool_pocket():      # leather, and down past it
    return room(mix(.95, (0, .8, peak(onset(rec('KRPG', 'dropLeather')))), (0, .4, cushion(1.2)), (.10, .5, peak(lp(ball(.3, .8), 2600))), (.24, .7, peak(onset(rec('KIMP', 'impactWood_medium_003', pitch=.85)))), (.25, .25, ball(.2, .9)),
                    (.38, .25, peak(lp(rec('RETAIL', 'Muted Rolling 2', 0, .5, 1.3), 900)))), .16, .7, tail=.3)
@sound(-8)
def pool_return():      # away down the wooden runs in the table's belly, to the others
    s = 2.0; t = T(s); roll = np.concatenate([rec('RETAIL', 'Rolling Bin of Plastic 2', .1, 2.1, 1.1)] * 2)[:len(t)]; roll = unit(bp(roll, 90, 800)) * np.interp(t, [0, .1, 1.5, 1.72, 2], [0, 1, .8, .5, 0])
    knock = [(a, g, peak(lp(onset(rec('KIMP', 'impactWood_light_003', pitch=.8)), 1500))) for a, g in ((.12, .5), (.55, .35), (.60, .2), (1.13, .4))]
    return room(lp(mix(2.4, (0, .8, peak(roll)), *knock, (1.74, .75, ball(.4, .92)), (1.79, .4, ball(.2, .97)), (1.87, .2, ball(.1, .94))), 2400), .3, .6, 1200, .3)
@sound(-14)
def pool_chalk():       # three turns of the cube
    s = 1.15; y = np.zeros(len(T(s)))
    for a, d, f in ((.02, .24, 1.0), (.36, .22, 1.12), (.70, .30, .94)):
        t = T(d); x = bp(noise(d), 1700 * f, 5200 * f) * (1 + .7 * signal.sawtooth(2 * np.pi * np.cumsum(np.linspace(150, 95, len(t)) * f) / R)); q = ping(d, [(2350 * f, 9, .05)]) * np.interp(t, [0, .4 * d, .7 * d, d], [0, 0, 1, 0])
        y += mix(s, (a, 1, unit(x) * np.sin(np.pi * t / d) ** .7), (a, 1, q))
    return room(y, .08, .5, tail=.15)
@sound(-6)
def pool_strike():      # leather on the white one, and the wood behind it
    return room(mix(.3, (0, .7, lp(ball(.2, .82), 3400)), (0, .6, ping(.12, [(720, .05, 1), (1180, .035, .6)])), (.001, .35, peak(onset(rec('KIMP', 'impactWood_light_004', pitch=1.1)))), (.002, .12, felt(.2))), .12, .6, tail=.2)
@sound(-5)
def pool_rack():        # fifteen in the triangle, shoved up the cloth, and the wood lifted off
    p = [(rng.uniform(0, .42), rng.uniform(.15, .7), ball(rng.uniform(.1, .7), rng.uniform(.94, 1.06))) for _ in range(32)] + [(.86 + rng.uniform(0, .05), rng.uniform(.3, .6), ball(.4, rng.uniform(.95, 1.05))) for _ in range(9)]
    slide = bp(noise(.4), 200, 1100) * np.sin(np.pi * T(.4) / .4)
    return room(mix(1.75, (0, .4, felt(.3)), *p, (.45, .3, peak(slide)), (.55, .25, peak(lp(rec('RETAIL', 'Rolling Bin of Plastic 4', .8, 1.3), 700))), (.88, .5, cushion(1.1)), (1.30, .5, peak(onset(rec('RPG', 'item_wood_02', pitch=.8)))), (1.52, .4, clack(2, .55))), .14, .7, tail=.3)


# ---- 5. THE ROOM
@sound(-22, True, 5)
def room_tone():        # a sealed concrete box in hell: old air handling, and something far off that breathes
    s = 26.0; t = T(s)
    air = unit(lp(ringed(rec('FANS', 'Furnace Fan', 5, 36), s, 4), 420, 2, True)) + .7 * unit(lp(ringed(rec('FANS', 'Outdoor AC Unit', 5, 36), s, 4), 160, 2, True))
    duct = unit(bp(ringed(rec('FANS', 'Bathroom Fan', 5, 36), s, 4), 180, 700, 2, True)) * slow(s, 6, .5, 1.1)
    deep = ringnoise(s, 24, 70, -3) * slow(s, 5, .3, 1.2)
    br = np.zeros(int(s * R)); f = np.fft.rfftfreq(len(br), 1 / R)                    # four breaths, none like the last
    for at, g in ((1.0, .8), (7.2, 1.0), (13.9, .65), (20.1, .95)):
        i, o = noise(2.3), noise(3.1)
        i = bp(i, 190, 520) * np.sin(np.pi * np.linspace(0, 1, len(i)) ** 1.6) ** 1.4; o = bp(o, 90, 310) * np.sin(np.pi * np.linspace(0, 1, len(o)) ** .55) ** 1.3
        thr = 1 + .5 * signal.sawtooth(2 * np.pi * np.cumsum(23 + 4 * lp(noise(3.1), 3) * 30) / R)      # its throat
        br += onring(s, (at, .55 * g, unit(i)), (at + 2.75, g, unit(o * thr[:len(o)])))
    return air + .35 * duct + .6 * deep + .95 * unit(ringroom(lp(br, 480, 2, True), .85, 3.0, 500))


def tube(s, steady=True):                              # a neon tube: the transformer's 120, and the gas on each half wave
    t = T(s); w = 2 * np.pi; half = np.abs(np.sin(w * 60 * t)); strike = np.exp(-((half - .55) / .10) ** 2)
    y = .8 * np.sin(w * 120 * t) + .5 * sat(np.sin(w * 120 * t + .3 * np.sin(w * 60 * t)), 6) + .3 * np.sin(w * 60 * t) + .25 * np.sin(w * 360 * t + 1) + .16 * np.sin(w * 720 * t)
    fizz = ringnoise(s, 2400, 9000, -2) * (strike + .15)
    return unit(y) + .5 * unit(fizz) + .12 * unit(hp(y * strike, 900, 2, steady))
@sound(-25, True)
def neon_buzz():
    s = 6.0; em = unit(hp(ringed(rec('EM', 'NazdyNate - EM Room Noise 1', 2, 12), s, 2), 55, 2, True))
    y = tube(s) * slow(s, 14, .82, 1.05) + .6 * em
    for a, d in ((1.31, .05), (1.42, .03), (4.4, .07)):                               # it catches, twice
        i, k = int(a * R), int(d * R); y[i:i + k] *= 1 - .55 * np.hanning(k)
    return y
def flick(s, gates, ticks):
    x = tube(s + .1, False)[:int(round(s * R))]; e = np.zeros(len(x))
    for a, b, g in gates: e[int(a * R):int(b * R)] = g
    e = signal.lfilter([.02], [1, -.98], e)
    tk = [(a, g, ping(.12, [(3120, .05, 1), (5230, .035, .7), (7400, .02, .5), (950, .02, .5)]) + .6 * mix(.12, (0, 1, hp(noise(.004), 1500)))) for a, g in ticks]
    return room(.62 * peak(x * e) + .5 * mix(s, *tk), .2, .8, tail=.35)
@sound(-10)
def neon_flicker1(): return flick(.9, [(.02, .07, 1), (.13, .16, .7), (.24, .52, 1), (.58, .61, .6), (.66, .80, .5)], [(.02, 1), (.13, .5), (.24, .8), (.58, .3)])
@sound(-10)
def neon_flicker2(): return flick(.55, [(.01, .03, .8), (.09, .11, .8), (.15, .17, .9), (.22, .45, .9)], [(.01, .8), (.09, .7), (.15, .6), (.22, 1)])
@sound(-10)
def neon_flicker3(): return flick(1.4, [(.05, .30, .7), (.34, .36, 1), (.62, .64, .8), (.95, 1.25, 1)], [(.05, .5), (.34, .9), (.62, .7), (.95, 1), (1.27, .4)])


@sound(-24, True)
def arcade_far():       # cabinets nobody can find, through a wall: a march, a shooter, a maze, one that has crashed
    s = 20.0; y = np.zeros(int(s * R)); b = s / 64                                    # sixty-four steps round
    march = [(38, 1), (38, 1), (45, 1), (36, 1), (38, 1), (38, 1), (43, 1), (41, 1)] * 5
    y += onring(s, (0, .8, tune(march, b, .5, .6)), (40 * b, .8, tune([(n - 2, d) for n, d in march[:24]], b, .5, .6)))
    lead = [(62, .5), (65, .5), (69, 1), (68, .5), (65, .5), (61, 1), (None, 1), (62, .5), (64, .5), (65, 1), (57, 2), (None, 7)]
    y += onring(s, (0, .6, tune(lead, b, .25)), (16 * b, .6, tune(lead, b, .25, detune=.891)), (48 * b, .6, tune(lead, b, .25)))
    p = []
    for _ in range(17):                                 # shots, and what they hit
        d = rng.uniform(.10, .22); a = rng.uniform(0, s); f = np.geomspace(rng.uniform(900, 1700), rng.uniform(120, 260), len(T(d)))
        p.append((a, rng.uniform(.3, .6), fade(square(f, d, .3))))
        if rng.random() < .45: e = .5; p.append((a + d, .5, np.repeat(rng.choice([-1., 1.], int(e * R / 24) + 1), 24)[:int(e * R)] * np.exp(-T(e) * 7)))
    for k in range(11):                                 # the maze's dots, eaten
        a = 9.0 + k * .17; p.append((a, .35, fade(square(np.linspace(260, 520, len(T(.07))), .07, .5)))); p.append((a + .085, .35, fade(square(np.linspace(520, 260, len(T(.07))), .07, .5))))
    p.append((13.5, .30, tune([(84, .12), (88, .12), (91, .12), (96, .12), (91, .12), (96, .5)], .5, .5)))
    y += onring(s, *p) + .10 * unit(np.sin(2 * np.pi * 220 * T(s)) * (T(s) % 5 < 2.5), .3)                                          # the crashed one: one note, on and off
    hum = np.sin(2 * np.pi * 60 * T(s)) + .5 * np.sin(2 * np.pi * 120 * T(s))
    y = unit(speaker(y, 160, 3000, 1.6, True)) + .15 * unit(hum)
    return ringroom(lp(lp(y, 620, 2, True), 1100, 1, True), .6, 1.5, 700)


@sound(-9)
def drip1(): return room(mix(.5, (0, 1, fade(rec('DROPS', 'water_drops', .68, .95, .9)))), .45, 2.0, 2600, 1.4)
@sound(-9)
def drip2(): return room(mix(.5, (0, 1, fade(rec('DROPS', 'water_drops', 2.93, 3.2)))), .45, 2.0, 2600, 1.4)
@sound(-10)
def drip3(): return room(mix(.6, (0, 1, fade(rec('DROPS', 'water_drops', 7.63, 7.9, .82))), (.19, .35, fade(rec('DROPS', 'water_drops', 10.32, 10.5, 1.2)))), .45, 2.0, 2600, 1.4)
def pipe(at, p):
    k = [(a, g, mix(.7, (0, .6, onset(rec('KIMP', 'impactMetal_heavy_00%d' % (i % 5), pitch=.6 * p))), (0, .8, ping(.7, [(148 * p, .6, 1), (391 * p, .45, .7), (733 * p, .3, .45), (1190 * p, .18, .25)])))) for i, (a, g) in enumerate(at)]
    return room(lp(mix(at[-1][0] + .8, *k), 1500), .5, 1.8, 900, 1.0)
@sound(-9)
def pipe_knock1(): return pipe([(0, 1), (.31, .7), (.58, .85)], 1.0)
@sound(-9)
def pipe_knock2(): return pipe([(0, .6), (.12, 1), (.95, .45)], .82)
@sound(-8)
def distant_roar1():
    y = mix(3.4, (0, 1, peak(rec('LION', '516829*', .6, 2.9, .72))), (.25, .5, peak(rec('RPG', 'creature_roar_03', pitch=.42))))
    return room(fade(lp(y, 480, 2), .15, .5), .8, 3.2, 480, 2.4)
@sound(-8)
def distant_roar2():    # longer, and it asks something
    y = mix(3.6, (0, .8, peak(rec('GHOST', 'qubodup-GhostMoan04', .3, 3.6))), (.5, .8, peak(rec('CRE2', 'roar_05', pitch=.4))), (1.4, .4, peak(rec('CRE2', 'roar_06', pitch=.45))))
    return room(fade(hp(lp(y, 430, 2), 45), .2, .6), .8, 3.2, 450, 2.4)


def tread(n, p, cut): return room(mix(.24, (0, .9, onset(lp(rec('KIMP', 'footstep_carpet_00' + n, pitch=p), cut))), (.012, .10, fade(peak(bp(noise(.16), 700, 3200) * np.exp(-T(.16) * 26))))), .08, .5, tail=.12)
def carpets(): return sorted(os.path.basename(f)[-5] for f in glob.glob(os.path.join(A, PACK['KIMP'], 'footstep_carpet_*')))
@sound(-8)
def step_carpet1(): return tread(carpets()[0], 1.0, 3500)
@sound(-8)
def step_carpet2(): return tread(carpets()[1], .92, 3000)
@sound(-8)
def step_carpet3(): return tread(carpets()[2], 1.0, 3500)
@sound(-8)
def step_carpet4(): return tread(carpets()[0], .84, 2600)


def main():
    global A, B, rng
    if len(sys.argv) < 3: raise SystemExit(__doc__)
    A, B = (os.path.abspath(p) for p in sys.argv[1:3]); only = sys.argv[3:]
    os.makedirs(OUT, exist_ok=True)
    for name, (f, level, loop, q) in MADE.items():
        if only and name not in only: continue
        rng = np.random.default_rng(zlib.crc32(name.encode()))
        x = f(); x = x - x.mean()
        if loop:
            x = x * (10 ** (level / 20) / rms(x)); top = np.abs(x).max()
            if top > .89: x = sat(x / top, .8) * .89
        else: x = fade(peak(hp(x, 28), 10 ** (level / 20)), .0008, .03)
        p = os.path.join(OUT, name + '.ogg')
        def write(y):
            subprocess.run(['ffmpeg', '-v', 'error', '-y', '-f', 'f32le', '-ar', str(R), '-ac', '1', '-i', '-', '-map_metadata', '-1', '-fflags', '+bitexact', '-flags:a', '+bitexact',
                            '-c:a', 'libvorbis', '-q:a', str(q), p], input=y.astype('<f4').tobytes(), check=True)
        if loop:                                        # Ogg bends a file's ends a hair: a loop may begin anywhere, so it begins where its ends still meet
            best = (9, 0)
            for k in range(25):                         # (the last turn writes the best again)
                turn = int(len(x) * k / 24) if k < 24 else best[1]
                write(np.roll(x, -turn))
                if k == 24: break
                e = np.frombuffer(subprocess.run(['ffmpeg', '-v', 'error', '-i', p, '-f', 'f32le', '-'], capture_output=True, check=True).stdout, '<f4').astype(float)
                if len(e) != len(x): raise SystemExit(f'{name}: the file came out {len(e)} long, not {len(x)}')
                j = np.abs(np.diff(np.concatenate([e[-3:], e[:3]]), 2)).max(); best = min(best, (j, turn))
        else: write(x)
        print(f'{name:16s} {len(x) / R:6.2f} s {os.path.getsize(p) / 1024:6.0f} KB' + ('  loop' if loop else ''))


if __name__ == '__main__': main()
