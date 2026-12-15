// FIREBLU: twin flame, in RSQ Monsters' FireBlu colours: the ladder's blue (LT_COL, #28A0DC) on one side and the red of
// the kit's FireBlu stripes (TRNSLATE rs_bdtier_fireblu) on the other. No orange.
void LT_Look(inout Material m, vec2 uv, vec2 ts, vec2 px)
{
	float e = LT_Edge(uv, ts, 2.0);
	float side = smoothstep(0.35, 0.65, px.x / ts.x);
	vec3 c = mix(vec3(0.975, 0.28, 0.295), LT_COL, side);
	float fl = 0.6 + 0.4 * LT_Noise(vec2(px.y / 3.0 + timer * 7.0, side * 7.0));
	LT_Emit(m, c, e * fl * (1.0 + 0.6 * LT_State));
	LT_Emit(m, c, LT_State * 0.3 * LT_Noise(vec2(px.x / 3.0, px.y / 3.0 + timer * 6.0)));   // attacking: flames run inside
	LT_Emit(m, c, 0.1 * (0.5 + 0.5 * sin(timer * 2.5 + side * 3.14159)));
}
