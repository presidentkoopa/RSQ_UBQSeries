import re,zipfile,sys
src,out=sys.argv[1:3]
o=open('/tmp/bossbar_old.zs').read(); i=o.index("	const BB_GROW"); b=o[i:o.rindex('}')]
b=re.sub(r'\bstatic clearscope int ChampRGB\(int i\).*?\n	\}\n','',b,flags=re.S)
b=re.sub(r'\bBB_',r'OB_',b); b=re.sub(r'\bbb([A-Z])',r'ob\1',b); b=re.sub(r'\bBB([A-Z]\w*)',r'OB\1',b); b=re.sub(r'\bB([XY])\(',r'O\1(',b)
b=b.replace('GUARD_SHAKE','OGUARD_SHAKE').replace('TB_STEP','OTB_STEP').replace('ChampIconOf','OChampIconOf').replace('ChampColour','OChampColour').replace('DrawBossBar','ODrawBossBar')
tr=open('/tmp/traits_old.zs').read(); i=tr.index("	ui void BBTrait("); j=tr.index("\n// ====",i); w=tr[i:j].rstrip()[:-1]
w=re.sub(r'\bBB([A-Z]\w*)',r'OB\1',w); w=re.sub(r'\bB([XY])\(',r'O\1(',w); w=re.sub(r'\bbb([A-Z])',r'ob\1',w)
z=zipfile.ZipFile(src); O=zipfile.ZipFile(out,'w',zipfile.ZIP_DEFLATED)
for n in z.namelist():
    d=z.read(n)
    if n=='zscript/rsqmb/bossbar.zs': d=d+b'\nextend class RSQMB_Handler\n{\n'+(b+w).encode('latin-1','ignore')+b'\n}\n'
    if n=='zscript/rsqmb/hud.zs':
        s=d.decode('latin-1'); s=s.replace("if (StackShown()) { DrawBossBar(e); return; }","if (StackShown()) { if (rsqmb_tw == 1) ODrawBossBar(e); else if (rsqmb_tw == 0) DrawBossBar(e); else { double a = MSTimeF(); ODrawBossBar(e); double q = MSTimeF(); DrawBossBar(e); twA += q - a; twB += MSTimeF() - q; if (++twN % 100 == 0) Console.Printf(\"TWB %d frames: old %.3f new %.3f ms\", twN, twA / twN, twB / twN); } return; }",1); assert 'rsqmb_tw' in s
        s=s.replace("	override void RenderOverlay(RenderEvent e)\n","	ui transient double twA, twB; ui transient int twN;\n	override void RenderOverlay(RenderEvent e)\n",1); d=s.encode('latin-1')
    if n=='CVARINFO.txt': d+=b'\nserver int rsqmb_tw = 0;\n'
    O.writestr(n,d)
O.close()
