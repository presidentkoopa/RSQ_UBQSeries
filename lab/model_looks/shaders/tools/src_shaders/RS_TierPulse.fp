// RS_TierPulse.fp -- RS Model Looks: loot-tier colour pulse.
// Look: the model breathes toward its tier colour and brightens, with a tier-coloured rim.
// Use: weapon/armour pickups by rarity. One GLDEFS block (one skin) per tier colour:
//   common   vec3(0.85, 0.88, 0.92)   uncommon vec3(0.3, 1.0, 0.35)   rare vec3(0.25, 0.55, 1.0)
//   epic     vec3(0.75, 0.3, 1.0)     legendary vec3(1.0, 0.6, 0.1)

#ifndef RS_TIER_COLOR
#define RS_TIER_COLOR vec3(0.25, 0.55, 1.0)
#endif
#ifndef RS_TIER_SPEED		// radians per second (4.18879 = one pulse per 1.5 s)
#define RS_TIER_SPEED 4.18879
#endif
#ifndef RS_TIER_MIN		// tint at the low point of the pulse
#define RS_TIER_MIN 0.12
#endif
#ifndef RS_TIER_MAX
#define RS_TIER_MAX 0.55
#endif
#ifndef RS_TIER_BRIGHTEN	// self-light at the peak
#define RS_TIER_BRIGHTEN 0.3
#endif

//@RS_COMMON

void SetupMaterial(inout Material material)
{
	SetMaterialProps(material, vTexCoord.st);
	float p = 0.5 + 0.5 * sin(timer * float(RS_TIER_SPEED));
	p = p * p * (3.0 - 2.0 * p);
	float amt = mix(float(RS_TIER_MIN), float(RS_TIER_MAX), p);
	vec3 tinted = RS_TIER_COLOR * (0.35 + 1.1 * RS_Luma(material.Base.rgb));
	material.Base.rgb = mix(material.Base.rgb, min(tinted, vec3(1.0)), amt);
	material.Bright.rgb = max(material.Bright.rgb, vec3(float(RS_TIER_BRIGHTEN) * (0.5 + 0.5 * p)));
	float rim = RS_Fresnel(2.0);
	RS_Emit(material, min(RS_TIER_COLOR * 1.2 + 0.15, vec3(1.0)), rim * (0.35 + 0.65 * p));
}
