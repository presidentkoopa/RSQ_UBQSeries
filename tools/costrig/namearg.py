# String x -> Name x in functions that only hand x on to a kept-settings lookup
import re,sys,os
sys.path.insert(0,'/home/claude/rig/tools'); src=open('/home/claude/rig/tools/prof4.py').read(); ns={}
exec(src[:src.index('out=sys.argv[1]')],ns); blank,bend=ns['blank'],ns['bend']
FN=re.compile(r'\b([A-Za-z_]\w*)\s*\(([^(){};]*)\)\s*(?:const\s*)?\{')
tot=0
for d,_,fs in os.walk('.'):
    if any(x in d for x in ('.git','/tools','weaponsets','/lab','TestRig','/WADs')): continue
    for f in fs:
        if not f.endswith(('.zs','.txt','.zsc')) : continue
        p=os.path.join(d,f); raw=open(p,'rb').read()
        if b'CvKeep' not in raw or f=='cvkeep.zs': continue
        s=raw.decode('utf-8','surrogateescape'); b=blank(s); ed=[]
        for m in FN.finditer(b):
            for a in re.finditer(r'\b(String|string)\s+([A-Za-z_]\w*)',m.group(2)):
                x=a.group(2); body=b[m.end():bend(b,m.end())]
                uses=len(re.findall(r'\b'+x+r'\b',body,re.I)); ok=len(re.findall(r'(?:\w+_CvKeep\.(?:Get|Find)|CVar\.(?:GetCVar|FindCVar))\(\s*'+x+r'\s*[,)]',body,re.I))
                if uses and uses==ok:
                    st=m.start(2)+a.start(1); ed.append((st,st+6)); print(p, m.group(1), x)
                elif ok: print('  SKIP',p,m.group(1),x,uses,ok)
        for st,en in reversed(ed): s=s[:st]+'Name'+s[en:]
        if ed: open(p,'wb').write(s.encode('utf-8','surrogateescape')); tot+=len(ed)
print(tot)
