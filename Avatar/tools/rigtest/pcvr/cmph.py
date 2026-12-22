import sys; sys.path.insert(0,'/home/claude/pcrig'); from jit import *
# cmph.py <first tic> <log>...: arms drawn with the hand (layers), and what stands in the mirror
for n in sys.argv[2:]:
    F = load('/home/claude/pcrig/log/%s.txt' % n, int(sys.argv[1])); K = collections.Counter(k for v in F.values() for k in v if isinstance(k, tuple)); print('==', n, len(F), 'frames')
    H = sorted((k for k in K if k[0] == 'H' and K[k] > len(F) * .5), key=lambda k: k[2]); tor = next((k for k in K if k[0]=='W' and (k[1].endswith('Torso') or k[1].endswith('torso'))), None)
    arm = {k[2] - 71270: k for k in H if 71270 <= k[2] <= 71274}; hands = [k for k in H if k[2] < 71000]
    for i, nm in ((0, 'gun arm shoulder'), (1, 'gun arm elbow'), (2, 'other arm shoulder'), (3, 'other arm elbow')):
        if i in arm:
            q = shake(F, arm[i], 'cam'); print('  %-20s shakes %5.1f mm, worst %4.0f' % (nm, q[1], q[2]) if q else nm)
    for i in (1, 3):
        if i in arm:
            best = sorted(((joint(F, arm[i], h), h) for h in hands if joint(F, arm[i], h)), key=lambda x: x[0][1])[:1]
            for j, h in best: print('  %s to %s %d: %.1f mm apart, worst %.0f' % ('gun wrist' if i == 1 else 'other wrist', h[1], h[2], j[1], j[2]))
    held = [k for k in K if k[0] == 'W' and len(k) == 3 and K[k] > len(F) * .3]
    for s in 'RL':
        fa = next((k for k in K if k[0] == 'W' and k[1].endswith('FArm' + s)), None)
        if fa and held:
            js = [(joint(F, fa, h), h) for h in held]; js = sorted((x for x in js if x[0]), key=lambda x: x[0][1])[:1]
            for j, h in js: print('  IN THE MIRROR %s wrist to what the hand holds: %.0f mm apart, worst %.0f' % (s, j[1], j[2]))
        if fa:
            q = shake(F, fa, 'cam'); print('  in the mirror %s elbow shakes %.1f' % (s, q[1])) if q else None
