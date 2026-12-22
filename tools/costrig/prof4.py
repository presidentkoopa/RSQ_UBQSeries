"""Structure lane, TEST ONLY. prof4.py <out dir> <pk3>... : timed copies of RSQ pk3s (prof_transform3's idea) with
 - right class names (comments and strings are blanked before the class is looked for; `extend class` counts)
 - every handler reported, not only the top 20 (OPTB_Prof prints all above 0.02 ms/s when optb_all is 1)
 - COUNT=Class.Func,... in the environment: calls a frame of those functions are counted ("OPTB COUNT")
 - self-time: a wrapped call's time is taken off the wrapped call that contains it."""
import re, sys, os, zipfile, json
UI = {'RenderOverlay','RenderUnderlay','UiTick','PostUiTick','ConsoleProcess','InterfaceProcess'}
PLAY = {'WorldTick','WorldThingSpawned','WorldThingDied','WorldThingDamaged','WorldThingDestroyed','WorldThingRevived','NetworkProcess',
 'WorldLinePreActivated','WorldLineActivated','WorldThingGround','PlayerEntered','PlayerSpawned','WorldHitscanFired','WorldHitscanPreFired',
 'WorldRailgunFired','WorldSectorDamaged','WorldLineDamaged','Tick','DoEffect'}
SIG = re.compile(r'override\s+((?:ui\s+|play\s+|clearscope\s+|virtual\s+)*)void\s+(' + '|'.join(sorted(UI|PLAY)) + r')\s*\(([^)]*)\)\s*\{', re.I)
CLS = re.compile(r'\bclass\s+(\w+)\b', re.I)
FN = re.compile(r'(?<=[\n;}{])[ \t]*((?:(?:static|private|protected|ui|play|clearscope|override|virtual|final|native|abstract)\s+)*)((?:[A-Za-z_]\w*(?:<[^>()]*>)?)(?:\s*,\s*[A-Za-z_]\w*(?:<[^>()]*>)?)*)\s+([A-Za-z_]\w*)\s*\(([^(){};]*(?:\([^()]*\)[^(){};]*)*)\)\s*\{', re.I)
SKIP = {'if','while','for','switch','return','else'}; subs={x.lower() for x in os.environ.get('SUB','').split(',') if x}
clsui = {}; playonly={x.lower() for x in os.environ.get('PLAYONLY','').split(',') if x}   # classes of data scope: only their play functions are timed
def blank(t):
    o=list(t); i=0; n=len(t)
    while i<n:
        c=t[i]
        if t.startswith('//',i):
            j=t.find('\n',i); j=n if j<0 else j
        elif t.startswith('/*',i):
            j=t.find('*/',i); j=n if j<0 else j+2
        elif c=='"' or c=="'":
            j=i+1
            while j<n and t[j]!=c and t[j]!='\n': j+=2 if t[j]=='\\' else 1
            j=min(n,j+1)
        else: i+=1; continue
        for k in range(i,j):
            if o[k] != '\n': o[k]=' '
        i=j
    return ''.join(o)
def bend(b,i):
    d=1
    for m in re.compile(r'[{}]').finditer(b,i):
        d += 1 if m.group()=='{' else -1
        if d==0: return m.start()
    raise ValueError('unbalanced')
DEF=re.compile(r'\s*=\s*(\([^()]*\)|[^,()]+(\([^()]*\))?)')   # a parameter's default, (0, 0, 0) too
def args(a): return ', '.join(p.strip().split()[-1] for p in DEF.sub('',a).split(',') if p.strip())
out=sys.argv[1]; os.makedirs(out,exist_ok=True); ids=[]; counts=[c for c in os.environ.get('COUNT','').split(',') if c]
for pk in sys.argv[2:]:
    name=os.path.basename(pk); zi=zipfile.ZipFile(pk); zo=zipfile.ZipFile(os.path.join(out,name),'w',zipfile.ZIP_STORED); n=0
    for it in zi.infolist():
        data=zi.read(it); l=it.filename.lower()
        if l.endswith(('.zs','.zsc')) or (os.path.basename(l).startswith('zscript') and l.endswith('.txt')):
            s=data.decode('latin-1'); b=blank(s); cl=[(m.start(),m.group(1)) for m in CLS.finditer(b)]
            for m in re.finditer(r'\bclass\s+(\w+)[^{;]*?\bui\b[^{;]*\{',b,re.I): clsui[m.group(1).lower()]='ui'
            def at(p):
                r='?'
                for q,c in cl:
                    if q<p: r=c
                    else: break
                return r
            ed=[]
            for m in SIG.finditer(b):
                e=bend(b,m.end()); q,fn=m.group(1),m.group(2); a=s[m.start(3):m.end(3)]
                pid=len(ids); ids.append(f"{name.replace('.pk3','').replace('_EXPERIMENTAL','')} {at(m.start())}.{fn}")
                ui=fn.lower() in {x.lower() for x in UI}
                k='U' if ui else 'P'
                w=(f"override {q}void {fn}({a}) {{ double optb_t0 = MSTimeF(); double optb_c0 = OPTB_Prof.{k}In(); {fn}__optb{pid}({args(a)}); OPTB_Prof.{k}({pid}, MSTimeF() - optb_t0, optb_c0); }}\n\t"
                   f"{'ui ' if ui else ''}void {fn}__optb{pid}({a})\n\t{{")
                ed.append((m.start(),m.end(),w)); n+=1
            if subs:
                for m in FN.finditer(b):
                    c=at(m.start())
                    if c.lower() not in subs: continue
                    q=m.group(1).lower(); fn=m.group(3)
                    if (c.lower() in playonly or c.lower().endswith('service')) and 'play' not in q.split() and 'override' not in q.split(): continue
                    if any(x in q.split() for x in ('clearscope','virtual','native','abstract')) or ('override' in q.split() and fn.lower()!='getint') or fn.lower() in SKIP: continue   # a service's answers (GetInt) count
                    if any(a0<=m.start()<b0 for a0,b0,_ in ed): continue
                    ui=' ui' in ' '+q; a=s[m.start(4):m.end(4)]
                    if 'ui' in clsui.get(c.lower(),''): ui=True
                    rets=[r.strip() for r in m.group(2).split(',')]; void=rets==['void']; k='U' if ui else 'P'
                    pid=len(ids); ids.append(f"  sub {c}.{fn}")
                    vs=[f'optb_r{i}' for i in range(len(rets))]; decl=' '.join(f'{r} {v};' for r,v in zip(rets,vs)) if not void else ''
                    call=f'{fn}__optb{pid}({args(a)})'
                    if not void: call=(f'[{", ".join(vs)}] = ' if len(vs)>1 else f'{vs[0]} = ')+call
                    head=s[m.start():m.end()]
                    new=re.sub(r'\b'+fn+r'(\s*\()',lambda x: f'{fn}__optb{pid}'+x.group(1),head,count=1); new=re.sub(r'\boverride\s+','play ',new[:new.index('(')])+DEF.sub('',new[new.index('('):])
                    w=f'{head} {decl} double optb_t0 = MSTimeF(); double optb_c0 = OPTB_Prof.{k}In(); {call}; OPTB_Prof.{k}({pid}, MSTimeF() - optb_t0, optb_c0); '+('' if void else 'return '+', '.join(vs)+';')+' }\n'+new
                    ed.append((m.start(),m.end(),w)); n+=1
            for ci,c in enumerate(counts):
                cn,fn=c.split('.')
                for m in re.finditer(r'\b'+fn+r'\s*\([^;{}]*\)\s*(?:const\s*)?\{',b):
                    if at(m.start())==cn and not re.match(r'\s*(if|while|for)\b',b[b.rfind('\n',0,m.start())+1:m.start()]): ed.append((m.end(),m.end(),f' OPTB_Prof.Hit({ci}); '))
            for st,en,w in sorted(ed,reverse=True): s=s[:st]+w+s[en:]
            if ed: data=s.encode('latin-1')
        zo.writestr(it.filename,data)
    zo.close(); print(name,n)
json.dump(ids,open(os.path.join(out,'ids.json'),'w'))
N=max(1,len(ids))
zs='''class OPTB_Prof : StaticEventHandler
{
	ui double uMs[%d]; ui int uN[%d]; ui int uAt, uFrames; ui double uSub; double pMs[%d]; int pN[%d]; double pSub; ui int cN[16]; int lastT;
	static ui double UIn() { let h = OPTB_Prof(StaticEventHandler.Find("OPTB_Prof")); if (!h) return 0; double o = h.uSub; h.uSub = 0; return o; }
	static ui void U(int id, double ms, double o) { let h = OPTB_Prof(StaticEventHandler.Find("OPTB_Prof")); if (!h) return; h.uMs[id] += ms - h.uSub; h.uN[id]++; h.uSub = o + ms; }
	static double PIn() { let h = OPTB_Prof(StaticEventHandler.Find("OPTB_Prof")); if (!h) return 0; double o = h.pSub; h.pSub = 0; return o; }
	static void P(int id, double ms, double o) { let h = OPTB_Prof(StaticEventHandler.Find("OPTB_Prof")); if (!h) return; h.pMs[id] += ms - h.pSub; h.pN[id]++; h.pSub = o + ms; }
	static ui void Hit(int i) { let h = OPTB_Prof(StaticEventHandler.Find("OPTB_Prof")); if (h) h.cN[i]++; }
	override void RenderOverlay(RenderEvent e)
	{
		uSub = 0; uFrames++;
		int now = MSTime(); if (!uAt) { uAt = now; return; } if (now - uAt < 2000) return;
		double tot = 0; for (int i = 0; i < %d; i++) tot += uMs[i];
		Console.Printf("OPTB PROF UI t%%d total %%.4f ms/frame over %%d frames", level.maptime, tot / uFrames, uFrames);
		for (int i = 0; i < %d; i++) { if (uMs[i] / uFrames >= 0.0005) Console.Printf("OPTB U %%d %%.4f %%.1f", i, uMs[i] / uFrames, double(uN[i]) / uFrames); uMs[i] = 0; uN[i] = 0; }
		for (int i = 0; i < 16; i++) { if (cN[i]) Console.Printf("OPTB COUNT %%d %%.2f a frame", i, double(cN[i]) / uFrames); cN[i] = 0; }
		uAt = now; uFrames = 0;
	}
	override void WorldTick()
	{
		pSub = 0;
		if (level.maptime %% 70 != 0 || !level.maptime) return;
		double tot = 0; for (int i = 0; i < %d; i++) tot += pMs[i];
		Console.Printf("OPTB PROF PLAY t%%d total %%.4f ms/tic", level.maptime, tot / 70);
		for (int i = 0; i < %d; i++) { if (pMs[i] / 70 >= 0.0005) Console.Printf("OPTB P %%d %%.4f %%.1f", i, pMs[i] / 70, pN[i] / 70.0); pMs[i] = 0; pN[i] = 0; }
	}
}
''' % ((N,)*8)
z=zipfile.ZipFile(os.path.join(out,'OPTB_Prof.pk3'),'w'); z.writestr('zscript.txt','version "4.14"\n#include "zscript/optb_prof.zs"\n'); z.writestr('zscript/optb_prof.zs',zs)
z.writestr('MAPINFO.txt','GameInfo { AddEventHandlers = "OPTB_Prof" }\n'); z.close(); print('ids',len(ids))
