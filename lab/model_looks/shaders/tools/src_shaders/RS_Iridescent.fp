// RS_Iridescent.fp -- RS Model Looks: iridescent / thin-film pearl.
// Look: a soap-bubble rainbow that shifts with the viewing angle and slowly cycles over time,
// over a pearly version of the texture; edges flare with colour.
// Use: mythic-tier loot, secret items, a "prismatic" elite enemy, crystal pickups.

#ifndef RS_IRI_STRENGTH
#define RS_IRI_STRENGTH 0.7
#endif
#ifndef RS_IRI_BANDS		// rainbow cycles from facing to grazing
#define RS_IRI_BANDS 1.6
#endif
#ifndef RS_IRI_SHIFT		// hue cycles per second
#define RS_IRI_SHIFT 0.333
#endif

//@RS_COMMON

vec3 RS_Spectrum(float t)
{
	return 0.5 + 0.5 * cos(RS_TAU * (t + vec3(0.0, 0.33, 0.67)));
}

void SetupMaterial(inout Material material)
{
	SetMaterialProps(material, vTexCoord.st);
	float f = 1.0 - clamp(abs(dot(RS_WorldNormal(), RS_ViewDir())), 0.0, 1.0);
	float l = RS_Luma(material.Base.rgb);
	vec3 sp = RS_Spectrum(f * float(RS_IRI_BANDS) + timer * float(RS_IRI_SHIFT) + l * 0.4);
	vec3 pearl = vec3(0.35 + 0.7 * l) * 0.75 + sp * 0.45;
	material.Base.rgb = mix(material.Base.rgb, min(pearl, vec3(1.0)), float(RS_IRI_STRENGTH));
	material.Bright.rgb = max(material.Bright.rgb, vec3(0.15));
	RS_Emit(material, sp, pow(f, 2.5) * 0.85);
}
