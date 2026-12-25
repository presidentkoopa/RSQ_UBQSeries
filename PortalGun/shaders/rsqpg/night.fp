// no way through yet: a little night, turning
float h21(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
vec4 ProcessTexel()
{
	vec2 p = (vTexCoord.st - 0.5) * 2.0; float r = length(p), a = atan(p.y, p.x);
	vec3 c = vec3(0.010, 0.011, 0.022);
	for (int i = 0; i < 3; i++)
	{
		float k = float(i) + 1.0, w = a + timer * 0.10 / k + r * 1.6; vec2 q = vec2(cos(w), sin(w)) * r * (5.0 + 4.0 * k) + k * 7.0, id = floor(q); float s = h21(id);
		vec2 o = fract(q) - 0.5; float dot_ = step(max(abs(o.x), abs(o.y)), 0.07 + 0.05 * s) * step(0.80, s);
		c += dot_ * mix(vec3(0.55, 0.85, 0.90), vec3(1.0, 0.62, 0.36), step(0.93, s)) * (0.55 + 0.45 * sin(timer * 2.0 + s * 40.0));
	}
	return vec4(c, 1.0);
}
