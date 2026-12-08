// RS_Chrome.fp -- RS Model Looks: fake chrome from a matcap.
// Look: mirror metal with a sky, a hard dark horizon line and studio highlights that slide
// over the model as you move around it (each VR eye gets its own view, so it reads stereo-true).
// Use: chrome weapons, robot enemies, trophies, "polished" weapon skins.
// Needs: Texture "RSMatcapTex" "<matcap sphere image>"
// RS_CHROME_MASK: only the bare-metal parts (needs Texture "RSMaskTex", green channel = metal).
// RS_MATCAP_FLIPX / RS_MATCAP_FLIPY: mirror the matcap if a port's eye space differs.

#ifndef RS_CHROME_MIX
#define RS_CHROME_MIX 0.85
#endif
#ifndef RS_CHROME_TINT		// vec3(1.0, 0.8, 0.45) = brass
#define RS_CHROME_TINT vec3(1.0, 1.0, 1.0)
#endif
#ifndef RS_CHROME_LIFT		// 0 = reflection lit by the sector, 1 = fully self-lit
#define RS_CHROME_LIFT 0.35
#endif
#ifndef RS_CHROME_SPIN		// radians per second the environment turns, 0 = still
#define RS_CHROME_SPIN 0.0
#endif

//@RS_COMMON

void SetupMaterial(inout Material material)
{
	vec2 uv = vTexCoord.st;
	SetMaterialProps(material, uv);
	vec3 n = RS_EyeNormal();
	float a = timer * float(RS_CHROME_SPIN);
	n.xy = mat2(cos(a), sin(a), -sin(a), cos(a)) * n.xy;
#ifdef RS_MATCAP_FLIPX
	n.x = -n.x;
#endif
#ifdef RS_MATCAP_FLIPY
	n.y = -n.y;
#endif
	vec2 muv = vec2(0.5 + 0.49 * n.x, 0.5 - 0.49 * n.y);	// texture row 0 is the top of the image
	vec3 env = texture(RSMatcapTex, muv).rgb * RS_CHROME_TINT;
	float mask = float(RS_CHROME_MIX);
#ifdef RS_CHROME_MASK
	mask *= texture(RSMaskTex, uv).g;
#endif
	vec3 chrome = env * (0.55 + 0.6 * RS_Luma(material.Base.rgb));	// grooves and grime still read
	material.Base.rgb = mix(material.Base.rgb, min(chrome, vec3(1.0)), mask);
	material.Bright.rgb = max(material.Bright.rgb, vec3(mask * float(RS_CHROME_LIFT)));
}
