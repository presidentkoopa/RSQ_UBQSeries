// ABYSS: phasing. Violet scanlines crawl up, a phase band sweeps down and screen-doors the body (texel dither,
// no blending, the same holes in both eyes), stars twinkle in its dark parts.
void LT_Look(inout Material m, vec2 uv, vec2 ts, vec2 px)
{
	float y = px.y / ts.y;
	float band = 1.0 - smoothstep(0.0, 0.07, abs(y - (fract(timer / 2.6) * 1.4 - 0.2)));
	// its second life: a second band sweeping up, and the body half gone
	band = max(band, LT_State * (1.0 - smoothstep(0.0, 0.09, abs(y - (1.2 - fract(timer / 1.7) * 1.4)))));
	if (band > 0.5 && mod(floor(px.x) + floor(px.y), 2.0) > 0.5) discard;
	float scan = step(0.75, fract((px.y + timer * 10.0) / 4.0));
	float l = LT_Luma(m.Base.rgb);
	float s = LT_Hash(px + 3.7);
	float star = step(0.985, s) * (1.0 - smoothstep(0.15, 0.45, l)) * (0.5 + 0.5 * sin(timer * 3.0 + s * 60.0));
	m.Base.rgb = mix(m.Base.rgb, m.Base.rgb * vec3(0.6, 0.5, 1.15), (0.5 + 0.35 * LT_State) * (1.0 - LT_Keep(m)));
	LT_Emit(m, vec3(0.55, 0.35, 1.0), max(scan * 0.25, band * 0.6));
	LT_Emit(m, vec3(0.9, 0.9, 1.0), star);
}
