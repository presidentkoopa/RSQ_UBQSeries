#!/usr/bin/env python3
"""TOOL ONLY. RSQ Gadgets' small things wear small pictures (owner 2026-12-23: "Small things small, sentry both ways").

    small.py              the five small things' pictures at 512 (SMALL below)
    small.py --sentry N   also the sentry's five pictures at N (1024 for the pack he compares; with no --sentry they stay as age.py made them)

Each picture the forge and age.py made is 2048 by 2048: 16 MB on the video card, unpacked the first time the thing is seen. A mite 4 units long wore one.
THE MASTERS are kept, full size, in tools/skins_full/ (tools/ is not packed: build.sh). A picture in ../models/rsqga that is bigger than its size here is
taken for a new master (age.py has run again) and copied there first. Run this after age.py, before build.sh. Never resize a picture by hand."""
import os, shutil, sys
from PIL import Image
HERE = os.path.dirname(os.path.abspath(__file__))
OUT, FULL = os.path.join(HERE, '..', 'models', 'rsqga'), os.path.join(HERE, 'skins_full')
SMALL = dict(mite=512, mine=512, swarmer=512, pad=512, remote=512)      # his list: "the mite, mine, ball, pad and remotes". 512 is the tool's number
SENTRY = ('sentry', 'case', 'sentry_missile', 'sentry_flame', 'sentry_shock')


def one(name, size):
    shipped, master = os.path.join(OUT, name + '.png'), os.path.join(FULL, name + '.png')
    if not os.path.exists(shipped): print('no', shipped); return
    if not os.path.exists(master) or Image.open(shipped).size[0] > size: shutil.copyfile(shipped, master)
    im = Image.open(master)
    if im.size[0] <= size: shutil.copyfile(master, shipped); print('%-16s %dx%d (the master: nothing to shrink)' % (name, im.size[0], im.size[1])); return
    im.resize((size, size * im.size[1] // im.size[0]), Image.LANCZOS).save(shipped)
    print('%-16s %dx%d -> %d, %d KB -> %d KB' % (name, im.size[0], im.size[1], size, os.path.getsize(master) // 1024, os.path.getsize(shipped) // 1024))


def main():
    os.makedirs(FULL, exist_ok=True)
    a = sys.argv[1:]
    for k, s in SMALL.items(): one(k, s)
    if '--sentry' in a:
        s = int(a[a.index('--sentry') + 1])
        for k in SENTRY: one(k, s)


if __name__ == '__main__': main()
