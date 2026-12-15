// BLUE: zap. Two jagged arcs jump across the body in bursts, white-hot cores; the outline crackles blue.
void LT_Look(inout Material m, vec2 uv, vec2 ts, vec2 px)
{
	float ep = floor(timer * 14.0);                                  // the arcs re-roll 14 times a second
	float burst = max(step(0.4, LT_Hash(vec2(floor(timer * 3.0), 1.7))), LT_State); // in bursts; charging an attack: always on
	float core = 0.0;
	float halo = 0.0;
	for (int i = 0; i < 2; i++)
	{
		float fi = float(i);
		float base = ts.y * (0.15 + 0.7 * LT_Hash(vec2(ep, fi + 3.1)));
		float wob = (LT_Noise(vec2(px.x / 4.0, ep * 1.3 + fi * 9.0)) - 0.5) * ts.y * 0.4;
		float d = abs(px.y - base - wob);
		core = max(core, 1.0 - smoothstep(0.0, 1.2, d));
		halo = max(halo, 1.0 - smoothstep(0.0, 5.0, d));
	}
	core *= burst;
	halo *= burst;
	float e = LT_Edge(uv, ts, 1.5);
	LT_Emit(m, vec3(0.25, 0.5, 1.0), max(halo * (0.35 + 0.3 * LT_State), e * (0.3 + 0.4 * burst + 0.3 * LT_State)));
	LT_Emit(m, vec3(0.5, 0.75, 1.0), LT_State * 0.22 * (0.6 + 0.4 * sin(timer * 40.0)));   // charging: the whole body hums
	LT_Emit(m, vec3(0.85, 0.95, 1.0), core);
}
