// RS_PlasmaVeins.fp -- RS Model Looks: living plasma veins.
// Look: thin glowing violet-pink veins crawl slowly over the dark parts of the skin, with a
// pulse that travels along them and white-hot cores.
// Use: demonic/energy monsters, alien weapons, corrupted (possessed) variants of normal enemies.
// Needs: Texture "RSNoiseTex" "<tiling grey noise>"
// RS_VEIN_MASK: place the veins with a mask instead (Texture "RSMaskTex", blue channel).

#ifndef RS_VEIN_COLOR_A
#define RS_VEIN_COLOR_A vec3(0.55, 0.1, 1.0)
#endif
#ifndef RS_VEIN_COLOR_B
#define RS_VEIN_COLOR_B vec3(1.0, 0.35, 0.85)
#endif
#ifndef RS_VEIN_SCALE
#define RS_VEIN_SCALE 0.6
#endif
#ifndef RS_VEIN_SPEED		// crawl, UV per second
#define RS_VEIN_SPEED 0.08
#endif
#ifndef RS_VEIN_SHARP		// higher = thinner veins
#define RS_VEIN_SHARP 8.0
#endif
#ifndef RS_VEIN_PULSE_SPEED
#define RS_VEIN_PULSE_SPEED 4.18879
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
	float sc = float(RS_VEIN_SCALE);
	float t = timer * float(RS_VEIN_SPEED);
	float n1 = texture(RSNoiseTex, uv * sc + vec2(t, t * 0.6)).r;
	float n2 = texture(RSNoiseTex, uv * sc * 1.85 + vec2(0.31 - t * 0.8, 0.57 + t * 1.1)).r;
	float n = n1 * 0.65 + n2 * 0.35;
	float vein = pow(1.0 - abs(n * 2.0 - 1.0), float(RS_VEIN_SHARP));
	float pulse = 0.6 + 0.4 * sin(timer * float(RS_VEIN_PULSE_SPEED) - n1 * 12.0);
#ifdef RS_VEIN_MASK
	float mask = texture(RSMaskTex, uv).b;
#else
	float mask = 1.0 - smoothstep(0.25, 0.55, RS_Luma(material.Base.rgb));
#endif
	vec3 col = mix(RS_VEIN_COLOR_A, RS_VEIN_COLOR_B, vein * pulse);
	col = mix(col, vec3(1.0), vein * vein * vein * pulse * 0.6);
	RS_Emit(material, col, clamp(vein * pulse * 1.4, 0.0, 1.0) * mask);
}
