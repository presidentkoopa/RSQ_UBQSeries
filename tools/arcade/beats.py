#!/usr/bin/env python3
"""TOOL ONLY. HOW FAST OUR OWN SONGS GO, for whoever dances to them (dance.zs). A script cannot hear, so it is measured here and written down.

    python3 tools/arcade/beats.py          reads every song in ArcadeSystems/music, writes ArcadeSystems/zscript/rsqas/beats.zs, and says how sure it is

A song: beats a minute, where the first beat of a bar is, where it goes back to and from where (the ogg's LOOP_START and LOOP_END; else the whole of it), and for each bar
of four how lively it is: 0 quiet, 1 as it mostly is, 2 at its fullest. Where a song goes round a whole number of beats must fit into the round: that makes the tempo exact."""
import os, re, subprocess, sys
import numpy as np
R = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..')); M = R + '/ArcadeSystems/music'; OUT = R + '/ArcadeSystems/zscript/rsqas/beats.zs'
SR, HOP, N = 22050, 256, 1024


def measure(f):
    a = np.frombuffer(subprocess.run(['ffmpeg', '-v', 'error', '-i', f, '-ac', '1', '-ar', str(SR), '-f', 'f32le', '-'], stdout=subprocess.PIPE, check=True).stdout, np.float32); long1 = len(a) / SR
    p = subprocess.run(['ffprobe', '-v', 'error', '-show_entries', 'stream=sample_rate:stream_tags:format_tags', f], stdout=subprocess.PIPE, text=True, check=True).stdout
    rate = int(re.search(r'sample_rate=(\d+)', p)[1]); g = lambda k: re.search(r'(?i)TAG:%s=(\d+)' % k, p); l0, l1 = (int(g('LOOP_START')[1]) / rate, int(g('LOOP_END')[1]) / rate) if g('LOOP_START') and g('LOOP_END') else (0., long1)
    F = np.lib.stride_tricks.sliding_window_view(np.concatenate([np.zeros(N // 2, np.float32), a, np.zeros(N // 2, np.float32)]), N)[::HOP] * np.hanning(N); S = np.log1p(100 * np.abs(np.fft.rfft(F, axis=1)))
    up = np.maximum(0, np.diff(S, axis=0, prepend=S[:1])); smooth = lambda o: np.maximum(0, o - np.convolve(o, np.ones(87) / 87, 'same')); on = smooth(up.sum(1)); low = smooth(up[:, 1:9].sum(1)); t = np.arange(len(on)) * HOP / SR
    pull = lambda o, b: np.exp(-2j * np.pi * t * b / 60) @ o / o.sum()
    B = np.arange(80, 160, .02); r = np.array([abs(pull(on, b)) for b in B]); bpm = B[r.argmax()]; far = r[abs(B - bpm) > 2].max()
    if g('LOOP_START'): n = round(bpm * (l1 - l0) / 60); bpm = n * 60 / (l1 - l0)
    beat = 60 / bpm; first = (-np.angle(pull(on, bpm)) / (2 * np.pi) * beat) % beat; at = lambda o, x: np.interp(x, t, np.convolve(o, np.ones(5) / 5, 'same'))
    ks = np.arange(first, long1 - .1, beat); acc = [at(low, ks[k::4]).mean() + .5 * at(on, ks[k::4]).mean() / on.mean() * low.mean() for k in range(4)]; one = int(np.argmax(acc)); first += one * beat
    bars = [(first + k * 4 * beat, first + (k + 1) * 4 * beat) for k in range(int((long1 - first) / (4 * beat) + .5))]
    loud = np.array([np.sqrt((a[int(x * SR):int(y * SR)] ** 2).mean()) for x, y in bars]); busy = np.array([on[(t >= x) & (t < y)].sum() for x, y in bars]); z = lambda v: (v - np.median(v)) / (v.std() + 1e-9); v = z(loud) + z(busy); v = np.convolve(np.pad(v, 1, 'edge'), [.25, .5, .25], 'valid')
    part = ''.join('0' if q < np.percentile(v, 25) - .02 else '2' if q > np.percentile(v, 70) else '1' for q in v)
    off = np.array([on[(t > k - .06) & (t < k + .06)].max() for k in ks if k > .1]); print('%-14s %.3f a minute (pull %.3f, the next best %.3f), first bar at %.3f s, goes round %.3f..%.3f = %.2f beats, bars by accent %s' % (os.path.basename(f), bpm, r.max(), far, first, l0, l1, (l1 - l0) / beat, np.round(np.array(acc) / max(acc), 2))); print('   ', part, '  beats with something on them: %d%%' % (100 * (off > on.mean()).mean()))
    return 'music/' + os.path.basename(f), bpm, first, l0, l1, part


if __name__ == '__main__':
    Q = [measure(M + '/' + f) for f in sorted(os.listdir(M)) if f.endswith('.ogg')]; row = lambda k, s: ', '.join(s % q[k] for q in Q)
    open(OUT, 'w').write('''// Written by tools/arcade/beats.py out of the songs themselves: do not change it by hand. dance.zs reads it.
class RSQAS_Beats
{
	const SONGS = %d;
	static int Find(String song) { static const String N[] = { %s }; for (int i = 0; i < SONGS; i++) if (N[i] ~== song) return i; return -1; }
	static double Rate(int i) { static const double T[] = { %s }; return T[i]; }                // beats a minute
	static double First(int i) { static const double T[] = { %s }; return T[i]; }                // seconds to the first beat of a bar
	static double From(int i) { static const double T[] = { %s }; return T[i]; }                 // it goes back to here
	static double Till(int i) { static const double T[] = { %s }; return T[i]; }                 // from here
	static String Parts(int i) { static const String P[] = { %s }; return P[i]; }                // a bar each: 0 quiet, 1, 2 at its fullest
}
''' % (len(Q), row(0, '"%s"'), row(1, '%.4f'), row(2, '%.4f'), row(3, '%.4f'), row(4, '%.4f'), row(5, '"%s"')))
