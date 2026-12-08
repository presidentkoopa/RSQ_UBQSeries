// RS_HexShield.fp -- RS Model Looks: hex energy shield.
// Look: a glowing hex lattice over the model, strongest at the silhouette, cells blinking on at
// random and an impact ripple ring rolling over the surface.
// Use: shielded enemies (shoot the shield off, then swap the skin), overshield power-up,
// boss invulnerable phases.

#ifndef RS_SHIELD_COLOR
#define RS_SHIELD_COLOR vec3(0.3, 0.7, 1.0)
#endif
#ifndef RS_HEX_SCALE		// hexes across the skin
#define RS_HEX_SCALE 14.0
#endif
#ifndef RS_SHIELD_STRENGTH
#define RS_SHIELD_STRENGTH 1.0
#endif
#ifndef RS_SHIELD_PERIOD	// seconds between ripples
#define RS_SHIELD_PERIOD 1.5
#endif
#ifndef RS_SHIELD_HITDIR	// world direction the ripple starts from (GL axes)
#define RS_SHIELD_HITDIR vec3(-0.6, 0.3, 0.75)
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

// distance to the nearest hex edge (0 on the edge, 0.5 at the centre) and the cell id
vec3 RS_Hex(vec2 p)
{
	const vec2 s = vec2(1.0, 1.7320508);
	vec4 hc = floor(vec4(p, p - vec2(0.5, 1.0)) / s.xyxy) + 0.5;
	vec4 h = vec4(p - hc.xy * s, p - (hc.zw + 0.5) * s);
	vec4 cell = dot(h.xy, h.xy) < dot(h.zw, h.zw) ? vec4(h.xy, hc.xy) : vec4(h.zw, hc.zw + 0.5);
	vec2 a = abs(cell.xy);
	float d = max(dot(a, s * 0.5), a.x);
	return vec3(0.5 - d, cell.zw);
}

void SetupMaterial(inout Material material)
{
	vec2 uv = vTexCoord.st;
	SetMaterialProps(material, uv);
	vec3 hx = RS_Hex(uv * float(RS_HEX_SCALE));
	float line = 1.0 - smoothstep(0.0, 0.07, hx.x);
	float ch = RS_Hash12(hx.yz);
	float blink = step(0.85, fract(ch * 7.0 + timer * 0.7)) * 0.5;
	float rim = RS_Fresnel(1.8);

	float ang = acos(clamp(dot(RS_WorldNormal(), normalize(RS_SHIELD_HITDIR)), -1.0, 1.0));
	float ph = fract(timer / float(RS_SHIELD_PERIOD));
	float rd = (ang - ph * RS_PI) * 5.0;
	float ring = exp(-rd * rd) * (1.0 - ph);

	float k = float(RS_SHIELD_STRENGTH);
	float amt = clamp((line * (0.35 + 0.65 * rim) + blink * (0.3 + rim) + rim * 0.45 + ring * (0.4 + line)) * k, 0.0, 1.0);
	vec3 col = RS_SHIELD_COLOR * (0.8 + 0.6 * line) + vec3(ring * 0.5);
	RS_Emit(material, min(col, vec3(1.0)), amt);
}
