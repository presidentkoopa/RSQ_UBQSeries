// THE TITLE'S THIN LETTERS, GLOWING (owner 2026-12-24 18:24: "titmap font glowing"): the light round them swells and sinks, slowly. The light itself is in the picture (tools/classroom/neon.py)
void SetupMaterial(inout Material material)
{
	vec2 uv = vTexCoord.st;
	vec4 c = getTexel(uv);
	float swell = 0.80 + 0.20 * sin(timer * 1.9 - uv.x * 5.0);
	float core = smoothstep(0.75, 0.98, min(c.r, min(c.g, c.b)));
	material.Base = vec4(c.rgb, c.a * mix(swell, 1.0, core));
}
