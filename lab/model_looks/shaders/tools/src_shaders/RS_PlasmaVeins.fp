// RS_PlasmaVeins.fp -- RS Model Looks: living plasma veins.
// Look: thin glowing violet-pink veins crawl slowly over the dark parts of the skin, with a
// pulse that travels along them and white-hot cores.
// Use: demonic/energy monsters, alien weapons, corrupted (possessed) variants of normal enemies.
// Needs: Texture "RSNoiseTex" "<tiling grey noise>"
// RS_VEIN_MASK: place the veins with a mask instead (Texture "RSMaskTex", blue channel).

#ifndef RS_VEIN_COLOR_A
#define RS_VEIN_COLOR_A vec3(0.55, 0.1, 1.0)
#endif
#ifndef RS_VEIN_COLOR_B
#define RS_VEIN_COLOR_B vec3(1.0, 0.35, 0.85)
#endif
#ifndef RS_VEIN_SCALE
#define RS_VEIN_SCALE 0.6
#endif
#ifndef RS_VEIN_SPEED		// crawl, UV per second
#define RS_VEIN_SPEED 0.08
#endif
#ifndef RS_VEIN_SHARP		// higher = thinner veins
#define RS_VEIN_SHARP 8.0
#endif
#ifndef RS_VEIN_PULSE_SPEED
#define RS_VEIN_PULSE_SPEED 4.18879
#endif

//@RS_COMMON

void SetupMaterial(inout Material material)
{
	vec2 uv = vTexCoord.st;
	SetMaterialProps(material, uv);
	float sc = float(RS_VEIN_SCALE);
	float t = timer * float(RS_VEIN_SPEED);
	float n1 = texture(RSNoiseTex, uv * sc + vec2(t, t * 0.6)).r;
	float n2 = texture(RSNoiseTex, uv * sc * 1.85 + vec2(0.31 - t * 0.8, 0.57 + t * 1.1)).r;
	float n = n1 * 0.65 + n2 * 0.35;
	float vein = pow(1.0 - abs(n * 2.0 - 1.0), float(RS_VEIN_SHARP));
	float pulse = 0.6 + 0.4 * sin(timer * float(RS_VEIN_PULSE_SPEED) - n1 * 12.0);
#ifdef RS_VEIN_MASK
	float mask = texture(RSMaskTex, uv).b;
#else
	float mask = 1.0 - smoothstep(0.25, 0.55, RS_Luma(material.Base.rgb));
#endif
	vec3 col = mix(RS_VEIN_COLOR_A, RS_VEIN_COLOR_B, vein * pulse);
	col = mix(col, vec3(1.0), vein * vein * vein * pulse * 0.6);
	RS_Emit(material, col, clamp(vein * pulse * 1.4, 0.0, 1.0) * mask);
}
