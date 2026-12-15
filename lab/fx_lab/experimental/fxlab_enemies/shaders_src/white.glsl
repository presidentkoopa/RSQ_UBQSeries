// WHITE: boss gold. A pulsing gold rim, warm light, and a glint sweeping across every three seconds.
void LT_Look(inout Material m, vec2 uv, vec2 ts, vec2 px)
{
	float e = LT_Edge(uv, ts, 2.0);
	m.Base.rgb = mix(m.Base.rgb, m.Base.rgb * vec3(1.08, 1.0, 0.85), 0.5);
	LT_Emit(m, vec3(1.0, 0.82, 0.35), e * (0.7 + 0.3 * sin(timer * (2.2 + 6.0 * LT_State))));
	LT_Emit(m, vec3(1.0, 0.9, 0.6), LT_State * 0.2);   // attacking: it lights up gold
	float diag = (px.x / ts.x + px.y / ts.y) * 0.5;
	float glint = 1.0 - smoothstep(0.0, 0.05, abs(diag - (fract(timer / 3.0) * 2.0 - 0.5)));
	LT_Emit(m, vec3(1.0, 0.95, 0.8), glint * 0.6);
}
