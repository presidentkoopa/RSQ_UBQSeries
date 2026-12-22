import sys; sys.path.insert(0,'/home/claude/pcrig'); from jit import *
# cmpj.py <first tic> <log>... : the gap at each wrist, and how much each elbow and shoulder shakes
for n in sys.argv[2:]:
    F = load('/home/claude/pcrig/log/%s.txt' % n, int(sys.argv[1])); ks = {k for v in F.values() for k in v if isinstance(k, tuple)}
    c = lambda e: next((k for k in ks if k[0] == 'W' and k[1].endswith(e)), None)
    print('==', n, len(F), 'frames')
    for s in 'RL':
        fa, h, ua = c('FArm' + s), c('Hand' + s), c('UArm' + s)
        if fa and h:
            j = joint(F, fa, h); print('  %s wrist to hand: %s' % (s, 'usually %.0f mm apart, worst %.0f' % (j[1], j[2]) if j else 'never seen together'))
        for nm, k in (('elbow', fa), ('shoulder', ua)):
            if k: q = shake(F, k, 'cam'); print('    %s %s shakes %.1f mm, worst %.0f' % (s, nm, q[1], q[2]) if q else '    -')
