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
	// lightning
	base += vec3(0.72, 0.8, 1.0) * (flash * sw.r * (0.22 + 1.1 * l));
	material.Base.rgb = base;
}
