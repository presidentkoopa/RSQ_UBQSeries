// RSQ Arcade Systems: THE WORDS THAT RUN ALONG A CARD'S TAPE (zscript/rsqas/roomart.zs PaintedTape). They were a picture a letter, every one moved every tic and
// drawn by itself for each eye. The words are painted once into a canvas, a letter in every 16 by 16 dots, 64 letters to a line, from the canvas's row 16 down; the
// sheet is the tape's own length and one letter high, and this runs the words along it and round again. Two numbers stand in the canvas's top row (poster.zs `top`):
// how many letters the words are, and which way they run. A letter's dark edge is every dot that touches its face, as in its picture (graphics/rsqas/RQCY<nnn>.png).
// The first corner says which way up this driver holds a canvas (poster.fp). Floats carry a dot everywhere: GLSL ES 3.10.
float TapeFace(vec2 dot, bool turned)
{
	vec2 uv = (dot + vec2(0.5)) / vec2(1024.0, 640.0);
	if (turned) uv.y = 1.0 - uv.y;
	vec3 c = textureLod(ink, uv, 0.0).rgb;
	return max(c.r, max(c.g, c.b));
}

void SetupMaterial(inout Material material)
{
	vec3 mark = texture(ink, vec2(0.0156, 0.0054)).rgb;
	bool turned = mark.g > mark.r;
	float my = turned ? 0.9946 : 0.0054;
	vec3 a = floor(texture(ink, vec2(0.2109, my)).rgb * 15.0 + vec3(0.5));
	vec3 b = floor(texture(ink, vec2(0.2734, my)).rgb * 15.0 + vec3(0.5));
	float many = max(a.r * 256.0 + a.g * 16.0 + a.b, 1.0);
	float way = b.r > 7.5 ? 1.0 : -1.0;
	// the tape is 224 long and a letter 7.04 of it: 31.8182 letters; they run 0.45 a tic, 2.2372 letters a second
	float at = mod(vTexCoord.s * 31.8182 - way * 2.2372 * timer, many);
	float j = min(floor(at), many - 1.0);
	vec2 dot = vec2(mod(j, 64.0) * 16.0 + min(floor((at - j) * 16.0), 15.0), 16.0 + floor(j / 64.0) * 16.0 + floor(clamp(vTexCoord.t, 0.0, 0.999) * 16.0));
	if (TapeFace(dot, turned) > 0.3) { material.Base = vec4(1.0, 0.91, 0.251, 1.0); return; }
	float edge = 0.0;
	for (int y = -1; y <= 1; y++) for (int x = -1; x <= 1; x++) edge = max(edge, TapeFace(dot + vec2(float(x), float(y)), turned));
	material.Base = edge > 0.3 ? vec4(0.094, 0.024, 0.039, 1.0) : vec4(0.0);
}
