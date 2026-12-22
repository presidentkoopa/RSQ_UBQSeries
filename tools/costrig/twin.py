#!/usr/bin/env python3
# twin.py <old world.fp> <pack folder with the new one> <out pk3> : both programs in one, on the same pixel of the real game: reads counted by function (even rows new, odd rows old), and any difference in the answer
import sys,re,os,shutil,subprocess
old,src,out=sys.argv[1:4]; t='/tmp/cntpack'; shutil.rmtree(t,ignore_errors=True); shutil.copytree(src,t); f=t+'/shaders/rsqne/world.fp'
F=['NE_Setup','RF_BlendGlow','RF_Blackout','RF_Marks','RF_Halo','RF_Glow','RF_Room','RF_Field','RF_Sky','RF_Moving','RF_Torch','RF_Rings','RF_Relief','RF_Wet','RF_Dark','RF_Upright','RF_Ledge','RF_FlatEdge','RF_PostLight','RF_Dust','RF_Smoke','RF_Haze','RF_FlatCol','RF_WallEnds','RF_Opening','RF_Neon','RF_LedgeAt']
def inst(b,arr):
    for i,n in enumerate(F):
        m=re.search(r'^(void|float|bool|vec3|vec4) %s\(([^)]*)\)\n\{'%n,b,re.M)
        if not m: print('no',n); continue
        ty,ar=m[1],m[2]; names=[a.split()[-1] for a in ar.split(',') if a.strip()]; fwd='%s %s(%s);\n'%(ty,n,ar)
        b=b[:m.start()]+fwd+'%s X_%s(%s)\n{'%(ty,n,ar)+b[m.end():]; e=b.index('\n}\n',m.start()+len(fwd))+3; call='X_%s(%s)'%(n,', '.join(names))
        b=b[:e]+'%s %s(%s) { int c0 = TFn; %s %s[%d] += TFn - c0; %s}\n'%(ty,n,ar,(call+';') if ty=='void' else '%s r = %s;'%(ty,call),arr,i,'' if ty=='void' else 'return r; ')+b[e:]
    return b
z='int[32]('+','.join(['0']*32)+')'
pre='int TFn = 0; int TFc[32] = %s; int TFo[32] = %s;\n'%(z,z)+'''vec4 TFa(sampler2D s, ivec2 p, int l) { TFn++; return texelFetch(s, p, l); }
vec4 TFb(sampler2D s, vec2 p, float l) { TFn++; return textureLod(s, p, l); }
#define texelFetch TFa
#define textureLod TFb
'''
N=inst(open(f,encoding='latin-1').read(),'TFc').replace('void SetupMaterial(inout Material material)','void X_New(inout Material material)')
O=inst(open(old,encoding='latin-1').read(),'TFo').replace('void SetupMaterial(inout Material material)','void X_Old(inout Material material)')
O=re.sub(r'\b(X_)?(RF_|NE_|LQ_|RD_|RT_)(\w+)',lambda m:(m[1] or '')+'O'+m[2]+m[3],O)
sm='''
void SetupMaterial(inout Material material)
{
	Material a = material, b = material; int t0 = TFn;
	X_New(a); int nn = TFn - t0; t0 = TFn; X_Old(b); int no = TFn - t0;
	vec4 e = max(abs(a.Base - b.Base), abs(a.Bright - b.Bright)); float d = max(max(e.r, e.g), max(e.b, e.a));
	int k = int(gl_FragCoord.x) & 31; bool ev = (int(gl_FragCoord.y) & 1) == 0;
	int v = k == 31 ? 100 : (k == 30 ? (ev ? nn : no) : (k == 29 ? (abs(RF_nrm.y) > 0.7 ? 200 : 50) : (k == 28 ? (d > 0.0005 ? 255 : (d > 0.0 ? 90 : 0)) : (ev ? TFc[k] : TFo[k]))));
	material = a; material.Base = vec4(vec3(float(min(v, 255)) / 255.0), a.Base.a); material.Bright = vec4(1.0);
}
'''
if os.environ.get('DIFF'):      # DIFF=1: every pixel says whether it differs (red), by how much (green) and where: a cross-check of the whole picture
    sm=sm[:sm.index('	int k = ')]+'	material = a; material.Base = vec4(d > 0.0005 ? 1.0 : 0.0, clamp(d * 4.0, 0.0, 1.0), abs(RF_nrm.y) > 0.7 ? 0.4 : 0.8, a.Base.a); material.Bright = vec4(1.0);\n}\n'
if os.environ.get('DIFF') == '2':      # what differs: new and old brightness of the pixel in two halves of its number
    sm=sm.replace('material.Base = vec4(d > 0.0005 ? 1.0 : 0.0, clamp(d * 4.0, 0.0, 1.0),','material.Base = d > 0.0005 ? vec4(0.5 + 2.0 * (a.Bright.rgb - b.Bright.rgb), a.Base.a) : vec4(0.0, 0.0,').replace('abs(RF_nrm.y) > 0.7 ? 0.4 : 0.8, a.Base.a)','0.0, a.Base.a)')
open(f,'w',encoding='latin-1').write(pre+N+'\n'+O+sm); os.path.exists(out) and os.remove(out); subprocess.check_call('cd %s && zip -q -r -X %s .'%(t,os.path.realpath(out)),shell=True); open('/tmp/count_names','w').write(' '.join(F))
