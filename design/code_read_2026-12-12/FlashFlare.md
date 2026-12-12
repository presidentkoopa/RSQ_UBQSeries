# FlashFlare review: "the flashlight is laggy"

This is a code read only. Nothing was run. Engine claims were checked against the QZD source in /home/claude/ext/qe (p_tick.cpp, gl_openvr.cpp, a_dynlight.cpp/.h, hw_dynlightdata.cpp, models.cpp, actor.h).

**Short answer.** The flashlight does not spawn and destroy lights every tic. The spot light, cone and hotspot are each spawned once and kept until you switch off (torch.zs:576, 625, 667; LightsOff 420). The cone's angle interpolation is wired correctly: +INTERPOLATEANGLES, and models.cpp:87 blends with deltaangle, so there is no wrap spin at ±180°. The lag comes from four other sources:
- (1) The lens is read from the raw `OffhandPos` without the HandSync fix the mod already ships, so the beam trails the body.
- (2) The lead's jump guard turns the lead off exactly when you move fastest.
- (3) The spot light can only step at 35 Hz (an engine limit).
- (4) The light is twice the radius the budget assumed, and it is re-linked to every surface in that sphere every tic.

The beam also explains the stowed flashlight trailing a full tic (item 5).

---

## 1. The beam is placed from the frame's interpolated eye, not the body now: it trails while walking, and by a full tic on any frame hitch. HIGH
`FlashFlare/zscript/rsqff/geo.zs:159` (HandPoint, used by torch.zs:500-501 for the lens and axis)
```
double vu = Vu();
return Pos(pmo, h) + (vu * v.x, -vu * v.z, vu * v.y / Ps(pmo));
```
`Pos()` is the raw `pmo.OffhandPos`. `RSQFF_HandSync` is included (zscript.txt:7) and registered first (MAPINFO), but nothing in FlashFlare calls `RSQFF_HandSync.Fix`. Compare DistanceGrab, Grapple, Melee and TacticalRig, which all do.

How it goes wrong: on PCVR, `OffhandPos` is anchored to the last frame's `r_viewpoint.CenterEyePos` (gl_openvr.cpp:1261), which is the interpolated eye at that frame. WorldTick runs before the pawn moves (p_tick.cpp:166-173), so the pawn now stands at P_N. The last frame before the tic drew the eye at P_(N-1) + f·vel. The cone lead (Prev = lens, Pos = lens + mv) is then drawn at P_(N-1) + f·vel + f'·vel. The eye, and so the hand mesh, is at P_N + f'·vel.
- Walking, the cone base and the light trail by (1-f)·vel. At 90 fps that is 0 to 0.4 tic. Under reprojection or load it is 0 to 0.8 tic.
- On any tic with no frame before it (fps under 35 for a moment: a hitch, a heavy fight), `OffhandPos` is unchanged. `mv` reads 0, so the beam stands a whole tic of walking behind (8 to 16 units). On the next tic `mv` is two steps, so it overshoots. The player sees the cone stick, then jump, whenever the frame rate dips.

**Fix (one line; it also fixes the held flare's Tip and Axis):**
```
// geo.zs HandPoint, last line
Vector3 base = Pos(pmo, h);
if (pmo.player) base = RSQFF_HandSync.Fix(pmo, base, h);   // the hand on the body NOW (layer 1: the frame's offset + Body())
return base + (vu * v.x, -vu * v.z, vu * v.y / Ps(pmo));
```
Then lens = P_N + offset, and the lead below makes the drawn cone P_N + f'·vel + offset, which is where the hand is drawn.

## 2. The lead is switched off whenever the body moves fast, so the cone and light drop a tic behind exactly then; it also overshoots on every stop. MEDIUM-HIGH
`FlashFlare/zscript/rsqff/torch.zs:559-564`
```
mv = lens - lastLens[n];
dv = dir - lastDir[n];
if (mv.Length() >= LEAD_JUMP || (dir dot lastDir[n]) < LEAD_COS) { mv = (0, 0, 0); dv = (0, 0, 0); }
```
`LEAD_JUMP` is 24 units per tic. That measures the lens's world motion, so body travel is included (pattern 2 in the brief).

Scenario: a Grapple pull (PULL_MIN 20 units per tic plus jp's distance/12, Grapple core.zs:73), a DistanceGrab flight, SR50 strafe-running, or a fast lift. The lens moves 24 or more units in a tic, so the lead is dropped. The cone and light then sit one full tic behind your hand. Near the threshold they flick between led and not led from tic to tic, so the beam shakes.

Second problem: `mv` is last tic's move. When you stop walking, or bump a wall, the cone is still led a whole tic of walking ahead, then snaps back.

**Fix:** lead the body by the move this tic will actually make, and the hand by its own motion against the body. Add `Vector3 lastBody[MAXPLAYERS];` and replace 558-564:
```
Vector3 body = RSQFF_HandSync.Body(pmo);                 // (pos.xy, viewz) before this tic's move
Vector3 mv = (0, 0, 0), dv = (0, 0, 0);
if (lastLensOk[n])
{
	Vector3 bodyMv = body - lastBody[n];
	Vector3 handMv = (lens - body) - (lastLens[n] - lastBody[n]);       // the hand against the body
	bool jump = bodyMv.Length() >= 64 || handMv.Length() >= LEAD_JUMP || (dir dot lastDir[n]) < LEAD_COS;
	if (!jump)
	{
		mv = handMv + (pmo.Vel.x, pmo.Vel.y, bodyMv.z);   // Vel.xy: the move the thinkers make THIS tic (after PlayerThink)
		dv = dir - lastDir[n];
	}
}
lastBody[n] = body;
```
This stays correct with or without item 1, but it is only exact with item 1. Teleports and new levels are still caught (`bodyMv` of 64 or more, plus `lastLensOk` reset in LightsOff).

## 3. The spot light can only move 35 times a second, whatever the mod does. MEDIUM (engine limit; residual "lag")
`torch.zs:568-589`. The light's place is copied from its actor once a tic: `FDynamicLight::Tick`, then `UpdateLocation` (a_dynlight.cpp:366, 392), which runs after RunThinkers (dthinker.cpp). The renderer uses that `Pos` with no blending (hw_dynlightdata.cpp:57). Its direction is read live from `target->Angles` (hw_dynlightdata.cpp:135-140), but those also only change in a tic.

So while the hand mesh and the (led) cone move every frame at 90 Hz, the pool of light on the wall steps at 35 Hz. Sweeping the wrist at 180°/s, each step is about 5°, which is about 45 cm at 5 m. Next to a smoothly moving cone, that reads as the light lagging and juddering. `LIGHT_LEAD = 0.5` only centres the error (half a tic ahead or behind); it cannot remove the steps.

ZScript cannot move a light between tics. Mitigations only:
- A softer edge (a smaller inner angle against the outer one) hides the step.
- Keep the cone visible, since it carries the motion the eye tracks.

A real fix is engine-side (not possible for a stock-QZD mod): in hw_dynlightdata.cpp, use `target->InterpolatedPosition(TicFrac)` and `InterpolatedAngles` for actor-owned lights. Tell the owner plainly that this part stays.

## 4. Performance: the light is twice the radius the budget assumed, and it is re-linked to every surface in that sphere every tic. MEDIUM (cost real, size unmeasured)
`torch.zs:586`, `s.args[DynamicLight.LIGHT_INTENSITY] = range;` with Range() = 448, 640 or 896 (torch.zs:256).

The engine's light radius is twice the intensity:
- a_dynlight.h:226: `GetRadius() { return m_currentRadius * 2.f; }`
- a_dynlight.cpp UpdateLocation: `radius = intensity * 2.0f`

This radius is used both for which surfaces it touches and for the shader falloff (hw_dynlightdata.cpp:58-63, 147). So Quest, PCVR and High actually light and link spheres of 896, 1280 and 1792 units (26, 38 and 53 m). FLASHLIGHT_PROPOSAL.md §2 budgeted 448, 640 and 896 ("the range is the real price"). That is 4 times the area and 8 times the volume.

And because a held lens's X/Y changes every tic (the lead makes sure of it), `UpdateLocation` calls `LinkLight()` every tic (a_dynlight.cpp:420-423). That flood-fills up to `gl_light_max_collected_subsectors` (1000) sections. `AddLightNode` does a linear search of the existing node list for each surface (a_dynlight.cpp:445-452), so the cost is O(n²) in touched sides.

In a large room this is a CPU spike on every tic while the flashlight is on, and it doubles with Light Style DarkDoomZ Fancy (the spill light, ddzlight.zs:103-110). Every wall and flat in the sphere, including those behind you, also carries the light in its per-frame light list. This matches "laggy" as a frame rate drop that appears with the flashlight on.

**Fix:** `s.args[DynamicLight.LIGHT_INTENSITY] = (range + 1) / 2;` so the reach and cost match the menu and the proposal. Do the same for the DDZ radii in ddzlight.zs Main and PlaceSpill. If the far throw then looks short, raise the presets knowingly, because each step up costs the square of the radius in surfaces. The hotspot sprite already fakes the long reach for free.

## 5. The stowed flashlight (and flare) on the body trails a full tic behind while you walk. MEDIUM
`FlashFlare/zscript/rsqff/stowed.zs:54, 64`
```
torch[n] = Place(torch[n], "RSQFF_TorchStowed", RSQFF_Torches.Clip(pmo, by), by, -(90 - TORCH_LEAN));
...
a.SetOrigin(at, true);
```
`Clip()` is built from `Eyes()`, which is the pawn's pos and viewz during WorldTick, before the pawn moves (P_N). The actor's Prev was cleared at tic start to last tic's clip, which was computed from P_(N-1). So it is drawn sliding from clip(P_(N-1)) to clip(P_N), while the view slides from P_N to P_(N+1). That is exactly one tic behind: about 8 units (0.24 m) walking and about 16 units (0.5 m) running. The flashlight on your chest, and the flare in its pocket (line 45, same `Place`), float behind you and catch up when you stop.

**Fix:** lead it by this tic's move, as the cone is led:
```
static Actor Place(Actor a, Class<Actor> c, Vector3 at, double yaw, double pitch, Vector3 move)   // move = (pmo.Vel.x, pmo.Vel.y, 0)
...
a.SetOrigin(at + move, true);
a.Prev = at;
```
Alternatively, place it from the stowed actor's own Tick, which runs after the pawn has moved.

## 6. Hotspot (option, off by default) trails a tic. LOW
`torch.zs:672`: `t.SetOrigin(hitPos[n] - dir * 2, true);`. This interpolates from last tic's hit to this tic's hit, so it is drawn a full tic behind the beam. On Quest quality it is up to two tics behind, because the trace runs every 2nd tic (598-602).

**Fix:** lead it like the cone, with Prev = hit now and Pos = hit + (hit - lastHit). Skip the lead when the hit distance jumps by more than about 32 units (the beam crossing an edge). Or use `SetOrigin(..., false)` so it is at least not a tic late.

---

**Summary.** The flashlight is not paying for per-tic spawn and destroy; all its actors persist. The lag has four causes:
- (1) The lens comes from raw `OffhandPos` (the last frame's interpolated eye), not through the RSQFF_HandSync.Fix the mod already includes and registers. So the cone and light trail the walking body by up to most of a tic, and stick then jump on any frame hitch. Fix: one line in geo.zs HandPoint.
- (2) The lead's 24-unit jump guard measures world motion, body included. Grapple pulls, flights and fast strafes switch the lead off, leaving the beam a tic behind exactly when moving fastest, and the last-tic lead overshoots on every stop. Fix: lead body by `pmo.Vel` and the hand by its motion against the body.
- (3) Dynamic lights can only move at 35 Hz in QZD; this is an engine limit that ZScript cannot fix, so some light-pool judder will remain.
- (4) The spot light's real radius is twice its Range (896 to 1792 units, not the budgeted 448 to 896), and it is re-linked to every surface in that sphere every tic with an O(n²) node search. That is a likely frame-time cost with the light on. Fix: pass range/2 as intensity.

The stowed flashlight and flare on the body also trail a full tic while walking (stowed.zs Place: lead by `pmo.Vel`), and the optional hotspot trails a tic.
