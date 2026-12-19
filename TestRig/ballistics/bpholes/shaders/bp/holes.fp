// TEST ONLY (ballistics lane, 2026-12-19): bullet damage drawn by the surface's own shader from a data picture.
// BPIMP is 256 x 264. Rows 0..255: one impact per 16-unit cell of the world, the map wrapped every 1024 units in x and y
// and every 256 units in height:  u = (cx & 63) + 64 * (cz & 3),  v = (cy & 63) + 64 * ((cz >> 2) & 3).
//   red   = offset in the cell: x (high 4 bits), y (low 4 bits), map units
//   green = offset z (high 4 bits), kind (bits 2-3: 0 none, 1 pit, 2 metal scar, 3 scorch), size (bits 0-1)
//   blue  = which wrap this is: (cx >> 6) & 7, ((cy >> 6) & 7) << 3, ((cz >> 4) & 3) << 6   (a far copy never shows)
// Rows 258 and 261, x 255: the marker (magenta, green) that says which way up this driver reads a canvas.
bool BH_up;
ivec2 BH_T(int u, int r) { return ivec2(u, BH_up ? r : 263 - r); }

bool BH_Mark()
{
	vec3 a = texelFetch(imptex, ivec2(255, 258), 0).rgb, b = texelFetch(imptex, ivec2(255, 261), 0).rgb;
	if (a.r > 0.9 && a.g < 0.1 && a.b > 0.9 && b.g > 0.9 && b.r < 0.1) { BH_up = true; return true; }
	a = texelFetch(imptex, ivec2(255, 5), 0).rgb; b = texelFetch(imptex, ivec2(255, 2), 0).rgb;
	if (a.r > 0.9 && a.g < 0.1 && a.b > 0.9 && b.g > 0.9 && b.r < 0.1) { BH_up = false; return true; }
	return false;
}

float BH_Hash(vec3 p) { return fract(sin(dot(p, vec3(12.9898, 78.233, 37.719))) * 43758.5453); }

void SetupMaterial(inout Material material)
{
	SetMaterialProps(material, vTexCoord.st);
	if (!BH_Mark()) return;
	if (distance(pixelpos.xyz, uCameraPos.xyz) > 900.0) return;
	// the map's own axes: x, y, height. Whole map units, so a pit has hard pixels at Doom's scale.
	vec3 p = floor(vec3(pixelpos.x, pixelpos.z, pixelpos.y)) + 0.5;
	ivec3 base = ivec3(floor((p - 8.0) / 16.0));
	float pit = 0.0, rim = 0.0, scar = 0.0, soot = 0.0;
	for (int k = 0; k < 8; k++)
	{
		ivec3 c = base + ivec3(k & 1, (k >> 1) & 1, (k >> 2) & 1);
		vec3 t = texelFetch(imptex, BH_T((c.x & 63) + 64 * (c.z & 3), (c.y & 63) + 64 * ((c.z >> 2) & 3)), 0).rgb;
		int r = int(t.r * 255.0 + 0.5), g = int(t.g * 255.0 + 0.5), b = int(t.b * 255.0 + 0.5);
		int kind = (g >> 2) & 3;
		if (kind == 0) continue;
		if (b != (((c.x >> 6) & 7) | (((c.y >> 6) & 7) << 3) | (((c.z >> 4) & 3) << 6))) continue;
		vec3 at = vec3(c) * 16.0 + vec3(float(r >> 4), float(r & 15), float(g >> 4)) + 0.5;
		float rad = 1.6 + float(g & 3) * 1.1;
		vec3 dv = p - at;
		float d = length(dv);
		// a ragged edge: the radius changes from texel to texel
		float rr = rad * (0.75 + 0.5 * BH_Hash(floor(p) + vec3(c)));
		if (kind == 3) { soot = max(soot, 1.0 - smoothstep(rad * 0.6, rad * 2.6, d)); continue; }
		float core = 1.0 - step(rr * 0.62, d);
		float edge = (1.0 - step(rr, d)) * (1.0 - core);
		if (kind == 1) { pit = max(pit, core); rim = max(rim, edge); }
		else { scar = max(scar, core); pit = max(pit, edge * 0.6); }
	}
	vec3 col = material.Base.rgb;
	col = mix(col, col * 0.55, soot);
	col = mix(col, min(vec3(1.0), col * 1.35 + 0.10), rim);          // chipped, lighter plaster round the hole
	col = mix(col, vec3(0.78, 0.80, 0.84), scar);                    // bare bright metal
	col = mix(col, col * 0.10, pit);                                 // the hole
	material.Base.rgb = col;
}
