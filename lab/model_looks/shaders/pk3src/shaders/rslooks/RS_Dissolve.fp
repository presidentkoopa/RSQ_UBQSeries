// RS_Dissolve.fp -- RS Model Looks: noise-threshold burn with a hot edge.
// Look: the model burns away in ragged holes rimmed with orange-white fire, then rebuilds.
// Use: deaths, teleport out/in, pickups that vanish, a "phasing" ghost enemy.
// Needs: Texture "RSNoiseTex" "<tiling grey noise, flat histogram>"
// Timing: shaders get no per-actor data. Without RS_DISSOLVE_FIXED every actor using this skin
// shares one looping clock. For a per-actor burn, define RS_DISSOLVE_FIXED = "0.25" etc. on one
// skin per step and step through them (A_ChangeModel or per-frame skins).

#ifndef RS_DISSOLVE_EDGE_COLOR
#define RS_DISSOLVE_EDGE_COLOR vec3(1.0, 0.42, 0.06)
#endif
#ifndef RS_DISSOLVE_EDGE	// edge width in noise units
#define RS_DISSOLVE_EDGE 0.09
#endif
#ifndef RS_DISSOLVE_PERIOD	// seconds per burn-and-rebuild loop
#define RS_DISSOLVE_PERIOD 3.0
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

float RS_DissolveProgress()
{
#ifdef RS_DISSOLVE_FIXED
	return clamp(float(RS_DISSOLVE_FIXED), 0.0, 1.0);
#else
	// hold whole, burn away, hold gone, rebuild
	float t = fract(timer / float(RS_DISSOLVE_PERIOD));
	return smoothstep(0.12, 0.5, t) - smoothstep(0.6, 0.95, t);
#endif
}

void SetupMaterial(inout Material material)
{
	vec2 uv = vTexCoord.st;
	SetMaterialProps(material, uv);
	float n = texture(RSNoiseTex, uv * float(RS_DISSOLVE_SCALE)).r;
	float edge = float(RS_DISSOLVE_EDGE);
	float thr = RS_DissolveProgress() * (1.0 + 2.0 * edge) - edge;
	float d = n - thr;
	if (d < 0.0) discard;
	float glow = 1.0 - smoothstep(0.0, edge, d);
	vec3 col = mix(RS_DISSOLVE_EDGE_COLOR, vec3(1.0, 0.95, 0.7), glow * glow * glow);
	RS_Emit(material, col, glow);
}
