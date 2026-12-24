// WHAT THE BODY WEARS WHEN SOMETHING HAPPENS TO IT (2026-12-24, the owner: "melee all six"; the looks are his FX Lab Guns', made for skin). tools/looks.py writes the
// pack's copy, after skin.fp's own code (Shine below), and one name a look for each picture (<picture>_<look>.png). A stock shader cannot be told anything by script, so
// a look that gets worse is two names. LOOK: 1 berserk 2 the white sweep 3 glitch 4 fire 5 lightning 6 acid 7 gold. HARD: 0 the weak one, 1 the strong one.
float LkNoise(vec2 p) { return texture(LOOKNOISE, p).r; }
float LkHash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
void LkGlow(inout Material mat, vec3 c, float a) { a = clamp(a, 0.0, 1.0); mat.Base.rgb = mix(mat.Base.rgb, c, a); mat.Bright.rgb = max(mat.Bright.rgb, vec3(a)); }
// veins: where two drifting clouds cross their middle
float LkVein(vec2 uv, float t, float sharp)
{
	float n = LkNoise(uv * 2.6 + vec2(t, t * 0.6)) * 0.62 + LkNoise(uv * 5.1 + vec2(0.31 - t * 0.8, 0.57 + t * 1.1)) * 0.38;
	return pow(1.0 - abs(n * 2.0 - 1.0), sharp);
}
void SetupMaterial(inout Material mat)
{
	vec2 uv = vTexCoord.st;
#if LOOK == 3
	// the picture itself tears: slices across the world slip aside, and now and then a block of it is the wrong colour
	float step_ = floor(timer * (HARD == 1 ? 13.0 : 9.0)), burst = step(HARD == 1 ? 0.35 : 0.72, LkHash(vec2(floor(timer * 2.2), 3.0)));
	float slice = floor(pixelpos.y / 0.8), torn = step(HARD == 1 ? 0.55 : 0.72, LkHash(vec2(slice, step_))) * burst;
	vec2 slip = vec2((LkHash(vec2(slice, step_ + 7.0)) - 0.5) * (HARD == 1 ? 0.10 : 0.05) * torn, 0.0);
#endif
	Shine(mat);
	float lum = dot(mat.Base.rgb, vec3(0.30, 0.59, 0.11));
	vec3 v = normalize(uCameraPos.xyz - pixelpos.xyz), n = normalize(vWorldNormal.xyz);
	float rim = pow(1.0 - clamp(abs(dot(n, v)), 0.0, 1.0), 2.5);
#if LOOK == 1
	// a heart, twice a second: the veins swell with it
	float beat = fract(timer * 1.6), pump = exp(-beat * 5.0) + 0.7 * exp(-abs(beat - 0.28) * 14.0);
	float vein = LkVein(uv, 0.004 * timer, 15.0);
	mat.Base.rgb *= mix(vec3(1.0), vec3(1.25, 0.70, 0.66), HARD == 1 ? 0.8 : 0.4);
	LkGlow(mat, mix(vec3(0.95, 0.06, 0.02), vec3(1.0, 0.62, 0.25), vein * pump), vein * (HARD == 1 ? 0.62 + 0.55 * pump : 0.32 + 0.30 * pump));
	LkGlow(mat, vec3(1.0, 0.10, 0.04), rim * (HARD == 1 ? 0.35 + 0.35 * pump : 0.12));
#elif LOOK == 2
	LkGlow(mat, vec3(1.0, 0.98, 0.90), 0.55 + 0.45 * rim);
#elif LOOK == 3
	vec4 a = getTexel(uv + slip), b = getTexel(uv + slip * 1.7 + vec2(0.004, 0.0));
	if (torn > 0.5) { mat.Base.rgb = vec3(a.r, b.g, a.b); mat.Bright.rgb = max(mat.Bright.rgb, vec3(0.25)); }
	float block = LkHash(vec2(slice * 3.0 + floor(uv.x * 40.0), step_ + 21.0));
	LkGlow(mat, LkHash(vec2(slice, step_ + 40.0)) > 0.5 ? vec3(1.0, 0.15, 0.85) : vec3(0.10, 1.0, 0.95), torn * step(HARD == 1 ? 0.72 : 0.86, block) * 0.85);
	mat.Base.rgb *= 1.0 - 0.45 * burst * step(0.5, fract(pixelpos.y * 1.6));        // the lines of a screen
#elif LOOK == 4
	// embers under the skin, licking up it
	float e = LkVein(uv, 0.035 * timer, HARD == 1 ? 7.0 : 11.0), char_ = smoothstep(0.35, 0.75, LkNoise(uv * 3.0 + 0.4));
	mat.Base.rgb *= 1.0 - (HARD == 1 ? 0.55 : 0.25) * char_;
	LkGlow(mat, mix(vec3(1.0, 0.24, 0.0), vec3(1.0, 0.86, 0.35), e * e), e * (0.75 + 0.25 * sin(timer * 7.0 + LkNoise(uv) * 20.0)) * (HARD == 1 ? 1.15 : 0.60));
	LkGlow(mat, vec3(1.0, 0.45, 0.08), rim * (HARD == 1 ? 0.50 : 0.18));
#elif LOOK == 5
	// lightning: thin, white in the middle, never the same place twice
	float st = floor(timer * 14.0), on = step(HARD == 1 ? 0.25 : 0.60, LkHash(vec2(st, 5.0)));
	float z = LkVein(uv + vec2(LkHash(vec2(st, 1.0)), LkHash(vec2(st, 2.0))), 0.0, 26.0);
	LkGlow(mat, mix(vec3(0.10, 0.55, 1.0), vec3(1.0), z * z), z * on * 1.3);
	LkGlow(mat, vec3(0.25, 0.70, 1.0), rim * (HARD == 1 ? 0.55 : 0.22) * (0.6 + 0.4 * on));
#elif LOOK == 6
	// acid: wet patches with a bright edge that crawls
	float t = 0.012 * timer, m = LkNoise(uv * 3.2 + vec2(t, -t * 1.6)) * 0.7 + LkNoise(uv * 8.0 - vec2(t * 1.5, 0.0)) * 0.3, lv = HARD == 1 ? 0.44 : 0.56;
	float wet = smoothstep(lv, lv + 0.05, m), edge = 1.0 - smoothstep(0.0, 0.035, abs(m - lv));
	mat.Base.rgb = mix(mat.Base.rgb, vec3(0.16, 0.62, 0.05) * (0.35 + 1.3 * lum) + vec3(0.03, 0.10, 0.0), wet * 0.78);
	LkGlow(mat, vec3(0.62, 1.0, 0.20), edge * 0.85 + wet * rim * 0.6);
#elif LOOK == 7
	// solid gold: his Gold Shimmer's band of light going over it, and the room in it
	vec3 g = vec3(1.0, 0.72, 0.20), r = reflect(-v, n);
	float sky = smoothstep(-0.6, 0.9, r.y), hot = pow(max(dot(r, normalize(vec3(0.48, 0.80, 0.36))), 0.0), 18.0) + 0.6 * pow(max(dot(r, normalize(vec3(-0.70, 0.45, -0.55))), 0.0), 12.0);
	mat.Base.rgb = g * (0.16 + 0.95 * sqrt(lum) + 0.35 * sky) + vec3(1.0, 0.92, 0.70) * hot * 0.8;
	mat.Bright.rgb = max(mat.Bright.rgb, vec3(0.35));
	float s = dot(pixelpos.xyz, vec3(0.05, 0.09, 0.04)) - timer * 0.55, band = fract(s);
	LkGlow(mat, vec3(1.0, 0.97, 0.85), exp(-(band - 0.5) * (band - 0.5) / 0.0018) * 0.75 + rim * 0.35);
#endif
}
