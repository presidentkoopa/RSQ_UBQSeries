"""proof/weaponsets: OLD vs NEW for the GNRC / WoS weapon-set fixes on the rig (plain Doom 2, no Brutal Doom).
    python3 run.py <gnrc|wos> <old|new> [tag]      -> runs/<set>_<ver>[_tag].log"""
import os, sys
HERE = os.path.dirname(os.path.abspath(__file__))
os.environ.setdefault('WS_IWAD', '/mnt/user-data/uploads/DOOMWork/doom2.wad')
os.environ.setdefault('WS_RUNS', os.path.join(HERE, 'runs'))
os.environ.setdefault('QZ_RES', '80')
os.environ.setdefault('WS_RIGBIN', '/tmp/rigbin_weaponsets')
os.environ['QZ_SNDLOG'] = '1'
sys.path.insert(0, '/home/claude/rsq_ubqseries/weaponsets/rigws')
import rig

RH0 = 'qz_rhand "0.25 1.3 -0.3 0 0 0"'		# the suites' pose (the robot reload assumes gun pitch 0)
LH0 = 'qz_lhand "-0.25 1.3 -0.3 0 0 0"'
RHL = 'qz_rhand "0.25 1.3 -0.3 30 0 0"'		# the gun level (pitch 30 + vr_weaponRotate -30)
UNBIND = ''.join('unbind Axis%d%s; ' % (i, d) for i in range(1, 9) for d in ('Plus', 'Minus'))	# the rig posts the sticks as joystick axes too; its ini binds Axis3Plus to +altattack
SKIP = 'wait 10; ' + 'wait 20; +use; wait 2; -use; ' * 4	# the intermission after changemap: use skips it
SETUP = UNBIND + 'set rsa_sg_slug 1; set rsm_ammo 1; set rsq_ballistics 1; set rsq_switch_log 1; set rsq_reload_gesture 1; set rsr_debug 1; god; notarget; give ammo; %s; %s; wait 40; ' % (RH0, LH0)
def mark(m): return 'echo MARK_%s; ' % m

def hand_reload(tag, cls, mag, gap):
    """the gun's magazine to <mag>, the reserve to its cap less <gap>, then the robot off hand reloads it (suite.py HAND)"""
    return (mark(tag) + 'give %s; wait 2; use %s; wait 70; set rsr_reload 1; netevent probe_empty %d; netevent prf_reserve %d; wait 2; netevent prf_ammo; wait 2; '
            'set rsprobe_robot 2; +reload; wait 4; -reload; wait 1100; set rsprobe_robot 0; wait 30; netevent prf_ammo; netevent probe_ammo; wait 2; %s; %s; wait 20; '
            % (cls, cls, mag, gap, RH0, LH0))

def gnrc():
    s = 'set rsq_dual_start 0; ' + SETUP
    s += hand_reload('MINI', 'RSQGW_Minigun', 100, 20)
    s += hand_reload('RIFLE', 'RSQGW_ARifle', 20, 5)
    # control: the main hand's alt held 1 s (one switch in both builds)
    s += mark('MAINALT') + 'use RSQGW_ARifle; wait 30; netevent prf_count; wait 2; +altattack; wait 35; -altattack; wait 30; '
    # the off-hand rifle (suite.py DUAL), its own alt held 1 s
    s += mark('OFFALT') + 'set rsq_dual_start 1; wait 3; give RSQ_Off_RSQGW_ARifle; wait 2; netevent rsq_dual; wait 60; netevent prf_count; wait 2; netevent probe_ammo; wait 2; '
    s += '+oh_altatk; wait 35; -oh_altatk; wait 30; netevent prf_count; wait 2; '
    return s + mark('END') + 'wait 5; quit'

def wos():
    s = SETUP
    s += hand_reload('MINI', 'RSQWS_Minigun', 100, 20)
    s += hand_reload('MP40', 'RSQWS_MP40', 20, 5)
    # the Rotary Cannon, the off hand resting on the barrels (found by the probe's sweep, held there), no swipe
    s += mark('SPINSETUP') + 'use RSQWS_Minigun; wait 40; set rsr_reload 0; give ammo; %s; wait 10; netevent probe_empty 60; wait 2; netevent prf_sweep; wait 270; netevent prf_count; wait 2; netevent prf_trace 1; ' % RHL
    s += mark('STILL') + 'wait 70; netevent prf_count; wait 2; '
    s += mark('WALK') + 'qz_lstick "0 1"; wait 70; qz_lstick "0 0"; wait 40; netevent prf_count; wait 2; '
    s += mark('BACK') + 'qz_lstick "0 -1"; wait 70; qz_lstick "0 0"; wait 40; netevent prf_count; wait 2; '
    s += mark('STRAFE') + 'qz_lstick "1 0"; wait 50; qz_lstick "-1 0"; wait 50; qz_lstick "0 0"; wait 40; netevent prf_count; wait 2; '
    s += mark('SNAP') + ''.join('qz_rstick "%d 0"; wait 3; qz_rstick "0 0"; wait 40; ' % d for d in (1, -1, 1, -1)) + 'netevent prf_count; wait 2; '
    s += mark('WALKRELOAD') + 'netevent prf_ammo; wait 2; qz_lstick "0 1"; wait 30; +reload; wait 3; -reload; wait 40; qz_lstick "0 0"; wait 150; netevent prf_ammo; wait 2; netevent prf_count; wait 2; '
    s += mark('SWIPE') + 'netevent prf_off 0 0 40; wait 20; netevent prf_count; wait 2; netevent prf_off 0 0 0; wait 50; netevent prf_count; wait 2; netevent prf_trace 0; netevent prf_release; %s; %s; wait 20; ' % (RH0, LH0)
    # the Motorsaw: rev late on MAP01, the burst over, change map, alt fire within 100 tics
    s += mark('SAW1') + 'give RSQWS_Motorsaw; wait 2; use RSQWS_Motorsaw; wait 70; netevent prf_count; wait 2; netevent prf_saw; +altattack; wait 3; -altattack; wait 60; netevent prf_saw; wait 2; changemap map02; ' + SKIP + 'netevent prf_saw; wait 2; '
    s += mark('SAW1ALT') + '+altattack; wait 3; -altattack; wait 20; netevent prf_saw; wait 60; netevent prf_count; wait 2; '
    # a fresh saw on MAP02, revved late, the exit taken mid-burst: does the chain run on MAP03 with no trigger?
    s += mark('SAW2') + 'take RSQWS_Motorsaw; wait 5; give RSQWS_Motorsaw; wait 2; use RSQWS_Motorsaw; wait 300; netevent prf_saw; +altattack; wait 3; -altattack; wait 10; changemap map03; ' + SKIP + 'wait 30; netevent prf_saw; wait 2; netevent prf_count; wait 2; '
    return s + mark('END') + 'wait 5; quit'

def wos2():
    """the second WoS run: the Motorsaw across maps (exits by the probe, no intermission) and the Rotary Cannon's swipe / grab"""
    s = SETUP
    s += mark('SPINSETUP') + 'give RSQWS_Minigun; wait 2; use RSQWS_Minigun; wait 40; set rsr_reload 0; give ammo; %s; wait 10; netevent probe_empty 60; wait 2; netevent prf_sweep; wait 270; netevent prf_count; wait 2; netevent prf_trace 1; ' % RHL
    s += mark('SWIPE_DOWN') + 'netevent prf_off 0 0 40; wait 20; netevent prf_count; wait 2; netevent prf_off 0 0 0; wait 50; netevent prf_count; wait 2; '
    s += mark('SWIPE_SIDE') + 'netevent prf_off 0 30 0; wait 20; netevent prf_count; wait 2; netevent prf_off 0 0 0; wait 50; netevent prf_count; wait 2; '
    s += mark('SWIPE_TWOSTEP') + 'netevent prf_off 0 0 20; wait 20; netevent prf_count; wait 2; netevent prf_off 0 0 10; wait 1; netevent prf_off 0 0 0; wait 50; netevent prf_count; wait 2; '
    s += mark('GRAB') + 'qz_ltrigger 1; wait 40; qz_ltrigger 0; wait 40; netevent prf_count; wait 2; '
    s += 'netevent prf_trace 0; netevent prf_release; %s; %s; wait 20; ' % (RH0, LH0)
    s += mark('SAW1') + 'give RSQWS_Motorsaw; wait 2; use RSQWS_Motorsaw; wait 70; netevent prf_count; wait 2; netevent prf_saw; +altattack; wait 3; -altattack; wait 60; netevent prf_saw; wait 2; netevent prf_exit:MAP02; wait 30; netevent prf_saw; wait 2; '
    s += mark('SAW1ALT') + '+altattack; wait 3; -altattack; wait 20; netevent prf_saw; wait 60; netevent prf_count; wait 2; '
    s += mark('SAW2') + 'take RSQWS_Motorsaw; wait 5; give RSQWS_Motorsaw; wait 2; use RSQWS_Motorsaw; wait 400; netevent prf_saw; +altattack; wait 3; -altattack; wait 10; netevent prf_exit:MAP03; wait 200; netevent prf_saw; wait 2; netevent prf_count; wait 2; '
    return s + mark('END') + 'wait 5; quit'

def wos3():
    """re-check of the fixed NEW (spin reset only when d < 0 or d > 1): wos2's swipes and grab, wos's still-hand moves and the walk reload, the saw"""
    w = wos2()
    a = w.index("netevent prf_trace 0;")
    moves = (mark('WALK') + 'qz_lstick "0 1"; wait 70; qz_lstick "0 0"; wait 40; netevent prf_count; wait 2; '
             + mark('BACK') + 'qz_lstick "0 -1"; wait 70; qz_lstick "0 0"; wait 40; netevent prf_count; wait 2; '
             + mark('SNAP') + ''.join('qz_rstick "%d 0"; wait 3; qz_rstick "0 0"; wait 40; ' % d for d in (1, -1, 1, -1)) + 'netevent prf_count; wait 2; '
             + mark('WALKRELOAD') + 'netevent probe_empty 60; wait 2; netevent prf_ammo; wait 2; qz_lstick "0 1"; wait 30; +reload; wait 3; -reload; wait 40; qz_lstick "0 0"; wait 150; netevent prf_ammo; wait 2; netevent prf_count; wait 2; ')
    return w[:a] + moves + w[a:]

if __name__ == '__main__':
    st, ver = sys.argv[1], sys.argv[2]
    tag = sys.argv[3] if len(sys.argv) > 3 else ''
    name = '%s_%s%s' % (st, ver, '_' + tag if tag else '')
    pk = '/home/claude/proof/%s/WS_%s.pk3' % (ver, 'GNRC' if st == 'gnrc' else 'WoS')
    probe = os.path.join(HERE, 'probe', 'probe_%s.pk3' % {'gnrc': 'GNRC', 'wos': 'WoS', 'wos2': 'WoS2', 'wos3': 'WoS2'}[st])
    os.environ['WS_PRESET'] = 'rsq_dual_start=0'	# as GNRC's suite: no second gun in the off hand from tic 0 (it refuses the hand reload)
    if st.startswith('wos'): os.environ['WS_PLAYERCLASS'] = 'Pistol + Shotgun'
    script = {'gnrc': gnrc, 'wos': wos, 'wos2': wos2, 'wos3': wos3}[st]()
    open(os.path.join(os.environ['WS_RUNS'], name + '.script.txt'), 'w').write(script.replace('; ', ';\n'))
    t = rig.run(name, [pk, probe], script, secs=int(os.environ.get('PRF_SECS', '900')))
    print(len(t), 'chars of log ->', os.path.join(os.environ['WS_RUNS'], name + '.log'))
