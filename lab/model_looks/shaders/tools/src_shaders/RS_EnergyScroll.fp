// RS_EnergyScroll.fp -- RS Model Looks: energy flowing through the emissive parts.
// Look: a second texture scrolls (twice, crossing) inside the areas the mask marks, self-lit.
// Use: plasma rifles, power cells, tech armour seams, boss weak points.
// Needs two textures in the GLDEFS block:
//   Texture "RSScrollTex" "<tiling energy pattern, grey>"
//   Texture "RSMaskTex"   "<mask in the skin's UV, red channel = glowing area>"

#ifndef RS_SCROLL_SPEED		// UV per second of the main layer
#define RS_SCROLL_SPEED vec2(0.0, -0.45)
#endif
#ifndef RS_SCROLL_SCALE		// pattern repeats across the skin
#define RS_SCROLL_SCALE vec2(2.0, 2.0)
#endif
#ifndef RS_SCROLL_TINT
#define RS_SCROLL_TINT vec3(0.25, 1.0, 0.55)
#endif
#ifndef RS_SCROLL_FLOOR		// glow between the streaks
#define RS_SCROLL_FLOOR 0.25
#endif
#ifndef RS_SCROLL_BOOST
#define RS_SCROLL_BOOST 1.4
#endif

//@RS_COMMON

void SetupMaterial(inout Material material)
{
	vec2 uv = vTexCoord.st;
	SetMaterialProps(material, uv);
	float mask = texture(RSMaskTex, uv).r;
	vec2 suv = uv * RS_SCROLL_SCALE;
	float e1 = texture(RSScrollTex, suv + timer * RS_SCROLL_SPEED).r;
	float e2 = texture(RSScrollTex, suv * 0.71 + vec2(0.37, 0.11) - timer * RS_SCROLL_SPEED * 0.63).r;
	float e = e1 * 0.75 + e1 * e2 * 1.2 + e2 * 0.15;
	vec3 col = RS_SCROLL_TINT * (float(RS_SCROLL_FLOOR) + float(RS_SCROLL_BOOST) * e);
	col += vec3(max(e - 0.9, 0.0));		// white-hot cores where both layers cross
	RS_Emit(material, min(col, vec3(1.0)), mask);
}
