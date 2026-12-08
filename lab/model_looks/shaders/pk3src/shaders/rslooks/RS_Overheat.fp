// RS_Overheat.fp -- RS Model Looks: barrel overheat.
// Look: a red-orange glow creeps from the breech to the muzzle as heat rises, going yellow-white
// at the tip, with a heat-shimmer wobble and flicker; the metal under it scorches darker.
// Use: miniguns, plasma casters, any weapon with a heat mechanic; also lava-veined monsters.
// Needs: Texture "RSHeatMask" "<mask in the skin's UV>": R = 0 at the breech .. 1 at the muzzle,
//        G = parts that can heat.
// Heat level: RS_HEAT_LEVEL = "0.5" fixes it (one skin per step, swap with A_ChangeModel as the
// weapon heats). Without it the heat loops over RS_HEAT_PERIOD for a demo.

#ifndef RS_HEAT_PERIOD
#define RS_HEAT_PERIOD 3.0
#endif
#ifndef RS_HEAT_SOFT		// softness of the creeping front
#define RS_HEAT_SOFT 0.18
#endif
#ifndef RS_HEAT_SHIMMER
#define RS_HEAT_SHIMMER 1.0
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

vec3 RS_HeatRamp(float t)	// dark red -> orange -> yellow-white
{
	t = clamp(t, 0.0, 1.0);
	vec3 c = vec3(0.55, 0.02, 0.0);
	c = mix(c, vec3(1.0, 0.25, 0.02), smoothstep(0.0, 0.35, t));
	c = mix(c, vec3(1.0, 0.62, 0.12), smoothstep(0.3, 0.7, t));
	c = mix(c, vec3(1.0, 0.95, 0.7), smoothstep(0.7, 1.0, t));
	return c;
}

float RS_HeatLevel()
{
#ifdef RS_HEAT_LEVEL
	return clamp(float(RS_HEAT_LEVEL), 0.0, 1.0);
#else
	float t = fract(timer / float(RS_HEAT_PERIOD));
	return smoothstep(0.0, 0.6, t) * (1.0 - smoothstep(0.75, 1.0, t));
#endif
}

void SetupMaterial(inout Material material)
{
	vec2 uv = vTexCoord.st;
	vec4 hm = texture(RSHeatMask, uv);
	float level = RS_HeatLevel();
	float soft = float(RS_HEAT_SOFT);
	float front = level * (1.0 + soft);
	float cover = (1.0 - smoothstep(front - soft, front, hm.r)) * hm.g;
	float temp = cover * level * (0.55 + 0.45 * hm.r);
	float shim = float(RS_HEAT_SHIMMER);
	float wob = sin(pixelpos.y * 1.7 + timer * 11.0) * sin(pixelpos.x * 1.3 - timer * 7.0);
	SetMaterialProps(material, uv + vec2(wob, -wob) * 0.004 * shim * temp);
	temp *= 1.0 + 0.12 * shim * sin(timer * 23.0 + hm.r * 40.0);
	material.Base.rgb *= 1.0 - 0.35 * cover * level;
	RS_Emit(material, RS_HeatRamp(temp * 1.25), clamp(temp * 1.8, 0.0, 1.0));
}
