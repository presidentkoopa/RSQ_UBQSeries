// RS_RimGlow.fp -- RS Model Looks: fresnel edge light in a set colour.
// Look: the silhouette burns in RS_RIM_COLOR, the face stays the texture. Optional slow pulse.
// Use: enemies you must read in the dark, allies, power-up carriers, a "marked target" skin.
// GLDEFS:  HardwareShader "<skin>" { Shader "shaders/rslooks/RS_RimGlow.fp"  Define "RS_RIM_COLOR" = "vec3(1.0, 0.2, 0.1)" }

#ifndef RS_RIM_COLOR
#define RS_RIM_COLOR vec3(0.25, 0.85, 1.0)
#endif
#ifndef RS_RIM_POWER		// higher = thinner rim
#define RS_RIM_POWER 2.5
#endif
#ifndef RS_RIM_STRENGTH
#define RS_RIM_STRENGTH 1.0
#endif
#ifndef RS_RIM_PULSE		// 0 = steady, 1 = fully pulsing
#define RS_RIM_PULSE 0.35
#endif
#ifndef RS_RIM_PULSE_SPEED	// radians per timer second (4.18879 = one pulse per 1.5 s)
#define RS_RIM_PULSE_SPEED 4.18879
#endif

//@RS_COMMON

void SetupMaterial(inout Material material)
{
	SetMaterialProps(material, vTexCoord.st);
	float rim = RS_Fresnel(float(RS_RIM_POWER)) * float(RS_RIM_STRENGTH);
	float pulse = 1.0 - float(RS_RIM_PULSE) * (0.5 - 0.5 * sin(timer * float(RS_RIM_PULSE_SPEED)));
	RS_Emit(material, RS_RIM_COLOR, rim * pulse);
}
