// RS_Frost.fp -- RS Model Looks: frozen solid.
// Look: ice creeps over the model in noisy patches with a bright frost line at the front,
// the frozen part goes pale blue with a white frosty rim and glinting crystals.
// Use: freeze-ray victims, ice enemies, a frozen-time power-up, cryo grenades.
// Needs: Texture "RSNoiseTex" "<tiling grey noise>"
// RS_FROST_LEVEL = "1.0" fixes the coverage (one skin per step); otherwise it loops.

#ifndef RS_FROST_COLOR
#define RS_FROST_COLOR vec3(0.55, 0.85, 1.0)
#endif
#ifndef RS_FROST_PERIOD
#define RS_FROST_PERIOD 3.0
#endif
#ifndef RS_FROST_SCALE
#define RS_FROST_SCALE 1.5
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

float RS_FrostLevel()
{
#ifdef RS_FROST_LEVEL
	return clamp(float(RS_FROST_LEVEL), 0.0, 1.0);
#else
	float t = fract(timer / float(RS_FROST_PERIOD));
	return smoothstep(0.05, 0.6, t) * (1.0 - smoothstep(0.85, 1.0, t));
#endif
}

void SetupMaterial(inout Material material)
{
	vec2 uv = vTexCoord.st;
	SetMaterialProps(material, uv);
	float level = RS_FrostLevel() * 1.1;
	float n = texture(RSNoiseTex, uv * float(RS_FROST_SCALE)).r;
	float cover = 1.0 - smoothstep(level - 0.08, level, n);
	float l = RS_Luma(material.Base.rgb);
	vec3 ice = mix(vec3(l) * vec3(0.6, 0.8, 1.0), RS_FROST_COLOR, 0.4) + 0.08;
	material.Base.rgb = mix(material.Base.rgb, min(ice, vec3(1.0)), cover);

	float n2 = texture(RSNoiseTex, uv * float(RS_FROST_SCALE) * 6.0).r;
	float glint = step(0.94, n2) * (0.5 + 0.5 * sin(timer * 6.0 + n2 * 50.0));
	RS_Emit(material, vec3(0.9, 0.97, 1.0), cover * clamp(RS_Fresnel(2.0) * 0.9 + glint, 0.0, 1.0));
	float front = (1.0 - smoothstep(0.0, 0.03, abs(n - level))) * step(0.02, level);
	RS_Emit(material, RS_FROST_COLOR, front * 0.8);
}
