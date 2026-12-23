// RSQ Arcade Systems: THE QUESTION BALL (owner 2026-12-23 06:51: "a recolored megasphere"). The game's own megasphere: every dot keeps how bright it is and
// takes the rainbow's color of the moment; its white glint stays. Floats carry a dot everywhere: GLSL ES 3.10.
vec3 RSQAS_Hue(float h) { return clamp(abs(fract(h + vec3(0.0, 0.666667, 0.333333)) * 6.0 - 3.0) - 1.0, 0.0, 1.0); }

void SetupMaterial(inout Material material)
{
	SetMaterialProps(material, vTexCoord.st);
	vec3 b = material.Base.rgb;
	float l = dot(b, vec3(0.35, 0.5, 0.15));
	float shape = clamp((l - 0.13) * 1.75, 0.0, 1.0);      // its face, cut deeper: one color all over would drown it
	vec3 hue = RSQAS_Hue(timer * 0.16 + vTexCoord.t * 0.22);
	vec3 c = mix(hue * shape * 2.0, vec3(1.0), smoothstep(0.55, 0.9, l));
	material.Base.rgb = c + hue * 0.05;
}
