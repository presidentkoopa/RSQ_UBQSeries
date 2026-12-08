"""RS_VR_Weapons' Model Cards (WMCARD.*) parsed: per gun (WM_<name>) its fields and its parts (part <name> ... end, with dof).
Every point is md3 model space of the card's own mesh (x to the muzzle, y across, z up), as the cards say."""
import os, re
RSW = os.environ.get('RSVP_RSW', '/home/claude/rs_vr_weapons')

def _val(s):
    s = s.strip()
    q = re.findall(r'"([^"]*)"', s)
    if q: return q if len(q) > 1 else q[0]
    parts = [p.strip() for p in s.split(',')]
    try:
        v = [float(p) for p in parts]
        return tuple(v) if len(v) > 1 else v[0]
    except ValueError:
        return s

def load():
    guns = {}
    for f in sorted(os.listdir(RSW)):
        if not f.startswith('WMCARD.') or f == 'WMCARD.txt': continue
        cur = None; stack = []
        for line in open(os.path.join(RSW, f), encoding='utf-8', errors='replace'):
            l = line.split('#')[0].rstrip()
            if not l.strip(): continue
            m = re.match(r'^weapon\s+"WM_(\w+)"', l)
            if m:
                cur = dict(name=m.group(1), file=f, parts={}, grip={}); guns[cur['name']] = cur; stack = [cur]; continue
            if cur is None: continue
            w = l.strip()
            m = re.match(r'^part\s+(\w+)', w)
            if m:
                p = dict(); cur['parts'][m.group(1)] = p; stack = [cur, p]; continue
            if w == 'grip': stack = [cur, cur['grip']]; continue
            m = re.match(r'^(dof|\w+)$', w)
            if w == 'dof' or (m and w not in ('end',) and '=' not in w and len(stack) >= 2 and w in ('dof', 'pivot', 'hinge')):
                d = dict(); stack[-1][w] = d; stack.append(d); continue
            if w == 'end':
                if len(stack) > 1: stack.pop()
                continue
            m = re.match(r'^(\w+)\s*=\s*(.*)$', w)
            if m: stack[-1][m.group(1)] = _val(m.group(2))
    return guns
