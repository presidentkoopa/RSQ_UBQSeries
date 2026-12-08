// RS_Iridescent.fp -- RS Model Looks: iridescent / thin-film pearl.
// Look: a soap-bubble rainbow that shifts with the viewing angle and slowly cycles over time,
// over a pearly version of the texture; edges flare with colour.
// Use: mythic-tier loot, secret items, a "prismatic" elite enemy, crystal pickups.

#ifndef RS_IRI_STRENGTH
#define RS_IRI_STRENGTH 0.7
#endif
#ifndef RS_IRI_BANDS		// rainbow cycles from facing to grazing
#define RS_IRI_BANDS 1.6
#endif
#ifndef RS_IRI_SHIFT		// hue cycles per second
#define RS_IRI_SHIFT 0.333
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

vec3 RS_Spectrum(float t)
{
	return 0.5 + 0.5 * cos(RS_TAU * (t + vec3(0.0, 0.33, 0.67)));
}

void SetupMaterial(inout Material material)
{
	SetMaterialProps(material, vTexCoord.st);
	float f = 1.0 - clamp(abs(dot(RS_WorldNormal(), RS_ViewDir())), 0.0, 1.0);
	float l = RS_Luma(material.Base.rgb);
	vec3 sp = RS_Spectrum(f * float(RS_IRI_BANDS) + timer * float(RS_IRI_SHIFT) + l * 0.4);
	vec3 pearl = vec3(0.35 + 0.7 * l) * 0.75 + sp * 0.45;
	material.Base.rgb = mix(material.Base.rgb, min(pearl, vec3(1.0)), float(RS_IRI_STRENGTH));
	material.Bright.rgb = max(material.Bright.rgb, vec3(0.15));
	RS_Emit(material, sp, pow(f, 2.5) * 0.85);
}
