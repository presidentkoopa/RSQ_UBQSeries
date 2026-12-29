// RSQ Arcade Systems: WORDS PAINTED IN THEIR OWN COLORS (zscript/rsqas/poster.zs Text; the lane boards of handler.zs, the middle card of roomart.zs). As the ink
// on a poster (poster.fp), but a color is shown as it was painted, so a letter keeps the darker shade under its face and a dim mark stays dim. Black is nothing.
// The canvas's corners say which way up this driver holds it: magenta the top, green the foot. Floats carry a dot everywhere: GLSL ES 3.10.
void SetupMaterial(inout Material material)
{
	vec2 uv = vTexCoord.st;
	vec3 m = texture(ink, vec2(0.0156, 0.0054)).rgb;
	if (m.g > m.r) uv.y = 1.0 - uv.y;
	vec3 c = texture(ink, uv).rgb;
	bool on = max(c.r, max(c.g, c.b)) > 0.08 && uv.y > 0.0163 && uv.y < 0.9837;
	material.Base = on ? vec4(c, 1.0) : vec4(0.0);
}
