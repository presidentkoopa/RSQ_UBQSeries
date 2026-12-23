// RSQ Arcade Systems: THE RAINBOW HALL (owner 2026-12-23 06:51: "a different color hallway, maybe a rainbow one"). The purple hall's own pictures: what is
// colored in them takes the rainbow's color of its place, what is white or gray stays. The bands lie across the hall and run away into it. Floats carry a dot
// everywhere: GLSL ES 3.10. Bound by GLDEFS.rainbow (tools/arcade/secret_art.py). secret.zs and halls.zs work the same color out: keep the numbers in step.
vec3 RSQAS_Hue(float h) { return clamp(abs(fract(h + vec3(0.0, 0.666667, 0.333333)) * 6.0 - 3.0) - 1.0, 0.0, 1.0); }

void SetupMaterial(inout Material material)
{
	SetMaterialProps(material, vTexCoord.st);
	vec3 b = material.Base.rgb;
	float v = max(b.r, max(b.g, b.b)), low = min(b.r, min(b.g, b.b));
	float s = v > 0.001 ? (v - low) / v : 0.0;
	vec3 hue = RSQAS_Hue(pixelpos.z / 360.0 - timer * 0.14 + pixelpos.y / 1400.0);
	// (yellow and cyan are brighter to the eye than blue and red: the band keeps one weight)
	hue *= 1.0 - 0.28 * smoothstep(1.2, 2.0, hue.r + hue.g + hue.b);
	material.Base.rgb = v * mix(vec3(1.0), hue, clamp(s * 1.35, 0.0, 1.0)) * 1.12;
}
