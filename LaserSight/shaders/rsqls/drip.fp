// drip.fp -- RSQ LaserSight, Visual Flair on Beam: ACID (RSLS_ACID) and POISON (RSLS_POISON), Gun Bonsai VR's elements
// (owner 2026-12-15 13:58, the mockup's row 6). Drips fall off the beam: one in each 24 cm (the mockup's one in 70 cm
// left the first half metre past the hand bare, rig 2026-12-15), two beam widths wide and three tall, dropping 13 beam
// widths under it and fading as they go (acid every 0.67 s, poison slower, every second). Acid lime, poison violet: off
// the rarity colours (lab/fx_lab/STYLE.md). The core is the beam as it is (no shader); the drips are on the flair's
// upright plane (RSLS_FLAIR).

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

#ifdef RSLS_POISON
const vec3 RSLS_HEAD = vec3(0.78, 0.3, 1.0);
const vec3 RSLS_TAIL = vec3(0.42, 0.14, 0.6);
const float RSLS_FALL = 1.0;
#else
const vec3 RSLS_HEAD = vec3(0.62, 1.0, 0.16);
const vec3 RSLS_TAIL = vec3(0.3, 0.62, 0.08);
const float RSLS_FALL = 0.67;
#endif

vec4 ProcessTexel()
{
#ifdef RSLS_FLAIR
	float f = rsls_f();
	float m0 = rsls_max(rsls_beam(0.0));
	float x = f * rsls_ratio(m0);
	float c = floor(x * RSLS_FADE / 0.4);                    // 0.4 cm cells: a beam width
	float slot = floor(c / 60.0);
	float c0 = slot * 60.0 + floor(rsls_hash(vec2(slot, 2.0)) * 48.0);
	if (c < c0 || c > c0 + 1.0 || rsls_plane() != 0.0) discard;
	float ph = fract(timer / RSLS_FALL + rsls_hash(vec2(slot, 5.0)));
	float head = -1.0 - floor(ph * 12.0);                    // its top, in whole beam widths under the beam's middle
	float h = rsls_across();
	if (h > head + 0.5 || h < head - 2.5) discard;
	vec3 col = h > head - 1.5 ? RSLS_HEAD : RSLS_TAIL;
	return vec4(col * m0 * (1.0 - 0.7 * ph) * max(1.0 - x, 0.3), 1.0);
#else
	// on the beam itself (no sheets, owner 2026-12-15 15:11): blobs of the element's colour sliding down the beam, 2 cm
	// long, one per 12 cm, falling toward the muzzle's far end at the drip pace
	vec4 t = getTexel(vTexCoord.st);
	float f2 = rsls_f();
	float m2 = rsls_max(rsls_beam(0.0));
	float x2 = f2 * rsls_ratio(m2);
	float cm = x2 * RSLS_FADE - timer * 30.0;
	float k2 = mod(cm, 12.0);
	if (k2 < 2.0) t.rgb = (k2 < 1.0 ? RSLS_HEAD : RSLS_TAIL) * m2 * max(1.0 - x2, 0.35);
	return t;
#endif
}
