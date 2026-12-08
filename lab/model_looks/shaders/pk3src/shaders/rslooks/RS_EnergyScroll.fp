// RS_EnergyScroll.fp -- RS Model Looks: energy flowing through the emissive parts.
// Look: a second texture scrolls (twice, crossing) inside the areas the mask marks, self-lit.
// Use: plasma rifles, power cells, tech armour seams, boss weak points.
// Needs two textures in the GLDEFS block:
//   Texture "RSScrollTex" "<tiling energy pattern, grey>"
//   Texture "RSMaskTex"   "<mask in the skin's UV, red channel = glowing area>"

#ifndef RS_SCROLL_SPEED		// UV per second of the main layer
#define RS_SCROLL_SPEED vec2(0.0, -0.45)
#endif
#ifndef RS_SCROLL_SCALE		// pattern repeats across the skin
#define RS_SCROLL_SCALE vec2(2.0, 2.0)
#endif
#ifndef RS_SCROLL_TINT
#define RS_SCROLL_TINT vec3(0.25, 1.0, 0.55)
#endif
#ifndef RS_SCROLL_FLOOR		// glow between the streaks
#define RS_SCROLL_FLOOR 0.25
#endif
#ifndef RS_SCROLL_BOOST
#define RS_SCROLL_BOOST 1.4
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
	vec2 uv = vTexCoord.st;
	SetMaterialProps(material, uv);
	float mask = texture(RSMaskTex, uv).r;
	vec2 suv = uv * RS_SCROLL_SCALE;
	float e1 = texture(RSScrollTex, suv + timer * RS_SCROLL_SPEED).r;
	float e2 = texture(RSScrollTex, suv * 0.71 + vec2(0.37, 0.11) - timer * RS_SCROLL_SPEED * 0.63).r;
	float e = e1 * 0.75 + e1 * e2 * 1.2 + e2 * 0.15;
	vec3 col = RS_SCROLL_TINT * (float(RS_SCROLL_FLOOR) + float(RS_SCROLL_BOOST) * e);
	col += vec3(max(e - 0.9, 0.0));		// white-hot cores where both layers cross
	RS_Emit(material, min(col, vec3(1.0)), mask);
}
