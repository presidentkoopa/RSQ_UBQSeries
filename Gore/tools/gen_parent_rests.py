#!/usr/bin/env python3
"""gen_parent_rests.py -- RSQ Optimization for games not built on Brutal Doom: what may sleep in each, read from its packs.

Owner 2026-12-22: RSQ Optimization on Castlevania, Venturous, Wardusted, Golden Souls 1 and 2, Aliens Eradication and
Ashes (2063 Enriched, Afterglow, Hard Reset). None is built on Brutal Doom, so nothing of theirs is replayed. The rig
showed what they share: most of what ticks is standing still (Golden Souls 2 MAP17: 5,117 of 5,928 actors on a -1
frame; Castlevania MAP01: 1,540 of 1,790), and torches, candles and lanterns that only change frame.

One line a class, by what its own actor may do (zscript/rsqgo/prests.zs):
  1  sleep through a timed frame of 8+ tics (not SOLID: a gib, a casing, a blood spot)
  2  sleep on a -1 frame (scenery, wrecks, gibs)
  4  sleep in a loop of frames with no action: every such loop the class has; the manager shows the frames on time
  8  the same, only the loop its Spawn state runs into (its other loops do something)

NEVER A CLASS THAT
  * is a monster, item, weapon, player, light, or comes from an engine class with a Tick of its own (or the mod's);
  * looks for or chases a target, is PUSHABLE, SPECIAL, FLOATBOB or a particle fountain;
  * a script could look for: its name (or an ancestor's) stands in the game's compiled ACS or in an A_CheckProximity,
    a ThinkerIterator or a ThingCountName. A sleeping actor is in a list those searches do not walk.
Actors with a TID or a master are left awake at run time for the same reason (ACS moves by TID, A_KillChildren).
A loop is taken only when its frames carry the same GLDEFS light, no state light, and no MODELDEF model (a model is
interpolated from the running state).

  usage: python3 -I Gore/tools/gen_parent_rests.py <game folder> <qzdoom.pk3> <lights.pk3>
  <game folder> holds the packs under the names in GAMES. Writes zscript/rsqgo/parents_rests.zs and
  generated/parent_rests_<game>.txt.
"""
import collections
import os
import re
import struct
import sys
import zipfile

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import decorate  # noqa: E402
import gen_parent_blood as gb  # noqa: E402

GORE = os.path.dirname(HERE)
OUT_ZS = os.path.join(GORE, 'zscript', 'rsqgo', 'parents_rests.zs')
REST_MIN = 8                    # prests.zs PR_MIN2
# key, title, packs in load order (the map pack last: its scripts are read, too), preferred marker
GAMES = (
    ('CV', "Castlevania: Simon's Destiny", ('cv.ipk3',), 'CVGrass1'),
    ('VENT', 'Venturous 1.7.2', ('vent.pk3',), 'EbuGogo'),
    ('WARD', "Wardust's Rogue Rebel 10_06_2024", ('ward.pk3',), 'SHORETrooper'),
    ('GS1', 'Golden Souls 1.4', ('gs1.pk3',), 'YoshiFlower'),
    ('GS2', 'Golden Souls 2 1.4', ('gs2.pk3',), 'ForestBush1'),
    ('AE', 'Aliens Eradication 2.0', ('ae.pk3', 'aevr.pk3', 'ae2014.pk3', 'aemap.wad'), 'EradicationBox'),
    ('ASH1', 'Ashes 2063 Enriched 2.23', ('ash1.pk3', 'ash1fd.pk3'), ''),
    ('ASH2', 'Ashes Afterglow 1.16', ('ash2.pk3',), 'FloraWitchesLantern1'),
    ('ASH3', 'Ashes Hard Reset 1.05', ('ash3.pk3',), ''),
    ('LD', 'LegenDoom 3.0', ('ld.pk3',), ''),
)
# flown straight, harming nothing: their end is one trace, their flight the engine's cheapest (prests.zs PrStreak)
# (Aliens Eradication's beacon beams were tried and left: they live 4 tics, so the trace costs what it saves)
# a thing that asks the whole map for a player within 96 units every three tics, by hand (flecks.zs PxTick)
PROX = ('SearchlightEffect',)
STREAKS = {'VENT': ('Speedline',)}
# makers taken by hand: Aliens Eradication's steam jets (their bursts are heard, so only the steady ones rest, lfx.zs)
# and the rain
MAKERS = ('SteamSpawner', 'RainSpawner')
# never dropped, whatever they look like: what a script may put down once, and what is drawn on the player's own screen
KEEP_RE = re.compile(r'spawner|emitter|title|sollight|flashlight|laserdot|lanternglow', re.I)
# a puff that makes a trail of itself every tic: 324 objects a shot, drawn as seven light sprites (lfx.zs)
PUFFS = {'WARD': ('ShotSmoke',)}
# head hitboxes that warp onto their master every tic (upkeep.zs HbTick): parked while the monster stands still
HEADS = {'VENT': ('HeadshotHitbox', 'HeadshotHitboxHigher', 'HeadshotHitboxHigherRiccochet', 'FlamerTankHitbox')}
NO_KINDS = ('inventory', 'playerpawn', 'dynamiclight', 'sectoraction', 'mapspot', 'ambientsound', 'soundsequence',
            'particlefountain', 'skypicker', 'skyviewpoint', 'interpolationpoint', 'pathfollower', 'decal', 'mapmarker',
            'movingcamera', 'securitycamera', 'aimingcamera', 'switchabledecoration', 'bridge', 'custombridge', 'spark',
            'actormover', 'patrolpoint', 'specialspot', 'bosstarget', 'bossbrain', 'camera', 'stackpoint')

# includes named by lump, without the file's extension (Golden Souls: #include DEC_PROP for dec_prop.txt)
if not getattr(decorate.Pk3, '_rsqgo_inc', False):
    _res = decorate.Pk3.resolve_include

    def _res_lump(self, inc, cur):
        r = _res(self, inc, cur)
        if r:
            return r
        k = inc.replace('\\', '/').lower()
        for n in sorted(self.names):
            if '/' not in n and n.split('.', 1)[0] == k:
                return n
        return None
    decorate.Pk3.resolve_include = _res_lump
    decorate.Pk3._rsqgo_inc = True


# a map pack's own DECORATE (Aliens Eradication's mapset: its work lights, chairs and bins)
if not getattr(decorate.Pk3, '_rsqgo_wad', False):
    _init, _readp = decorate.Pk3.__init__, decorate.Pk3.read

    def _init_wad(self, path, short):
        if not path.lower().endswith('.wad'):
            self.wad = None
            _init(self, path, short)
            return
        self.path, self.short, self.z, self.wad, self.names = path, short, None, {}, {}
        for n, b in wad_lumps(open(path, 'rb').read()):
            if n not in ('things', 'linedefs', 'sidedefs', 'vertexes', 'segs', 'ssectors', 'nodes', 'sectors', 'reject',
                         'blockmap', 'behavior', 'textmap', 'znodes'):
                k = n
                while k in self.wad:            # several DECORATE lumps: all are read
                    k = 'decorate.%d' % len(self.wad) if n == 'decorate' else k + '~'
                self.wad[k] = b
                self.names[k] = k

    def _read_wad(self, lname):
        return _readp(self, lname) if self.wad is None else self.wad[lname].decode('latin-1')
    decorate.Pk3.__init__ = _init_wad
    decorate.Pk3.read = _read_wad
    decorate.Pk3._rsqgo_wad = True


# an actor's own text, for the properties decorate.py does not keep (Damage, the sounds)
if not getattr(decorate.Actor, '_rsqgo_raw', False):
    _pb = decorate.Actor._parse_body

    def _pb_raw(self, body):
        self.raw = body
        _pb(self, body)
    decorate.Actor._parse_body = _pb_raw
    decorate.Actor._rsqgo_raw = True

# ---- owner 2026-12-22 03:22 ("why didn't we change our parameters?"): what nobody can see is not made
SHOW_OK = re.compile(r'^(A_FadeOut|A_FadeIn|A_FadeTo|A_SetTranslucent|A_SetTransparent|A_SetScale|A_SetRoll|A_SetAngle|A_SetPitch|A_Jump|A_JumpIf|'
                     r'A_ChangeVelocity|A_ScaleVelocity|A_Gravity|A_NoGravity|A_LowGravity|A_Stop|A_SetGravity|A_BishopMissileWeave|'
                     r'ThrustThingZ|ThrustThing|A_CheckFloor|A_Fall|A_NoBlocking|A_Weave)\b', re.I)
SPAWN_ANY = re.compile(r'\b(A_SpawnItemEx|A_SpawnItem|A_CustomMissile|A_SpawnProjectile|A_SpawnDebris|A_TossGib|A_SpawnParticle)\s*\(\s*"?([^",)]*)', re.I)
SHOW_LIFE = 200                 # tics: longer than this and someone may walk up to it


def raw_prop(w, k, name):
    """A property's text from the nearest class that sets it, or None."""
    for c in w.chain(k):
        m = re.search(r'(?im)^\s*%s\s*\(?\s*("?[^\n"]*"?)' % name, decorate.strip_comments(w.cls[c].raw))
        if m:
            return m.group(1).strip().strip('"').strip()
    return None


def show_only(w, k, gl, eng, show=()):
    """'' when the class is a short-lived thing made only to be looked at, else why not."""
    fl = w.flags(k)
    if fl.get('ismonster') or fl.get('shootable') or fl.get('solid') or fl.get('special') or fl.get('countkill'):
        return 'solid, shootable or a monster'
    if not (fl.get('missile') or fl.get('noblockmap') or fl.get('nointeraction') or fl.get('noclip') or fl.get('nogravity')
            or fl.get('clientsideonly')):
        return 'a thing of its own'
    d = raw_prop(w, k, 'damage')
    if d and not re.match(r'^[(\s]*0[)\s]*$', d) and fl.get('missile'):
        return 'it damages'
    for snd in ('seesound', 'deathsound', 'activesound', 'bouncesound'):
        v = raw_prop(w, k, snd)
        if v and v.lower() not in ('null', 'none', '', 'misc/null'):
            return 'it is heard (%s)' % snd
    if fl.get('seekermissile'):
        return 'it seeks'
    st = gb.chain_states(w, k)
    if not st:
        return 'no states'
    life, lit = 0, False
    for c, s in st:
        a = s.get('action', '').strip()
        m = SPAWN_ANY.match(a) if a else None
        if m and m.group(2).lower() in show:
            pass                    # it makes only such things itself (a smoke puff, a blood hit)
        elif a and not SHOW_OK.match(a):
            return 'it does something (%s)' % a[:40]
        if s['tics'][0] < 0:
            if fl.get('missile') and not fl.get('nogravity') and w.find_label(k, 'death'):
                life += 35          # the frame it falls in; it ends where it lands
                continue
            return 'it stays'
        life += s['tics'][1]
        lit |= bool(lights_of(gl, k, s))
    if life > SHOW_LIFE:
        return 'it lives %d tics' % life
    # a loop with nothing that ends it never goes away (A_FadeOut ends it; a falling missile leaves its
    # flight where it lands). What makes other things may not loop at all
    idx = {id(x): (c, i) for c in w.chain(k) if w.cls[c].states for i, x in enumerate(w.cls[c].states.S)}
    sp = w.find_label(k, 'spawn')
    flight = cycle_from(w, (sp[0], sp[1][1])) if sp and sp[1][0] == 'idx' else None
    for c, s in st:
        cy = cycle_from(w, idx.get(id(s)))
        if cy and any(SPAWN_ANY.match(x.get('action', '').strip()) for _, x in st):
            return 'it stays (a loop that makes things)'
        if not cy or any(re.match(r'A_FadeOut\b', w.cls[d].states.S[i].get('action', '').strip(), re.I) for d, i in cy):
            continue
        if fl.get('missile') and w.find_label(k, 'death') and flight and set(cy) == set(flight):
            continue
        return 'it stays (a loop)'
    return 'LIT' if lit else ''


def emitter(w, k, show, gl):
    """('', kinds of child) when all the class does is make things to look at, over and over; else why not."""
    st = gb.chain_states(w, k)
    kids = set()
    for c, s in st:
        a = s.get('action', '').strip()
        if not a:
            continue
        m = SPAWN_ANY.match(a)
        if m:
            kids.add(m.group(2).lower())
        elif re.match(r'^A_PlaySoundEx\s*\(\s*"[^"]*"\s*,\s*"[^"]*"\s*,\s*1\b', a, re.I):
            continue                # a looping sound: it plays on while its maker rests
        elif not SHOW_OK.match(a) and not re.match(r'^random\b', a, re.I):
            return 'it does something else (%s)' % a[:40], kids
    if not kids:
        return 'it makes nothing', kids
    lit = {x for x in kids if x in w.cls and any(lights_of(gl, x, s) for _, s in gb.chain_states(w, x))}
    for x in kids:
        if x in show:
            continue
        if x in lit and x in w.cls:
            f = w.flags(x)
            d = raw_prop(w, x, 'damage')
            if f.get('missile') and f.get('nogravity') and (not d or re.match(r'^[(\s]*0', d)):
                continue
        return 'it makes %s' % x, kids
    if any(s['tics'][0] < 0 for _, s in st):
        return 'it comes to rest', kids
    return '', (kids, bool(lit))


# ---- owner 2026-12-22 06:55 (his answers): visible blood and sparks drawn as light sprites, a close match; and idle
# monsters far away and out of sight look for the player less often
def flier(w, k, gl):
    """'' when a look-only class just flies, falls and plays frames: lfx.zs can draw it from its own states."""
    fl = w.flags(k)
    if k.lower().startswith('strobe'):
        return 'a beacon beam'
    if not fl.get('missile') or fl.get('nointeraction'):
        return 'no flight'
    life = 0
    for c, s in gb.chain_states(w, k):
        if s.get('action', '').strip():
            return 'an action'
        if lights_of(gl, k, s):
            return 'a light'
        if s['tics'][0] != s['tics'][1]:
            return 'random tics'
        life += max(0, s['tics'][0])
    if life > 60:
        return 'it lies a while'
    d = w.find_label(k, 'death')
    if d and d[1][0] == 'idx':
        t = 0
        for i in range(d[1][1], len(w.cls[d[0]].states.S)):
            x = w.cls[d[0]].states.S[i]
            t += 1000 if x['tics'][0] < 0 else x['tics'][0]
            if x.get('flow') or x.get('next') is None or t > 60:
                break
        if t > 60:
            return 'it lies a while'
    if raw_prop(w, k, 'bouncetype') and not re.match(r'(?i)(doom|hexen|heretic|none)', raw_prop(w, k, 'bouncetype')):
        return 'bounces its own way'
    return ''


def slow_looker(w, k):
    """A monster whose idle loop does its looking every tic or two."""
    sp = w.find_label(k, 'spawn')
    cy = cycle_from(w, (sp[0], sp[1][1])) if sp and sp[1][0] == 'idx' else None
    if not cy:
        return False
    S = [w.cls[d].states.S[i] for d, i in cy]
    acts = [s.get('action', '').strip() for s in S]
    if not any(re.match(r'A_Look', a, re.I) for a in acts):
        return False
    if any(re.match(r'(A_Wander|A_Chase|A_PlaySound|A_StartSound|A_SetSpecial|ACS_)', a, re.I) for a in acts):
        return False
    n = sum(1 for a in acts if a)
    return sum(max(0, s['tics'][0]) for s in S) <= 2.5 * n


def wad_lumps(b):
    if len(b) < 12 or b[1:4] != b'WAD':
        return
    n, o = struct.unpack('<ii', b[4:12])
    for i in range(min(n, (len(b) - o) // 16)):
        p, s = struct.unpack('<ii', b[o + 16 * i:o + 16 * i + 8])
        yield b[o + 16 * i + 8:o + 16 * i + 16].rstrip(b'\0').decode('latin-1').lower(), b[p:p + s]


def text_and_acs(paths):
    """(gldefs texts, modeldef texts, decorate+zscript text, the words inside every compiled ACS lump)"""
    gl, md, code, words = [], [], [], set()
    text_and_acs.finds = finds = set()      # what a script may LOOK for by name (2026-12-22): see finders()

    def acs(b, lib=False):
        for m in re.finditer(rb'[A-Za-z0-9_\-+. ]{3,64}', b):
            words.add(m.group(0).decode('latin-1').strip().lower())
            if not lib:
                finds.add(m.group(0).decode('latin-1').strip().lower())
    for p in paths:
        if p.lower().endswith('.wad'):
            for n, b in wad_lumps(open(p, 'rb').read()):
                if n == 'behavior':
                    acs(b)
                elif n == 'gldefs':
                    gl.append(b.decode('latin-1'))
            continue
        z = zipfile.ZipFile(p)
        # Most names in a script are what it gives, takes, checks or spawns; an actor asleep is only missed by a script that
        # COUNTS or looks by class name. A library whose source is in the pack says which those are; a map's own script, or
        # a library with no source here, may look for any name in it.
        srcs = {}
        for n in z.namelist():
            if z.getinfo(n).file_size < 1000000 and not n.lower().endswith(('.png', '.ogg', '.wav', '.mp3', '.wad')):
                b = z.read(n)
                if b'\0' not in b[:500] and re.search(rb'(?im)#include\s+"zcommon|#library|^\s*(strict\s+)?script\s+["\d(]', b):
                    srcs[re.sub(r'\.\w+$', '', n.lower().rsplit('/', 1)[-1])] = b.decode('latin-1')
        for t in srcs.values():
            for m in re.finditer(r'(?i)\b(ThingCountName\w*|CheckProximity|CheckActorClass)\s*\(([^;]*)', decorate.strip_comments(t)):
                finds.update(x.lower() for x in re.findall(r'"([^"]+)"', m.group(2)))
                if m.group(1).lower() != 'checkactorclass' and not re.search(r'"', m.group(2)):
                    finds.add('*' + m.group(2)[:60])
        for n in z.namelist():
            ln = n.lower()
            base = ln.rsplit('/', 1)[-1]
            if ln.startswith('acs/'):
                acs(z.read(n), re.sub(r'\.\w+$', '', base) in srcs)
            elif ln.endswith('.wad'):
                for m, b in wad_lumps(z.read(n)):
                    if m == 'behavior':
                        acs(b)
            elif base.startswith(('gldefs', 'doomdefs', 'lights')) or 'gldef' in ln:
                gl.append(z.read(n).decode('latin-1'))
            elif base.startswith('modeldef'):
                md.append(z.read(n).decode('latin-1'))
            elif not re.search(r'\.(png|jpe?g|ogg|mp3|wav|flac|md3|md2|obj|iqm|lmp|voc|kvx|mid|it|xm|s3m|o|ttf)$', ln) \
                    and z.getinfo(n).file_size < 3000000:
                b = z.read(n)
                if b'\0' not in b[:2000]:
                    code.append(b.decode('latin-1'))
    return gl, md, '\n'.join(code), words


def gl_lights(texts):
    """class -> {frame key ('SHRT' or 'SHRTA'): sorted lights}"""
    out = {}
    for t in texts:
        t = decorate.strip_comments(t)
        for m in re.finditer(r'\bobject\s+"?([\w.+\-]+)"?\s*\{', t, re.I):
            j = decorate.match_brace(t, m.end() - 1)
            d = out.setdefault(m.group(1).lower(), {})
            for f in re.finditer(r'\bframe\s+"?([^\s"{]+)"?\s*\{([^}]*)\}', t[m.end():j], re.I):
                d.setdefault(f.group(1).upper(), []).extend(x.lower() for x in re.findall(r'\blight\s+"?([\w.\-]+)', f.group(2), re.I))
    return out


def lights_of(gl, k, s):
    d = gl.get(k)
    if not d:
        return ()
    return tuple(sorted(d.get(s['sprite'][:4], []) + d.get(s['sprite'][:4] + s['frame'], [])))


def step(w, d, i):
    """The state the flow runs on to, or None."""
    st = w.cls[d].states
    nx = st.nxt[i]
    if nx[0] == 'seq':
        return (d, i + 1) if i + 1 < len(st.S) else None
    if nx[0] == 'loop':
        return (d, nx[1])
    if nx[0] == 'wait':
        return (d, i)
    if nx[0] == 'goto':
        g = w.goto(d, nx[1])
        return None if g is None or g[0] == 'flow' else g
    return None


def cycle_from(w, n):
    seen, order = {}, []
    while n is not None and n not in seen:
        d, i = n
        if i < 0 or i >= len(w.cls[d].states.S):
            return None
        s = w.cls[d].states.S[i]
        if s['tics'] == (-1, -1):
            return None
        seen[n] = len(order)
        order.append(n)
        n = step(w, d, i)
    return None if n is None else order[seen[n]:]


def plain_cycle(w, k, cyc, gl, modelled):
    """Why this loop may not sleep, or '' when it may."""
    S = [w.cls[d].states.S[i] for d, i in cyc]
    if any(s.get('action', '').strip() for s in S):
        return 'an action in its loop (%s)' % next(s['action'].strip()[:40] for s in S if s.get('action', '').strip())
    if any(s['tics'][0] != s['tics'][1] for s in S):
        return 'random tics'
    if any(s['tics'][0] < 1 for s in S):
        return 'a 0-tic frame in its loop'
    if len(S) > 64:
        return 'a loop of over 64 frames'
    looks = {(s['sprite'], s['frame']) for s in S}
    if len(looks) > 1:
        if len({s['bright'] for s in S}) > 1:
            return 'bright and dark frames'
        if len({lights_of(gl, k, s) for s in S}) > 1:
            return 'a light on some frames only'
        if modelled:
            return 'a 3D model (interpolated between frames)'
    if any(not re.match(r'^[A-Z0-9_\[\]\\^]{4}$', s['sprite']) or s['sprite'] in ('####', '----') for s in S):
        return 'a frame that keeps the last sprite'
    return ''


def classify(paths, eng0, lights_pk3):
    packs = [(p, 'P%d' % i) for i, p in enumerate(paths)]
    w = decorate.World(packs)
    gl_t, md_t, code, words = text_and_acs(paths)
    finds = text_and_acs.finds
    print('      looked for by scripts, no name known:', sorted(x for x in finds if x[0] == '*') or 'none')
    base_gl, _, _, _ = text_and_acs([lights_pk3])
    gl = gl_lights(base_gl + gl_t)
    models = {m.group(1).lower() for t in md_t for m in re.finditer(r'(?im)^\s*model\s+"?([\w.+\-]+)"?\s*\{?', decorate.strip_comments(t))}
    eng = dict(eng0)
    for p, _ in packs:
        if p.lower().endswith('.wad'):
            continue
        z = zipfile.ZipFile(p)
        for n in z.namelist():
            if re.search(r'(\.z[cs]c?|\.zsc|zscript[^/]*)$', n.lower()) or 'zscript' in n.lower():
                try:
                    t = decorate.strip_comments(z.read(n).decode('latin-1'))
                except Exception:
                    continue
                if '\0' in t[:2000]:
                    continue
                for m in re.finditer(r'(?m)^\s*class\s+(\w+)\s*(?::\s*(\w+))?[^{;]*\{', t):
                    j = decorate.match_brace(t, m.end() - 1)
                    eng.setdefault(m.group(1).lower(), ((m.group(2) or '').lower(), t[m.end():j], n))
    ccode = decorate.strip_comments(code)
    named = set()
    for m in re.finditer(r'A_CheckProximity\s*\(\s*"[^"]*"\s*,\s*"([^"]+)"', ccode, re.I):
        named.add(m.group(1).lower())
    for m in re.finditer(r'(?:ThinkerIterator\.Create|ThingCountName|CheckActorClass|CountProximity|A_CountdownArg)\s*\(\s*["\']([^"\']+)', ccode, re.I):
        named.add(m.group(1).lower())
    named.discard('actor')
    # the mod's own classes, then the engine's scenery its maps use
    eworld = {k: v for k, v in eng0.items() if re.search(r'(doom|heretic|hexen|strife)/\w*(decorations|flame|trees|torch)\w*\.zs$', v[2].lower())
              or v[2].lower().endswith('doom/doomdecorations.zs') or re.search(r'doom/doom(ammo|armor|artifacts|health|keys)\.zs$', v[2].lower())}
    for k, (par, body, fn) in eworld.items():
        if k in w.cls:
            continue
        m = re.search(r'(?i)\bdefault\s*\{([^}]*)\}', body)
        st = re.search(r'(?i)\bstates\s*\{(.*)\}', body, re.S)
        a = decorate.Actor(k, par, None, 'engine:' + fn, (m.group(1).replace(';', '\n') if m else '') + '\nstates {\n' +
                           (st.group(1).replace(';', '\n') if st else '') + '\n}\n' if st else (m.group(1).replace(';', '\n') if m else ''))
        w.cls[k] = a
        w.order.append(k)
    rows, take = [], {}
    show, showno, slit = {}, {}, set()
    while True:                     # until no more classes come in by making only such things
        n0 = len(show)
        showno = {}
        for k in w.order:
            if k in show or w.cls[k].source.startswith('engine:') or "'" in w.cls[k].name:
                continue
            ep = w.engine_parent(k)
            eb = next((x for x in NO_KINDS if x in w.chain(k) + gb.engine_chain(eng, ep)), None)
            why = ('a %s' % eb) if eb else 'monster' if gb.engine_monster(eng, ep) else show_only(w, k, gl, eng, show)
            if why in ('', 'LIT') and any(x in named or x in words for x in w.chain(k)):
                why = 'a script looks for it'
            if why in ('', 'LIT') and KEEP_RE.search(k):
                why = 'kept by name'
            if why in ('', 'LIT'):
                show[k] = w.cls[k].name
                if why:
                    slit.add(w.cls[k].name)
            else:
                showno[k] = why
        if len(show) == n0:
            break
    if 'blood' not in w.cls:
        show['blood'] = 'Blood'     # the engine's own hit blood: three frames and gone
    emit = {}
    for k in w.order:
        if k in show or w.cls[k].source.startswith('engine:') or "'" in w.cls[k].name or w.flags(k).get('ismonster') or w.flags(k).get('missile'):
            continue
        ep = w.engine_parent(k)
        if any(x in w.chain(k) + gb.engine_chain(eng, ep) for x in NO_KINDS) or gb.engine_monster(eng, ep):
            continue
        if not (w.flags(k).get('nogravity') or w.flags(k).get('nointeraction')):
            continue                # it hangs where the map put it: anything else may be a ball or a wreck
        why, kids = emitter(w, k, show, gl)
        if not why:
            emit[w.cls[k].name] = (512 if kids[1] else 256, sorted(kids[0]))
    w.fly = sorted(show[k] for k in show if k in w.cls and k not in {x.lower() for v in PUFFS.values() for x in v} and not flier(w, k, gl))
    w.look = sorted(w.cls[k].name for k in w.order if not w.cls[k].source.startswith('engine:') and "'" not in w.cls[k].name
                    and (w.flags(k).get('ismonster') or w.flags(k).get('countkill')) and not w.flags(k).get('dormant') and slow_looker(w, k))
    w.splash = []
    if 'newblood' in w.cls and 'gsbloodpiece' in w.cls:
        kids = [m for _, x in gb.chain_states(w, 'newblood') for m in [SPAWN_ANY.match(x.get('action', '').strip())] if m]
        assert len(kids) == 17 and all(m.group(2).lower() == 'gsbloodpiece' for m in kids), 'NewBlood is not the one lfx.zs draws'
        w.splash = ['NewBlood', 'GSBloodPiece']
    for k in MAKERS:
        if k.lower() in w.cls and k.lower() not in show:
            emit[w.cls[k.lower()].name] = (256, ['(by hand: lfx.zs)'])
    w.show, w.emit, w.showno, w.slit = show, emit, showno, slit
    for k in sorted(w.order):
        a = w.cls[k]
        nm = a.name
        eng_cls = a.source.startswith('engine:')

        def no(why):
            rows.append((nm, 0, why))
        if "'" in nm or '"' in nm:
            no('a quote in its name (ZScript cannot write it)'); continue
        chain = w.chain(k)
        ep = w.engine_parent(k)
        anc = chain + gb.engine_chain(eng, ep)
        fl = w.flags(k)
        if fl.get('ismonster') or fl.get('countkill') or gb.engine_monster(eng, ep):
            no('monster'); continue
        bad = next((x for x in NO_KINDS if x in anc), None)
        item = bad == 'inventory'       # a thing to pick up (owner 2026-12-22 08:01: "let's go big")
        if bad and not item:
            no('a %s' % bad); continue
        tick = next((x for x in gb.engine_chain(eng, ep) if x not in ('actor', 'inventory') and re.search(r'override\s+void\s+Tick\b', eng[x][1], re.I)), None)
        if tick:
            no('its own Tick (%s)' % tick); continue
        f = next((x for x in ('pushable', 'special', 'floatbob', 'seekermissile', 'countitem', 'countsecret') if fl.get(x) and not (item and x in ('special', 'countitem', 'countsecret'))), None)
        if f:
            no('+' + f.upper()); continue
        if any(x in ('redparticlefountain',) or 'fountain' in x for x in anc) or any('fountain' in x for x in fl):
            no('a particle fountain'); continue
        if any(x in named for x in anc):
            no('a script looks for it'); continue
        if any(x in finds for x in anc):
            no('a script may look for it by name'); continue
        if item:
            # on the ground it runs its Spawn states only (what Pickup runs is the toucher's affair); once taken the engine moves
            # it to another list and Held (Inventory.BecomeItem), and dropped it is awake again (BecomePickup)
            sp = w.find_label(k, 'spawn')
            if not sp or sp[1][0] != 'idx':
                no('a pickup with no Spawn of its own'); continue
            d, i = sp[0], sp[1][1]
            S = w.cls[d].states.S
            if S[i]['tics'][0] == -1:
                rows.append((nm, 2, 'a pickup, -1: %s %s' % (S[i]['sprite'], S[i]['frame']))); take[nm] = 2; continue
            c = cycle_from(w, (d, i))
            why = plain_cycle(w, k, c, gl, any(x in models for x in chain)) if c else 'a pickup whose Spawn neither rests nor loops'
            if why and not c and any(s['tics'][0] == -1 for _, s in gb.chain_states(w, k)):
                rows.append((nm, 2, 'a pickup that comes to rest on a -1 frame')); take[nm] = 2; continue
            if why:
                no('a pickup: ' + why); continue
            rows.append((nm, 8, 'a pickup, its Spawn loop')); take[nm] = 8; continue
        reach = gb.chain_states(w, k)
        if not reach:
            no('no states'); continue
        if any(gb.MONSTERISH_RE.search(s.get('action', '')) for _, s in reach):
            no('looks for or chases targets'); continue
        solid = fl['solid'] if 'solid' in fl else bool(gb.engine_flag(eng, ep, 'SOLID'))
        bits, why = 0, []
        frames = [s for _, s in reach]
        if any(s['tics'][0] == -1 for s in frames):
            bits |= 2
            why.append('-1: ' + ', '.join(sorted({'%s %s' % (s['sprite'], s['frame']) for s in frames if s['tics'][0] == -1}))[:60])
        if any(s['tics'][0] >= REST_MIN for s in frames) and not solid:
            bits |= 1
            why.append('long: ' + ', '.join(sorted({'%s %s %d' % (s['sprite'], s['frame'], s['tics'][0]) for s in frames if s['tics'][0] >= REST_MIN}))[:80])
        # loops
        cycles = {}
        idx = {}
        for d in chain:
            st = w.cls[d].states
            if st:
                for i, s in enumerate(st.S):
                    idx[id(s)] = (d, i)
        for d, s in reach:
            c = cycle_from(w, idx.get(id(s)))
            if c:
                cycles[tuple(sorted(c))] = c
        if cycles:
            mod = any(x in models for x in chain)
            bads = {key: plain_cycle(w, k, c, gl, mod) for key, c in cycles.items()}
            sp = w.find_label(k, 'spawn')
            sc = cycle_from(w, (sp[0], sp[1][1])) if sp and sp[1][0] == 'idx' else None
            flight = fl.get('missile') and sc and set(cycles) == {tuple(sorted(sc))}
            if flight:
                why.append('its only loop is its flight')      # never still in it: watching for that is all cost
            elif not any(bads.values()):
                bits |= 4
                why.append('loops: %d, no action' % len(cycles))
            elif sc and not fl.get('missile') and not bads[tuple(sorted(sc))]:
                bits |= 8
                why.append('its Spawn loop only')
            else:
                why.append('loops awake: ' + next(b for b in bads.values() if b))
        if not bits:
            no('; '.join(why) or 'no frame of -1 or %d+ tics, no loop' % REST_MIN); continue
        rows.append((nm, bits, ('SOLID; ' if solid else '') + '; '.join(why)))
        take[nm] = bits
    return w, take, rows


def main(argv):
    if len(argv) < 4:
        print(__doc__.strip().split('\n\n')[-1]); return 2
    folder, engpk, lightpk = argv[1:4]
    eng = gb.engine_classes(engpk)
    res = []
    for key, title, packs, mark in GAMES:
        paths = [os.path.join(folder, p) for p in packs]
        w, take, rows = classify(paths, eng, lightpk)
        res.append((key, title, packs, mark, w, take, rows))
    own = {r[0]: {k for k in r[4].order if not r[4].cls[k].source.startswith('engine:')} for r in res}
    out = ['// GENERATED by Gore/tools/gen_parent_rests.py. Never hand-edit.',
           '// Games not built on Brutal Doom (owner 2026-12-22): what may sleep in each (prests.zs). Kinds: 1 a timed frame of',
           '// %d+ tics, 2 a -1 frame, 4 any loop with no action, 8 only the loop its Spawn runs into; added together.' % REST_MIN,
           '// Each game is known by a class only it defines.', 'class RSQGO_ParentsRests', '{']
    fill = []
    for key, title, packs, mark, w, take, rows in res:
        others = set().union(*(own[o] for o in own if o != key))
        if not mark or mark.lower() in others or mark.lower() not in own[key]:
            uniq = [k for k in w.order if k in own[key] and k not in others]
            assert uniq, key
            mark = w.cls[uniq[0]].name
        L = ['# GENERATED by Gore/tools/gen_parent_rests.py from %s. Never hand-edit.' % ', '.join(packs),
             '# %s: known by the class %s. %d classes read, %d may sleep. Columns: class, kinds (1 timed, 2 still, 4 loops,' % (title, mark, len(rows), len(take)),
             '# 8 its Spawn loop), why.']
        L += ['%s\t%d\t%s' % r for r in rows]
        L += ['', '# Made only to be looked at, gone within %d tics: not made where no player could see it (%d classes)' % (SHOW_LIFE, len(w.show))]
        L += sorted(w.show.values())
        L += ['', '# Makers of such things, resting where no player could see them (%d; "light": also not within 1024 units)' % len(w.emit)]
        L += ['%s\t%s%s' % (n, 'light, ' if v[0] == 512 else '', ', '.join(v[1])) for n, v in sorted(w.emit.items())]
        L += ['', '# Drawn as light sprites where they are seen (lfx.zs): %s' % (', '.join(w.fly + w.splash) or 'none')]
        L += ['# Monsters that look every tic or two while idle, and look less often far away and unseen: %s' % (', '.join(w.look) or 'none')]
        L += ['', '# What a class that only shows itself does otherwise (kept): the spawned ones']
        L += ['%s\t%s' % (w.cls[k].name, v) for k, v in sorted(w.showno.items()) if v.startswith('it ')]
        open(os.path.join(GORE, 'generated', 'parent_rests_%s.txt' % key.lower()), 'w', encoding='utf-8', newline='\n').write('\n'.join(L) + '\n')
        by = collections.defaultdict(list)
        for n, b in take.items():
            by[b].append(n)
        out.append('\t// %s: %d classes' % (title, len(take)))
        out.append("\tstatic const Name %s_MARK[] = { '%s' };" % (key, mark))
        body = []
        for tag, b, names in [('K%d' % b, b, by[b]) for b in sorted(by)] + [('SHOW', 128, sorted(set(w.show.values()) - w.slit)), ('LITSHOW', 640, sorted(w.slit)), ('MAKER', 256, sorted(n for n, v in w.emit.items() if v[0] == 256)),
                 ('LIGHTMAKER', 512, sorted(n for n, v in w.emit.items() if v[0] == 512)), ('FLY', 2048, w.fly), ('SPLASH', 4096, w.splash), ('LOOKER', 8192, w.look), ('PROX', 32768, [n for n in PROX if n.lower() in w.cls]), ('PUFF', 1024, list(PUFFS.get(key, ()))), ('STREAK', 32, list(STREAKS.get(key, ()))), ('HEAD', 64, list(HEADS.get(key, ())))]:
            if not names:
                continue
            for n in names:
                assert n.lower() in w.cls or n == 'Blood', '%s: no class %s' % (key, n)
                if b == 32:
                    f = w.flags(n.lower())
                    assert f.get('missile') and f.get('nogravity'), n
            out.append('\tstatic const Name %s_%s[] = {' % (key, tag))
            for i in range(0, len(names), 6):
                out.append('\t\t' + ', '.join("'%s'" % s for s in names[i:i + 6]) + ',')
            out[-1] = out[-1].rstrip(',')
            out.append('\t};')
            body.append('\t\t\tfor (int i = 0; i < RSQGO_ParentsRests.%s_%s.Size(); i++) m.PrAdd(RSQGO_ParentsRests.%s_%s[i], %d);' % (key, tag, key, tag, b))
        fill.append('\t\tc = RSQGO_ParentsRests.%s_MARK[0];\n\t\tif (c)\n\t\t{\n\t\t\tany = true;\n%s\n\t\t}' % (key, '\n'.join(body)))
        c = collections.Counter(take.values())
        print('      drawn light: %s | slow lookers: %s' % (', '.join(w.fly + w.splash)[:260], ', '.join(w.look)[:200]))
        print('      looked at only: %d, makers: %d (%s)' % (len(w.show), len(w.emit), ', '.join(sorted(w.emit))[:150]))
        print('%-5s mark %-24s %4d classes, %4d may sleep %s; not read: %s' % (key, mark, len(rows), len(take), dict(c), w.missing[:3]))
    out += ['', '\t// fills the manager\'s kinds from every game loaded; false: none of them is', '\tstatic play bool Fill(RSQGO_Manager m)', '\t{',
            '\t\tClass<Actor> c;', '\t\tbool any = false;'] + fill + ['\t\treturn any;', '\t}', '}', '']
    open(OUT_ZS, 'w', encoding='utf-8', newline='\n').write('\n'.join(out))
    return 0


if __name__ == '__main__':
    sys.exit(main(sys.argv))
