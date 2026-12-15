// GREEN: acid. Drips run down the body in thin columns, bright at the head; the light parts glisten toxic.
void LT_Look(inout Material m, vec2 uv, vec2 ts, vec2 px)
{
	float col = floor(px.x / 2.0);
	float h = LT_Hash(vec2(col, 7.0));
	float speed = 7.0 + 11.0 * h;                       // texels a second
	float len = 0.25 + 0.3 * LT_Hash(vec2(col, 3.0));   // part of the 36-texel period
	float ph = fract((px.y - timer * speed) / 36.0 + h * 5.0);
	float drip = step(0.5, h) * smoothstep(1.0 - len, 1.0, ph);
	vec3 acid = mix(vec3(0.15, 0.75, 0.05), vec3(0.8, 1.0, 0.35), drip * drip * drip);
	drip = min(1.0, drip * (1.0 + 0.9 * LT_State) + LT_State * 0.25 * step(0.5, h) * step(0.6, ph));   // attacking: the acid boils over
	LT_Emit(m, acid, drip * 0.85);
	float sheen = smoothstep(0.5, 0.9, LT_Luma(m.Base.rgb)) * (0.5 + 0.5 * sin(timer * 2.2 + px.y * 0.15));
	LT_Emit(m, vec3(0.45, 1.0, 0.2), sheen * 0.3);
}
