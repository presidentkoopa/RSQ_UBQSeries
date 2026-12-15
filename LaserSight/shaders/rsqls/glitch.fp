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
	// LOW AMMO, GLITCHY AND SPORADIC (owner 2026-12-15 15:22: "less 'gone' and more 'glitchy and sporadic'"). The beam
	// stays on: a red throb along its whole length. In irregular bursts (2-tic beats, some on, some off, in clumps) it
	// crackles: 6 cm pieces flicker white, hot red or dim, a few small ones break out, and now and then the whole beam
	// stutters out for one beat. The bursts come and go at random, so it never settles into a pattern.
	float f = rsls_f();
	float m0 = rsls_max(rsls_beam(0.0));
	float x = f * rsls_ratio(m0);
	float dcm = x * RSLS_FADE;
	float tk = floor(timer * 35.0);
	float beat = floor(timer * 17.5);
	float b = m0 * max(1.0 - x, 0.5);
	float throb = 0.8 + 0.2 * step(0.5, fract(timer * 3.0));
	vec3 col = vec3(1.0, 0.16, 0.1) * b * throb;
	bool burst = rsls_hash(vec2(beat, 1.3)) < 0.5 && rsls_hash(vec2(floor(timer * 3.0), 7.7)) < 0.7;
	if (burst)
	{
		if (rsls_hash(vec2(beat, 9.1)) < 0.07) discard;                       // the whole beam stutters out
		float piece = floor((dcm + rsls_hash(vec2(beat, 4.2)) * 6.0) / 6.0);
		float r = rsls_hash(vec2(piece, beat));
		if (r < 0.12) discard;                                                 // a small break
		float j = 0.6 + 0.8 * rsls_hash(vec2(piece + 3.0, tk));                // brightness jitter, every tic
		if (r < 0.4) col = vec3(1.0, 0.86, 0.86) * b * j;                      // white
		else if (r < 0.6) col = vec3(1.0, 0.08, 0.04) * min(1.0, b * 1.5) * j; // hot red
		else col = vec3(0.7, 0.08, 0.05) * b * j;                              // dim red
	}
	return vec4(col, 1.0);
}
