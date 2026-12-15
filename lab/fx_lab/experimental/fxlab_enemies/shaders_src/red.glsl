// RED: rage. A heartbeat (two thumps) pumps red light through the red parts, veins flare, the outline burns.
void LT_Look(inout Material m, vec2 uv, vec2 ts, vec2 px)
{
	float t = fract(timer * (1.1 + 1.1 * LT_State));   // berserk: the heart races
	float beat = exp(-t * 14.0) + 0.6 * step(0.22, t) * exp(-(t - 0.22) * 14.0);
	float redness = clamp((m.Base.r - max(m.Base.g, m.Base.b)) * 2.5, 0.0, 1.0);
	float veins = LT_Ridge(LT_Noise(px / 6.0), 8.0) * redness;
	float e = LT_Edge(uv, ts, 1.5);
	float rage = LT_State;
	LT_Emit(m, vec3(1.0, 0.12, 0.05), max(redness * (0.15 + 0.45 * beat + 0.4 * rage), e * (0.2 + 0.6 * beat + 0.3 * rage)));
	LT_Emit(m, vec3(1.0, 0.25, 0.05), rage * (0.18 + 0.22 * beat));   // berserk: the whole body runs hot
	LT_Emit(m, vec3(1.0, 0.45, 0.2), veins * (0.3 + 0.7 * beat));
}
