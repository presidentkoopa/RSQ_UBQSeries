// RSEnv -- Bloom Boost, built in (owner 2026-12-22): its SECOND pass, a GLDEFS PostProcess "scene" pass, run per eye.
// Undoes bloom_pre.fp on the finished picture, so only the glow keeps the boost. The maths is Bloom Boost's own
// (BloomBoostPost.fp); the uniforms are the settings themselves (GLDEFS.rsenv, "= cvar").
// GLSL ES SAFE (see rsenv_palette.fp): float literals only, no implicit conversions.
void main()
{
	vec3 colour = texture(InputTexture, TexCoord).rgb;
	colour -= rsenvBloomBright * 0.01;
	colour *= 1.0 / (max(rsenvBloomContrast, 1.0) * 0.01);
	colour = pow(colour, vec3(rsenvBloomGamma));
	FragColor = vec4(colour, 1.0);
}
