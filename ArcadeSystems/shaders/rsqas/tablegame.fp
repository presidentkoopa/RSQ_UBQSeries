// RSQ Arcade Systems: THE TABLE'S GAME, playing itself. Thirty monsters of the thirteen tiers come down in ranks; one ship, one shot at a time.
// Everything is worked out from the clock, so nothing is kept. game: 13 across, two steps down, 32 x 32 each (tools/arcade/forge/lounge_print.py wax).
const float RSQAS_W = 168.0;
const float RSQAS_T = 220.0;
float RSQAS_H(vec2 p) { return fract(sin(dot(p, vec2(12.99, 78.23))) * 43758.5453); }
float RSQAS_March(float t) { float m = mod(t * 9.0, 88.0); return (m < 44.0 ? m : 88.0 - m) - 22.0; }       // side to side
float RSQAS_Fall(float t) { return min(floor(t * 9.0 / 44.0) * 3.0, 40.0); }
int RSQAS_Col(int k) { int c = k - (k / 6) * 6; c = c * 5 + (k / 6); return c - (c / 6) * 6; }                // the order they are shot in
float RSQAS_Aim(int k, float t) { return RSQAS_W * 0.5 + (float(RSQAS_Col(k)) - 2.5) * 21.0 + RSQAS_March(t); }

void SetupMaterial(inout Material material)
{
	vec2 uv = vTexCoord.st;
	vec4 dirt = getTexel(uv);
	vec2 p = floor(vec2(uv.x * RSQAS_W, uv.y * RSQAS_T));
	float t = mod(timer, 40.0);
	vec3 col = vec3(0.012, 0.006, 0.035);
	// stars falling past
	vec2 sp = vec2(p.x, p.y - floor(timer * 14.0));
	if (RSQAS_H(sp) > 0.9965) col += vec3(0.5, 0.45, 0.8) * RSQAS_H(sp + 1.0);
	const float EACH = 1.15;                                      // seconds a kill
	float kf = (t - 2.0) / EACH;
	int k = int(clamp(floor(kf), 0.0, 29.0));
	float fr = clamp(kf - float(k), 0.0, 1.0);
	float when = 2.0 + float(k + 1) * EACH;                       // when number k dies
	float ox = RSQAS_W * 0.5 + RSQAS_March(t);
	float oy = 30.0 + RSQAS_Fall(t);
	// the ranks
	vec2 cell = vec2((p.x - ox) / 21.0 + 3.0, (p.y - oy) / 23.0);
	int cx = int(floor(cell.x));
	int cy = int(floor(cell.y));
	if (cell.x >= 0.0 && cx < 6 && cell.y >= 0.0 && cy < 5)
	{
		int back = 4 - cy;                                        // the nearest rank goes first
		int n = 0;
		for (int i = 0; i < 6; i++) if (RSQAS_Col(back * 6 + i) == cx) n = back * 6 + i;
		float dies = 2.0 + float(n + 1) * EACH;
		vec2 f = fract(cell);
		if (t < dies)
		{
			int who = cy * 6 + cx;
			who = who - (who / 13) * 13;
			int st = int(mod(floor(t * 2.0) + float(cx + cy), 2.0));
			ivec2 at = ivec2(who * 32 + int(f.x * 32.0), st * 32 + int(f.y * 32.0));
			vec4 m = texelFetch(game, at, 0);
			if (m.a > 0.5) col = m.rgb * 1.15 + 0.03;
		}
		else if (t < dies + 0.30)                                 // it bursts
		{
			vec2 b = (f - 0.5) * 21.0;
			float r = (t - dies) * 46.0;
			float ray = abs(sin(atan(b.y, b.x) * 4.0));
			if (abs(length(b) - r) < 1.6 && ray > 0.4) col = vec3(1.0, 0.85, 0.35);
		}
	}
	// the ship slides under the next one and fires in time to hit it
	float x0 = k > 0 ? RSQAS_Aim(k - 1, when - EACH) : RSQAS_W * 0.5;
	float x1 = RSQAS_Aim(k, when);
	bool over = t > 2.0 + 30.0 * EACH;
	float sx = floor(over ? mix(x1, RSQAS_W * 0.5, smoothstep(0.0, 2.0, t - 2.0 - 30.0 * EACH)) : mix(x0, x1, smoothstep(0.0, 0.55, fr)));
	vec2 s = p - vec2(sx, 204.0);
	if ((abs(s.x) < 7.0 && s.y >= 0.0 && s.y < 4.0) || (abs(s.x) < 4.0 && s.y >= -3.0 && s.y < 0.0) || (abs(s.x) < 1.0 && s.y >= -7.0 && s.y < 0.0)) col = vec3(0.25, 1.0, 0.45);
	if (!over && t > 2.0 && fr > 0.55)
	{
		float ty = 30.0 + RSQAS_Fall(when) + (4.5 - float(k / 6)) * 23.0;
		float by = mix(196.0, ty, (fr - 0.55) / 0.45);
		if (abs(p.x - floor(x1)) < 1.0 && abs(p.y - by) < 5.0) col = vec3(1.0, 1.0, 0.7);
	}
	// the ground, the lives, a score of tier-coloured bars: no words
	if (p.y == 212.0) col = vec3(0.6, 0.3, 1.0);
	if (p.y > 5.0 && p.y < 11.0 && p.x > 8.0 && p.x < 8.0 + float(k) * 5.0 && mod(p.x, 5.0) > 1.0) col = vec3(1.0, 0.35, 0.10);
	for (int i = 0; i < 3; i++) { vec2 v = p - vec2(150.0 - float(i) * 11.0, 8.0); if (abs(v.x) < 4.0 && abs(v.y) < 2.0) col = vec3(0.25, 1.0, 0.45); }
	// an old tube: lines, a soft edge, a roll of brightness, its glass dirty
	col *= 0.80 + 0.20 * step(0.35, fract(uv.y * RSQAS_T));
	vec2 e = uv * 2.0 - 1.0;
	col *= clamp(1.25 - dot(e * e, e * e) * 0.75, 0.0, 1.0) * (1.0 + 0.10 * smoothstep(0.9, 1.0, sin((uv.y + timer * 0.23) * 6.283)));
	material.Base = vec4(min(col * (1.0 - dirt.g) + dirt.rgb * 0.5, vec3(1.0)), 1.0);
}
