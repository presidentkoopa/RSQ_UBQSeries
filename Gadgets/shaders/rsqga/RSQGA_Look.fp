// RSQGA_Look.fp -- RSQ Gadgets: every look a gadget's skin can wear, in ONE program (RSQ FX Lab's way: RS_LegendFX.fp). From the lab's own
// RS_AmmoOut.fp (glitch and burn-through) and RS_LegendFX.fp (veins). What differs from skin to skin is RSCodeTex, a 1x1 picture:
//   R = burnt away, 0 to 8 eighths (x 25)      G = glitch, 0 to 3 (x 50)
//   B = the burn's edge (0 fire, 1 green; x 10) + the veins (0 none, 1 fire, 2 lightning, 3 hologram, 4 empty: red; x 50)
// Needs: Texture "RSNoiseTex" (tiling grey noise), Texture "RSCodeTex". Floats with a dot: the Quest compiles this as GLSL ES.

float GA_Hash(vec2 p)
{
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

// col at full strength in any sector light (FX Lab's RS_Emit)
void GA_Emit(inout Material m, vec3 col, float amt)
{
	amt = clamp(amt, 0.0, 1.0);
	m.Base.rgb = mix(m.Base.rgb, col, amt);
	m.Bright.rgb = max(m.Bright.rgb, vec3(amt));
}

void SetupMaterial(inout Material material)
{
	vec3 code = texelFetch(RSCodeTex, ivec2(0, 0), 0).rgb * 255.0;
	float burn = floor(code.r / 25.0 + 0.5) / 8.0;
	float glitch = floor(code.g / 50.0 + 0.5);
	float veins = floor((code.b + 1.0) / 50.0);
	float edgeKind = floor((code.b - veins * 50.0) / 10.0 + 0.5);

	// ---- the glitch: slices torn sideways in bursts, the colours split
	vec2 uv = vTexCoord.st;
	float seg = floor(timer * (5.0 + 4.0 * glitch));
	float slice = floor(pixelpos.y / 3.0);
	float burst = 0.0, torn = 0.0;
	if (glitch > 0.5)
	{
		burst = step(0.75 - 0.15 * glitch, GA_Hash(vec2(seg, 1.7)));
		torn = burst * step(1.0 - 0.15 * glitch, GA_Hash(vec2(slice, seg)));
		uv.x += (GA_Hash(vec2(slice * 1.3, seg + 9.0)) - 0.5) * 0.25 * torn;
	}
	SetMaterialProps(material, uv);

	// ---- burnt away: ragged holes with a lit edge
	float glow = 0.0;
	if (burn > 0.0)
	{
		float n = texture(RSNoiseTex, vTexCoord.st * 2.0).r;
		float d = n - (burn * 1.18 - 0.09);
		if (d < 0.0) discard;
		glow = 1.0 - smoothstep(0.0, 0.05, d);
	}
	if (glitch > 0.5)
	{
		float split = 0.012 * (0.3 + torn) * burst + 0.002;
		material.Base.r = getTexel(uv + vec2(split, 0.0)).r;
		material.Base.b = getTexel(uv - vec2(split, 0.0)).b;
		float bh = GA_Hash(vec2(floor(vTexCoord.s * 16.0), slice) + seg * 0.37);
		GA_Emit(material, mix(vec3(1.0, 0.15, 0.1), vec3(1.0, 0.8, 0.2), step(0.9, bh)), torn * step(0.8, bh) * 0.85);
	}

	// ---- the veins: fire or lightning crawling over the metal
	if (veins > 0.5 && veins < 2.5)
	{
		bool fire = veins < 1.5;
		vec3 ca = fire ? vec3(1.0, 0.27, 0.0) : vec3(0.0, 0.75, 1.0);
		vec3 cb = fire ? vec3(1.0, 0.85, 0.2) : vec3(0.75, 0.95, 1.0);
		float tt = timer * (fire ? 0.2 : 0.35);
		float n1 = texture(RSNoiseTex, vTexCoord.st * 1.6 + vec2(tt, tt * 0.6)).r;
		float n2 = texture(RSNoiseTex, vTexCoord.st * 2.7 + vec2(0.31 - tt * 0.8, 0.57 + tt * 1.1)).r;
		float v = pow(1.0 - abs((n1 * 0.65 + n2 * 0.35) * 2.0 - 1.0), fire ? 7.0 : 12.0);
		float pulse = 0.65 + 0.35 * sin(timer * (fire ? 9.0 : 18.0) - n1 * 12.0);
		GA_Emit(material, mix(ca, cb, v * pulse), clamp(v * pulse * 1.4, 0.0, 1.0));
	}
	// ---- the hologram: lines running down it
	if (veins > 2.5 && veins < 3.5)
	{
		float line = 0.72 + 0.28 * step(0.5, fract(pixelpos.y * 0.5 + timer * 3.0));
		material.Base.rgb *= line * vec3(0.75, 1.15, 0.8);
		GA_Emit(material, vec3(0.6, 1.0, 0.7), 0.35 * smoothstep(0.94, 1.0, fract(pixelpos.y / 60.0 - timer * 0.5)));
	}
	// ---- empty: the gun's own shading in red, no shine, a slow pulse (FX Lab Guns' RS_EmptyRed.fp, the owner 2026-12-15: "until out of ammo then we turn red")
	if (veins > 3.5)
	{
		float l = dot(material.Base.rgb, vec3(0.299, 0.587, 0.114));
		material.Base.rgb = mix(material.Base.rgb, vec3(1.0, 0.235, 0.196) * (0.22 + 0.78 * l), 0.75);
		material.Bright.rgb = max(material.Bright.rgb, vec3(0.18 + 0.10 * sin(timer * 3.927)));
	}
	if (glow > 0.0) GA_Emit(material, mix(edgeKind < 0.5 ? vec3(1.0, 0.42, 0.06) : vec3(0.15, 1.0, 0.35), vec3(1.0, 0.98, 0.85), glow * glow * glow), glow);
}
