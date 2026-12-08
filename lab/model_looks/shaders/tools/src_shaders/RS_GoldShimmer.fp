// RS_GoldShimmer.fp -- RS Model Looks: gold / legendary shimmer.
// Look: the texture turns to gold, a bright glint sweeps across the model as the viewer sees it,
// tiny sparkles twinkle in the surface and the edges catch a warm sheen.
// Use: legendary weapons, golden pickups, score treasure, a boss's crown.

#ifndef RS_GOLD_TINT
#define RS_GOLD_TINT vec3(1.0, 0.76, 0.28)
#endif
#ifndef RS_GOLD_MIX
#define RS_GOLD_MIX 0.8
#endif
#ifndef RS_SWEEP_PERIOD		// seconds between glints
#define RS_SWEEP_PERIOD 1.5
#endif
#ifndef RS_SWEEP_WIDTH
#define RS_SWEEP_WIDTH 0.14
#endif
#ifndef RS_SWEEP_DIR		// direction the glint travels, in view space
#define RS_SWEEP_DIR vec2(0.8, 0.6)
#endif
#ifndef RS_SPARKLE
#define RS_SPARKLE 1.0
#endif

//@RS_COMMON

void SetupMaterial(inout Material material)
{
	vec2 uv = vTexCoord.st;
	SetMaterialProps(material, uv);
	float l = RS_Luma(material.Base.rgb);
	vec3 gold = RS_GOLD_TINT * (0.3 + 1.15 * l);
	material.Base.rgb = mix(material.Base.rgb, min(gold, vec3(1.0)), float(RS_GOLD_MIX));
	material.Bright.rgb = max(material.Bright.rgb, vec3(0.2));

	// glint position: view-space normal (curved parts) plus view-space position (so it also
	// crosses flat faces). ViewMatrix: gl_shader.cpp:229 / gles_shader.cpp:280.
	vec3 n = RS_EyeNormal();
	vec3 ep = (ViewMatrix * vec4(pixelpos.xyz, 1.0)).xyz;
	vec2 sd = normalize(RS_SWEEP_DIR);
	float s = dot(n.xy, sd) * 0.7 + dot(ep.xy / max(-ep.z, 1.0), sd) * 2.5;
	float pos = mix(-1.6, 1.6, fract(timer / float(RS_SWEEP_PERIOD)));
	float w = float(RS_SWEEP_WIDTH);
	float band = exp(-((s - pos) * (s - pos)) / (w * w));

	vec2 cell = floor(uv * 96.0);
	float h = RS_Hash12(cell);
	float sp = step(0.975, h) * pow(0.5 + 0.5 * sin(timer * 5.0 + h * 40.0), 16.0) * float(RS_SPARKLE);

	float rim = RS_Fresnel(3.0);
	RS_Emit(material, min(RS_GOLD_TINT * 1.3, vec3(1.0)), rim * 0.6);
	RS_Emit(material, vec3(1.0, 0.96, 0.82), clamp(band * 0.9 + sp, 0.0, 1.0));
}
