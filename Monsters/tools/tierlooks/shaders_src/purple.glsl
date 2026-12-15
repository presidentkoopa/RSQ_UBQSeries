// PURPLE: plasma veins. Thin violet-pink veins crawl over the darker skin, a pulse running up them.
void LT_Look(inout Material m, vec2 uv, vec2 ts, vec2 px)
{
	float v1 = LT_Ridge(LT_Noise(px / 7.0 + vec2(0.0, timer * 0.15)), 7.0);
	float v2 = LT_Ridge(LT_Noise(px / 3.5 - vec2(timer * 0.1, 0.0)), 9.0) * 0.6;
	float v = max(v1, v2);
	float wave = 0.5 + 0.5 * sin(px.y * 0.3 + timer * 4.5);
	float dark = 1.0 - smoothstep(0.25, 0.75, LT_Luma(m.Base.rgb));
	LT_Emit(m, mix(vec3(0.55, 0.12, 1.0), vec3(1.0, 0.45, 0.9), wave), v * mix(dark, 1.0, 0.6 * LT_State) * (0.3 + 0.7 * wave) * (1.0 + 0.6 * LT_State));
}
