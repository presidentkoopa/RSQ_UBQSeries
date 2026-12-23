// RSQ Arcade Systems: THE INK ON A POSTER (zscript/rsqas/poster.zs). The sheet is clear; what shows is the poster's own canvas, where black is nothing.
// Its corners say which way up this driver holds a canvas: magenta the top, green the foot. Floats carry a dot everywhere: GLSL ES 3.10.
void SetupMaterial(inout Material material)
{
	vec2 uv = vTexCoord.st;
	vec3 m = texture(ink, vec2(0.0156, 0.0054)).rgb;
	if (m.g > m.r) uv.y = 1.0 - uv.y;
	vec3 c = texture(ink, uv).rgb;
	float l = max(c.r, max(c.g, c.b));
	bool on = l > 0.3 && uv.y > 0.0163 && uv.y < 0.9837;
	material.Base = on ? vec4(c / l, 1.0) : vec4(0.0);
}
