"""The 0.9 checks (2026-12-05): what the code read of 0.8 found and fixed, and BD22 VR 2.0.6e's rows taken up, on the rig.
One run on the built tree (out/tree), after tools/suite.py; it writes out/SUITE09_REPORT.md and out/suite09.json.

    python3 tools/suite09.py

  held        a held trigger fires the double barrel once, and the pump gun once (QuestZDoom 17.3 drops NOAUTOFIRE)
  kick busy   the Quick Kick pressed while the gun reloads lands at once, from the leg (it used to wait for the reload)
  two pistols Start With Two Pistols: the second pistol is in the off hand at the start
  gesture     Reload Gesture = Point Down, Shoot: a gun in each hand, the main gun pointed down, its trigger reloads it
              and fires nothing
  voxels      Voxels: Weapons off draws a weapon pickup as its sprite, on as its voxel again"""
import json, os, re, sys, tempfile
HERE = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.dirname(HERE); OUT = os.path.join(ROOT, 'out')
RIG = os.environ.get('RSQ_RIG') or os.path.join(os.path.dirname(ROOT), 'rigws')	# weaponsets/rigws: this repo's tools/rig, on doom2.wad
sys.path.insert(0, RIG); sys.path.insert(0, HERE)
import rig
os.environ['QZ_SNDLOG'] = '1'	# the engine's sound log (QZSND lines): the tail check reads it
# this pack has three player classes and the rig's saved config names none of them, so the engine picked one at random
# each run (a run that drew Shotgun + MP40 has no Beretta at the start). The checks are written for Pistol + Shotgun.
os.environ['WS_PLAYERCLASS'] = 'Pistol + 1911'	# 0.9.1: Start With Both Guns puts the 1911 in the off hand
from build import pack
KN = 'RSQWS_Knuckles'
MG = 'RSQWS_Minigun'
PRE = 'RSQWS'; KICK = 'rsqws_kick'; PISTOL = PRE + '_Beretta'; PUMP = PRE + '_Riotgun'; DBL = PRE + '_Coachgun'
RH = 'qz_rhand "0.25 1.3 -0.3 0 0 0"'; LH = 'qz_lhand "-0.25 1.3 -0.3 0 0 0"'; LAWAY = 'qz_lhand "-0.45 0.9 0.0 0 0 0"'
def mark(m): return 'echo MARK_%s; ' % m
def script():
    s = 'set rsq_switch_log 1; set rsr_reload 0; set sv_rsq_true_bullets 0; god; notarget; give ammo; %s; %s; wait 40; ' % (RH, LAWAY)
    # the gesture first, on a clean start: Start With Both Guns (on by default) has put the 1911 in the off hand
    s += 'give %s; wait 2; use %s; wait 130; ' % (PISTOL, PISTOL)
    s += mark('GESTURE') + 'set rsq_reload_gesture 0; give ammo; netevent probe_empty 3; wait 2; netevent probe_ammo; wait 2; qz_rhand "0.25 1.3 -0.3 -70 0 0"; wait 10; +attack; wait 3; -attack; wait 250; ' + RH + '; wait 5; netevent probe_ammo; wait 2; '
    s += 'give %s; wait 2; use %s; wait 70; give ammo; ' % (DBL, DBL)
    s += mark('HELDDBL') + 'netevent probe_ammo; wait 2; +attack; wait 70; -attack; wait 30; netevent probe_ammo; wait 2; '
    s += 'give %s; wait 2; use %s; wait 70; give ammo; ' % (PUMP, PUMP)
    s += mark('HELDPUMP') + 'netevent probe_ammo; wait 2; +attack; wait 120; -attack; wait 60; netevent probe_ammo; wait 2; +attack; wait 3; -attack; wait 60; '
    s += 'give %s; wait 2; use %s; wait 70; ' % (PISTOL, PISTOL)
    s += mark('KICKBUSY') + 'netevent probe_ammo; wait 2; netevent probe_spawn:DoomImp 60; wait 5; netevent probe_empty 0; wait 2; +reload; wait 4; -reload; wait 6; netevent %s; wait 40; kill monsters; wait 100; ' % KICK
    s += mark('VOXOFF') + 'netevent probe_spawn:%s 120; wait 5; set rsq_vox_weapons 0; wait 45; ' % PUMP
    s += mark('VOXON') + 'set rsq_vox_weapons 1; wait 45; '
    s += mark('TAIL') + 'set rsq_ballistics 2; give %s; wait 2; use %s; wait 70; give ammo; +attack; wait 2; -attack; wait 40; set rsq_ballistics 1; ' % (PISTOL, PISTOL)
    # 1.0: BD22's Dual button (+user3): press 1 empties the off hand (a gun's off-hand version there goes back to the fist),
    # press 2 raises the main gun's off-hand version
    s += 'give %s; wait 2; use %s; wait 160; ' % (PISTOL, PISTOL)	# the rig: an off-hand switch can take 96 frames to settle (RSQ switch "left to the engine"); a press during it is lost
    s += mark('USER3A') + '+user3; wait 3; -user3; wait 150; netevent probe_ammo; wait 2; '
    s += mark('USER3B') + '+user3; wait 3; -user3; wait 150; netevent probe_ammo; wait 2; '
    # owner 2026-12-05 06:40: the off hand emptied first (the Dual button), then a lone gun
    s += 'netevent rsq_dual; wait 200; set rsr_reload 1; ' + RH + '; wait 10; '
    s += mark('LONEG') + 'netevent probe_empty 3; wait 2; netevent probe_ammo; wait 2; qz_rhand "0.25 1.3 -0.3 -70 0 0"; wait 10; +attack; wait 3; -attack; wait 300; ' + RH + '; wait 10; netevent probe_ammo; wait 2; '
    s += mark('SELFHIT') + 'set rsq_reload_gesture 1; wait 2; qz_rhand "0.25 1.3 -0.3 -89 0 0"; wait 10; +attack; wait 3; -attack; wait 40; +attack; wait 3; -attack; wait 40; ' + RH + '; wait 10; set rsq_reload_gesture 0; '
    # owner 07:15: an off-hand gun with no gun in the main hand: pointed down, its trigger reloads it (Dual Reload Gesture off too)
    s += 'set rsq_flick 0; give %s; wait 2; use %s; wait 90; give RSQ_Off_%s; wait 2; netevent probe_offhand:RSQ_Off_%s; wait 200; ' % (KN, KN, PISTOL, PISTOL)
    s += mark('OFFLONE') + 'netevent probe_empty_off 2; wait 2; netevent probe_ammo; wait 2; qz_lhand "-0.25 1.3 -0.3 -70 0 0"; wait 10; qz_ltrigger 1; wait 3; qz_ltrigger 0; wait 250; ' + LH + '; wait 10; netevent probe_ammo; wait 2; set rsq_flick 1; netevent probe_offhand:RSQ_Hands; wait 200; '	# the off hand empty again for the magazine check
    s += 'give %s; wait 2; use %s; wait 80; give ammo; take RSQWS_Nato 100; wait 2; ' % (MG, MG)	# room in the reserve for the magazine's rounds
    s += mark('MAGBACK') + 'netevent probe_empty 60; wait 2; netevent probe_ammo; wait 2; +reload; wait 4; -reload; wait 40; netevent probe_ammo; wait 2; '
    s += mark('END') + 'wait 5; quit'
    return s
def sections(t):
    cur, out = 'START', {'START': []}
    for l in t.splitlines():
        m = re.match(r'MARK_(\w+)', l.strip())
        if m: cur = m.group(1); out.setdefault(cur, []); continue
        out[cur].append(l)
    return out
def ammo(lines):
    return [int(m.group(1)) for l in lines for m in [re.match(r'AMMO t\d+ main \S+ \S+=-?\d+ \S+=(-?\d+)', l)] if m]
def shots(lines): return sum(1 for l in lines if re.search(r'PROBE t\d+ (hitscan|round )', l))
def main():
    tmp = tempfile.mkdtemp(); pk = os.path.join(tmp, 'set.pk3'); pack(pk)
    probe = os.path.join(tmp, 'probe.pk3'); pack(probe, os.path.join(HERE, 'suite/probe'))
    t = rig.run('suite09', [pk, probe], script(), secs=900)
    src = os.path.join(getattr(rig, 'RUNS', os.path.join(RIG, 'runs')), 'suite09.log')
    if os.path.exists(src): t = open(src, errors='replace').read()	# the engine's log alone (run() returns it twice: log + stdout)
    os.makedirs(os.path.join(OUT, 'suite'), exist_ok=True)
    open(os.path.join(OUT, 'suite', 'NEW09.log'), 'w').write(t)
    S = sections(t); R = []
    def res(name, ok, why): R.append((name, bool(ok), why))
    errs = [l for l in t.splitlines() if re.search(r'Script error|VM abort|aborted|FATAL', l)]
    res('no script error', not errs, errs[0][:120] if errs else 'none')
    a = ammo(S.get('HELDDBL', []))
    res('held trigger: the double barrel fires one barrel', len(a) == 2 and a[0] - a[1] == 1, 'loaded %s' % a)
    a = ammo(S.get('HELDPUMP', []))
    res('held trigger: the pump gun fires once', len(a) == 2 and a[0] - a[1] == 1, 'loaded %s' % a)
    K = S.get('KICKBUSY', [])
    res('the pistol is in the hand for the kick check', any(re.match(r'AMMO t\d+ main %s ' % PISTOL, l) for l in S.get('KICKBUSY', [])), 'see the log')
    dmg = [l for l in K if re.match(r'DMG t\d+ DoomImp ', l)]
    anim = [l for l in K if re.match(r'STATE t\d+ \S+ (DoKick|AirKick)', l)]
    kt = [int(m.group(1)) for l in dmg for m in [re.match(r'DMG t(\d+)', l)]]
    st = [int(m.group(1)) for l in K for m in [re.match(r'\w+ t(\d+) ', l)] if m]
    res('kick while the gun reloads: lands at once, from the leg', dmg and not anim and st and kt[0] - st[0] <= 40,
        '%s; first line t%s, hit t%s' % (dmg[0][:60] if dmg else 'no hit on the imp', st[0] if st else '?', kt[0] if kt else '?'))
    G = S.get('GESTURE', []); a = ammo(G)
    res('Start With Both Guns: Pistol + 1911 starts with the Beretta in the main hand and the 1911 in the off hand', any(re.match(r'AMMO t\d+ main %s ' % PISTOL, l) for l in G) and any(re.match(r'AMMO t\d+ off RSQ_Off_RSQWS_1911 ', l) for l in G), 'see the log')
    res('Reload Gesture (Point Down, Shoot): the trigger reloads the gun and fires nothing', len(a) == 2 and a[0] == 3 and a[1] > 3 and shots(G) == 0 and any(re.match(r'AMMO t\d+ off RSQ_Off_', l) for l in G),	# a gun in the off hand (0.9.1: the class's second gun)
        'loaded %s, shots %d' % (a, shots(G)))
    off = [l for l in S.get('VOXOFF', []) if 'RSQ vox' in l]; on = [l for l in S.get('VOXON', []) if 'RSQ vox' in l]
    n_off = [int(m.group(1)) for l in off for m in [re.search(r': (\d+) pickups drawn as sprites', l)]]
    n_on = [int(m.group(1)) for l in on for m in [re.search(r': (\d+) pickups drawn as sprites', l)]]
    res('Voxels: Weapons off draws the weapon pickup as its sprite, on as its voxel', n_off and n_off[-1] >= 1 and n_on and n_on[-1] == 0, 'off %s, on %s' % (n_off, n_on))
    T = S.get('TAIL', [])
    fire = [l for l in T if l.startswith('QZSND') and ('/fire' in l)]
    tails = [l for l in T if l.startswith('QZSND') and 'rsb/tail' in l]
    res('Ballistics Max: the gun\'s own shot plays, and no RS Ballistics tail on top', fire and not tails, '%d fire, %d tail sounds' % (len(fire), len(tails)))
    # each press starts RSQ_Dual's swap, read from RSQ Switch's own log of the off hand's switch (rsq_switch_log): press 1 puts
    # the off-hand copy away, press 2 raises it from the fist. Not the hand readout: in the rig an off-hand gun never plays its
    # lower, so a swap waits 96 frames for RSQ Switch and the readout lags a press behind (BASICS.log shows the same since 0.9.1)
    # each press starts RSQ_Dual's swap (RSQ Switch's own log of the off hand's switch, rsq_switch_log), and the two go opposite
    # ways: one puts the off-hand gun away, the other raises it from the fist. Which comes first is the off hand's state at the
    # press (in the rig an off-hand gun never plays its lower, so a swap waits 96 frames and the readout lags)
    U1 = [l for l in S.get('USER3A', []) if l.startswith('RSQ switch') and '(off hand)' in l]
    U2 = [l for l in S.get('USER3B', []) if l.startswith('RSQ switch') and '(off hand)' in l]
    put = lambda U: any(re.search(r'\(off hand\): RSQ_Off_%s ->' % PISTOL, l) for l in U)
    raise_ = lambda U: any(re.search(r'\(off hand\): rsq_hands ->', l, re.I) for l in U)
    res('Dual button (+user3, BD22\'s): each press swaps the off hand, the two presses opposite ways (away / raised)',
        U1 and U2 and (put(U1) and raise_(U2) or raise_(U1) and put(U2)),
        'press 1: %s / press 2: %s' % ([l[13:70] for l in U1][:1], [l[13:70] for l in U2][:1]))
    L = S.get('LONEG', []); a = ammo(L)
    res('Reload Gesture, one gun: pointed down, its trigger reloads it, fires nothing, hurts no one',
        any('alone reloads' in l for l in L) and len(a) == 2 and a[0] == 3 and a[1] > 3 and shots(L) == 0 and not any(l.startswith('PDMG') for l in L),
        'loaded %s, shots %d, %s' % (a, shots(L), [l for l in L if 'off-screen' in l][:1]))
    H = S.get('SELFHIT', [])
    res('a round fired straight down does not hit the player who fired it', shots(H) >= 1 and not any(l.startswith('PDMG') for l in H),
        'shots %d, self hits %d' % (shots(H), sum(1 for l in H if l.startswith('PDMG'))))
    M = [l for l in S.get('MAGBACK', []) if re.match(r'AMMO t\d+ main %s ' % MG, l)]
    nums = [[int(x) for x in re.findall(r'=(-?\d+)', l)] for l in M]
    res('the minigun\'s dropped magazine: count to 0, its rounds back to the reserve', len(nums) == 2 and nums[1][1] == 0 and nums[1][0] - nums[0][0] == nums[0][1] - nums[1][1] and nums[0][1] > 0,
        'reserve, loaded: %s' % nums)
    O = S.get('OFFLONE', [])
    offn = [int(m.group(1)) for l in O for m in [re.match(r'AMMO t\d+ off RSQ_Off_\S+ \S+=-?\d+ \S+=(-?\d+)', l)] if m]
    res('Reload Gesture, an off-hand gun with no gun in the main hand (Dual Reload Gesture off): pointed down, its trigger reloads it',
        any(re.search(r'off-screen t\d+: \S+ hand 1 reloads', l) for l in O) and len(offn) == 2 and offn[0] == 2 and offn[1] > 2 and not any(l.startswith('PDMG') for l in O),
        'off loaded %s, %s' % (offn, [l[:70] for l in O if 'off-screen' in l or 'PROBE offhand' in l][:2]))
    ok = all(r[1] for r in R)
    rep = ['# %s 0.9 checks (tools/suite09.py)' % os.path.basename(ROOT), '', 'ALL PASSED.' if ok else 'NOT PASSED.', '', '| check | result | read |', '|---|---|---|']
    rep += ['| %s | %s | %s |' % (n, 'PASS' if o else 'FAIL', w) for n, o, w in R]
    open(os.path.join(OUT, 'SUITE09_REPORT.md'), 'w').write('\n'.join(rep) + '\n')
    json.dump({'passed': ok, 'results': R}, open(os.path.join(OUT, 'suite09.json'), 'w'), indent=1)
    for n, o, w in R: print('%-80s %s  (%s)' % (n, 'PASS' if o else 'FAIL', w))
    print('suite09:', 'PASSED' if ok else 'NOT PASSED')
if __name__ == '__main__':
    main()
