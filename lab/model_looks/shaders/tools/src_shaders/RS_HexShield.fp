// RS_HexShield.fp -- RS Model Looks: hex energy shield.
// Look: a glowing hex lattice over the model, strongest at the silhouette, cells blinking on at
// random and an impact ripple ring rolling over the surface.
// Use: shielded enemies (shoot the shield off, then swap the skin), overshield power-up,
// boss invulnerable phases.

#ifndef RS_SHIELD_COLOR
#define RS_SHIELD_COLOR vec3(0.3, 0.7, 1.0)
#endif
#ifndef RS_HEX_SCALE		// hexes across the skin
#define RS_HEX_SCALE 14.0
#endif
#ifndef RS_SHIELD_STRENGTH
#define RS_SHIELD_STRENGTH 1.0
#endif
#ifndef RS_SHIELD_PERIOD	// seconds between ripples
#define RS_SHIELD_PERIOD 1.5
#endif
#ifndef RS_SHIELD_HITDIR	// world direction the ripple starts from (GL axes)
#define RS_SHIELD_HITDIR vec3(-0.6, 0.3, 0.75)
#endif

//@RS_COMMON

// distance to the nearest hex edge (0 on the edge, 0.5 at the centre) and the cell id
vec3 RS_Hex(vec2 p)
{
	const vec2 s = vec2(1.0, 1.7320508);
	vec4 hc = floor(vec4(p, p - vec2(0.5, 1.0)) / s.xyxy) + 0.5;
	vec4 h = vec4(p - hc.xy * s, p - (hc.zw + 0.5) * s);
	vec4 cell = dot(h.xy, h.xy) < dot(h.zw, h.zw) ? vec4(h.xy, hc.xy) : vec4(h.zw, hc.zw + 0.5);
	vec2 a = abs(cell.xy);
	float d = max(dot(a, s * 0.5), a.x);
	return vec3(0.5 - d, cell.zw);
}

void SetupMaterial(inout Material material)
{
	vec2 uv = vTexCoord.st;
	SetMaterialProps(material, uv);
	vec3 hx = RS_Hex(uv * float(RS_HEX_SCALE));
	float line = 1.0 - smoothstep(0.0, 0.07, hx.x);
	float ch = RS_Hash12(hx.yz);
	float blink = step(0.85, fract(ch * 7.0 + timer * 0.7)) * 0.5;
	float rim = RS_Fresnel(1.8);

	float ang = acos(clamp(dot(RS_WorldNormal(), normalize(RS_SHIELD_HITDIR)), -1.0, 1.0));
	float ph = fract(timer / float(RS_SHIELD_PERIOD));
	float rd = (ang - ph * RS_PI) * 5.0;
	float ring = exp(-rd * rd) * (1.0 - ph);

	float k = float(RS_SHIELD_STRENGTH);
	float amt = clamp((line * (0.35 + 0.65 * rim) + blink * (0.3 + rim) + rim * 0.45 + ring * (0.4 + line)) * k, 0.0, 1.0);
	vec3 col = RS_SHIELD_COLOR * (0.8 + 0.6 * line) + vec3(ring * 0.5);
	RS_Emit(material, min(col, vec3(1.0)), amt);
}
