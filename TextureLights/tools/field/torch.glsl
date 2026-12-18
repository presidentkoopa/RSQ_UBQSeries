// THE FLASHLIGHT AND FLARES in the field (zscript/rstl/torch.zs paints the numbers and says what each texel holds:
// RSTLHDR row 254). A beam is a cone worked out for this pixel; a flare is a point light that wavers. With nothing
// lit this costs one read.
vec3 RT_B(int x)
{
	return floor(texelFetch(hdrtex, RF_H(x, 254), 0).rgb * 255.0 + 0.5);
}

// one 24-bit number a texel
float RT_N(int x)
{
	vec3 a = RT_B(x);
	return a.r * 65536.0 + a.g * 256.0 + a.b;
}

// a place, three texels from x (the map's x, y, z in 256ths of a unit), in the shader's own axes (x, height, y)
vec3 RT_At(int x)
{
	return vec3(RT_N(x), RT_N(x + 2), RT_N(x + 1)) / 256.0 - 32768.0;
}

// how much of a light a surface facing n takes from the direction l (a unit vector toward the light). A thing has
// no face (n is nothing, or the way to the eye): it takes all of it from in front and less from behind.
float RT_Face(vec3 n, vec3 l, float wrap)
{
	if (dot(n, n) < 0.25) return 1.0;
	return clamp(dot(n, l) * (1.0 - wrap) + wrap, 0.0, 1.0);
}

// how a beam's light falls with the distance: all of it at the lens, gone at the reach (torch.zs TorchFall is the same sum)
float RT_Fall(float d2, float reach)
{
	float k = 1.0 - min(d2 / (reach * reach), 1.0);
	return k * k * (0.45 + 0.55 / (1.0 + d2 / (400.0 * 400.0)));
}

vec3 RF_Torch(vec3 n)
{
	vec3 head = RT_B(0);
	if (head.r + head.g <= 0.0) return vec3(0.0);
	vec3 sum = vec3(0.0);
	// The map is drawn taller than it is (Doom's pixels are not square: 1.2). A cone that is round in map units would
	// land as an upright oval, so the cone is worked out in the space the player sees.
	float ps = head.b > 0.0 ? head.b / 100.0 : 1.2;

	// ---- the beams ----
	for (int i = 0; i < 2; i++)
	{
		if (float(i) >= head.r) break;
		int x = 8 + i * 16;
		vec3 q = RT_B(x + 7);                       // inner angle * 4, outer angle * 4, reach / 8
		float reach = q.b * 8.0;
		if (reach <= 0.0) continue;
		vec3 s = RT_B(x + 8);                       // strength * 64, the bounce's strength * 255, the bounce's reach / 4
		vec3 hue = RT_B(x + 6) / 255.0;
		vec3 w = pixelpos.xyz - RT_At(x);           // from the lens to this pixel
		w.y *= ps;
		float d2 = dot(w, w);
		if (d2 < reach * reach && s.r > 0.0)
		{
			float d = sqrt(d2);
			vec3 ax = vec3(RT_N(x + 3), RT_N(x + 5), RT_N(x + 4)) / 8388607.5 - 1.0;
			ax.y *= ps;
			ax = normalize(ax);
			float ang = degrees(acos(clamp(dot(w, ax) / max(d, 0.001), -1.0, 1.0)));
			float inner = q.r * 0.25, outer = max(q.g * 0.25, inner + 0.5);
			// the spot, soft between the two angles; a hotter middle; one faint ring where a reflector's edge shows;
			// and the spill, the dim light a lens throws wide round its spot
			float spot = 1.0 - smoothstep(inner, outer, ang);
			float hot = 1.0 - smoothstep(0.0, inner + 1.5, ang);
			float ring = exp(-pow((ang - outer * 0.78) / (outer * 0.07 + 0.3), 2.0));
			float spill = 1.0 - smoothstep(outer * 0.6, outer * 1.9 + 12.0, ang);
			float cone = spot * (0.8 + 0.2 * hot) + ring * 0.035 + spill * spill * 0.055;
			if (cone > 0.0)
			{
				// nothing within a hand's width of the lens (the hand that holds it, the flashlight itself)
				float clear = smoothstep(2.0, 9.0, d);
				// 2.6 at strength 1, then a soft shoulder: the middle of the spot is at full light out to ten meters, and
				// stays the beam's own color there (light added past full would wash a pink beam's middle white)
				float lit = cone * clear * RT_Fall(d2, reach) * RT_Face(n, -w / max(d, 0.001), 0.45) * s.r / 24.6;
				lit *= RF_Shadow(n, RT_At(x));
				sum += hue * (1.0 - exp(-1.25 * lit));
			}
		}
		// THE BOUNCE: what the lit spot throws back on the room round it
		if (s.g > 0.0)
		{
			float br = s.b * 4.0;
			vec3 bw = RT_At(x + 9) - pixelpos.xyz;
			float b2 = dot(bw, bw);
			if (b2 < br * br)
			{
				float k = 1.0 - b2 / (br * br);
				sum += hue * (k * k * RT_Face(n, bw * inversesqrt(b2 + 1.0), 0.45) * s.g / 255.0);
			}
		}
	}

	// ---- the flares ----
	for (int i = 0; i < 8; i++)
	{
		if (float(i) >= head.g) break;
		int x = 64 + i * 8;
		vec3 q = RT_B(x);                           // reach / 4, strength * 64, a number of its own
		float reach = q.r * 4.0;
		if (reach <= 0.0 || q.g <= 0.0) continue;
		vec3 w = RT_At(x + 1) - pixelpos.xyz;       // from this pixel to the flare
		float d2 = dot(w, w);
		if (d2 >= reach * reach) continue;
		float t2 = d2 / (reach * reach);
		float k = 1.0 - t2;
		float fall = k * k * (0.35 + 0.65 / (1.0 + 8.0 * t2));
		fall *= 1.0 + 1.5 / (1.0 + d2 / (56.0 * 56.0));      // white-hot close to the flame: the floor it lies on, the hand that holds it
		// it wavers as a flame does: two slow beats and a fast one, each flare on its own count
		float ph = q.b * 0.37;
		float wav = 1.0 + 0.05 * sin(timer * 11.0 + ph) * sin(timer * 4.3 + ph * 1.7) + 0.03 * sin(timer * 27.0 + ph * 2.3);
		// a flare lies on the floor: its light is taken from a hand's width above it, so the floor it lies on is no shadow
		fall *= RF_Shadow(n, RT_At(x + 1) + vec3(0.0, 6.0, 0.0));
		sum += RT_B(x + 4) / 255.0 * (fall * wav * RT_Face(n, w * inversesqrt(d2 + 1.0), 0.5) * q.g / 64.0);
	}
	return sum;
}
