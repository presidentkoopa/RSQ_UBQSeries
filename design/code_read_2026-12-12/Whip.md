# RSQ Whip: code-read findings

Scope: Whip/zscript/rsqwp/whip.zs, lash.zs, weapon.zs, hip.zs, service.zs, fx.zs, util.zs, hook.zs. I skipped rsmenu, lookup and handfit (generated).
Since 2026-11-27 the Whip moves only the thong and monsters. No code in this mod sets the player's velocity or position (I checked every `.vel` and `SetOrigin`/`SetZ`), so there is nothing to report on the player sticking in walls or ceilings, fall damage, lifts, or velocity left after a release. Collide, Mend and Relax keep the thong out of geometry.
Checked and fine: all handlers are per-map EventHandlers, so maptime stamps cannot carry over. The thong is ticked from WorldTick and Halt()ed when it is untended (`tendTic`), on death and on WorldUnloaded, so nothing is left hanging after a weapon switch. A Ground Crack in flight is cancelled by PutAway. LashTick measures the hand against the body (BodyHand/hpRel minus the steady eye), so walking, stairs and lifts do not read as arm speed. Per-tic cost is bounded: 26 nodes, 16 sub-steps, at most about 50 traces while paid out, 4 free links at rest. No per-tic large-radius iterators.

---

## W1. The Wide Swing hurts and staggers friendly monsters; the Ground Crack spares them. MEDIUM (bug pattern 5)
lash.zs:152 (Sweep):
```
if (!v || v == pmo || v.player || v.Health <= 0 || !v.bSHOOTABLE || v.bNONSHOOTABLE || !v.bISMONSTER || NotATarget(v)) continue;
```
compared with lash.zs:242 (GroundImpact): `... || v.bFRIENDLY || NotATarget(v)) continue;`
**Scenario:** You have a friendly monster beside you (Brutal Doom's marines, a summoned or allied monster from another series mod) and swing the whip at the Imps in front. The ally in the 120-degree fan takes 8 damage, is knocked back, is thrown into Pain, and may turn on you. README "Limits" documents this ("A Wide Swing hits friendly monsters too"), but it is the one area attack in the mod without the friendly check its sibling has.
**Fix:** add `|| v.bFRIENDLY` to the Sweep filter (line 152).

## W2. The snap/stick-turn guard and the Ground Crack's aim read the raw controller positions, not the frame-matched ones. LOW-MEDIUM
whip.zs:444-445 (TrackFrame):
```
double h0 = pm.AttackAngle, h1 = pm.OffhandAngle;
Vector2 r0 = pm.AttackPos.xy - pm.pos.xy, r1 = pm.OffhandPos.xy - pm.pos.xy;
```
and lash.zs:193 / whip.zs:1269 `RSQWP_Util.HandPos(pmo, hand)` (raw AttackPos).
The mod already knows that on PCVR the hands hang off the frame's interpolated eye (whip.zs:414-418). It sends `hpRel` so that LashTick measures the hand frame-consistently. TrackFrame, though, compares `AttackPos - pm.pos` across tics. While the body moves, that offset wobbles by up to one tic of travel (vel·Δfrac), which is more than TURN_POS = 4 units at walking or running speed. So the "both hands turned round the pawn" test can fail, and a snap or stick turn while moving is not flagged (`turnTic` is not set). LashTick then sees the world-axis hand offset jump by the turn angle. The pawn-angle guard (TURN_SKIP, line 106) usually catches a snap one tic earlier, but a stick turn moves less than 20 degrees a tic and is caught only by TrackFrame. The jump goes into the 8-tic ring and adds its degrees to Sweep's `turned` sum.
**Scenario:** You run forward while stick-turning and move the whip arm a little. The turn's bearing change plus a modest arm motion passes the 70-degree / 2 m/s test, and a Wide Swing fires that you did not make. Separately, a Ground Crack made while running lands up to a tic of travel behind where the hand pointed. Confidence low-medium: this depends on frame timing and needs a headset to confirm.
**Fix:** in TrackFrame, build r0/r1 from `hpRel[pn*2]`/`hpRel[pn*2+1]` when they are fresh (`level.maptime - hpTic <= 2`), falling back to the raw fields. Use `BodyHand(pmo, hand)` in place of `RSQWP_Util.HandPos` in GroundCrack and Reach.

## W3. A Wide Swing puts any monster into Pain every 8 tics, bosses included. LOW (design check)
lash.zs:88-93 and 162:
```
static void Stagger(Actor v) { State pain = v.FindState("Pain"); if (pain && !v.InStateSequence(v.CurState, pain)) v.SetState(pain); }
...
Stagger(v);      // every monster hit, no boss / mass / painchance test
```
LASH_GAP is 8 tics, so swinging back and forth keeps a Cyberdemon, Spider Mastermind or a guarded RSQ Miniboss in its Pain state almost continuously (8 damage each time, PainChance ignored). The swing's push already skips mass 1000 or more, but its flinch does not. The shockwave documents its boss flinch.
**Scenario:** Standing at a Cyberdemon's feet and waving the whip stunlocks it indefinitely.
**Fix (if unwanted):** skip `Stagger` in Sweep for `v.bBOSS || v.Mass >= HEAVY_MASS`, or roll against `v.PainChance`.

---
Summary: The Whip no longer moves the player at all, so the grapple-style movement bugs (sticking in walls or ceilings, fall damage, lifts, leftover velocity) cannot happen here. Thong cleanup on weapon switch, death and map change is correct, and the per-tic cost is bounded. The real issue is W1: the Wide Swing has no friendly check while the Ground Crack does. W2 is a lower-confidence false-trigger and aim risk: TrackFrame and the crack's aim use raw controller positions where the mod's own frame-matched hpRel should be used. W3 is a balance question: the swing can stunlock bosses every 8 tics.
