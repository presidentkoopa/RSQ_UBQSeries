// RSEnv -- the Doom II 30th-anniversary palette as a colour grade (a GLDEFS PostProcess "scene" pass, run per eye).
// GLSL ES SAFE: QuestZDoom compiles mod post-process shaders as "#version 310 es" on backend 0
// (gl_shaderprogram.cpp:269-270) and "300 es" on backend 2 (gles_shaderprogram.cpp:245), and a compile error is fatal
// (I_FatalError, gl_shaderprogram.cpp:120-123). So: float literals only, no implicit int/uint/float conversion, no const
// initialised from a runtime value. Checked with glslang as ES 3.00 and 3.10 and on the QZD 17.3 rig.
//
// The prolog gives InputTexture, RSEnvLUT, TexCoord, FragColor and the "Uniforms" block (hw_postprocess.cpp:936-988).
// RSEnvLUT is 33 x 1089: x = red step, y = blue step * 33 + green step. The engine samples it with a linear filter
// (hw_postprocess.cpp:1050, PPFilterMode::Linear), so ONE fetch blends red and green, and two fetches mixed by the blue
// fraction give the full trilinear blend. Texel centres keep every fetch inside its own blue slice.
// rsenvPalAmt (0..1) is bound to the cvar rsenv_palette_amt in GLDEFS.
void main()
{
	vec4 src = texture(InputTexture, TexCoord);
	vec3 c = clamp(src.rgb, 0.0, 1.0) * 32.0;
	float b0 = floor(c.b);
	float b1 = min(b0 + 1.0, 32.0);
	float x = (c.r + 0.5) / 33.0;
	vec3 lo = texture(RSEnvLUT, vec2(x, (b0 * 33.0 + c.g + 0.5) / 1089.0)).rgb;
	vec3 hi = texture(RSEnvLUT, vec2(x, (b1 * 33.0 + c.g + 0.5) / 1089.0)).rgb;
	vec3 graded = mix(lo, hi, c.b - b0);
	FragColor = vec4(mix(src.rgb, graded, rsenvPalAmt), src.a);
}
