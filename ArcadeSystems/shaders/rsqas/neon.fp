// RSQ Arcade Systems: THE FURNITURE'S LIGHT (owner 2026-12-23 01:12: "GITD shader the hell out of it"). Pictures: tools/arcade/forge/glow.py.
// Engine inputs as RSQ Droplets' shaders (GZDoom 4.14 main.fp): vTexCoord, pixelpos, timer, Material. Floats carry a dot everywhere: GLSL ES 3.10.
float RSQAS_H(float n) { return fract(sin(n * 91.345) * 47453.5453); }

void SetupMaterial(inout Material material)
{
	vec2 uv = vTexCoord.st;
	vec4 c = getTexel(uv);
	vec3 g = texture(glowmask, uv).rgb;
	vec3 s = texture(spill, uv).rgb;
	float t = timer;
	// a slow swell that runs through the room, so neighbours breathe together and never in step
	float swell = 0.5 + 0.5 * sin(dot(pixelpos.xyz, vec3(0.045, 0.06, 0.037)) - t * 1.7);
	// tired stretches: now and then one stutters for a moment
	float who = floor(g.g * 9.0);
	float spell = step(0.80, RSQAS_H(floor(t * 0.55) + who * 7.3));
	float beat = step(0.45, RSQAS_H(floor(t * 11.0) + who * 3.1));
	float tired = smoothstep(0.64, 0.70, g.g) * spell;
	float tube = (0.90 + 0.18 * swell) * mix(1.0, 0.45 + 0.55 * beat, tired);
	// veins: light climbs from the root
	float climb = 0.5 + 0.5 * sin(pixelpos.y * 0.20 - t * 1.9 + g.g * 5.0);
	float vein = 0.42 + 0.85 * climb * climb * climb;
	float isVein = step(0.3, g.b) * step(g.b, 0.7);
	float isWheel = step(0.7, g.b);
	float L = mix(tube, vein, isVein);
	vec3 col = c.rgb;
	// the colour wheel: its colours walk round
	float a = t * 0.6 + g.g * 2.0;
	vec3 walk = clamp(vec3(dot(c.rgb, vec3(0.333)) + 0.55 * cos(a), dot(c.rgb, vec3(0.333)) + 0.55 * cos(a - 2.094), dot(c.rgb, vec3(0.333)) + 0.55 * cos(a + 2.094)), 0.0, 1.0);
	col = mix(col, walk, isWheel * g.r * 0.75);
	col = mix(col, col * L + col * col * max(L - 0.9, 0.0) * 0.9, g.r);
	// what the tubes throw on the rest of it
	col += s * (0.22 + c.rgb) * mix(0.84 + 0.30 * swell, 0.55 + 0.75 * climb, isVein);
	material.Base = vec4(min(col, vec3(1.0)), c.a);
}
