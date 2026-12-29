// RSQ Arcade Systems: THE RADIO'S OSCILLOSCOPE AND ITS METER (zscript/rsqas/radio.zs Wave). They were 174 pictures, each moved or changed every tic and drawn by itself
// for each eye; they are drawn here, on one clear sheet over the panel, from a few numbers the radio writes into the top row of a canvas every tic: the song's time,
// the meter's time, how loud the song was at six moments for the line and five for the meter, and whether the song is ours. A number is a color of three parts, each
// one of sixteen steps. The first corner says which way up this driver holds a canvas (poster.fp). The panel is 1740 by 1100; the sheet is its 80..1660 by 40..1040.
// Every angle is in degrees, as the script's were. Floats carry a dot everywhere: GLSL ES 3.10.
float RadioSin(float deg) { return sin(radians(deg)); }
vec3 RadioRead(float x, float y) { return floor(texture(ink, vec2(x, y)).rgb * 15.0 + vec3(0.5)); }
float RadioPick(vec3 a, vec3 b, float i) { return i < 0.5 ? a.r : i < 1.5 ? a.g : i < 2.5 ? a.b : i < 3.5 ? b.r : i < 4.5 ? b.g : b.b; }
float RadioLine(float i, float t, float ours, vec3 wa, vec3 wb)
{
	float m = i - 65.0;
	float wide = 0.35 + 0.65 * cos(radians(m * 180.0 / 130.0));
	float a = ours > 0.5 ? 0.08 + 0.92 * RadioPick(wa, wb, floor(abs(m) / 12.0)) / 9.0 : 0.45 + 0.20 * RadioSin(t * 13.0) + 0.15 * RadioSin(t * 5.1 + 40.0);
	return 72.0 * a * wide * (0.62 * RadioSin(i * 23.5 + t * 23.0) + 0.38 * RadioSin(i * 50.5 - t * 37.0));
}

void SetupMaterial(inout Material material)
{
	vec3 mark = texture(ink, vec2(0.0156, 0.0054)).rgb;
	float my = mark.g > mark.r ? 0.9946 : 0.0054;
	vec3 n0 = RadioRead(0.2109, my), n1 = RadioRead(0.2734, my);
	vec3 wa = RadioRead(0.3359, my), wb = RadioRead(0.3984, my), ma = RadioRead(0.4609, my), mb = RadioRead(0.5234, my);
	float t = n0.r * 256.0 + n0.g * 16.0 + n0.b, tm = n1.r * 256.0 + n1.g * 16.0 + n1.b;
	float ours = mb.b;
	vec2 p = vec2(80.0 + vTexCoord.s * 1580.0, 40.0 + vTexCoord.t * 1000.0);
	vec3 col = vec3(0.0);
	float on = 0.0;
	if (p.y > 44.0 && p.y < 212.0 && p.x >= 90.0 && p.x < 1650.4)
	{
		// the line: piece i goes from the line's height at i to its height at i + 1, 3 over and under; it is 12.4 wide and the next begins 12 on
		float b = floor((p.x - 90.0) / 12.0);
		for (int k = 0; k < 2; k++)
		{
			float i = b - float(k);
			if (i < 0.0 || i > 129.0 || p.x > 90.0 + i * 12.0 + 12.4) continue;
			float y0 = RadioLine(i, t, ours, wa, wb), y1 = RadioLine(i + 1.0, t, ours, wa, wb);
			if (p.y >= 128.0 + min(y0, y1) - 3.0 && p.y <= 128.0 + max(y0, y1) + 3.0) { col = vec3(1.0, 0.8, 0.376); on = 1.0; }
		}
	}
	else if (p.y >= 911.0 && p.y < 1029.0 && p.x >= 345.0 && p.x < 1401.0)
	{
		// the meter: 44 columns 24 apart and 18 wide, ten lamps each, 9 high and 12 apart; two red, two yellow, six green, from the top
		float c = floor((p.x - 345.0) / 24.0), fx = p.x - 345.0 - c * 24.0;
		float ry = p.y - 911.0, lamp = floor(ry / 12.0), fy = ry - lamp * 12.0;
		if (fx < 18.0 && lamp < 9.5 && fy < 9.0)
		{
			float v = ours > 0.5 ? RadioPick(ma, mb, mod(c, 5.0)) / 9.0 : 0.60 + 0.25 * RadioSin(tm * 13.0) * RadioSin(tm * 3.1);
			v *= 0.62 + 0.24 * RadioSin(c * 47.0 + tm * 9.0) + 0.20 * RadioSin(c * 13.0 - tm * 5.0);
			float lit = clamp(floor(v * 11.0), 1.0, 10.0);
			vec3 hue = lamp < 1.5 ? vec3(1.0, 0.239, 0.137) : lamp < 3.5 ? vec3(1.0, 0.918, 0.22) : vec3(0.239, 1.0, 0.357);
			col = 9.0 - lamp < lit ? hue : hue * 0.098;
			on = 1.0;
		}
	}
	material.Base = vec4(col, on);
}
