// RSQ Arcade Systems: A POKER CARD WHOSE MONSTER BREATHES (owner 2026-12-23 12:27: "they could be animated like that demo cyberdemon was!").
// tools/arcade/cutup/rollfilm.py's alive(), worked out here for each point of the card: 4.6 seconds round. The card itself holds still.
// monster: the card's inside, 102 x 182 of its 116 x 196, and under it a strip: red its head's height, green its feet's, blue over a half: it hangs in the air; the rest its own time.
// Written by hand; the pictures are tools/arcade/forge/poker_cards.py's. Floats carry a dot everywhere: GLSL ES 3.10.
float RSQAS_St(float a, float b, float v) { float t = clamp((v - a) / (b - a), 0.0, 1.0); return t * t * (3.0 - 2.0 * t); }

void SetupMaterial(inout Material material)
{
	const float TAU = 6.2831853;
	vec2 uv = vTexCoord.st;
	vec3 card = getTexel(uv).rgb;
	vec3 plain = getTexel(vec2(0.5, 0.92)).rgb;
	vec3 told = textureLod(monster, vec2(0.5, 0.974), 0.0).rgb;
	vec2 p = uv * vec2(116.0, 196.0);
	float head = told.r * 196.0;
	float tall = max(told.g * 196.0 - head, 10.0);
	float air = step(0.5, told.b);
	float k = fract(told.b * 2.0) * TAU;
	float t = mod(timer, 4.6) * TAU / 4.6;
	float b = sin(t * 2.0 + k);
	float s = sin(t + k);
	float l = sin(t + k - 1.0);
	float x = p.x - 58.0;
	float u = (p.y - head) / tall;
	// in the air: it swells, and rocks from side to side
	vec2 hang = vec2(x * 0.05 * b + 4.5 * s * (1.0 - u), (u - 0.5) * tall * -0.05 * b + 0.03 * tall * s);
	// on its feet: the chest fills, the weight goes over, the head comes after
	float c = (u - 0.36) / 0.16;
	float chest = exp(-c * c);
	float top = 1.0 - RSQAS_St(0.12, 0.30, u);
	vec2 stand = vec2(0.050 * tall * s * (1.0 - RSQAS_St(0.15, 0.95, u)) + x * 0.075 * b * chest + 0.03 * tall * l * top,
		-0.040 * tall * (0.5 + 0.5 * b) * (1.0 - RSQAS_St(0.38, 0.88, u)) + 0.014 * tall * l * top);
	vec2 q = p - mix(stand, hang, air) - vec2(7.0, 7.0);
	q = clamp(q, vec2(0.5, 0.5), vec2(101.5, 181.5));
	vec3 mon = texture(monster, vec2(q.x / 102.0, q.y / 192.0)).rgb;
	// its rank and its rim lie over the monster
	vec3 d = abs(card - plain);
	float over = smoothstep(0.05, 0.16, max(d.r, max(d.g, d.b)));
	vec2 e = step(vec2(7.0, 7.0), p) * step(p, vec2(109.0, 189.0));
	over = max(over, 1.0 - e.x * e.y);
	material.Base = vec4(mix(mon, card, over), 1.0);
}
