#!/usr/bin/env python3
"""TOOL ONLY. The bathrooms' two sounds, made here from nothing: a tap that runs (a loop), and a flush. zscript/rsqas/bath.zs"""
import os, subprocess, numpy as np
from scipy import signal
R = 44100; r = np.random.default_rng(4); O = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '../../ArcadeSystems/sounds/rsqas/room')) + '/'
def band(x, a, b, o=2): return signal.sosfiltfilt(signal.butter(o, (a, b), 'band', fs=R, output='sos'), x)
def bubbles(n, rate, lo, hi, amp):                       # drops into water: short falling, rising whistles
    x = np.zeros(n + R)
    for _ in range(int(n / R * rate)):
        f = r.uniform(lo, hi); d = r.uniform(.012, .05); t = np.arange(int(d * R)) / R; i = r.integers(0, n); x[i:i + len(t)] += np.sin(2 * np.pi * (f * t + f * 1.6 * t * t / d * .5)) * np.exp(-t / d * 4) * r.uniform(.2, 1) * amp
    x[:R] += x[n:n + R]; return x[:n]
def write(n, x, q=5): x = x / np.abs(x).max() * .8; subprocess.run(['ffmpeg', '-v', 'error', '-y', '-f', 'f32le', '-ar', str(R), '-ac', '1', '-i', '-', '-c:a', 'libvorbis', '-q:a', str(q), O + n + '.ogg'], input=x.astype('<f4').tobytes(), check=True); print(n, round(len(x) / R, 2), 's')
n = 3 * R; w = r.normal(0, 1, n + R); f = np.linspace(0, 1, R); s = band(w, 900, 7000) * .5 + band(w, 260, 900) * .8; s[:R] = s[:R] * np.sqrt(f) + s[n:n + R] * np.sqrt(1 - f); s = s[:n] * (1 + .12 * np.sin(2 * np.pi * np.arange(n) / R * 7 / 3))
write('bath_tap', s + bubbles(n, 70, 500, 2400, .5))
n = int(5.2 * R); t = np.arange(n) / R; w = r.normal(0, 1, n); e = np.interp(t, (0, .06, .35, 1.6, 2.6, 3.4, 5.2), (0, .5, 1, .85, .35, .16, 0)); s = (band(w, 120, 700) * 1.2 + band(w, 700, 4500) * .55) * e
g = np.zeros(n)                                          # the gulp at its end
for i in range(9): a = 2.0 + i * .13; k = (t > a) & (t < a + .16); q = t[k] - a; g[k] += np.sin(2 * np.pi * (95 + 9 * i) * q * (1 + 2.2 * q)) * np.sin(np.pi * q / .16) * .55 * (1 - i / 11)
c = np.zeros(n); q = t[:int(.05 * R)]; c[:len(q)] = np.sin(2 * np.pi * 420 * q) * np.exp(-q * 90)
write('bath_flush', s + g + bubbles(n, 40, 300, 1200, .35) * e + band(w, 3500, 9000) * .10 * np.interp(t, (0, .8, 4.6, 5.2), (0, 1, .6, 0)) + c)
