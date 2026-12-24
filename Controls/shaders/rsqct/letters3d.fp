// letters.fp for the letters that stand as blocks (tools/classroom/letters.py): the skin's left half is the face, its right half the dark sides; v runs down the letter. The sides take a little of the light
void SetupMaterial(inout Material material)
{
	vec2 uv = vTexCoord.st;
	vec4 c = getTexel(uv);
	float side = step(0.5, uv.x);
	float y = floor(uv.y * 14.0) / 14.0;
	float k = 0.5 - 0.5 * cos(6.2832 * fract(y * 0.95 + timer * 0.42));
	float pale = smoothstep(0.55, 0.85, min(c.r, min(c.g, c.b)));
	vec3 deep = mix(c.rgb * c.rgb * 0.62, vec3(0.30, 0.42, 0.95), pale);
	vec3 hot = mix(c.rgb, vec3(1.0), 0.80);
	vec3 face = k < 0.5 ? mix(deep, c.rgb, k * 2.0) : mix(c.rgb, hot, k * 2.0 - 1.0);
	material.Base = vec4(mix(face, c.rgb * (0.65 + 0.9 * k), side), c.a);
}
