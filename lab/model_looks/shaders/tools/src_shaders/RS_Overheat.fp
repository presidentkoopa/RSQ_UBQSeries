// RS_Overheat.fp -- RS Model Looks: barrel overheat.
// Look: a red-orange glow creeps from the breech to the muzzle as heat rises, going yellow-white
// at the tip, with a heat-shimmer wobble and flicker; the metal under it scorches darker.
// Use: miniguns, plasma casters, any weapon with a heat mechanic; also lava-veined monsters.
// Needs: Texture "RSHeatMask" "<mask in the skin's UV>": R = 0 at the breech .. 1 at the muzzle,
//        G = parts that can heat.
// Heat level: RS_HEAT_LEVEL = "0.5" fixes it (one skin per step, swap with A_ChangeModel as the
// weapon heats). Without it the heat loops over RS_HEAT_PERIOD for a demo.

#ifndef RS_HEAT_PERIOD
#define RS_HEAT_PERIOD 3.0
#endif
#ifndef RS_HEAT_SOFT		// softness of the creeping front
#define RS_HEAT_SOFT 0.18
#endif
#ifndef RS_HEAT_SHIMMER
#define RS_HEAT_SHIMMER 1.0
#endif

//@RS_COMMON

vec3 RS_HeatRamp(float t)	// dark red -> orange -> yellow-white
{
	t = clamp(t, 0.0, 1.0);
	vec3 c = vec3(0.55, 0.02, 0.0);
	c = mix(c, vec3(1.0, 0.25, 0.02), smoothstep(0.0, 0.35, t));
	c = mix(c, vec3(1.0, 0.62, 0.12), smoothstep(0.3, 0.7, t));
	c = mix(c, vec3(1.0, 0.95, 0.7), smoothstep(0.7, 1.0, t));
	return c;
}

float RS_HeatLevel()
{
#ifdef RS_HEAT_LEVEL
	return clamp(float(RS_HEAT_LEVEL), 0.0, 1.0);
#else
	float t = fract(timer / float(RS_HEAT_PERIOD));
	return smoothstep(0.0, 0.6, t) * (1.0 - smoothstep(0.75, 1.0, t));
#endif
}

void SetupMaterial(inout Material material)
{
	vec2 uv = vTexCoord.st;
	vec4 hm = texture(RSHeatMask, uv);
	float level = RS_HeatLevel();
	float soft = float(RS_HEAT_SOFT);
	float front = level * (1.0 + soft);
	float cover = (1.0 - smoothstep(front - soft, front, hm.r)) * hm.g;
	float temp = cover * level * (0.55 + 0.45 * hm.r);
	float shim = float(RS_HEAT_SHIMMER);
	float wob = sin(pixelpos.y * 1.7 + timer * 11.0) * sin(pixelpos.x * 1.3 - timer * 7.0);
	SetMaterialProps(material, uv + vec2(wob, -wob) * 0.004 * shim * temp);
	temp *= 1.0 + 0.12 * shim * sin(timer * 23.0 + hm.r * 40.0);
	material.Base.rgb *= 1.0 - 0.35 * cover * level;
	RS_Emit(material, RS_HeatRamp(temp * 1.25), clamp(temp * 1.8, 0.0, 1.0));
}
