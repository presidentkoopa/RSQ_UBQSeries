// RSQ Arcade Systems: A BOWLING LANE UNDER ITS VARNISH (tools/arcade/forge/lanes.py makes the boards). The tubes at its edges light the wood beside them, the
// lamps over the pins light its far end, and what stands in the room lies on it upside down: the pink line on the mask, the lit pit under it. Worked out from
// where the eye is, so it slides under him as he walks. Places are the room's (zscript/rsqas/bowling.zs): the head pins at y 1030, the mask at 1021, its edge 34.
void SetupMaterial(inout Material material)
{
	vec4 c = getTexel(vTexCoord.st);
	vec3 p = vec3(pixelpos.x, pixelpos.y * 1.2, pixelpos.z);
	vec3 eye = vec3(uCameraPos.x, uCameraPos.y * 1.2, uCameraPos.z);
	// which lane this is, and its own color
	float mid = 884.0;
	vec3 hue = vec3(0.48, 0.34, 1.0);
	if (p.x > 910.0) { mid = 936.0; hue = vec3(0.12, 0.85, 1.0); }
	if (p.x > 978.0) { mid = 1020.0; hue = vec3(1.0, 0.22, 0.62); }
	if (p.x > 1046.0) { mid = 1072.0; hue = vec3(1.0, 0.66, 0.24); }
	float off = abs(p.x - mid);
	float wood = step(off, 18.05);
	float deck = smoothstep(985.0, 1026.0, p.z);
	vec3 col = c.rgb * (0.62 + 1.35 * deck * vec3(1.0, 0.90, 0.74));
	// the tubes on the wood beside them, and down into the gutter
	float near = abs(off - 18.45);
	float along = smoothstep(486.0, 492.0, p.z) * smoothstep(1018.0, 1012.0, p.z);
	col += hue * (c.rgb * 1.7 + 0.035) * exp(-near / 3.6) * along;
	// what lies in the varnish
	vec3 v = normalize(p - eye);
	vec3 r = vec3(v.x, max(-v.y, 0.0), v.z);
	float f = 1.0 - clamp(-v.y, 0.0, 1.0);
	f = 0.05 + 0.75 * f * f * f * f * f;
	float gone = 1021.0 - p.z;
	if (r.z > 0.02 && gone > 0.0)
	{
		float t = gone / r.z;
		float h = p.y + r.y * t;
		float x = p.x + r.x * t;
		float soft = 1.1 + t * 0.012;                                  // farther off it is less sharp
		float in1 = smoothstep(840.0, 860.0, x) * smoothstep(1116.0, 1096.0, x);
		vec3 sees = vec3(1.0, 0.26, 0.62) * (exp(-(h - 34.0) * (h - 34.0) / (soft * soft * 2.0)) * 1.5 + 0.10 * exp(-abs(h - 34.0) / 9.0)) * in1;
		float w = abs(x - mid);
		sees += vec3(1.0, 0.86, 0.66) * 0.50 * smoothstep(0.0, 3.0, h) * smoothstep(33.0, 26.0, h) * smoothstep(26.0, 21.0, w);
		col += sees * f * wood * (0.75 + 0.7 * c.g);
	}
	col += hue * f * 0.10 * exp(-near / 1.6) * along * wood;
	material.Base = vec4(min(col, vec3(1.0)), c.a);
}
