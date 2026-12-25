#!/usr/bin/env python3
"""TOOL ONLY. The portal gun's sounds: recordings out of RS CombatFX and RS Ballistics (RS_Forge2 fx/), cut to length and evened. None is generated.   FORGE2=<checkout> python3 tools/sounds.py"""
import os, subprocess
H = os.path.dirname(os.path.abspath(__file__)); FX = os.path.join(os.environ.get('FORGE2', '/home/claude/rs_forge2'), 'fx'); OUT = os.path.join(H, '..', 'sounds'); C, B = 'combatfx/sounds/', 'ballistics/sounds/rsb/'
TAKE = dict(  # name: (file, from, how long, fade out, loudness)
    PGFIRE0=(C + 'plasma/altfire/PLSALT.ogg', 0, 1.0, .35, -15), PGFIRE1=(B + 'flame/flamer_start.ogg', 0, .87, .2, -15), PGOPEN0=(B + 'impact_electric/electro7.ogg', 0, 1.3, .4, -17), PGOPEN1=(B + 'flame/flamer_blast.ogg', 0, 1.2, .4, -16),
    PGTHRU=(C + 'bfg/start/BFG_BeamStart.ogg', 0, 1.1, .5, -15), PGCLOSE=(C + 'plasma/stop/PLAMSTOP.ogg', 0, 1.0, .3, -18), PGNO=(C + 'shared/dry/AKEMPT.wav', 0, .6, .1, -17), PGUP=(C + 'plasma/draw/PLSDRAW.ogg', 0, 1.2, .3, -17),
    PGSPIN=(C + 'railgun/unsorted/Railgun_Inspect_1.ogg', 0, 1.0, .3, -20), PGHUM0=(C + 'bfg/idle/BFGHUM.ogg', 0, 9, 0, -26), PGHUM1=(B + 'flame/flamer_loop.ogg', 0, 9, 0, -28))
def go(src, dst, a, t, fade, lufs):
    d = float(subprocess.check_output(['ffprobe', '-v', 'error', '-show_entries', 'format=duration', '-of', 'csv=p=0', src])); t = min(t, d - a); fade = min(fade, t * .3); f = 'loudnorm=I=%g:TP=-2:LRA=11' % lufs + (',afade=t=out:st=%.3f:d=%.3f' % (t - fade, fade) if fade else '')
    subprocess.check_call(['ffmpeg', '-v', 'error', '-y', '-ss', str(a), '-t', str(t), '-i', src, '-ac', '1', '-ar', '44100', '-af', f, '-c:a', 'libvorbis', '-q:a', '4', dst])
for n, (f, *k) in TAKE.items(): go(os.path.join(FX, f), os.path.join(OUT, n + '.ogg'), *k)
small = os.path.join(FX, B, 'casing_small')
for i, f in enumerate(sorted(os.listdir(small))[:4]): go(os.path.join(small, f), os.path.join(OUT, 'PGKEY%d.ogg' % i), 0, .6, .1, -26); print('keys', f)
print(sorted(os.listdir(OUT)))
