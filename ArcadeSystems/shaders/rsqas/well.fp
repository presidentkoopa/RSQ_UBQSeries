// RSQ Arcade Systems: THE TABLE WITH NO BOTTOM. Rings of the thirteen monster tiers' colours going down under its glass, a pentagram turning at the end of it.
// The picture is the dirt on the glass, laid flat: u is the room's x, v runs against its y, 27.2 units across (tools/arcade/forge/lounge_print.py FLAT).
vec3 RSQAS_Tier(int i)
{
	if (i == 0) return vec3(0.84, 0.70, 0.50);
	if (i == 1) return vec3(0.36, 0.95, 0.24);
	if (i == 2) return vec3(0.24, 0.49, 1.00);
	if (i == 3) return vec3(0.82, 0.26, 1.00);
	if (i == 4) return vec3(0.27, 0.93, 1.00);
	if (i == 5) return vec3(0.75, 0.44, 0.20);
	if (i == 6) return vec3(1.00, 0.77, 0.13);
	if (i == 7) return vec3(1.00, 0.42, 0.09);
	if (i == 8) return vec3(0.69, 0.70, 0.75);
	if (i == 9) return vec3(1.00, 0.16, 0.12);
	if (i == 10) return vec3(0.45, 0.26, 1.00);
	if (i == 11) return vec3(0.89, 0.12, 0.48);
	return vec3(1.00, 0.96, 0.87);
}
float RSQAS_Seg(vec2 p, vec2 a, vec2 b) { vec2 e = b - a; vec2 w = p - a; return length(w - e * clamp(dot(w, e) / dot(e, e), 0.0, 1.0)); }

void SetupMaterial(inout Material material)
{
	vec2 uv = vTexCoord.st;
	vec4 dirt = getTexel(uv);
	vec2 p = vec2(uv.x - 0.5, 0.5 - uv.y) * 27.2;
	vec3 look = normalize(pixelpos.xyz - uCameraPos.xyz);
	float down = max(-look.y, 0.12);
	vec2 slide = vec2(look.x, look.z) / down;                        // how far a thing shifts for each unit it lies deeper
	vec3 col = vec3(0.0);
	for (int i = 0; i < 13; i++)
	{
		float d = 1.0 + float(i) * 3.6 + fract(timer * 0.12) * 3.6;  // they sink, and a new one follows
		int k = int(mod(float(i) - floor(timer * 0.12), 13.0));
		vec2 q = p + slide * d;
		float r = length(q);
		float w = 0.22 + d * 0.012;
		float e = abs(r - 12.3);
		float fade = exp(-d * 0.045) * smoothstep(0.0, 3.0, d);
		col += RSQAS_Tier(k) * (smoothstep(w, w * 0.3, e) + 0.20 * exp(-e * 0.9)) * fade;
	}
	vec2 q = p + slide * 47.0;
	float a = timer * 0.35;
	q = vec2(q.x * cos(a) - q.y * sin(a), q.x * sin(a) + q.y * cos(a));
	float e = abs(length(q) - 9.0);
	for (int i = 0; i < 5; i++)
	{
		float b = float(i) * 2.51327;
		e = min(e, RSQAS_Seg(q, 9.0 * vec2(sin(b), cos(b)), 9.0 * vec2(sin(b + 2.51327), cos(b + 2.51327))));
	}
	col += vec3(1.0, 0.12, 0.06) * (smoothstep(0.55, 0.15, e) + 0.35 * exp(-e * 0.7)) * (0.75 + 0.25 * sin(timer * 2.1));
	material.Base = vec4(min(col * (1.0 - dirt.g * 1.6) + dirt.rgb * 0.45, vec3(1.0)), 1.0);
}
