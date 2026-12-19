// DARKNESS IN THE FIELD (zscript/rstl/dark.zs has the whole story and says what each number of RSTLHDR row 255 holds).
// The engine lights a pixel with   min(room light + glow band, 1)   and then adds the brightmap slot. What comes back
// from RF_Dark goes into that slot, so less than nothing takes light away. Only THE ROOM'S OWN LIGHT is ever taken
// (the sector's light, with the brightening Doom adds near the eye): the same sum the engine is about to do is done
// here, and a part of it is handed back with a minus sign. What the field added (lit), Glow In The Dark's band, Neon's
// lines and a texture's lit pixels are never touched, so at full darkness a pixel is exactly   lit pixels + neon +
// band + field light   on black, and a lamp's pool keeps the soft edge the field gave it.
// The text of this file is pasted into every field shader (build_field.py), the world's and the things'.
const float RD_PUSH = @PUSH@;       // build_field.py: 10.0 in the world's shaders, 0.0 in the things' (that is how this file tells them apart)

// the room's light at this pixel as main.fp works it out, before the glow band
vec3 RD_RoomLight()
{
	vec3 c = vColor.rgb;
#ifndef SHADER_LITE
	if (uLightLevel >= 0.0) c *= 1.0 - R_DoomLightingEquation(uLightLevel);
	else if (uFogEnabled > 0)
	{
		float fd = max(16.0, uFogEnabled == 1 ? pixelpos.w : distance(pixelpos.xyz, uCameraPos.xyz));
		if (fd < uLightDist) c *= uLightFactor - (fd / uLightDist) * (uLightFactor - 1.0);
		c *= exp2(uFogDensity * fd);
	}
#endif
	return c;
}

// the engine's glow band at this pixel (walls in a glowing room; nothing anywhere else)
vec3 RD_BandLight()
{
	vec3 band = vec3(0.0);
#ifndef SHADER_LITE
	if (uGlowTopColor.a > 0.0 && glowdist.x < uGlowTopColor.a) band += desaturate(uGlowTopColor * (1.0 - glowdist.x / uGlowTopColor.a)).rgb;
	if (uGlowBottomColor.a > 0.0 && glowdist.y < uGlowBottomColor.a) band += desaturate(uGlowBottomColor * (1.0 - glowdist.y / uGlowBottomColor.a)).rgb;
#endif
	return band;
}

// A THING: does the room light it at all? A plasma ball, a lamp post, a muzzle flash and the VR hands and guns are
// drawn at full brightness, and to a shader that is the same as standing in a room at light 255. What tells them
// apart is the room's sprite color: the engine multiplies a thing by it ONLY when the room lights the thing
// (hw_sprites.cpp), and dark.zs marks every room's (Glow In The Dark's own tint is such a mark already). No mark and
// full light: it shines by itself, nothing is taken. Whatever is within arm's reach of the eye is never darkened
// either (your hands, your gun, a monster at your throat).
bool RD_Coded(ivec3 ic)
{
	return (ic.b & 1) == 1 && ic.r >= 190 && ic.g >= 190 && ic.b >= 190 && ic.r + ic.g + ic.b < 765;
}

float RD_Thing(ivec3 ic, float amount, float dist, float lv)
{
	if (amount <= 0.0) return 0.0;
	float k = RD_Coded(ic) ? 1.0 : 1.0 - smoothstep(0.955, 0.985, lv);
	return amount * k * smoothstep(48.0, 80.0, dist);
}

// BRIGHT ROOMS (zscript/rstl/rooms.zs, RF_Room). A small bright sector in a darker room is a mapper's lamp: the spot
// under a fixture. Darkness must not put that out, or its soft skirt would lie round a black hole. So, by the room
// canvas:
//   inside a bright room that dark.zs calls a LAMP'S SPOT (it has lamp flats, or it is small): only the light it
//     shares with the rooms round it is the darkness's to take; what it has over them stays (x: that share, 0 to 1);
//   in or near any other bright room (a hall next to a dim corridor: nothing there says what lights it): all of its
//     light is taken, and the soft edge RF_Room gave it is taken with it (back: that edge, to be taken by as much;
//     the edge of a room under the open sky only as far as Darkness Under The Sky, sky, says).
bool RD_Bit(int x, int id)
{
	ivec3 q = ivec3(floor(texelFetch(hdrtex, RF_H(x + id / 24, 255), 0).rgb * 255.0 + 0.5));
	return ((((q.r << 16) | (q.g << 8) | q.b) >> (id % 24)) & 1) == 1;
}

float RD_Rooms(vec3 n, float lv, float sky, out vec3 back)
{
	back = vec3(0.0);
	vec2 eye = abs(pixelpos.xz - uCameraPos.xz);
	if (max(eye.x, eye.y) >= 1536.0) return 1.0;
	ivec2 b = ivec2(floor((pixelpos.xz + n.xz * RD_PUSH) / 16.0 - 0.5));
	vec3 best = RF_RoomTap(b), c = RF_RoomTap(b + ivec2(1, 0));
	if (c.r > best.r) best = c;
	c = RF_RoomTap(b + ivec2(0, 1));
	if (c.r > best.r) best = c;
	c = RF_RoomTap(b + ivec2(1, 1));
	if (c.r > best.r) best = c;
	if (best.r <= 0.0) return 1.0;
	int id = int(floor(best.g * 255.0 + 0.5));
	vec3 ei = texelFetch(hdrtex, RF_H(id, 3), 0).rgb;
	if (ei.b <= 0.0) return 1.0;                             // a pool: its light is the field's own, it stays
	float now = dot(texelFetch(hdrtex, RF_H(id, 2), 0).rgb * 2.0, vec3(0.299, 0.587, 0.114));
	bool inside = now > 0.002 && mod(best.b, 2.0) > 0.5 && lv >= ei.b * now - 0.06;      // RF_Room's own test
	float fade = 1.0 - smoothstep(1400.0, 1536.0, max(eye.x, eye.y));
	if (!RD_Bit(8, id))
	{
		back = RF_Room(n, texelFetch(hdrtex, RF_H(3, 0), 0).b);
		if (!RD_Bit(24, id)) return 1.0;
		// the open sky's group: its soft edge indoors is daylight coming in, and a sill or a door frame that is as
		// bright as the yard (in the group, but under a roof) takes the darkness as the yard does
		back *= sky;
		return inside ? mix(1.0, sky, fade) : 1.0;
	}
	if (!inside) return 1.0;
	float e0 = RF_E(lv);
	if (e0 <= 0.001) return 1.0;
	return mix(1.0, clamp(RF_E(min(ei.r, lv)) / e0, 0.0, 1.0), fade);
}

// DARK CORNERS (the world's shaders only: a material's canvases are #defines, and the things' shaders are not given
// the floor's and the ceiling's). Light does not reach into a corner as it reaches an open floor. How much of the
// room's light is taken there, 0 to 1:
//   a floor or a ceiling: by the distance to the nearest wall rising from it (glow.zs's canvases; the same reading of
//     them as RF_Glow: a texel on a higher floor is a wall right there, one on a lower floor says nothing);
//   a wall: by the height over its floor and under its ceiling: the engine's own glowdist where the room glows,
//     else the floor's and the ceiling's heights from the same canvases, a step into the room.
// It dies away as exp(-distance / 14): two thirds gone 14 units out, all but gone at 48.
#ifdef glftex
float RD_PlaneDist(vec2 at, bool top, bool nearest, out float z)
{
	vec2 p = at / 16.0 - 0.5;
	vec2 f = nearest ? step(vec2(0.5), fract(p)) : fract(p);
	ivec2 b = ivec2(floor(p));
	float ds = 0.0, dw = 0.0, zs = 0.0, zw = 0.0;
	for (int i = 0; i < 4; i++)
	{
		ivec2 o = ivec2(i & 1, i >> 1);
		float w = (o.x == 1 ? f.x : 1.0 - f.x) * (o.y == 1 ? f.y : 1.0 - f.y);
		if (w <= 0.0) continue;
		vec3 q;
		if (top) q = texelFetch(glctex, RF_W(b + o), 0).rgb; else q = texelFetch(glftex, RF_W(b + o), 0).rgb;
		q = floor(q * 255.0 + 0.5);
		if (q.r > 200.0) { ds += (q.b - 32.0) * w; dw += w; continue; }      // inside a wall: that deep
		if (q.r + q.g <= 0.0) continue;                                         // nothing known there
		float tz = q.r * 256.0 + q.g - 16384.0;
		zs += tz * w; zw += w;
		float dz = tz - pixelpos.y;
		if (top) dz = -dz;
		if (dz > 4.0) { dw += w; continue; }                 // a higher floor (a lower ceiling): a wall right there
		if (dz < -4.0) continue;                             // a drop: it says nothing about this level
		ds += (q.b - 32.0) * w; dw += w;
	}
	z = zw > 0.0 ? zs / zw : (top ? 1.0e6 : -1.0e6);
	return dw > 0.3 ? max(ds / dw, 0.0) : 1.0e6;
}

float RD_Corner(vec3 n)
{
	vec2 eye = abs(pixelpos.xz - uCameraPos.xz);
	float fade = 1.0 - smoothstep(1400.0, 1536.0, max(eye.x, eye.y));
	if (fade <= 0.0) return 0.0;
	float z;
	if (abs(n.y) > 0.7) return exp(-RD_PlaneDist(pixelpos.xz, n.y < 0.0, false, z) / 14.0) * fade;
	float up = 1.0e6, down = 1.0e6;
#ifndef SHADER_LITE
	if (uGlowTopColor.a > 0.0 || uGlowBottomColor.a > 0.0) { up = glowdist.y; down = glowdist.x; }
	else
#endif
	{
		RD_PlaneDist(pixelpos.xz + n.xz * RD_PUSH, false, true, z);
		up = pixelpos.y - z;
		RD_PlaneDist(pixelpos.xz + n.xz * RD_PUSH, true, true, z);
		down = z - pixelpos.y;
	}
	return min(exp(-max(up, 0.0) / 14.0) + exp(-max(down, 0.0) / 14.0), 1.0) * fade;
}
#else
float RD_Corner(vec3 n) { return 0.0; }
#endif

vec3 RF_Dark(vec3 n, vec3 lit)
{
	vec3 k0 = texelFetch(hdrtex, RF_H(0, 255), 0).rgb;      // darkness, its distance / 16, corners
	float pw = RF_Out();                                    // the director: the power is out here
	if (k0.r + k0.g + k0.b <= 0.0 && pw <= 0.0) return vec3(0.0);        // nothing painted, or every slider at 0: today's look
	vec3 k1 = texelFetch(hdrtex, RF_H(1, 255), 0).rgb;      // how much of it things take
	float dist = distance(pixelpos.xyz, uCameraPos.xyz);
	float lv = RF_Lvl();
	// how much of the room's light is left: all of it but the darkness, less with distance from the eye
	float keep = 1.0 - k0.r;
	float reach = floor(k0.g * 255.0 + 0.5) * 16.0;
	if (reach > 0.0) keep *= 1.0 - smoothstep(reach * 0.3, reach, dist);
	if (k0.b > 0.0) keep *= 1.0 - 0.75 * k0.b * RD_Corner(n);
	keep *= 1.0 - 0.88 * pw;                                 // the room's own light goes with its lamps
	float take = 1.0 - keep;
	ivec3 oc = ivec3(floor(uObjectColor.rgb * 255.0 + 0.5));
	bool thing = RD_PUSH < 1.0;
	if (thing) take *= RD_Thing(oc, max(k1.r, 0.8 * pw), dist, lv);
	// A ROOM UNDER THE OPEN SKY takes only a part of all this (Darkness Under The Sky): its light is the weather's.
	// dark.zs marks such a room: its floor's and its walls' color is 255 255 254, and green's lowest bit is set in
	// its sprite color (blue of this texel says the marks are there at all).
	float sky = k1.b > 0.5 ? k1.g : 1.0;
	if (k1.b > 0.5 && (thing ? RD_Coded(oc) && (oc.g & 1) == 1 : oc == ivec3(255, 255, 254))) { take *= sky; sky = 1.0; }
	if (take <= 0.0) return vec3(0.0);
	vec3 c0 = RD_RoomLight();
	vec3 band = RD_BandLight();
	vec3 e = min(c0 + band, vec3(1.0));                     // what the engine will have when it reaches the brightmap slot
	vec3 back;
	vec3 rem = c0 * (take * RD_Rooms(n, lv, sky, back));
	// The band's cut (RF_Band) left   (1 - cut) * e + cut * c0   of the engine's sum. The same with the room's light
	// down by rem, less what is there now, is what to add. (No band, or no clamp at 1: just -rem.)
	float cut = RF_Cut();
	vec3 d = (1.0 - cut) * (min(c0 - rem + band, vec3(1.0)) - e) - cut * rem - back * take;
	// never below black, whatever else took light from this pixel (the framebuffer keeps a negative color)
	return max(d, -max(e + lit, vec3(0.0)));
}
