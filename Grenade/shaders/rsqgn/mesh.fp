// mesh.fp -- RSQ Grenade: PS1 / Saturn mesh transparency on Smoke's burst (zscript/rsqgn/vx.zs; owner 2026-12-15). Each
// 2x2 cell of the picture is drawn or not, by the PS1's 4x4 dither table against how solid the smoke is there (no
// blending: the see-through is the holes); the grey cut to 4 steps. In texture space, so the mesh holds still on it.
// Engine inputs (QZD 17.3): vTexCoord, tex, getTexel (shaders/glsl/main.fp:185).

float RSQ_Dither(vec2 g)
{
	const float D[16] = float[16](-4.0, 0.0, -3.0, 1.0, 2.0, -2.0, 3.0, -1.0, -3.0, 1.0, -4.0, 0.0, 3.0, -1.0, 2.0, -2.0);
	int i = int(mod(g.y, 4.0)) * 4 + int(mod(g.x, 4.0));
	return D[i];
}

vec4 ProcessTexel()
{
	vec2 sz = vec2(textureSize(tex, 0));
	vec2 g = floor(vTexCoord.st * sz / 2.0);
	vec4 t = getTexel((g + 0.5) * 2.0 / sz);
	float th = (RSQ_Dither(g) + 4.5) / 8.0;
	t.a = t.a > th ? 1.0 : 0.0;
	t.rgb = floor(t.rgb * 4.0) / 4.0 + 0.08;
	return t;
}
