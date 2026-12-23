#!/usr/bin/env python3
"""TOOL ONLY. Writes ArcadeSystems/MODELDEF.bar and MODELDEF.lounge: the bar's and the lounge's classes and frames."""
import os
MOD = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', '..', 'ArcadeSystems'))


def model(cls, md3, skins, frames=1, tip=False, true=False):
    s = ['Model %s' % cls, '{', '\tPath "models/rsqas"', '\tModel 0 "%s.md3"' % md3] + (['\tSkin 0 "%s"' % skins[0]] if len(skins) == 1 else ['\tSurfaceSkin 0 %d "%s"' % (i, k) for i, k in enumerate(skins)]) + (['\tUSEACTORPITCH', '\tUSEACTORROLL'] if tip else []) + (['\tCORRECTPIXELSTRETCH'] if true else []) + ['\tDONTCULLBACKFACES']
    return s + ['\tFrameIndex BAL1 %s 0 %d' % (chr(65 + i), i) for i in range(frames)] + ['}']


bar = ['// Written by tools/arcade/forge/modeldef.py: the bar (tools/arcade/forge/bar.py; zscript/rsqas/bar.zs)'] + model('RSQAS_PropBar', 'bar', ['bar.png']) + model('RSQAS_PropBooth', 'booth', ['booth.png']) + model('RSQAS_PropStool', 'stool', ['stool.png']) + model('RSQAS_PropRegister', 'register', ['register.png'], 4)
for i in range(13): bar += model('RSQAS_PropGlass%d' % i, 'glass%d' % i, ['glass%d.png' % i], 2, True)
lounge = ['// Written by tools/arcade/forge/modeldef.py: the lounge (tools/arcade/forge/lounge.py; zscript/rsqas/lounge.zs)']
for c, k in (('Couch2', 'couch'), ('Chair', 'chair'), ('Side', 'side'), ('Monstera', 'monstera'), ('Snake', 'snake'), ('Cactus', 'cactus'), ('Lava', 'lava'), ('Arc', 'arc')): lounge += model('RSQAS_Prop' + c, k, [k + '.png'])
lounge += model('RSQAS_PropArcOff', 'arc', ['arc_off.png']) + model('RSQAS_PropArcade', 'arcade', ['arcade.png', 'arcade_screen.png']) + model('RSQAS_PropWell', 'well', ['well.png', 'well_top.png']) + model('RSQAS_PropLavaWax', 'lavawax', ['lavawax.png'], 26) + model('RSQAS_PropLavaGlass', 'lavaglass', ['lavaglass.png'])
lounge += model('RSQAS_PropJukebox', 'jukebox', ['jukebox.png'])
lounge += model('RSQAS_PropPool', 'pool', ['pool.png']) + model('RSQAS_PropPoolLamp', 'poollamp', ['poolkit.png']) + model('RSQAS_PropCueRack', 'poolrack', ['poolkit.png']) + model('RSQAS_PropCue', 'poolcue', ['poolkit.png'], 1, True, True) + model('RSQAS_PropCue2', 'poolcue', ['poolkit2.png'], 1, True, True)
for i in range(16): lounge += model('RSQAS_PropBall%d' % i, 'poolball', ['poolball%d.png' % i], 1, True, True)
for n, t in (('bar', bar), ('lounge', lounge)): open(os.path.join(MOD, 'MODELDEF.' + n), 'w').write('\n'.join(t) + '\n')
