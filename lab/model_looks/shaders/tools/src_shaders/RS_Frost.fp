// RS_Frost.fp -- RS Model Looks: frozen solid.
// Look: ice creeps over the model in noisy patches with a bright frost line at the front,
// the frozen part goes pale blue with a white frosty rim and glinting crystals.
// Use: freeze-ray victims, ice enemies, a frozen-time power-up, cryo grenades.
// Needs: Texture "RSNoiseTex" "<tiling grey noise>"
// RS_FROST_LEVEL = "1.0" fixes the coverage (one skin per step); otherwise it loops.

#ifndef RS_FROST_COLOR
#define RS_FROST_COLOR vec3(0.55, 0.85, 1.0)
#endif
#ifndef RS_FROST_PERIOD
#define RS_FROST_PERIOD 3.0
#endif
#ifndef RS_FROST_SCALE
#define RS_FROST_SCALE 1.5
#endif

//@RS_COMMON

float RS_FrostLevel()
{
#ifdef RS_FROST_LEVEL
	return clamp(float(RS_FROST_LEVEL), 0.0, 1.0);
#else
	float t = fract(timer / float(RS_FROST_PERIOD));
	return smoothstep(0.05, 0.6, t) * (1.0 - smoothstep(0.85, 1.0, t));
#endif
}

void SetupMaterial(inout Material material)
{
	vec2 uv = vTexCoord.st;
	SetMaterialProps(material, uv);
	float level = RS_FrostLevel() * 1.1;
	float n = texture(RSNoiseTex, uv * float(RS_FROST_SCALE)).r;
	float cover = 1.0 - smoothstep(level - 0.08, level, n);
	float l = RS_Luma(material.Base.rgb);
	vec3 ice = mix(vec3(l) * vec3(0.6, 0.8, 1.0), RS_FROST_COLOR, 0.4) + 0.08;
	material.Base.rgb = mix(material.Base.rgb, min(ice, vec3(1.0)), cover);

	float n2 = texture(RSNoiseTex, uv * float(RS_FROST_SCALE) * 6.0).r;
	float glint = step(0.94, n2) * (0.5 + 0.5 * sin(timer * 6.0 + n2 * 50.0));
	RS_Emit(material, vec3(0.9, 0.97, 1.0), cover * clamp(RS_Fresnel(2.0) * 0.9 + glint, 0.0, 1.0));
	float front = (1.0 - smoothstep(0.0, 0.03, abs(n - level))) * step(0.02, level);
	RS_Emit(material, RS_FROST_COLOR, front * 0.8);
}
