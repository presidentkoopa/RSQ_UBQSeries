"""weaponsets/rigws: the rig the weapon sets' tools drive (compile_check.py, suite.py, suite09.py call rig.run).
It runs this repo's tools/rig/bin (the prebuilt QuestZDoom 17.3 rig) from a working copy, on Doom II.

    WS_IWAD=<doom2.wad>          the IWAD (else $RSQ_GAMEDATA/doom2.wad); never committed
    WS_RIGBIN=<dir>              a working copy of tools/rig/bin + PINS (made under /tmp on first use when unset)
    WS_RUNS=<dir>                where the logs go (default runs/ here)
    WS_PRESET=name=value,...     cvars set on the command line, so they hold from tic 0 (a script's own "set" runs a few tics in)
    WS_PLAYERCLASS=<name>        +playerclass for the run (WoS_Reloaded has three classes; its suites set one)

Every run starts from the rig's own config: the engine saves cvars on quit, and one run's settings were the next run's
start values (found 2026-12-05: a suite run that set rsq_dual_start 0 left the next run without its second pistol).
The log is runs/<name>.log; run() returns log + stdout."""
import os, shutil, subprocess
HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.dirname(os.path.dirname(HERE))
SRC = os.path.join(REPO, 'tools', 'rig')
BIN = os.environ.get('WS_RIGBIN') or '/tmp/rsq_rigws_bin'
IWAD = os.environ.get('WS_IWAD') or os.path.join(os.environ.get('RSQ_GAMEDATA', os.path.join(os.path.dirname(REPO), 'gamedata')), 'doom2.wad')
RUNS = os.environ.get('WS_RUNS') or os.path.join(HERE, 'runs')	# WS_RUNS: another folder (two sets' suites at once)
def _bin():
    if not os.path.exists(os.path.join(BIN, 'qzdoom')):
        shutil.copytree(os.path.join(SRC, 'bin'), BIN, dirs_exist_ok=True)
        shutil.copyfile(os.path.join(SRC, 'PINS'), os.path.join(BIN, 'PINS'))
    ini = os.path.join(BIN, 'config', 'qzdoom.ini')
    shutil.copyfile(os.path.join(SRC, 'bin', 'config', 'qzdoom.ini'), ini)
def run(name, pk3s, script, secs=150):
    if not os.path.exists(IWAD): raise SystemExit('rigws: no IWAD at %s (set WS_IWAD or RSQ_GAMEDATA)' % IWAD)
    _bin()
    os.makedirs(RUNS, exist_ok=True)
    log = os.path.join(RUNS, name + '.log')
    for f in (log, log + '.out'):
        if os.path.exists(f): os.remove(f)
    files = [os.path.abspath(f) for f in pk3s]
    cmd = ['timeout', str(secs), BIN + '/qz', '-iwad', IWAD, '-file'] + files + ['-nosound', '-warp', '1', '-skill', '3', '+logfile', log] \
        + (['+playerclass', os.environ['WS_PLAYERCLASS']] if os.environ.get('WS_PLAYERCLASS') else []) \
        + [x for kv in os.environ.get('WS_PRESET', '').split(',') if '=' in kv for x in ('+set', kv.split('=')[0], kv.split('=')[1])] + ['+' + script]
    with open(log + '.out', 'w') as fo:
        subprocess.run(cmd, stdout=fo, stderr=subprocess.STDOUT, cwd=BIN,
                       env=dict(os.environ, QZ_RES=os.environ.get('QZ_RES', '200'), EGL_PLATFORM='surfaceless', LIBGL_ALWAYS_SOFTWARE='1'))
    t = ''
    for f in (log, log + '.out'):
        if os.path.exists(f): t += open(f, errors='replace').read()
    return t
