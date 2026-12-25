// Hell's edge: it burns, and it is never the same twice
float h21(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
float n21(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h21(i), h21(i + vec2(1.0, 0.0)), f.x), mix(h21(i + vec2(0.0, 1.0)), h21(i + vec2(1.0, 1.0)), f.x), f.y); }
vec4 ProcessTexel()
{
	float u = floor(vTexCoord.s * 160.0) / 160.0, v = floor(vTexCoord.t * 14.0) / 14.0, a = u * 6.2832; vec2 c = vec2(cos(a), sin(a));
	float n = n21(c * 7.0 + vec2(timer * 0.4, -timer * 0.7) + v * 1.5) * 0.65 + n21(c * 17.0 - vec2(timer * 1.3, timer * 0.5) + v * 4.0) * 0.35;
	float h = 1.0 - v * 1.05 + (n - 0.5) * 1.25; if (v < 0.16) h = max(h, 0.95);
	float s = floor(clamp(h, 0.0, 1.0) * 5.0);
	vec3 col = s >= 4.0 ? vec3(1.0, 0.86, 0.52) : s >= 3.0 ? vec3(1.0, 0.42, 0.10) : s >= 2.0 ? vec3(0.72, 0.09, 0.03) : vec3(0.26, 0.02, 0.02);
	return vec4(col, s >= 1.0 ? (s >= 2.0 ? 1.0 : 0.6) : 0.0);
}
