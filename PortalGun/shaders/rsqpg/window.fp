// A HOLE, NOT A PICTURE. For every dot: which way does this eye look through it? That way is looked up in what the other portal's wide lens sees.
const float LENS = 1.73205;            // tan(120 / 2)
const float FAR_ = 288.0;              // where what is behind it is taken to be, map units
const vec2 HALF_ = vec2(24.0, 36.0);
float h21(vec2 p) { p = fract(p * vec2(123.34, 456.21)); p += dot(p, p + 45.32); return fract(p.x * p.y); }
vec4 ProcessTexel()
{
	vec2 uv = vTexCoord.st;
	vec3 st = vec3(1.0, 1.0, 1.2);                       // a map is drawn a fifth taller than it is written
	vec3 P = pixelpos.xzy, E = uCameraPos.xzy, N = normalize(vWorldNormal.xzy), U = vec3(0.0, 0.0, 1.0);
	if (abs(N.z) > 0.7)
	{
		vec2 ux = dFdx(uv), uy = dFdy(uv); vec3 px = dFdx(P), py = dFdy(P);
		vec3 q = -(py * ux.x - px * uy.x) * sign(ux.x * uy.y - ux.y * uy.x);
		U = abs(q.x) > abs(q.y) ? vec3(sign(q.x), 0.0, 0.0) : vec3(0.0, sign(q.y), 0.0);
	}
	vec3 R = cross(-N, U), d = (P - E) * st;
	float f = max(-dot(d, N), 0.001);
	vec2 at = vec2(uv.x - 0.5, 0.5 - uv.y) * 2.0 * HALF_, way = vec2(dot(d, R), dot(d, U)) / f;
	vec2 t = way + at / FAR_;
	// (a camera picture is stored bottom first)
	vec2 s = clamp(vec2(0.5 + t.x / (2.0 * LENS), 0.5 + t.y / (2.0 * LENS)), 0.002, 0.998);
	vec3 c = getTexel(s).rgb;
	// past the edge of what the lens sees: night
	float  beyond = max(abs(t.x), abs(t.y)) / LENS;
	float b = atan(length(t)) * 6.0; vec2 q = vec2(atan(t.y, t.x) * 9.0, b * 3.0), id = floor(q), o = fract(q) - 0.5;
	vec3 night = vec3(0.012, 0.014, 0.028) + step(max(abs(o.x), abs(o.y)), 0.07) * step(0.80, h21(id)) * vec3(0.5, 0.7, 0.75);
	c = mix(c, night, smoothstep(0.86, 1.0, beyond));
	return vec4(c, 1.0);
}
