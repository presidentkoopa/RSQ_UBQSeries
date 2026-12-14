// RSQ Looks Test: shared part of every tier shader (build.py puts it at the top of each .fp).
// Engine inputs (QZD 17.3 / GZDoom 4.14 main.fp): vTexCoord, tex, timer, uTextureMode, uAddColor, uObjectColor,
// SetMaterialProps, Material. Floats are written with a dot everywhere: Quest compiles this as GLSL ES 3.10.
// This file defines no light hook, and must never name it, not even in a comment: the engine searches the text.

const float LT_TAU = 6.28318531;

// Texel grid of the frame being drawn. Effects snap to it, so they look like painted pixels.
vec2 LT_Size()
{
	return vec2(textureSize(tex, 0));
}

float LT_Luma(vec3 c)
{
	return dot(c, vec3(0.299, 0.587, 0.114));
}

float LT_Hash(vec2 p)
{
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

// Value noise, no texture read.
float LT_Noise(vec2 p)
{
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = LT_Hash(i);
	float b = LT_Hash(i + vec2(1.0, 0.0));
	float c = LT_Hash(i + vec2(0.0, 1.0));
	float d = LT_Hash(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

// Thin bright lines where the noise crosses 0.5.
float LT_Ridge(float n, float sharp)
{
	return pow(1.0 - abs(n * 2.0 - 1.0), sharp);
}

// Sprite rim: 1 on texels next to the transparent outside, 0 inside. Sprites have no normals, so this replaces
// a fresnel. 4 texture reads, only made for opaque texels.
float LT_Edge(vec2 uv, vec2 ts, float r)
{
	vec2 d = r / ts;
	float a = texture(tex, uv + vec2(d.x, 0.0)).a;
	a = min(a, texture(tex, uv - vec2(d.x, 0.0)).a);
	a = min(a, texture(tex, uv + vec2(0.0, d.y)).a);
	a = min(a, texture(tex, uv - vec2(0.0, d.y)).a);
	return 1.0 - smoothstep(0.2, 0.8, a);
}

// Emissive write: pull Base toward col and raise Bright by the same amount, so the glow shows in a dark room.
void LT_Emit(inout Material m, vec3 col, float amt)
{
	amt = clamp(amt, 0.0, 1.0);
	m.Base.rgb = mix(m.Base.rgb, col, amt);
	m.Bright.rgb = max(m.Bright.rgb, vec3(amt));
}

// How much of this texel is lit by its brightmap (eyes, fire): recolours leave those alone.
float LT_Keep(Material m)
{
	return clamp(max(m.Bright.r, max(m.Bright.g, m.Bright.b)), 0.0, 1.0);
}

// THE SWITCHES. A material shader cannot read a cvar, so RSQ Looks Test's handler writes the switches into every
// sector's additive sprite colour (Sector.SetAdditiveColor, slot sprites): 12 bits, 4 per channel, values 0..15 of
// 255. All looks on is 0, the map's own value. This reads them back and takes the code back out of the texel, so a
// tier monster looks exactly as it would with no code. A channel above 15 is a mapper's own colour: looks stay on.
bool LT_On(inout Material m, int bit)
{
	ivec3 c = ivec3(floor(uAddColor.rgb * 255.0 + 0.5));
	if (c.r > 15 || c.g > 15 || c.b > 15) return true;
	int bits = c.r | (c.g << 4) | (c.b << 8);
	if (bits == 0) return true;
#ifndef SHADER_LITE
	m.Base.rgb = max(m.Base.rgb - uAddColor.rgb * uObjectColor.rgb, vec3(0.0));
#endif
	return (bits & (1 << bit)) == 0;
}

void LT_Look(inout Material m, vec2 uv, vec2 ts, vec2 px);

void SetupMaterial(inout Material material)
{
	SetMaterialProps(material, vTexCoord.st);
	// Stencil, shaded, inverse (invulnerability), fog layer: draw what the engine asked for (the hit flash is a stencil).
	int mode = uTextureMode & 0xffff;
	if (mode == 1 || mode == 3 || mode == 4 || mode == 6 || mode == 7) return;
	// Most of a sprite's quad is empty: no work there.
	if (material.Base.a <= 0.01) return;
	if (!LT_On(material, LT_BIT)) return;
	vec2 ts = LT_Size();
	vec2 px = floor(vTexCoord.st * ts) + 0.5;   // texel centre; y grows downward (top of the frame is 0)
	LT_Look(material, vTexCoord.st, ts, px);
}
