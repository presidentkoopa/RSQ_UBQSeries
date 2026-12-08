// RS_RimGlow.fp -- RS Model Looks: fresnel edge light in a set colour.
// Look: the silhouette burns in RS_RIM_COLOR, the face stays the texture. Optional slow pulse.
// Use: enemies you must read in the dark, allies, power-up carriers, a "marked target" skin.
// GLDEFS:  HardwareShader "<skin>" { Shader "shaders/rslooks/RS_RimGlow.fp"  Define "RS_RIM_COLOR" = "vec3(1.0, 0.2, 0.1)" }

#ifndef RS_RIM_COLOR
#define RS_RIM_COLOR vec3(0.25, 0.85, 1.0)
#endif
#ifndef RS_RIM_POWER		// higher = thinner rim
#define RS_RIM_POWER 2.5
#endif
#ifndef RS_RIM_STRENGTH
#define RS_RIM_STRENGTH 1.0
#endif
#ifndef RS_RIM_PULSE		// 0 = steady, 1 = fully pulsing
#define RS_RIM_PULSE 0.35
#endif
#ifndef RS_RIM_PULSE_SPEED	// radians per timer second (4.18879 = one pulse per 1.5 s)
#define RS_RIM_PULSE_SPEED 4.18879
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
	SetMaterialProps(material, vTexCoord.st);
	float rim = RS_Fresnel(float(RS_RIM_POWER)) * float(RS_RIM_STRENGTH);
	float pulse = 1.0 - float(RS_RIM_PULSE) * (0.5 - 0.5 * sin(timer * float(RS_RIM_PULSE_SPEED)));
	RS_Emit(material, RS_RIM_COLOR, rim * pulse);
}
