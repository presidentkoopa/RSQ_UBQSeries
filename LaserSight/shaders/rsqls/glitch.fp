// glitch.fp -- RSQ LaserSight, Visual Flair on Beam: LOW AMMO (owner 2026-12-15 13:58, the mockup's row 3; RSQ FX Lab:
// Guns' low-ammo glitch, in reds as lab/fx_lab/STYLE.md asks). The beam breaks into 16 cm pieces (the mockup's 44 cm
// read as one piece in the first half metre past the hand, rig 2026-12-15) that re-roll every 2 tics (timer x 17.5):
// about a quarter drop out, a quarter tear 2 or 3 beam widths up, down or to a side, and each flickers red or white. It
// holds at half brightness at least along the whole rod. The core draws the pieces in place; the flair (RSLS_FLAIR)
// draws the torn ones where they tore to.

// ---- RSQ LaserSight beam common (the same block in every beam look; tools/gen_beams.py THE MD3 ROD) ----
// Engine inputs (QZD 17.3): vTexCoord, tex, timer (seconds x Speed), getTexel (shaders/glsl/main.fp:185). Floats with a
// dot: Quest compiles GLSL ES 3.10. The rod's u runs from the strip's texel 0 (the muzzle) to texel 253 (its end), and
// the strip's colours are beam.zs's translation: the hand's colour x brightness x the fade, texel j = j / 253 of the rod.
// The flair's v: 0..0.5 down the upright plane (RSLS_UP over the beam's middle to RSLS_DOWN under it), 0.5..1 across
// the flat one (RSLS_SIDE each side). Units across are beam widths (0.4 cm).
const float RSLS_UP = 4.0;
const float RSLS_DOWN = 14.0;
const float RSLS_SIDE = 4.0;
const float RSLS_FADE = 500.0;   // cm: the default Beam Fade Length; the looks' sizes are in its cm and grow with it

float rsls_f() { return clamp((vTexCoord.s * 256.0 - 0.5) / 253.0, 0.0, 1.0); }          // 0 muzzle .. 1 the rod's end
vec3 rsls_beam(float f) { return getTexel(vec2((0.5 + f * 253.0) / 256.0, 0.5)).rgb; }   // the beam's colour there
float rsls_max(vec3 c) { return max(c.r, max(c.g, c.b)); }
// the rod's length over the fade length, from the strip's two ends (1 when the beam fades out before the rod ends)
float rsls_ratio(float m0)
{
	float m1 = rsls_max(rsls_beam(1.0));
	return m0 > 0.004 ? clamp(1.0 - m1 / m0, 0.02, 1.0) : 1.0;
}
float rsls_hash(vec2 p)
{
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}
// the flair: 0 on the upright plane, 1 on the flat one, and the place across it in beam widths (+ up / one side)
float rsls_plane() { return vTexCoord.t < 0.5 ? 0.0 : 1.0; }
float rsls_across()
{
	float v = vTexCoord.t;
	return v < 0.5 ? RSLS_UP - v * 2.0 * (RSLS_UP + RSLS_DOWN) : -RSLS_SIDE + (v - 0.5) * 4.0 * RSLS_SIDE;
}
// ---- end common ----

vec4 ProcessTexel()
{
	float f = rsls_f();
	float m0 = rsls_max(rsls_beam(0.0));
	float x = f * rsls_ratio(m0);
	float dcm = x * RSLS_FADE;
	float seg = floor(timer * 17.5);
	float piece = floor((dcm + mod(seg * 3.0, 23.0) * 0.7) / 16.0);
	vec2 k = vec2(piece, seg);
	bool drop = rsls_hash(k + vec2(0.0, 0.31)) < 0.28;
	bool tear = !drop && rsls_hash(k + vec2(7.1, 0.0)) < 0.25;
	vec3 col = rsls_hash(k + vec2(3.3, 5.7)) < 0.7 ? vec3(1.0, 0.12, 0.08) : vec3(1.0, 0.78, 0.78);
	float b = m0 * max(1.0 - x, 0.5);
#ifdef RSLS_FLAIR
	if (!tear) discard;
	float side = rsls_hash(k + vec2(1.9, 2.3)) < 0.5 ? 0.0 : 1.0;           // which plane it tore along
	float off = (rsls_hash(k + vec2(4.4, 9.2)) < 0.5 ? 2.0 : 3.0) * (rsls_hash(k + vec2(8.8, 1.1)) < 0.5 ? -1.0 : 1.0);
	if (rsls_plane() != side || abs(rsls_across() - off) > 0.5) discard;
	return vec4(col * b, 1.0);
#else
	if (drop || tear) discard;
	return vec4(col * b, 1.0);
#endif
}
