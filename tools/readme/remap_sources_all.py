#!/usr/bin/env python3
"""Move every mod's docs/README_SOURCES.md line numbers along with the code changes of 2026-12-22 17:12 to now.

    python3 tools/readme/remap_sources_all.py [--dry]        (from the repo root; takes about four minutes)

It reads each document's own short names (`C` is `zscript/...`) and takes each cited file from commit d4fb01e18, or,
for the Wheel's and the Saber's split scripts, from the commit of the split. A cited line that was changed or deleted
since is marked `(!)`: read it again by hand.
WHAT IT DOES NOT DO: it does not make an old document right. Several documents were already behind their code before
2026-12-22 (RSQ SlowMo's numbers are those of commit 1a846b85c of 2026-11-27); this only keeps every cite on the code
line it pointed at on 12-22. Other sessions' mods (Avatar, TacticalRig, ArcadeSystems, Companion, Gadgets, the weapon
sets) are left alone.
"""
import difflib, os, re, subprocess, sys, glob
ROOT=os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))); os.chdir(ROOT)
SKIP={'Avatar','TacticalRig','ArcadeSystems','Companion','Gadgets','weaponsets','GlowInTheDark'}
SPLIT={'Wheel/zscript/wheel/zscript.zs':'0e2189154','QuestSaber/zscript.txt':'0e1881693'}
def at(ref,path): return subprocess.run(['git','cat-file','-e','%s:%s'%(ref,path)],capture_output=True).returncode==0
def ref_for(path):
    # a file's numbers were last right at d4fb01e18 (before the night of 12-22), except the two scripts that were split
    # and the files the split made: their cites were moved to the split's own commit.
    if path in SPLIT: return SPLIT[path]
    if at('d4fb01e18',path): return 'd4fb01e18'
    if path.startswith('Wheel/'): return '0e2189154'
    if path.startswith('QuestSaber/'): return '0e1881693'
    return 'd4fb01e18'
maps={}
def mapping(path):
    if path in maps: return maps[path]
    m=None
    old=subprocess.run(['git','show','%s:%s'%(ref_for(path),path)],capture_output=True,text=True,errors='replace')
    if old.returncode==0:
        a=old.stdout.splitlines(); b=open(path,encoding='utf-8',errors='replace').read().splitlines()
        if a==b: m='same'
        else:
            m={}
            for op,i1,i2,j1,j2 in difflib.SequenceMatcher(None,a,b,autojunk=False).get_opcodes():
                for k in range(i2-i1): m[i1+k+1]=(j1+k+1) if op=='equal' else None
    maps[path]=m; return m
dry='--dry' in sys.argv
for src in sorted(glob.glob('*/docs/README_SOURCES.md')):
    mod=src.split('/')[0]
    if mod in SKIP: continue
    text=open(src,encoding='utf-8').read(); moved=0; gone=[]; unres={}
    names={}
    head=' '.join(text.split('\n## ')[0].split())
    alias={}
    for mo in re.finditer(r'`([A-Z][A-Z0-9]{0,3})`(?:\s+is)?(?:\s+and)?,?\s+`?([\w./]+\.\w+|[A-Z]{6,})`?',head):
        alias.setdefault(mo.group(1),mo.group(2).rstrip('.'))
    def resolve(name):
        if name in names: return names[name]
        r=None
        name0=name; name=alias.get(name,name)
        for c in (os.path.join(mod,name), os.path.join(mod,'pk3',name), name, os.path.normpath(os.path.join(mod,name)), os.path.normpath(os.path.join(mod,'docs',name))):
            if os.path.isfile(c) and not c.startswith('..'): r=c; break
        if r is None:
            # a bare file name: unique file of that name inside the mod
            hits=[p for p in glob.glob(mod+'/**/'+os.path.basename(name),recursive=True) if p.endswith(name)]
            if len(hits)==1: r=hits[0]
        names[name0]=r; return r
    def rep(mo):
        global moved
        name,a,b=mo.group(1),int(mo.group(2)),mo.group(3)
        path=resolve(name)
        if path is None: unres[name]=unres.get(name,0)+1; return mo.group(0)
        if path.split('/')[0] in SKIP: return mo.group(0)
        m=mapping(path)
        if m is None or m=='same': return mo.group(0)
        na=m.get(a); nb=m.get(int(b[1:])) if b else None
        if na is None or (b and nb is None): gone.append(mo.group(0)); return mo.group(0)+'(!)'
        if na!=a or (b and nb!=int(b[1:])): moved+=1
        return '%s:%d%s'%(name,na,('-%d'%nb) if b else '')
    out=re.sub(r'(?<![\w/.])([\w./]+):(\d+)(-\d+)?(?!\(!\))',rep,text)
    if not dry and out!=text: open(src,'w',encoding='utf-8',newline='\n').write(out)
    print('%-20s moved %4d  need a look %3d  unresolved names %s'%(mod,moved,len(gone),dict(list(unres.items())[:6])))
    if gone: print('     ',', '.join(gone[:12]))
