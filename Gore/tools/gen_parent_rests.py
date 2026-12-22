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

ZSCRIPT CLASSES are read too since 2026-12-22 (zsread.py). One with a Tick of its own, or that answers to being used, hit
or touched in its own way, stays awake; so does any class the mod's ZScript picks out while it walks the thinkers.

  usage: python3 -I Gore/tools/gen_parent_rests.py <game folder> <qzdoom.pk3> <lights.pk3> [KEY,KEY]
  <game folder> holds the packs under the names in GAMES. A game whose packs are not there (or not named, when keys are
  given) keeps the lists it has. Writes zscript/rsqgo/parents_rests.zs and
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
import zsread  # noqa: E402
decorate.LOOP_ENDS = True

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
    # 2026-12-22, second batch (docs/NEXT_GAMES.md; the owner's folders __Games and AHHHHHHHHHHHH)
    ('MG', 'MeatGrinder V2C', ('mg.pk3', 'mgvr.pk3'), 'CeilBloodTinyBloodSpawnerSmallGreen'),
    ('PARA', 'Paranoid', ('para.pk3',), 'ParanoidChaingunSpawner'),
    ('DN3', 'DN3DooM 1.08c', ('dn3.pk3',), 'ZRandomSpawnerDukeWeaponShotgun'),
    ('DUKE', 'Duke Nukem 3D v6', ('duke6.pk3',), 'DukeExpand_0'),
    ('SW', 'Shadow Warrior', ('sw.pk3', 'swmaps.pk3'), 'ShadowWarriorArmorBonus'),
    ('D64R', 'Doom 64 Retribution 1.5', ('d64ret.wad',), '64TargetRangeZombieMan'),
    ('D64UE', 'Doom 64: Unseen Evil 1.0.3', ('d64ue.pk3',), 'D64UE_HitSoundPlayer'),
    ('CA', 'Combined Arms 2.3', ('ca.pk3',), 'MagicalVerticalWallBuilderUp'),
    ('CAG', 'Combined Arms Gaiden 2.1', ('cag.pk3',), 'GreenGaidenFireBall'),
    ('DI', 'DOOM Infinite 0.978.6', ('di.pk3',), 'LimboRandomizedPrizeChallenge'),
    ('DABLO', 'Doomablo 0.9.1a', ('dablo.pk3',), 'RwMonsterAffixator'),
    ('DRLA', 'DoomRL Arsenal 1.1.5', ('drla.pk3',), 'RLPermanentInventory'),
    ('FD', 'Final Doomer 3.4', ('fd.pk3',), 'FDPlayerPawn'),
    ('GMOTA', 'GMOTA 1.8.4', ('gmota.pk3',), 'KustamScatterUpgradeSprite'),
    ('TT', 'TTech 1.2', ('tt.pk3',), 'TT_Chest_DoogDelba_Lid'),
    ('META', 'MetaDoom 7.1', ('meta.pk3',), 'Meta64UnmakerUpgradeGrayedOut'),
    ('PRO', 'ProDoomer 3.1', ('pro.pk3',), 'DoubleCannonShotgun_Mejora_block8'),
    ('BOA', 'Blade of Agony 3.1.4', ('boa.ipk3',), 'BoAPlayer'),
    ('B64', 'Brutal Doom 64 2.666', ('bd64s.pk3', 'bd64maps.wad'), 'FireballExplosionFlamesBigDamaging'),
    ('HOCUS', 'Hocus Pocus Doom', ('hocusbase.pk3', 'hocus.pk3'), ''),
    ('PD2', 'Pirate Doom 2', ('pd2.wad', 'pirate.pk3'), ''),
)
# flown straight, harming nothing: their end is one trace, their flight the engine's cheapest (prests.zs PrStreak)
# (Aliens Eradication's beacon beams were tried and left: they live 4 tics, so the trace costs what it saves)
# a thing that asks the whole map for a player within 96 units every three tics, by hand (flecks.zs PxTick)
PROX = ('SearchlightEffect',)
STREAKS = {'VENT': ('Speedline',)}
# makers taken by hand: Aliens Eradication's steam jets (their bursts are heard, so only the steady ones rest, lfx.zs)
# and the rain
MAKERS = {'AE': ('SteamSpawner', 'RainSpawner')}
# never dropped, whatever they look like: what a script may put down once, and what is drawn on the player's own screen
KEEP_RE = re.compile(r'spawner|emitter|title|sollight|flashlight|laserdot|lanternglow|splatmaker', re.I)
# a mod's own Tick that changes nothing for a thing at rest (each read by hand, 2026-12-22). A class may sleep through it when
# every Tick it inherits stands here and none of its own words matches: those would give that Tick something to do.
#   Paranoid's ModelBase warps its collision blocks and its riders to where they are: riders walk, blocks do not.
#   Blade of Agony's SimpleActor is the engine's Tick cut short; ParticleBase adds a look whether it left the map.
#   DN3DooM's ZObject skips tics when far away, then runs the engine's.
TICK_OK = {'PARA': {'modelbase': r'\b(ridermax|BuildRider)\b|\brider\s*\['},
           'BOA': {'simpleactor': r'(?!)', 'particlebase': r'\+\s*(ParticleBase\.)?CHECKPOSITION|\bbCheckPosition\s*='},
           'DN3': {'zobject': r'(?!)'}}
# looked at only, though its words say otherwise (read by hand): MetaDoom's FlyingBloodCheap ends in its own Tick on the tic its fall
# ends, so the stain in its Death frames is never made: it falls from a gib and is gone
SHOW_HAND = {'META': ('FlyingBloodCheap',)}
# scripts that walk everything on the map while it is being set up (they put down keys, clear a room, count items): nothing sleeps in
# the map's first three seconds
GRACE = ('DN3', 'D64UE', 'DI', 'DABLO', 'META', 'BOA')
# and what makes one of them every tic in a loop of three frames, See or Alt: the drop, the fall, the turn (flecks.zs SpTick)
SPRAY = {'META': 'FlyingBloodCheap'}
# asked about by class while a script walks the thinkers, and only two numbers for its own Tick are set on it (DN3DooM's performance code)
NAMED_OK = {'DABLO': {'inventory'}, 'DN3': {'zobject', 'inventory', 'zmissile', 'zredbloodpool', 'zgreenbloodpool', 'zcasing'}}     # (the rest: what a missile is touching)
# the same, with care (carried.zs PK_CARE; read by hand, 2026-12-22): DN3DooM marks what is far from you and unlinks it; what it has marked
# stays awake at run time, the rest may sleep. A class of its own Tick stays out unless it stands here: the babes, the bodies, what blinks
CARE = {'DN3': {'zammo': 524288, 'zweapon': 524288, 'zcustominventory': 524288, 'zbasicarmorpickup': 524288, 'zmissilegibs': 524288,
                'zmissilemetal': 524288, 'zcasing': 524288, 'zcheckstep': 524288 | 1048576}}
# Doomablo's walks (unclumping drops, ten backpacks in one place) keep only its own five kinds of gear; the other items may sleep
NAMED_ADD = {'DABLO': {'rwweapon', 'rwarmor', 'rwbackpack', 'rwactiveslotitem', 'rwrelic'}}
# a thing its own Tick puts above a pickup every tic (carried.zs PK_PIN)
PINS = {'DABLO': ('RarityIndicator',)}
# head boxes the game warps from ZScript (carried.zs PK_DHEAD)
DHEADS = {'DN3': ('HeadshotTarget', 'HeadshotTargetb')}
# a puff that makes a trail of itself every tic: 324 objects a shot, drawn as seven light sprites (lfx.zs)
PUFFS = {'WARD': ('ShotSmoke',)}
# head hitboxes that warp onto their master every tic (upkeep.zs HbTick): parked while the monster stands still
HEADS = {'VENT': ('HeadshotHitbox', 'HeadshotHitboxHigher', 'HeadshotHitboxHigherRiccochet', 'FlamerTankHitbox')}
PLAIN = {'actor', 'thinker', 'object', 'inventory', 'health', 'armor', 'ammo', 'weapon', 'key', 'powerup', 'custominventory', 'doomkey', 'doomweapon'}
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


def calls(a):
    """An action's calls: a plain one as it is; a { block } of nothing but calls, one by one. A block with a condition, a
    return or an assignment in it stays one unreadable piece."""
    a = a.strip()
    if not a.startswith('{'):
        return [a] if a else []
    out = []
    for x in a.strip('{} \t\n').split(';'):
        x = x.strip()
        if not x:
            continue
        if not re.match(r'^[A-Za-z_]\w*\s*(\(.*\))?$', x, re.S) or '{' in x:
            return [a]
        out.append(x)
    return out


def overrides(w, eng, k):
    """What a class (its ZScript ancestors in the mod too) overrides, lower case."""
    out = set()
    for c in w.chain(k) + gb.engine_chain(eng, w.engine_parent(k)):
        e = eng.get(c)
        if e and (getattr(w.cls.get(c), 'zscript', False) or not e[2].startswith('zscript/actors')) and c not in ('actor', 'inventory', 'thinker', 'object'):
            out |= {m.lower() for m in re.findall(r'\boverride\s+[\w<>, ]+?\s+(\w+)\s*\(', e[1])}
    return out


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
    ov = overrides(w, eng, k) - {'postbeginplay', 'beginplay'} - ({'tick'} if w.tick_ok(k) else set())
    if ov:
        return 'it does something (its own %s)' % ', '.join(sorted(ov))[:60]
    life, lit = 0, False
    for c, s in st:
        for a in calls(s.get('action', '')):
            m = SPAWN_ANY.match(a)
            if m and m.group(2).lower() in show:
                pass                    # it makes only such things itself (a smoke puff, a blood hit)
            elif not SHOW_OK.match(a):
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
        if cy and any(SPAWN_ANY.match(a) for _, x in st for a in calls(x.get('action', ''))):
            return 'it stays (a loop that makes things)'
        if not cy or any(re.match(r'A_FadeOut\b', a, re.I) for d, i in cy for a in calls(w.cls[d].states.S[i].get('action', ''))):
            continue
        if fl.get('missile') and w.find_label(k, 'death') and flight and set(cy) == set(flight):
            continue
        return 'it stays (a loop)'
    return 'LIT' if lit else ''


def emitter(w, k, show, gl, eng):
    """('', kinds of child) when all the class does is make things to look at, over and over; else why not."""
    st = gb.chain_states(w, k)
    kids = set()
    ov = overrides(w, eng, k) - {'postbeginplay', 'beginplay'} - ({'tick'} if w.tick_ok(k) else set())
    if ov:
        return 'its own %s' % ', '.join(sorted(ov))[:60], kids
    for c, s in st:
      for a in calls(s.get('action', '')):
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


FOLLOW_OK = re.compile(r'^(A_Jump\s*\(\s*256\b|A_Warp\s*\(\s*AAPTR_(MASTER|TARGET)\b|A_CheckFlag\s*\(\s*"\w*?SPECIAL"\s*,[^,]+,\s*AAPTR_(MASTER|TARGET)\b)', re.I)


def follower(w, k, gl, eng):
    """0, or the kind of a thing that does nothing but warp onto its master (65536) or its target (131072) every tic."""
    fl = w.flags(k)
    if fl.get('solid') or fl.get('shootable') or fl.get('special') or fl.get('ismonster') or overrides(w, eng, k):
        return 0
    who, looks, warp = set(), set(), False
    sp = w.find_label(k, 'spawn')
    if not sp or sp[1][0] != 'idx':
        return 0
    for c, s in gb.chain_states(w, k):
        for a in calls(s.get('action', '')):
            m = FOLLOW_OK.match(a)
            if not m:
                return 0
            who.update(x.lower() for x in m.groups()[1:] if x)
            warp |= a.lower().startswith('a_warp')
        if s['tics'][0] < 0 or s['tics'][1] > 2:
            return 0
        if s['tics'][0] and s['sprite'] != 'TNT1':
            looks.add((s['sprite'], s['frame'], s['bright'], lights_of(gl, k, s)))
    return (65536 if who == {'master'} else 131072) if warp and len(who) == 1 and len(looks) == 1 else 0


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
                if n == 'behavior' or b[:3] == b'ACS':
                    acs(b)
                elif n in ('gldefs', 'doomdefs'):
                    gl.append(b.decode('latin-1'))
                elif n == 'modeldef':
                    md.append(b.decode('latin-1'))
                elif n == 'decorate':
                    code.append(b.decode('latin-1'))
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


def classify(paths, eng0, lights_pk3, key=''):
    packs = [(p, 'P%d' % i) for i, p in enumerate(paths)]
    w = decorate.World(packs)
    gl_t, md_t, code, words = text_and_acs(paths)
    # the mod's ZScript classes (2026-12-22: until then only DECORATE's were read). ZScript is compiled first, so its class wins
    zs, zfiles, dec = {}, [], list(w.order)
    for p, short in packs:
        cl, fs = zsread.read(p, short)
        zfiles += fs
        for a, rest in cl:
            if a.key in zs:
                continue
            zs[a.key] = (a, rest)
    w.order = list(zs) + [k for k in dec if k not in zs]
    for k, (a, rest) in zs.items():
        w.cls[k] = a
    w.children = {}
    for k in w.order:
        if w.cls[k].pkey:
            w.children.setdefault(w.cls[k].pkey, []).append(k)
    finds = text_and_acs.finds
    # plain words in a map's messages, and engine classes nothing on a map is an instance of (a count by name is of that very class)
    finds -= PLAIN
    words -= PLAIN
    print('      looked for by scripts, no name known:', sorted(x for x in finds if x[:1] == '*') or 'none')
    base_gl, _, _, _ = text_and_acs([lights_pk3])
    gl = gl_lights(base_gl + gl_t)
    models = {m.group(1).lower() for t in md_t for m in re.finditer(r'(?im)^\s*model\s+"?([\w.+\-]+)"?\s*\{?', decorate.strip_comments(t))}
    eng = dict(eng0)
    for k, (a, rest) in zs.items():     # Default and States as DECORATE writes them, then its functions
        eng[k] = (a.pkey or '', a.raw + '\n' + rest, a.source)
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
    # ZScript that walks every actor and picks some out by class: those may not be asleep either
    walks = []
    for fn, t in zfiles:
        for m in re.finditer(r'ThinkerIterator\.Create\s*\(\s*([^)]*)\)', t, re.I):
            arg = m.group(1).split(',')[0].strip()
            q = re.match(r'^["\'](\w+)["\']$', arg)
            if q and q.group(1).lower() not in ('actor', 'inventory', 'thinker'):
                named.add(q.group(1).lower())
                continue
            walks.append('%s: %s' % (fn, m.group(0)[:70]))
            # what the file asks about by class, anywhere in it: the walk may hand each actor to another function (DN3DooM's
            # own performance code: an ammo box far away is taken off the map and must be found again when you come near)
            for x in re.findall(r'\b(?:is|case)\s+["\'](\w+)["\']', t, re.I) + re.findall(r'\b([A-Z]\w+)\s*\(\s*\w+\.Next\s*\(', t) + \
                    re.findall(r'GetClassName\s*\(\s*\)\s*==\s*["\'](\w+)["\']', t, re.I):
                named.add(x.lower())
    w.walks = walks
    named -= NAMED_OK.get(key, set()) | set(CARE.get(key, {}))

    def tick_ok(k):
        ok = TICK_OK.get(key, {})
        anc = [x for x in dict.fromkeys(w.chain(k) + gb.engine_chain(eng, w.engine_parent(k))) if x in eng and x not in ('actor', 'inventory', 'thinker', 'object')]
        T = [x for x in anc if re.search(r'override\s+void\s+Tick\b', eng[x][1], re.I)]
        return bool(T) and all(x in ok for x in T) and not any(re.search(ok[t], eng[x][1], re.I) for t in T for x in anc if x != t)
    w.tick_ok = tick_ok

    def care(k):
        """The extra kinds of a class that sleeps with care, or 0: its only Tick is the one read by hand."""
        anc = [x for x in dict.fromkeys(w.chain(k) + gb.engine_chain(eng, w.engine_parent(k))) if x in eng and x not in ('actor', 'inventory', 'thinker', 'object')]
        T = [x for x in anc if re.search(r'override\s+void\s+Tick\b', eng[x][1], re.I)]
        ok = CARE.get(key, {})
        return ok[T[0]] if len(T) == 1 and T[0] in ok else 0
    w.care = care
    # what is carried and has a Tick of its own: it goes on (carried.zs). The topmost of each family
    w.owntick = []
    for k in sorted(set(w.order) | set(eng)):
        ch = w.chain(k) + gb.engine_chain(eng, w.engine_parent(k)) if k in w.cls else gb.engine_chain(eng, k)
        if 'inventory' in ch and k != 'inventory' and k in eng and re.search(r'override\s+void\s+Tick\b', eng[k][1], re.I) and not CARE.get(key, {}).get(k):
            w.owntick.append(w.cls[k].name if k in w.cls else k)
    w.isactor = lambda k: 'actor' in w.chain(k) + gb.engine_chain(eng, w.engine_parent(k)) or w.engine_parent(k) is None and k not in zs
    named -= {'actor', 'playerpawn', 'thinker', 'vector3', 'name'}
    named |= NAMED_ADD.get(key, set())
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
        why, kids = emitter(w, k, show, gl, eng)
        if not why:
            emit[w.cls[k].name] = (512 if kids[1] else 256, sorted(kids[0]))
    w.fly = sorted(show[k] for k in show if k in w.cls and k not in {x.lower() for v in PUFFS.values() for x in v} and not flier(w, k, gl)
                   and 'fastprojectile' not in gb.engine_chain(eng, w.engine_parent(k)))      # its own way of flying, and a trail
    w.look = sorted(w.cls[k].name for k in w.order if not w.cls[k].source.startswith('engine:') and "'" not in w.cls[k].name
                    and (w.flags(k).get('ismonster') or w.flags(k).get('countkill')) and not w.flags(k).get('dormant') and slow_looker(w, k))
    w.splash = []
    if 'newblood' in w.cls and 'gsbloodpiece' in w.cls:
        kids = [m for _, x in gb.chain_states(w, 'newblood') for m in [SPAWN_ANY.match(x.get('action', '').strip())] if m]
        assert len(kids) == 17 and all(m.group(2).lower() == 'gsbloodpiece' for m in kids), 'NewBlood is not the one lfx.zs draws'
        w.splash = ['NewBlood', 'GSBloodPiece']
    for k in MAKERS.get(key, ()):
        if k.lower() in w.cls and k.lower() not in show:
            emit[w.cls[k.lower()].name] = (256, ['(by hand: lfx.zs)'])
    for n in SHOW_HAND.get(key, ()):
        show[n.lower()] = w.cls[n.lower()].name
        w.fly = sorted(set(w.fly) | {w.cls[n.lower()].name})
    w.spray = []
    for k in w.order if key in SPRAY else ():
        see = w.find_label(k, 'see')
        if not see or see[1][0] != 'idx' or getattr(w.cls[k], 'abstract', False):
            continue
        ok = True
        for lb in ('see', 'alt'):
            t = w.find_label(k, lb)
            if t:
                d, i = t[0], t[1][1]
                S, nx = w.cls[d].states.S[i:i + 3], w.cls[d].states.nxt[i:i + 3]
                ok &= len(S) == 3 and S[0]['action'].replace(' ', '') == 'A_SpawnItem("%s")' % SPRAY[key] and [x['tics'] for x in S] == [(0, 0), (0, 0), (1, 1)] and nx[2] == ('loop', i)
        if ok:
            w.spray.append(w.cls[k].name)
    w.follow = {}
    for k in w.order:
        if not w.cls[k].source.startswith('engine:') and "'" not in w.cls[k].name and not any(x in named or x in finds for x in w.chain(k)):
            f = follower(w, k, gl, eng)
            if f:
                w.follow[w.cls[k].name] = f
    w.show, w.emit, w.showno, w.slit = show, emit, showno, slit
    for k in sorted(w.order):
        a = w.cls[k]
        nm = a.name
        eng_cls = a.source.startswith('engine:')
        if getattr(a, 'abstract', False):
            continue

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
        tick = next((x for x in anc if x in eng and x not in ('actor', 'inventory') and re.search(r'override\s+void\s+Tick\b', eng[x][1], re.I)), None)
        extra = care(k) if tick else 0
        if tick and (tick_ok(k) or extra):
            tick = None
        if tick:
            no('its own Tick (%s)' % tick); continue
        ov = overrides(w, eng, k) & {'used', 'activate', 'deactivate', 'collidedwith', 'dospecialdamage', 'damagemobj'}
        if ov and not item:
            no('it answers to others (%s)' % ', '.join(sorted(ov))); continue
        f = next((x for x in ('pushable', 'special', 'floatbob', 'seekermissile', 'countitem', 'countsecret') if fl.get(x) and not (item and x in ('special', 'countitem', 'countsecret'))), None)
        if f:
            no('+' + f.upper()); continue
        if any(x in ('redparticlefountain',) or 'fountain' in x for x in anc) or any('fountain' in x for x in fl):
            no('a particle fountain'); continue
        if any(x in named for x in anc):
            no('a script looks for it (%s)' % next(x for x in anc if x in named)); continue
        if any(x in finds for x in anc):
            no('a script may look for it by name (%s)' % next(x for x in anc if x in finds)); continue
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
    for i, (nm, b, why) in enumerate(rows):
        if b and care(nm.lower()):
            rows[i] = (nm, b | care(nm.lower()), why + '; with care')
            take[nm] = rows[i][1]
    return w, take, rows


def kept():
    """The games in parents_rests.zs as it stands: key -> (title line, mark, [(tag, bits, names)])."""
    t = open(OUT_ZS, encoding='utf-8').read() if os.path.exists(OUT_ZS) else ''
    out = {}
    for m in re.finditer(r"(?m)^\t// (.*)\n\tstatic const Name (\w+)_MARK\[\] = \{ '([^']+)' \};", t):
        key = m.group(2)
        S = []
        for a in re.finditer(r"static const Name %s_(\w+)\[\] = \{(.*?)\};" % key, t, re.S):
            if a.group(1) == 'MARK':
                continue
            b = re.search(r'%s_%s\[i\], (\d+)\)' % (key, a.group(1)), t)
            S.append((a.group(1), int(b.group(1)), re.findall(r"'([^']+)'", a.group(2))))
        out[key] = (m.group(1), m.group(3), S)
    return out


def report_names(key):
    """Every class name of a game read before, from its report."""
    p = os.path.join(GORE, 'generated', 'parent_rests_%s.txt' % key.lower())
    if not os.path.exists(p):
        return set()
    return {l.split('\t')[0].lower() for l in open(p, encoding='utf-8') if '\t' in l and l[0] != '#'}


def main(argv):
    if len(argv) < 4:
        print(__doc__.strip().split('\n\n')[-1]); return 2
    folder, engpk, lightpk = argv[1:4]
    only = set(argv[4].split(',')) if len(argv) > 4 else None
    eng = gb.engine_classes(engpk)
    old = kept()
    res, own = {}, {}
    for key, title, packs, mark in GAMES:
        paths = [os.path.join(folder, p) for p in packs]
        if (only and key not in only) or not all(os.path.exists(p) for p in paths):
            assert key in old, '%s: its packs are not in %s and it was never read before' % (key, folder)
            own[key] = report_names(key)
            print('%-5s kept as it was' % key)
            continue
        print('---- ' + key)
        w, take, rows = classify(paths, eng, lightpk, key)
        res[key] = (w, take, rows)
        own[key] = {k for k in w.order if not w.cls[k].source.startswith('engine:')}
    out = ['// GENERATED by Gore/tools/gen_parent_rests.py. Never hand-edit.',
           '// Games not built on Brutal Doom (owner 2026-12-22): what may sleep in each (prests.zs). Kinds: 1 a timed frame of',
           '// %d+ tics, 2 a -1 frame, 4 any loop with no action, 8 only the loop its Spawn runs into; added together.' % REST_MIN,
           '// Each game is known by a class only it defines.', 'class RSQGO_ParentsRests', '{']
    # the engine's own things that loop (Doom's torches, lamps, bonuses): a DEHACKED patch can give those frames something to do
    engloop = sorted({nm for w, take, rows in res.values() for nm, b in take.items() if b & 12 and w.cls[nm.lower()].source.startswith('engine:')})
    old_eng = re.search(r'static const Name ENG_LOOPS\[\] = \{(.*?)\};', open(OUT_ZS, encoding='utf-8').read(), re.S)
    engloop = sorted(set(engloop) | set(re.findall(r"'([^']+)'", old_eng.group(1)) if old_eng else ()))
    out += ['\t// the engine\'s own things among them that loop: not trusted where a DEHACKED patch changes frames (prests.zs PrDeh)',
            '\tstatic const Name ENG_LOOPS[] = { %s };' % ', '.join("'%s'" % n for n in engloop)]
    fill = []
    for key, title, packs, mark in GAMES:
        others = set().union(*(own[o] for o in own if o != key))
        if key not in res:
            head, mark, S = old[key]
            assert mark.lower() not in others, '%s: its mark %s is in another game too' % (key, mark)
        else:
            w, take, rows = res[key]
            if key in old and old[key][1].lower() in own[key]:
                mark = mark or old[key][1]
            if not mark or mark.lower() in others or mark.lower() not in own[key]:
                uniq = [k for k in w.order if k in own[key] and k not in others and "'" not in w.cls[k].name and w.isactor(k)]
                assert uniq, key
                # a class of its first pack (an add-on's need not be loaded), and one with a name of its own kind
                uniq = [k for k in uniq if w.cls[k].source.startswith('P0:')] or uniq
                mark = w.cls[uniq[0]].name
                print('      marks to choose from:', ', '.join(sorted((w.cls[k].name for k in uniq), key=len)[-14:]))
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
            L += ['# Riders, resting while what they ride on stands still (follow.zs): %s' % (', '.join(sorted(w.follow)) or 'none')]
            if w.walks:
                L += ['# ZScript that walks the thinkers (what it picks by class stays awake): %s' % '; '.join(sorted(set(w.walks)))]
            L += ['', '# What a class that only shows itself does otherwise (kept): the spawned ones']
            L += ['%s\t%s' % (w.cls[k].name, v) for k, v in sorted(w.showno.items()) if v.startswith('it ')]
            open(os.path.join(GORE, 'generated', 'parent_rests_%s.txt' % key.lower()), 'w', encoding='utf-8', newline='\n').write('\n'.join(L) + '\n')
            by = collections.defaultdict(list)
            for n, b in take.items():
                by[b].append(n)
            head = '%s: %d classes' % (title, len(take))
            S = []
            for tag, b, names in [('K%d' % b, b, by[b]) for b in sorted(by)] + [('SHOW', 128, sorted(set(w.show.values()) - w.slit)), ('LITSHOW', 640, sorted(w.slit)), ('MAKER', 256, sorted(n for n, v in w.emit.items() if v[0] == 256)),
                     ('LIGHTMAKER', 512, sorted(n for n, v in w.emit.items() if v[0] == 512)), ('FLY', 2048, w.fly), ('SPLASH', 4096, w.splash), ('LOOKER', 8192, w.look), ('PROX', 32768, [n for n in PROX if n.lower() in w.cls]), ('OWNTICK', 4194304, w.owntick), ('PIN', 8388608, [n for n in PINS.get(key, ()) if n.lower() in w.cls]), ('DHEAD', 2097152, [n for n in DHEADS.get(key, ()) if n.lower() in w.cls]), ('SPRAY', 262144, w.spray), ('FOLLOW', 65536, sorted(n for n, f in w.follow.items() if f == 65536)), ('FOLLOWT', 131072, sorted(n for n, f in w.follow.items() if f == 131072)), ('PUFF', 1024, list(PUFFS.get(key, ()))), ('STREAK', 32, list(STREAKS.get(key, ()))), ('HEAD', 64, list(HEADS.get(key, ())))]:
                if not names:
                    continue
                for n in names:
                    assert n.lower() in w.cls or n == 'Blood' or tag == 'OWNTICK', '%s: no class %s' % (key, n)
                    if b == 32:
                        f = w.flags(n.lower())
                        assert f.get('missile') and f.get('nogravity'), n
                S.append((tag, b, names))
            c = collections.Counter(take.values())
            print('%-5s mark %-24s %4d classes, %4d may sleep %s; not read: %s' % (key, mark, len(rows), len(take), dict(c), w.missing[:3]))
            print('      looked at only: %d, makers: %d (%s)' % (len(w.show), len(w.emit), ', '.join(sorted(w.emit))[:150]))
            print('      drawn light: %s | slow lookers: %d %s' % (', '.join(w.fly + w.splash)[:260], len(w.look), ', '.join(w.look)[:200]))
            print('      sprayers: %s' % ', '.join(w.spray)) if w.spray else None
            print('      riders: %d %s' % (len(w.follow), ', '.join(sorted(w.follow))[:200]))
            for x in sorted(set(w.walks)):
                print('      walks ' + x)
        out.append('\t// ' + head)
        out.append("\tstatic const Name %s_MARK[] = { '%s' };" % (key, mark))
        body = []
        for tag, b, names in S:
            out.append('\tstatic const Name %s_%s[] = {' % (key, tag))
            for i in range(0, len(names), 6):
                out.append('\t\t' + ', '.join("'%s'" % s for s in names[i:i + 6]) + ',')
            out[-1] = out[-1].rstrip(',')
            out.append('\t};')
            body.append('\t\t\tfor (int i = 0; i < RSQGO_ParentsRests.%s_%s.Size(); i++) m.PrAdd(RSQGO_ParentsRests.%s_%s[i], %d);' % (key, tag, key, tag, b))
        fill.append('\t\tc = RSQGO_ParentsRests.%s_MARK[0];\n\t\tif (c)\n\t\t{\n\t\t\tany = true;\n%s%s\n\t\t}' % (key, ('\t\t\tm.prGrace = 105;\n' if key in GRACE else '') + ("\t\t\tm.spDrop = '%s';\n" % SPRAY[key] if key in SPRAY else ''), '\n'.join(body)))
    out += ['', '\t// fills the manager\'s kinds from every game loaded; false: none of them is', '\tstatic play bool Fill(RSQGO_Manager m)', '\t{',
            '\t\tClass<Actor> c;', '\t\tbool any = false;'] + fill + ['\t\treturn any;', '\t}', '}', '']
    open(OUT_ZS, 'w', encoding='utf-8', newline='\n').write('\n'.join(out))
    return 0


if __name__ == '__main__':
    sys.exit(main(sys.argv))
