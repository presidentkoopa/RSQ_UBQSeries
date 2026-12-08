// RS_Hologram.fp -- RS Model Looks: cyan hologram.
// Look: self-lit cyan copy of the texture, world-space scanlines crawling up, a bright sweep band,
// flicker and rare horizontal tears, brighter edges, see-through.
// Use: decoys, shop/upgrade previews, ghost replays, a "you are here" weapon preview.
// Transparency: Base.a only blends on actors drawn translucent (RenderStyle "Translucent" or
// "Add", or Alpha < 1). For STYLE_Normal actors define RS_HOLO_DITHER: the dark scanline gaps
// are discarded instead, which reads see-through with no blending cost.

#ifndef RS_HOLO_COLOR
#define RS_HOLO_COLOR vec3(0.25, 0.95, 1.0)
#endif
#ifndef RS_HOLO_LINES		// scanlines per map unit of height
#define RS_HOLO_LINES 1.0
#endif
#ifndef RS_HOLO_SPEED		// scanlines per second
#define RS_HOLO_SPEED 2.0
#endif
#ifndef RS_HOLO_ALPHA
#define RS_HOLO_ALPHA 0.7
#endif
#ifndef RS_HOLO_FLICKER
#define RS_HOLO_FLICKER 0.35
#endif
#ifndef RS_HOLO_GLITCH		// UV tear size on flicker events
#define RS_HOLO_GLITCH 0.03
#endif

//@RS_COMMON

void SetupMaterial(inout Material material)
{
	float h = pixelpos.y;
	float slot = floor(timer * 12.0);
	float ev = step(1.0 - float(RS_HOLO_FLICKER) * 0.35, RS_Hash12(vec2(slot, 7.0)));
	float band = floor(h * 0.25);
	float tear = ev * (RS_Hash12(vec2(band, slot)) - 0.5) * float(RS_HOLO_GLITCH) * step(0.6, RS_Hash12(vec2(band + 3.0, slot)));
	SetMaterialProps(material, vTexCoord.st + vec2(tear, 0.0));

	float lum = RS_Luma(material.Base.rgb);
	float s = 0.5 + 0.5 * sin((h * float(RS_HOLO_LINES) - timer * float(RS_HOLO_SPEED)) * RS_TAU);
	float scan = smoothstep(0.25, 0.75, s);
	float sweep = pow(0.5 + 0.5 * sin(h * 0.08 - timer * 3.0), 24.0);
	float rim = RS_Fresnel(2.0);
	float flick = 1.0 - float(RS_HOLO_FLICKER) * (0.15 + 0.15 * sin(timer * 37.0)) - ev * 0.45;
	vec3 col = RS_HOLO_COLOR * (0.3 + 0.9 * lum) * (0.55 + 0.45 * scan) + RS_HOLO_COLOR * rim * 0.9 + vec3(sweep * 0.6);
	col *= flick;
#ifdef RS_HOLO_DITHER
	if (scan < 0.3) discard;
#endif
	RS_Emit(material, min(col, vec3(1.0)), 1.0);
	material.Base.a *= clamp(float(RS_HOLO_ALPHA) * (0.45 + 0.4 * scan + 0.6 * rim + sweep) * flick, 0.0, 1.0);
}
