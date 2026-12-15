// psx.fp -- RSQ Grenade: the PS1 look on Incendiary's new fire (zscript/rsqgn/vx.zs; owner 2026-12-15 12:58: "i'd like
// the fire one to be more psx era pixxelly"). The picture read on a coarse grid (a low-resolution PS1 texture: about 28
// cells across, whatever the frame's size), the PS1's own 4x4 ordered dither on that grid, colour cut to 16 steps and
// alpha to 6. In texture space, so the pattern holds still on the sprite in the headset.
// Engine inputs (QZD 17.3): vTexCoord, tex, getTexel (shaders/glsl/main.fp:185; with a stencil render style getTexel
// gives white and the actor's shade colours it). Floats with a dot: Quest compiles GLSL ES 3.10.

float RSQ_Dither(vec2 g)
{
	// the PS1's dither table (-4 .. 3), row by row
	const float D[16] = float[16](-4.0, 0.0, -3.0, 1.0, 2.0, -2.0, 3.0, -1.0, -3.0, 1.0, -4.0, 0.0, 3.0, -1.0, 2.0, -2.0);
	int i = int(mod(g.y, 4.0)) * 4 + int(mod(g.x, 4.0));
	return D[i];
}

vec4 ProcessTexel()
{
	vec2 sz = vec2(textureSize(tex, 0));
	float cell = max(1.0, floor(max(sz.x, sz.y) / 28.0));
	vec2 g = floor(vTexCoord.st * sz / cell);
	vec4 t = getTexel((g + 0.5) * cell / sz);
	float d = RSQ_Dither(g) / 8.0;
	t.rgb = floor(clamp(t.rgb * 15.0 + d, 0.0, 15.0) + 0.5) / 15.0;
	t.a = floor(clamp(t.a * 6.0 + d, 0.0, 6.0) + 0.5) / 6.0;
	return t;
}
