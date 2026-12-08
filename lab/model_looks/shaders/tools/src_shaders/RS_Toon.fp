// RS_Toon.fp -- RS Model Looks: cel / toon banding.
// Look: punchy posterised colours, hard light bands from a fixed key light, the sector light
// snapped to bands too, a hard specular dot and a dark ink line at the silhouette.
// Use: a whole cartoon mode, comic-style bosses, collectible toys.
// Note: this file supplies the engine's light hook (so the default one is not appended,
// gl_shader.cpp:480). Additive dynamic lights are added after it and are not banded.

#ifndef RS_TOON_BANDS
#define RS_TOON_BANDS 3.0
#endif
#ifndef RS_TOON_LIGHTDIR	// direction TO the key light, world GL axes (y = up)
#define RS_TOON_LIGHTDIR vec3(0.45, 0.8, 0.35)
#endif
#ifndef RS_TOON_SHADE		// brightness of the darkest band
#define RS_TOON_SHADE 0.45
#endif
#ifndef RS_TOON_INK
#define RS_TOON_INK vec3(0.03, 0.02, 0.06)
#endif
#ifndef RS_TOON_INK_WIDTH
#define RS_TOON_INK_WIDTH 0.3
#endif
#ifndef RS_TOON_SAT
#define RS_TOON_SAT 1.3
#endif
#ifndef RS_TOON_SPEC		// strength of the hard highlight dot, 0.0 = off (flat-shaded meshes flash whole faces)
#define RS_TOON_SPEC 0.85
#endif
#ifndef RS_TOON_SPEC_SIZE	// closer to 1.0 = smaller dot
#define RS_TOON_SPEC_SIZE 0.995
#endif

//@RS_COMMON

void SetupMaterial(inout Material material)
{
	SetMaterialProps(material, vTexCoord.st);
	vec3 n = RS_WorldNormal();
	vec3 v = RS_ViewDir();
	vec3 l = normalize(RS_TOON_LIGHTDIR);

	vec3 c = material.Base.rgb;
	c = clamp(mix(vec3(RS_Luma(c)), c, float(RS_TOON_SAT)), 0.0, 1.0);
	c = floor(c * 8.0 + 0.5) / 8.0;
	material.Base.rgb = c;

	// banded key light, handed to the light hook in a slot the default material ignores
	float bands = max(float(RS_TOON_BANDS), 2.0);
	float ndl = clamp(dot(n, l) * 0.5 + 0.5, 0.0, 1.0);
	float q = min(floor(ndl * bands) / (bands - 1.0), 1.0);
	material.Glossiness = mix(float(RS_TOON_SHADE), 1.0, q);

	float edge = step(1.0 - float(RS_TOON_INK_WIDTH), RS_Fresnel(1.0));
	float spec = step(float(RS_TOON_SPEC_SIZE), dot(n, normalize(l + v))) * (1.0 - edge);
	RS_Emit(material, vec3(1.0), spec * float(RS_TOON_SPEC));
	material.Base.rgb = mix(material.Base.rgb, RS_TOON_INK, edge);
	material.Bright.rgb *= 1.0 - edge;
}

vec4 ProcessLight(Material material, vec4 color)
{
	float bands = max(float(RS_TOON_BANDS), 2.0);
	float m = max(max(color.r, color.g), color.b);
	float qm = ceil(m * bands - 0.001) / bands;
	vec3 c = m > 0.001 ? color.rgb * (qm / m) : color.rgb;
	return vec4(c * max(material.Glossiness, material.Bright.r), color.a);
}
