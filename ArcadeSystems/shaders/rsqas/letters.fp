// THE ARCADE LETTERS, ALIVE (owner 2026-12-24 18:24: "life and animation to our arcade vont? scrolling up horiztoial gradiant"): bands of light climb through the letters, deep colour, colour,
// white hot, and now and then a glint runs across. The letter's own colour is its picture's; its dark edge stays as it is. Written by tools/classroom/neon.py's side; the staff roll of
// RSQ Arcade Systems has the same file. GZDoom 4.14 main.fp: vTexCoord, timer, Material. Floats carry a dot everywhere: GLSL ES 3.10.
void SetupMaterial(inout Material material)
{
	vec2 uv = vTexCoord.st;
	vec4 c = getTexel(uv);
	float lum = max(c.r, max(c.g, c.b));
	float face = smoothstep(0.22, 0.42, lum);
	float y = floor(uv.y * 16.0) / 16.0;                      // in steps, as an old board's palette turns
	float k = 0.5 - 0.5 * cos(6.2832 * fract(y * 0.95 + timer * 0.42));
	float pale = smoothstep(0.55, 0.85, min(c.r, min(c.g, c.b)));
	vec3 deep = mix(c.rgb * c.rgb * 0.62, vec3(0.30, 0.42, 0.95), pale);
	vec3 hot = mix(c.rgb, vec3(1.0), 0.80);
	vec3 col = k < 0.5 ? mix(deep, c.rgb, k * 2.0) : mix(c.rgb, hot, k * 2.0 - 1.0);
	float g = fract(timer * 0.17) * 3.4 - 0.7;                // the glint, once in six seconds
	col += vec3(0.55) * (1.0 - smoothstep(0.0, 0.05, abs(uv.x + (1.0 - uv.y) * 0.10 - g)));
	material.Base = vec4(mix(c.rgb, min(col, vec3(1.0)), face), c.a);
}
