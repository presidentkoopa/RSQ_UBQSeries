// YELLOW: on fire. Flames lick up the lower half (the face stays clear, owner 2026-12-14), orange to white-hot, lighting it from inside.
void LT_Look(inout Material m, vec2 uv, vec2 ts, vec2 px)
{
	float up = 1.0 - px.y / ts.y;                      // 1 at the top of the frame
	float zone = 1.0 - smoothstep(0.2 + 0.18 * LT_State, 0.55 + 0.15 * LT_State, up);   // legs and waist burn; attacking: up to the chest (never the face)
	vec2 q = vec2(px.x / 4.0, px.y / 4.0 + timer * 3.5); // the pattern rises
	float f = LT_Noise(q) * 0.65 + LT_Noise(q * 2.1 + 5.0) * 0.35;
	float heat = f * (0.45 + 0.75 * zone) * zone;
	float flame = smoothstep(0.22, 0.6, heat);
	vec3 fc = mix(vec3(1.0, 0.3, 0.03), vec3(1.0, 0.8, 0.25), smoothstep(0.4, 0.7, heat));
	fc = mix(fc, vec3(1.0, 0.97, 0.85), smoothstep(0.7, 0.9, heat));
	LT_Emit(m, fc, flame * (0.9 + 0.1 * LT_State));
}
