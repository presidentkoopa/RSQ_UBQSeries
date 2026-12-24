// RS_Hologram.fp -- RS Model Looks: cyan hologram.
// Look: self-lit cyan copy of the texture, world-space scanlines crawling up, a bright sweep band,
// flicker and rare horizontal tears, brighter edges, see-through.
// Use: decoys, shop/upgrade previews, ghost replays, a "you are here" weapon preview.
// Transparency: Base.a only blends on actors drawn translucent (RenderStyle "Translucent" or
// "Add", or Alpha < 1). For STYLE_Normal actors define RS_HOLO_DITHER: the dark scanline gaps
// are discarded instead, which reads see-through with no blending cost.

#ifndef RS_HOLO_COLOR
#define RS_HOLO_COLOR vec3(0.25, 0.95, 1.0)
#endif
#ifndef RS_HOLO_LINES		// scanlines per map unit of height
#define RS_HOLO_LINES 1.0
#endif
#ifndef RS_HOLO_SPEED		// scanlines per second
#define RS_HOLO_SPEED 2.0
#endif
#ifndef RS_HOLO_ALPHA
#define RS_HOLO_ALPHA 0.7
#endif
#ifndef RS_HOLO_FLICKER
#define RS_HOLO_FLICKER 0.35
#endif
#ifndef RS_HOLO_GLITCH		// UV tear size on flicker events
#define RS_HOLO_GLITCH 0.03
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
	float h = pixelpos.y;
	float slot = floor(timer * 12.0);
	float ev = step(1.0 - float(RS_HOLO_FLICKER) * 0.35, RS_Hash12(vec2(slot, 7.0)));
	float band = floor(h * 0.25);
	float tear = ev * (RS_Hash12(vec2(band, slot)) - 0.5) * float(RS_HOLO_GLITCH) * step(0.6, RS_Hash12(vec2(band + 3.0, slot)));
	SetMaterialProps(material, vTexCoord.st + vec2(tear, 0.0));

	float lum = RS_Luma(material.Base.rgb);
	float s = 0.5 + 0.5 * sin((h * float(RS_HOLO_LINES) - timer * float(RS_HOLO_SPEED)) * RS_TAU);
	float scan = smoothstep(0.25, 0.75, s);
	float sweep = pow(0.5 + 0.5 * sin(h * 0.08 - timer * 3.0), 24.0);
	float rim = RS_Fresnel(2.0);
	float flick = 1.0 - float(RS_HOLO_FLICKER) * (0.15 + 0.15 * sin(timer * 37.0)) - ev * 0.45;
	vec3 col = RS_HOLO_COLOR * (0.06 + 1.1 * lum * lum) * (0.55 + 0.45 * scan) + RS_HOLO_COLOR * rim * 0.55 + vec3(sweep * 0.6);
	col *= flick;
#ifdef RS_HOLO_DITHER
	if (scan < 0.08) discard;
#endif
	RS_Emit(material, min(col, vec3(1.0)), 1.0);
	material.Base.a *= clamp(float(RS_HOLO_ALPHA) * (0.45 + 0.4 * scan + 0.6 * rim + sweep) * flick, 0.0, 1.0);
}
