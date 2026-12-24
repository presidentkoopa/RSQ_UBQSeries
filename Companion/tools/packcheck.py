#!/usr/bin/env python3
"""packcheck.py <weapon pack.pk3> [another.pk3 ...]: can Rip Van Tear (RSQ Companion) carry this pack's guns?

He reads a weapon pack's own table, the lump RSQCOGUN (Forge2 writes it: python -m forge2.companion, docs/COMPANION_GUNS.md there), and
nothing else of the pack. This reads the same table by the same rules as Companion/zscript/rsqco/guns.zs and says, gun by gun, whether he will
have it, and what is wrong if not. No engine is started. It ends 0 when every gun is good, 1 when something needs a person.
It reads the pack as text: it cannot say how a gun looks in his hands."""
import re, sys, zipfile
DOOM = {'rocket', 'plasmaball', 'bfgball', 'doomimpball', 'arachnotronplasma', 'grenade', 'fastprojectile'}
PLACES = {'muzzle', 'top', 'under', 'side', 'stock', 'mag', 'charm'}

def read(path):
    z = zipfile.ZipFile(path); names = z.namelist(); low = {n.lower() for n in names}
    text = lambda n: z.read(n).decode('latin1')
    nocom = lambda t: re.sub(r'//[^\n]*', '', re.sub(r'/\*.*?\*/', '', t, flags=re.S))
    src = '\n'.join(nocom(text(n)) for n in names if n.lower().endswith(('.zs', '.zsc', '.zc', '.dec', '.acs')) or re.match(r'(?i)(zscript|decorate)(\.\w+)?$', n))
    cls = {m[1].lower(): (m[2] or '').lower() for m in re.finditer(r'(?i)\bclass\s+(\w+)\s*(?::\s*(\w+))?', src)}
    cls.update({m[1].lower(): (m[2] or '').lower() for m in re.finditer(r'(?im)^\s*actor\s+(\w+)\s*(?::\s*(\w+))?', src)})
    body = {}
    for m in re.finditer(r'(?i)\bclass\s+(\w+)[^{;]*\{', src):
        i, d = m.end(), 1
        while d and i < len(src): d += (src[i] == '{') - (src[i] == '}'); i += 1
        body[m[1].lower()] = src[m.end():i]
    md = {}
    for n in names:
        if n.lower().startswith('modeldef'):
            for m in re.finditer(r'(?is)\bmodel\s+"?(\w+)"?\s*\{(.*?)\n\}', nocom(text(n))): md.setdefault(m[1].lower(), []).append(m[2])
    snd = set(re.findall(r'(?m)^\s*(?:\$\w+\s+)?([\w/.\-]+)', '\n'.join(text(n) for n in names if n.lower().startswith('sndinfo')).lower()))
    lumps = [text(n) for n in names if re.match(r'(?i)rsqcogun(\.\w+)?$', n)]
    deep = [n for n in names if re.search(r'(?i)/rsqcogun(\.\w+)?$', n)]
    return dict(low=low, cls=cls, body=body, md=md, snd=snd, lumps=lumps, deep=deep)

def table(s):
    guns, fits, g = [], [], None
    for ln in s.replace('\r', '').split('\n'):
        if '\t' in ln.strip(): guns and guns[-1]['odd'].append('a TAB in the line "%s": he parts words at spaces only' % ln.strip()[:50])
        p = [x for x in ln.split(' ') if x]
        if len(p) < 2 or p[0].startswith('//'): continue
        w = p[0]
        if w in ('gun', 'attach'):
            g = dict(kind=w, cls=p[1], name=p[1], pieces=[], lines={}, mounts=[], odd=[]); (guns if w == 'gun' else fits).append(g); continue
        if g is None: continue
        if w == 'name': g['name'] = (re.findall(r'"([^"]*)', ln) or [p[1]])[0]
        elif w == 'piece': g['pieces'].append(p[1:])
        elif w == 'mount': g['mounts'].append(p[1:])
        else: g['lines'][w] = p[1:]
    return guns, fits

def num(x):
    try: float(x); return True
    except ValueError: return False

def look(g, k):
    """(what stops him having it, what is not right but does not stop him)"""
    stop, odd, L = [], list(g['odd']), g['lines']
    if not g['pieces']: stop.append('it has no "piece" line: nothing to show in his hands')
    for q in g['pieces']:
        c = q[0].lower()
        if c not in k['cls']: stop.append('its piece %s is not a class in this pack' % q[0]); continue
        if c not in k['md']: odd.append('its piece %s has no MODELDEF block: it will not be seen' % q[0]); continue
        for b in k['md'][c]:
            path = (re.findall(r'(?im)^\s*path\s+"([^"]+)"', b) or [''])[0]
            for f in re.findall(r'(?im)^\s*model\s+\d+\s+"([^"]+)"', b):
                f = (path.rstrip('/') + '/' if path else '') + f
                if f.lower() not in k['low']: odd.append('the model of its piece %s is not in the pack: %s' % (q[0], f))
    if g['kind'] == 'attach': return stop, odd
    if g['cls'].lower() not in k['cls']: stop.append('there is no weapon class %s in this pack: you can never be carrying it, so neither can he' % g['cls'])
    r = L.get('rate')
    if not r or not num(r[0]) or float(r[0]) < 1: stop.append('no "rate" (tics from shot to shot)')
    s = L.get('shot') or ['nothing']
    need = dict(hitscan=5, missile=4, melee=4).get(s[0])
    if need is None or len(s) < need: odd.append('no whole "shot" line: he will fire nothing that hurts')
    elif s[0] == 'missile':
        m = s[1].lower()
        if m not in k['cls'] and m not in DOOM: stop.append('its missile %s is not a class in this pack, nor Doom\'s' % s[1])
        elif 'burst' not in s:
            up, seen = m, set()
            while up in k['cls'] and up not in seen: seen.add(up); up = k['cls'][up]
            if up != 'plasmaball' and m not in ('rocket', 'bfgball'):
                odd.append('its missile %s is this pack\'s own and the table does not say whether it explodes. He will hold it within 200 units of you, to be safe. '
                           'Say it on the shot line: "burst <units>", or "burst 0" if it does not' % s[1])
    if s[0] == 'hitscan' and re.search(r'(?i)saw|sword|blade|axe|knife|fist|club|hammer|whip|mace', g['cls'] + g['name']): odd.append('it sounds like a melee weapon but the table has it firing bullets')
    if 'main' not in L or len(L['main']) < 3: odd.append('no "main" line: his right hand is not on it')
    if 'off' not in L or len(L['off']) < 3: odd.append('no "off" line: his left hand is not on it')
    elif len(L['off']) >= 5 and L['off'][3] == 'on' and L['off'][4].lower() not in [q[0].lower() for q in g['pieces']]: odd.append('his left hand rides %s, which is not one of its pieces' % L['off'][4])
    if (not L.get('butt') or float(L['butt'][0]) < .5) and num((L.get('muzzle') or ['0'])[0]) and float((L.get('muzzle') or ['0'])[0]) > 40 and s[0] == 'hitscan' and int(float(s[1])) > 1:
        odd.append('a long shotgun with no stock (butt 0): was it named in --stock? He holds it as if it had a short one')
    so = L.get('sound') or []
    for a, b in zip(so[::2], so[1::2]):
        if b not in ('none', '-') and b.lower() not in k['snd']: odd.append('its %s sound %s is not in this pack\'s SNDINFO' % (a, b))
    if 'fire' not in so[::2]: odd.append('no fire sound')
    return stop, odd

def main(path):
    k = read(path); print('\n%s' % path); bad = 0
    if not k['lumps']:
        print('  NO TABLE. He cannot use any gun of this pack: he keeps his own shotgun.' + (' (There is one in a folder, %s: it must lie at the top.)' % k['deep'][0] if k['deep'] else ''))
        print('  A Forge2 pack gets one from: forge2.companion, run last, on the finished pack.'); return 1
    guns, fits = table('\n'.join(k['lumps']))
    for g in guns + fits:
        stop, odd = look(g, k)
        if g['kind'] == 'gun' or stop or odd: print('  %-8s %s%s (%s)' % ('NO' if stop else 'LOOK' if odd else 'GOOD', '' if g['kind'] == 'gun' else 'attachment ', g['name'], g['cls']))
        for x in stop: print('             %s' % x)
        for x in dict.fromkeys(odd): print('             %s' % x)
        bad += bool(stop or odd)
    seen = [g['cls'].lower() for g in guns]
    for c in {c for c in seen if seen.count(c) > 1}: print('  LOOK     %s is in the table twice' % c); bad += 1
    left = [c for c, b in k['body'].items() if re.search(r'(?i)\bWeapon\.SlotNumber\s+[1-9]', b) and c not in seen]
    if left: print('  NOT HIS  weapons of this pack that are not in the table: %s' % ', '.join(sorted(left)))
    print('  %d guns in the table, %d attachments; %s' % (len(guns), len(fits), 'every one good' if not bad else '%d to look at' % bad)); return 1 if bad else 0

if __name__ == '__main__':
    if len(sys.argv) < 2: print(__doc__); sys.exit(2)
    sys.exit(max(main(p) for p in sys.argv[1:]))
