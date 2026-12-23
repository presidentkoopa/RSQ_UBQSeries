// RSQ Arcade Systems: a neon drink. Its picture (tools/arcade/forge/bar_print.py glasses): u under 0.5 is the glass's lines, over it the drink, foot to top.
float RSQAS_H(vec2 p) { return fract(sin(dot(p, vec2(41.31, 289.17))) * 43758.5453); }

void SetupMaterial(inout Material material)
{
	vec2 uv = vTexCoord.st;
	vec4 c = getTexel(uv);
	float swell = 0.5 + 0.5 * sin(pixelpos.y * 0.9 + pixelpos.x * 0.11 + pixelpos.z * 0.13 - timer * 2.3);
	vec3 col = c.rgb * (0.86 + 0.22 * swell);
	if (uv.x > 0.55)
	{
		float h = clamp((uv.x - 0.62) / 0.30, 0.0, 1.0);          // how far up the drink
		vec2 q = vec2(uv.y * 9.0, h * 5.0 - timer * 0.55);        // bubbles going up
		vec2 id = floor(q);
		vec2 f = fract(q) - vec2(0.25 + 0.5 * RSQAS_H(id), 0.5);
		float b = smoothstep(0.17, 0.05, length(f * vec2(0.8, 1.0))) * step(0.55, RSQAS_H(id + 3.7));
		col += (c.rgb + vec3(0.12)) * b * 1.1 * step(h, 0.97);
		col += c.rgb * smoothstep(0.75, 1.0, h) * 0.5;            // brighter at its top
	}
	material.Base = vec4(min(col, vec3(1.0)), c.a);
}
