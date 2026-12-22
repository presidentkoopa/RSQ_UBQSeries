# mkprobe.py <mode 0 sizes, 1 materials, 2 cluster> <mat bits 0/1> <out>
import sys,subprocess,os,re
mode,mat,out=sys.argv[1:4]; s=open('/tmp/mk/zscript.txt').read()
s=re.sub(r'if \(l\.backsector \|\| !l\.frontsector\) continue;','if (i != 810) continue;',s)
i=s.index('		for (int r = 0; r < 4; r++)'); j=s.index('	}\n}',i)
P='h.AddMark((m.x + d.x * x + n.x * 0.5, m.y + d.y * x + n.y * 0.5, z), %s, %s);'
def matset(e): return ' { int q = h.mkCol.Size() - 1; h.mkCol[q] = h.mkCol[q] | ((%s) << 9); }'%e if mat=='1' else ''
if mode=='0': b='		for (int r = 0; r < 4; r++) for (int c = 0; c < 6; c++) { double x = (c - 2.5) * 18 + frandom[mk](-4, 4), z = fz + 16 + r * 17 + frandom[mk](-3, 3); '+P%('1','r')+' }\n'
elif mode=='1': b='		for (int r = 0; r < 4; r++) for (int c = 0; c < 6; c++) { double x = (c - 2.5) * 18 + frandom[mk](-3, 3), z = fz + 16 + r * 17 + frandom[mk](-3, 3); int mt = c < 2 ? 0 : c == 2 ? 1 : c == 3 ? 2 : 3; '+P%('c == 5 ? 2 : 1','r')+matset('mt')+' }\n'
else: b='		for (int r = 0; r < 34; r++) { double a = frandom[mk](0, 360), q = frandom[mk](0, 1); q = q * q * 26; double x = cos(a) * q - 18, z = fz + 44 + sin(a) * q; '+P%('1','1')+' }\n		for (int r = 0; r < 9; r++) { double a = frandom[mk](0, 360), q = frandom[mk](2, 13); double x = cos(a) * q + 32, z = fz + 44 + sin(a) * q; '+P%('1','random[mk](1, 2)')+' }\n'
s=s[:i]+b+s[j:]; d='/tmp/mkp'; subprocess.call('rm -rf %s; mkdir %s'%(d,d),shell=True); open(d+'/zscript.txt','w').write(s); open(d+'/mapinfo.txt','w').write('GameInfo { AddEventHandlers = "MKSee" }\n')
subprocess.check_call('cd %s && rm -f %s && zip -q %s *'%(d,out,out),shell=True)
