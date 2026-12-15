#!/usr/bin/env python3
"""death_frames.py -- which painted tier frames are drawn only by dying / dead states, for build.py.

    python3 -I death_frames.py BD22.pk3 [BD22_VR-Reloaded.pk3] XMVE.pk3 [XMVE addons...]

Reads Brutal Doom 22's and XMVE's DECORATE / ZScript as text (archives are read as data, nothing extracted or run) and
sorts every sprite frame (sprite + frame letter) they draw:

  LIVING  a state reached from a monster's Spawn / See / Missile / Melee / Pain(.*) / Idle / Heal / Active labels by
          goto, fall-through or a label named in a jump, never entering a death label.
  DEATH   everything else: Death(.*), XDeath(.*), Crush, Raise, burn / freeze / gib labels and whatever they
          reach, and every state of a non-monster actor (corpse pieces, gibs, frozen and burnt bodies) or of a -COUNTKILL
          piece out of a body (BD's Dying* / Brutalized* / *LastStand* / Burning* / Dead*_Slumped; a -COUNTKILL piece
          that still A_Chases and is not named as dying, like ArmlessDemon, counts as a monster).

A frame used by any living state keeps its look. A painted frame no state draws (art for unused frames, frozen-death
sprites BD draws from elsewhere) follows the Doom convention: it goes with the nearest referenced frame letter below it in
the same sprite (above, if none below), so frames after the death letters are death frames; a sprite with no living
frame at all is death.

Writes death_frames.txt next to this file: one line per painted sprite, "SPRT <death letters>" (letters may be empty).
build.py leaves a painted frame out of the GLDEFS when every frame letter in its lump name is listed there.
"""
import re, sys, os, zipfile, collections

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.abspath(os.path.join(HERE, '..', '..', '..'))
TIERS = ['green', 'blue', 'purple', 'cyan', 'brown', 'yellow', 'fireblu', 'gray', 'red', 'abyss', 'black', 'white']
PK3NAME = {'fireblu': 'FireBlu'}

SKIPDIR = ('sprites', 'sounds', 'textures', 'graphics', 'music', 'models', 'voxels', 'maps', 'flats', 'acs', 'brightmaps', 'patches', 'hires', 'filter')
BINEXT = re.compile(r'\.(png|lmp|wav|ogg|mp3|flac|wad|o|md3|dmd|kvx|jpg|pcx|tga|bmp|obj|iqm|md2|bin)$', re.I)

def strip(t):
    t = re.sub(r'/\*.*?\*/', lambda m: '\n' * m.group(0).count('\n'), t, flags=re.S)
    return re.sub(r'//[^\n]*', '', t)

HDR = re.compile(r'^\s*(actor|class)\s+"?([\w.\-]+)"?\s*(?::\s*"?([\w.\-]+)"?)?(?:\s+replaces\s+"?[\w.\-]+"?)?', re.I)
STLINE = re.compile(r'^\s*"?([A-Za-z0-9_\-#]{4})"?\s+"?([A-Za-z\[\]\\#^0-9]+)"?\s+(-?\d+|random\s*\()', re.I)
LABEL = re.compile(r'^\s*([\w.]+)\s*:(?!:)\s*')
FLOW = re.compile(r'^\s*(goto|loop|stop|wait|fail)\b\s*([\w.:]+)?(?:\s*\+\s*\d+)?', re.I)

actors = {}   # lower name -> dict(parent, monster(None/True/False), labels: {label: [ (sprite, frames) ]}, edges: {label: set(targets)}, fall: {label: next})
order = []
def parse_text(t, src):
    lines = strip(t).split('\n')
    cur = None; depth = 0; instates = False; sdepth = 0; label = None; pending = []; prevlabel_open = None
    for raw in lines:
        line = raw.strip()
        if not line: continue
        m = HDR.match(line) if depth == 0 else None
        if m:
            name = m.group(2).lower()
            cur = {'parent': (m.group(3) or '').lower(), 'monster': None, 'labels': collections.OrderedDict(), 'edges': collections.defaultdict(set), 'fall': {}, 'src': src, 'name': m.group(2), 'ck': None, 'chase': False}
            if m.group(1).lower() == 'class' and not m.group(3): cur['parent'] = ''
            actors[name] = cur; order.append(cur); instates = False; label = None
        if cur is not None and not instates:
            low = line.lower()
            if re.search(r'(^|[\s;{])monster\s*;?\s*$', low) or re.match(r'^\s*monster\b', low) or '+ismonster' in low: cur['monster'] = True
            if '-ismonster' in low: cur['monster'] = False
            if '-countkill' in low: cur['ck'] = False
            if '+countkill' in low: cur['ck'] = True
            if re.match(r'^\s*states\b', low):
                instates = True; sdepth = depth; label = None; open_labels = []
        if cur is not None and instates:
            body = re.sub(r'^\s*states\b\s*\{?', '', line, flags=re.I) if re.match(r'^\s*states\b', line, re.I) else line
            # labels (possibly several on a line, possibly followed by a state)
            while True:
                lm = LABEL.match(body)
                if not lm or lm.group(1).lower() in ('goto', 'loop', 'stop', 'wait', 'fail'): break
                lab = lm.group(1).lower()
                if open_labels and not ended and lab not in cur['fall'].values():
                    pass
                # fall-through from the previous label block if it did not end
                if label is not None and not ended: cur['fall'][label] = lab
                cur['labels'].setdefault(lab, [])
                if label is not None and not ended and not cur['labels'][label] and False: pass
                label = lab; ended = False
                body = body[lm.end():]
            if label is not None and body.strip():
                fm = FLOW.match(body)
                if fm:
                    ended = True
                    if fm.group(1).lower() == 'goto' and fm.group(2):
                        tgt = fm.group(2).lower()
                        if '::' in tgt: tgt = tgt.split('::')[1]
                        cur['edges'][label].add(tgt)
                else:
                    if re.search(r'\bA_(Chase|Wander|VileChase)\b', body, re.I): cur['chase'] = True
                    sm = STLINE.match(body)
                    if sm:
                        spr, fr = sm.group(1).upper(), sm.group(2).upper()
                        cur['labels'][label].append((spr, fr))
                    for s in re.findall(r'"([\w.]+)"', body):
                        cur['edges'][label].add('?' + s.lower())   # a string arg: an edge if it names a label
        # brace depth
        depth += line.count('{') - line.count('}')
        if instates and depth <= sdepth and '}' in line: instates = False
        if depth <= 0: depth = 0

def read_archives(ARCH):
    for a in ARCH:
      z = zipfile.ZipFile(a)
      for info in z.infolist():
          fn = info.filename
          if info.is_dir() or info.file_size > 8_000_000: continue
          lowfn = fn.lower()
          if lowfn.startswith(SKIPDIR) or BINEXT.search(lowfn) or lowfn.endswith('.wad'): continue
          t = z.read(info).decode('latin-1')
          if not re.search(r'^\s*(actor|class)\s', t, re.I | re.M): continue
          parse_text(t, a.split('/')[-1] + ':' + fn)

def chain(d):
    seen = [d]; n = d['parent']; names = {d['name'].lower()}
    while n and n in actors and n not in names:
        names.add(n); seen.append(actors[n]); n = actors[n]['parent']
    return seen, n

def is_monster(n):
    c, top = chain(n)
    for x in c:
        if x['monster'] is not None: return x['monster']
    return top in ('doomimp', 'zombieman', 'shotgunguy', 'chaingunguy', 'demon', 'spectre', 'cacodemon', 'baronofhell', 'hellknight',
                   'lostsoul', 'painelemental', 'revenant', 'fatso', 'arachnotron', 'archvile', 'cyberdemon', 'spidermastermind', 'wolfensteinss', 'commanderkeen', 'bossbrain')

DEATHPAT = re.compile(r'death|dead|dying|die|corpse|gib|crush|raise|burn|frozen|freeze|ice\b|^ice|disinteg|desinteg|xdeath|ressurect|resurrect|revive|massacre|killme|vanish|gore|decap|headless|bisect|torso|crawl|laststand|stealth', re.I)
DYINGNAME = re.compile(r'dying|dead|brutaliz|burning|falling|laststand|saci|gothisleg|lostteeth|lost(his)?head|headshot|slumped|impaled|fatalit|bleed|guts|collaps|carboni|frozen|corpse|gib', re.I)
LIVEROOTS = ('spawn', 'see', 'missile', 'melee', 'pain', 'idle', 'heal', 'active', 'inactive', 'greetings', 'yes', 'no', 'follow')

def countkill(n):
    c, top = chain(n)
    for x in c:
        if x['ck'] is not None: return x['ck']
    return is_monster(n)

def resolved(n):
    c, _ = chain(n)
    labels, edges, fall = {}, collections.defaultdict(set), {}
    for a in reversed(c):
        for k, v in a['labels'].items():
            labels[k] = v; edges[k] = set(a['edges'].get(k, ())); fall.pop(k, None)
            if k in a['fall']: fall[k] = a['fall'][k]
    return labels, edges, fall

def deathlabel(l):
    root = l.split('.')[0]
    if root in ('pain',): return False
    return bool(DEATHPAT.search(l))

def classify_states():
    live = collections.defaultdict(set); dead = collections.defaultdict(set)   # (sprite, frameletter) -> set(actor)
    for n in order:
        labels, edges, fall = resolved(n)
        mon = is_monster(n)
        if mon and not countkill(n):
            # a piece that came out of a body (BD's Dying*/Brutalized*/LastStand*/Burning*/Dead*_Slumped... all -COUNTKILL):
            # dying, unless it still chases and is not named as a dying piece (ArmlessDemon, RevenantU, friends)
            ch = any(x['chase'] for x in chain(n)[0])
            if not ch or DYINGNAME.search(n['name']): mon = False
        livelabs = set()
        if mon:
            stack = [l for l in labels if (l.split('.')[0] in LIVEROOTS) and not deathlabel(l)]
            while stack:
                l = stack.pop()
                if l in livelabs or l not in labels: continue
                livelabs.add(l)
                nxt = set()
                for e in edges.get(l, ()):
                    e2 = e[1:] if e.startswith('?') else e
                    if e2 in labels: nxt.add(e2)
                if l in fall: nxt.add(fall[l])
                for t in nxt:
                    if not deathlabel(t): stack.append(t)
        for l, sts in labels.items():
            tgt = live if l in livelabs else dead
            for spr, fr in sts:
                if spr in ('TNT1', '####', '----') or '#' in spr: continue
                for ch in fr:
                    if ch in '#^': continue
                    tgt[(spr, ch)].add(n['name'] + '/' + l)


    return live, dead


def painted():
    """sprite -> set of frame letters that have a painted lump in any tier pack"""
    out = collections.defaultdict(set)
    for c in TIERS:
        p = os.path.join(REPO, 'pk3', 'RSQ_BDXMTiers_%s.pk3' % PK3NAME.get(c, c.capitalize()))
        if not os.path.isfile(p): continue
        for n in zipfile.ZipFile(p).namelist():
            if not n.lower().endswith('.png') or not n.startswith('rsrecolour/'): continue
            l = n.split('/')[-1][:-4].upper()
            out[l[:4]].add(l[4])
            if len(l) >= 8: out[l[:4]].add(l[6])
    return out

def main():
    read_archives(sys.argv[1:])
    live, dead = classify_states()
    pf = painted()
    lines, nd, nl, nu = [], 0, 0, 0
    for spr in sorted(pf):
        ref = {}
        for ch in set(f for s, f in list(live) + list(dead) if s == spr):
            ref[ch] = (spr, ch) in live
        anylive = any(ref.values())
        deadl = []
        for ch in sorted(pf[spr]):
            if ch in ref: isdead = not ref[ch]
            elif not anylive: isdead = True; nu += 1
            else:
                nu += 1
                below = [c for c in ref if c < ch]; above = [c for c in ref if c > ch]
                near = max(below) if below else min(above)
                isdead = not ref[near]
            if isdead: deadl.append(ch); nd += 1
            else: nl += 1
        lines.append('%s %s' % (spr, ''.join(deadl)))
    with open(os.path.join(HERE, 'death_frames.txt'), 'w', newline='\n') as f:
        f.write('# GENERATED by death_frames.py from: %s\n' % ', '.join(os.path.basename(a) for a in sys.argv[1:]))
        f.write('# painted sprite <space> its death-only frame letters (build.py gives these frames no tier look)\n')
        f.write('\n'.join(lines) + '\n')
    print("%d painted sprites: %d frame letters death-only, %d living (%d letters no state draws: by the Doom convention)" % (len(pf), nd, nl, nu))

if __name__ == '__main__':
    main()
