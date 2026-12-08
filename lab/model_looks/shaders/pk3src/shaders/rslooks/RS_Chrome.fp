// RS_Chrome.fp -- RS Model Looks: fake chrome from a matcap.
// Look: mirror metal with a sky, a hard dark horizon line and studio highlights that slide
// over the model as you move around it (each VR eye gets its own view, so it reads stereo-true).
// Use: chrome weapons, robot enemies, trophies, "polished" weapon skins.
// Needs: Texture "RSMatcapTex" "<matcap sphere image>"
// RS_CHROME_MASK: only the bare-metal parts (needs Texture "RSMaskTex", green channel = metal).
// RS_MATCAP_FLIPX / RS_MATCAP_FLIPY: mirror the matcap if a port's eye space differs.

#ifndef RS_CHROME_MIX
#define RS_CHROME_MIX 0.85
#endif
#ifndef RS_CHROME_TINT		// vec3(1.0, 0.8, 0.45) = brass
#define RS_CHROME_TINT vec3(1.0, 1.0, 1.0)
#endif
#ifndef RS_CHROME_LIFT		// 0 = reflection lit by the sector, 1 = fully self-lit
#define RS_CHROME_LIFT 0.35
#endif
#ifndef RS_CHROME_SPIN		// radians per second the environment turns, 0 = still
#define RS_CHROME_SPIN 0.0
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
	vec3 n = RS_EyeNormal();
	float a = timer * float(RS_CHROME_SPIN);
	n.xy = mat2(cos(a), sin(a), -sin(a), cos(a)) * n.xy;
#ifdef RS_MATCAP_FLIPX
	n.x = -n.x;
#endif
#ifdef RS_MATCAP_FLIPY
	n.y = -n.y;
#endif
	vec2 muv = vec2(0.5 + 0.49 * n.x, 0.5 - 0.49 * n.y);	// texture row 0 is the top of the image
	vec3 env = texture(RSMatcapTex, muv).rgb * RS_CHROME_TINT;
	float mask = float(RS_CHROME_MIX);
#ifdef RS_CHROME_MASK
	mask *= texture(RSMaskTex, uv).g;
#endif
	vec3 chrome = env * (0.55 + 0.6 * RS_Luma(material.Base.rgb));	// grooves and grime still read
	material.Base.rgb = mix(material.Base.rgb, min(chrome, vec3(1.0)), mask);
	material.Bright.rgb = max(material.Bright.rgb, vec3(mask * float(RS_CHROME_LIFT)));
}
