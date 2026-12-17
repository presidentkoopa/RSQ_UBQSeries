#!/usr/bin/env python3
"""Build pk3/RSQ_FXLab_Guns.pk3 from this folder (RSQ FX Lab: Guns, experimental).

  python3 lab/fx_lab/guns/build.py [--gen] [out.pk3]
    --gen   first redraw the art (tools/gen_art.py, tools/gen_flightning.py) and the skins, GLDEFS and gun table (tools/gen_skins.py, which reads
            BD22 VR Reloaded's built pk3)
Everything in the pk3 is a file of this folder, as it is; nothing is written to the repo but the pk3.
"""
import os, sys, zipfile, subprocess

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.abspath(os.path.join(HERE, '..', '..', '..', '..'))	# lab/fx_lab/experimental/fxguns: four up
args = [a for a in sys.argv[1:] if a != '--gen']
OUT = args[0] if args else os.path.join(REPO, 'pk3', 'RSQ_FXLab_Guns.pk3')
TOP = ['zscript.txt', 'CVARINFO.txt', 'MAPINFO.txt', 'MENUDEF.txt', 'GLDEFS.txt', 'TEXTURES.rsqfxg', 'README.md', 'CREDITS.txt', 'MODELDEF.txt',
       'language.rstips']   # the menu's tooltip text (tools/rsmenu/menutool.py tips, 2026-12-15)
DIRS = ['zscript', 'sprites', 'models', 'shaders', 'graphics']   # graphics/rstip: the tooltip panel's icon


def main():
    if '--gen' in sys.argv:
        for t in ('gen_art.py', 'gen_skins_x.py', 'gen_clear.py', 'gen_looks.py', 'gen_flightning.py'):   # gen_skins_x runs gen_skins first
            subprocess.check_call([sys.executable, '-I', os.path.join(HERE, 'tools', t)])
    tmp = OUT + '.tmp'
    n = 0
    with zipfile.ZipFile(tmp, 'w', zipfile.ZIP_DEFLATED) as z:
        for f in TOP:
            z.write(os.path.join(HERE, f), f)
            n += 1
        for d in DIRS:
            for root, _, files in os.walk(os.path.join(HERE, d)):
                for f in sorted(files):
                    p = os.path.join(root, f)
                    z.write(p, os.path.relpath(p, HERE).replace(os.sep, '/'))
                    n += 1
    os.replace(tmp, OUT)
    print('%s: %d files, %d bytes' % (OUT, n, os.path.getsize(OUT)))


if __name__ == '__main__':
    main()
