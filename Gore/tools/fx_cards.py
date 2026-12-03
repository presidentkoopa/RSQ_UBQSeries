#!/usr/bin/env python3
"""fx_cards.py -- RSQ FX phase 1 (bullet impacts), used by gen_fx.py: BD's RicoChet family simulated into cards that
RSQ Gore's manager plays (zscript/rsqgo/fx.zs), and everything those cards need.

WHAT IS TAKEN OVER. The ROOTS: RicoChet (what BD's HitPuff spawns on every surface a bullet hits) and its descendants
built the same way (an A_CheckFloor split and BD's BDCheckFloorType ACS script: RicoChet50Call). Their spawns are
replayed from BD's own states, per branch with BD's odds (cards.explore / cards.timeline, RSQ Gore's simulator):

  * the root's own frames (FX33 / FX34 ...) become a TRACK, played by a VisualThinker (RSQ Gore's RSQGO_VT);
  * a child whose states RSQ Gore's drop simulator can reproduce (cards.drop_card: HitpuffSmoke, YellowFlareSmall,
    RedFlare, RicochetParticles, ...) becomes a CHILD CARD: RSQ Gore's Process() flies it and plays its tracks;
  * a BULLET MARK (a missile drawn by a MODELDEF model whose Death is one long frame: DetectFloorBullet,
    DetectCeilBullet) becomes a MARK: its short flight is computed once from BD's numbers (spawn offsets, gravity,
    ThrustThingZ, the Spawn life) and, where BD's would land, one parked, never-ticking model actor of ours with BD's
    model, scale and alpha appears on BD's tic and stays BD's Death tics;
  * a child that does nothing on dry land (UnderwaterHitPuff: its Spawn leaves at once when waterlevel < 1) is spawned
    as BD's own actor only where water is possible (the sector has Transfer_Heights or 3D floors);
  * every other child (BD's liquid splash waves are MODELDEF models; a class with a GLDEFS light on a frame it shows;
    a class claimed by RSQ Gore or RSQ Score; one the simulator cannot reproduce) stays BD's ACTOR, spawned by BD's own
    call (A_SpawnProjectile / A_SpawnItemEx / A_SpawnItem, the same arguments, random[RSQFX_Play]) from where and on
    the tic BD's root makes it (a generated job, RSQFX_Jobs.Run).
BD's BDCheckFloorType script (SPLASH.acs) becomes a direct test of the root's floor texture against BD's own list, in
the script's order (first match wins), so the liquid branches (water, nukage, slime, blood, lava, grass, sand) still
play, without an ACS script per floor hit.

The EXCLUSIVE children (spawned by the roots and nothing else in BD: DECORATE or ACS) that became child cards are also
taken over by name (RSQGO_K_<class>), so nothing of the family is left behind. Shared children (YellowFlareSmall,
RedFlare: torches and explosions spawn them too) are simulated only when a root spawns them; elsewhere they stay BD's.

PHASE 2 (decorations) and PHASE 3 (combat) add by-name cards too: decoration cards (fx_decor.zs) and combat cards --
BD's fire, smoke, explosion debris and trails that fly clear of their spawner (gen_fx.py phase3: the rig-proven ones of
the candidates). A combat card is a drop card flown exactly as the engine moves BD's actor (fx_exact.zs) and never
thinned (category C_EXACT); a loop is written out pass after pass (unrolled_loop) or, with BD's random way out, played
with a life drawn from BD's own odds (exit_loop). Every track shows BD's own sprite lumps by name (bd_lumps).

Deterministic: cards in discovery order, textures in first-use order, floats with fixed precision.
"""
import os
import re
import zipfile

import cards
import decorate
import gen_fx

ROOT_NAMES = ('ricochet',)
BAKE_DIR = os.path.join('graphics', 'rsqfx')
ZS_OUT = os.path.join('zscript', 'rsqgo', 'fx_cards.zs')
MODELDEF_OUT = 'MODELDEF.fx'
SUMMARY_OUT = os.path.join('generated', 'fx_cards_summary.txt')
K_IMPACT = 3
# kid kinds at a root
FK_CARD, FK_MARK = 0, 1
CTX_AIR, CTX_FLOOR = 0, 1
MARK_CLASS = {'floor': 'RSQFX_MarkFloor', 'ceil': 'RSQFX_MarkCeil'}

STATE = {}


# ------------------------------------------------------------------ the family
def roots_of(world):
    out = []
    for k in world.order:
        if k in ROOT_NAMES or any(r in world.chain(k) for r in ROOT_NAMES):
            st = world.states_of(k)
            if st is None:
                continue
            acts = ' '.join(s['action'] for s in world.cls[st].states.S)
            if re.search(r'A_CheckFloor', acts, re.I) and re.search(r'BDCheckFloorType', acts, re.I):
                out.append(k)
    return out


def phase1_claims(world, g):
    """key -> 'root' | 'exclusive child'; builds every card (cached in STATE)."""
    roots = roots_of(world)
    fam = set(roots)
    # exclusive children: spawned by the family only (never by ACS or a class outside it), to a fixed point
    reach = [k for k in g.spawn_closure(roots) if k not in roots]
    changed = True
    while changed:
        changed = False
        for k in reach:
            if k in fam:
                continue
            sp = g.spawners.get(k, set())
            if sp and sp <= fam:
                fam.add(k)
                changed = True
    STATE['roots'] = roots
    STATE['excl'] = [k for k in reach if k in fam]
    STATE['world'] = world
    STATE['graph'] = g
    out = {k: 'root' for k in roots}
    for k in STATE['excl']:
        out[k] = 'exclusive child'
    return out


# ------------------------------------------------------------------ classifying a child
def mark_params(world, k, models):
    """A bullet mark: a MISSILE drawn by a MODELDEF model, whose Spawn shows nothing and spawns nothing, whose Death is
    one long frame then Stop. Returns its numbers, or None."""
    fl = world.flags(k)
    if k not in models or not fl.get('missile'):
        return None
    sp = cards.explore(world, k, 'Spawn', cards.Ctx())
    if len(sp) != 1:
        return None
    tl = cards.timeline(world, k, sp[0])
    if tl['frames'] or any(e[0] in ('spawn', 'give', 'acs') for e in tl['events']):
        return None
    if sp[0]['end'][0] != 'stop':
        return None
    dp = cards.explore(world, k, 'Death', cards.Ctx())
    if len(dp) != 1:
        return None
    dtl = cards.timeline(world, k, dp[0])
    if len(dtl['frames']) != 1 or dtl['frames'][0]['tics'] < 100 or dtl['events']:
        return None
    # ThrustThingZ(0, speed, up_or_down, add) in the Spawn path: velocity speed/4 (p_lnspec.cpp), set at its step's tic
    thrust, ttic = 0.0, -1
    for (d, i, t, tics, jumped, gate, noact) in sp[0]['steps']:
        if noact:
            continue
        for name, args in cards.calls_in(world.cls[d].states.S[i]['action']):
            if name.lower() == 'thrustthingz' and len(args) >= 3 and cards.fnum(args[0], -1) == 0:
                thrust = cards.fnum(args[1], 0) / 4.0 * (-1 if cards.fnum(args[2], 0) else 1)
                ttic = t
            else:
                return None             # anything else in its flight: not a plain mark
    nograv = bool(fl.get('nogravity') or fl.get('nointeraction'))
    f = dtl['frames'][0]
    return {'life': sp[0]['end'][1], 'grav': 0.0 if nograv else cards.fnum(world.pval(k, 'gravity'), 1.0),
            'thrust': thrust, 'ttic': ttic, 'height': cards.fnum(world.pval(k, 'height'), 16.0),
            'radius': cards.fnum(world.pval(k, 'radius'), 20.0), 'death': f['tics'], 'spr': f['spr'], 'fr': f['fr'],
            'scale': cards.fnum(world.pval(k, 'scale'), 1.0), 'alpha': cards.fnum(world.pval(k, 'alpha'), 1.0),
            'style': (world.pval(k, 'renderstyle', 'normal') or 'normal'),
            'mws': bool(fl.get('movewithsector')),
            # DOOMBOUNCE (AutoOff): its first floor contact bounces (by BounceFactor), the next one kills it
            'bounce': bool(cards.bounce_mask(world, k) & cards.B_FLOORS) if (fl.get('_bounce') or any(
                fl.get(x) for x in decorate.BOUNCE_FLAGS)) else False,
            'bf': cards.fnum(world.pval(k, 'bouncefactor'), 0.7),
            'kind': 'ceil' if thrust > 0 else 'floor', 'name': world.cls[k].name}


def dry_inert(world, k):
    """A class that on dry land shows nothing and spawns nothing (its Spawn leaves on waterlevel < 1), but under water
    does something: BD's UnderwaterHitPuff."""
    dry = cards.explore(world, k, 'Spawn', cards.Ctx(water=False))
    wet = cards.explore(world, k, 'Spawn', cards.Ctx(water=True))
    if not dry or not wet:
        return False
    for p in dry:
        tl = cards.timeline(world, k, p)
        if tl['frames'] or any(e[0] in ('spawn', 'sound', 'give', 'acs') for e in tl['events']):
            return False
    return any(cards.timeline(world, k, p)['frames'] or cards.timeline(world, k, p)['events'] for p in wet)


# ------------------------------------------------------------------ BD's floor-type list (SPLASH.acs)
def floor_types(pk3):
    """[(texture, inventory)] of BD's script "BDCheckFloorType", in its order (the first match gives its item)."""
    for n, t in gen_fx.lumps(pk3, lambda n: n.lower().endswith('splash.acs') and '_archive' not in n.lower()):
        m = re.search(r'script\s+"BDCheckFloorType"\s*\(void\)[^{]*\{(.*?)\n\}', t, re.S | re.I)
        if m:
            body = decorate.strip_comments(m.group(1))
            return [(tex.upper(), inv) for tex, inv in re.findall(
                r'CheckActorFloorTexture\s*\(\s*0\s*,\s*"(\w+)"\s*\)\s*\)\s*\{\s*GiveInventory\s*\(\s*"(\w+)"', body, re.I)]
    return []


# ------------------------------------------------------------------ a DECORATE call as ZScript (actor jobs)
EXPR_TOK = re.compile(r'\s*(?:(f?random)\s*(?:\[\w*\])?\s*\(|(\d+\.\d*|\.\d+|\d+)|([A-Za-z_]\w*)|(.))')
OK_IDENT = re.compile(r'^(SXF|CMF|AAPTR)_\w+$', re.I)


def zexpr(e):
    """A DECORATE argument as a ZScript expression, BD's random(...) through random[RSQFX_Play]; None if it names
    anything but numbers, random/frandom and SXF_/CMF_/AAPTR_ constants."""
    out, i, e = [], 0, e.strip()
    while i < len(e):
        m = EXPR_TOK.match(e, i)
        if not m:
            return None
        if m.group(1):
            out.append('%s[RSQFX_Play](' % m.group(1).lower())
        elif m.group(2):
            out.append(m.group(2))
        elif m.group(3):
            if not OK_IDENT.match(m.group(3)):
                return None
            out.append(m.group(3).upper())
        else:
            ch = m.group(4)
            if ch not in '()|,+-*/ ':
                return None
            out.append(ch)
        i = m.end()
    return ''.join(out)


def job_call(func, cls, args):
    """BD's spawn call, made by the job's actor: (ZScript line, None) or (None, why)."""
    za = []
    for a in args:
        z = zexpr(a)
        if z is None:
            return None, 'argument %s' % a
        za.append(z)
    n = 'n = %s; ' % cards.zstr(cls)
    if func in ('a_custommissile', 'a_spawnprojectile'):
        a = (za + ['32', '0', '0', '0', '0'])[:5]
        flags = '(%s)%s' % (a[3], ' | CMF_BADPITCH' if func == 'a_custommissile' else '')
        return n + 'a.A_SpawnProjectile(n, %s, %s, %s, %s, %s);' % (a[0], a[1], a[2], flags, a[4]), None
    if func == 'a_spawnitemex':
        return n + 'a.A_SpawnItemEx(n%s);' % ''.join(', ' + x for x in za), None
    if func == 'a_spawnitem':
        return n + 'a.A_SpawnItem(n%s);' % ''.join(', ' + x for x in za), None
    return None, 'spawn function %s' % func


# ------------------------------------------------------------------ building the cards
def classify(world, k, models, lightinfo, claimed, g):
    """How a child of the family is played: ('mark', params) | ('wet', why) | ('actor', why) | ('card', None)."""
    mp = mark_params(world, k, models)
    if mp:
        return 'mark', mp
    if k in claimed:
        return 'actor', 'claimed by %s' % claimed[k]
    if dry_inert(world, k):
        return 'wet', 'does nothing on dry land (leaves on waterlevel < 1): BD\'s actor, spawned only where water is possible'
    if k in models:
        return 'actor', 'drawn by a MODELDEF model (a VisualThinker draws sprites only)'
    lt = gen_fx.lights_of(world, g, k, lightinfo[1], lightinfo[0])
    if gen_fx.light_shown(lt):
        return 'actor', 'a GLDEFS light on a frame it shows (%s)' % lt
    st = gen_fx.stays_reason(world, g, k, models)
    if st:
        return 'actor', st
    return 'card', None


def make(world, g, pk3, models, lightinfo, combat=None):
    """Every card. combat: the phase 3 classes to take over (gen_fx: the rig-proven ones of combat_candidates)."""
    ckey = tuple(sorted(combat or ()))
    if 'cards' in STATE and STATE.get('pk3') == pk3 and STATE.get('combat_key') == ckey:
        return STATE['cards']
    combat = set(ckey)
    roots = STATE.get('roots') or roots_of(world)
    gore = gen_fx.gore_claims()
    score = gen_gore_score()
    claimed = {k: 'RSQ Gore' for k in gore}
    claimed.update({k: 'RSQ Score' for k in score})
    packs = gen_fx.pack_list(pk3)
    sprites = cards.load_sprites(packs)
    # a Doom-format patch (not a PNG) is read through the IWAD's PLAYPAL: doom2.wad beside the pk3 (RSQ_GAMEDATA)
    wad = os.path.join(os.path.dirname(os.path.abspath(packs[0][0])), 'doom2.wad')
    src = cards.SpriteSource(packs, wad if os.path.isfile(wad) else None)
    looks = cards.Looks(sprites, src)
    ftypes = floor_types(pk3)
    invs = []
    for _, inv in ftypes:
        if inv.lower() not in [x.lower() for x in invs]:
            invs.append(inv)
    # phase 1: every class the roots reach, classified once
    reach = [k for k in g.spawn_closure(roots) if k not in roots]
    kind = {k: classify(world, k, models, lightinfo, claimed, g) for k in reach}
    marks = {k: v[1] for k, v in kind.items() if v[0] == 'mark'}
    # phase 2: what decorations (and pickups) spawn
    decor, dleft, dbases = decor_candidates(world, g, models, lightinfo, claimed, roots)
    STATE['decor_left'] = dleft
    STATE['decor_bases'] = dbases
    # phase 3: the combat classes asked for, classified the same way
    cleft = {}
    for k in sorted(combat):
        kk = classify(world, k, models, lightinfo, claimed, g)
        if kk[0] != 'card':
            cleft[k] = kk[1] if kk[0] != 'mark' else 'a bullet-mark-like model'
    STATE['combat_left'] = cleft
    # child cards: start with every 'card' class, drop the ones the drop simulator refuses, to a fixed point. A
    # decoration class that is also a combat card gets its tracks too (in a fight it plays them; fx_decor.zs)
    cand = [k for k in reach if kind[k][0] == 'card']
    cand += [k for k in sorted(combat) if k not in cleft and k not in cand]
    left = {}
    for _ in range(12):
        index = {k: i for i, k in enumerate(cand)}
        out, drop = [], []
        looks.__init__(sprites, src)
        for k in cand:
            c, why = build_child(world, k, index, looks, k in combat)
            if c is None:
                drop.append((k, why))
                continue
            out.append(c)
        for k, why in drop:
            left[k] = why
        if not drop:
            break
        cand = [k for k in cand if k not in dict(drop)]
    children = out
    index = {c['key']: i for i, c in enumerate(children)}
    for k, why in left.items():
        if k in kind:
            kind[k] = ('actor', why)
        if k in combat:
            cleft[k] = why
    # the roots
    rcards, rleft = [], []
    for k in roots:
        rc, why = root_card(world, k, index, kind, marks, looks, invs)
        if rc is None:
            rleft.append((world.cls[k].name, why))
            continue
        rcards.append(rc)
    # keep only the child cards a root or a combat card can reach (through child cards), renumbered; rebuild the looks
    used, todo = set(), [kd['card'] for c in rcards for b in c['branches'] for kd in b['kids']]
    todo += [index[k] for k in combat if k in index]
    while todo:
        i = todo.pop()
        if i in used or i < 0:
            continue
        used.add(i)
        todo += [kd['card'] for kd in children[i]['kids'] if kd['card'] >= 0]
    keep = [c['key'] for i, c in enumerate(children) if i in used]
    for k in [c['key'] for i, c in enumerate(children) if i not in used]:
        kind[k] = ('unused', 'not reached from a root through child cards')
    index = {k: i for i, k in enumerate(keep)}
    looks.__init__(sprites, src)
    children = [build_child(world, k, index, looks, k in combat)[0] for k in keep]
    rcards = []
    for k in roots:
        rc, why = root_card(world, k, index, kind, marks, looks, invs)
        if rc is not None:
            rcards.append(rc)
    # phase 2: a decoration card is BD's own class made in sight (fx_decor.zs): it needs no tracks; a phase 1 child card
    # of the same class keeps its tracks (RicoChet replays it) and is marked as a decoration card too
    have = {c['key'] for c in children}
    for k in decor:
        if k not in have:
            c = dict(cards.common_props(world, k))
            c.update({'key': k, 'name': world.cls[k].name, 'kind': 0, 'cat': 1, 'variants': [], 'kids': [], 'life': 1,
                      'land': {'spot': '', 'splash': [], 'sound': '', 'floorkids': [], 'wallkids': [], 'wallsplash': []}})
            children.append(c)
    for c in children:
        c['decor'] = decor.get(c['key'], (None, None))[0]
        c['combat'] = c['key'] in combat and c['key'] not in cleft
    # exact: a combat card and every card it can start (through its children) plays every track, unthinned (emit.zs
    # Accept: C_EXACT); RSQ Gore's distance density is for blood, never for BD's own fire and smoke
    index = {c['key']: i for i, c in enumerate(children)}
    ex, todo = set(), [index[c['key']] for c in children if c['combat']]
    while todo:
        i = todo.pop()
        if i in ex:
            continue
        ex.add(i)
        todo += [kd['card'] for kd in children[i]['kids'] if kd['card'] >= 0]
    for i, c in enumerate(children):
        c['exact'] = i in ex
    # taken over by name: the roots, the child cards only the roots spawn (directly), every decoration card and every
    # combat card
    STATE['byname'] = {c['key'] for c in children if g.spawners.get(c['key']) and g.spawners[c['key']] <= set(roots)}
    STATE['byname'] |= {c['key'] for c in children if c['decor'] or c['combat']}
    STATE['decor'] = decor
    STATE.update({'cards': (children, rcards, rleft, kind, marks, looks, ftypes, invs), 'pk3': pk3, 'combat_key': ckey})
    return STATE['cards']


def build_child(world, k, index, looks, combat=False):
    """A child card (RSQ Gore's drop card), or (None, why it stays BD's actor). combat: a phase 3 card, whose loop
    with a random way out (TinyBurningPiece) becomes one track that leaves after BD's number of passes (exit_loop)."""
    c, why = cards.drop_card(world, k, index, looks, 'fx')
    if c is None:
        return None, why
    if combat:
        ex, why = exit_loop(world, k, c, looks)
        if why:
            return None, why
        if ex:
            c['variants'] = [ex] + [v for v in c['variants'] if v.get('wet')]
            c['life'] = ex['life']
    if c['land']['spot']:
        return None, 'leaves a BD actor where it lands (%s)' % c['land']['spot']
    if c['gives']:
        return None, 'gives %s' % c['gives'][0]['cls']
    for p in cards.explore(world, k, 'Spawn', cards.Ctx()):
        if any(e[0] == 'sound' for e in cards.timeline(world, k, p)['events']):
            return None, 'plays a sound (a child card plays none)'
    c['key'], c['name'] = k, world.cls[k].name
    c['cat'] = 2 if re.search(r'smoke|smok|cloud|dust|mist', c['name'], re.I) else 1
    return c, None


# ------------------------------------------------------------------ phase 3: combat
def exit_loop(world, k, c, looks):
    """(track, None) for a Spawn loop whose only way out is a random A_Jump at the end of each pass (BD's
    TinyBurningPiece: CFCF A-Z 1, A_Jump(24, "StopBurning"), Loop; StopBurning plays and stops). (None, None) when the
    class is no such loop; (None, why) when it loops in a way no track can follow.

    BD's timing (cards.explore): the spawn state loses its first tick, so the FIRST pass is one tic short (B..Z, 25
    tics) and every later pass is whole (A..Z, 26). The jump is tried at the end of each pass, out with chance/256:
    after n passes (n >= 1, geometric) the tail starts at T1 + P * (n - 1) and the actor ends tail tics later. The
    track holds the three parts one after another: [first pass | tail | one whole pass]; 'exit' = (chance, T1, P, tail)
    tells the VisualThinker (emit.zs RSQGO_VT.ShowAt) how to play them, and emit.zs EmitVar draws n from BD's odds."""
    paths = cards.explore(world, k, 'Spawn', cards.Ctx())
    ends = sorted(p['end'][0] for p in paths)
    if 'loop' not in ends:
        return None, None
    if ends == ['loop']:
        return unrolled_loop(world, k, c, looks, paths[0])
    if ends != ['loop', 'stop']:
        return None, 'its Spawn loops (%s): no track follows it' % '/'.join(ends)
    if c['kids']:
        return None, 'its loop spawns'
    lp = [p for p in paths if p['end'][0] == 'loop'][0]
    sp = [p for p in paths if p['end'][0] == 'stop'][0]
    if lp['end'][1] - lp['end'][2] != 0:
        return None, 'its loop goes back to a state after its first'
    # the body must show the same each pass: no action in its states but the closing A_Jump
    jumps = []
    for st in lp['steps']:
        act = (world.cls[st[0]].states.S[st[1]]['action'] or '').strip()
        if not act:
            continue
        if re.match(r'(?i)^a_jump\s*\(\s*\d+\s*,\s*"?\w+"?\s*\)$', act):
            jumps.append(act)
            continue
        return None, 'its loop body acts (%s): a pass may differ from the last' % act
    m = re.match(r'(?i)^a_jump\s*\(\s*(\d+)', jumps[-1]) if len(jumps) == 1 else None
    if not m:
        return None, 'its loop has %d random ways out' % len(jumps)
    chance = int(m.group(1))
    if chance <= 0 or chance >= 256 or abs(sp['w'] - chance / 256.0) > 1e-6:
        return None, 'its way out is weighted %.4f (A_Jump %d)' % (sp['w'], chance)
    trans = c.get('trans', '')
    vs = cards.variant_of(looks, trans, cards.timeline(world, k, sp))
    t1 = lp['end'][1]                       # the first pass, one tic short
    if not vs or vs['start'] != 0 or vs['life'] <= t1:
        return None, 'its way out shows nothing after the first pass'
    tail = vs['life'] - t1
    # one whole pass: the loop's states with their full tics (no first-tick loss)
    steps, t = [], 0
    for st in lp['steps']:
        s = world.cls[st[0]].states.S[st[1]]
        tics = s['tics']
        if tics[0] != tics[1] or tics[0] < 0:
            return None, 'random or endless tics in its loop'
        steps.append((st[0], st[1], t, tics, False, None, True))
        t += tics[0]
    per = t
    vw = cards.variant_of(looks, trans, cards.timeline(world, k, {'w': 1.0, 'steps': steps, 'end': ('stop', per)}))
    if not vw or vw['start'] != 0 or per <= 0:
        return None, 'a whole pass shows nothing'
    kf = [x for x in vs['kf'] if x[0] < t1 + tail]
    # pad the whole pass to its full length: a hidden stretch at its end shows as hidden
    kf += [(t1 + tail + x[0],) + tuple(x[1:]) for x in vw['kf']]
    if vw['life'] < per:
        kf.append((t1 + tail + vw['life'], -1, 0.0, 0.0, 0.0, False))
    v = {'start': 0, 'life': t1 + tail + per, 'kf': kf, 'loop_from': 0, 'loop_per': 0, 'w': 1.0,
         'exit': (chance, t1, per, tail)}
    return v, None


def unrolled_loop(world, k, c, looks, lp):
    """(track, None) for a Spawn that loops with no way out: written out pass after pass, each with its actions
    (BD's ExplosionParticle: SPKO B 2 A_FadeOut(0.04), Loop -- each pass fades it more, and A_FadeOut removes it at
    alpha 0), so the track ends where BD's actor is removed. A loop that never removes itself is played only by a
    missile (it ends where it meets a floor or a wall: emit.zs Process), to the cap. (None, why) otherwise."""
    if c['kids']:
        return None, 'its loop spawns'
    t_end, per0 = lp['end'][1], lp['end'][2]
    body = [st for st in lp['steps'] if st[2] >= t_end - per0]
    if not body:
        return None, 'an empty loop'
    steps = list(lp['steps'])
    t = t_end
    while t <= cards.LIFE_CAP + 64:
        for st in body:
            s = world.cls[st[0]].states.S[st[1]]
            tics = s['tics']
            if tics[0] != tics[1] or tics[0] < 0:
                return None, 'random or endless tics in its loop'
            steps.append((st[0], st[1], t, tics, False, None, False))
            t += tics[0]
        if t == t_end:
            return None, 'a loop of 0-tic states'
    tl = cards.timeline(world, k, {'w': 1.0, 'steps': steps, 'end': ('stop', t)})
    fl = world.flags(k)
    if not tl['removed']:
        if not (c['missile'] and not c['noclip'] and not c['nointeraction']):
            return None, 'loops forever (it is no missile that ends where it lands)'
        tl['end_t'] = min(tl['end_t'], cards.LIFE_CAP)
    # (its `waterlevel > 1` test is BD's under-water branch: the card's wet tracks, picked by the water it spawns in)
    ev = [e for e in tl['events'] if e[0] != 'water']
    if ev:
        return None, 'its loop does something (%s)' % ev[0][0]
    v = cards.variant_of(looks, c.get('trans', ''), tl)
    if not v:
        return None, 'its loop shows nothing'
    v['w'] = 1.0
    v['loop_from'] = v['loop_per'] = 0
    return v, None


# ------------------------------------------------------------------ phase 2: decorations
WEAPONISH = {'weapon', 'playerpawn', 'custominventory', 'powerup', 'weaponpiece', 'weaponholder'}


def is_decor_base(world, g, k):
    """A map decoration (BD's decoration files, its map enhancements, a class that replaces a Doom decoration, a later
    pack's replacement) or a pickup lying on the map (not a weapon, not a script item)."""
    a = world.cls[k]
    short, src = a.source.split(':', 1)
    src = src.lower()
    dec = src.startswith(gen_fx.DECOR_FILES) or k in g.acs or \
        (a.replaces and a.replaces.lower() in gen_fx.DOOM_THINGS) or (short != 'BD' and a.replaces)
    eng = (world.engine_parent(k) or '').lower()
    item = eng in gen_fx.INV_ENGINE and eng not in WEAPONISH
    return dec or item


def idle_spawns(world, g, base):
    """What base spawns from its Spawn sequence (its idle life on the map; not its Death, Pain or use states)."""
    out = set()
    for d, i in g.reach_states(base, only='spawn'):
        for m in decorate.SPAWN_RE.finditer(world.cls[d].states.S[i]['action']):
            out.add(m.group(2).lower())
    return out


def spawn_calls(world, g, base, child):
    """Every call in base's reachable states that spawns child: [(func, args)]."""
    out = []
    for d, i in g.reach_states(base):
        for name, args in cards.calls_in(world.cls[d].states.S[i]['action']):
            if name.lower() in [f.lower() for f in decorate.SPAWN_FUNCS] and args and cards.unq(args[0]).lower() == child:
                out.append((name.lower(), args[1:]))
    return out


def solid_redundant(world, g, k):
    """k is SOLID only because it inherits its spawner's flags, and every spawner is a SOLID thing that spawns it at
    its own place (no offset) with a box at least as big: its box adds nothing to the spawner's. None, or why not."""
    sp = g.spawners.get(k, set())
    if not sp or '(acs)' in sp:
        return 'spawned by ACS or by nothing'
    r, h = cards.fnum(world.pval(k, 'radius'), 20.0), cards.fnum(world.pval(k, 'height'), 16.0)
    for b in sorted(sp):
        if b not in world.cls:
            return 'spawned by %s' % b
        bf = world.flags(b)
        if not bf.get('solid') or cards.fnum(world.pval(b, 'radius'), 20.0) < r or cards.fnum(world.pval(b, 'height'), 16.0) < h:
            return 'its spawner %s is not a SOLID thing at least as big' % world.cls[b].name
        for func, args in spawn_calls(world, g, b, k):
            a = [cards.rng(x) for x in (args + [''] * 8)[:3]]
            if func not in ('a_spawnitemex', 'a_spawnitem') or None in a or any(x != (0.0, 0.0) for x in a):
                return '%s spawns it away from its own place (%s)' % (world.cls[b].name, ', '.join(args[:3]))
    return None


def decor_candidates(world, g, models, lightinfo, claimed, roots):
    """{key: (kind, note)} of the classes decorations and pickups spawn that RSQ FX culls: 'oneshot' (a child that
    ends: BD's own actor, made only where some player could see it) or 'persist' (a still child that loops forever: an
    emitter keeps BD's own actor there only while some player could see it). And {key: why} for those left to BD.
    Why BD's actors and not tracks: fx_decor.zs's header (rig 2026-12-03). Third: {key: [the decoration classes that
    spawn it]}."""
    bases = [k for k in world.order if is_decor_base(world, g, k)]
    cands = []
    by = {}
    for b in bases:
        for c in sorted(idle_spawns(world, g, b)):
            if c in world.cls and c not in roots and not world.cls[c].replaces:
                by.setdefault(c, set()).add(world.cls[b].name)
                if c not in cands:
                    cands.append(c)
    out, left = {}, {}
    for k in cands:
        kk = classify(world, k, models, lightinfo, claimed, g)
        note = None
        if kk[0] == 'actor' and kk[1] == '+SOLID':
            why = solid_redundant(world, g, k)
            if why:
                left[k] = '+SOLID (%s)' % why
                continue
            note = 'SOLID only as its spawner is, at the spawner\'s own place: its box adds nothing'
        elif kk[0] != 'card':
            left[k] = kk[1] if kk[0] != 'mark' else 'a bullet-mark-like model'
            continue
        paths = cards.explore(world, k, 'Spawn', cards.Ctx())
        if not paths:
            left[k] = 'no Spawn state'
            continue
        ends = {p['end'][0] for p in paths}
        evs = [e for p in paths for e in cards.timeline(world, k, p)['events']]
        if any(e[0] in ('spawn', 'give', 'acs', 'tinv', 'quake') for e in evs):
            left[k] = 'spawns or does something itself (phase 2 plays only children that just show)'
            continue
        if not any(cards.timeline(world, k, p)['frames'] for p in paths):
            left[k] = 'shows nothing (no frame in any pack)'
            continue
        if ends == {'loop'}:
            if any(e[0] in ('spawn', 'sound', 'give', 'acs') for e in evs):
                left[k] = 'loops forever and spawns or plays something itself'
                continue
            fl = world.flags(k)
            still = cards.fnum(world.pval(k, 'speed'), 0.0) == 0.0
            for b in sorted(g.spawners.get(k, ())):
                for func, args in spawn_calls(world, g, b, k):
                    a = [cards.rng(x) for x in (args + [''] * 8)[:6]]
                    if func not in ('a_spawnitemex', 'a_spawnitem') or None in a:
                        still = False
                    elif func == 'a_spawnitemex' and any(x != (0.0, 0.0) for x in a[3:6]):
                        still = False
                    elif not (fl.get('nogravity') or fl.get('nointeraction')) and a[2] != (0.0, 0.0):
                        still = False
            if not still:
                left[k] = 'loops forever but moves (a looping emitter shows a still track)'
                continue
            out[k] = ('persist', note)
        elif ends == {'stop'}:
            out[k] = ('oneshot', note)
        else:
            left[k] = 'its Spawn ends %s (neither a plain loop nor a stop)' % '/'.join(sorted(ends))
    # the decorations that spawn each one: only their children are culled by sight; the same class from anything else
    # (a rocket's smoke, a fight's flare) is never culled (fx_decor.zs RunDecor: the child's target is its spawner)
    return out, left, {k: sorted(by[k], key=str.lower) for k in out}


def phase2_claims():
    return {k: v for k, v in STATE.get('decor', {}).items()}


def gen_gore_score():
    import gen_gore
    return gen_gore.score_set()


def root_card(world, k, index, kind, marks, looks, invs):
    """A root: its branches per floor context, with BD's odds."""
    cp = cards.common_props(world, k)
    ctxs = [(CTX_AIR, -1, cards.Ctx(floor=False)), (CTX_FLOOR, -1, cards.Ctx(floor=True))]
    for ti, inv in enumerate(invs):
        ctxs.append((CTX_FLOOR, ti, cards.Ctx(floor=True, take=(inv,))))
    branches, jobs = [], []
    seen_default = None
    for ctx, ft, cx in ctxs:
        paths = cards.explore(world, k, 'Spawn', cx)
        if not paths:
            return None, 'no Spawn path for context %d/%d' % (ctx, ft)
        bl = []
        for p in paths:
            tl = cards.timeline(world, k, p)
            b = {'ctx': ctx, 'ft': ft, 'w': p['w'], 'kids': [], 'marks': [], 'jobs': {}, 'sounds': []}
            for e in tl['events']:
                if e[0] == 'acs':
                    if not gen_fx.ACS_OK.match(e[2]):
                        return None, 'runs ACS %s' % e[2]
                    continue
                if e[0] == 'sound':
                    b['sounds'].append((e[1], e[2]))
                    continue
                if e[0] in ('give', 'tinv', 'quake'):
                    return None, '%s in its states' % e[0]
                if e[0] != 'spawn':
                    continue
                _, t, func, cls, args, sidx = e
                ck = cls.lower()
                kk = kind.get(ck, ('actor', 'not reached'))
                if kk[0] == 'mark':
                    mp = marks[ck]
                    a = [cards.rng(x) for x in (args + [''] * 8)[:6]]
                    if func != 'a_spawnitemex' or None in a or any(x[0] != x[1] for x in a):
                        return None, 'mark %s spawned with %s' % (cls, args)
                    b['marks'].append({'tic': t, 'kind': mp['kind'], 'cls': cls, 'off': [x[0] for x in a]})
                    continue
                if kk[0] == 'card' and ck in index:
                    c, why = cards.child_of(e, index, world)
                    if c is not None:
                        c['tic'] = t
                        b['kids'].append(c)
                        continue
                line, why = job_call(func, cls, args)
                if line is None:
                    return None, 'child %s: %s' % (cls, why)
                if kk[0] == 'wet':
                    line = 'if (RSQFX_Jobs.WaterPossible(a)) { %s }' % line
                b['jobs'].setdefault(t, []).append('%s   // %s' % (line, kk[1] if kk[0] != 'card' else 'BD actor'))
            b['kids'] = cards.compress(b['kids'])
            v = cards.variant_of(looks, None, tl)
            b['track'] = v
            bl.append(b)
        key = [branch_key(b) for b in bl]
        if ctx == CTX_FLOOR and ft >= 0 and key == seen_default:
            continue                                # this item's state is the default floor path: no branch of its own
        if ctx == CTX_FLOOR and ft < 0:
            seen_default = key
        # a pick that changes an actor (a mark, a BD actor) must use the playsim RNG
        play = len(set((tuple(sorted((m['tic'], m['kind']) for m in b['marks'])),
                        tuple(sorted((t, tuple(v)) for t, v in b['jobs'].items()))) for b in bl)) > 1
        for b in bl:
            b['play'] = play
        branches += bl
    c = dict(cp)
    c.update({'key': k, 'name': world.cls[k].name, 'kind': K_IMPACT, 'branches': branches})
    return c, None


def branch_key(b):
    return (cards.track_key(b['track']) if b['track'] else None, tuple((m['tic'], m['kind'], tuple(m['off'])) for m in b['marks']),
            tuple(sorted((t, tuple(v)) for t, v in b['jobs'].items())), tuple(b['sounds']),
            tuple((x['cls'], x['tic'], x['count'], x['interval'], tuple(x['r'])) for x in b['kids']))


def plan_of(k):
    """The plan column of a phase 1 class (gen_fx.py table)."""
    if 'cards' not in STATE:
        return 'phase 1'
    children, rcards, rleft, kind, marks, looks, ftypes, invs = STATE['cards']
    if any(c['key'] == k for c in rcards):
        return 'phase 1: taken over by name; replayed (track, child cards, marks, BD actors by BD\'s own calls)'
    if any(world_name(k) == n for n, _ in rleft):
        return 'phase 1: LEFT TO BD (%s)' % next(w for n, w in rleft if n == world_name(k))
    if any(c['key'] == k for c in children):
        return 'phase 1: child card%s' % (', taken over by name' if k in STATE.get('byname', ()) else
                                          ' (only when a root spawns it)')
    kk = kind.get(k)
    if kk and kk[0] == 'mark':
        return 'phase 1: mark (a parked model actor of ours where BD\'s would land)'
    if kk and kk[0] == 'wet':
        return 'phase 1: BD\'s actor, spawned only where water is possible'
    if kk:
        return 'phase 1: stays BD\'s actor, spawned by BD\'s own call (%s)' % kk[1]
    return 'phase 1'


def world_name(k):
    w = STATE.get('world')
    return w.cls[k].name if w and k in w.cls else k


# ------------------------------------------------------------------ writers
def bake_name(n):
    digits = '0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ'
    s = ''
    for _ in range(3):
        s = digits[n % 36] + s
        n //= 36
    return 'RSQFX' + s


def bd_lumps(looks, root):
    """Every frame a track shows is BD's own sprite lump, by name (fx.zs FxTex: the sprite namespace, the last pack
    that has it -- exactly what BD's actor shows). No copy of ours: a cut copy (graphics/rsqfx until phase 3) filtered
    its edges against a different border than BD's lump and drew a fire a shade paler (rig, 2026-12-03). The old
    folder is removed."""
    folder = os.path.join(root, BAKE_DIR)
    if os.path.isdir(folder):
        import shutil
        shutil.rmtree(folder)
    return {key: key[0] for key in looks.texlist}


def write_bakes(looks, root):
    """Every frame a track shows: BD's own frame, untranslated, cut to its opaque box with its offsets kept (as RSQ
    Gore's cards.write_bakes). The folder is ours: stale files are removed."""
    plan = {key: bake_name(i) for i, key in enumerate(sorted(set(looks.texlist)))}
    folder = os.path.join(root, BAKE_DIR)
    os.makedirs(folder, exist_ok=True)
    keep = {v + '.png' for v in plan.values()}
    for fn in os.listdir(folder):
        if fn not in keep:
            os.remove(os.path.join(folder, fn))
    src = looks.src
    for (lump, tk), name in sorted(plan.items(), key=lambda kv: kv[1]):
        d = src.decode(lump)
        if d is None:
            raise ValueError('cannot decode sprite %s' % lump)
        w, h, pix, idx, xo, yo = d
        rgba = [p if p[3] else (0, 0, 0, 0) for p in pix]
        box = cards.bbox(w, h, rgba) or (0, 0, 1, 1)
        x0, y0, x1, y1 = box
        cw, ch = x1 - x0, y1 - y0
        crop = [rgba[(y0 + y) * w + x0 + x] for y in range(ch) for x in range(cw)]
        solid = [p for p in crop if p[3]]
        fill = tuple(sum(p[q] for p in solid) // len(solid) for q in range(3)) if solid else (0, 0, 0)
        crop = [p if p[3] else fill + (0,) for p in crop]
        cards.write_png(os.path.join(folder, name + '.png'), cw, ch, crop, xo - x0, yo - y0)
    return plan


f = cards.f
zstr = cards.zstr


def kf_lines(w, v):
    for (t, tex, sx, sy, a, br) in v['kf']:
        w('\t\tAddKf(%d, %s, %s, %s, %s, %s);' % (t, ('t0 + %d' % tex) if tex >= 0 else '-1', f(sx, 4), f(sy, 4), f(a, 4),
                                                'true' if br else 'false'))


def rr(r):
    return ', '.join('%s, %s' % (f(a), f(b)) for a, b in r)


def write_zscript(children, rcards, marks, looks, plan, ftypes, invs, path, bdn, excl):
    L = []
    w = L.append
    w('// RSQ FX cards (phase 1 bullet impacts, 2 decorations, 3 combat) -- GENERATED by Gore/tools/gen_fx.py (fx_cards.py) from %s. Never hand-edit.' % bdn)
    w('//')
    w('// 1. Classes: RSQGO_K_<BD class> for each root (RicoChet ...) and each child card only the roots spawn: RSQ Gore\'s')
    w('//    manager takes them over by name (RSQGO_Data.byName), behind rsqgo_fx_impacts. RSQFX_Mark* are the bullet marks.')
    w('//    Phase 2: RSQGO_K_<class> : RSQFX_DecorCard for what decorations and pickups spawn, behind rsqgo_fx_decor.')
    w('//    Phase 3: RSQGO_K_<class> : RSQFX_Card for BD\'s fire, smoke and trails in a fight (FxCardInfo group 3, behind')
    w('//    rsqgo_fx_combat; category C_EXACT: every track plays, flown by fx_exact.zs), rig-proven per tic.')
    w('// 2. RSQGO_Data.BuildFx(): the cards, appended after RSQ Gore\'s own (texture and card numbers are offsets from')
    w('//    t0 / c0, where Gore\'s end). Child cards are RSQ Gore drop cards (Process plays them); roots are impact cards')
    w('//    (fx.zs RunImpact): per branch (air / floor / a liquid floor type) BD\'s odds, its track, child cards, marks,')
    w('//    BD actors (a job: RSQFX_Jobs.Run) and sounds, on BD\'s tics.')
    w('// 3. RSQFX_Jobs.Run: BD\'s own spawn calls for the children that stay BD\'s actors, made by an actor standing where')
    w('//    BD\'s root stood (the root card on tic 0, an RSQFX_Deferred later), with random[RSQFX_Play].')
    w('')
    names = {c['key'] for c in rcards} | {c['key'] for c in children if c['key'] in excl}
    allc = children + rcards
    for i, c in enumerate(allc):
        if c['key'] not in names:
            continue
        props = ['Speed %s;' % f(c['speed']), 'Radius %s;' % f(c['radius']), 'Height %s;' % f(c['height'])]
        w('class RSQGO_K_%s : %s { Default { %s } }' % (c['name'], 'RSQFX_DecorCard' if c.get('decor') else 'RSQFX_Card',
                                                       ' '.join(props)))
    for k, mp in sorted(marks.items(), key=lambda kv: kv[1]['kind']):
        props = ['Radius %s;' % f(mp['radius']), 'Height %s;' % f(mp['height']), 'Scale %s;' % f(mp['scale']),
                 'Alpha %s;' % f(mp['alpha']), 'RenderStyle %s;' % zstr(mp['style'].capitalize())]
        if mp['mws']:
            props.append('+MOVEWITHSECTOR')
        w('class %s : RSQFX_Mark { Default { %s } States { Spawn: %s %s -1; Stop; } }' % (
            MARK_CLASS[mp['kind']], ' '.join(props), mp['spr'], mp['fr']))
    w('')
    w('extend class RSQGO_Data')
    w('{')
    w('\tconst FX_NCARDS = %d;' % len(allc))
    w('\tconst FX_NTEX = %d;' % len(looks.texlist))
    w('')
    w('\tvoid BuildFx()')
    w('\t{')
    w('\t\tint c0 = cName.Size();')
    w('\t\tint t0 = tTex.Size();')
    for key in looks.texlist:
        w('\t\tFxTex(%s);' % zstr(plan[key]))
    for ty, (tex, inv) in enumerate(ftypes):
        w('\t\tFxFloorTex(%s, %d);   // %s' % (zstr(tex), [x.lower() for x in invs].index(inv.lower()), inv))
    for k, mp in sorted(marks.items(), key=lambda kv: kv[1]['kind']):
        w('\t\tFxMarkType(%d, %s, %d, %s, %s, %d, %s, %d, %s, %s);   // BD\'s %s' % (
            0 if mp['kind'] == 'floor' else 1, zstr(MARK_CLASS[mp['kind']]), mp['life'], f(mp['grav']), f(mp['thrust']),
            mp['ttic'], f(mp['height']), mp['death'], 'true' if mp['bounce'] else 'false', f(mp['bf']), mp['name']))
    for i, c in enumerate(allc):
        land = c.get('land', {'spot': '', 'sound': '', 'splash': [], 'wallsplash': []})
        w('\t\t// %d %s' % (i, c['name']))
        w('\t\tAddCard(%d, %s, %s, %s, %s, %s, %s, %s, %s, %s, %d, %s, %s, %s, %s, %d, %s, %s, %s);' % (
            c['kind'], 'C_EXACT' if c.get('exact') else str(c.get('cat', 0)), zstr(c['name']), f(c['speed']), f(c['grav']), 'true' if c['missile'] else 'false',
            'true' if c['noclip'] else 'false', c['style'], zstr(c['decal']), zstr(land['spot']), c.get('life', 1),
            zstr(land['sound']), f(c['radius']), 'true' if c.get('stopmove') else 'false',
            'true' if c['nointeraction'] else 'false', c['bmask'], f(c['wallbf']), f(c['bf']), f(c['mass'])))
        # its switch (1 bullet impacts, 2 decorations, 3 combat), for a decoration card how it plays (1 one-shot, 2 a
        # loop), and flags (1: exact, every track unthinned; 2: a combat card, its tracks play in a fight)
        w('\t\tFxCardInfo(%d, %d, %d);' % (2 if c.get('decor') else (3 if c.get('combat') else 1),
                                          {'oneshot': 1, 'persist': 2}.get(c.get('decor'), 0),
                                          (1 if c.get('exact') else 0) | (2 if c.get('combat') else 0)))
        for b in STATE.get('decor_bases', {}).get(c['key'], []) if c.get('decor') else []:
            w('\t\tFxDecorBase(%s);' % zstr(b))
        if c['kind'] == K_IMPACT:
            w('\t\tFxRoot();')
            for b in c['branches']:
                w('\t\tFxBranch(%d, %d, %s, %s);   // %s' % (b['ctx'], b['ft'], f(b['w'], 6), 'true' if b['play'] else 'false',
                                                          ('air' if b['ctx'] == CTX_AIR else ('floor' if b['ft'] < 0 else
                                                                                               'floor: ' + invs[b['ft']]))))
                if b['track']:
                    v = b['track']
                    w('\t\tFxTrack(%d, %d, %d, %d);' % (v['start'], v['life'], v['loop_from'], v['loop_per']))
                    kf_lines(w, v)
                for kd in b['kids']:
                    w('\t\tFxKid(%d, c0 + %d, %d, %d, %d, %d, %s);   // %s' % (
                        kd['tic'], kd['card'], kd['mode'], kd['count'], kd['interval'], kd['flags'], rr(kd['r']), kd['cls']))
                for m in b['marks']:
                    w('\t\tFxMark(%d, %d, %s);   // %s' % (m['tic'], 0 if m['kind'] == 'floor' else 1,
                                                       ', '.join(f(x) for x in m['off']), m['cls']))
                for t in sorted(b['jobs']):
                    w('\t\tFxJob(%d, %d);' % (t, b['jobno'][t]))
                for t, s in b['sounds']:
                    w('\t\tFxSound(%d, %s);' % (t, zstr(s)))
            continue
        for v in c['variants']:
            w('\t\tAddVar(%s%s);' % (cards.vargs(v), ', true' if v.get('wet') else ''))
            if v.get('exit'):
                w('\t\tFxVarExit(%d, %d, %d, %d);   // BD\'s random way out of its loop: A_Jump(%d) each pass' % (
                    v['exit'] + (v['exit'][0],)))
            kf_lines(w, v)
        for v in land['splash']:
            w('\t\tAddSplash(%s, %d);' % (cards.vargs(v), v.get('grp', -1)))
            kf_lines(w, v)
        for v in land['wallsplash']:
            w('\t\tAddWSplash(%s, %d);' % (cards.vargs(v), v.get('grp', -1)))
            kf_lines(w, v)
        for kd in c['kids']:
            w('\t\tAddKid(%d, %d, 99, %s, %s, %d, %d, %d, %d, false, %s);' % (
                kd['path'], kd['tic'], ('c0 + %d' % kd['card']) if kd['card'] >= 0 else '-1', zstr(kd['cls']),
                kd['mode'], kd['count'], kd['interval'], kd['flags'], rr(kd['r'])))
    w('\t}')
    w('}')
    w('')
    w('class RSQFX_Jobs play')
    w('{')
    w('\t// BD\'s own spawn calls for the children that stay BD\'s actors (fx_cards.py job_call), by job number.')
    w('\tstatic void Run(Actor a, int job)')
    w('\t{')
    w('\t\tif (!a) return;')
    w('\t\tString n;')
    w('\t\tswitch (job)')
    w('\t\t{')
    for j, (cname, bno, t, b) in enumerate(JOBS):
        w('\t\tcase %d:   // %s branch %d tic %d' % (j, cname, bno, t))
        for line in b['jobs'][t]:
            w('\t\t\t%s' % line)
        w('\t\t\tbreak;')
    w('\t\t}')
    w('\t}')
    w('')
    w('\t// UnderwaterHitPuff and its kind leave at once when waterlevel < 1: only Transfer_Heights or a 3D floor can')
    w('\t// put water at a point in this engine, so without either BD\'s actor would do nothing and is not spawned.')
    w('\tstatic bool WaterPossible(Actor a)')
    w('\t{')
    w('\t\tlet s = a.CurSector;')
    w('\t\treturn s && (s.heightsec != null || s.Get3DFloorCount() > 0);')
    w('\t}')
    w('}')
    with open(path, 'w', encoding='utf-8', newline='\n') as fh:
        fh.write('\n'.join(L) + '\n')


JOBS = []


def number_jobs(rcards):
    del JOBS[:]
    for c in rcards:
        for bi, b in enumerate(c['branches']):
            b['jobno'] = {}
            for t in sorted(b['jobs']):
                b['jobno'][t] = len(JOBS)
                JOBS.append((c['name'], bi, t, b))


def write_modeldef(marks, models, path, bdn):
    L = ['// RSQ FX bullet-mark MODELDEF -- GENERATED by Gore/tools/gen_fx.py (fx_cards.py) from %s. Never hand-edit.' % bdn,
         '// BD\'s own model blocks for its bullet marks, renamed to our mark classes: MODELDEF matches the exact class, so',
         '// without these our marks would draw as sprites. The paths are BD\'s (models/bulletdecals): BD must be loaded.', '']
    for k, mp in sorted(marks.items(), key=lambda kv: kv[1]['kind']):
        for _, blk in models.get(k, []):
            blk = '\n'.join(ln.rstrip() for ln in blk.split('\n'))
            L.append(re.sub(r'(?i)^(\s*model\s+)\w+', r'\g<1>' + MARK_CLASS[mp['kind']], blk, count=1))
            L.append('')
    with open(path, 'w', encoding='utf-8', newline='\n') as fh:
        fh.write('\n'.join(L))


def write_summary(children, rcards, rleft, kind, marks, looks, ftypes, invs, excl, path, bdn, world):
    L = ['RSQ FX cards (phase 1 bullet impacts, 2 decorations, 3 combat) -- GENERATED by Gore/tools/gen_fx.py (fx_cards.py) from %s. Never hand-edit.' % bdn, '']
    L.append('== Roots (taken over by name): %d' % len(rcards))
    for c in rcards:
        L.append('  %s' % c['name'])
        for bi, b in enumerate(c['branches']):
            ctx = 'air' if b['ctx'] == CTX_AIR else ('floor' if b['ft'] < 0 else 'floor ' + invs[b['ft']])
            tr = b['track']
            L.append('    branch %d %-18s w %.3f%s track %s; kids %s; marks %s; BD actors %s; sounds %s' % (
                bi, ctx, b['w'], ' (playsim pick)' if b['play'] else '',
                ('%d frames from tic %d, life %d' % (len([k for k in tr['kf'] if k[1] >= 0]), tr['start'], tr['life'])) if tr else 'none',
                ', '.join('%s%s@%d' % (k['cls'], ('x%d' % k['count']) if k['count'] > 1 else '', k['tic']) for k in b['kids']) or '-',
                ', '.join('%s@%d' % (m['cls'], m['tic']) for m in b['marks']) or '-',
                ', '.join('%s@%d' % (re.search(r'n = "(\w+)"', ln).group(1), t) for t, lines in sorted(b['jobs'].items())
                          for ln in lines) or '-',
                ', '.join('%s@%d' % (s, t) for t, s in b['sounds']) or '-'))
    L.append('== Roots left to BD: %s' % (', '.join('%s (%s)' % x for x in rleft) or 'none'))
    L.append('')
    L.append('== Child cards: %d (taken over by name too: the exclusive ones)' % len(children))
    for c in children:
        L.append('  %-28s %s; %d track(s); scale %s%s' % (
            c['name'], 'exclusive, by name' if c['key'] in excl else 'shared: only when a root spawns it',
            len(c['variants']), '/'.join('%s>%s' % tuple(f(s, 2) for s in cards.track_scale(v)) for v in c['variants']),
            ('; splash' if c['land']['splash'] or c['land']['wallsplash'] else '') +
            ('; kids ' + ', '.join(k['cls'] for k in c['kids']) if c['kids'] else '')))
    L.append('')
    L.append('== Marks')
    for k, mp in sorted(marks.items()):
        L.append('  %s -> %s: life %d, gravity %s, thrust %s at tic %d, height %s, radius %s, Death %d tics, %s%s%s' % (
            mp['name'], MARK_CLASS[mp['kind']], mp['life'], f(mp['grav']), f(mp['thrust']), mp['ttic'], f(mp['height']),
            f(mp['radius']), mp['death'], mp['spr'] + mp['fr'], ', MOVEWITHSECTOR' if mp['mws'] else '',
            (', bounces once on the floor (BounceFactor %s)' % f(mp['bf'])) if mp['bounce'] else ''))
    L.append('')
    L.append('== Children that stay BD\'s actors (spawned by BD\'s own call, from a job)')
    for k, v in sorted(kind.items(), key=lambda kv: world.cls[kv[0]].name.lower()):
        if v[0] in ('actor', 'wet', 'unused'):
            L.append('  %-28s %s' % (world.cls[k].name, v[1]))
    L.append('')
    L.append('== Phase 2: what decorations and pickups spawn, taken over by name (behind rsqgo_fx_decor): sight culled')
    for c in children:
        if c.get('decor'):
            note = STATE.get('decor', {}).get(c['key'], (None, None))[1]
            L.append('  %-28s %s%s' % (c['name'], {'persist': 'a loop: an emitter keeps BD\'s actor while a player could see it'}.get(
                c['decor'], 'one-shot: BD\'s actor, made only where a player could see it'), ('; ' + note) if note else ''))
    L.append('== Phase 2: what decorations and pickups spawn that stays BD\'s')
    for k, why in sorted(STATE.get('decor_left', {}).items(), key=lambda kv: world.cls[kv[0]].name.lower()):
        L.append('  %-28s %s' % (world.cls[k].name, why))
    L.append('')
    L.append('== Phase 3: BD\'s fire, smoke, explosion flares and trails in a fight, taken over by name (behind '
             'rsqgo_fx_combat): tracks, exact flight (fx_exact.zs), rig-proven per tic (tools/fx_combat_proof.txt)')
    for c in children:
        if c.get('combat'):
            ex = [v['exit'] for v in c['variants'] if v.get('exit')]
            L.append('  %-28s %s; %d track(s), life %d%s%s' % (
                c['name'], 'a decoration class too (sight culled only from a decoration)' if c.get('decor') else 'by name',
                len([v for v in c['variants'] if not v.get('wet')]), c['life'],
                ('; random way out: A_Jump(%d) after each pass (first %d, then %d tics), tail %d' % ex[0]) if ex else '',
                ('; kids ' + ', '.join(k['cls'] for k in c['kids'])) if c['kids'] else ''))
    L.append('== Phase 3: candidates the simulator cannot play (they stay BD\'s)')
    for k, why in sorted(STATE.get('combat_refused', {}).items(), key=lambda kv: world.cls[kv[0]].name.lower()):
        L.append('  %-28s %s' % (world.cls[k].name, why))
    L.append('')
    L.append('== BD\'s floor types (SPLASH.acs BDCheckFloorType, in order): %s' % (
        '; '.join('%s=%s' % x for x in ftypes) or 'NOT FOUND'))
    L.append('== Frames: %d of BD\'s own sprite lumps; sprite frames not found: %s' % (
        len(looks.texlist), ', '.join(sorted(looks.missing)) or 'none'))
    with open(path, 'w', encoding='utf-8', newline='\n') as fh:
        fh.write('\n'.join(L) + '\n')


def write_phase1(world, g, rows, pk3, models, lightinfo, root):
    children, rcards, rleft, kind, marks, looks, ftypes, invs = make(world, g, pk3, models, lightinfo,
                                                                     set(STATE.get('combat_key', ())))
    excl = set(STATE.get('byname', ()))
    number_jobs(rcards)
    bdn = gen_fx.pack_names(pk3)
    for rel in (ZS_OUT, SUMMARY_OUT):
        os.makedirs(os.path.dirname(os.path.join(root, rel)), exist_ok=True)
    plan = bd_lumps(looks, root)
    write_zscript(children, rcards, marks, looks, plan, ftypes, invs, os.path.join(root, ZS_OUT), bdn, excl)
    write_modeldef(marks, models, os.path.join(root, MODELDEF_OUT), bdn)
    write_summary(children, rcards, rleft, kind, marks, looks, ftypes, invs, excl, os.path.join(root, SUMMARY_OUT), bdn,
                  world)
    return [os.path.join(root, ZS_OUT), os.path.join(root, MODELDEF_OUT),
            os.path.join(root, SUMMARY_OUT)]
