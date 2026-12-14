#!/usr/bin/env python3
"""Build pk3/RSQ_FXLab_Hits.pk3 from this folder.

    python3 lab/fx_lab/hits/build.py [out.pk3]

First runs tools/gen_hits_art.py (the art and zscript/rsqfxh/art.zs come from it), then zips: zscript.txt, zscript/,
sprites/, graphics/, CVARINFO.txt, MAPINFO.txt, MENUDEF.txt, DECALDEF.txt, README.md, CREDITS.txt.
"""
import os, sys, subprocess, zipfile

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.abspath(os.path.join(HERE, '..', '..', '..'))
OUT = sys.argv[1] if len(sys.argv) > 1 else os.path.join(REPO, 'pk3', 'RSQ_FXLab_Hits.pk3')
FILES = ['zscript.txt', 'CVARINFO.txt', 'MAPINFO.txt', 'MENUDEF.txt', 'DECALDEF.txt', 'README.md', 'CREDITS.txt']
DIRS = ['zscript', 'sprites', 'graphics']


def main():
    subprocess.check_call([sys.executable, '-B', os.path.join(HERE, 'tools', 'gen_hits_art.py')])
    n = 0
    with zipfile.ZipFile(OUT + '.tmp', 'w', zipfile.ZIP_DEFLATED) as z:
        for f in FILES:
            z.write(os.path.join(HERE, f), f); n += 1
        for d in DIRS:
            for root, _, fs in os.walk(os.path.join(HERE, d)):
                for f in sorted(fs):
                    p = os.path.join(root, f)
                    z.write(p, os.path.relpath(p, HERE).replace(os.sep, '/')); n += 1
    os.replace(OUT + '.tmp', OUT)
    print('%s: %d files, %d bytes' % (OUT, n, os.path.getsize(OUT)))


if __name__ == '__main__':
    main()
