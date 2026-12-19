// RSQ Ballistics: bullet damage drawn by the surface itself from a data picture (zscript/rsqbl/marks.zs paints it).
// RSQBLIMP is 256 x 264. Rows 0..255: one mark for each 8-unit cube of the world, the map wrapped every 256 units in x
// and y and every 512 in height:  u = (cx & 31) + 32 * (cz & 7),  v = (cy & 31) + 32 * ((cz >> 3) & 7).
//   red   = offset x (bits 5-7), offset y (bits 2-4), kind (bits 0-1: 0 none, 1 pit, 2 metal scar, 3 scorch)
//   green = offset z (bits 5-7), size (bits 3-4), which wrap in height (bits 0-2: (cz >> 6) & 7)
//   blue  = which wrap across: ((cx >> 5) & 15) << 4, (cy >> 5) & 15            (so a far copy never shows)
// Rows 258 and 261, x 255: the marker (magenta, green) that says which way up this driver reads a canvas.
// TO READ IT FROM ANOTHER SHADER (the lighting lane's world shader): everything below RB_Mark is the reader; it needs
// the map place of the pixel and the sampler, nothing else.
bool RB_up;
ivec2 RB_T(int u, int r) { return ivec2(u, RB_up ? r : 263 - r); }

bool RB_Mark()
{
	vec3 a = texelFetch(rsqblimp, ivec2(255, 258), 0).rgb, b = texelFetch(rsqblimp, ivec2(255, 261), 0).rgb;
	if (a.r > 0.9 && a.g < 0.1 && a.b > 0.9 && b.g > 0.9 && b.r < 0.1) { RB_up = true; return true; }
	a = texelFetch(rsqblimp, ivec2(255, 5), 0).rgb; b = texelFetch(rsqblimp, ivec2(255, 2), 0).rgb;
	if (a.r > 0.9 && a.g < 0.1 && a.b > 0.9 && b.g > 0.9 && b.r < 0.1) { RB_up = false; return true; }
	return false;
}

float RB_Hash(vec3 p) { return fract(sin(dot(p, vec3(12.9898, 78.233, 37.719))) * 43758.5453); }

// what the marks do to this pixel's own color
vec3 RB_Marks(vec3 col)
{
	// the map's own axes: x, y, height. Whole map units, so a pit has hard pixels at Doom's scale.
	vec3 p = floor(vec3(pixelpos.x, pixelpos.z, pixelpos.y)) + 0.5;
	ivec3 base = ivec3(floor((p - 4.0) / 8.0));
	float pit = 0.0, rim = 0.0, scar = 0.0, soot = 0.0;
	for (int k = 0; k < 8; k++)
	{
		ivec3 c = base + ivec3(k & 1, (k >> 1) & 1, (k >> 2) & 1);
		vec3 t = texelFetch(rsqblimp, RB_T((c.x & 31) + 32 * (c.z & 7), (c.y & 31) + 32 * ((c.z >> 3) & 7)), 0).rgb;
		int r = int(t.r * 255.0 + 0.5), g = int(t.g * 255.0 + 0.5), b = int(t.b * 255.0 + 0.5);
		int kind = r & 3;
		if (kind == 0) continue;
		if ((g & 7) != ((c.z >> 6) & 7) || b != ((((c.x >> 5) & 15) << 4) | ((c.y >> 5) & 15))) continue;
		vec3 at = vec3(c) * 8.0 + vec3(float((r >> 5) & 7), float((r >> 2) & 7), float((g >> 5) & 7)) + 0.5;
		float rad = 1.5 + float((g >> 3) & 3) * 0.95;
		float d = length(p - at);
		if (kind == 3) { soot = max(soot, 1.0 - smoothstep(rad * 0.5, rad * 1.7, d)); continue; }
		// a ragged edge: the radius changes from texel to texel
		float rr = rad * (0.75 + 0.5 * RB_Hash(floor(p) + vec3(c)));
		float core = 1.0 - step(rr * 0.62, d);
		float edge = (1.0 - step(rr, d)) * (1.0 - core);
		if (kind == 1) { pit = max(pit, core); rim = max(rim, edge); }
		else { scar = max(scar, core); pit = max(pit, edge * 0.6); }
	}
	col = mix(col, col * 0.5, soot);
	col = mix(col, min(vec3(1.0), col * 1.35 + 0.10), rim);          // chipped, paler plaster round the hole
	col = mix(col, vec3(0.78, 0.80, 0.84), scar);                    // bare bright metal
	col = mix(col, col * 0.10, pit);                                 // the hole
	return col;
}

void SetupMaterial(inout Material material)
{
	SetMaterialProps(material, vTexCoord.st);
	if (!RB_Mark()) return;
	if (distance(pixelpos.xyz, uCameraPos.xyz) > 900.0) return;
	material.Base.rgb = RB_Marks(material.Base.rgb);
}
