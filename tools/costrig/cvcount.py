# TEST ONLY: cvcount.py <out> <pk3>...: every CVar.GetCVar / FindCVar and *_CvKeep.Get/Find / ServiceIterator.Find call site counted, printed every 210 tics
import re,sys,os,zipfile,json
src=open('/home/claude/rig/tools/prof4.py').read(); ns={}; exec(src[:src.index('out=sys.argv[1]')],ns); blank=ns['blank']; CLS=ns['CLS']
out=sys.argv[1]; os.makedirs(out,exist_ok=True); ids=[]
R=re.compile(r'\b(CVar\.GetCVar|CVar\.FindCVar|\w+_CvKeep\.(?:Get|Find)|ServiceIterator\.Find|EventHandler\.Find|StaticEventHandler\.Find)\s*\(',re.I)
for pk in sys.argv[2:]:
    n=os.path.basename(pk); zi=zipfile.ZipFile(pk); zo=zipfile.ZipFile(os.path.join(out,n),'w')
    for it in zi.infolist():
        d=zi.read(it); l=it.filename.lower()
        if (l.endswith(('.zs','.zsc')) or (os.path.basename(l).startswith('zscript') and l.endswith('.txt'))):
            s=d.decode('latin-1'); b=blank(s); cl=[(m.start(),m.group(1)) for m in CLS.finditer(b)]; ed=[]
            for m in R.finditer(b):
                j=m.end(); dep=1
                while dep: dep+= {'(':1,')':-1}.get(b[j],0); j+=1
                a=s[m.end():j-1]
                pre=b[max(0,m.start()-200):m.start()]
                if not re.search(r'[;{=(,?:&|!]\s*$|return\s*$',pre): continue
                parts=[];q=0;st=0
                bb=b[m.end():j-1]
                for i,ch in enumerate(bb):
                    if ch in '([': q+=1
                    elif ch in ')]': q-=1
                    elif ch==',' and not q: parts.append(a[st:i]); st=i+1
                parts.append(a[st:])
                c='?'
                for p,x in cl:
                    if p<m.start(): c=x
                i=len(ids); ids.append(f'{n[4:-4]} {c}:{s.count(chr(10),0,m.start())+1} {m.group(1).split(".")[0][-6:]}.{m.group(1).split(".")[1]} {a[:50]}')
                # count through an int added inside the last argument is unsafe; use the first argument via a clearscope helper that returns its Name
                f=parts[0].strip()
                if 'EventHandler' in m.group(1): continue
                k='S' if 'Service' in m.group(1) else 'N'
                ed.append((m.end(),m.end()+len(parts[0]),f'SLCnt.{k}({i}, {f})'))
            for st,en,w in reversed(ed): s=s[:st]+w+s[en:]
            d=s.encode('latin-1')
        zo.writestr(it.filename,d)
    zo.close()
json.dump(ids,open(os.path.join(out,'ids.json'),'w')); N=len(ids)
z=zipfile.ZipFile(os.path.join(out,'SLCnt.pk3'),'w'); z.writestr('zscript.txt','version "4.14"\n#include "zscript/slcnt.zs"\n'); z.writestr('MAPINFO.txt','GameInfo { AddEventHandlers = "SLCntH" }')
z.writestr('zscript/slcnt.zs','''class SLCnt : Service { int c[%d]; static clearscope Name N(int i, Name n) { let k = SLCnt(Service.Find("SLCnt")); if (k) k.c[i]++; return n; } static clearscope String S(int i, String n) { let k = SLCnt(Service.Find("SLCnt")); if (k) k.c[i]++; return n; } }
class SLCntH : StaticEventHandler { override void WorldTick() { if (level.maptime %% 210) return; let k = SLCnt(Service.Find("SLCnt")); for (int i = 0; i < %d; i++) { if (k.c[i] >= 210 && level.maptime) Console.Printf("SLCNT %%d %%d %%.1f", level.maptime, i, k.c[i] / 210.0); k.c[i] = 0; } } }'''%(N,N)); z.close(); print(N)
