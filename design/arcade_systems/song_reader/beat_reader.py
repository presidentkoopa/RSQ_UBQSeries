#!/usr/bin/env python3
"""BEAT READER: reads every song inside a music WAD, PK3 or ZIP and writes one small text file with each song's
tempo, first beat, length and loudness by section. No audio is copied and the music file is never changed.

  pip install numpy soundfile
  python beat_reader.py "Music_SynthDoomEnchantedMix.wad"            all songs, writes RSQBEATS.txt beside this script
  python beat_reader.py "Music_....wad" --only SONG100               one song (a quick try)
  python beat_reader.py "Music_....wad" --names "jukebox.zip"        titles from another file's LANGUAGE lump

Stop it any time: songs already in RSQBEATS.txt are skipped on the next run.

A line of RSQBEATS.txt:  SONG100|bpm|first beat in ms|length in ms|sure 0-9|loudness, one digit a bar (4 beats)|title
"sure" under 4: the beat was not clear (or the tempo changes), so the lights should ignore the beat for that song.
"""
import argparse, io, mmap, os, re, struct, sys, time, zipfile
import numpy as np
try:
    import soundfile as sf
except ImportError:
    sys.exit("Missing a part. Run:  pip install numpy soundfile")

SR, HOP, WIN = 11025, 64, 512            # a hop is 5.8 ms
AUDIO = (b"OggS", b"ID3", b"fLaC", b"RIFF")

def is_audio(h):
    return h.startswith(AUDIO) or (len(h) > 1 and h[0] == 0xFF and (h[1] & 0xE0) == 0xE0 and (h[1] & 0x06) != 0)

def lumps(path):
    """(name, first bytes, function that gives all the bytes) for each lump; the file is only opened for reading"""
    f = open(path, "rb")
    head = f.read(4)
    if head in (b"IWAD", b"PWAD"):
        m = mmap.mmap(f.fileno(), 0, access=mmap.ACCESS_READ)
        n, at = struct.unpack_from("<II", m, 4)
        for i in range(n):
            p, s = struct.unpack_from("<II", m, at + 16 * i)
            nm = bytes(m[at + 16 * i + 8:at + 16 * i + 16]).split(b"\0")[0].decode("latin1").upper()
            if s > 0 and p + s <= len(m):
                yield nm, bytes(m[p:p + 16]), (lambda p=p, s=s: bytes(m[p:p + s]))
    elif head[:2] == b"PK":
        z = zipfile.ZipFile(path)
        for i in z.infolist():
            if i.is_dir() or not i.file_size: continue
            nm = os.path.splitext(os.path.basename(i.filename))[0].upper()[:8]
            with z.open(i) as q: h = q.read(16)
            yield nm, h, (lambda i=i: z.read(i))
    else:
        raise SystemExit("%s is not a WAD, PK3 or ZIP" % path)

def titles(path):
    out = {}
    for nm, h, get in lumps(path):
        if nm.startswith("LANGUAGE"):
            for k, t in re.findall(r'JUKEBOX_(\d+)\s*=\s*"(.*?)"\s*;', get().decode("latin1")):
                t = re.sub(r"\\c(\[[^\]]*\]|.)", "", t)
                t = re.sub(r"^\s*Track:\s*", "", t); t = re.sub(r"^Song\s*\d+\s*", "", t)
                out["SONG%03d" % int(k)] = t.replace("|", "/").strip()
    return out

def load(data):
    x, sr = sf.read(io.BytesIO(data), dtype="float32", always_2d=True)
    x = x.mean(1); dur = len(x) / sr
    # down to SR: average whole groups of samples (a plain low-pass), then straight-line between them
    k = max(1, int(sr // SR)); x = x[:len(x) // k * k].reshape(-1, k).mean(1); r = sr / k
    if abs(r - SR) > 1: x = np.interp(np.arange(int(len(x) * SR / r)) * r / SR, np.arange(len(x)), x).astype("float32")
    return x, dur

def onsets(x):
    """how much new sound starts at each hop: all of it, and the bass drum's part"""
    n = max(0, (len(x) - WIN) // HOP + 1)
    w = np.hanning(WIN).astype("float32"); f = np.fft.rfftfreq(WIN, 1 / SR)
    edges = np.unique(np.geomspace(2, WIN // 2, 25).astype(int)); prev = None
    E = np.zeros(n, "float32"); B = np.zeros(n, "float32")
    for a in range(0, n, 4096):
        idx = np.arange(a, min(n, a + 4096))
        S = np.abs(np.fft.rfft(np.lib.stride_tricks.sliding_window_view(x[a * HOP:idx[-1] * HOP + WIN], WIN)[::HOP] * w, axis=1))
        M = np.log1p(20 * np.add.reduceat(S, edges, axis=1)[:, :-1] / np.diff(edges))
        D = np.diff(np.vstack([M[:1] if prev is None else prev, M]), axis=0); prev = M[-1:]
        D = np.maximum(D, 0); E[idx] = D.mean(1); B[idx] = D[:, :4].mean(1)
    def flat(v):                          # take the slow part away, so loud and quiet sections count alike
        k = int(0.5 * SR / HOP) | 1; c = np.cumsum(np.pad(v, (k // 2 + 1, k // 2), mode="edge")); m = (c[k:] - c[:-k]) / k
        v = np.maximum(v - m[:len(v)], 0); return v / (v.std() + 1e-9)
    return flat(E), flat(B)

def grid(o, bpm, parts=48):
    """mean onset on the best-placed grid of this tempo: (score, phase in hops)"""
    per = 60.0 / bpm * SR / HOP
    b = ((np.arange(len(o)) % per) / per * parts).astype(int) % parts
    h = np.bincount(b, o, parts) / np.maximum(np.bincount(b, minlength=parts), 1)
    h = (np.roll(h, 1) + 2 * h + np.roll(h, -1)) / 4
    k = int(h.argmax()); y0, y1, y2 = h[k - 1], h[k], h[(k + 1) % parts]
    d = 0.5 * (y0 - y2) / (y0 - 2 * y1 + y2 - 1e-12)
    return h[k] / (o.mean() + 1e-9), ((k + 0.5 + d) % parts) / parts * per

def tempo(o):
    """one steady tempo for the whole song: a rough pick by self-likeness, then a fine search over the full length"""
    n = 1 << int(np.ceil(np.log2(2 * len(o)))); F = np.fft.rfft(o - o.mean(), n); ac = np.fft.irfft(F * F.conj(), n)[:len(o)]; ac /= ac[0] + 1e-9
    hz = SR / HOP; best = []
    for bpm in np.arange(60, 200, 0.25):
        L = 60 / bpm * hz; s = sum(np.interp(L * k, np.arange(len(ac)), ac) * w for k, w in ((1, 1), (2, 1), (4, 1.2), (8, .8)))
        best.append((s * np.exp(-0.5 * (np.log2(bpm / 115) / 0.6) ** 2), bpm))
    best.sort(reverse=True); picks = []
    for s, b in best:
        if all(abs(b - p) > 2 for p in picks): picks.append(b)
        if len(picks) == 4: break
    res = []
    for p in picks:
        step = 0.02 if len(o) / hz > 60 else 0.05
        c = np.arange(p - 1.0, p + 1.0, step); g = [grid(o, b)[0] for b in c]; i = int(np.argmax(g)); b = c[i]
        c = np.arange(b - step, b + step, step / 8); g2 = [grid(o, q)[0] for q in c]; b = c[int(np.argmax(g2))]
        for whole in (round(b), round(b * 2) / 2):     # songs are written at whole tempos: take one when it fits as well
            if abs(whole - b) < 0.08 and grid(o, whole)[0] > max(g2) * 0.985: b = float(whole); break
        res.append((grid(o, b)[0] * np.exp(-0.5 * (np.log2(b / 115) / 0.7) ** 2), b))
    return max(res)[1]

def read(data):
    x, dur = load(data); o, bass = onsets(x)
    if len(o) < 2000: return None
    b = tempo(o); score, ph = grid(o, b); per = 60 / b * SR / HOP
    # does the same grid hold through the song? each fifth of it is placed on its own and compared
    off = []
    for q in np.array_split(np.arange(len(o)), 5):
        s, p = grid(o[q], b); off.append(((p + q[0] - ph) / per + 0.5) % 1 - 0.5)
    drift = np.median(np.abs(np.array(off) - np.median(off)))
    sure = int(np.clip((score - 1.0) * 4.5, 0, 9)); sure = min(sure, 9 if drift < .06 else 5 if drift < .12 else 3)
    # which beat starts the bar: the one with the most bass
    beats = np.arange(ph, len(o) - 4, per).astype(int); v = np.array([bass[max(0, i - 2):i + 4].max() for i in beats])
    bar = int(np.argmax([v[k::4].mean() for k in range(4)])) if len(beats) > 8 else 0
    first = (ph + bar * per) * HOP / SR + WIN * 0.7 / SR        # a hit shows when it reaches this far into the window
    first %= 240 / b
    # loudness of each bar: half the whole sound, half the low end (where the drums and bass come and go)
    L = 240 / b; k = max(1, int(SR // 300)); low = np.repeat(x[:len(x) // k * k].reshape(-1, k).mean(1), k)
    def db(v, i): return 20 * np.log10(np.sqrt(np.mean(v[int((first + i * L) * SR):int((first + (i + 1) * L) * SR)] ** 2) + 1e-9))
    e = np.array([db(x, i) + db(low, i) for i in range(max(1, int((dur - first) / L)))]) / 2
    top = np.percentile(e, 90); dig = np.clip(9 - (top - e) / max(6.0, top - np.percentile(e, 5)) * 9, 0, 9).round().astype(int)
    return dict(bpm=b, first=int(round(first * 1000)), dur=int(dur * 1000), sure=sure, loud="".join(map(str, dig)), drift=drift, score=score)

def main():
    a = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    a.add_argument("music"); a.add_argument("--names"); a.add_argument("--only"); a.add_argument("--out", default=os.path.join(os.path.dirname(os.path.abspath(__file__)), "RSQBEATS.txt"))
    a = a.parse_args(); done = {}
    if os.path.exists(a.out):
        for l in open(a.out, encoding="utf-8"):
            if "|" in l and not l.startswith("//"): done[l.split("|")[0]] = l.rstrip("\n")
    T = titles(a.music)
    if a.names: T.update(titles(a.names))
    songs = {nm: get for nm, h, get in lumps(a.music) if is_audio(h) and not nm.startswith("SNGSHFT")}   # a later copy wins, as in the game
    if a.only: songs = {k: v for k, v in songs.items() if k == a.only.upper()}
    print("%d songs found, %d already done" % (len(songs), sum(k in done for k in songs))); bad = []
    def save():
        tmp = a.out + ".tmp"
        with open(tmp, "w", encoding="utf-8") as f:
            f.write("// made by beat_reader.py: song|bpm|first beat ms|length ms|sure 0-9|loudness a bar|title\n")
            for k in sorted(done): f.write(done[k] + "\n")
        os.replace(tmp, a.out)
    for i, (nm, get) in enumerate(sorted(songs.items())):
        if nm in done and not a.only: continue
        t = time.time()
        try: r = read(get())
        except Exception as e: r = None; bad.append("%s: %s" % (nm, e))
        if not r: print("%4d/%d %-8s could not be read or is too short" % (i + 1, len(songs), nm)); continue
        done[nm] = "%s|%.3f|%d|%d|%d|%s|%s" % (nm, r["bpm"], r["first"], r["dur"], r["sure"], r["loud"], T.get(nm, ""))
        print("%4d/%d %-8s %7.2f bpm  sure %d  %4.1fs  %s" % (i + 1, len(songs), nm, r["bpm"], r["sure"], time.time() - t, T.get(nm, "")[:50])); save()
    save(); print("Written: %s (%d songs)" % (a.out, len(done)))
    if bad: print("Not read:\n  " + "\n  ".join(bad))
if __name__ == "__main__": main()
