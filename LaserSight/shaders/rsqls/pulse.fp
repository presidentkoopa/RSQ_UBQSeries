// pulse.fp -- RSQ LaserSight, Visual Flair on Beam: PULSES (owner 2026-12-15 13:58, the approved mockup's row 2).
// Bright packets run down the beam from the muzzle to what it hits, a few at a time: 12 cm long, 135 cm apart, 580 cm a
// second, in 2 cm steps (hard pixels). Their brightness is the beam's own at the muzzle, so Beam Brightness and the
// daylight dimming hold; they fade with the beam, never below a third. The core only (the flair surface wears the clear
// skin).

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
	vec4 t = getTexel(vTexCoord.st);
	float f = rsls_f();
	float m0 = rsls_max(rsls_beam(0.0));
	float x = f * rsls_ratio(m0);                       // fade lengths from the muzzle
	float cell = floor(x * RSLS_FADE / 2.0) * 2.0;      // cm, 2 cm steps
	if (mod(cell - floor(timer * 580.0 / 2.0) * 2.0, 135.0) < 12.0)
	{
		float w = clamp(1.0 - x, 0.0, 1.0);
		t.rgb = max(t.rgb, vec3(1.0, 0.86, 0.78) * m0 * (0.35 + 0.65 * w));
	}
	return t;
}
