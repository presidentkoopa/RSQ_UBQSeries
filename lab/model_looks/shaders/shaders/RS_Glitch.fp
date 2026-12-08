// RS_Glitch.fp -- RS Model Looks: digital glitch.
// Look: bursts of horizontal slice tears, RGB channel split and magenta/cyan corrupted blocks;
// calm moments in between so it reads as a signal fighting to hold.
// Use: teleport-in, cloaking/decloaking enemies, corrupted "virus" variants, a hacked turret.
// RS_GLITCH_HOLES: some corrupted blocks drop out completely.

#ifndef RS_GLITCH_RATE		// re-rolls per second
#define RS_GLITCH_RATE 10.0
#endif
#ifndef RS_GLITCH_AMOUNT	// share of slices torn during a burst
#define RS_GLITCH_AMOUNT 0.35
#endif
#ifndef RS_GLITCH_SLICE		// slice height in map units
#define RS_GLITCH_SLICE 3.0
#endif
#ifndef RS_GLITCH_COLOR_A
#define RS_GLITCH_COLOR_A vec3(1.0, 0.15, 0.85)
#endif
#ifndef RS_GLITCH_COLOR_B
#define RS_GLITCH_COLOR_B vec3(0.1, 1.0, 0.95)
#endif

// ---- RS common helpers (inlined by build; RS_ prefix keeps clear of main.fp names) ----
// Engine inputs this file reads (QZD 17.3):
//   vTexCoord, pixelpos, vWorldNormal, vEyeNormal  varyings  shaders/glsl/main.fp:3-9
//   pixelpos.xyz = world position, GL axes (y = up)         shaders/glsl/main.vp:70
//   uCameraPos  = eye position, same axes                    gl_shader.cpp:232, hw_drawinfo.h:222
//   timer       = seconds * GLDEFS 'speed'                   gl_shader.cpp:345, gl_renderstate.cpp:136
//   SetMaterialProps / getTexel / Material                   shaders/glsl/main.fp:666 / 185 / 23
// Write floats with a dot (1.0, not 1): Quest compiles this as GLSL ES 3.10 (gl_shader.cpp:403).

const float RS_PI = 3.14159265;
const float RS_TAU = 6.28318531;

vec3 RS_ViewDir()
{
	return normalize(uCameraPos.xyz - pixelpos.xyz);
}

// Sprites carry no normal (main.fp:320), so fall back to facing the viewer.
vec3 RS_WorldNormal()
{
	vec3 n = vWorldNormal.xyz;
	if (dot(n, n) < 0.25) return RS_ViewDir();
	return normalize(n);
}

vec3 RS_EyeNormal()
{
	vec3 n = vEyeNormal.xyz;
	if (dot(n, n) < 0.25) return vec3(0.0, 0.0, 1.0);
	return normalize(n);
}

// 0 facing the viewer, 1 at the silhouette. abs() keeps it right on two-sided or mirrored meshes.
float RS_Fresnel(float power)
{
	float ndv = clamp(abs(dot(RS_WorldNormal(), RS_ViewDir())), 0.0, 1.0);
	return pow(1.0 - ndv, power);
}

float RS_Luma(vec3 c)
{
	return dot(c, vec3(0.299, 0.587, 0.114));
}

float RS_Hash12(vec2 p)
{
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

// Emissive write. The engine lights a pixel as Base * min(sectorlight + Bright, 1)
// (main.fp:756, material_normal.fp:108). Pulling Base toward 'col' and lifting Bright by the
// same amount makes 'col' show at full strength in any sector light, dark rooms included.
void RS_Emit(inout Material m, vec3 col, float amt)
{
	amt = clamp(amt, 0.0, 1.0);
	m.Base.rgb = mix(m.Base.rgb, col, amt);
	m.Bright.rgb = max(m.Bright.rgb, vec3(amt));
}
// ---- end RS common ----

void SetupMaterial(inout Material material)
{
	float seg = floor(timer * float(RS_GLITCH_RATE));
	float burst = step(0.45, RS_Hash12(vec2(seg, 1.7)));
	float slice = floor(pixelpos.y / float(RS_GLITCH_SLICE));
	float torn = burst * step(1.0 - float(RS_GLITCH_AMOUNT), RS_Hash12(vec2(slice, seg)));
	float shift = (RS_Hash12(vec2(slice * 1.3, seg + 9.0)) - 0.5) * 0.25 * torn;
	vec2 uv = vTexCoord.st + vec2(shift, 0.0);
	SetMaterialProps(material, uv);

	float split = 0.012 * (0.3 + torn) * burst + 0.003;
	material.Base.r = getTexel(uv + vec2(split, 0.0)).r;
	material.Base.b = getTexel(uv - vec2(split, 0.0)).b;

	vec2 blk = vec2(floor(vTexCoord.s * 16.0), slice);
	float bh = RS_Hash12(blk + seg * 0.37);
	vec3 sig = mix(RS_GLITCH_COLOR_A, RS_GLITCH_COLOR_B, step(0.5, RS_Hash12(blk * 1.7 + seg)));
#ifdef RS_GLITCH_HOLES
	if (torn > 0.5 && bh < 0.12) discard;
#endif
	RS_Emit(material, sig, torn * step(0.8, bh) * 0.85);
}
