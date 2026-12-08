// RS_Dissolve.fp -- RS Model Looks: noise-threshold burn with a hot edge.
// Look: the model burns away in ragged holes rimmed with orange-white fire, then rebuilds.
// Use: deaths, teleport out/in, pickups that vanish, a "phasing" ghost enemy.
// Needs: Texture "RSNoiseTex" "<tiling grey noise, flat histogram>"
// Timing: shaders get no per-actor data. Without RS_DISSOLVE_FIXED every actor using this skin
// shares one looping clock. For a per-actor burn, define RS_DISSOLVE_FIXED = "0.25" etc. on one
// skin per step and step through them (A_ChangeModel or per-frame skins).

#ifndef RS_DISSOLVE_EDGE_COLOR
#define RS_DISSOLVE_EDGE_COLOR vec3(1.0, 0.42, 0.06)
#endif
#ifndef RS_DISSOLVE_EDGE	// edge width in noise units
#define RS_DISSOLVE_EDGE 0.09
#endif
#ifndef RS_DISSOLVE_PERIOD	// seconds per burn-and-rebuild loop
#define RS_DISSOLVE_PERIOD 3.0
#endif
#ifndef RS_DISSOLVE_SCALE	// noise repeats across the skin
#define RS_DISSOLVE_SCALE 1.0
#endif

//@RS_COMMON

float RS_DissolveProgress()
{
#ifdef RS_DISSOLVE_FIXED
	return clamp(float(RS_DISSOLVE_FIXED), 0.0, 1.0);
#else
	// hold whole, burn away, hold gone, rebuild
	float t = fract(timer / float(RS_DISSOLVE_PERIOD));
	return smoothstep(0.12, 0.5, t) - smoothstep(0.6, 0.95, t);
#endif
}

void SetupMaterial(inout Material material)
{
	vec2 uv = vTexCoord.st;
	SetMaterialProps(material, uv);
	float n = texture(RSNoiseTex, uv * float(RS_DISSOLVE_SCALE)).r;
	float edge = float(RS_DISSOLVE_EDGE);
	float thr = RS_DissolveProgress() * (1.0 + 2.0 * edge) - edge;
	float d = n - thr;
	if (d < 0.0) discard;
	float glow = 1.0 - smoothstep(0.0, edge, d);
	vec3 col = mix(RS_DISSOLVE_EDGE_COLOR, vec3(1.0, 0.95, 0.7), glow * glow * glow);
	RS_Emit(material, col, glow);
}
