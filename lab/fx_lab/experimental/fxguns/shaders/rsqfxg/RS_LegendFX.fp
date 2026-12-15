// RS_LegendFX.fp -- RSQ FX Lab: Guns: a gun's standing look, its LegenDoom rarity as the base and its Gun Bonsai
// elements on top (owner 2026-12-15 08:52: "the former"). Built from the lab's RS_GoldShimmer, RS_PlasmaVeins and RS_Frost
// (lab/model_looks/shaders).
// One program for every gun and every combination: QZD shares a material shader between texture blocks with the same
// file and defines (r_data/gldefs.cpp:1491-1499). What differs per block is RSComboTex, a 1x1 texture whose colour says
// which look: R = rarity x 50 (0 none, 1 Common green, 2 Uncommon blue, 3 Rare purple, 4 Epic orange),
// G = veins x 50 (0 none, 1 fire, 2 lightning, 3 both, taking turns), B = creep x 50 (0 none, 1 acid, 2 poison, 3 both).
// Needs: Texture "RSNoiseTex" (tiling grey noise), Texture "RSComboTex" (the combination).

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


vec3 RX_Rarity(int r)
{
	if (r == 1) return vec3(0.314, 1.0, 0.314);
	if (r == 2) return vec3(0.353, 0.549, 1.0);
	if (r == 3) return vec3(0.753, 0.376, 1.0);
	return vec3(1.0, 0.549, 0.118);
}

// the band skin's ramp, in the shader: dark through the colour to near white by the texel's own light
vec3 RX_Ramp(vec3 c, float l)
{
	if (l < 0.72) return c * (0.12 + 0.88 * (l / 0.72));
	return c + (vec3(1.0) - c) * (0.75 * ((l - 0.72) / 0.28));
}

void SetupMaterial(inout Material material)
{
	vec2 uv = vTexCoord.st;
	SetMaterialProps(material, uv);
	vec3 own = material.Base.rgb;
	float l = RS_Luma(own);
	vec3 code = texelFetch(RSComboTex, ivec2(0, 0), 0).rgb * 255.0 / 50.0 + 0.5;
	int rar = int(code.r), vk = int(code.g), ck = int(code.b);

	// ---- the base: the rarity's colour over the gun, with the lab shimmer (RS_GoldShimmer)
	vec3 tint = vec3(1.0);
	if (rar > 0)
	{
		tint = RX_Rarity(rar);
		vec3 band = RX_Ramp(tint, l);
		material.Base.rgb = mix(own, mix(band, min(tint * (0.3 + 1.15 * l), vec3(1.0)), 0.55), 0.8);
		material.Bright.rgb = max(material.Bright.rgb, vec3(0.2));
	}

	// ---- creep (RS_Frost): acid or poison coats the gun in patches behind a bright front, then lets go; both take turns
	if (ck > 0)
	{
		float period = ck == 3 ? 3.0 : (ck == 1 ? 2.5 : 4.0);
		int which = ck == 3 ? 1 + int(mod(floor(timer / period), 2.0)) : ck;
		vec3 cc = which == 1 ? vec3(0.63, 0.13, 0.94) : vec3(0.0, 0.85, 0.2);
		float t = fract(timer / period);
		float level = smoothstep(0.05, 0.6, t) * (1.0 - smoothstep(0.85, 1.0, t)) * 1.1;
		float n = texture(RSNoiseTex, uv * 2.5).r;
		float cover = 1.0 - smoothstep(level - 0.08, level, n);
		float bl = RS_Luma(material.Base.rgb);
		vec3 coat = mix(vec3(bl) * mix(vec3(1.0), cc, 0.6), cc, 0.4) + 0.05;
		material.Base.rgb = mix(material.Base.rgb, min(coat, vec3(1.0)), cover * 0.5);   // half: a substance in patches, never a solid colour that reads as a rarity
		float n2 = texture(RSNoiseTex, uv * 9.0).r;
		float glint = step(0.94, n2) * (0.5 + 0.5 * sin(timer * 6.0 + n2 * 50.0));
		RS_Emit(material, mix(cc, vec3(1.0), 0.5), cover * clamp(RS_Fresnel(2.0) * 0.5 + glint, 0.0, 1.0) * 0.7);
		float front = (1.0 - smoothstep(0.0, 0.03, abs(n - level))) * step(0.02, level);
		RS_Emit(material, cc, front * 0.85);
	}

	// ---- veins (RS_PlasmaVeins): fire or lightning crawls over the dark metal; both take turns every 2 s
	if (vk > 0)
	{
		int which = vk == 3 ? 1 + int(mod(floor(timer / 2.0), 2.0)) : vk;
		vec3 ca = which == 1 ? vec3(1.0, 0.27, 0.0) : vec3(0.0, 0.75, 1.0);
		vec3 cb = which == 1 ? vec3(1.0, 0.85, 0.2) : vec3(0.75, 0.95, 1.0);
		float speed = which == 1 ? 0.12 : 0.35, sharp = which == 1 ? 8.0 : 14.0, pspeed = which == 1 ? 4.18879 : 18.0;
		float tt = timer * speed;
		float n1 = texture(RSNoiseTex, uv * 0.6 + vec2(tt, tt * 0.6)).r;
		float n2 = texture(RSNoiseTex, uv * 1.11 + vec2(0.31 - tt * 0.8, 0.57 + tt * 1.1)).r;
		float n = n1 * 0.65 + n2 * 0.35;
		float vein = pow(1.0 - abs(n * 2.0 - 1.0), sharp);
		float pulse = 0.6 + 0.4 * sin(timer * pspeed - n1 * 12.0);
		float mask = 1.0 - smoothstep(0.25, 0.55, l);
		vec3 col = mix(ca, cb, vein * pulse);
		col = mix(col, vec3(1.0), vein * vein * vein * pulse * 0.6);
		RS_Emit(material, col, clamp(vein * pulse * 1.4, 0.0, 1.0) * mask);
	}

	// ---- the rarity's rim and sweeping glint on top of everything
	if (rar > 0)
	{
		vec3 n = RS_EyeNormal();
		vec3 ep = (ViewMatrix * vec4(pixelpos.xyz, 1.0)).xyz;
		vec2 sd = normalize(vec2(0.8, 0.6));
		float s = dot(n.xy, sd) * 0.7 + dot(ep.xy / max(-ep.z, 1.0), sd) * 2.5;
		float pos = mix(-1.6, 1.6, fract(timer / 1.5));
		float band = exp(-((s - pos) * (s - pos)) / (0.14 * 0.14));
		vec2 cell = floor(uv * 96.0);
		float h = RS_Hash12(cell);
		float sp = step(0.975, h) * pow(0.5 + 0.5 * sin(timer * 5.0 + h * 40.0), 16.0);
		RS_Emit(material, min(tint * 1.3, vec3(1.0)), RS_Fresnel(3.0) * 0.6);
		RS_Emit(material, mix(vec3(1.0), tint, 0.25), clamp(band * 0.9 + sp, 0.0, 1.0));
	}
}
