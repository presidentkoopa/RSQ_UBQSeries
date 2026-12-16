// RSQ Texture Lights: a sheet of painted light. The canvas holds 32 x 32 texels of light (its square root, so the dim
// end keeps its steps), 16 map units each. Four reads and a smooth blend between them turn those squares into soft
// light; the model is drawn additive, so black adds nothing.
vec4 RSTL_T(vec2 p)
{
	return texture(lighttex, clamp(p, vec2(0.5 / 32.0), vec2(1.0 - 0.5 / 32.0)));
}
vec4 ProcessTexel()
{
	vec2 p = vTexCoord.st * 32.0 - 0.5;
	vec2 f = fract(p);
	vec2 b = (floor(p) + 0.5) / 32.0;
	f = f * f * (3.0 - 2.0 * f);
	float d = 1.0 / 32.0;
	vec3 c = mix(mix(RSTL_T(b).rgb, RSTL_T(b + vec2(d, 0.0)).rgb, f.x),
	             mix(RSTL_T(b + vec2(0.0, d)).rgb, RSTL_T(b + vec2(d, d)).rgb, f.x), f.y);
	return vec4(c * c, 1.0);
}
