"""jit.py <log> [first tic]: how still a joint is. For every pair that should be joined, the point of the one that stays nearest a point of the other
over all frames, and how far they part (mm); and how much each joint shakes against the torso from frame to frame (mm, second difference)"""
import sys, numpy as np, collections
MM = 1000 / 34.0
def load(p, t0=0):
    F = collections.OrderedDict()
    for l in open(p, errors='replace'):
        w = l.split()
        if len(w) < 21: continue
        try: fr, tic, f, kind, who, i = int(w[0]), int(w[1]), float(w[2]), w[3], w[4], int(w[5]); m = np.array([float(x) for x in w[6:18]]).reshape(4, 3); c = np.array([float(x) for x in w[18:21]])
        except ValueError: continue
        if tic < t0: continue
        M = np.eye(4); M[:3, 0], M[:3, 1], M[:3, 2], M[:3, 3] = m; F.setdefault(fr, dict(cam=c, f=f, tic=tic))[(kind, who, i) if kind == 'H' else ('C','C') if kind == 'C' else ((kind, who, i // 64) if who.endswith('HeldShow') else (kind, who))] = M
    return F
def joint(F, a, b):
    """the point p of a and q of b that stay together best: rms and worst distance, in mm"""
    A = []; B = []; fr = [k for k, v in F.items() if a in v and b in v]
    if len(fr) < 20: return None
    for k in fr:
        Ma, Mb = F[k][a], F[k][b]; inv = np.linalg.inv(Mb); R = inv @ Ma
        A.append(np.hstack([R[:3, :3], -np.eye(3)])); B.append(-R[:3, 3])
    x, *_ = np.linalg.lstsq(np.vstack(A), np.concatenate(B), rcond=1e-6); d = []
    for k in fr: d.append(np.linalg.norm((F[k][a] @ np.append(x[:3], 1))[:3] - (F[k][b] @ np.append(x[3:], 1))[:3]) * MM)
    d = np.array(d); return len(fr), float(np.sqrt((d ** 2).mean())), float(d.max())
def shake(F, a, ref):
    ks = list(F); P = {}
    for k in ks:
        if a in F[k] and (ref == 'cam' or ref in F[k]): P[k] = (F[k][a][:3, 3] - F[k]['cam']) if ref == 'cam' else (np.linalg.inv(F[k][ref]) @ F[k][a][:, 3])[:3] * np.linalg.norm(F[k][ref][:3, 0])
    d = [np.linalg.norm(P[k + 1] - 2 * P[k] + P[k - 1]) * MM for k in P if k - 1 in P and k + 1 in P]
    return (len(d), float(np.sqrt(np.mean(np.square(d)))), float(max(d))) if d else None
if __name__ == '__main__':
    F = load(sys.argv[1], int(sys.argv[2]) if len(sys.argv) > 2 else 0); K = collections.Counter(k for v in F.values() for k in v if isinstance(k, tuple))
    print(len(F), 'frames'); H = [k for k in K if k[0] == 'H']; W = [k for k in K if k[0] == 'W']
    tor = next((k for k in W if k[1].endswith('AvTorso') or k[1].endswith('AV_Torso')), None)
    for k, n in sorted(K.items(), key=str): print('  ', k, n)
