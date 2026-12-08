// RS_HitFlash.fp -- RS Model Looks: full white (or any colour) hit flash.
// Look: the whole model goes solid self-lit white with a trace of its texture for shape.
// Use: swap to this skin for 2 tics when the actor takes damage, the arcade "you hit it" blink.
//   Pain:
//     #### # 0 A_ChangeModel("", 0, "", "", 0, "models/yourmod", "skin_flash.png");
//     #### # 2;
//     #### # 0 A_ChangeModel("", 0, "", "", 0, "", "");   // empty skin = back to the MODELDEF skin
// No timer: it is a static variant, so it costs nothing while unused.

#ifndef RS_FLASH_COLOR
#define RS_FLASH_COLOR vec3(1.0, 1.0, 1.0)
#endif
#ifndef RS_FLASH_MIX		// 1 = flat colour, lower keeps some texture detail
#define RS_FLASH_MIX 0.85
#endif

//@RS_COMMON

void SetupMaterial(inout Material material)
{
	SetMaterialProps(material, vTexCoord.st);
	float keep = 1.0 - float(RS_FLASH_MIX);
	float detail = RS_Luma(material.Base.rgb) * 1.5;
	vec3 col = RS_FLASH_COLOR * (1.0 - keep + keep * detail);
	col = mix(col, RS_FLASH_COLOR, RS_Fresnel(2.0));
	material.Base.rgb = min(col, vec3(1.0));
	material.Bright = vec4(1.0);
}
