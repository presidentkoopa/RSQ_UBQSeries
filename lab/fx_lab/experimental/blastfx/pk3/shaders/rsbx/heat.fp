// RSQ BlastFX -- Heat Shimmer: heat haze. Pixel rows (in pairs) shift sideways by whole texels on a
// running sine, so the fire copy ripples in its own heat. ONLY for BlastFX's own fire copies: they carry
// uObjectColor 255,255,254 (fullbright VisualThinkers, scolor; fire.zs). Every other user of these textures (Brutal
// Doom's own explosions and fireballs) draws exactly as stock through SetMaterialProps.
// GLSL ES 3.10: every float written with a dot.

void SetupMaterial(inout Material material)
{
	vec2 uv = vTexCoord.st;
	vec3 oc = uObjectColor.rgb * 255.0;
	if (abs(oc.r - 255.0) < 0.5 && abs(oc.g - 255.0) < 0.5 && abs(oc.b - 254.0) < 0.5)
	{
		vec2 ts = vec2(textureSize(tex, 0));
		float band = floor(uv.t * ts.y / 2.0);
		float sh = floor(sin(band * 0.9 + timer * 14.0) * 2.0 + 0.5);
		uv.s += sh / ts.x;
	}
	SetMaterialProps(material, uv);
}
