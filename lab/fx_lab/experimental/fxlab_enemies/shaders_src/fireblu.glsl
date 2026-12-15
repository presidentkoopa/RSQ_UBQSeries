// FIREBLU: twin flame. A two-tone flickering rim: orange fire on one side, blue fire on the other.
void LT_Look(inout Material m, vec2 uv, vec2 ts, vec2 px)
{
	float e = LT_Edge(uv, ts, 2.0);
	float side = smoothstep(0.35, 0.65, px.x / ts.x);
	vec3 c = mix(vec3(1.0, 0.42, 0.06), vec3(0.2, 0.55, 1.0), side);
	float fl = 0.6 + 0.4 * LT_Noise(vec2(px.y / 3.0 + timer * 7.0, side * 7.0));
	LT_Emit(m, c, e * fl * (1.0 + 0.6 * LT_State));
	LT_Emit(m, c, LT_State * 0.3 * LT_Noise(vec2(px.x / 3.0, px.y / 3.0 + timer * 6.0)));   // attacking: flames run inside
	LT_Emit(m, c, 0.1 * (0.5 + 0.5 * sin(timer * 2.5 + side * 3.14159)));
}
