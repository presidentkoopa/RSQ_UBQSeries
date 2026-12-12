# TacticalRig review (code read only)

Scope: TacticalRig/zscript/rsqtr/{rig,body,cig,vest,keyring,mirror,mirrorbody,ghost,hooks,dualkey,fit}.zs, CVARINFO.txt, MENUDEF.txt, README.md. The generated templates (throw.zs, handsync.zs, cvkeep.zs, lookup.zs, rsmenu.zs, gestcopy.zs) were skipped, as the brief says.

---

## Rig height (the owner's report: "sits too much below the shoulders on a default install")

### How positions are computed now

Every place (holsters, grenade spot, keyring, saber, whip and flare spots, pouch), the cigarette pocket, the recenter gesture, the flashlight clip and the torso are placed by one function:

- `rig.zs:486 BodyPoint(pmo, f, l, u)`: multiplies f/l/u (metres) by `BodyScaleC` and calls `RSQTR_Body.At`.
- `body.zs:334 At()` returns `Head(pmo) + NeckShift(pmo) + (f, l, u converted to map units)`. Seated uses `SeatedHead`.
- `body.zs:247-256 Head()`. When standing, the head is **`player.viewz`**:
  ```
  if (b && b.seatOn) return b.SeatedHead(pmo);
  ...
  return (pmo.pos.x, pmo.pos.y, pmo.player ? pmo.player.viewz : pmo.pos.z + pmo.height * 0.9);
  ```
- The per-place offsets are fixed constants given as "metres under the eyes", for a reference eye height `REF_EYE = 1.62` (rig.zs:84-98 DF/DL/DU, rig.zs:473). Examples: shoulders u -0.10, chest -0.46, buckle -0.62, hips -0.70, sabers -0.84, flare -0.88.
- The only height scaling is `BodyScale = clamp(rsqtr_eye_m / 1.62, 0.7, 1.3)` (rig.zs:474-484). `rsqtr_eye_m` is the raw `HmdPosition.y`, set by Measure Height (rig.zs:801-816) or once by AutoHeight (rig.zs:2977-2991, after the head is still for 2 s). The scale multiplies the offsets **down from the anchor**. It never moves the anchor.
- Seated (`rsqtr_seated`, body.zs:280-290) is the only mode that hangs from your **real** eyes: `RoomFloor + EyeUnits(seatEye)`, the highest the headset has been lately.

### Why a default install sits low

QuestZDoom (vr_crouch_use_button on, the default; body.zs:258-267 documents this) puts your eyes and your **hands** at `floor + (headset height + vr_height_adjust) * 34/1.2`. `player.viewz`, though, is the pawn's fixed eye: floor + ViewHeight (41 units = **1.447 m**). The hands are measured from the real floor and the rig from 1.447 m, so the whole rig sits `(eye height + vr_height_adjust − 1.447 m)` below where its own constants say it should be.

- At the reference eye of 1.62 m, everything is **17 cm low**. The shoulder holsters ("10 cm under the eyes") sit at 1.35 m, which is upper chest or armpit, not over the shoulder. The hips sit at 0.75 m instead of 0.92 m.
- The cig.zs authors found the same gap and fixed it for the mouth only. cig.zs:270-273: "Not player.viewz, which is the pawn's fixed eye (41 units, ~1.45 m) and on the rig sat 0.15 m under a 1.6 m headset". The pocket still goes through `BodyPoint` (cig.zs:254), so the README's "30 cm under your eyes" is really about 47 cm.
- ShieldSaw found and fixed the identical cause for its own mount (ShieldSaw/HANDOFF.md:21-24, "CAUSE 2, the height ... the old spots sat (eye height − 1.45 m) too low").
- **Measure Height makes it worse for tall players.** A larger scale pushes every offset further down from the same too-low anchor:

  | real eye | BodyScale | hips (rig) | hips (intended, eye − 0.70·k) | error |
  |---|---|---|---|---|
  | 1.50 m | 0.93 | 0.80 m | 0.85 m | −5 cm |
  | 1.62 m | 1.00 | 0.75 m | 0.92 m | −17 cm |
  | 1.75 m | 1.08 | 0.69 m | 0.99 m | −30 cm |

- A positive `vr_height_adjust` (players use it to feel taller) raises the hands but not viewz. That adds the same amount of error again.
- The history shows people working around the symptom. The chest pair was pushed *down* from −0.38 to −0.46 (rig.zs:3258-3267) because it "sat on the cigarette pocket". Holsters were enlarged for "not responsive". Both fit a rig that was low relative to the hands from the start.
- Seated mode and standing mode disagree. The seated defaults (SDU, rig.zs:119-129, ANSUR-measured) are relative to real eyes. Turning Seated on while standing therefore *raises* the rig by about 17 cm.

### What height controls exist now

| Row | cvar | range | where |
|---|---|---|---|
| Measure Height (button) | `rsqtr_eye_m` (user float, 0 = unmeasured) | accepts 0.8–2.3 m, scale clamped 0.7–1.3 | main page, Body (MENUDEF.txt:76) |
| Seated | `rsqtr_seated` (nosave bool) | on/off | main page (MENUDEF.txt:74) |
| per place "Up", 13 sliders | `rsqtr_rN_u` | −1.2 to 0.2 m, step 0.01 | buried in Test and Debug > Holster Positions (MENUDEF.txt ~268-386) |
| Move Holsters by Hand | `rsqtr_edit` | on/off | main page, Setup |
| Torso Height (m) | `rsqtr_vest_u` −0.20 | −0.45 to 0 | Test and Debug (MENUDEF.txt:202); the torso model only |
| Helmet Height (m) | `rsqtr_helmet_u` 0 | −0.15 to 0.15 | Test and Debug; mirror only |

There is **no single "raise or lower the whole rig" control**. To raise it you edit up to 13 "Up" sliders one by one. Editing any of them also has a side effect: a moved place is no longer "at its standing default", so it silently stops getting the seated defaults (`SeatedDefaults`, rig.zs:342-366, an exact-equality test).

### Proposal

1. **Fix the anchor (the root cause).** Add `user int rsqtr_anchor = 1;` with options 0 "Game View (old)", 1 "Your Eyes" (default), 2 "Measured Height".
   - body.zs:247-256 `Head()`: when standing and `rsqtr_anchor >= 1` with a headset height read, return `(pos.xy, RoomFloor(pmo) + EyeUnits(pmo, standEye))`.
     - Mode 1: `standEye` is the kept standing eye, the same tracker as `UpdateSeat` (rise at once, ease down SEAT_EASE, drop after SEAT_DROP held 1 s), so a reach down to a hip does not pull the rig down with the head. ShieldSaw already uses this rule.
     - Mode 2: `rsqtr_eye_m` (or REF_EYE when it is 0).
     - Mode 0: today's `viewz`.
   - body.zs:280-290: run the tracker always, not only when `seatOn`. Keep `seatEye` and add `standEye`.
   - `RoomFloor`/`EyeUnits` (body.zs:300-313) already include vr_height_adjust and the button crouch, so the rig follows a crouch exactly as the hands do. With vr_crouch_use_button off, keep `viewz`, as ShieldSaw does.
   - Everything that hangs from `Head()` follows automatically: the mirror (mirror.zs:239/287/310), the ghost (ghost.zs:399), the helmet (`LiveHead`, vest.zs:85), the cigarette pocket and the recenter gesture (both through BodyPoint).
   - Re-check `HELMET_DROP` (vest.zs:25) and `rsqtr_vest_u` −0.20 in a mirror. Both were tuned against viewz, so the torso and helmet rise about 17 cm with the new anchor. That is probably right, because the torso was low too.
2. **One global height offset.** Add `user float rsqtr_rig_u = 0.0;`, slider **"Rig Height (m)" from −0.30 to +0.30, step 0.01**, on the main page under Body next to Measure Height. Add it, unscaled, in `body.zs:340 At()`:
   ```
   return h + NeckShift(pmo) + (fx * Upm(), fy * Upm(), (upMetres + rigU) * Upm() / Ps());
   ```
   This moves every place, the pocket, the torch, the recenter gesture and the torso together. `SeatedDefaults` still works because the per-place cvars stay at their defaults. `DownLift` (rig.zs:391-408) needs no change: its head and low points both go through BodyPoint. Subtract it in `BodyOffsets` (item 4) so hand-placed holsters save correctly.
3. **Optional: torso length.** Add `user float rsqtr_rig_stretch = 1.0;`, slider "Rig Length" 0.8–1.2, step 0.05, in Test and Debug. It multiplies only the up offsets of places below the chest (u < −0.4) in `Settings()` (rig.zs:312-336), which lets a long-torso or short-torso player move the hips and belt without moving the shoulders. Lower priority than 1 and 2.
4. **Fix BodyOffsets to be the inverse of At** (rig.zs:499-507). It must subtract `NeckShift(pmo)` and `rsqtr_rig_u`. See Finding 1.
5. **Migration (cfgver bump in MigratePlaces, rig.zs:3229).** For a config where any place's f/l/u is non-default (hand-placed) or a saved profile exists, set `rsqtr_anchor 0` and print once "Rig height: kept your hand-placed layout; set Hang Rig From to Your Eyes to fit the new default". Fresh installs get 1. Profiles store f/l/u per place relative to the anchor, so they shift with it.
6. **Measure Height message** (rig.zs:812): also say where the rig now hangs ("shoulders at X m"), so the owner can confirm the fix in the headset.
7. README: update "30 cm under your eyes" (pocket, recenter) and add the two new rows.

Expected effect on a default install with a 1.62 m eye: every place rises 17 cm, with no settings touched. Tall players gain 25–35 cm. The slider then gives ±30 cm of personal preference.

---

## Findings (most severe first)

### 1. Move Holsters by Hand saves the place about 4 cm behind where you let go (body.zs:340 vs rig.zs:499-505). Confidence: high
```
// At():
return h + NeckShift(pmo) + (fx * Upm(), fy * Upm(), upMetres * Upm() / Ps());
// BodyOffsets():
Vector3 d = at - RSQTR_Body.Head(pmo);
f = (d.x * cos(yaw) + d.y * sin(yaw)) / RSQTR_Body.Upm() / k;
```
The forward direction adds `NeckShift`, but the inverse never removes it. NeckShift is about −0.04 m between 30° and 60° of downward pitch, and you look down at a hip or belt spot while placing it. Scenario: the player carries the left hip holster and lets go while looking at it. The saved `f` is about 4 cm too far back, and the ring jumps back 4 cm from the hand immediately. The printed "x forward" is wrong by the same amount. Repeated tweaks drift backward.

Fix: `Vector3 d = at - RSQTR_Body.Head(pmo) - RSQTR_Body.NeckShift(pmo);`. Also subtract `rsqtr_rig_u` if that is added.

### 2. The whole rig hangs from the pawn's fixed view height, not the real eyes, so it is 15–35 cm low (body.zs:255). Confidence: high
See "Rig height" above. Scenario: a 1.75 m-eye player does Measure Height and reaches for the shoulder holster at their shoulder. It is about 30 cm lower, at chest level, and the hip holster is near mid-thigh. Fix: proposal items 1 and 2.

### 3. Measure Height and AutoHeight scale offsets around a wrong anchor (rig.zs:474-494). Confidence: high
This is the consequence of Finding 2 for the "fit" feature. A taller measurement makes the rig *lower* relative to the body, and a shorter one hides most of the error. Players who measure get a worse fit than the 1.0 default. The fix is item 1. Once the anchor is the real eyes, the scale is correct as written.

### 4. vr_height_adjust is ignored by the standing rig but applied to the hands (body.zs:255 vs body.zs:309-313). Confidence: high
A player using `vr_height_adjust = +0.1` to feel taller sees every holster 10 cm further below their hands. Item 1 fixes this, because `EyeUnits` already adds it.

### 5. A thrown gun hurts friendly monsters (rig.zs:1747-1767). Confidence: medium
```
if (!t || t == g || t == thrower || !t.bShootable || t.health <= 0 || t.bMissile) continue;
if (t.player && !deathmatch) continue;
```
There is no `bFriendly` test. The series' foe rule (Melee core.zs:201-206 `IsFoe`) excludes friendlies. Scenario: with an ally present (MBF friendly marine, a summoned helper from another mod), a thrown gun that passes through it deals up to 60 damage (×2.5 with Gun Toss), applies the 3–33 tic freeze and thrust, and with Boomerang Gun it flies back. Fix: `if (t.bFriendly && !t.player) continue;`, while still allowing shootable non-monsters such as barrels.

### 6. Mirror "Always" walks every thinker every tic (mirror.zs:146-151). Confidence: medium (performance)
```
let it = ThinkerIterator.Create(sc);   // SSQ_Prop
while (a = Actor(it.Next())) if (!a.bINVISIBLE && ... < EXTRA_NEAR) { shield = a; break; }
```
This runs every tic while the mirror is up, whenever the `SSQ_Prop` class exists (ShieldSaw loaded). A class-filtered ThinkerIterator still visits every thinker in the map. With Mirror: Always on a Brutal Doom map full of gibs and casings, that is a per-tic full scan. The default (While Moving) limits it to edit mode. Fix: ask ShieldSaw for its prop by name (a service), or cache the prop and rescan only every 35 tics.

---

## Checked, no issue
- **Pattern 1 (maptime stamps across map or load):** `RSQTR_Loadout` and `RSQTR_CigKeep` (static) hold names and counts only. `RSQTR_CigPack.godLeft` stores a tic *count*, re-stamped on WorldLoaded (cig.zs:200-208). `DualCatch.doneTic` (inventory) only gates a log line. Rig and body stamps are on level handlers or transient.
- **Pattern 3 (ticking):** ThrownTick, ReturnTick and AxeTick run at the top of WorldTick before the alive/VR gate. The hover state is cleared when the rig goes off (rig.zs:2711).
- **Pattern 4 (iterators):** the keyring's BlockLinesIterator is small-radius and only runs while keys are in hand. hooks.zs SawState's ThinkerIterator only runs on a press. ClearLocalMarks and the keyring's OnRegister full scans only run on load.
- **Pattern 6:** no map actors are destroyed or respawned.

## Summary
TacticalRig's code is careful, and I found no serious stuck-state or crash bugs. The owner's "sits too much below the shoulders" has a clear, verified cause. Standing, the rig hangs from `player.viewz` (the pawn's fixed 41-unit eye, 1.447 m; body.zs:255), while QuestZDoom places the hands from the real headset height plus vr_height_adjust. Every holster therefore sits (eye height − 1.447 m) low: 17 cm at the 1.62 m reference eye and about 30 cm for a tall player. Measure Height makes it worse, because it scales offsets downward from the same wrong anchor. Seated mode, the cigarette's mouth (cig.zs:270) and ShieldSaw's mount (HANDOFF.md:21) already use the real eyes. The fix:
- Anchor at `RoomFloor + EyeUnits(kept standing eye)`, with a new `rsqtr_anchor` (default "Your Eyes", 0 keeps the old behaviour).
- Add one global "Rig Height (m)" slider, `rsqtr_rig_u` −0.30..+0.30, default 0, applied in `RSQTR_Body.At`.
- Optionally add a "Rig Length" stretch for the lower places.
- Add a cfgver migration that keeps hand-placed layouts on the old anchor.

The other findings: Move Holsters by Hand saves about 4 cm off because `BodyOffsets` does not undo `NeckShift`; vr_height_adjust is ignored by the standing rig; thrown guns hurt friendly monsters; and Mirror "Always" runs a per-tic full thinker scan when ShieldSaw is loaded.
