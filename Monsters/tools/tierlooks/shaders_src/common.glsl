// RSQ Monsters Tier Looks (was RSQ Monsters Tier Looks): shared part of every tier shader (build.py puts it at the top of each .fp, after
// the tier's own defines: LT_BIT, LT_COL, LT_PERIOD).
// Engine inputs (QZD 17.3 / GZDoom 4.14 main.fp): vTexCoord, tex, timer, pixelpos, ViewMatrix, uTextureMode, uAddColor,
// uObjectColor, SetMaterialProps, Material. Floats are written with a dot everywhere: Quest compiles this as GLSL ES 3.10.
// This file defines no light hook, and must never name it, not even in a comment: the engine searches the text.

const float LT_TAU = 6.28318531;

// ---------------------------------------------------------------- the per-monster bus, as this pixel read it
int   LT_Code;      // 0..15 from the monster's own sprite roll (0: nothing sent, the look as before); -1 a bad read
float LT_Tm;        // this monster's clock: timer shifted by its phase (Own Clock)
float LT_State;     // 1.0 while its tier's state is on (State Looks), else 0.0
float LT_Crack;     // Gray: 0..1, how much of its health is gone (State Looks)
bool  LT_Dbg;       // Channel Debug is on (this monster leans a half step off the grid)
bool  LT_Arc;       // Arcade Finish is on (this monster leans to the "on" side)

// Texel grid of the frame being drawn. Effects snap to it, so they look like painted pixels.
vec2 LT_Size()
{
	return vec2(textureSize(tex, 0));
}

float LT_Luma(vec3 c)
{
	return dot(c, vec3(0.299, 0.587, 0.114));
}

float LT_Hash(vec2 p)
{
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

// Value noise, no texture read.
float LT_Noise(vec2 p)
{
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = LT_Hash(i);
	float b = LT_Hash(i + vec2(1.0, 0.0));
	float c = LT_Hash(i + vec2(0.0, 1.0));
	float d = LT_Hash(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

// Thin bright lines where the noise crosses 0.5.
float LT_Ridge(float n, float sharp)
{
	return pow(1.0 - abs(n * 2.0 - 1.0), sharp);
}

// Sprite rim: 1 on texels next to the transparent outside, 0 inside. Sprites have no normals, so this replaces
// a fresnel. 4 texture reads, only made for opaque texels.
float LT_Edge(vec2 uv, vec2 ts, float r)
{
	vec2 d = r / ts;
	float a = texture(tex, uv + vec2(d.x, 0.0)).a;
	a = min(a, texture(tex, uv - vec2(d.x, 0.0)).a);
	a = min(a, texture(tex, uv + vec2(0.0, d.y)).a);
	a = min(a, texture(tex, uv - vec2(0.0, d.y)).a);
	return 1.0 - smoothstep(0.2, 0.8, a);
}

// Emissive write: pull Base toward col and raise Bright by the same amount, so the glow shows in a dark room.
void LT_Emit(inout Material m, vec3 col, float amt)
{
	amt = clamp(amt, 0.0, 1.0);
	m.Base.rgb = mix(m.Base.rgb, col, amt);
	m.Bright.rgb = max(m.Bright.rgb, vec3(amt));
}

// How much of this texel is lit by its brightmap (eyes, fire): recolours leave those alone.
float LT_Keep(Material m)
{
	return clamp(max(m.Bright.r, max(m.Bright.g, m.Bright.b)), 0.0, 1.0);
}

// THE SWITCHES. A material shader cannot read a cvar, so the handler writes the twelve tier switches into every
// sector's additive sprite colour (Sector.SetAdditiveColor, slot sprites): 12 bits, 4 per channel, values 0..15 of 255,
// a bit SET for each tier whose look is ON. This reads them back and takes the code back out of the texel.
// 0 is "nothing sent": these shaders ship in the tier packs (RSQ_BDXMTiers_<Colour>.pk3, owner 2026-12-15 10:59), so
// without Tier Looks loaded no sector carries a code and every tier frame draws stock. A channel above 15 is a
// mapper's own colour, which the handler never touches: stock there too. (Arcade Finish and Channel Debug do not go
// here: they ride each monster's own lean, so no switch ever touches any other sprite.)
bool LT_On(inout Material m, int bit)
{
	ivec3 c = ivec3(floor(uAddColor.rgb * 255.0 + 0.5));
	if (c.r > 15 || c.g > 15 || c.b > 15) return false;
	int bits = c.r | (c.g << 4) | (c.b << 8);
	if (bits == 0) return false;
#ifndef SHADER_LITE
	m.Base.rgb = max(m.Base.rgb - uAddColor.rgb * uObjectColor.rgb, vec3(0.0));
#endif
	return (bits & (1 << bit)) != 0;
}

// ---------------------------------------------------------------- RS SPRITE BUS: the decode
// The handler leans each monster it owns by code x 0.15 degrees with +ROLLSPRITE (+STRETCHPIXELS keeps its size).
// The engine rolls a sprite in its own plane inside a pixelstretch stretch, then turns it to face the camera
// (hw_sprites.cpp CalculateVertices; Matrix3x4 post-multiplies), so in the world the sprite's v axis is
//     up + 1.2 * tan(roll) * uh        (uh: the sprite's own horizontal axis)
// This pixel finds tan(roll) with no viewport size. A straight line on the screen and the eye make a plane; the line
// of constant u through this pixel is the sprite's v axis, the line of constant v its (leaned) u axis:
//   N = E x (s, 0) in eye space, s = the line's screen direction, from the gradient of vTexCoord at this pixel,
//   E = ViewMatrix * pixelpos. Back to the world with the transpose of ViewMatrix's 3x3 (exact for normals, though the
//   view stretches world y by 1.2, hw_drawinfo.cpp:422).
//   uh, the sprite's horizontal axis: normalize(up x Nu), or where that plane is blind (the line of constant v level
//   with the eye) the horizontal part of the world gradient of u; tan(roll) = -Nv.y / (1.2 * Nv.uh).
// Mirrored frames flip u: the same lines, the same answer. Head roll and pitch are in ViewMatrix. A pixel that is not
// as wide as it is tall in the eye's tangent plane is allowed for (RS_PixelShape below).
// Simulated with the engine's own matrices in float32 (out/fxlab/sim): worst error 0.03 degree at 32..3000 units,
// map coordinates to 12000, against a half step of 0.075.
// du, dv: the gradients of u and v at this pixel, taken at the very top of SetupMaterial, before any branch or discard.
const float RS_BUS_STEP = 0.15;    // degrees per step: |lean| = (1 + code) steps, + half a step for Channel Debug
const float RS_BUS_SIGN = 1.0;     // the side a positive Roll leans to, as this decode sees it (tools/gpu_check.py side)

// THE SHAPE OF A PIXEL (owner 2026-12-15 15:18 and 16:43, screenshots: upright strips of the hit flash's cyan and white
// on a monster; 18:05: "we have a problem in our monster shader ... your solution was to turn off the shader. you fixed
// it in a bad way. and your solution is to revert everything"). The decode takes a line's direction on the screen,
// (x, y) in pixels, as its direction in the eye's own x and y. That is only true when a pixel is as wide as it is tall
// in the eye's tangent plane, and a headset's eye picture need not be (its field of view is not the same left, right,
// up and down, and its target is not square). Simulated (tools/tierlooks/sim/bus_sim.py, the decode below on the CPU
// with float32 pixelpos, head pitch to 25 degrees and roll to 8): pixels 1% off square misread 57 of 100 of a
// monster's pixels, 3% off 85, and because the lines of a sprite lean differently across it when you look up or down
// at it, the misread comes in upright strips.
// The answer: how many times taller than wide a pixel is, in the tangent plane. It is the same number everywhere in
// the picture, so it is not measured between neighbouring pixels (the 16:59 try did that: pixelpos is float32, a step
// of one pixel is lost in its rounding, and 3 pixels in 10 read a wrong code: the "fuzzy" monsters of 17:54). It is
// read across the whole picture instead: ProjectionMatrix gives the picture's width and height in tangents, and this
// pixel's own place in the picture (gl_FragCoord, exact) against where the projection puts it gives the picture's
// width and height in pixels. Simulated: every pixel right, on square and on not-square pictures alike.
// Square pixels: the answer is 1 and nothing changes. A picture that does not start at the target's corner (a status
// bar, two eyes side by side) would give a wrong size: the size is checked against the rough one from the
// neighbouring pixels (good to a few percent), and when they disagree the pixel is taken as square, as before.
float RS_PixelShape(vec3 E, vec4 J)
{
	vec4 c = ProjectionMatrix * vec4(E, 1.0);
	if (abs(c.w) < 1.0e-6) return 1.0;
	vec2 n = c.xy / c.w + vec2(1.0);
	if (n.x < 1.0e-3 || n.y < 1.0e-3) return 1.0;
	vec2 wh = 2.0 * gl_FragCoord.xy / n;                    // the picture's width and height in pixels
	float px = abs(ProjectionMatrix[0][0]) * wh.x, py = abs(ProjectionMatrix[1][1]) * wh.y;
	if (px < 1.0e-6 || py < 1.0e-6) return 1.0;
	float r = px / py;
	if (!(r > 0.5 && r < 2.0)) return 1.0;
	float jx = abs(J.x), jy = abs(J.w);
	if (jx < 1.0e-12 || jy < 1.0e-12) return 1.0;
	float rd = jy / jx;
	if (abs(r - rd) > 0.08 * rd) return 1.0;
	return r;
}
vec3 RS_EyeDir(float r, vec2 s)
{
	vec2 t = vec2(s.x, s.y * r);
	float l = length(t);
	return l > 0.0 ? vec3(t / l, 0.0) : vec3(s, 0.0);
}

int RS_BusDecode(vec2 du, vec2 dv, vec3 dPx, vec3 dPy, float shape, out bool side, out bool halfStep)
{
	side = true;
	halfStep = false;
	// only a sprite standing up carries the bus (owner 2026-12-15, rainbow stripes): a flat sprite (a body on the
	// floor) or anything tilted reads a different lean on every pixel, so it reads as code 0, the plain look
	vec3 qn = cross(dPx, dPy);
	float ql = length(qn);
	if (ql < 1.0e-12 || abs(qn.y) > 0.17 * ql) return 0;
	vec3 E = (ViewMatrix * vec4(pixelpos.xyz, 1.0)).xyz;
	if (E.z > -1.0) return 0;
	mat3 At = transpose(mat3(ViewMatrix));
	vec3 Nv = At * cross(E, RS_EyeDir(shape, vec2(-du.y, du.x)));
	vec3 Nu = At * cross(E, RS_EyeDir(shape, vec2(-dv.y, dv.x)));
	float lv = length(Nv), lu = length(Nu);
	if (lv < 1.0e-12 || lu < 1.0e-12) return 0;
	// the sprite's horizontal axis, two ways:
	//  from the plane of the line of constant v (exact, but blind where that line runs level with the eye), and
	//  from the world gradient of u, Ju = dP/du (pixelpos is float32 world coordinates: a few % of noise up close,
	//  which only reaches the answer at second order). The plane wins wherever it can see.
	float det = du.x * dv.y - du.y * dv.x;
	vec3 Ju = abs(det) > 1.0e-20 ? (dPx * dv.y - dPy * dv.x) / det : vec3(0.0);
	vec2 hd = vec2(Ju.x, Ju.z);
	vec2 hp = vec2(Nu.z, -Nu.x);
	float cp = length(hp) / lu;                    // how well the plane sees: 0 on the eye's level
	float ld = length(hd), lp = length(hp);
	if (ld < 1.0e-9 && lp < 1.0e-9) return 0;
	vec2 ud = ld > 1.0e-9 ? hd / ld : vec2(0.0);
	vec2 up2 = lp > 1.0e-9 ? hp / lp : ud;
	if (dot(up2, ud) < 0.0) up2 = -up2;
	float wp = ld > 1.0e-9 ? smoothstep(0.03, 0.2, cp) : 1.0;
	vec2 hh = normalize(mix(ud, up2, wp));
	vec3 uh = vec3(hh.x, 0.0, hh.y);
	float den = dot(Nv, uh);
	if (abs(den) < 1.0e-4 * lv) return 0;
	float tn = -Nv.y / (1.2 * den);
	if (wp > 0.0)
	{
		// the u axis leans too (by tan/1.2 of up): one refinement of the plane's answer
		vec3 nh = vec3(-uh.z, 0.0, uh.x);
		float dn = dot(Nu, nh);
		if (abs(dn) > 1.0e-4 * lu)
		{
			vec3 uh2 = normalize(uh + (wp * (tn / 1.2) * Nu.y / dn) * nh);
			float den2 = dot(Nv, uh2);
			if (abs(den2) > 1.0e-4 * lv) tn = -Nv.y / (1.2 * den2);
		}
	}
	// which way it leans, seen from this eye: uh pointed to the camera's right (horizontal, from forward)
	vec2 fw = vec2(ViewMatrix[0][2], ViewMatrix[2][2]);
	vec2 rh = vec2(fw.y, -fw.x);
	if (dot(rh, uh.xz) < 0.0) tn = -tn;
	side = tn * RS_BUS_SIGN >= 0.0;
	float deg = degrees(atan(abs(tn)));
	float k = deg / RS_BUS_STEP;
	// no half steps any more: Channel Debug is gone (it rode the lean and a misread turned it on, 2026-12-15)
	if (abs(fract(k) - 0.5) < 0.2) return 0;      // between two steps: not a clean read, the plain look
	float n = floor(k + 0.5);
	if (n < 0.5) return 0;
	if (n > 15.5) return -1;                        // not one of ours (another mod's roll), or a bad read
	return int(n);
}

// ---------------------------------------------------------------- what the code says
// PACKING. An owned monster leans (1 + code) steps of 0.15 degree, code 0..14; a monster the bus does not own leans
// 0 (it reads as code 0, Arcade Finish off, no debug: the look as before). Two more bits ride the lean itself:
//   the side it leans to = Arcade Finish (on: the "on" side), half a step more = Channel Debug.
//   0..7       living look. bits 0-1 = clock phase (Own Clock: a quarter of this tier's period each),
//              bit 2 = state on (State Looks). Gray: bits 0-2 = crack level 0..7 instead (no clock: Gray never moves)
//   8, 9       hit flash, head shot (cyan, from the head): 8 = first two tics, 9 = last two
//   10, 11     hit flash, upper body
//   12, 13     hit flash, lower body
//   14         tier-up wipe: the new tier has risen half way
// At most (1 + 14 + 0.5) x 0.15 = 2.33 degrees of lean.
void LT_Unpack()
{
	LT_Tm = timer;
	LT_State = 0.0;
	LT_Crack = 0.0;
	if (LT_Code <= 0 || LT_Code >= 8) return;
#ifdef LT_GRAY
	LT_Crack = float(LT_Code) / 7.0;
#else
	LT_Tm = timer + float(LT_Code & 3) * LT_PERIOD * 0.25;
	LT_State = float((LT_Code >> 2) & 1);
#endif
}

// Doom's own palette ramps, as hard steps (no blend between entries, like PLAYPAL).
// Fire: the white -> yellow -> orange -> red run Doom's explosions and fire use.
vec3 LT_FireRamp(float i)
{
	if (i < 0.5) return vec3(1.0, 1.0, 1.0);
	if (i < 1.5) return vec3(1.0, 0.91, 0.42);
	if (i < 2.5) return vec3(1.0, 0.55, 0.12);
	return vec3(0.75, 0.1, 0.04);
}

// The tier's own colour as a four-entry ramp, dark to light, the way Doom's palette shades one hue.
vec3 LT_TierRamp(float i)
{
	if (i < 0.5) return LT_COL * 0.38;
	if (i < 1.5) return LT_COL * 0.68;
	if (i < 2.5) return LT_COL;
	return mix(LT_COL, vec3(1.0), 0.55);
}

// The hit flash, drawn by the shader: opaque, depth-correct, brightmaps kept. First two tics: a white (head shot: cyan)
// burst at the hit height and the body washed bright; last two: a ring of the tier's colour rolling out from there.
void LT_HitFlash(inout Material m, vec2 ts, vec2 px)
{
	int k = LT_Code - 8;
	int row = k >> 1;
	bool late = (k & 1) == 1;
	float cy = row == 0 ? 0.16 : (row == 1 ? 0.38 : 0.7);
	vec2 p = (px - ts * vec2(0.5, cy)) / max(ts.x, ts.y);
	float r = length(p);
	float keep = LT_Keep(m);
	vec3 hot = row == 0 ? vec3(0.45, 0.95, 1.0) : vec3(1.0);
	if (!late)
	{
		LT_Emit(m, hot, 0.55 * (1.0 - keep) + 0.45 * (1.0 - smoothstep(0.08, 0.22, r)));
	}
	else
	{
		float ring = 1.0 - smoothstep(0.0, 0.05, abs(r - 0.19));
		m.Base.rgb = mix(m.Base.rgb, m.Base.rgb * 0.6 + LT_COL * 0.4, 0.5 * (1.0 - keep));
		LT_Emit(m, mix(LT_COL, vec3(1.0), 0.35), ring * 0.9);
		if (LT_Arc)
		{
			// arcade: the ring steps out through Doom's own fire ramp, white inside to red outside, hard texel steps
			float d = r - 0.19;
			float band = floor(clamp((d + 0.036) / 0.018, 0.0, 3.999));
			float on = step(abs(d), 0.036);
			LT_Emit(m, LT_FireRamp(band), on * 0.85);
		}
	}
}

// The tier-up wipe: the new tier's look rises up the body; above the line the old body is not drawn yet, only a pale
// hologram of it with scanlines; the line itself burns in the new tier's colour.
void LT_Wipe(inout Material m, vec2 ts, vec2 px)
{
	float y = 1.0 - px.y / ts.y;                     // 0 at the feet, 1 at the top
	float line = 0.5;
	float above = step(line, y);
	float l = LT_Luma(m.Base.rgb);
	float scan = step(0.5, fract(px.y / 3.0 + timer * 6.0));
	vec3 holo = vec3(0.55, 0.85, 1.0) * (0.35 + 0.65 * l) * (0.6 + 0.4 * scan);
	m.Base.rgb = mix(m.Base.rgb, holo, above);
	m.Bright.rgb = max(m.Bright.rgb, vec3(0.6 * above));
	LT_Emit(m, mix(LT_COL, vec3(1.0), 0.3), 1.0 - smoothstep(0.0, 0.035, abs(y - line)));
}

// Channel Debug: each code tints the monster its own colour (a colour wheel round the 15 codes); a pixel that read
// badly is left untinted. One glance shows the channel working.
void LT_Debug(inout Material m, vec2 ts, vec2 px)
{
	if (LT_Code < 0) return;
	float h = (float(LT_Code) + 0.5) / 15.0;
	vec3 c = clamp(abs(fract(vec3(h) + vec3(0.0, 2.0 / 3.0, 1.0 / 3.0)) * 6.0 - 3.0) - 1.0, 0.0, 1.0);
	m.Base.rgb = mix(m.Base.rgb, c, 0.65);
	m.Bright.rgb = max(m.Bright.rgb, vec3(0.5));
}

// ---------------------------------------------------------------- ARCADE FINISH (Doom / arcade, nothing outrun)
// On top of each tier's own look, never instead of it:
//   a hard one-texel rim in the tier's own colour, snapped to the sprite's texel grid (no soft glow),
//   its colour stepped through the tier's own four-entry ramp, the steps crawling up the outline like Doom's palette
//   cycling on its animated flats (Gray keeps its rule: the ramp is still, it never moves).
// Under the finish the shader hit flash's ring also steps out through Doom's fire ramp (LT_HitFlash).
void LT_ArcadeFinish(inout Material m, vec2 uv, vec2 ts, vec2 px)
{
	float e = step(0.5, LT_Edge(uv, ts, 1.0));
	if (e <= 0.0) return;
#ifdef LT_GRAY
	float i = mod(floor(px.y / 4.0), 4.0);
#else
	float i = mod(floor(px.y / 4.0) - floor(LT_Tm * 8.0), 4.0);
#endif
	LT_Emit(m, LT_TierRamp(i), 0.8 * (1.0 - LT_Keep(m)));
}

// ---------------------------------------------------------------- ROOM GLOW (with Glow In The Dark, experimental)
// GITD's "Monsters Take the Glow" pulls each sector's sprite colour (uObjectColor here) a quarter of the way from white
// toward the room's floor glow: t = 1 - K (1 - glow). Blue's lowest bit marks the colour as GITD's (not a map's own),
// red's lowest bit says the band is on (this pack's Room Glow row; zscript/rsqne/roomglow.zs in GITD writes both).
const float RS_GLOW_K = 0.25;

bool RS_GlowRead(out vec3 glow, out bool band)
{
	ivec3 ic = ivec3(floor(uObjectColor.rgb * 255.0 + 0.5));
	glow = vec3(0.0);
	band = false;
	if ((ic.b & 1) == 0 || (ic.r >= 255 && ic.g >= 255 && ic.b >= 255)) return false;
	if (ic.r < 190 || ic.g < 190 || ic.b < 190) return false;
	glow = clamp(vec3(1.0) - (vec3(1.0) - vec3(ic) / 255.0) / RS_GLOW_K, 0.0, 1.0);
	band = (ic.r & 1) == 1;
	return true;
}

// The band: the room's floor glow lighting the monster from its feet up, 64 units like GITD's own wall band, fading
// in hard steps (palette shades, not a smooth ramp). The height above the frame's bottom comes from the sprite's own
// world quad: the gradient of pixelpos along v (the same derivatives the bus reads).
void RS_GlowBand(inout Material m, vec2 ts, vec2 px, vec2 du, vec2 dv, vec3 dPx, vec3 dPy, vec3 glow)
{
	float det = du.x * dv.y - du.y * dv.x;
	if (abs(det) < 1.0e-20) return;
	vec3 Jv = (dPy * du.x - dPx * du.y) / det;   // world change per unit of v (v runs down the frame)
	float hFull = -Jv.y;                          // the frame's world height (pixelpos.y is world up)
	if (hFull <= 0.0) return;
	float h = (1.0 - px.y / ts.y) * hFull;        // this texel row's height above the frame's bottom
	float b = 1.0 - smoothstep(0.0, 64.0, h);
	b = floor(b * 5.0 + 0.5) / 5.0;
	if (b <= 0.0) return;
	float keep = LT_Keep(m);
	vec3 lit = min(m.Base.rgb + glow * b * (0.3 + 0.7 * LT_Luma(m.Base.rgb)), vec3(1.0));
	m.Base.rgb = mix(m.Base.rgb, lit, 1.0 - 0.5 * keep);
	m.Bright.rgb = max(m.Bright.rgb, vec3(0.45 * b));
}

void LT_Look(inout Material m, vec2 uv, vec2 ts, vec2 px);

void SetupMaterial(inout Material material)
{
	// the bus: derivatives FIRST, while every pixel of the 2x2 quad is still running the same code
	// u/w, v/w and 1/w are affine on the screen, so their differences are exact anywhere in the 2x2 quad; the quotient
	// rule then gives the gradient of u and v at THIS pixel (a plain dFdx of vTexCoord is measured up to half a pixel
	// away, which reads up to 0.17 degree off up close, where the lines of constant u fan out fast)
	float rsW = gl_FragCoord.w;
	float rsAu = vTexCoord.s * rsW, rsAv = vTexCoord.t * rsW;
	vec2 rsDw = vec2(dFdx(rsW), dFdy(rsW));
	vec2 rsDu = (vec2(dFdx(rsAu), dFdy(rsAu)) - vTexCoord.s * rsDw) / rsW;
	vec2 rsDv = (vec2(dFdx(rsAv), dFdy(rsAv)) - vTexCoord.t * rsDw) / rsW;
	vec3 rsPx = dFdx(pixelpos.xyz), rsPy = dFdy(pixelpos.xyz);
	// for RS_PixelShape's check only: a rough screen-to-tangent-plane step from the neighbouring pixels
	vec3 rsE = (ViewMatrix * vec4(pixelpos.xyz, 1.0)).xyz;
	vec2 rsTan = rsE.xy / max(-rsE.z, 0.001);
	vec4 rsJ = vec4(dFdx(rsTan.x), dFdy(rsTan.x), dFdx(rsTan.y), dFdy(rsTan.y));
	SetMaterialProps(material, vTexCoord.st);
	// Stencil, shaded, inverse (invulnerability), fog layer: draw what the engine asked for (the stencil hit flash).
	int mode = uTextureMode & 0xffff;
	if (mode == 1 || mode == 3 || mode == 4 || mode == 6 || mode == 7) return;
	// Most of a sprite's quad is empty: no work there.
	if (material.Base.a <= 0.01) return;
	if (!LT_On(material, LT_BIT)) return;
	// Room Glow: take GITD's plain tint back out of the tier frame (half of it stays as the room's ambient), the band below
	vec3 rsGlow;
	bool rsBand;
	bool rsRoom = RS_GlowRead(rsGlow, rsBand);
	if (rsRoom) material.Base.rgb = material.Base.rgb / max(uObjectColor.rgb, vec3(0.01)) * mix(vec3(1.0), uObjectColor.rgb, 0.5);
	bool rsSide, rsHalf;
	int rsN = RS_BusDecode(rsDu, rsDv, rsPx, rsPy, RS_PixelShape(rsE, rsJ), rsSide, rsHalf);
	LT_Code = rsN > 0 ? rsN - 1 : rsN;           // owned: 0..14; not owned: 0; a bad read: -1
	LT_Arc = rsN > 0 && rsSide;                 // a monster the bus does not own: no finish (the default)
	LT_Dbg = false;   // Channel Debug removed (2026-12-15)
	LT_Unpack();
	vec2 ts = LT_Size();
	vec2 px = floor(vTexCoord.st * ts) + 0.5;   // texel centre; y grows downward (top of the frame is 0)
	LT_Look(material, vTexCoord.st, ts, px);
	if (LT_Arc) LT_ArcadeFinish(material, vTexCoord.st, ts, px);
	if (rsRoom && rsBand) RS_GlowBand(material, ts, px, rsDu, rsDv, rsPx, rsPy, rsGlow);
	if (LT_Code >= 14) LT_Wipe(material, ts, px);
	else if (LT_Code >= 8) LT_HitFlash(material, ts, px);
	if (LT_Dbg) LT_Debug(material, ts, px);
}
