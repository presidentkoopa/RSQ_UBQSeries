// BROWN: healer. A green heartbeat rim, and a healing ring that swells out from the chest.
void LT_Look(inout Material m, vec2 uv, vec2 ts, vec2 px)
{
	float e = LT_Edge(uv, ts, 1.5);
	vec2 p = (px - ts * vec2(0.5, 0.45)) / max(ts.x, ts.y);
	float r = length(p);
	float w = fract(timer * 0.55);
	float ring = (1.0 - smoothstep(0.0, 0.05, abs(r - w * 0.7))) * (1.0 - w);
	float beat = pow(0.5 + 0.5 * sin(timer * 3.45), 4.0);
	LT_Emit(m, vec3(0.35, 1.0, 0.45), max(e * (0.25 + 0.55 * beat), ring * 0.55));
}
