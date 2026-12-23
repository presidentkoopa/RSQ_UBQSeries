#!/usr/bin/env python3
"""TOOL ONLY. THE POKER MACHINE'S SOUNDS: small, dry, out of a small worn speaker, in the manner of tools/arcade/room_sounds.py, whose tools they are made with. All made here from
nothing: no recordings.      poker_sounds.py   writes ArcadeSystems/sounds/rsqas/room/poker_*.ogg"""
import os, subprocess, sys, zlib
import numpy as np
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), '..'))
import room_sounds as S  # noqa: E402
from room_sounds import R, T, mix, ping, noise, hp, bp, lp, fade, peak, square, speaker, hz, room  # noqa: E402


def click(p): return mix(.09, (0, 1, noise(.03) * np.exp(-T(.03) * 900)), (0, .55, ping(.08, [(2100 * p, .03, 1), (3350 * p, .02, .6), (780 * p, .045, .7)])), (.021, .35, noise(.02) * np.exp(-T(.02) * 1300)))
def beep(n, s, duty=.5): t = T(s); return speaker(square(hz(n), s, duty)[:len(t)] * np.exp(-9 * t / s * .6) * np.minimum(1, t / .002), 420, 3000, 1.6)
def press(): return click(1.0)                                                         # a button goes down
def card(): return mix(.08, (0, .8, bp(noise(.05), 900, 5200) * np.exp(-T(.05) * 130)), (.004, .5, click(1.35)), (0, .16, beep(81, .035)))      # a card turned up
def hold(): return mix(.14, (0, .5, click(.9)), (.012, .6, beep(76, .10)))
def free(): return mix(.14, (0, .5, click(.9)), (.012, .5, beep(69, .10)))                 # let go again
def tick(): return beep(84, .045, .25)                                                 # each step of what it pays
def pays(): return room(mix(.62, (0, .7, beep(72, .13)), (.13, .7, beep(76, .13)), (.26, .8, beep(79, .30))), .12, .6, tail=.2)


if __name__ == '__main__':
    os.makedirs(S.OUT, exist_ok=True)
    for f, level in ((press, -10), (card, -12), (hold, -13), (free, -14), (tick, -17), (pays, -12)):
        S.rng = np.random.default_rng(zlib.crc32(f.__name__.encode())); x = f(); x = fade(peak(hp(x - x.mean(), 60), 10 ** (level / 20)), .0005, .012); p = os.path.join(S.OUT, 'poker_%s.ogg' % f.__name__)
        subprocess.run(['ffmpeg', '-v', 'error', '-y', '-f', 'f32le', '-ar', str(R), '-ac', '1', '-i', '-', '-map_metadata', '-1', '-fflags', '+bitexact', '-flags:a', '+bitexact', '-c:a', 'libvorbis', '-q:a', '4', p], input=x.astype('<f4').tobytes(), check=True); print(os.path.basename(p), '%.2f s' % (len(x) / R), os.path.getsize(p))
