#!/usr/bin/env python3
"""gen_fx.py -- RSQ FX (inside RSQ Gore): the takeover table of Brutal Doom 22's NON-gore visual spam, generated from
BD's own DECORATE, GLDEFS, MODELDEF and ACS, plus the phase 1 output (bullet impacts) through fx_cards.py.

    python3 -I Gore/tools/gen_fx.py <brutal22test6.pk3> [<BD_VoxelPack.pk3> [<BD22 VR pk3>]]

Reads the pk3s straight from their zips (read-only), in load order: Brutal Doom 22, then the voxel pack the owner loads
after it (its decorations replace BD's and spawn their own flames). Writes (never hand-edit any of them):

    Gore/generated/fx_takeover_table.txt    one row per class of the three families, tab-separated
    Gore/generated/fx_takeover_summary.txt  counts per family / category / phase, what stays an actor and why, lights,
                                            the classes RSQ Gore and RSQ Score already claim (never claimed here)
    Gore/zscript/rsqgo/fx_cards.zs          phase 1 cards (fx_cards.py)
    (no frames of ours: a track shows BD's own sprite lump by name, fx.zs FxTex; graphics/rsqfx is gone since phase 3)
    Gore/MODELDEF.fx                        phase 1: BD's bullet-hole model blocks, renamed to our mark classes
    Gore/generated/fx_cards_summary.txt     phase 1: what each card does, what is left to BD and why

THE THREE FAMILIES (the census of 2026-12-03, see Gore/README.md "RSQ FX"):
  impacts      BD's bullet puffs (HitPuff, which replaces BulletPuff, and its descendants), RicoChet and its
               descendants, and everything they spawn, transitively.
  decorations  BD's map decorations: every class of actors/DECORATIONS/ and actors/MapEnhancementSystem/, every class
               that replaces a Doom map thing, every class BD's ACS spawns by name; and everything they spawn.
  fx           fire, smoke, explosions, trails, flares, sparks and particles anywhere in BD (by name), their
               descendants, and everything they spawn.
A class found by more than one family keeps the first (impacts, decorations, fx).

CATEGORIES. impact (the RicoChet family and what only it spawns), decoration emitter (a decoration that spawns
something), fire, smoke, explosion, trail, flare, spark (sparks and particles), decoration (a decoration that spawns
nothing: a static prop), other; and STAYS ACTOR, with the reason, for anything that affects play: damage
(Damage / A_Explode / attacks), items and inventory, ACS (other than BD's floor-type liquid checks), monsters, solid or
shootable things, monster alerts, and anything a MODELDEF model draws (a VisualThinker draws sprites only). A class
whose shown frames carry a GLDEFS light is flagged in the light column: a takeover must keep the light (a light
carrier with the same light for the same tics) or leave the class to BD; the plan column says which.

NEVER CLAIMED: a class RSQ Gore's own table claims (Gore/generated/takeover_table.txt, any phase) or RSQ Score's
exact-name takeover set (Score/zscript/rsscore/head.zs FROM[]). Those are listed in the summary and skipped.

Deterministic: rows sorted by family, category, then class name (case-insensitive).
"""
import functools
import os
import re
import sys
import zipfile

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import decorate  # noqa: E402
import cards  # noqa: E402
import gen_gore  # noqa: E402

GORE = gen_gore.GORE
OUT = os.path.join(GORE, 'generated')
GORE_TABLE = os.path.join(OUT, 'takeover_table.txt')

FAMILIES = ('impacts', 'decorations', 'fx')
CATEGORIES = ('impact', 'decoration emitter', 'decoration', 'fire', 'smoke', 'explosion', 'trail', 'flare', 'spark',
              'other', 'stays actor')
PHASE_OF = {'impact': 1, 'decoration emitter': 2, 'decoration': 2, 'fire': 3, 'smoke': 3, 'explosion': 3, 'trail': 3,
            'flare': 3, 'spark': 3, 'other': 3, 'stays actor': '-'}

# family roots
IMPACT_ROOTS = ('hitpuff', 'ricochet')                  # HitPuff replaces BulletPuff; RicoChet is what it spawns
DECOR_FILES = ('actors/decorations/', 'actors/mapenhancementsystem/')
FX_NAME = re.compile(r'flare|smoke|fire|flame|burn|ember|explos|blast|trail|spark|particle|puff', re.I)
# the category by name (first match wins); a class that matches none takes its parent's, else its family's default
CAT_RULES = [
    ('flare', r'flare|lensfl'),
    ('trail', r'trail'),
    ('smoke', r'smoke|smok|dust|cloud|steam|mist'),
    ('explosion', r'explos|blast|boom|shockwave'),
    ('fire', r'fire|flame|burn|ember|torch|candle|lava|inferno'),
    ('spark', r'spark|particle|ricochet|chunk|debris|bubul|bubble|splash|wave'),
]
CAT_RULES = [(c, re.compile(r, re.I)) for c, r in CAT_RULES]

# what makes a class STAY an actor (its own or inherited states / properties)
DAMAGE_CALLS = re.compile(r'\b(A_Explode|A_RadiusThrust|A_CustomMeleeAttack|A_MeleeAttack|A_CustomBulletAttack|'
                          r'A_FireBullets|A_RailAttack|A_CustomRailgun|A_BFGSpray|A_DamageTarget|A_DamageMaster|'
                          r'A_DamageChildren|A_DamageSiblings|A_DamageTracer|A_DamageSelf|A_KillTarget|A_KillMaster|'
                          r'A_KillChildren|A_KillSiblings|A_Die|A_SpawnDebris_Damage|Thing_Damage\w*|A_CustomComboAttack|'
                          r'A_Blast|A_VileAttack|A_SkullAttack|A_PainAttack|A_BrainSpit|A_CPosAttack|A_SPosAttack|'
                          r'A_PosAttack|A_SargAttack|A_HeadAttack|A_BruisAttack|A_TroopAttack|A_FatAttack\d|'
                          r'A_CyberAttack|A_SkelMissile|A_SkelFist|A_Tracer|A_SeekerMissile|A_Mushroom)\b', re.I)
INV_CALLS = re.compile(r'\b(A_GiveInventory|A_TakeInventory|A_RadiusGive|A_GiveToTarget|A_TakeFromTarget|'
                       r'A_GiveToChildren|A_GiveToSiblings|A_SetInventory|A_DropInventory|A_SelectWeapon|'
                       r'GiveInventory|TakeInventory)\b', re.I)
AI_CALLS = re.compile(r'\b(A_Look\w*|A_Chase|A_Wander|A_FaceTarget|A_AlertMonsters|A_ClearTarget|A_SetSpecies|'
                      r'A_CheckSight\w*|A_LookEx|A_JumpIfTargetInLOS|A_JumpIfCloser)\b', re.I)
ACS_CALL = re.compile(r'\bACS_\w+\s*\(\s*"?([\w.]+)"?', re.I)
ACS_OK = re.compile(r'^BDCheckFloorType\d*$', re.I)      # BD's floor-type liquid checks: replaced by a direct floor test
PLAY_FLAGS = ('shootable', 'solid', 'ismonster', 'countkill', 'countitem', 'pushable', 'special', 'touchy',
              'vulnerable', 'bumpspecial', 'usespecial')
INV_ENGINE = {'inventory', 'custominventory', 'health', 'ammo', 'weapon', 'armor', 'basicarmorpickup',
              'basicarmorbonus', 'powerupgiver', 'powerup', 'key', 'puzzleitem', 'backpackitem', 'mapreveal',
              'fakeinventory', 'healthpickup', 'weaponpiece', 'weaponholder', 'scoreitem', 'playerpawn'}

COLS = ('class', 'family', 'category', 'phase', 'owner', 'parent', 'source', 'replaces', 'flags', 'spawn_shape',
        'spawn_spawns', 'death_spawns', 'light', 'stays', 'spawners', 'plan', 'why')


# ------------------------------------------------------------------ BD's other lumps
SHORTS = ('BD', 'VOX', 'P3', 'P4')


def packs_of(pk3):
    """The pk3 paths, in load order: one path, or a tuple of them."""
    return list(pk3) if isinstance(pk3, (tuple, list)) else [pk3]


def pack_list(pk3):
    """[(path, short name)] for decorate.World and cards (BD, VOX, ...)."""
    return [(p, SHORTS[i]) for i, p in enumerate(packs_of(pk3))]


def pack_names(pk3):
    return ' + '.join(os.path.basename(p) for p in packs_of(pk3))


def lumps(pk3, pred):
    out = []
    for path in packs_of(pk3):
        z = zipfile.ZipFile(path)
        for n in sorted(z.namelist()):
            if not n.endswith('/') and pred(n):
                out.append((n, z.read(n).decode('latin-1')))
    return out


def modeldef_blocks(pk3):
    """class (lower) -> [block text] for every `Model <class> { ... }` in BD's MODELDEF lumps (root-level modeldef*)."""
    out = {}
    for n, t in lumps(pk3, lambda n: '/' not in n and n.lower().startswith('modeldef')):
        t = decorate.strip_comments(t)
        for m in re.finditer(r'(?im)^\s*model\s+(\w+)\s*\{', t):
            j = decorate.match_brace(t, m.end() - 1)
            out.setdefault(m.group(1).lower(), []).append((n, t[m.start():j + 1].strip()))
    return out


def gldefs(pk3):
    """(lights: name(lower) -> kind, objects: class(lower) -> [(frame prefix, light name)])."""
    lights, objects = {}, {}
    for n, t in lumps(pk3, lambda n: '/' not in n and n.lower().startswith('gldefs')):
        t = decorate.strip_comments(t)
        for m in re.finditer(r'(?im)^\s*(pointlight|pulselight|flickerlight2?|sectorlight|spotlight)\s+(\w+)', t):
            lights[m.group(2).lower()] = m.group(1).lower()
        for m in re.finditer(r'(?im)^\s*object\s+(\w+)\s*\{', t):
            j = decorate.match_brace(t, m.end() - 1)
            body = t[m.end():j]
            for fm in re.finditer(r'(?i)frame\s+(\w+)\s*\{[^}]*?light\s+"?(\w+)"?', body):
                objects.setdefault(m.group(1).lower(), []).append((fm.group(1).upper(), fm.group(2).lower()))
    return lights, objects


def acs_spawns(pk3):
    """class names BD's ACS sources spawn by literal name (Spawn / SpawnForced / SpawnSpot...): name(lower) -> files."""
    out = {}
    rx = re.compile(r'\b(?:Spawn|SpawnForced|SpawnSpot|SpawnSpotForced|SpawnSpotFacing|SpawnSpotFacingForced|'
                    r'SpawnProjectile)\s*\(\s*"(\w+)"', re.I)
    for n, t in lumps(pk3, lambda n: n.lower().endswith('.acs') and '_archive' not in n.lower()):
        for m in rx.finditer(t):
            out.setdefault(m.group(1).lower(), set()).add(n.split('/')[-1])
    return out


def acs_text(pk3):
    return '\n'.join(t for n, t in lumps(pk3, lambda n: n.lower().endswith('.acs') and '_archive' not in n.lower()))


# ------------------------------------------------------------------ claims of the other mods
ROUNDS_ZS = os.path.join(GORE, 'zscript', 'rsqgo', 'rounds.zs')


@functools.lru_cache(maxsize=None)
def rounds_claims():
    """BD's tracer bullets Monster Rounds takes over (Gore/zscript/rsqgo/rounds.zs RdBuild's names[]), lower case:
    RSQ FX never claims them."""
    try:
        t = open(ROUNDS_ZS, encoding='utf-8').read()
    except OSError:
        return set()
    m = re.search(r'names\[\]\s*=\s*\{([^}]*)\}', t)
    return {x.lower() for x in re.findall(r"'(\w+)'", m.group(1))} if m else set()


def gore_claims():
    """Every class RSQ Gore's own generated table lists (any phase, any owner), and Monster Rounds' tracer bullets
    (rounds_claims), lower case."""
    out = set(rounds_claims())
    try:
        with open(GORE_TABLE, encoding='utf-8') as fh:
            for ln in fh:
                if ln.startswith('#') or ln.startswith('class\t'):
                    continue
                out.add(ln.split('\t', 1)[0].strip().lower())
    except OSError:
        pass
    return out


# ------------------------------------------------------------------ the world's spawn graph
# The labels the ENGINE enters (a custom label is reached only by a jump, which reach_states follows).
ENTRY = re.compile(r'^(spawn|see|melee|missile|pain|death|xdeath|crash|xcrash|burn|ice|disintegrate|raise|heal|wound|'
                   r'ready|fire|altfire|hold|althold|reload|zoom|user\d|deselect|select|flash|altflash|pickup|use|drop|'
                   r'bounce|greetings|yes|no|active|inactive|idle|crush|gendercheck|deathsound)(\.|$)', re.I)


class Graph:
    def __init__(self, world, pk3):
        self.w = world
        self.spawns = {}         # key -> set of spawned class keys (states the class can reach: reach_states)
        self.spawners = {}       # key -> set of spawner keys
        self.reach = {}
        for k in world.order:
            out = set()
            for d, i in self.reach_states(k):
                for m in decorate.SPAWN_RE.finditer(world.cls[d].states.S[i]['action']):
                    out.add(m.group(2).lower())
            self.spawns[k] = out
            for c in out:
                self.spawners.setdefault(c, set()).add(k)
        self.acs = acs_spawns(pk3)
        for c in self.acs:
            self.spawners.setdefault(c, set()).add('(acs)')

    def reach_states(self, k, only=None):
        """Every (definer, state index) class k can be in: from each of its labels (own, then inherited, nearest
        definition wins), following fall-through, loop, goto and every jump target (a quoted label looked up on k
        itself, or a state offset)."""
        if only is None and k in self.reach:
            return self.reach[k]
        w = self.w
        labels = []
        for d in self.state_owners(k):
            labels += [lb for lb in w.cls[d].states.order if lb not in labels and
                       (ENTRY.match(lb) if only is None else lb == only)]
        todo, seen = [], set()
        for lb in labels:
            r = w.find_label(k, lb)
            if r and r[1][0] == 'idx':
                todo.append((r[0], r[1][1]))
            elif r and r[1][0] == 'flow' and r[1][1][0] == 'goto':
                g = w.goto(r[0], r[1][1][1])
                if g and g[0] != 'flow':
                    todo.append(g)
        while todo:
            loc = todo.pop()
            if loc in seen or loc[0] not in w.cls or w.cls[loc[0]].states is None:
                continue
            st = w.cls[loc[0]].states
            if not (0 <= loc[1] < len(st.S)):
                continue
            seen.add(loc)
            d, i = loc
            nx = st.nxt[i]
            if nx[0] == 'seq':
                todo.append((d, i + 1))
            elif nx[0] == 'loop':
                todo.append((d, nx[1]))
            elif nx[0] == 'goto':
                g = w.goto(d, nx[1])
                if g and g[0] != 'flow':
                    todo.append(g)
            for name, args in cards.calls_in(st.S[i]['action']):
                if name.lower().startswith(('a_jump', 'a_check')) or name.lower() in ('a_checkfloor', 'a_checkceiling'):
                    for a in args:
                        a = a.strip()
                        if a.startswith('"'):
                            r = w.find_label(k, a.strip('"'))
                            if r and r[1][0] == 'idx':
                                todo.append((r[0], r[1][1]))
                        elif re.match(r'^\d+$', a) and not name.lower().startswith('a_jumpif') and name.lower() != 'a_jump':
                            pass
                    if name.lower() == 'a_jump':
                        for a in args[1:]:
                            if re.match(r'^\d+$', a.strip()):
                                todo.append((d, i + int(a)))
                    elif args and re.match(r'^\d+$', args[-1].strip()):
                        todo.append((d, i + int(args[-1])))
        if only is not None:
            return sorted(seen)
        self.reach[k] = sorted(seen)
        return self.reach[k]

    def state_owners(self, k):
        """The classes whose States blocks this class can run: its own and every ancestor's (inherited labels)."""
        return [d for d in self.w.chain(k) if self.w.cls[d].states is not None]

    def closure(self, roots):
        """The roots, what they spawn and their descendants, transitively; never through a monster or an item (what a
        monster or an item spawns is not this family's: it is listed under its own name rules, or not at all)."""
        seen, stack = [], list(roots)
        while stack:
            k = stack.pop()
            if k in seen or k not in self.w.cls:
                continue
            seen.append(k)
            if k not in roots and self.is_actor_thing(k):
                continue
            for c in sorted(self.spawns.get(k, ())):
                stack.append(c)
            for c in self.w.descendants(k):
                stack.append(c)
        return seen

    def is_actor_thing(self, k):
        fl = self.w.flags(k)
        return bool(fl.get('ismonster') or fl.get('countkill') or
                    (self.w.engine_parent(k) or '').lower() in INV_ENGINE)

    def spawn_closure(self, roots):
        """What the roots spawn, transitively (spawns only: no descendants)."""
        seen, stack = [], list(roots)
        while stack:
            k = stack.pop()
            if k in seen or k not in self.w.cls:
                continue
            seen.append(k)
            stack += sorted(self.spawns.get(k, ()), reverse=True)
        return seen

    def actions(self, k):
        return [self.w.cls[d].states.S[i]['action'] for d, i in self.reach_states(k)]

    def frames(self, k):
        """(sprite, frame) of every state with tics != 0 the class can show (reach_states)."""
        out = set()
        for d, i in self.reach_states(k):
            s = self.w.cls[d].states.S[i]
            if s['tics'] != (0, 0) and s['sprite'] not in ('TNT1', '####', '----'):
                out.add((s['sprite'], s['frame']))
        return out


def stays_reason(world, g, k, models):
    """Why class k must stay an actor (it affects play, or only an actor can draw it), or None."""
    fl = world.flags(k)
    why = []
    eng = (world.engine_parent(k) or '').lower()
    if eng in INV_ENGINE:
        why.append('an item (%s)' % world.engine_parent(k))
    for f in PLAY_FLAGS:
        if fl.get(f):
            why.append('+' + f.upper())
            break
    acts = g.actions(k)
    if fl.get('missile') and damage_of(world, k) > 0:
        why.append('a damaging missile (Damage %s)' % damage_of(world, k))
    for a in acts:
        m = DAMAGE_CALLS.search(a)
        if m:
            why.append('deals damage (%s)' % m.group(1))
            break
    for a in acts:
        m = INV_CALLS.search(a)
        if m:
            why.append('inventory (%s)' % m.group(1))
            break
    for a in acts:
        m = AI_CALLS.search(a)
        if m:
            why.append('monster logic (%s)' % m.group(1))
            break
    for a in acts:
        for m in ACS_CALL.finditer(a):
            if not ACS_OK.match(m.group(1)):
                why.append('ACS (%s)' % m.group(1))
                break
    if k in puff_set(world):
        why.append('a hitscan puff (%s)' % puff_set(world)[k])
    if k in models:
        why.append('drawn by a MODELDEF model')
    return '; '.join(why) or None


PUFF_CALLS = re.compile(r'\b(A_FireBullets|A_CustomBulletAttack|A_RailAttack|A_CustomRailgun|A_CustomPunch|A_LineAttack|'
                        r'A_Saw|A_BulletAttack|A_FireProjectile|LineAttack|A_CustomComboAttack)\s*\(([^)]*(?:\([^)]*\)[^)]*)*)\)', re.I)
PUFF_FLAGS = ('puffonactors', 'alwayspuff', 'puffgetsowner')     # (BD sets BLOODLESSIMPACT on plain effects too)
_PUFFS = {}


def puff_set(world):
    """{key: why} of every class an attack uses as its puff (named in a hitscan / rail / punch / saw call) or flagged as
    one: the engine's attack spawns it and reads it (damage type, flags), so it must stay BD's own class."""
    if id(world) in _PUFFS:
        return _PUFFS[id(world)]
    out = {}
    low = {world.cls[k].name.lower(): k for k in world.order}
    for k in world.order:
        st = world.cls[k].states
        if st is None:
            continue
        for s in st.S:
            for m in PUFF_CALLS.finditer(s.get('action') or ''):
                for q in re.findall(r'"([^"]+)"', m.group(2)):
                    kk = low.get(q.lower())
                    if kk is not None:
                        out.setdefault(kk, 'named in %s' % m.group(1))
    for k in world.order:
        fl = world.flags(k)
        for f in PUFF_FLAGS:
            if fl.get(f):
                out.setdefault(k, '+%s' % f.upper())
                break
    _PUFFS[id(world)] = out
    return out


def damage_of(world, k):
    """A missile's Damage property through inheritance (0 if none); read from the class body text."""
    for kk in world.chain(k):
        a = world.cls[kk]
        v = getattr(a, '_damage', None)
        if v is not None:
            return v
    return 0


def read_damage(world, pk3):
    """Damage N of every class (decorate.py keeps no Damage): parsed from the DECORATE source text of each class."""
    zs = {short: zipfile.ZipFile(path) for path, short in pack_list(pk3)}
    cache = {}
    for k in world.order:
        a = world.cls[k]
        short, path = a.source.split(':', 1)
        if a.source not in cache:
            cache[a.source] = decorate.strip_comments(zs[short].read(path).decode('latin-1'))
        t = cache[a.source]
        m = re.search(r'(?im)^\s*actor\s+' + re.escape(a.name) + r'\b[^{]*\{', t)
        if not m:
            continue
        j = decorate.match_brace(t, m.end() - 1)
        body = t[m.end():j]
        sb = re.search(r'(?i)\bstates\b', body)
        props = body[:sb.start()] if sb else body
        # Damage N, or an expression: BD writes Damage (random(40, 40)); any expression but a plain 0 deals damage
        dm = re.search(r'(?im)^\s*damage\s+([^\n;]+)', props)
        if not dm:
            a._damage = None
            continue
        v = dm.group(1).strip()
        if re.match(r'^\d+$', v):
            a._damage = int(v)
        else:
            nums = [int(x) for x in re.findall(r'\d+', v)]
            a._damage = max(nums) if nums else 1


def lights_of(world, g, k, objects, lights):
    """'' or the GLDEFS lights a class's shown frames carry: 'FRAME=light(kind)' (exact class; an ancestor's
    object lights are listed with '^' because they apply only to that ancestor's own instances)."""
    out = []
    shown = g.frames(k)
    for owner in world.chain(k):
        for fr, ln in objects.get(owner, []):
            spr, letter = fr[:4], fr[4:5]
            hit = any(s == spr and (not letter or f == letter) for s, f in shown)
            out.append('%s%s=%s(%s)%s' % ('' if owner == k else '^', fr, ln, lights.get(ln, '?'),
                                          '' if hit else ' never shown'))
    return ', '.join(out)


def light_shown(light_text):
    return any(x and x != '-' and not x.startswith('^') and not x.endswith('never shown') for x in light_text.split(', '))


# ------------------------------------------------------------------ categorising
def category_by_name(world, k):
    for kk in world.chain(k):
        for c, rx in CAT_RULES:
            if rx.search(world.cls[kk].name):
                return c, ('name' if kk == k else 'inherits %s' % world.cls[kk].name)
    return None, None


def build(pk3):
    world = decorate.World(pack_list(pk3))
    read_damage(world, pk3)
    g = Graph(world, pk3)
    models = modeldef_blocks(pk3)
    lights, objects = gldefs(pk3)
    gore, score = gore_claims(), gen_gore.score_set()
    import fx_cards
    ph1 = fx_cards.phase1_claims(world, g)      # key -> 'root' | 'exclusive child' (the RicoChet family, phase 1)
    fx_cards.make(world, g, pk3, models, (lights, objects))
    ph2 = fx_cards.phase2_claims()                # key -> (oneshot | persist, note): phase 2, decorations
    d2left = fx_cards.STATE.get('decor_left', {})
    fam = {}
    # impacts
    imp_roots = [k for k in world.order if k in IMPACT_ROOTS]
    for k in g.closure(imp_roots):
        fam.setdefault(k, 'impacts')
    # decorations
    dec_roots = []
    for k in world.order:
        a = world.cls[k]
        src = a.source.split(':', 1)[1].lower()
        if src.startswith(DECOR_FILES) or k in g.acs or (a.replaces and a.replaces.lower() in DOOM_THINGS) or \
                (not a.source.startswith('BD:') and a.replaces):
            dec_roots.append(k)
    for k in g.closure(dec_roots):
        fam.setdefault(k, 'decorations')
    # fire / smoke / explosions / trails / flares / sparks by name
    fx_roots = [k for k in world.order if FX_NAME.search(world.cls[k].name)]
    for k in g.closure(fx_roots):
        fam.setdefault(k, 'fx')
    rows, skipped = [], []
    for k in world.order:
        if k not in fam:
            continue
        a = world.cls[k]
        if k in gore or k in score:
            skipped.append((a.name, fam[k], 'RSQ Score' if k in score else (
                'Monster Rounds' if k in rounds_claims() else 'RSQ Gore')))
            continue
        stays = stays_reason(world, g, k, models)
        lt = lights_of(world, g, k, objects, lights)
        if k in ph1:
            cat, why = 'impact', 'phase 1: %s' % ph1[k]
        else:
            cat, why = category_by_name(world, k)
            if fam[k] == 'decorations' and cat is None:
                cat = 'decoration emitter' if g.spawns.get(k) else 'decoration'
                why = 'decoration file / map thing / ACS spawn'
            elif cat is None:
                cat, why = 'other', 'no name rule'
            elif fam[k] == 'decorations' and g.spawns.get(k) and (a.replaces or k in g.acs or
                                                                  a.source.lower().split(':', 1)[1].startswith(DECOR_FILES)):
                cat, why = 'decoration emitter', 'a decoration that spawns (%s)' % why
        if stays and k not in ph1 and k not in ph2:
            why = '%s; %s' % (cat, why)
            cat = 'stays actor'
        fl = world.flags(k)
        bounce = fl.get('_bounce', False) or any(fl.get(f) for f in decorate.BOUNCE_FLAGS)
        flags = [f.upper() for f in ('noblockmap', 'nointeraction', 'missile', 'bounce', 'clientsideonly', 'noclip')
                 if (bounce if f == 'bounce' else fl.get(f))]
        sp = gen_gore.walk(world, k, 'Spawn')
        dth = gen_gore.walk(world, k, 'Death')
        sps = sorted(g.spawners.get(k, ()))
        spn = '%d: %s' % (len(sps), ', '.join(world.cls[x].name if x in world.cls else x for x in sps[:4]) +
                          (', ...' if len(sps) > 4 else '')) if sps else '-'
        if k in ph1:
            plan = fx_cards.plan_of(k)
        elif k in ph2:
            plan = 'phase 2: taken over by name; %s%s' % (
                {'persist': 'a loop: an emitter keeps BD\'s own actor while a player could see it'}.get(
                    ph2[k][0], 'one-shot: BD\'s own actor, made only where a player could see it'),
                ('; ' + ph2[k][1]) if ph2[k][1] else '')
        elif k in d2left:
            plan = 'phase 2: stays BD\'s (%s)' % d2left[k]
        elif cat == 'stays actor':
            plan = 'left to BD (affects play or needs an actor)'
        elif light_shown(lt):
            plan = 'phase %s: needs a light carrier (same light, same tics) or stays BD\'s' % PHASE_OF[cat]
        else:
            plan = 'phase %s' % PHASE_OF[cat]
        parent = a.parent or '-'
        if a.pkey and a.pkey not in world.cls:
            parent += ' (engine)'
        rows.append({
            'class': a.name, 'key': k, 'family': fam[k], 'category': cat,
            'phase': '1' if k in ph1 else ('2' if k in ph2 else str(PHASE_OF[cat])),
            'owner': 'bd' if cat == 'stays actor' or 'stays BD' in plan or 'BD\'s actor' in plan else 'fx',
            'parent': parent, 'source': a.source, 'replaces': a.replaces or '-', 'flags': ' '.join(flags) or '-',
            'spawn_shape': sp['shape'], 'spawn_spawns': gen_gore.fmt_spawns(sp, world),
            'death_spawns': gen_gore.fmt_spawns(dth, world) if dth['shape'] != 'none' else '-',
            'light': lt or '-', 'stays': stays or '-', 'spawners': spn, 'plan': plan, 'why': why or '-'})
    forder = {f: i for i, f in enumerate(FAMILIES)}
    corder = {c: i for i, c in enumerate(CATEGORIES)}
    rows.sort(key=lambda r: (forder[r['family']], corder[r['category']], r['class'].lower()))
    phase3(world, g, rows, pk3, models, (lights, objects))
    return world, g, rows, skipped, models, (lights, objects)


# ------------------------------------------------------------------ phase 3: combat (fire, smoke, explosions, trails)
PROOF = os.path.join(GORE, 'tools', 'fx_combat_proof.txt')


def read_proof(path=PROOF):
    """{class name lower: (result, evidence)} from the rig proof (Gore/tools/fx_combat_proof.txt, written by
    tools/fx_combat_proof.py from rig runs: a class is taken over only with result 'pass')."""
    out = {}
    if os.path.isfile(path):
        for ln in open(path, encoding='utf-8'):
            if ln.startswith('#') or not ln.strip():
                continue
            f = ln.rstrip('\n').split('\t')
            if len(f) >= 3:
                out[f[0].lower()] = (f[1], f[2])
    return out


def combat_candidates(world, g, rows):
    """The classes phase 3 may take over: every phase 3 row (fire, smoke, explosions, trails, flares, sparks) that
    nothing keeps BD's (no play flag, damage, inventory, ACS, model, puff, shown light), and every phase 2 decoration
    class that something other than a decoration spawns too (a rocket's ExplosionSmoke, a fight's RedFlare)."""
    import fx_cards
    dec = fx_cards.STATE.get('decor_bases', {})
    low = {world.cls[k].name.lower(): k for k in world.order}
    out = []
    for r in rows:
        k = r['key']
        if r['phase'] == '3' and r['owner'] == 'fx' and r['plan'] == 'phase 3':
            out.append(k)
        elif r['plan'].startswith('phase 2: taken over by name') and k in dec:
            bases = {low.get(b.lower()) for b in dec[k]}
            if set(g.spawners.get(k, ())) - bases:
                out.append(k)
    return out


def stays_in_place(world, g, k):
    """Why class k would stand where its spawner stands (inside the rocket, fireball or explosion that spawns it), or
    None when it flies clear: every spawn call gives it a velocity (A_SpawnItemEx's, or A_CustomMissile /
    A_SpawnProjectile with a Speed), or it falls. A VisualThinker inside another sprite or model is drawn hidden (rig,
    2026-12-03: a rocket's RocketFlare, a lamp's LensFlareAlt), so such a class stays BD's."""
    import fx_cards
    fl = world.flags(k)
    if not (fl.get('nogravity') or fl.get('nointeraction')) and cards.fnum(world.pval(k, 'gravity'), 1.0) > 0:
        return None
    speed = cards.fnum(world.pval(k, 'speed'), 0.0)
    for b in sorted(g.spawners.get(k, ())):
        if b not in world.cls:
            return 'spawned by %s' % b
        for func, args in fx_cards.spawn_calls(world, g, b, k):
            if func in ('a_custommissile', 'a_spawnprojectile', 'a_firecustommissile'):
                if speed == 0:
                    return '%s spawns it with no speed (Speed 0)' % world.cls[b].name
            elif func == 'a_spawnitemex':
                v = [cards.rng(x) for x in (args + [''] * 8)[3:6]]
                if all(x == (0.0, 0.0) for x in v):
                    return '%s spawns it with no velocity' % world.cls[b].name
            else:
                return '%s spawns it in place (%s)' % (world.cls[b].name, func)
    return None


def phase3(world, g, rows, pk3, models, lightinfo):
    """Phase 3 cards (fx_cards.make with the proven combat set) and the rows' plans."""
    import fx_cards
    cands = combat_candidates(world, g, rows)
    # what never flies clear of its spawner stays BD's (the rule for phase 3: only effects that leave their source)
    inplace = {k: stays_in_place(world, g, k) for k in cands}
    inplace = {k: v for k, v in inplace.items() if v}
    cands = [k for k in cands if k not in inplace]
    proof = read_proof()
    if os.environ.get('RSQFX_PROVE_ALL') == '1':        # a rig test build: every candidate (fx_combat_proof.py)
        take = set(cands)
    else:
        take = {k for k in cands if proof.get(world.cls[k].name.lower(), ('', ''))[0] == 'pass'}
    # every candidate the simulator can play (what fx_combat_proof.py tests), then the cards with the ones taken
    fx_cards.make(world, g, pk3, models, lightinfo, set(cands))
    playable = {c['key'] for c in fx_cards.STATE['cards'][0] if c.get('combat')}
    refused = dict(fx_cards.STATE.get('combat_left', {}))
    fx_cards.make(world, g, pk3, models, lightinfo, take & playable)
    fx_cards.STATE['combat_playable'] = playable
    fx_cards.STATE['combat_refused'] = refused
    taken = {c['key'] for c in fx_cards.STATE['cards'][0] if c.get('combat')}
    for r in rows:
        k = r['key']
        if k in inplace:
            note = ('stays BD\'s (it stays where its spawner is, inside its sprite or model, where a VisualThinker is '
                    'drawn hidden: %s)' % inplace[k])
            if r['phase'] == '3':
                r['plan'] = 'phase 3: ' + note
                r['owner'] = 'bd'
            else:
                r['plan'] += '; in a fight (not from a decoration): BD\'s own actor, never culled'
            continue
        if k not in cands:
            continue
        pr = proof.get(r['class'].lower())
        if k in taken:
            note = 'taken over by name; a VisualThinker track, rig-proven (%s)' % (pr[1] if pr else 'test build')
        elif k in refused:
            note = 'stays BD\'s (%s)' % refused[k]
        elif pr and pr[0] != 'pass':
            note = 'stays BD\'s (rig: %s)' % pr[1]
        else:
            note = 'stays BD\'s (not rig-checked)'
        if r['phase'] == '3':
            r['plan'] = 'phase 3: ' + note
            r['owner'] = 'fx' if k in taken else 'bd'
        else:
            r['plan'] += '; in a fight (not from a decoration): ' + ('phase 3 track' if k in taken else 'BD\'s own actor, never culled')


# Doom 2's decoration things (the classes BD's decorations replace by `replaces`): any thing that is not a monster,
# item, weapon or player. Kept short and literal: the names id's DECORATE uses.
DOOM_THINGS = {x.lower() for x in (
    'ExplosiveBarrel', 'TechLamp', 'TechLamp2', 'Column', 'RedTorch', 'BlueTorch', 'GreenTorch', 'ShortBlueTorch',
    'ShortRedTorch', 'ShortGreenTorch', 'Candelabra', 'Candlestick', 'BurningBarrel', 'TorchTree', 'BigTree',
    'Stalagtite', 'TechPillar', 'HeadsOnAStick', 'HeadOnAStick', 'TallGreenColumn', 'ShortGreenColumn', 'TallRedColumn',
    'ShortRedColumn', 'SkullColumn', 'HeartColumn', 'EvilEye', 'FloatingSkull', 'HeadCandles', 'HangNoGuts',
    'HangBNoBrain', 'HangTLookingDown', 'HangTSkull', 'HangTLookingUp', 'HangTNoBrain', 'Meat2', 'Meat3', 'Meat4',
    'Meat5', 'BloodyTwitch', 'NonsolidMeat2', 'NonsolidMeat3', 'NonsolidMeat4', 'NonsolidMeat5', 'NonsolidTwitch',
    'DeadStick', 'LiveStick', 'HeadCandles', 'BrainStem', 'CommanderKeen', 'BossBrain', 'Gibs', 'ColonGibs',
    'SmallBloodPool', 'HeadOnAStick')}


# ------------------------------------------------------------------ writers
HEAD = '\t'.join(COLS)


def write_table(rows, pk3, path=None):
    p = path or os.path.join(OUT, 'fx_takeover_table.txt')
    with open(p, 'w', encoding='utf-8', newline='\n') as f:
        f.write('# RSQ FX takeover table -- GENERATED by Gore/tools/gen_fx.py from %s. Never hand-edit.\n'
                % pack_names(pk3))
        f.write('# One row per class of the three families (impacts, decorations, fx), tab-separated. owner: fx = RSQ FX\n')
        f.write('#   takes it over in `phase`, bd = it stays BD\'s actor (`stays` says why). Never a class RSQ Gore or RSQ Score claims.\n')
        f.write('# spawn_shape / spawn_spawns / death_spawns: as Gore/generated/takeover_table.txt (fall-through path only).\n')
        f.write('# light: GLDEFS object lights on frames the class shows (FRAME=light(kind)); "never shown" = it never draws\n')
        f.write('#   that frame, so the light never lights; ^ = an ancestor\'s object light (applies to that class only).\n')
        f.write('# spawners: how many classes spawn it by name (DECORATE, "(acs)" = BD\'s ACS), the first few.\n')
        f.write(HEAD + '\n')
        for r in rows:
            f.write('\t'.join(r[c].replace('\t', ' ') for c in COLS) + '\n')
    return p


def write_summary(world, rows, skipped, pk3, lightinfo, path=None):
    L = []
    w = L.append
    lights, objects = lightinfo
    w('RSQ FX takeover summary -- GENERATED by Gore/tools/gen_fx.py from %s. Never hand-edit.' % pack_names(pk3))
    w('Classes read: %d. Table rows: %d. Skipped (claimed by RSQ Gore or RSQ Score): %d.' % (
        len(world.cls), len(rows), len(skipped)))
    w('')
    w('== Rows per family and category (owner fx = taken over in its phase; stays actor = BD keeps it)')
    for fam in FAMILIES:
        rs = [r for r in rows if r['family'] == fam]
        w('  %s: %d' % (fam, len(rs)))
        for c in CATEGORIES:
            n = sum(1 for r in rs if r['category'] == c)
            if n:
                w('    %-20s %4d' % (c, n))
    w('')
    w('== Per phase')
    for ph in ('1', '2', '3', '-'):
        rs = [r for r in rows if r['phase'] == ph]
        w('  phase %s: %d%s' % (ph, len(rs), (' (' + ', '.join(r['class'] for r in rs) + ')') if ph == '1' else ''))
    w('')
    w('== Stays actor, by reason (first reason)')
    by = {}
    for r in rows:
        if r['category'] == 'stays actor':
            by.setdefault(r['stays'].split(';')[0].split('(')[0].strip(), []).append(r['class'])
    for why in sorted(by):
        names = sorted(by[why], key=str.lower)
        w('  %s: %d (%s%s)' % (why, len(names), ', '.join(names[:12]), ', ...' if len(names) > 12 else ''))
    w('')
    w('== GLDEFS lights (BD has %d light definitions, %d object entries)' % (
        len(lights), sum(len(v) for v in objects.values())))
    lit = [r for r in rows if light_shown(r['light'])]
    w('  candidates whose shown frames carry a light: %d (a takeover keeps the light with a carrier, or BD keeps the class)'
      % len(lit))
    for r in lit:
        w('    %-34s %-12s %s' % (r['class'], r['category'], r['light']))
    unlit = [r for r in rows if r['light'] != '-' and not light_shown(r['light'])]
    w('  rows with an object light that never shows (or an ancestor\'s): %s' % (
        ', '.join('%s [%s]' % (r['class'], r['light']) for r in unlit) or 'none'))
    w('')
    w('== Classes the families reach that RSQ Gore or RSQ Score claim (never claimed here)')
    for name, fam, who in sorted(skipped, key=lambda x: x[0].lower()):
        w('  %-34s %-12s %s' % (name, fam, who))
    w('')
    w('== The census\'s top spawners (2026-12-03), where they sit')
    tab = {r['key']: r for r in rows}
    for n in ('HitpuffSmoke', 'YellowFlareSmall', 'RedFlare', 'DetectFloorBullet', 'DetectCeilBullet', 'UnderwaterHitPuff',
              'RicochetParticles', 'RicochetParticles2', 'RedFlare3Flat', 'RealisticFireSparks1', 'GreenFlareMedium',
              'BigBlackSmokePillar', 'BurningBarrelTopFIre', 'CandleFlame', 'TorchBall', 'LensFlareAlt', 'BDECLightPost',
              'Shotgunparticles2', 'RedFlareSmall', 'ExplosionParticle', 'SmallFlameTrails', 'SmallFlameTrails3',
              'FlamethrowerProjectileSmoke', 'PlasmaSmoke', 'OldschoolRocketSmokeTrail2', 'ExplosionSmokeHD',
              'ExplosionAirBurstEffectSmall', 'ExplosionFlareEffect', 'MediumExplosionFlames', 'RocketFlare',
              'YellowFlare', 'BigBlackSmoke', 'TinyBurningPiece', 'TinyBurningPiece2', 'TinyBurningPiece3', 'SoulTrails',
              'RevenantDust', 'FlamethrowerBurningStuff', 'FlamethrowerProjectileNew'):
        r = tab.get(n.lower())
        if r:
            w('  %-30s %-12s %-20s phase %-2s %s' % (r['class'], r['family'], r['category'], r['phase'],
                                                   r['stays'] if r['stays'] != '-' else r['plan']))
        else:
            k = n.lower()
            w('  %-30s %s' % (n, 'not in BD' if k not in world.cls else 'claimed elsewhere / not reached'))
    p = path or os.path.join(OUT, 'fx_takeover_summary.txt')
    with open(p, 'w', encoding='utf-8', newline='\n') as f:
        f.write('\n'.join(L) + '\n')
    return p


def generate(pk3, root=GORE):
    """Every output under `root` (Gore/, or a scratch folder for fx_lint's staleness check)."""
    import fx_cards
    world, g, rows, skipped, models, li = build(pk3)
    os.makedirs(os.path.join(root, 'generated'), exist_ok=True)
    out = [write_table(rows, pk3, os.path.join(root, 'generated', 'fx_takeover_table.txt')),
           write_summary(world, rows, skipped, pk3, li, os.path.join(root, 'generated', 'fx_takeover_summary.txt'))]
    out += fx_cards.write_phase1(world, g, rows, pk3, models, li, root)
    return out, rows


def main(argv):
    if len(argv) not in (2, 3, 4):
        print(__doc__.strip().split('\n\n')[1])
        return 2
    for p in argv[1:]:
        if not os.path.isfile(p):
            print('gen_fx: no such pk3: ' + p)
            return 2
    out, rows = generate(tuple(argv[1:]))
    for p in out:
        print('wrote %s' % os.path.relpath(p, os.path.dirname(GORE)))
    print('%d rows' % len(rows))
    return 0


if __name__ == '__main__':
    sys.exit(main(sys.argv))
