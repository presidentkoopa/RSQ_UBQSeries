#!/usr/bin/env python3
# count.py <pack folder> <out pk3> : the world's program with every texture read counted, by function; the picture shows the counts (pixel column mod 32 = which function)
import sys,re,os,shutil,subprocess
src,out=sys.argv[1:3]; t='/tmp/cntpack'; shutil.rmtree(t,ignore_errors=True); shutil.copytree(src,t)
F=['NE_Setup','RF_BlendGlow','RF_Blackout','RF_Marks','RF_Halo','RF_Glow','RF_Room','RF_Field','RF_Sky','RF_Moving','RF_Torch','RF_Rings','RF_Relief','RF_Wet','RF_Dark','RF_Upright','RF_Ledge','RF_FlatEdge','RF_PostLight','RF_Dust','RF_Smoke','RF_Haze','RF_FlatCol','RF_WallEnds','RF_Opening','RF_Neon','RF_LedgeAt']
f=t+'/shaders/rsqne/world.fp'; s=open(f,encoding='latin-1').read(); h,b=s.split('\n',1)
for i,n in enumerate(F):
    m=re.search(r'^(void|float|bool|vec3|vec4) %s\(([^)]*)\)\n\{'%n,b,re.M)
    ty,ar=m[1],m[2]; names=[a.split()[-1] for a in ar.split(',') if a.strip()]
    fwd='%s %s(%s);\n'%(ty,n,ar)
    b=b[:m.start()]+fwd+'%s X_%s(%s)\n{'%(ty,n,ar)+b[m.end():]
    e=b.index('\n}\n',m.start()+len(fwd))+3
    call='X_%s(%s)'%(n,', '.join(names))
    b=b[:e]+'%s %s(%s) { int c0 = TFn; %s TFc[%d] += TFn - c0; %s}\n'%(ty,n,ar,(call+';') if ty=='void' else '%s r = %s;'%(ty,call),i,'' if ty=='void' else 'return r; ')+b[e:]
pre='''int TFn = 0; int TFc[32] = int[32](0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0);
vec4 TFa(sampler2D s, ivec2 p, int l) { TFn++; return texelFetch(s, p, l); }
vec4 TFb(sampler2D s, vec2 p, float l) { TFn++; return textureLod(s, p, l); }
#define texelFetch TFa
#define textureLod TFb
'''
j=b.index('// 0 wall, 1 wall'); j=b.index('\n',j)+1
b=b[:j]+pre+b[j:]
b=b.replace('void SetupMaterial(inout Material material)','void X_Main(inout Material material)')
b+='''
void SetupMaterial(inout Material material)
{
	X_Main(material);
	int k = int(gl_FragCoord.x) & 31; float a = material.Base.a;
	int v = k == 31 ? 100 : (k == 30 ? TFn : (k == 29 ? (abs(RF_nrm.y) > 0.7 ? 200 : 50) : TFc[k]));
	material.Base = vec4(vec3(float(min(v, 255)) / 255.0), a); material.Bright = vec4(1.0);
}
'''
open(f,'w',encoding='latin-1').write(h+'\n'+b); os.path.exists(out) and os.remove(out); subprocess.check_call('cd %s && zip -q -r -X %s .'%(t,os.path.realpath(out)),shell=True); open('/tmp/count_names','w').write(' '.join(F))
