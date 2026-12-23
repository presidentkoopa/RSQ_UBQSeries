import re,sys,glob,os
root=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','zscript','rsscore')
MK=None
def classes(src):
    # yields (name, start, end) for each top-level class
    out=[]
    for m in re.finditer(r'^class\s+(\w+)[^\n{]*\n?\{', src, re.M):
        i=m.end(); depth=1
        while depth and i<len(src):
            c=src[i]
            if c=='{': depth+=1
            elif c=='}': depth-=1
            i+=1
        out.append((m.group(1), m.start(), i))
    return out
def strip_comments(t):
    return re.sub(r'//[^\n]*','',t)
def evaluate_body(cls):
    m=re.search(r'override double Evaluate\(RS_ScoreEvent ev\)\s*\{', cls)
    if not m: return None
    i=m.end(); depth=1
    while depth:
        c=cls[i]
        if c=='{': depth+=1
        elif c=='}': depth-=1
        i+=1
    return cls[m.end():i-1], m.start(), i
def gate(body):
    b=strip_comments(body).strip()
    b=re.sub(r'\s+',' ',b)
    # F1
    m=re.match(r'return RS_Rows\.Tool\(ev\) == "([^"]+)" \? [^:]+ : 0\.0;$', b)
    if m: return ('tool', m.group(1))
    m=re.match(r'if \(RS_Rows\.Tool\(ev\) != "([^"]+)"\) return 0\.0;', b)
    if m: return ('tool', m.group(1))
    m=re.match(r'return \(?RS_Rows\.Tool\(ev\) == "([^"]+)" && ', b)
    if m and b.rstrip().endswith(': 0.0;') and '||' not in b: return ('tool', m.group(1))
    # GloveKill leftmost
    if re.match(r'if \(!RS_Rows\.GloveKill\(ev\)( \|\| [^;]*)?\) return 0\.0;', b): return ('kind', ['MK_FIST'])
    if re.match(r'return \(RS_Rows\.GloveKill\(ev\) && [^|]*\) \? [^:]+ : 0\.0;$', b): return ('kind', ['MK_FIST'])
    # Kind == leftmost
    m=re.match(r'return \(?RS_Melee\.Kind\(ev\) == RS_Melee\.(MK_\w+)( && [^|?]*)?\)? \? [^:]+ : 0\.0;$', b)
    if m: return ('kind', [m.group(1)])
    m=re.match(r'if \(RS_Melee\.Kind\(ev\) != RS_Melee\.(MK_\w+)( \|\| [^;]*)?\) return 0\.0;', b)
    if m: return ('kind', [m.group(1)])
    if re.match(r'if \(!RS_Rows\.MeleeKind\(ev\)( \|\| [^;]*)?\) return 0\.0;', b): return ('meleekind', None)
    m=re.match(r'int k = RS_Melee\.Kind\(ev\); if \(((?:k != RS_Melee\.MK_\w+(?: && )?)+)\) return 0\.0;', b)
    if m: return ('kind', re.findall(r'MK_\w+', m.group(1)))
    # ---- second tier: a prefix of the record's own plain facts, then the tool (KillTool is read afresh if the ledger moved)
    PF=r'(?:!ev\.killer|ev\.ringOut|!ev\.victim|ev\.killerNum < 0)'
    m=re.match(r'if \((?:'+PF+r' \|\| )*(?:RS_Rows\.Tool|RS_Melee\.KillTool)\(ev\) != "([^"]+)"( \|\| [^;]*)?\) return 0\.0;', b)
    if m: return ('tool', m.group(1))
    m=re.match(r'return \(?(?:ev\.killer && )?(?:RS_Rows\.Tool|RS_Melee\.KillTool)\(ev\) == "([^"]+)"\)? \? [^:]+ : 0\.0;$', b)
    if m: return ('tool', m.group(1))
    # a prefix of "no killer" / "ring out" only, then the kind (with either, the kind is NONE from its first line: melee.zs KindOf)
    m=re.match(r'let k = ev\.killer; if \(!k \|\| RS_Melee\.Kind\(ev\) != RS_Melee\.(MK_\w+)\) return 0\.0;', b)
    if m: return ('kind', [m.group(1)])
    # the kind first, then a list of kinds that do not pay
    m=re.match(r'int (k|kind) = RS_Melee\.Kind\(ev\); if \(((?:\1 == RS_Melee\.MK_\w+(?: \|\| )?)+)\) return 0\.0;', b)
    if m: return ('notkind', re.findall(r'MK_\w+', m.group(2)))
    m=re.match(r'int k = RS_Melee\.Kind\(ev\); if \(k == RS_Melee\.(MK_\w+)\) return \w+; if \(k == RS_Melee\.(MK_\w+)\) return \w+; return 0\.0;$', b)
    if m: return ('kind', [m.group(1), m.group(2)])
    # one plain fact of the record
    m=re.match(r'return ev\.(turncoat|monsterOnMonster|selfInflicted|telefragged|ringOut) \? MULT : 0\.0;$', b)
    if m: return ('flag', m.group(1))
    if b=='return 0.0;': return ('never', None)
    return None
if __name__=='__main__':
    tot=0; g=0
    for f in sorted(glob.glob(root+'/*.zs')):
        src=open(f).read()
        for name,a,e in classes(src):
            cls=src[a:e]
            r=evaluate_body(cls)
            if not r: continue
            tot+=1
            gt=gate(r[0])
            if gt: g+=1
            if len(sys.argv)>1 and sys.argv[1]=='list':
                b=re.sub(r'\s+',' ',strip_comments(r[0]).strip())
                print(('%-10s'%os.path.basename(f)), ('%-28s'%name), (str(gt) if gt else '--'), '|', b[:150])
    print('bonuses',tot,'gated',g)
