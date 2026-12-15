// BLACK: smoulder. Darker, a smoky rim in the ladder's own Black (LT_COL, RSQ Monsters' #505058; not violet: that reads
// as Purple), slow ember veins glowing up through the skin.
void LT_Look(inout Material m, vec2 uv, vec2 ts, vec2 px)
{
	float keep = LT_Keep(m);
	float e = LT_Edge(uv, ts, 2.0);
	m.Base.rgb *= mix(0.8, 1.0, keep);
	m.Base.rgb = mix(m.Base.rgb, LT_COL * 0.08, e * 0.6 * (1.0 - keep));
	LT_Emit(m, LT_COL, e * 0.25 * (0.6 + 0.4 * sin(timer * 1.3)));
	float r = LT_Ridge(LT_Noise(px / 8.0 + vec2(timer * 0.05, timer * 0.08)), 10.0);
	float glow = 0.5 + 0.5 * sin(timer * 1.2 + px.y * 0.08);
	LT_Emit(m, mix(vec3(0.9, 0.2, 0.02), vec3(1.0, 0.6, 0.15), glow), min(1.0, r * glow * (0.9 + 0.6 * LT_State)));
	LT_Emit(m, LT_COL, LT_State * e * 0.5);   // attacking: embers flare, the rim burns brighter
}
