// RSQ Whip, from RSQ Castlevania (its shaders/rcvw_vignette.fp): the view narrows while you swing on the whip (grapple.zs). amount 0 nothing .. 1 the most.
void main()
{
	vec4 c = texture(InputTexture, TexCoord);
	float r = length(TexCoord - vec2(0.5)) * 2.0;
	float edge = mix(1.30, 0.45, clamp(amount, 0.0, 1.0));     // where the dark begins, from the middle (1 is the picture's edge)
	float dark = smoothstep(edge, edge + 0.45, r);
	FragColor = vec4(c.rgb * (1.0 - dark), c.a);
}
