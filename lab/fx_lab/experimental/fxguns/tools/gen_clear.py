#!/usr/bin/env python3
"""Each gun's hidden surfaces, for zscript/rsqfxg_table.zs (owner 2026-12-15 10:02: "why do all of my glowing weapons
still show magazine and shit in them while im reloading?").

BD22 VR Reloaded hides parts of a gun's mesh in some frames with a clear SurfaceSkin (MODELDEF.rsr: the magazine while the
hand reloads it). An actor's whole-model skin (A_ChangeModel) drops every MODELDEF surface skin unless the actor also has
per-surface skins (r_data/models.cpp:502-525), so a glowing gun showed its magazine. The handler gives the glow to every
surface NOT listed here, per surface (CMDL_USESURFACESKIN), and leaves these to the MODELDEF, so a clear one stays clear.

  Clear[]  per table row: bitmask of model-0 surfaces some MODELDEF block of the class sets to a clear skin
  Hide[]   per table row: "SPRT,frame,mask ..." the frames (frame 0 is A) whose block clears surfaces, and which ones
  Surfs[]  per table row: one more than the highest model-0 surface any block names (at least 8)
Run after gen_skins.py / gen_skins_x.py (it edits the table they write).
"""
import os, re, sys, zipfile

HERE = os.path.dirname(os.path.abspath(__file__))
GUNS = os.path.normpath(os.path.join(HERE, '..'))
sys.path.insert(0, HERE)
import gen_skins as G  # noqa: E402


def main():
    bdvr = sys.argv[1] if len(sys.argv) > 1 else G.BDVR
    z = zipfile.ZipFile(bdvr)
    clear, high, hide = {}, {}, {}
    for n in z.namelist():
        if not os.path.basename(n).upper().startswith('MODELDEF'):
            continue
        text = re.sub(r'//[^\n]*', '', z.read(n).decode('latin1'))
        for m in re.finditer(r'\bModel\s+(\w+)\s*\{(.*?)\}', text, re.S | re.I):
            cls = m.group(1).lower()
            block = 0
            for mi, si, sk in re.findall(r'SurfaceSkin\s+(\d+)\s+(\d+)\s+"([^"]*)"', m.group(2), re.I):
                if int(mi) != 0:
                    continue
                s = int(si)
                high[cls] = max(high.get(cls, 0), s + 1)
                if 'clear' in sk.lower():
                    clear[cls] = clear.get(cls, 0) | (1 << s)
                    block |= 1 << s
            # Hide[]: the frames of this block hide these surfaces (owner 2026-12-15 21:41)
            if block:
                for spr, fr in re.findall(r'FrameIndex\s+(\S{4})\s+(\S)\s', m.group(2), re.I):
                    k = '%s,%d' % (spr.upper(), ord(fr.upper()) - 65)
                    hide.setdefault(cls, {})[k] = hide.get(cls, {}).get(k, 0) | block
    tp = os.path.join(GUNS, 'zscript', 'rsqfxg_table.zs')
    t = [l for l in open(tp).read().splitlines() if 'static const int Clear[]' not in l and 'static const int Surfs[]' not in l
         and 'static const string Hide[]' not in l]
    ci = next(i for i, l in enumerate(t) if 'static const string Cls[]' in l)
    cls = [s.strip().strip('"') for s in t[ci].split('{', 1)[1].rsplit('}', 1)[0].split(',')]
    gi = next(i for i, l in enumerate(t) if 'static const string Gold[]' in l)
    t.insert(gi + 1, '\tstatic const int Clear[] = { %s };' % ', '.join(str(clear.get(c.lower(), 0)) for c in cls))
    t.insert(gi + 2, '\tstatic const int Surfs[] = { %s };' % ', '.join(str(max(8, high.get(c.lower(), 0))) for c in cls))
    t.insert(gi + 3, '\tstatic const string Hide[] = { %s };' % ', '.join(
        '"%s"' % ' '.join('%s,%d' % (k, v) for k, v in sorted(hide.get(c.lower(), {}).items())) for c in cls))
    open(tp, 'w').write('\n'.join(t) + '\n')
    print('%d guns, %d with hidden surfaces: %s' % (len(cls), sum(1 for c in cls if clear.get(c.lower())),
          ', '.join(sorted(c for c in cls if clear.get(c.lower())))[:400]))


if __name__ == '__main__':
    main()
