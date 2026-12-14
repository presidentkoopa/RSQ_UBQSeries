// RS_GoldShimmer.fp -- RS Model Looks: gold / legendary shimmer.
// Look: the texture turns to gold, a bright glint sweeps across the model as the viewer sees it,
// tiny sparkles twinkle in the surface and the edges catch a warm sheen.
// Use: legendary weapons, golden pickups, score treasure, a boss's crown.

#ifndef RS_GOLD_TINT
#define RS_GOLD_TINT vec3(1.0, 0.76, 0.28)
#endif
#ifndef RS_GOLD_MIX
#define RS_GOLD_MIX 0.8
#endif
#ifndef RS_SWEEP_PERIOD		// seconds between glints
#define RS_SWEEP_PERIOD 1.5
#endif
#ifndef RS_SWEEP_WIDTH
#define RS_SWEEP_WIDTH 0.14
#endif
#ifndef RS_SWEEP_DIR		// direction the glint travels, in view space
#define RS_SWEEP_DIR vec2(0.8, 0.6)
#endif
#ifndef RS_SPARKLE
#define RS_SPARKLE 1.0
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
	float l = RS_Luma(material.Base.rgb);
	vec3 gold = RS_GOLD_TINT * (0.3 + 1.15 * l);
	material.Base.rgb = mix(material.Base.rgb, min(gold, vec3(1.0)), float(RS_GOLD_MIX));
	material.Bright.rgb = max(material.Bright.rgb, vec3(0.2));

	// glint position: view-space normal (curved parts) plus view-space position (so it also
	// crosses flat faces). ViewMatrix: gl_shader.cpp:229 / gles_shader.cpp:280.
	vec3 n = RS_EyeNormal();
	vec3 ep = (ViewMatrix * vec4(pixelpos.xyz, 1.0)).xyz;
	vec2 sd = normalize(RS_SWEEP_DIR);
	float s = dot(n.xy, sd) * 0.7 + dot(ep.xy / max(-ep.z, 1.0), sd) * 2.5;
	float pos = mix(-1.6, 1.6, fract(timer / float(RS_SWEEP_PERIOD)));
	float w = float(RS_SWEEP_WIDTH);
	float band = exp(-((s - pos) * (s - pos)) / (w * w));

	vec2 cell = floor(uv * 96.0);
	float h = RS_Hash12(cell);
	float sp = step(0.975, h) * pow(0.5 + 0.5 * sin(timer * 5.0 + h * 40.0), 16.0) * float(RS_SPARKLE);

	float rim = RS_Fresnel(3.0);
	RS_Emit(material, min(RS_GOLD_TINT * 1.3, vec3(1.0)), rim * 0.6);
	RS_Emit(material, vec3(1.0, 0.96, 0.82), clamp(band * 0.9 + sp, 0.0, 1.0));
}
