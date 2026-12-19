#!/usr/bin/env python3
"""music_beats.py -- THE BEAT OF A RECORDING, for Music Pulse (zscript/rstl/music.zs).

A song that is a recording (OGG, MP3, FLAC, WAV) has no score a mod can read, so its beat is worked out here, once,
from the recording itself, and written as a small lump the mod reads when that song plays:

    rstlbeat/<the song's lump name, lower case, no extension>.rbt
        "RBT1", the count (4 bytes, big end first), then one byte a 35th of a second: the beat's level, 0 to 255

    python3 music_beats.py <out folder> <audio file or folder> [...]
        every audio file becomes <out folder>/rstlbeat/<its name>.rbt; put that rstlbeat folder into a pk3 that is
        loaded with the music (the lump name of a song in a WAD is the name to give its file here)

How: ffmpeg turns the recording into mono sound at 11025 samples a second. For every 35th of a second the loudness
of the low band (a kick drum: 30 to 150 Hz) and, at a third of the weight, of the band a snare lives in (1.5 to 4 kHz)
is measured; the beat is where that loudness RISES, counted once (the biggest rise within a tenth of a second), small
rises left out. Nineteen in twenty of the rises are under 1; each beat
rings off as the score reader's do (over a quarter gone every 35th of a second). Needs ffmpeg and numpy.
"""
import sys, os, subprocess, struct
import numpy as np
RATE, HOP, WIN = 11025, 315, 1024          # 11025 / 315 = 35 a second

def beat(path):
    raw = subprocess.run(['ffmpeg', '-v', 'error', '-i', path, '-ac', '1', '-ar', str(RATE), '-f', 's16le', '-'], capture_output=True, check=True).stdout
    x = np.frombuffer(raw, dtype='<i2').astype(np.float32) / 32768.0
    n = len(x) // HOP
    if n < 70: return None
    x = np.concatenate([x, np.zeros(WIN, np.float32)])
    win = np.hanning(WIN).astype(np.float32)
    f = np.fft.rfftfreq(WIN, 1.0 / RATE)
    lo, hi = (f >= 30) & (f <= 150), (f >= 1500) & (f <= 4000)
    e = np.zeros((n, 2), np.float32)
    for k in range(0, n, 2048):                       # in blocks, to keep the memory small
        idx = np.arange(k, min(n, k + 2048))
        fr = np.stack([x[i * HOP:i * HOP + WIN] for i in idx]) * win
        sp = np.abs(np.fft.rfft(fr, axis=1)) ** 2
        e[idx, 0] = sp[:, lo].sum(axis=1); e[idx, 1] = sp[:, hi].sum(axis=1)
    e = np.log1p(e * 50.0)
    d = np.maximum(np.diff(e, axis=0, prepend=e[:1]), 0.0)
    on = d[:, 0] + 0.3 * d[:, 1]
    # a rise counts once: only where it is the biggest within a tenth of a second either way
    pk = np.zeros(n, bool)
    for i in range(n): pk[i] = on[i] > 0 and on[i] >= on[max(0, i - 3):min(n, i + 4)].max()
    on = on * pk
    nz = np.sort(on[on > 0])
    top = nz[int(len(nz) * 0.95)] if len(nz) else 1.0
    v = np.minimum(on / max(top, 1e-9), 1.0)
    v[v < 0.40] = 0.0                                  # (the small rises are the tune, not the beat)
    last = 0.0
    out = np.zeros(n, np.float32)
    for r in range(2):                                 # twice round, so the start carries the ring of the end
        for i in range(n):
            last = max(v[i], last * 0.72); out[i] = max(out[i], last)
    return np.round(out * 255).astype(np.uint8)

def main():
    if len(sys.argv) < 3: sys.exit(__doc__)
    outdir = os.path.join(sys.argv[1], 'rstlbeat'); os.makedirs(outdir, exist_ok=True)
    files = []
    for a in sys.argv[2:]:
        if os.path.isdir(a): files += [os.path.join(a, x) for x in sorted(os.listdir(a))]
        else: files.append(a)
    for p in files:
        if not os.path.isfile(p): continue
        try: b = beat(p)
        except subprocess.CalledProcessError: b = None
        if b is None: print('skipped (not sound, or too short):', p); continue
        name = os.path.splitext(os.path.basename(p))[0].lower()
        open(os.path.join(outdir, name + '.rbt'), 'wb').write(b'RBT1' + struct.pack('>I', len(b)) + b.tobytes())
        print('%-24s %6.1f s, beat level mean %.2f, quiet %d%% of the time' % (name, len(b) / 35.0, b.mean() / 255.0, (b < 51).mean() * 100))

if __name__ == '__main__': main()
