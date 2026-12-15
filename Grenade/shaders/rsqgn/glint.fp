// glint.fp -- RSQ Grenade: the glint sweeping across Freeze's ice crystals and shards (zscript/rsqgn/vx.zs; owner
// 2026-12-15). A white band two pixels wide crosses the frame on the diagonal, 30 pixels a second, whole pixels only.
// Engine inputs (QZD 17.3): vTexCoord, tex, timer (seconds x Speed), getTexel (shaders/glsl/main.fp:185).

vec4 ProcessTexel()
{
	vec4 t = getTexel(vTexCoord.st);
	vec2 sz = vec2(textureSize(tex, 0));
	vec2 p = floor(vTexCoord.st * sz);
	float b = mod(p.x + p.y - floor(timer * 30.0), 34.0);
	if (b < 4.0 && t.a > 0.5) t.rgb = vec3(1.0);
	return t;
}
