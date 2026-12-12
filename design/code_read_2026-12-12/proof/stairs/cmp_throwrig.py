# TEST ONLY: OLD vs NEW throwrig set A tables side by side (read / leave / landed per case)
import sys, os
D = '/home/claude/proof/stairs/runs/throwrig'
for n in sys.argv[1:] or ['disc', 'saber', 'grenade', 'flare', 'dgrab']:
    rows = {}
    for B in ('OLD', 'NEW'):
        f = os.path.join(D, '%s_%s.txt' % (B, n))
        if not os.path.exists(f): continue
        L = [l for l in open(f) if l.startswith(n + ' ')]
        rows[B] = L
        err = [l for l in open(f) if l.startswith('# ERRORS')]
        if err: print('!!', B, n, 'has ERRORS')
    print('== %s: case | OLD read leave landed | NEW read leave landed' % n)
    for i in range(max(len(r) for r in rows.values())):
        out = []
        for B in ('OLD', 'NEW'):
            l = rows.get(B, [])[i] if i < len(rows.get(B, [])) else ''
            p = l.split('|')
            if len(p) < 4: out.append('?'); continue
            case = p[0][len(n):].strip()
            rd = p[1].split()[0]; lv = p[2].split()[0]; land = p[3].split()[1] if len(p[3].split()) > 1 else p[3].split()[0]
            out.append((case, '%5s %6s %-7s' % (rd, lv, land)))
        print('%-22s | %s | %s' % (out[0][0] if isinstance(out[0], tuple) else '', out[0][1] if isinstance(out[0], tuple) else '?', out[1][1] if len(out) > 1 and isinstance(out[1], tuple) else '?'))
