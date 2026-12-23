// RSQ Arcade Systems: THE ACE, the cutup rig's cyberdemon (tools/arcade/cutup): 24 frames of him on one sheet, six across and four down, 4.6 seconds round,
// each run into the next. The card itself holds still. monster: tools/arcade/forge/poker_cards.py aces. GLSL ES 3.10.
void SetupMaterial(inout Material material)
{
	vec2 uv = vTexCoord.st;
	vec3 card = getTexel(uv).rgb;
	vec3 plain = getTexel(vec2(0.5, 0.92)).rgb;
	vec2 p = uv * vec2(116.0, 196.0);
	vec2 q = clamp((p - vec2(7.0, 7.0)) / vec2(102.0, 182.0), vec2(0.006, 0.004), vec2(0.994, 0.996));
	float f = mod(timer, 4.6) / 4.6 * 24.0;
	float a = mod(floor(f), 24.0);
	float b = mod(a + 1.0, 24.0);
	vec2 at = vec2(mod(a, 6.0), floor(a / 6.0));
	vec2 to = vec2(mod(b, 6.0), floor(b / 6.0));
	vec3 mon = mix(texture(monster, (at + q) / vec2(6.0, 4.0)).rgb, texture(monster, (to + q) / vec2(6.0, 4.0)).rgb, fract(f));
	vec3 d = abs(card - plain);
	float over = smoothstep(0.05, 0.16, max(d.r, max(d.g, d.b)));
	vec2 e = step(vec2(7.0, 7.0), p) * step(p, vec2(109.0, 189.0));
	over = max(over, 1.0 - e.x * e.y);
	material.Base = vec4(mix(mon, card, over), 1.0);
}
