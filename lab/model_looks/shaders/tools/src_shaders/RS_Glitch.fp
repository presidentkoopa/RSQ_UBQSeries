// RS_Glitch.fp -- RS Model Looks: digital glitch.
// Look: bursts of horizontal slice tears, RGB channel split and magenta/cyan corrupted blocks;
// calm moments in between so it reads as a signal fighting to hold.
// Use: teleport-in, cloaking/decloaking enemies, corrupted "virus" variants, a hacked turret.
// RS_GLITCH_HOLES: some corrupted blocks drop out completely.

#ifndef RS_GLITCH_RATE		// re-rolls per second
#define RS_GLITCH_RATE 10.0
#endif
#ifndef RS_GLITCH_AMOUNT	// share of slices torn during a burst
#define RS_GLITCH_AMOUNT 0.35
#endif
#ifndef RS_GLITCH_SLICE		// slice height in map units
#define RS_GLITCH_SLICE 3.0
#endif
#ifndef RS_GLITCH_COLOR_A
#define RS_GLITCH_COLOR_A vec3(1.0, 0.15, 0.85)
#endif
#ifndef RS_GLITCH_COLOR_B
#define RS_GLITCH_COLOR_B vec3(0.1, 1.0, 0.95)
#endif

//@RS_COMMON

void SetupMaterial(inout Material material)
{
	float seg = floor(timer * float(RS_GLITCH_RATE));
	float burst = step(0.45, RS_Hash12(vec2(seg, 1.7)));
	float slice = floor(pixelpos.y / float(RS_GLITCH_SLICE));
	float torn = burst * step(1.0 - float(RS_GLITCH_AMOUNT), RS_Hash12(vec2(slice, seg)));
	float shift = (RS_Hash12(vec2(slice * 1.3, seg + 9.0)) - 0.5) * 0.25 * torn;
	vec2 uv = vTexCoord.st + vec2(shift, 0.0);
	SetMaterialProps(material, uv);

	float split = 0.012 * (0.3 + torn) * burst + 0.003;
	material.Base.r = getTexel(uv + vec2(split, 0.0)).r;
	material.Base.b = getTexel(uv - vec2(split, 0.0)).b;

	vec2 blk = vec2(floor(vTexCoord.s * 16.0), slice);
	float bh = RS_Hash12(blk + seg * 0.37);
	vec3 sig = mix(RS_GLITCH_COLOR_A, RS_GLITCH_COLOR_B, step(0.5, RS_Hash12(blk * 1.7 + seg)));
#ifdef RS_GLITCH_HOLES
	if (torn > 0.5 && bh < 0.12) discard;
#endif
	RS_Emit(material, sig, torn * step(0.8, bh) * 0.85);
}
