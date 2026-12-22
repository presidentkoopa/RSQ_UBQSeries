# bymod.py <samples> <packs dir...> : script time by the pack whose class was called by the engine (interpreter time x0.2)
import re,sys,os,collections,zipfile,glob
src=open('/home/claude/rig/tools/vsamp.py').read().split("leaf=collections")[0]; f0=sys.argv[1]; dirs=sys.argv[2:]; sys.argv=['x',f0,'/home/claude/rig/r/qzdoom']; exec(src)
own={}
for d in dirs:
    for p in sorted(glob.glob(d+'/*.pk3')+glob.glob(d+'/*.zip')):
        z=zipfile.ZipFile(p)
        for n in z.namelist():
            l=n.lower()
            if l.endswith(('.zs','.zsc','.dec','.txt')) or 'zscript' in l.split('/')[-1] or 'decorate' in l.split('/')[-1]:
                for m in re.finditer(rb'(?im)^\s*(?:class|actor)\s+"?([A-Za-z_]\w*)',z.read(n)): own.setdefault(m[1].decode().lower(),os.path.basename(p))
C=collections.defaultdict(lambda:[0,0]); tot=0
for ns,v in R:
    w=0.2 if isvm(ns[0]) else 1; tot+=w
    if v:
        o=own.get(v[-1].split('.')[0].lower(),'engine / Doom'); disp='D_Display' in ns; C[o][disp]+=w
print('of all play time (engine and pictures too), by mod: game steps | drawing')
for k,(a,b) in sorted(C.items(),key=lambda x:-sum(x[1]))[:40]: print('%-44s %5.2f%% | %5.2f%%'%(k,100*a/tot,100*b/tot))
