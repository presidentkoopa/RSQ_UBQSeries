// RSQ Environment -- THE LIVING SKY: THE SKY ANSWERS TO THE SAME NUMBERS AS THE ROOMS (owner 2026-12-18 20:05: "We want to move
// to the environmental mod. you had mentioned a few ideas regarding the skybox so start with that").
// A sky is a picture; what the weather is doing was only ever shown by swapping it for another picture. The rooms
// already read the weather from one texel of RSTLHDR (the field's numbers, zscript/rstl/field.zs HeaderPaint: x0 the
// sky's color, x1 the sun's, x2 red a lightning flash). This gives the sky's own picture the same texel:
//   - LIGHTNING: the flash that lights the floor through a window lights the clouds it came from in the same frame:
//     the picture's bright parts (clouds) most, the dark between them a little, bluish white.
//   - THE HOUR: the picture leans toward the sky's color of the moment (RSQ Environment's "sky.color": night blue,
//     golden dusk, a storm's gray), so a map's own sky follows the time of day too, not only our weather skies.
//   - STARS: where the picture is dark and the hour is dark, small stars, each twinkling on its own count.
//   - THE STRIKE'S SIDE (x9): a bolt that hit somewhere lights the sky most on that side (each bit of sky knows which
//     way it lies from the eye: pixelpos - uCameraPos).
//   - THE SUN AND THE MOON (x10: the sun's angle, height and strength): a disc with a glow where the sun is by day;
//     at night a pale moon with a bitten edge, across the sky from where the sun went down.
//   - A STYLE'S OWN SKY COLORS (owner 2026-12-19 02:18: "i might greenlight your recoloring them"). RECOLORING ONLY: the
//     owner's sky picture is always the picture shown, every animated frame of it. RSTLHDR x14 red: which (x 60),
//     green: how much; x15 and x16: the style's two colors (low and high).
//       1 TINTED     the picture, leaning to the two colors (low sky to high sky)
//       2 TWO-TONE   the picture's own shapes in the two colors: its dark in the first, its light in the second
//     NEVER AGAIN (owner 02:24, on the first cut's "Wire Sky": a black sky with line clouds, a banded sun, a glowing
//     horizon and a dome grid, all drawn here and none of it his): "WHO THE FUCK TOLD YOU TO PULL THAT LOW EFFORT AI
//     80S SYNTHWAVE SHIT ... WHERE THE FUCK ARE MY FUCKING SKYBOXES! MINE!" Nothing is drawn INTO his sky that is not
//     in his picture, and nothing hides it. No synthwave or 80s motifs anywhere in this series.
// With the field off, or without the numbers (no RSQ Environment weather), the picture is drawn as it is.
bool SK_up;
bool SK_Mark(ivec2 at, bool green)
{
	vec3 a = texelFetch(hdrtex, at, 0).rgb;
	return green ? (a.r < 0.1 && a.g > 0.9 && a.b < 0.1) : (a.r > 0.9 && a.g < 0.1 && a.b > 0.9);
}
ivec2 SK_H(int x, int r) { return ivec2(x, SK_up ? r : 255 - r); }

void SetupMaterial(inout Material material)
{
	SetMaterialProps(material, vTexCoord.st);
	SK_up = SK_Mark(ivec2(15, 250), false) && SK_Mark(ivec2(15, 253), true);
	if (!SK_up && !(SK_Mark(ivec2(15, 5), false) && SK_Mark(ivec2(15, 2), true))) return;
	vec3 sw = texelFetch(hdrtex, SK_H(8, 0), 0).rgb;       // x8: red = Living Sky (how much of all this), green = the stars
	if (sw.r <= 0.0) return;
	vec3 sky = texelFetch(hdrtex, SK_H(0, 0), 0).rgb;
	float flash = texelFetch(hdrtex, SK_H(2, 0), 0).r;
	vec3 base = material.Base.rgb;
	float l = max(base.r, max(base.g, base.b));
	vec3 dir = normalize(pixelpos.xyz - uCameraPos.xyz);
	float up = clamp(dir.y, 0.0, 1.0);
	vec3 sm = texelFetch(hdrtex, SK_H(14, 0), 0).rgb;
	int mode = int(sm.r * 255.0 / 60.0 + 0.5);
	float amt = sm.g * sw.r;
	vec3 c1 = texelFetch(hdrtex, SK_H(15, 0), 0).rgb, c2 = texelFetch(hdrtex, SK_H(16, 0), 0).rgb;
	float sl = max(sky.r, max(sky.g, sky.b));
	if (sl > 0.02)
	{
		// the hour: toward the sky's color, and as dark as the hour is
		vec3 hue = sky / sl;
		base = mix(base, base * hue * (0.35 + 0.85 * sl), 0.55 * sw.r);
		// the stars: only where both the picture and the hour are dark
		float night = (1.0 - smoothstep(0.25, 0.6, sl)) * (1.0 - smoothstep(0.08, 0.3, l)) * sw.g;
		if (night > 0.0)
		{
			vec2 g = vTexCoord.st * vec2(220.0, 110.0);
			vec2 c = floor(g);
			float h = fract(sin(dot(c, vec2(127.1, 311.7))) * 43758.5453);
			if (h > 0.985)
			{
				vec2 f = fract(g) - 0.5;
				float tw = 0.6 + 0.4 * sin(timer * (1.5 + 3.0 * fract(h * 57.0)) + h * 400.0);
				base += vec3(0.85, 0.9, 1.0) * (night * tw * smoothstep(0.35, 0.05, length(f)));
			}
		}
	}
	// ---- a style's own sky colors ----
	if (mode == 1 && amt > 0.0)
	{
		vec3 hue = mix(c1, c2, smoothstep(0.0, 0.6, up));
		base = mix(base, hue * (dot(base, vec3(0.3, 0.5, 0.2)) * 1.35), amt);
	}
	else if (mode == 2 && amt > 0.0)
	{
		float g = dot(base, vec3(0.3, 0.5, 0.2));
		vec3 two = mix(c1 * 0.16, c1, smoothstep(0.0, 0.45, g));
		two = mix(two, c2, smoothstep(0.4, 0.95, g));
		two += c2 * (pow(1.0 - up, 6.0) * 0.3);
		base = mix(base, two, amt);
	}
	// lightning: everywhere a little, and most on the strike's own side
	base += vec3(0.72, 0.8, 1.0) * (flash * sw.r * (0.22 + 1.1 * l));
	vec3 st = texelFetch(hdrtex, SK_H(9, 0), 0).rgb;
	if (st.g > 0.0)
	{
		float az = radians(st.r * 360.0);
		float side = max(dot(normalize(dir.xz + vec2(0.0001)), vec2(cos(az), sin(az))), 0.0);
		base += vec3(0.75, 0.83, 1.0) * (st.g * sw.r * pow(side, 5.0) * (0.35 + 0.9 * l) * (1.0 - 0.6 * clamp(dir.y, 0.0, 1.0)));
	}
	// the sun, or at night the moon
	vec3 sn = texelFetch(hdrtex, SK_H(10, 0), 0).rgb;
	float tod = texelFetch(hdrtex, SK_H(11, 0), 0).g * 255.0;
	if (tod > 10.0)
	{
		float sa = radians(sn.r * 360.0), se = radians(max(sn.g * 90.0, 6.0));
		vec3 sd = vec3(cos(sa) * cos(se), sin(se), sin(sa) * cos(se));
		if (tod < 170.0 && sn.b > 0.02)
		{
			float d = dot(dir, sd);
			vec3 sc = texelFetch(hdrtex, SK_H(1, 0), 0).rgb;
			sc = sc / max(max(sc.r, max(sc.g, sc.b)), 0.05);
			base += sc * (sw.r * (smoothstep(0.9990, 0.9994, d) * 1.4 + pow(max(d, 0.0), 180.0) * 0.5 + pow(max(d, 0.0), 12.0) * 0.12 * sn.b));
		}
		else if (tod >= 170.0)
		{
			vec3 md = normalize(vec3(-sd.x, 0.62, -sd.z));
			float d = dot(dir, md);
			vec3 off = normalize(md + vec3(0.012, 0.004, 0.012));
			float disc = smoothstep(0.9993, 0.9996, d) * (1.0 - smoothstep(0.9993, 0.9996, dot(dir, off)) * 0.92);
			base += vec3(0.85, 0.9, 1.0) * (sw.r * (disc * 1.1 + pow(max(d, 0.0), 300.0) * 0.18));
		}
	}
	material.Base.rgb = base;
}
