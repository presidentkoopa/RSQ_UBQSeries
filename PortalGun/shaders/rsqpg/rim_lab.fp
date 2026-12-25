// the lab's edge: cut, even, lit in steps. u goes round, v from the hole outwards
float h21(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
vec4 ProcessTexel()
{
	float u = vTexCoord.s, v = vTexCoord.t, seg = floor(u * 48.0), in_ = fract(u * 48.0);
	float run = fract(u * 2.0 - timer * 0.35), wave = floor((0.5 + 0.5 * sin(run * 6.2832)) * 4.0) / 4.0;
	float line = step(v, 0.30), teeth = step(0.38, v) * step(v, 0.55 + 0.35 * wave) * step(0.18, in_) * step(in_, 0.82);
	float spark = step(0.965, h21(vec2(seg, floor(timer * 9.0)))) * step(0.38, v) * step(v, 0.98) * step(0.18, in_) * step(in_, 0.82);
	vec3 c = mix(vec3(0.02, 0.55, 0.52), vec3(0.72, 1.0, 0.95), step(v, 0.17)); c = mix(c, vec3(0.10, 0.80, 0.74), teeth * wave); c = mix(c, vec3(0.8, 1.0, 0.96), spark);
	return vec4(c, max(max(line, teeth * (0.45 + 0.55 * wave)), spark));
}
