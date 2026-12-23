// RSEnv -- Bloom Boost, built in (owner 2026-12-22): its FIRST pass, a GLDEFS PostProcess "beforebloom" pass, run per eye.
// The picture's gamma, contrast and brightness are changed BEFORE the engine's bloom takes its glow from it; bloom_post.fp
// puts them back after. The maths is Bloom Boost's own (BloomBoostPre.fp; its pk3 names no author). There its script
// worked out 1/gamma, contrast/100 and brightness/100 every tic and wrote them in; here the three uniforms ARE the settings
// (GLDEFS.rsenv, "= cvar"), so the same sums are done in here and no script runs.
// GLSL ES SAFE (see rsenv_palette.fp): float literals only, no implicit conversions.
void main()
{
	vec3 colour = texture(InputTexture, TexCoord).rgb;
	colour = pow(colour, vec3(1.0 / max(rsenvBloomGamma, 0.05)));
	colour *= rsenvBloomContrast * 0.01;
	colour += rsenvBloomBright * 0.01;
	FragColor = vec4(colour, 1.0);
}
