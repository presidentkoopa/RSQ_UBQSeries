#!/usr/bin/env python3
"""TOOL ONLY. Bowling and ski ball tried without the game: zscript/rsqas/bowling.zs and skiball.zs are read, turned into C++ word for word (lanes_try/conv.py), and run.
    lanes_try.py pins     what falls by where the ball meets the pins, strikes, spares and splits, ten thousand throws, a pin tipped by hand
    lanes_try.py rings    where a ball ends by how fast it is rolled
    lanes_try.py play     both games whole, for a made-up player with two hands, then with none, then the two who bowl: stops at a bad index, a null, a place out of the room
It is not the engine: what it is drawn with, heard with and held with are stand-ins (lanes_try/stub.h)."""
import os, re, subprocess, sys, tempfile
H = os.path.dirname(os.path.abspath(__file__)); D = os.path.join(H, 'lanes_try'); MOD = os.path.normpath(os.path.join(H, '..', '..', '..', 'ArcadeSystems')); W = tempfile.mkdtemp(); what = sys.argv[1] if len(sys.argv) > 1 else 'play'
if what == 'play': subprocess.check_call([sys.executable, os.path.join(D, 'conv.py'), W]); src, fl = 'main.cpp', ['-O1', '-fsanitize=address,undefined', '-fno-sanitize-recover=undefined']
else:
    f, c, src = ('bowling.zs', 'RSQAS_BowlDeck', 'pins.cpp') if what == 'pins' else ('skiball.zs', 'RSQAS_SkiRun', 'rings.cpp'); s = open(os.path.join(MOD, 'zscript/rsqas', f)).read(); s = re.search(r'class %s play\n\{.*?\n\}' % c, s, re.S)[0]
    open(os.path.join(W, 'core.h'), 'w').write(re.sub(r'\bconst (\w+) = ', r'static constexpr double \1 = ', s).replace('class %s play' % c, 'struct ' + c) + ';\n'); fl = ['-O2']
subprocess.check_call(['g++', '-std=c++17', '-w', '-fpermissive', *fl, '-I', W, '-I', D, os.path.join(D, src), '-o', os.path.join(W, 'x')]); sys.exit(subprocess.call([os.path.join(W, 'x'), *sys.argv[2:]], env=dict(os.environ, MOD=MOD, ASAN_OPTIONS='detect_leaks=0')))
