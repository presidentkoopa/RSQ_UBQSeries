"""TEST ONLY. report.py <log>: after the one launch, a verdict a scene from the log's own lines.
PASS and FAIL are only where a number in the log settles it; LOOK means a person reads the lines and a frame.
A script error anywhere fails the whole launch, whatever the scenes say."""
import re, sys
log = open(sys.argv[1], errors='replace').read().split('\n')
bad = [l for l in log if 'gldefs.' not in l and re.search(r'script error|VM abort|VM execution aborted|Attempt to|Unknown identifier|, line \d+:', l, re.I)]
scenes, cur = {}, None
for l in log:
    m = re.search(r'(?:CK|ROOM) ===== scene (\d+) begins', l)
    if m: cur = int(m.group(1)); scenes.setdefault(cur, [])
    elif cur is not None and (l.startswith('CK ') or l.startswith('ROOM ') or l.startswith('RSQCO ') or l.startswith('RSQ Wheel')): scenes[cur].append(l)
def last(lines, pat):
    for l in reversed(lines):
        m = re.search(pat, l)
        if m: return [int(x) if re.fullmatch(r'-?\d+', x) else x for x in m.groups()]
    return None
def most(lines, pat):
    v = [int(m.group(1)) for l in lines for m in [re.search(pat, l)] if m]
    return max(v) if v else None
RULES = {   # scene: (what, test on its lines -> True / False / None for LOOK)
  1:  ('he fights and moves',            lambda L: (most(L, r'shots (\d+)') or 0) > 0),
  2:  ('he takes a moment to react',     lambda L: last(L, r'his first shot at tic') is not None),
  3:  ('THAT ONE: the far one is his',   lambda L: any('his foe is the far one' in l for l in L)),
  4:  ('butt and boot',                  lambda L: (most(L, r'butts (\d+)') or 0) > 0 and (most(L, r'boots (\d+)') or 0) > 0),
  10: ('jab and boot with a pistol',     lambda L: any('MELEE jab' in l for l in L) and any('MELEE boot' in l for l in L)),
  16: ('a rocket: dive and slow, or shield', lambda L: (most(L, r'slow motion let in (\d+)') or 0) > 0 or any('SHIELD turned a Rocket' in l for l in L)),
  5:  ('DOWN and the crawl',             lambda L: any('down 1' in l for l in L)),
  7:  ('a stimpack reaches you',         lambda L: (most(L, r'reached you (\d+)') or 0) > 0),
  30: ('trust: +8, +4, -6',              lambda L: None),
  33: ('three knocks',                   lambda L: (most(L, r'knocks sent (\d+)') or 0) == 3),
  34: ('hook and kick',                  lambda L: (most(L, r'kicks (\d+)') or 0) > 0),
  35: ('uppercut',                       lambda L: (most(L, r'uppercuts (\d+)') or 0) > 0),
  36: ('saw thrown and back',            lambda L: (most(L, r'thrown (\d+)') or 0) > 0 and (most(L, r'back (\d+)') or 0) > 0),
  37: ('a shot batted (shield off)',     lambda L: (most(L, r'batted (\d+)') or 0) > 0),
  38: ('shield, then blade',             lambda L: (most(L, r'batted (\d+)') or 0) > 0 and (most(L, r'shield turned (\d+)') or 0) > 0),
  39: ('shield bash',                    lambda L: (most(L, r'BASHES (\d+)') or 0) > 0),
  41: ('the pose (asked outright)',      lambda L: (most(L, r'poses asked (\d+)') or 0) >= 2),
  42: ('the fist held out',              lambda L: any('his fist out 1' in l for l in L)),
  43: ('his gun levels',                 lambda L: (most(L, r'levels gained (\d+)') or 0) > 0),
  50: ('every gun fires',                lambda L: len({m.group(1) for l in L for m in [re.search(r'GUN (.+?) in his hands', l)] if m}) >= 8 and (most(L, r'shots (\d+)') or 0) > 20),
  51: ('attachments on his gun',         lambda L: (most(L, r'on it (\d+)') or 0) > 0),
  52: ('levels, and he carries the item',lambda L: (most(L, r'levels gained (\d+)') or 0) > 0 and (most(L, r"Gun Bonsai's item (\d+)") or 0) > 0),
  53: ('missile upgrades and Rapid Fire',lambda L: (most(L, r'bouncing (\d+)') or 0) > 0 and (most(L, r'homing (\d+)') or 0) > 0 and (most(L, r'Rapid Fire as he reads it (\d+)') or 0) >= 2),
  54: ('his bar, none on the barrel',    lambda L: any(re.search(r'tic \d+: .*a bar over him 1, over the barrel 0', l) for l in L)),
  56: ('his objects outlive Slappers',   lambda L: any(re.search(r'weapon objects (\d+), made \1 times', l) for l in L) and (most(L, r'shots (\d+)') or 0) > 0),
  62: ('HE Shots lands on the monster',  lambda L: (most(L, r'on the monster (\d+)') or 0) > 0 and (most(L, r'at his feet (\d+)') or 0) * 5 < (most(L, r'blasts seen (\d+)') or 1)),
  63: ('he throws you a grenade',        lambda L: (most(L, r'you have (\d+) grenades') or 0) > 0 and (most(L, r'caught (\d+)') or 0) > 0),
  64: ('he calls a target behind you',   lambda L: (most(L, r'calls (\d+)') or 0) > 0 and (most(L, r'knocks (\d+)') or 0) == 2 and any('the arrow is on DoomImp' in l for l in L)),
  65: ('his spring mine',                lambda L: (most(L, r'set by him (\d+)') or 0) > 0),
  66: ('his decoy as he goes down',      lambda L: (most(L, r'dropped (\d+)') or 0) > 0 and any('RSQGA_Holo and RSQGA_Holo' in l for l in L)),
  67: ('a hand on his shoulder',         lambda L: any(re.search(r'held 1, .*shots 0', l) for l in L) and any(re.search(r'held 0, times 1', l) for l in L)),
  68: ('he checks his gun',              lambda L: (most(L, r'checks (\d+)') or 0) > 0 and all(m.group(1) == m.group(2) for l in L for m in [re.search(r'in the gun (-?\d+) \(were (-?\d+)\)', l)] if m)),
  69: ('your gun gains nothing from him', lambda L: any('ROOM 69 tic' in l for l in L) and all(m.group(1) == m.group(3) and m.group(2) == m.group(4) for l in L for m in [re.search(r'level (-?\d+) xp (-?\d+) \(were (-?\d+) and (-?\d+)\)', l)] if m)),
  71: ('his screen: Use twice',         lambda L: any('opened 1 times; staying 1' in l for l in L) and any('is OFF' in l for l in L)),
  72: ('he gets you up',                lambda L: (most(L, r'on you (\d+) times') or 0) > 0 and any(re.search(r'DEATH IN -1; your health (100|66|33);.*on you 1 times.*zombieman alive', l) for l in L) and any(int(m.group(1)) < 40 for l in L for m in [re.search(r'he is (\d+) degrees off', l)] if m)),
  73: ('half damage; both DOWN; his shot', lambda L: any('he lost 20' in l for l in L) and any('73 tic' in l and 'he is DOWN' in l for l in L) and any(re.search(r'DEATH IN -1;.*he is up.*zombieman (dead|gone)', l) for l in L)),
  74: ('1 v 1: he wins, DOWN, up',      lambda L: any('by him 1; ON YOU' in l for l in L) and any(re.search(r'duel 0 live 0; you (100|66|33) health.*by him 1; -', l) for l in L)),
  75: ('1 v 1: you win, he is DOWN, up', lambda L: any('by your hand 1' in l for l in L) and any('Use on him: he is up, health 100' in l for l in L)),
  76: ('1 v 1, no real damage',         lambda L: any('by him 1' in l for l in L) and all('you 100 health' in l for l in L if '76 tic' in l)),
  94: ('his lamp: on in the dark, off in the light', lambda L: any('lamp 1, beam 1, glow 1' in l for l in L) and any('real light 1' in l for l in L) and any(re.search(r'tic 3\d\d: lamp 0', l) for l in L)),
  96: ('he calls a retreat and covers you', lambda L: any('RETREAT called' in l for l in L) and any(re.search(r'the retreat is at [345]', l) for l in L)),
  # (and while you are at 35 health and he is not in a retreat he is at your side: room43 had him 160 to 290 off)
  97: ('he covers you while you load',  lambda L: any('you load 1, he covers 1' in l for l in L) and not any(re.search(r'tic (2|3|4|5|6|7|8|9|10|11)0: .*you load 1', l) for l in L)),
  98: ('he remembers where',            lambda L: any(re.search(r'remembering [123]', l) for l in L)),
  95: ('beside you, out of your line',  lambda L: (lambda v: None if len(v) < 20 else sum(v) * 10 < len(v))([int(m.group(1)) for l in L for m in [re.search(r'in your line (\d)', l)] if m])),
  77: ('a monster ends it',             lambda L: any('the duel is over' in l for l in L)),
  90: ('sabers: your blade held still',  lambda L: (most(L, r'cuts (\d+)') or 0) >= 3 and (most(L, r'stopped (\d+) parried') or 0) > 0 and (most(L, r'touches you (\d+)') or 0) > 0),
  91: ('sabers: you swing at him',       lambda L: (most(L, r'he stopped (\d+)') or 0) > 0 and (most(L, r'touches you \d+ him (\d+)') or 0) > 0),
  92: ('sabers: you parry',              lambda L: (most(L, r'parried (\d+)') or 0) > 0),
  93: ('new kicks, runs, claw blocks',   lambda L: all((most(L, p) or 0) > 0 for p in (r'roundhouse (\d+)', r'side kick (\d+)', r'runs (\d+)', r'claws blocked (\d+)'))),
  78: ('his mark, and his blast',       lambda L: any('owes: the first, sprite mark 1' in l for l in L) and any(re.search(r'he is up.*his blasts 1; beside him (0|-\d+), far off 300', l) for l in L) and any('took 0 health off you' in l for l in L)),
  79: ('two marks; his killed: both up', lambda L: any('owes: the first, sprite mark 0; you are DOWN' in l and 'target is the second' in l for l in L) and any(re.search(r'he is up.*you are up.*his blasts 1', l) for l in L)),
  80: ('three guns, given by hand',     lambda L: any(re.search(r'in his hands Chaingun.*fights Zombie', l) for l in L) and any(re.search(r'in his hands Rocket.*fights Baron', l) for l in L) and any(re.search(r'his heavy \[\]; in his hands Chaingun.*fights Baron', l) for l in L)),
  81: ('hunted, found, DOWN, got up',   lambda L: any('waiting' in l and 'seen 0' in l for l in L) and any('HUNTING' in l and 'seen 1' in l for l in L) and any('and DOWN' in l for l in L) and any(re.search(r'at ease.*you 100 health; won', l) for l in L)),
  82: ('break up, team up',             lambda L: any('breaks 1' in l and 'AGAINST' in l for l in L) and any('teams 1' in l and 'AGAINST' not in l for l in L)),
  59: ('the Wheel: his ring',            lambda L: any('into slot' in l and 'RSQCO_Cmd' in l and 'RSQGA_' not in l for l in L)),
  60: ('the Wheel: the gadget ring',     lambda L: any('into slot' in l and 'RSQGA_' in l and 'RSQCO_Cmd' not in l for l in L)),
}
print('script errors: %d' % len(bad))
for l in bad[:10]: print('   ', l[:200])
for n in sorted(scenes):
    what, test = RULES.get(n, ('', lambda L: None))
    v = test(scenes[n]) if scenes[n] else False
    print('%-5s scene %2d  %-34s %3d lines' % ('PASS' if v is True else 'FAIL' if v is False else 'LOOK', n, what, len(scenes[n])))
missing = [n for n in RULES if n not in scenes]
if missing: print('NEVER BEGAN:', missing)
m2 = [l for l in log if l.startswith('ROOM MAP02')]
print('change of map:', m2[0][:200] if m2 else 'NO LINE FROM MAP02')

stray = [l for l in open(sys.argv[1], errors='replace') if l.startswith('ROOM STRAY')]
print('hits paid to a gun that is not his:', len(stray) if stray else 'none told (or the map was never left)')
for l in stray: print('    ' + l.strip()[:200])
