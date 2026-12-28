#!/usr/bin/env python3
# engine_neon.py <unpacked GITD Field pack>: LAST STEP, after merge_programs.py. RS_Engine (uzdoom5, 2026-12-28 on) draws the neon lines, the rooms'
# glow and the light the lines give itself, from the map's own edges, on every texture; zscript/rstl/enginelight.zs hands it Neon's sliders.
# This leaves GITD's own neon out of world.fp and liquid.fp where the engine has it (HAS_EDGEGLOW), and lets what happens in a room colour
# the engine's. On every other engine the shaders do just what they did. Without this step RS_Engine would show both neons at once.
# Running it twice changes nothing. A place it does not find stops it: then field.glsl or merge_programs.py changed, and this must follow.
import os, sys
def load(f):
    t=open(f,newline='',encoding='utf-8').read(); return t.replace('\r\n','\n'),('\r\n' if '\r\n' in t else '\n')
def save(f,t,nl): open(f,'w',newline='',encoding='utf-8').write(t.replace('\n',nl))
def one(t,a,b,f): assert t.count(a)==1,(f,a[:90],t.count(a)); return t.replace(a,b)
REACT='''
#ifdef HAS_EDGEGLOW
// RS_ENGINE DRAWS THE NEON (its hw_edgeglow.cpp: from the map's own edges, on every texture), the rooms' glow on walls and floors and the
// light the lines give; enginelight.zs hands it the sliders. What happens here still colours it: a flash, a blast, the boss's
// heartbeat, DOWN's red, the strongest monster's tier, the kill streak and the power going out.
void RF_EngineNeon()
{
	if (!EdgeGlowOn) return;
	float out_ = RF_Out();
	EdgeLight *= 1.0 - 0.85 * out_;
	if (EdgeLine.a <= 0.0) return;
	ivec3 q = ivec3(floor(uAddColor.rgb * 255.0 + 0.5));
	int code = q.r > 15 || q.g > 15 || q.b > 15 ? 0 : q.r | (q.g << 4) | (q.b << 8);
	float plain, hot, beat = (code & 8) != 0 ? NE_Beat(timer) : 0.0;
	NE_Flashes(code, plain, hot);
	vec3 c = EdgeLine.rgb;
	if (NE_Down(code)) c = mix(c, NE_PAIN, 0.8);
	c = mix(c, NE_REDTIER, 0.55 * beat);
	c = mix(c, NE_PlainCol(plain), min(plain * 1.5, 1.0) * 0.6);
	c = mix(c, NE_HotCol(hot), hot);
	vec4 tier = RF_TierAt(pixelpos.xz + RF_nrm.xz * 5.3);
	EdgeLine.rgb = mix(c, tier.rgb, tier.a * 0.85);
	EdgeLine.a *= 1.0 - 0.75 * out_;
}
#endif
'''
def world(t,f):
    # the wall's own colour, blended along it by looking at seven rooms a pixel: the engine blends the ends of each line
    t=one(t,'	RF_gT = uGlowTopColor; RF_gB = uGlowBottomColor;\n#ifndef SHADER_LITE\n','	RF_gT = uGlowTopColor; RF_gB = uGlowBottomColor;\n#if !defined SHADER_LITE && !defined HAS_EDGEGLOW\n',f)
    if 'void NE_Band(' in t:
        t=one(t,'	float line = 1.0 - smoothstep(1.4, 1.4 + aa, d);','#ifdef HAS_EDGEGLOW\n	const float line = 0.0;\n#else\n	float line = 1.0 - smoothstep(1.4, 1.4 + aa, d);',f)
        i=t.index('	float line = 1.0 - smoothstep(1.4, 1.4 + aa, d);'); e=t.index('\n',i)+1; t=t[:e]+'#endif\n'+t[e:]
        a='	float rfnl = RF_Neon(clamp(line * (0.85 + 0.15 * k) * lvl, 0.0, 1.0), rfnc);\n'
        t=one(t,a,'#ifdef HAS_EDGEGLOW\n	float rfnl = 0.0;\n#else\n'+a+'#endif\n',f)
    t=one(t,'	vec3 band = RD_BandLight();\n	vec3 e = min(c0 + band, vec3(1.0));','#ifdef HAS_EDGEGLOW\n	vec3 band = EdgeLight;\n#else\n	vec3 band = RD_BandLight();\n#endif\n	vec3 e = min(c0 + band, vec3(1.0));',f)
    t=one(t,'	float cut = RF_Cut();\n	vec3 d = (1.0 - cut)','#ifdef HAS_EDGEGLOW\n	const float cut = 0.0;\n#else\n	float cut = RF_Cut();\n#endif\n	vec3 d = (1.0 - cut)',f)
    a=t.index('		vec3 rfg = RF_Glow(rfn, RF_N4.r * 2.0)'); e=t.index('\n',a)+1
    t=t[:a]+'#ifdef HAS_EDGEGLOW\n		RF_EngineNeon();\n		const vec3 rfg = vec3(0.0);\n#else\n'+t[a:e]+'#endif\n'+t[e:]
    a='rfh + RF_Band(RF_Cut()) + RF_BlendBand() + RF_All('
    i=t.index(a); s=t.rindex('\n',0,i)+1; e=t.index('\n',i)+1; l=t[s:e]
    t=t[:s]+'#ifdef HAS_EDGEGLOW\n'+l.replace('RF_Band(RF_Cut()) + RF_BlendBand() + ','').replace(' + rfg;',';')+'#else\n'+l+'#endif\n'+t[e:]
    end=t.index('		RF_Dust(material);',e)
    for k in ('		if (RF_KIND >= 2)      // (a wall drew','		vec3 rfc;\n','		vec3 rfu;\n'):
        j=t.find(k,e,end)
        if j>=0: break
    assert j>=0,f
    t=t[:j]+'#ifndef HAS_EDGEGLOW\n'+t[j:end]+'#else\n		NE_Emit(material, EdgeLine.rgb, EdgeLine.a);      // the engine\'s line, here: the smoke and the haze lie over it\n		EdgeLine.a = 0.0;\n#endif\n'+t[end:]
    i=t.index('void SetupMaterial(inout Material m'); i=t.rindex('\n\n',0,i)
    return t[:i]+'\n'+REACT+t[i:]
root = sys.argv[1]; todo = []
for name in ('world', 'ground', 'screens', 'liquid'):      # (ground and screens: only with merge_programs.py ... four)
    f = os.path.join(root, 'shaders/rsqne', name + '.fp')
    if not os.path.exists(f): continue
    t, nl = load(f)
    if 'RF_EngineNeon' in t: print('has it already', f); continue
    todo.append((f, world(t, f), nl))
for f, t, nl in todo: save(f, t, nl); print('ok', f)      # (all or none)
