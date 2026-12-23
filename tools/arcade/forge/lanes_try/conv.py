import re
import os,sys; B=os.path.join(os.path.dirname(os.path.abspath(__file__)),'../../../../ArcadeSystems/zscript/rsqas/'); OUT=sys.argv[1]
src=open(B+'bowling.zs').read()+'\n'+open(B+'skiball.zs').read()
src=re.sub(r'//[^\n]*','',src)
strs=[]
def st(m): strs.append(m[0]); return '\x01%d\x01'%(len(strs)-1)
src=re.sub(r'"(?:[^"\\]|\\.)*"',st,src)
src=re.sub(r'class (RSQAS_\w+) : RSQAS_Prop \{(?: Default \{[^}]*\} )?\}','',src)
i=src.index('void Dress('); j=src.index('{',i); d=0;k=j
while True:
    d+=(src[k]=='{')-(src[k]=='}'); k+=1
    if d==0: break
src=src[:j]+'{}'+src[k:]
names=set(re.findall(r'class (RSQAS_\w+)',src))|{'Actor','RSQAS_HockeyBuzz','RSQAS_Puppet','RSQAS_Person','RSQAS_ToyHands','RSQAS_Toys','RSQAS_Cast','PlayerPawn','RSQAS_HockeyToy','RSQAS_Page','State'}
src=re.sub(r'class (RSQAS_\w+)(?: : (RSQAS_\w+))?(?: play)?\s*\{',lambda m:'struct %s%s {'%(m[1],' : '+m[2] if m[2] else ''),src)
src=re.sub(r'\bconst (\w+) = ',r'static constexpr double \1 = ',src).replace('override ','')
out='';d=0
for c in src:
    if c=='{': d+=1
    out+=c
    if c=='}':
        d-=1
        if d==0: out+=';'
src=out
src=re.sub(r'new\(\x01(\d+)\x01\)',lambda m:'new '+strs[int(m[1])].strip('"')+'()',src)
for n in names:
    src=re.sub(r'\b%s\((?=[a-z])'%n,'dynamic_cast<%s*>('%n,src)
    src=re.sub(r'(?<!new )(?<!struct )(?<!: )(?<!<)\b%s (?=\w)'%n,n+'* ',src)
    src=re.sub(r'<%s>'%n,'<%s*>'%n,src); src=re.sub(r'\b%s\.'%n,n+'::',src)
src=src.replace('Vector3, double LetGo','std::tuple<Vector3,double> LetGo').replace('int, int, bool Now','std::tuple<int,int,bool> Now')
src=re.sub(r'\[(f, k, full|g, m, full|v, turned)\] = ',r'std::tie(\1) = ',src)
def split(e):
    dd=0;p=['']
    for c in e:
        dd+=(c in '([')-(c in ')]')
        if c==',' and dd==0: p.append('')
        else: p[-1]+=c
    return p
src=re.sub(r'return ([^;]+);',lambda m:'return std::make_tuple(%s);'%m[1] if len(split(m[1]))>1 else m[0],src)
src=re.sub(r'\blet ','auto ',src).replace(' cross ',' % ').replace(' dot ',' * ').replace(' .. ','+')
def tup(s):
    stack=[];res=[]
    for i,c in enumerate(s):
        if c=='(':
            w=re.search(r'([\w\x01>\])]+)\s*$',s[max(0,i-50):i]); w=w[1] if w else ''
            stack.append([len(res),bool(w) and w!='return',0]); res.append('(')
        elif c==')':
            p,call,n=stack.pop(); res.append(')')
            if n and not call: res[p]='V%d('%(n+1)
        else:
            if c==',' and stack: stack[-1][2]+=1
            res.append(c)
    return ''.join(res)
src=tup(src)
src=re.sub(r'(?<=[A-Za-z_\]\)])\.(?=[A-Za-z_])','->',src); src=re.sub(r'(?<=[A-Za-z]\d)\.(?=[A-Za-z_])','->',src)
src=re.sub(r'\x01(\d+)\x01',lambda m:'S(%s)'%strs[int(m[1])],src)
src=src.replace('frandom[rsqastoy]','frandom').replace('Random[rsqastoy]','Random').replace('String->Format','Format').replace('Actor::DeltaAngle','DeltaAngle').replace('Actor::Spawn','Actor::Spawn')
src=re.sub(r'dynamic_cast<RSQAS_Toys\*>\(EventHandler->Find\(S\("RSQAS_Toys"\)\)\)','TOYS',src)
src=re.sub(r'RSQAS_Toys\(EventHandler->Find\(S\("RSQAS_Toys"\)\)\)','TOYS',src)
src=re.sub(r'enum (\w+) (\{[^}]*\})',r'enum \1 \2;',src).replace('Super->Lay','Super::Lay').replace('Super->Wipe','Super::Wipe')
src=re.sub(r'struct (RSQAS_BowlToy|RSQAS_SkiToy) : RSQAS_RollToy \{',r'struct \1 : RSQAS_RollToy { typedef RSQAS_RollToy Super;',src); src=src.replace('struct RSQAS_RollToy : RSQAS_Toy {','struct RSQAS_RollToy : RSQAS_Toy { typedef RSQAS_Toy Super;')
src=src.replace('h->mo->pos->xy','xy(h->mo->pos)').replace('mo->pos->xy','xy(mo->pos)')
src=re.sub(r'(\b(?:%s)\*) ((?:\w+(?:\[\w+\])?, )+\w+(?:\[\w+\])?);'%'|'.join(names),lambda m:m[1]+' '+m[2].replace(', ',', *')+';',src)
src=src.replace('RSQAS_HockeyBuzz(Actor::Spawn','(RSQAS_HockeyBuzz*)(Actor::Spawn').replace('null','nullptr')
open(os.path.join(OUT,'game.h'),'w').write(src)
