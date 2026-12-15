// CYAN: frost. Ice patches creep over the body with a bright frost front, a frosty rim, glinting crystals.
void LT_Look(inout Material m, vec2 uv, vec2 ts, vec2 px)
{
	float l = LT_Luma(m.Base.rgb);
	float n = LT_Noise(px / 6.0);
	float creep = 0.42 + 0.12 * sin(timer * 0.7) - 0.2 * LT_State;   // attacking: the ice spreads
	float ice = smoothstep(creep, creep + 0.15, n) * (1.0 - LT_Keep(m));
	float front = smoothstep(creep, creep + 0.04, n) - smoothstep(creep + 0.05, creep + 0.12, n);
	vec3 icecol = mix(vec3(0.35, 0.7, 0.95), vec3(0.9, 0.98, 1.0), l);
	m.Base.rgb = mix(m.Base.rgb, icecol, ice * 0.7);
	float e = LT_Edge(uv, ts, 1.5);
	LT_Emit(m, vec3(0.7, 0.95, 1.0), max(front * 0.6, e * 0.45));
	float g = LT_Hash(px + floor(timer * 1.5) * 13.0);
	float tw = step(0.985, g) * (0.5 + 0.5 * sin(timer * 9.0 + g * 50.0));
	LT_Emit(m, vec3(1.0), tw * ice);
}
