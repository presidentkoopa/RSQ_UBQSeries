// RSQ Droplets: a tile. RSQ Optimization draws its painted Brutal Doom blood with this same file (Gore/tools/paint_shader.py
// copies it there): change it here, then run that.
// The canvas holds blood colours on black; black is no blood.
//
// THE SKIN VERSION (RSDR_SKIN defined; owner 2026-12-17 02:17, close the gaps). The same look on blood that is still a
// sprite or a model: Brutal Doom's spot, pool and footprint skins (models/bloodspot, RSQ Optimization) and Babel's floor
// spot sprites (BLD1, RSQ Droplets), so blood looks the same while it lands and where it cannot be painted (slopes, 3D
// floors, ceilings). It reads the sprite's or skin's own texture (tex, already translated to the blood's colour), its
// alpha is the mask and the height, and it never dries (only a canvas keeps a mark's age).
//
// WET BLOOD AND NEON BLOOD (owner 2026-12-16 18:21, "agreed, engage"). Both work on the pixels that already show blood,
// from the tile's own canvas; nothing is painted for them and no actor is added.
//   Wet Blood: the canvas is read as a height (blood or not), its slope from four neighbouring texels. The slope darkens
//   a thick rim round every mark and tilts the surface for a glint from a light just above your eyes, so the glint
//   slides across pools and splats as your head moves.
//   Living Pools (blue): where the blood is deep (blood six texels out in every direction) and the tile is a floor, two
//   slow waves in world space tilt the surface and shade it in soft bands, so a pool's glint shimmers and crawls.
//   Splats and thin rims stay still: only big pools hold enough blood. Needs Wet Blood (the waves move its glint).
//   Fresh and Dried: a dried mark's texels have alpha 0.5 (zscript/rsdr/paint.zs Dry). Dried blood is darker and
//   browner and matte: no glint and no ripple. Its rim stays (blood dries darkest at its edge), and its neon is dimmer.
//   Neon Blood: the same rims glow fullbright in the blood's own colour, pulsing slowly, so blood reads in the dark.
// Their switches are the 4 x 4 canvas rsdrflags (red Wet, green Neon), painted by zscript/rsdr/paint.zs Looks(): a
// material shader cannot read a setting. Both off is the plain blood of before.
// Engine inputs (QuestZDoom 17.3 = GZDoom 4.14 main.fp / main.vp): vTexCoord, pixelpos, uCameraPos, timer, Material.
// Floats are written with a dot everywhere: Quest compiles this as GLSL ES 3.10. This file defines no light hook and
// never spells its name (the engine searches the text for it; see RSQ GITD Neon's shaders).

#ifdef RSDR_SKIN
#define RSDR_TEX tex
#else
#define RSDR_TEX bloodtex
#endif

float RSDR_Max(vec3 c)
{
	return max(c.r, max(c.g, c.b));
}

// blood's height: 0 bare, 1 blood (a soft step over the darkest rims)
float RSDR_H(vec2 uv)
{
#ifdef RSDR_SKIN
	return smoothstep(0.1, 0.9, texture(RSDR_TEX, uv).a);
#else
	return smoothstep(0.03, 0.30, RSDR_Max(texture(RSDR_TEX, uv).rgb));
#endif
}

void SetupMaterial(inout Material material)
{
	vec2 uv = vTexCoord.st;
	// derivatives first: never after a branch or a discard
	vec3 dpx = dFdx(pixelpos.xyz);
	vec3 dpy = dFdy(pixelpos.xyz);
	vec2 dux = dFdx(uv);
	vec2 duy = dFdy(uv);

#ifdef RSDR_SKIN
	vec4 c = getTexel(uv);
	float m = RSDR_Max(c.rgb);
	material.Base = c;
	if (c.a <= 0.01) return;
	float fresh = 1.0;
#else
	vec4 c = texture(RSDR_TEX, uv);
	float m = RSDR_Max(c.rgb);
	material.Base = vec4(c.rgb, m > 0.03 ? 1.0 : 0.0);
	if (m <= 0.03) return;
	// 1 fresh, 0 dried (smooth across a filtered edge)
	float fresh = smoothstep(0.6, 0.95, c.a);
	material.Base.rgb = mix(c.rgb * vec3(0.5, 0.42, 0.4), c.rgb, fresh);
#endif

	vec4 fl = texture(rsdrflags, vec2(0.5, 0.5));
	bool wet = fl.r > 0.5;
	bool neon = fl.g > 0.5;
	bool ripple = fl.b > 0.5;
	if (!wet && !neon) return;

	// the slope: 1.5 texels each way, so a rim is about three texels thick
	vec2 ts = 1.5 / vec2(textureSize(RSDR_TEX, 0));
	float hl = RSDR_H(uv - vec2(ts.x, 0.0));
	float hr = RSDR_H(uv + vec2(ts.x, 0.0));
	float hd = RSDR_H(uv - vec2(0.0, ts.y));
	float hu = RSDR_H(uv + vec2(0.0, ts.y));
	vec2 g = vec2(hr - hl, hu - hd);
	float edge = clamp(length(g), 0.0, 1.0);

	if (wet)
	{
		// a thick dark rim where the blood thins out
		material.Base.rgb *= mix(1.0, 0.5, edge);
		// the tile's own frame from the derivatives, its normal turned toward the eye
		vec3 N = normalize(cross(dpx, dpy));
		vec3 V = normalize(uCameraPos.xyz - pixelpos.xyz);
		if (dot(N, V) < 0.0) N = -N;
		vec3 p1 = cross(dpy, N);
		vec3 p2 = cross(N, dpx);
		vec3 T = p1 * dux.x + p2 * duy.x;
		vec3 B = p1 * dux.y + p2 * duy.y;
		float k = inversesqrt(max(max(dot(T, T), dot(B, B)), 1.0e-12));
		vec3 n = normalize(N - (T * g.x + B * g.y) * k * 0.9);
		// Living Pools: only on a floor (the eye-facing normal points up; y is up) and only deep in a pool
		if (ripple && fresh > 0.0 && N.y > 0.7)
		{
			vec2 tw = 6.0 / vec2(textureSize(RSDR_TEX, 0));
			float deep = min(min(RSDR_H(uv - vec2(tw.x, 0.0)), RSDR_H(uv + vec2(tw.x, 0.0))),
			                 min(RSDR_H(uv - vec2(0.0, tw.y)), RSDR_H(uv + vec2(0.0, tw.y))));
			deep = smoothstep(0.5, 1.0, deep) * (1.0 - edge) * fresh;
			if (deep > 0.0)
			{
				vec2 p = pixelpos.xz;
				float w1 = dot(p, vec2(0.26, 0.12)) - timer * 2.2;
				float w2 = dot(p, vec2(-0.09, 0.24)) - timer * 1.6;
				vec2 slope = (vec2(0.26, 0.12) * cos(w1) + vec2(-0.09, 0.24) * cos(w2)) * (0.9 * deep);
				n = normalize(n + vec3(slope.x, 0.0, slope.y));
				material.Base.rgb *= 1.0 + 0.24 * deep * (sin(w1) + sin(w2)) * 0.5;
			}
		}
		// a light a little above the eye (y is up), the glint where the surface faces between it and the eye
		vec3 L = normalize(V + vec3(0.0, 0.7, 0.0));
		vec3 Hv = normalize(L + V);
		float s = pow(max(dot(n, Hv), 0.0), 48.0) * fresh;
		vec3 glint = vec3(1.0, 0.92, 0.88) * (s * 0.55 * (0.35 + 0.65 * (1.0 - edge)));
		material.Base.rgb += glint;
		material.Bright.rgb = max(material.Bright.rgb, glint * 0.5);
	}

	if (neon)
	{
		// the blood's own hue at full strength, on the rims, breathing slowly (each spot a little out of step)
		float pulse = 0.55 + 0.45 * sin(timer * 2.2 + (pixelpos.x + pixelpos.z) * 0.02);
		float rim = edge * pulse * mix(0.5, 1.0, fresh);
		vec3 hot = clamp(c.rgb / max(m, 0.001) * 1.15, 0.0, 1.0);
		material.Base.rgb = mix(material.Base.rgb, hot, rim * 0.6);
		material.Bright.rgb = max(material.Bright.rgb, vec3(rim * 0.85));
	}
}
