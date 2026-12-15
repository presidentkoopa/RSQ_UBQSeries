// WHITE: boss shine, in the ladder's own White (LT_COL, RSQ Monsters' #FFFFFF; never gold). A pulsing white rim, the body
// lifted toward white, and a glint sweeping across every three seconds.
void LT_Look(inout Material m, vec2 uv, vec2 ts, vec2 px)
{
	float e = LT_Edge(uv, ts, 2.0);
	m.Base.rgb = mix(m.Base.rgb, mix(m.Base.rgb, LT_COL, 0.25), 0.5 * (1.0 - LT_Keep(m)));
	LT_Emit(m, LT_COL, e * (0.7 + 0.3 * sin(timer * (2.2 + 6.0 * LT_State))));
	LT_Emit(m, LT_COL, LT_State * 0.2);   // attacking: it lights up white
	float diag = (px.x / ts.x + px.y / ts.y) * 0.5;
	float glint = 1.0 - smoothstep(0.0, 0.05, abs(diag - (fract(timer / 3.0) * 2.0 - 0.5)));
	LT_Emit(m, LT_COL, glint * 0.6);
}
