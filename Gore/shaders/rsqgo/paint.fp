// RSQ Gore: a painted floor tile. The canvas holds blood colours on black; black is no blood.
vec4 ProcessTexel()
{
	vec4 c = texture(bloodtex, vTexCoord.st);
	float m = max(c.r, max(c.g, c.b));
	return vec4(c.rgb, m > 0.03 ? 1.0 : 0.0);
}
