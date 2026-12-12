# DistanceGrab code review (zscript/rsqdg)

Scope: everything under DistanceGrab/zscript/rsqdg except the generated/shared copies (throwcore.zs, handsync.zs, cvkeep.zs, lookup.zs, rsmenu.zs). Most severe first.

---

## 1. A held thing "swings" into monsters when you step up a stair, land from a drop, ride a lift or get knocked back (big damage to whatever is next to it)

**hold.zs:763-784, 818-825** (SwingTick), fed from **hold.zs:660-671, 716**

```zscript
// WorldTick
bodyVel = pmo.Pos - lastBody[h];
armVel = (palm - lastPalm[h]) - bodyVel;        // palm = raw AttackPos/OffhandPos
...
a.Vel = v + bodyVel;
SwingTick(pmo, p, h, a, bodyVel);

// SwingTick
Vector3 chord = now - last;                     // where the engine moved it last tic
Vector3 rel = chord - bodyVel;                  // the swing, the body's own motion taken out
double mps = RSQDG_Reach.Metres(rel) * TICRATE;
if (mps < gate) ...                             // gate 3 m/s
...
int dmg = RSQDG_Throw.DamageFor(kg, mps, p);
t.DamageMobj(a, pmo, dmg, 'Melee');
```

`chord` is how far the object moved during the last tic's thinkers. It moved by the Vel set on the tic before, which carried the body velocity from that tic. `bodyVel` is how far the pawn moved in that same interval. When the body's velocity changes between two tics, `rel` picks up the whole change as "swing". The carry spring then adds a second spike on the next tic, because:
- it feeds the new `bodyVel` forward a tic late;
- `armVel` uses the raw controller field against `pmo.Pos`. handsync.zs:28-30 already says this field "drops 8 units on a stair" against the feet.

Concrete cases where the body's velocity jumps in one tic:
- **A step up.** The pawn rises 8 to 24 units at once. 8 u/t is about 9.9 m/s; 16 u/t is about 19.8 m/s.
- **Landing from any drop.**
- **The start or stop of a lift.** A fast lift moves 8 u/t.
- **Being knocked back by damage.**

Each of these goes over the 3 m/s gate twice: once on the measurement tic and once on the catch-up tic.

**Scenario:** you hold a barrel in front of you as a Body Shield (a promoted feature) and back up a staircase while an imp claws at you. On the step tic the barrel reads as a 10 to 20 m/s swing. DamageFor(60 kg, 9.9 m/s) = 0.5·60·98/15 ≈ 196 damage, and at 19.8 m/s ≈ 780. The imp dies to a "swing" you never made, with a thud and a hand pulse. The same happens when a pinky's bite shoves you while you hold the barrel, or when you drop off a ledge next to a monster. A held clip or gun does the same with small damage, but still staggers and infights.

**Confidence:** high on the mechanism. The step size and order are documented in handsync.zs:23-30; the arithmetic is above.

**Fix (minimal):**
- (a) Measure the swing against what was actually fed forward. Keep `swFed[h] = bodyVel` when `a.Vel` is written and use `rel = chord - swFed[h]`. This is the arm/spring part of the motion only.
- (b) Make the spring's own body and palm the frame-synced ones, as aim.zs:168-169 and flight.zs:938 already do: `palm = RSQDG_HandSync.Fix(pmo, RSQDG_Reach.Palm(pmo,h), h)` and `body = RSQDG_HandSync.Body(pmo)` in place of `pmo.Pos` for `lastBody`/`bodyVel`. The view's height rises over several tics on a stair, so the feed-forward no longer spikes. See finding 2.

---

## 2. The carry spring uses the raw hand field and the pawn's feet: held things pop up on every stair step and jerk on frame-less tics

**hold.zs:660-671, 684, 558-576** (Target uses `RSQDG_Reach.Palm` raw)

```zscript
Vector3 palm = RSQDG_Reach.Palm(pmo, h);
...
bodyVel = pmo.Pos - lastBody[h];
armVel = (palm - lastPalm[h]) - bodyVel;
...
Vector3 v = armVel * share + err * k;
a.Vel = v + bodyVel;
```

The rest of the mod was moved to RSQDG_HandSync on 11-03/11-05 because the raw field has two problems (handsync.zs:7-15):
- It is written only when a frame renders.
- It is anchored to the frame's interpolated eye.

The carry was not moved.

On a step up, `pmo.Pos.z` jumps by the step while the raw palm hardly moves, so `armVel.z = -step`. For a barrel (share ≈ 0.14), `a.Vel.z = -0.14·step + step`, which puts the barrel about 14 units above the hand for a tic before the spring pulls it back. On a tic with no rendered frame (any hitch), the palm reads a whole walking step behind. A light item (share ≈ 1) then snaps back and forth by about 5 units.

**Scenario:** carrying a barrel up stairs, it bobs on every step. Carry Strain rumble (`rsqdg_rumble_carry`) shudders each step, and `UpdateSag` reads the spike as a swing and dips it. Each pop also feeds finding 1.

**Confidence:** medium-high.

**Fix:** in Hold.WorldTick and Target():
- use `RSQDG_HandSync.Fix(pmo, RSQDG_Reach.Palm(pmo, h), h)` for the palm, and pass that into Target();
- use `RSQDG_HandSync.Body(pmo)` for `lastBody`/`bodyVel`.

BothHands() (hold.zs:859) should take the fixed off palm too.

---

## 3. A pull that is not caught is dropped solid at your palm, inside your own body (the hold avoids exactly this; the flight does not)

**flight.zs:1011-1034** with **flight.zs:799-817** (Restore) and **flight.zs:823-834** (Abort)

```zscript
if (flyHold[h] < int(RSQDG_Reach.Num("rsqdg_catch_hold", p, 12.0))) { flyHold[h]++; continue; }
...
Abort(h, "pull.missed");
// Restore():
a.bTHRUACTORS = savedThruActors[hand];
a.bSPECIAL    = savedSpecial[hand];
if (!(a.bISMONSTER && a.Health > 0)) a.A_SetSize(savedRadius[hand], savedHeight[hand]);
```

On arrival the object is parked on the palm (flight.zs:995-996; the Arc path re-solves onto the palm every tic). The palm is typically 10 to 20 units from the pawn's centre, so a barrel (radius 10, solid) parked there overlaps the player's 16-unit cylinder.

If the palm is not turned back out within the catch window, `Abort` restores THRUACTORS=false and the full size at once, and gravity drops it. The README documents this case: "Leave the palm turned away ... It waits on the palm for 12 tics, then drops from there".

hold.zs:236-242 explains why this is wrong: "a solid barrel turned solid inside a solid player locks both", and the hold hands the flags to RSQDG_Throw.Settle so they come back only once the object fits. The flight's exits never use the settle list.

**Scenario:** you flick a barrel toward you and keep your hand turned (or two-hand your gun) as it arrives. It drops into your body as a solid actor. You cannot walk forward through it. GZDoom's overlap "unblocking" only lets you move away, so it reads as being snagged on nothing. A dropped corpse (Corpses on) does the same.

**Confidence:** medium. The overlap is certain; how badly the player is blocked depends on the engine's overlap rule.

**Fix:** in Flight.Restore, hand THRUACTORS/SPECIAL/size to the settle list as the hold does:

```zscript
a.bNOGRAVITY = savedNoGrav[hand];
let th = RSQDG_Throw.Get();
if (th) th.Settle(a, savedThruActors[hand], savedSpecial[hand], r, h, 0);
else { /* current immediate restore */ }
```

Keep the immediate restore in Catch() before `hold.Take`, which must save the true flags.

---

## 4. AMMO FULL / HEALTH FULL drop puts the item 28 units ahead with no position check (into or behind walls, off ledges)

**flight.zs:415-421**

```zscript
Restore(hand);
a.SetOrigin(pmo.Vec3Angle(pmo.radius + 12, pmo.angle, 0), false);
a.Vel = (0, 0, 0);
```

The refused pickup is teleported to a point 28 units in front of the pawn at foot height, by SetOrigin with no CheckPosition or sight test.

**Scenario:** you stand at a window, railing, ledge or wall while pulling a gun you already own with full ammo. The item is placed inside the wall or across the line: in the next room, the void, or the lower floor below your ledge. The "there for when you are low" gun is lost.

**Confidence:** medium.

**Fix:** after SetOrigin, call `if (!a.TestMobjLocation() || !pmo.CheckSight(a, SF_IGNOREVISIBILITY)) a.SetOrigin(pmo.Pos, false);`. The settle list (finding 3) keeps it from being collected straight back. Alternatively, use the palm position as the drop point.

---

## 5. Letting go of the grip while a menu is open leaves the walk-up carry stuck to the hand

**near.zs:82-107** (InputProcess) with **near.zs:283-285** (the let-go)

```zscript
if (keyState[h] == down) return eaten[h];
keyState[h] = down;
...
bool was = eaten[h], late = lateEat[h];
eaten[h] = false;
if (was) EventHandler.SendNetworkEvent("rsqdg_ngrip", h, 0);
```

The grip's release is seen only through InputProcess. While a menu is open, key events go to the menu and never reach the handler, so the key-up is lost. `keyState[h]` stays true, and `gripDown`/`owns` stay true. The palm let-go is also disabled for a grip-owned hand (grab.zs:412 `!RSQDG_Near.OwnsHand`).

**Scenario:** you carry a barrel by the grip, open the menu (save, options), let go of the grip and close the menu. The barrel stays glued to the hand. Squeezing the grip does nothing: `keyState==down` returns early. Only a second release throws it. The same applies after loading a save taken mid-grip: `owns`/`gripDown` come back true with a fresh `keyState=false`.

**Confidence:** medium.

**Fix:** in UiTick, if `keyState[h]` is set but the key is no longer physically down (or on any tic where `menuactive != Menu.Off`), synthesize the up event: send `rsqdg_ngrip h 0` and clear `keyState`/`eaten`. On WorldLoaded with IsSaveGame, clear `gripDown[]`. The simplest fix is to clear `owns[]` for the console player, which hands the carry back to the palm gate.

---

## 6. Thrown things hurt friendly monsters (and other players), unlike swings and the lock-on

**throw.zs:485-488** (CanHurt), used by Impact (594-600) and the pass-through hit (724-739)

```zscript
return t && t != a && t != by && t.bSHOOTABLE && t.Health > 0 && !t.bDORMANT && !Helper(t);
```

SwingTick (hold.zs:796-797) and LockOn.Lockable (lockon.zs:94) both exclude `bFRIENDLY` and players. The throw does not.

The pass-through test (724) counts any overlap as a hit for a non-solid pickup and for any object during its first 10 settle tics. A clip tossed past a friendly marine or MBF dog therefore damages it, staggers it into Pain and shoves it. A Headlock-thrown monster also hits friendlies at full joules.

**Scenario:** with a friendly companion mod (or Brutal Doom allies), a throw that passes next to the ally damages it.

**Confidence:** medium.

**Fix:** add `&& !t.bFRIENDLY && !t.player` to CanHurt, as SwingTick has. A barrel's blast still hurts by its own A_Explode.

---

## 7. (Netplay, low) Every player's grip events act on the console player's hold

**near.zs:269-285, 330-334**

```zscript
if (owns[k] && hold && hold.HandIsFull(h)) hold.Release(h, p);   // k = n*2+h, any player n
...
if (hold && hold.Take(h, a, p))
```

RSQDG_Hold has one pair of slots and they belong to the console player (hold.zs:598). NetworkProcess runs for every player's `rsqdg_ngrip`. In a 2-player game, player 2 pressing the grip near a barrel puts it into the console player's hand slot, and player 2 releasing the grip throws the console player's carry. Every machine runs this with its own consoleplayer, so the machines disagree.

CVARINFO says QuestZDoom 17.3 has no netplay, so this is noted for any future netplay pass rather than as a current bug.

**Confidence:** high on the logic, low on impact.

**Fix:** `if (n != consoleplayer) return;` before touching `hold`. This keeps it single-player correct and stops it corrupting the host's carry.

---

## Checked and not reported
- grab.zs: the lock and its dwell, the Resolve/Unlock paths, the falling edge kept through a bad pose, and the level-change resets are fine.
- aim.zs: the PalmVelocity/ThrowVelocity rings and ForwardNowM are indexed correctly: the oldest sample is skipped, and the newest is `palmAt-1`.
- flight.zs: the WorldHands path (StepPath sub-steps, MeasureArc) is fine, and so is the catch window ordering.
- throw.zs settle/air/watch: the slot reuse is fine, and the impact iterators collect victims before striking.
- door.zs: save/load is handled through afterLoad, and holder death drops the door.
- lockon.zs: the grace and target logic is fine.
- Per-tic iterator cost is bounded (reach 512 per hand only while the palm gate passes) and the code already documents it.
