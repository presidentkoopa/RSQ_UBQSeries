# mkprop.py <A|B>: scratch lighting pack with a proposed look for the marks
import sys,re,os,shutil,subprocess
v=sys.argv[1]; d='/tmp/prop'+v; shutil.rmtree(d,ignore_errors=True); os.makedirs(d); subprocess.check_call(['unzip','-q','/home/claude/sw8/RSQ_GlowInTheDark_FIELD_EXPERIMENTAL.pk3','-d',d])
f=d+'/shaders/rsqne/world.fp'; s=open(f,encoding='latin-1').read()
i=s.index('vec3 RF_Marks(vec3 col)\n{'); j=s.index('\n}\n',i)+3
new='''
float RF_h1(float n) { return fract(sin(n * 127.1) * 43758.5453); }
vec2 RF_MTap(int tile, vec2 q)
{
	if (abs(q.x) >= 1.0 || abs(q.y) >= 1.0) return vec2(0.0);
	vec2 px = vec2(float((tile & 7) * 64), float((tile >> 3) * 64)) + clamp((q * 0.5 + 0.5) * 64.0, 0.6, 63.4);
	return textureLod(rstlbatl, px / vec2(512.0, 384.0), 0.0).rg;
}
vec3 RF_Marks(vec3 col)
{
	if (RF_N17.r <= 0.0) return col;
	if (distance(pixelpos.xyz, uCameraPos.xyz) > 900.0) return col;
	vec3 p = vec3(pixelpos.x, pixelpos.z, pixelpos.y);
	vec3 nm = normalize(vec3(vWorldNormal.x, vWorldNormal.z, vWorldNormal.y));
	vec3 t1 = abs(nm.z) > 0.7 ? vec3(1.0, 0.0, 0.0) : normalize(vec3(-nm.y, nm.x, 0.0));
	vec3 t2 = abs(nm.z) > 0.7 ? vec3(0.0, 1.0, 0.0) : vec3(0.0, 0.0, 1.0);
	SNAP
	ivec3 cc = ivec3(floor(p / 8.0));
	float soot = 0.0, deep = 0.0, bare = 0.0, slope = 0.0, glass = 0.0, scuff = 0.0, tone = 0.0; int mat = 0;
	for (int k = 0; k < 27; k++)
	{
		ivec3 c = cc + ivec3(k % 3 - 1, (k / 3) % 3 - 1, k / 9 - 1);
		int v = (c.y & 31) + 32 * ((c.z >> 3) & 7);
		vec3 t = texelFetch(rmltex, ivec2(256 + (c.x & 31) + 32 * (c.z & 7), RF_up ? v : 255 - v), 0).rgb;
		int r = int(t.r * 255.0 + 0.5), g = int(t.g * 255.0 + 0.5), b = int(t.b * 255.0 + 0.5);
		int kind = r & 3;
		if (kind == 0) continue;
		if ((g & 1) != ((c.z >> 6) & 1) || b != ((((c.x >> 5) & 15) << 4) | ((c.y >> 5) & 15))) continue;
		vec3 at = vec3(c) * 8.0 + vec3(float((r >> 5) & 7), float((r >> 2) & 7), float((g >> 5) & 7)) + 0.5;
		int size = (g >> 3) & 3, mt = (g >> 1) & 3;                    // 0 stone, 1 wood, 2 glass, 3 metal
		float h = fract(sin(dot(at, vec3(12.9898, 78.233, 37.719))) * 43758.5453);
		float he = min(((kind == 3 ? 6.0 : 4.2) + float(size) * 1.45) * mix(0.78, 1.18, RF_h1(h)), 8.0);
		float an = mt == 1 ? (RF_h1(h + 1.0) - 0.5) * 0.7 + (h > 0.5 ? 3.1416 : 0.0) : RF_h1(h + 1.0) * 6.2832, asp = mix(0.82, 1.2, RF_h1(h + 2.0));
		vec3 dp = p - at;
		if (abs(dot(dp, nm)) > 6.0) continue;
		vec2 w = vec2(dot(dp, t1), dot(dp, t2)) / he;
		mat2 M = mat2(cos(an), sin(an), -sin(an), cos(an));
		vec2 q = M * w; q.x *= asp; if (RF_h1(h + 3.0) > 0.5) q.x = -q.x;
		vec2 dq = M * vec2(0.0, UPSTEP / he); dq.x *= asp; if (RF_h1(h + 3.0) > 0.5) dq.x = -dq.x;
		int pic = kind == 1 && mt == 1 ? 2 : (kind == 1 && mt == 2 ? 7 : (kind == 1 && mt == 3 ? 0 : RF_MPic(kind, size, RF_h1(h + 4.0))));
		int tile = pic * 4 + int(RF_h1(h + 5.0) * 4.0);
		if (mt == 2 && kind == 1) { q *= 0.72; dq *= 0.72; }
		vec2 m = RF_MTap(tile, q), up = RF_MTap(tile, q + dq);
		soot = max(soot, m.x);
		float dg = smoothstep(0.12, 0.72, m.y), du = smoothstep(0.12, 0.72, up.y);
		if (dg > deep || dg > 0.02) tone = RF_h1(h + 6.0);
		if (mt == 2 && kind == 1) { float cr = smoothstep(0.10, 0.45, m.y); glass = max(glass, cr); float ctr = 1.0 - smoothstep(0.10, 0.20, length(w)); deep = max(deep, ctr); continue; }
		if (dg > 0.0 || length(w) < 1.0) mat = mt;
		if (kind == 2) bare = max(bare, m.y); else { deep = max(deep, dg); slope += dg - du; }
		if (kind != 2) scuff = max(scuff, (1.0 - smoothstep(0.35, 0.95, length(w) + 0.18 * (RF_h1(floor(atan(w.y, w.x) * 3.5) + h) - 0.5))) * 0.8);
	}
	if (soot + deep + bare + scuff + glass <= 0.0) return col;
	vec3 raw = mix(vec3(0.62, 0.60, 0.57), vec3(0.50, 0.45, 0.40), tone);          // what is under the paint, a little different each time
	if (mat == 1) raw = mix(vec3(0.72, 0.52, 0.32), vec3(0.58, 0.40, 0.24), tone);
	if (mat == 3) raw = mix(vec3(0.74, 0.76, 0.80), vec3(0.60, 0.62, 0.66), tone);
	float lum = dot(col, vec3(0.3, 0.59, 0.11));
	col = mix(col, mix(col, raw * (0.35 + lum), 0.55), scuff * 0.55);               // the scuffed ring: bare, not outlined
	col *= 1.0 - 0.45 * soot * (1.0 - deep);
	vec3 pit = mix(raw * (0.30 + 0.6 * lum), vec3(0.018, 0.016, 0.015), smoothstep(0.25, 0.9, deep));
	col = mix(col, pit, smoothstep(0.02, 0.35, deep));
	col *= 1.0 + clamp(-slope, 0.0, 1.0) * LIT;                                       // the lower lip catches the light
	col *= 1.0 - clamp(slope, 0.0, 1.0) * 0.75;                                       // the upper one throws a shadow in
	col = mix(col, vec3(0.70, 0.72, 0.76) * mix(0.75, 1.1, tone), smoothstep(0.22, 0.50, bare) * 0.85);
	col = mix(col, col * 0.15, smoothstep(0.75, 0.95, bare));
	col = mix(col, vec3(0.80, 0.88, 0.92), glass * 0.7 * (1.0 - deep));
	return QUANT;
}
'''
if v=='A': new=new.replace('SNAP','').replace('UPSTEP','0.55').replace('LIT','1.1').replace('QUANT','col')
else: new=new.replace('SNAP','p = p * abs(nm) + (floor(p * 2.0) + 0.5) * 0.5 * (1.0 - abs(nm));').replace('UPSTEP','0.5').replace('LIT','0.9').replace('QUANT','col')
s=s[:i]+new.lstrip('\n')+s[j:]; open(f,'w',encoding='latin-1').write(s)
o='/tmp/prop%s.pk3'%v; os.path.exists(o) and os.remove(o); subprocess.check_call('cd %s && zip -qr %s .'%(d,o),shell=True)
L=open('/home/claude/rig/o9.txt').read().split('\n'); open('/home/claude/rig/op%s.txt'%v,'w').write('\n'.join(o if 'RSQ_GlowInTheDark' in x else x for x in L))
