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
	if ((RF_off & 4) != 0) return vec3(0.0);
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
				RF_ldir -= (RT_At(x) - pixelpos.xyz) * (-inversesqrt(d2 + 1.0) * min(lit, 2.0));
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
		float fl2 = fall * wav * RT_Face(n, w * inversesqrt(d2 + 1.0), 0.5) * q.g / 64.0;
		RF_ldir += w * (inversesqrt(d2 + 1.0) * fl2);
		sum += RT_B(x + 4) / 255.0 * fl2;
	}
	return sum;
}

// THE LIGHT IN THE AIR at a place (for the smoke): the beams' cones, the flares and the moving lights (a shot's
// flash, a blast, a missile, lightning). No faces and no shadows: a cloud has neither.
vec3 RT_Air(vec3 p)
{
	vec3 sum = vec3(0.0);
	vec3 head = RT_B(0);
	float ps = head.b > 0.0 ? head.b / 100.0 : 1.2;
	for (int i = 0; i < 2; i++)
	{
		if (float(i) >= head.r) break;
		int x = 8 + i * 16;
		vec3 q = RT_B(x + 7);
		float reach = q.b * 8.0;
		vec3 s = RT_B(x + 8);
		if (reach <= 0.0 || s.r <= 0.0) continue;
		vec3 w = p - RT_At(x);
		w.y *= ps;
		float d2 = dot(w, w);
		if (d2 >= reach * reach) continue;
		float d = sqrt(d2);
		vec3 ax = vec3(RT_N(x + 3), RT_N(x + 5), RT_N(x + 4)) / 8388607.5 - 1.0;
		ax.y *= ps;
		ax = normalize(ax);
		float ang = degrees(acos(clamp(dot(w, ax) / max(d, 0.001), -1.0, 1.0)));
		float inner = q.r * 0.25, outer = max(q.g * 0.25, inner + 0.5);
		float cone = 1.0 - smoothstep(inner, outer + 2.0, ang);
		if (cone <= 0.0) continue;
		sum += RT_B(x + 6) / 255.0 * (cone * smoothstep(2.0, 30.0, d) * RT_Fall(d2, reach) * s.r / 24.6);
	}
	for (int i = 0; i < 8; i++)
	{
		if (float(i) >= head.g) break;
		int x = 64 + i * 8;
		vec3 q = RT_B(x);
		float reach = q.r * 4.0;
		if (reach <= 0.0 || q.g <= 0.0) continue;
		vec3 w = RT_At(x + 1) - p;
		float t2 = dot(w, w) / (reach * reach);
		if (t2 >= 1.0) continue;
		float k = 1.0 - t2;
		sum += RT_B(x + 4) / 255.0 * (k * k * (0.35 + 0.65 / (1.0 + 8.0 * t2)) * q.g / 64.0);
	}
	for (int i = 0; i < 4; i++)
	{
		vec3 a = floor(texelFetch(hdrtex, RF_H(i, 252), 0).rgb * 255.0 + 0.5);
		float r = a.b * 4.0;
		if (r <= 0.0) continue;
		vec3 bx = floor(texelFetch(hdrtex, RF_H(i, 250), 0).rgb * 255.0 + 0.5);
		vec3 by = floor(texelFetch(hdrtex, RF_H(i, 251), 0).rgb * 255.0 + 0.5);
		vec3 d = vec3(bx.r * 256.0 + bx.g - 32768.0, a.r * 256.0 + a.g - 16384.0, by.r * 256.0 + by.g - 32768.0) - p;
		float d2 = dot(d, d);
		if (d2 >= r * r) continue;
		float att = 1.0 - d2 / (r * r);
		sum += texelFetch(hdrtex, RF_H(i, 253), 0).rgb * (att * att * 1.4);
	}
	return sum;
}

// LIGHT SHAFTS (zscript/rstl/air.zs ShaftsTick has the story). A window's sunbeam is a box: between the two planes the
// sun's rays draw through its jambs, between the two they draw through its sill and its lintel, on the room's side of
// the wall, and no farther in than where the lintel's ray meets the room's floor. RT_Slab keeps the part [u0, u1] of a
// line that lies between two such planes; RT_Shaft is the length of the eye's line, between t0 and t1, that lies in
// any of the four nearest sunlit windows' boxes (each by how much of the window the sun reaches). No samples: the
// length is exact, so a beam has clean edges and no bands at any distance.
void RT_Slab(float f0, float df, float lo, float hi, inout float u0, inout float u1)
{
	if (abs(df) < 0.00001) { if (f0 < lo || f0 > hi) u1 = u0 - 1.0; return; }
	float a = (lo - f0) / df, b = (hi - f0) / df;
	u0 = max(u0, min(a, b)); u1 = min(u1, max(a, b));
}

float RT_Shaft(vec3 ro, vec3 rd, float t0, float t1, vec3 S)
{
	float sum = 0.0;
	vec3 nS = normalize(vec3(-S.z, 0.0, S.x));
	for (int i = 0; i < 4; i++)
	{
		int x = 48 + i * 2;
		vec3 r0 = floor(texelFetch(hdrtex, RF_H(x, 250), 0).rgb * 255.0 + 0.5);
		if (r0.b <= 0.0) break;
		vec3 r1 = floor(texelFetch(hdrtex, RF_H(x, 251), 0).rgb * 255.0 + 0.5);
		// does the line come near it at all? (field.zs: the seven low bits; seen from above, from the near jamb)
		float far = mod(r1.b, 128.0) * 16.0;
		vec2 oa = vec2(r0.r * 256.0 + r0.g, r1.r * 256.0 + r1.g) - 32768.0 - ro.xz;
		oa -= rd.xz * clamp(dot(oa, rd.xz) / max(dot(rd.xz, rd.xz), 0.000001), t0, t1);
		if (far < 2032.0 && dot(oa, oa) > far * far) continue;
		vec3 r2 = floor(texelFetch(hdrtex, RF_H(x, 252), 0).rgb * 255.0 + 0.5);
		vec3 r3 = floor(texelFetch(hdrtex, RF_H(x, 253), 0).rgb * 255.0 + 0.5);
		// between the jambs first: it needs none of the heights (nS lies flat), and most lines miss most windows there. The
		// other two cuts only ever shorten the piece, so one that is gone is gone (structure lane 2026-12-21; the same sum)
		vec3 A = vec3(r0.r * 256.0 + r0.g - 32768.0, 0.0, r1.r * 256.0 + r1.g - 32768.0);
		vec3 E = vec3(r2.r * 256.0 + r2.g - 32768.0, 0.0, r3.r * 256.0 + r3.g - 32768.0) - A;
		float el = length(E);
		if (el < 1.0) continue;
		E /= el;
		float u0 = t0, u1 = t1;
		float hi = el * dot(E, nS);
		RT_Slab(dot(ro - A, nS), dot(rd, nS), min(0.0, hi), max(0.0, hi), u0, u1);
		if (u1 <= u0) continue;
		vec3 h0 = floor(texelFetch(hdrtex, RF_H(x + 1, 250), 0).rgb * 255.0 + 0.5);
		vec3 h1 = floor(texelFetch(hdrtex, RF_H(x + 1, 251), 0).rgb * 255.0 + 0.5);
		vec3 h2 = floor(texelFetch(hdrtex, RF_H(x + 1, 252), 0).rgb * 255.0 + 0.5);
		float bot = h0.r * 256.0 + h0.g - 16384.0, top = h1.r * 256.0 + h1.g - 16384.0, fz = h2.r * 256.0 + h2.g - 16384.0;
		if (top - bot < 1.0) continue;
		A.y = bot;
		vec3 nT = normalize(cross(E, S));
		hi = (top - bot) * nT.y;
		RT_Slab(dot(ro - A, nT), dot(rd, nT), min(0.0, hi), max(0.0, hi), u0, u1);
		vec3 nW = r1.b > 127.0 ? vec3(-E.z, 0.0, E.x) : vec3(E.z, 0.0, -E.x);      // into the room
		float reach = (top - fz) * max(-(S.x * nW.x + S.z * nW.z), 0.0) / max(S.y, 0.1) + 8.0;
		RT_Slab(dot(ro - A, nW), dot(rd, nW), 0.0, reach, u0, u1);
		if (u1 > u0) sum += (u1 - u0) * (r0.b / 255.0);
	}
	return min(sum, t1 - t0);
}

// DUST IN THE SUNBEAMS (owner 2026-12-19 04:50: "Faint dust beams"). With no smoke at all, the air still shows a
// sunbeam a little: the length of the eye's line to this pixel that lies in a window's beam (RT_Shaft, out to 1400
// units) is fogged by the dust in it and lit by the sun. Smoke in the beam adds its own on top. RSTLHDR x17 blue: Dust
// In Sunbeams' amount. One number is read where no sunlit window is near; that is all it costs there.
// HOW FAR THE AIR'S OWN COLOR MAY SHOW ON THIS TEXEL. On a wall, a floor or a ceiling: all of it. On a THING only where
// the thing's own texel is not black. Owner 2026-12-19 05:13, from the headset: a pale oval round every lamp and every
// pickup. Those wear a second sprite, a soft dark blob (a shadow, or a glow drawn by adding): black texels that show
// nothing. Smoke and dust mixed the air's pale color into them, and the whole blob became a pale disc. Light added to
// such a texel still shows nothing (it multiplies black), so only the mixing needed stopping. NOT reproduced on the
// rig (those sprites are his mods'); this is the one thing in the things' shader that can turn a dark sprite pale.
float RT_Solid(vec3 base)
{
#ifdef RF_WORLD
	return 1.0;
#else
	return smoothstep(0.03, 0.16, max(base.r, max(base.g, base.b)));
#endif
}

// THE REAL CAUSE, FOUND 2026-12-19 (owner 06:48, with a picture: "I'm seeing this a lot playing brutaldoom, over my
// pickups, over my decorations"): Brutal Doom hangs a wide ADDITIVE flare on every lamp and pickup (Column1Flare:
// RenderStyle Add, three times as wide as high). Its picture is a soft glow that is dim, not black, nearly to its rim,
// so RT_Solid let the smoke's and the dust's pale color into the whole of it, and an additive sprite ADDS whatever
// color it is given: the flare's whole footprint became a pale ellipse with the picture's jagged rim. Seen on the rig
// with the owner's folder on his own map (tools/field/proof/flare_in_smoke_before_after.png).
// A thing drawn additive or see-through must never be given the air's color: the air can only dim it. The engine
// draws such a thing with no alpha test, and tells the shader so: its alpha cutoff is just under 0 (hw_sprites.cpp:
// STYLEHW_NoAlphaTest -> AlphaFunc(Alpha_GEqual, 0) -> uAlphaThreshold -0.001; a solid sprite has 0.5 or 0).
bool RT_Soft()
{
#ifdef RF_WORLD
	return false;
#else
	return uAlphaThreshold < -0.0005;
#endif
}

void RF_Dust(inout Material m)
{
	if ((RF_off & 16) != 0) return;
	float amt = RF_N17.b;
	if (amt <= 0.0 || texelFetch(hdrtex, RF_H(48, 250), 0).b <= 0.0) return;
	vec3 sn = texelFetch(hdrtex, RF_H(10, 0), 0).rgb;
	if (sn.b <= 0.02 || texelFetch(hdrtex, RF_H(11, 0), 0).g * 255.0 >= 170.0) return;
	float sa = radians(sn.r * 360.0), se = radians(max(sn.g * 90.0, 8.0));
	vec3 S = vec3(cos(sa) * cos(se), sin(se), sin(sa) * cos(se));
	vec3 ro = uCameraPos.xyz, rd = pixelpos.xyz - ro;
	float len = length(rd);
	if (len < 2.0) return;
	float L = RT_Shaft(ro, rd / len, 0.0, min(len, 1400.0), S);
	if (L <= 0.5) return;
	float s = 1.0 - exp(-L * 0.0052 * amt);
	if (RT_Soft()) { m.Base.rgb *= 1.0 - s * 0.55; return; }      // a flare, a puff, a ghost: the dust only dims it
	m.Base.rgb = mix(m.Base.rgb, vec3(0.9, 0.87, 0.8), s * 0.55 * RT_Solid(m.Base.rgb));
	m.Bright.rgb += texelFetch(hdrtex, RF_H(1, 0), 0).rgb * (2.5 * s);
}

// THE AIR REMEMBERS THE FIGHT (zscript/rstl/air.zs; owner 2026-12-19 01:17). Up to 6 clouds of smoke, each a ball.
// This pixel is fogged by how much of the eye's line to it runs inside each ball (thick through the middle, thin at
// the rim), and the fog takes the light where that line is deepest in the cloud: a beam shows in it, a flare makes it
// glow, a shot lights it from inside. In a dark room unlit smoke is dark. In Wireframe World only lit smoke shows.
void RF_Smoke(inout Material m)
{
	if ((RF_off & 8) != 0) return;
	vec3 a0 = floor(texelFetch(hdrtex, RF_H(32, 252), 0).rgb * 255.0 + 0.5);
	if (a0.b <= 0.0) return;
	vec3 ro = uCameraPos.xyz, rd = pixelpos.xyz - ro;
	float len = length(rd);
	if (len < 2.0) return;
	rd /= len;
	float tot = 0.0;
	vec3 lit = vec3(0.0), col = vec3(0.0);
	// the sun, for the shafts (RSTLHDR x10: its angle, its height, its strength; x1: its color; x11 green: the hour):
	// read only when this line hits a cloud (optimization lane 2026-12-19, plan A11a: most pixels miss every cloud;
	// the same values, read at the first hit instead of on every pixel)
	bool sunRead = false, sunOn = false;
	vec3 sund = vec3(0.0), sunc = vec3(0.0);
	for (int i = 0; i < 6; i++)
	{
		vec3 bx = floor(texelFetch(hdrtex, RF_H(32 + i, 250), 0).rgb * 255.0 + 0.5);
		if (bx.b <= 0.0) break;
		vec3 by = floor(texelFetch(hdrtex, RF_H(32 + i, 251), 0).rgb * 255.0 + 0.5);
		// seen from above first: a line that passes the ball there misses it (structure lane 2026-12-21; its height is a third number)
		vec2 of = vec2(bx.r * 256.0 + bx.g, by.r * 256.0 + by.g) - 32768.0 - ro.xz;
		float rf = max(bx.b * 2.0, 8.0), hl = dot(rd.xz, rd.xz);
		of -= rd.xz * (hl > 0.000001 ? dot(of, rd.xz) / hl : 0.0);
		if (dot(of, of) > rf * rf + 0.5) continue;
		vec3 a = i == 0 ? a0 : floor(texelFetch(hdrtex, RF_H(32 + i, 252), 0).rgb * 255.0 + 0.5);
		if (a.b <= 0.0) break;
		vec3 c = vec3(bx.r * 256.0 + bx.g - 32768.0, a.r * 256.0 + a.g - 16384.0, by.r * 256.0 + by.g - 32768.0);
		float r = max(bx.b * 2.0, 8.0);
		vec3 oc = c - ro;
		float tm = dot(oc, rd);
		float d2 = dot(oc, oc) - tm * tm;
		if (d2 >= r * r) continue;
		float h = sqrt(r * r - d2);
		float t0 = max(tm - h, 0.0), t1 = min(tm + h, len);
		if (t1 <= t0) continue;
		float rim = 1.0 - d2 / (r * r);
		float amt = (t1 - t0) / r * (0.3 + 0.7 * rim) * rim * (a.b / 255.0);
		lit += RT_Air(ro + rd * clamp(tm, t0, t1)) * amt;
		if (!sunRead)
		{
			sunRead = true;
			vec3 sn = texelFetch(hdrtex, RF_H(10, 0), 0).rgb;
			sunOn = sn.b > 0.02 && texelFetch(hdrtex, RF_H(11, 0), 0).g * 255.0 < 170.0;
			float sa = radians(sn.r * 360.0), se = radians(max(sn.g * 90.0, 8.0));
			sund = vec3(cos(sa) * cos(se), sin(se), sin(sa) * cos(se));
			sunc = texelFetch(hdrtex, RF_H(1, 0), 0).rgb * 2.5;
		}
		// LIGHT SHAFTS: the part of this line through the cloud that lies in a window's sunbeam
		if (sunOn) lit += sunc * (RT_Shaft(ro, rd, t0, t1, sund) / max(t1 - t0, 0.01)) * amt;
		col += texelFetch(hdrtex, RF_H(32 + i, 253), 0).rgb * amt;
		tot += amt;
	}
	if (tot <= 0.001) return;
	float f = 1.0 - exp(-tot * 1.3);
	lit /= tot; col /= tot;
	float black = texelFetch(hdrtex, RF_H(6, 0), 0).g;                 // Wireframe World: only lit smoke shows
	float shown = f * mix(1.0, clamp(dot(lit, vec3(0.4)), 0.0, 1.0), black);
	if (RT_Soft()) { m.Base.rgb *= 1.0 - shown; return; }          // a flare, a puff, a ghost: the smoke only dims it
	m.Base.rgb = mix(m.Base.rgb, col, shown * RT_Solid(m.Base.rgb));
	m.Bright.rgb = m.Bright.rgb * (1.0 - 0.35 * f) + lit * (f * 0.9);
}

