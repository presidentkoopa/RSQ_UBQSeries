#!/usr/bin/env python3
"""fx_lint.py -- RSQ FX's lint (inside RSQ Gore). Exits 1 on any problem, 0 when clean. gore_lint.py runs it too.

    python3 -I Gore/tools/fx_lint.py <brutal22test6.pk3> [<BD_VoxelPack.pk3> [<BD22 VR pk3>]]

The packs are the generator's (gen_fx.py): the table's header names them. gore_lint.py passes BD's pk3 and the extra
packs in RSQ_FX_PACKS (paths, ':'-separated); with fewer packs than the table names, the staleness checks are skipped
(a note says so).

THE TABLE (Gore/generated/fx_takeover_table.txt) against the pk3 (read-only):
  - it parses: the header, one column per COLS, a known family and category;
  - every class still exists in BD; no class twice; NO class RSQ Gore's own table or RSQ Score's takeover set claims;
  - every phase 1 row is the RicoChet family; a phase 1 class is never "stays actor".
CURRENT: gen_fx.py run now into a scratch folder gives the same table, summary, fx_cards.zs, MODELDEF.fx, card summary
  and baked frames (graphics/rsqfx), byte for byte (else: regenerate).
PHASE 1 (bullet impacts):
  - every class fx_cards.zs takes over by name (RSQGO_K_<class>) is a phase 1 row, is not one of RSQ Gore's own cards
    (cards.zs), and shows no frame that carries a GLDEFS light (a VisualThinker has no light: it would go dark);
  - every AddTex names a baked frame of ours, no baked name is also a lump name in BD, every baked frame is used;
  - MODELDEF.fx names only mark classes fx_cards.zs defines;
  - the hooks into RSQ Gore are there (data.zs BuildFx / FxPost, manager.zs FxAllows / FxTick, emit.zs RunImpact),
    zscript.txt includes fx.zs and fx_cards.zs, build.sh packs MODELDEF.fx;
  - CVARINFO declares the switch and the cap with their defaults, MENUDEF has a row for each.
"""
import os
import re
import shutil
import sys
import tempfile
import zipfile

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import decorate  # noqa: E402
import fx_cards  # noqa: E402
import gen_fx  # noqa: E402
import gen_gore  # noqa: E402

GORE = gen_fx.GORE
REQUIRED = {'rsqgo_fx_impacts': ('server', 'bool', 'true'), 'rsqgo_fx_marks': ('server', 'int', '512'),
            'rsqgo_fx_decor': ('server', 'bool', 'true'), 'rsqgo_fx_decor_dist': ('server', 'int', '4096')}
OUTS = ('generated/fx_takeover_table.txt', 'generated/fx_takeover_summary.txt', fx_cards.ZS_OUT, fx_cards.MODELDEF_OUT,
        fx_cards.SUMMARY_OUT)


def read(p):
    try:
        with open(p, encoding='utf-8', errors='replace') as fh:
            return fh.read()
    except OSError:
        return None


def check(bd, bad, note):
    # ---- the table
    p = os.path.join(GORE, 'generated', 'fx_takeover_table.txt')
    t = read(p)
    if t is None:
        bad('fx: no generated/fx_takeover_table.txt (run gen_fx.py)')
        return
    packs = gen_fx.pack_list(bd)
    world = decorate.World(packs)
    named_packs = re.search(r'from (.*?)\. Never', t.split('\n', 1)[0])
    full = named_packs is None or named_packs.group(1) == gen_fx.pack_names(bd)
    gore, score = gen_fx.gore_claims(), gen_gore.score_set()
    lines = [ln for ln in t.split('\n') if ln and not ln.startswith('#')]
    if not lines or lines[0] != gen_fx.HEAD:
        bad('fx: table header is not %s' % gen_fx.HEAD)
        return
    seen, phase1, phase2 = set(), set(), set()
    for ln in lines[1:]:
        c = ln.split('\t')
        if len(c) != len(gen_fx.COLS):
            bad('fx: table row with %d columns: %s' % (len(c), ln[:60]))
            continue
        r = dict(zip(gen_fx.COLS, c))
        k = r['class'].lower()
        if k in seen:
            bad('fx: %s is in the table twice' % r['class'])
        seen.add(k)
        if k not in world.cls:
            bad('fx: %s no longer exists in BD' % r['class'])
        if k in gore:
            bad('fx: %s is claimed by RSQ Gore too' % r['class'])
        if k in score:
            bad('fx: %s is claimed by RSQ Score too' % r['class'])
        if r['family'] not in gen_fx.FAMILIES or r['category'] not in gen_fx.CATEGORIES:
            bad('fx: %s has family / category %s / %s' % (r['class'], r['family'], r['category']))
        if r['phase'] == '1':
            phase1.add(k)
            if r['category'] == 'stays actor':
                bad('fx: phase 1 class %s is "stays actor"' % r['class'])
        if r['plan'].startswith('phase 2: taken over by name'):
            phase2.add(k)
    note('fx: table %d rows, %d phase 1, %d taken over in phase 2' % (len(seen), len(phase1), len(phase2)))
    # ---- current
    tmp = tempfile.mkdtemp(prefix='rsqfx_lint_')
    if not full:
        note('fx: the table was generated from %s; given %s: staleness not checked' % (
            named_packs.group(1), gen_fx.pack_names(bd)))
    try:
        if not full:
            raise StopIteration
        gen_fx.generate(bd, root=tmp)
        for rel in OUTS:
            a, b = os.path.join(tmp, rel), os.path.join(GORE, rel)
            if not os.path.isfile(b):
                bad('fx: %s is missing (run gen_fx.py)' % rel)
                continue
            with open(a, 'rb') as fa, open(b, 'rb') as fb:
                if fa.read().replace(b'\r\n', b'\n') != fb.read().replace(b'\r\n', b'\n'):
                    bad('fx: %s is stale (regenerate with gen_fx.py)' % rel)
        ours, fresh = os.path.join(GORE, fx_cards.BAKE_DIR), os.path.join(tmp, fx_cards.BAKE_DIR)
        have = set(os.listdir(ours)) if os.path.isdir(ours) else set()
        want = set(os.listdir(fresh)) if os.path.isdir(fresh) else set()
        if have != want:
            bad('fx: %s differs from a fresh bake (%d missing, %d extra)' % (fx_cards.BAKE_DIR, len(want - have),
                                                                              len(have - want)))
        for fn in sorted(have & want):
            with open(os.path.join(ours, fn), 'rb') as fa, open(os.path.join(fresh, fn), 'rb') as fb:
                if fa.read() != fb.read():
                    bad('fx: baked frame %s is stale' % fn)
                    break
    except StopIteration:
        pass
    finally:
        shutil.rmtree(tmp, ignore_errors=True)
    # ---- phase 1
    zs = read(os.path.join(GORE, fx_cards.ZS_OUT)) or ''
    gz = read(os.path.join(GORE, 'zscript', 'rsqgo', 'cards.zs')) or ''
    goreks = {x.lower() for x in re.findall(r'^class\s+RSQGO_K_(\w+)', gz, re.M)}
    g = gen_fx.Graph(world, bd)
    li = gen_fx.gldefs(bd)
    named = re.findall(r'^class\s+RSQGO_K_(\w+)\s*:', zs, re.M)
    decor = {x.lower() for x in re.findall(r'^class\s+RSQGO_K_(\w+)\s*:\s*RSQFX_DecorCard', zs, re.M)}
    for n in named:
        k = n.lower()
        if k not in phase1 and k not in decor:
            bad('fx: %s is taken over by name but is not a phase 1 table class' % n)
        if k in decor and k not in phase2:
            bad('fx: %s is a decoration card but not a phase 2 table row owned by RSQ FX' % n)
        if k in goreks:
            bad('fx: %s is one of RSQ Gore\'s own cards too' % n)
        if gen_fx.light_shown(gen_fx.lights_of(world, g, k, li[1], li[0])):
            bad('fx: %s shows a frame with a GLDEFS light (a track would lose it)' % n)
    for n in re.findall(r'^\t\t// \d+ (\w+)$', zs, re.M):
        if gen_fx.light_shown(gen_fx.lights_of(world, g, n.lower(), li[1], li[0])):
            bad('fx: card %s shows a frame with a GLDEFS light (a track would lose it)' % n)
    tex = re.findall(r'AddTex\("([^"]+)"\)', zs)
    baked = {fn.split('.')[0].upper() for fn in os.listdir(os.path.join(GORE, fx_cards.BAKE_DIR))} \
        if os.path.isdir(os.path.join(GORE, fx_cards.BAKE_DIR)) else set()
    theirs = {n.split('/')[-1].split('.')[0].upper() for path, _ in packs for n in zipfile.ZipFile(path).namelist()
              if not n.endswith('/')}
    for n in tex:
        if n.upper() not in baked:
            bad('fx: AddTex("%s") has no baked frame' % n)
        if n.upper() in theirs:
            bad('fx: baked name %s is also a lump in BD' % n)
    if baked - {n.upper() for n in tex}:
        bad('fx: %d baked frames no track uses' % len(baked - {n.upper() for n in tex}))
    md = read(os.path.join(GORE, fx_cards.MODELDEF_OUT)) or ''
    marks = set(re.findall(r'^class\s+(RSQFX_Mark\w+)\s*:', zs, re.M))
    for m in re.findall(r'(?im)^\s*model\s+(\w+)\s*\{', md):
        if m not in marks:
            bad('fx: MODELDEF.fx names %s, which fx_cards.zs does not define' % m)
    for k in sorted(phase2 - decor):
        bad('fx: phase 2 row %s has no decoration card in fx_cards.zs' % k)
    note('fx: %d classes by name (%d decoration cards), %d textures, %d mark classes' % (len(named), len(decor), len(tex),
                                                                                    len(marks)))
    hooks = (('zscript/rsqgo/data.zs', 'BuildFx();'), ('zscript/rsqgo/data.zs', 'FxPost();'),
             ('zscript/rsqgo/manager.zs', 'FxAllows(c)'), ('zscript/rsqgo/manager.zs', 'FxTick();'),
             ('zscript/rsqgo/emit.zs', 'RunImpact(a, c);'), ('zscript.txt', '#include "zscript/rsqgo/fx.zs"'),
             ('zscript.txt', '#include "zscript/rsqgo/fx_cards.zs"'), ('zscript.txt', '#include "zscript/rsqgo/fx_decor.zs"'),
             ('zscript/rsqgo/fx.zs', 'FxDecorTick();'), ('build.sh', 'MODELDEF.fx'))
    for f, h in hooks:
        if h not in (read(os.path.join(GORE, f)) or ''):
            bad('fx: %s lacks %s' % (f, h))
    cv = read(os.path.join(GORE, 'CVARINFO.txt')) or ''
    menu = read(os.path.join(GORE, 'MENUDEF.txt')) or ''
    for name, (scope, typ, val) in REQUIRED.items():
        m = re.search(r'^\s*(server|user)\s+(?:noarchive\s+)?(\w+)\s+%s\s*=\s*([^;]+);' % name, cv, re.M)
        if not m:
            bad('fx: CVARINFO lacks %s' % name)
        elif (m.group(1), m.group(2), m.group(3).strip()) != (scope, typ, val):
            bad('fx: CVARINFO %s is %s %s = %s, want %s %s = %s' % ((name,) + m.groups() + (scope, typ, val)))
        if '"%s"' % name not in menu:
            bad('fx: MENUDEF has no row for %s' % name)


def main(argv):
    if len(argv) not in (2, 3, 4):
        print(__doc__.strip().split('\n\n')[1])
        return 2
    problems, notes = [], []
    check(tuple(argv[1:]), problems.append, notes.append)
    for n in notes:
        print('note: ' + n)
    for p in problems:
        print('PROBLEM: ' + p)
    print('fx_lint: %s (%d problem%s)' % ('FAIL' if problems else 'ok', len(problems), '' if len(problems) == 1 else 's'))
    return 1 if problems else 0


if __name__ == '__main__':
    sys.exit(main(sys.argv))
