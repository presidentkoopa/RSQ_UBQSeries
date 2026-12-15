// RS_AmmoOut.fp -- RSQ FX Lab Guns: a gun running out of ammo (owner 2026-12-15 18:42: the lab's Glitch and Dissolve
// "for when a weapon has 25% or less remaining and we ramp up more and more until out of ammo then we turn red").
// The lab's two looks in one pass, each unchanged in what it draws (lab/model_looks RS_Glitch.fp, RS_Dissolve.fp):
//   Glitch    bursts of slice tears, channel split and magenta / cyan corrupted blocks, calm in between
//   Dissolve  ragged holes burnt through the gun, rimmed with orange-white fire, held at a fixed amount
// One skin per step (GLDEFS: RS_GLITCH_RATE, RS_GLITCH_AMOUNT and RS_DISSOLVE_FIXED rise step by step); the handler
// steps through them as the magazine empties (rsqfxg_handler.zs MagStep).
// Needs: Texture "RSNoiseTex" "models/rsqfxg/fx/RSL_NOISE.png"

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
#ifndef RS_DISSOLVE_FIXED	// how much of the gun is burnt away, 0..1
#define RS_DISSOLVE_FIXED 0.0
#endif
#ifndef RS_DISSOLVE_EDGE_COLOR
#define RS_DISSOLVE_EDGE_COLOR vec3(1.0, 0.42, 0.06)
#endif
#ifndef RS_DISSOLVE_EDGE	// edge width in noise units
#define RS_DISSOLVE_EDGE 0.09
#endif
#ifndef RS_DISSOLVE_SCALE	// noise repeats across the skin
#define RS_DISSOLVE_SCALE 1.0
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
	// ---- Glitch (RS_Glitch.fp) ----
	float seg = floor(timer * float(RS_GLITCH_RATE));
	float burst = step(0.45, RS_Hash12(vec2(seg, 1.7)));
	float slice = floor(pixelpos.y / float(RS_GLITCH_SLICE));
	float torn = burst * step(1.0 - float(RS_GLITCH_AMOUNT), RS_Hash12(vec2(slice, seg)));
	float shift = (RS_Hash12(vec2(slice * 1.3, seg + 9.0)) - 0.5) * 0.25 * torn;
	vec2 uv = vTexCoord.st + vec2(shift, 0.0);
	SetMaterialProps(material, uv);

	// ---- Dissolve (RS_Dissolve.fp), held at this step's amount; the holes do not jump with the tears ----
	float prog = clamp(float(RS_DISSOLVE_FIXED), 0.0, 1.0);
	float glow = 0.0;
	if (prog > 0.0)
	{
		float n = texture(RSNoiseTex, vTexCoord.st * float(RS_DISSOLVE_SCALE)).r;
		float edge = float(RS_DISSOLVE_EDGE);
		float d = n - (prog * (1.0 + 2.0 * edge) - edge);
		if (d < 0.0) discard;
		glow = 1.0 - smoothstep(0.0, edge, d);
	}

	float split = 0.012 * (0.3 + torn) * burst + 0.003;
	material.Base.r = getTexel(uv + vec2(split, 0.0)).r;
	material.Base.b = getTexel(uv - vec2(split, 0.0)).b;

	vec2 blk = vec2(floor(vTexCoord.s * 16.0), slice);
	float bh = RS_Hash12(blk + seg * 0.37);
	vec3 sig = mix(RS_GLITCH_COLOR_A, RS_GLITCH_COLOR_B, step(0.5, RS_Hash12(blk * 1.7 + seg)));
	RS_Emit(material, sig, torn * step(0.8, bh) * 0.85);
	if (glow > 0.0) RS_Emit(material, mix(RS_DISSOLVE_EDGE_COLOR, vec3(1.0, 0.95, 0.7), glow * glow * glow), glow);
}
