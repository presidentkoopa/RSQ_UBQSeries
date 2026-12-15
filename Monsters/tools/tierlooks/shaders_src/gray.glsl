// GRAY: stone skin. Desaturated, gritty, with dark cracks. No glow, no motion.
void LT_Look(inout Material m, vec2 uv, vec2 ts, vec2 px)
{
	float keep = LT_Keep(m);
	float l = LT_Luma(m.Base.rgb);
	vec3 stone = vec3(l) * vec3(0.95, 0.97, 1.02) + (LT_Hash(px) - 0.5) * 0.12;
	float crack = (1.0 - smoothstep(0.0, 0.04, abs(LT_Noise(px / 9.0) - 0.5))) * step(0.45, LT_Noise(px / 4.5 + 11.0));
	// hurt: new cracks open as its health goes, and the deep ones glow like a kiln inside
	float deep = (1.0 - smoothstep(0.0, 0.05, abs(LT_Noise(px / 5.0 + 23.0) - 0.5))) * step(1.0 - LT_Crack, LT_Noise(px / 11.0 + 41.0));
	crack = max(crack, deep);
	stone *= 1.0 - crack * 0.65;
	m.Base.rgb = mix(m.Base.rgb, max(stone, vec3(0.0)), 0.88 * (1.0 - keep));
	LT_Emit(m, vec3(1.0, 0.45, 0.1), deep * smoothstep(0.4, 1.0, LT_Crack) * 0.8);
}
