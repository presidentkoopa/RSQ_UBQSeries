// fire.fp -- RSQ LaserSight, Visual Flair on Beam: FIRE (Gun Bonsai VR's fire element; owner 2026-12-15 13:58, the
// mockup's row 4). Two waves crawl along the beam (the mockup's sin(i * .45 - t * .9) + sin(i * .17 + t * .5), i in 1.9
// cm cells, t in its 33 frames a second): over .8 the beam burns yellow, over 0 orange, else its own colour. Where the
// waves peak (over 1.2) small flames stand on the beam, one cell in three (the mockup's (i + t) % 3), up to 3 beam
// widths, yellow at the foot, red at the tip (the flair's upright plane, RSLS_FLAIR). Steps of whole cells and frames:
// hard pixels.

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

float rsls_fl(float i, float tt) { return sin(i * 0.45 - tt * 0.9) + sin(i * 0.17 + tt * 0.5); }

vec4 ProcessTexel()
{
	float f = rsls_f();
	float m0 = rsls_max(rsls_beam(0.0));
	float x = f * rsls_ratio(m0);
	float w = clamp(1.0 - x, 0.0, 1.0);
	float i = floor(x * RSLS_FADE / 1.9);
	float tt = floor(timer * 33.0);
	float fl = rsls_fl(i, tt);
#ifdef RSLS_FLAIR
	if (fl <= 1.2 || rsls_plane() != 0.0 || mod(i + tt, 3.0) >= 1.0) discard;
	float h = rsls_across() - 0.5;                          // beam widths over the beam's top
	float top = 1.0 + 2.0 * clamp((fl - 1.2) / 0.8, 0.0, 1.0) + floor(rsls_hash(vec2(i, tt)) * 2.0) * 0.5;
	if (h < 0.0 || h > top) discard;
	vec3 col = mix(vec3(1.0, 0.86, 0.24), vec3(1.0, 0.3, 0.06), floor(h / top * 3.0) / 2.0);
	return vec4(col * m0 * max(w, 0.4), 1.0);
#else
	vec4 t = getTexel(vTexCoord.st);
	if (fl > 0.8) t.rgb = vec3(1.0, 0.86, 0.24) * m0 * min(1.0, w + 0.5);
	else if (fl > 0.0) t.rgb = vec3(1.0, 0.47, 0.08) * m0 * w;
	return t;
#endif
}
