// RSQ Arcade Systems: THE CITY'S FIRES, far beyond the road (owner 2026-12-24: the city on fire). Flat sheets that face the window (tools/arcade/boards.py); the fire on them is worked
// out here, slow and heavy, as a great fire far off looks. Drawn added on; black is nothing.
float RSQAS_H(vec2 p) { p = fract(p * vec2(0.1031, 0.1130)); p += dot(p, p.yx + 33.33); return fract((p.x + p.y) * p.x * 7.13); }
float RSQAS_N(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(RSQAS_H(i), RSQAS_H(i + vec2(1.0, 0.0)), f.x), mix(RSQAS_H(i + vec2(0.0, 1.0)), RSQAS_H(i + vec2(1.0, 1.0)), f.x), f.y); }
void SetupMaterial(inout Material material)
{
	vec2 uv = vTexCoord.st;
	float up = 1.0 - uv.y;
	vec2 w = vec2(pixelpos.z, pixelpos.y) * 0.016;
	float t = timer * 0.9;
	float n = RSQAS_N(w + vec2(0.0, -t)) * 0.55 + RSQAS_N(w * 2.1 + vec2(3.0, -t * 1.9)) * 0.30 + RSQAS_N(w * 4.3 + vec2(9.0, -t * 3.1)) * 0.15;
	float side = 1.0 - pow(abs(uv.x * 2.0 - 1.0), 2.2);
	float h = side * (0.35 + 0.95 * n) - up * 1.05 - 0.10;
	float v = smoothstep(0.0, 0.46, h) * smoothstep(0.02, 0.34, up);
	vec3 col = mix(vec3(0.42, 0.05, 0.01), vec3(1.0, 0.36, 0.05), smoothstep(0.05, 0.55, v));
	col = mix(col, vec3(1.0, 0.80, 0.38), smoothstep(0.55, 1.0, v));
	// and the glow it stands in
	float glow = exp(-6.0 * length((uv - vec2(0.5, 0.80)) * vec2(1.0, 0.95))) * 0.34 * (1.0 - smoothstep(0.36, 0.5, length(uv - 0.5)));
	material.Base = vec4(col * v * getTexel(uv).r + vec3(1.0, 0.30, 0.06) * max(glow, 0.0), 1.0);
}
