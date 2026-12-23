// RSQ Arcade Systems: THE NEON ON THE BOWLING WALLS BREATHES (owner 2026-12-23 15:04: "Can the neon pins breathe?"). neon.fp's inputs; pictures: tools/arcade/forge/lanewall.py.
// In, held, out, a rest, as a sleeper does: six seconds. It runs along the wall, so a pin takes its breath from the one before it. Never quite out, and nothing in it is sudden.
void SetupMaterial(inout Material material)
{
	vec2 uv = vTexCoord.st;
	vec4 c = getTexel(uv);
	float g = texture(glowmask, uv).r;
	vec3 s = texture(spill, uv).rgb;
	float along = pixelpos.z * 0.0068 + abs(pixelpos.x - 978.0) * 0.0045;
	float p = fract(timer / 6.0 - along);
	float b = smoothstep(0.0, 0.42, p) * (1.0 - smoothstep(0.50, 0.94, p));
	// the tube: a dull rose of its own color when it is out of breath, white-hot in the middle when it is full
	vec3 lit = c.rgb * (0.34 + 0.78 * b);
	lit += c.rgb * c.rgb * 0.45 * b * b;
	vec3 col = mix(c.rgb, lit, g);
	// what it throws on the steel swells wider than the tube does
	col += s * (0.22 + c.rgb) * (0.18 + 1.25 * b * (0.55 + 0.45 * b));
	material.Base = vec4(min(col, vec3(1.0)), c.a);
}
