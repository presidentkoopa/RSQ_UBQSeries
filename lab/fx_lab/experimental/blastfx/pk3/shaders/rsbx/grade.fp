// RSQ BlastFX screen grade, in Doom's own palette moods. Colour only (VR: no vignette, warp or aberration). Every term
// is 0 when unused, and the pass is off whenever nothing shows (handler.zs RenderOverlay).
//   sxFlash / sxAge   a blast: Doom's fire ramp in palette-like steps, white, yellow, orange, red, by tics since it went off
//   sxDrain / sxPulse DOWN: the scene drains toward Doom's pain red, beating like a heart (lub-dub) with the clock
//   sxUp / sxUpAge    the revive: soulsphere blue, then white, then Doom's bonus gold
//   sxFail            the DOWN failing: down to black and red
// GLSL ES 3.10: every float written with a dot.
vec3 fireRamp(float age)
{
	if (age < 2.0) return vec3(1.0, 1.0, 0.92);
	if (age < 4.0) return vec3(1.0, 0.86, 0.30);
	if (age < 7.0) return vec3(1.0, 0.50, 0.10);
	return vec3(0.75, 0.06, 0.02);
}

vec3 upRamp(float age)
{
	if (age < 4.0) return vec3(0.45, 0.60, 1.00);
	if (age < 9.0) return vec3(0.95, 0.97, 1.00);
	return vec3(0.86, 0.74, 0.28);
}

void main()
{
	vec4 src = texture(InputTexture, TexCoord);
	vec3 c = src.rgb;
	float l = dot(c, vec3(0.299, 0.587, 0.114));

	if (sxDrain > 0.001)
	{
		vec3 pain = vec3(0.10 + l * 1.15, l * 0.16, l * 0.12);
		float k = clamp(sxDrain * (0.80 + 0.35 * sxPulse), 0.0, 1.0);
		c = mix(c, pain, k);
		c = mix(c, vec3(1.0, 0.0, 0.0), 0.18 * sxPulse * sxDrain);
	}
	if (sxFlash > 0.001)
	{
		float k = floor(clamp(sxFlash, 0.0, 0.8) * 8.0) / 8.0;   // in steps, like Doom's palette blends
		c = mix(c, fireRamp(sxAge), k);
	}
	if (sxFail > 0.001)
	{
		c = mix(c, vec3(l * 0.35, 0.0, 0.0), clamp(sxFail, 0.0, 1.0));
	}
	if (sxUp > 0.001)
	{
		float k = floor(clamp(sxUp, 0.0, 0.8) * 8.0) / 8.0;
		c = mix(c, upRamp(sxUpAge) * (0.7 + 0.3 * l), k);
	}
	FragColor = vec4(c, src.a);
}
