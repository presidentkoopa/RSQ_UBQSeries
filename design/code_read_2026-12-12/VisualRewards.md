# VisualRewards code review

I read the code only. I did not launch anything. Generated and shared copies were skipped: lookup.zs, cvkeep.zs and rsmenu.zs. Findings are listed most severe first.

---

## 1. Kill-reward bits pulled by "Bits Fly to Me" keep floating away once you leave the reach (they can rise to the ceiling and be lost)

`pk3/zscript/rsqvr/killrewards.zs:796-803`, in `RSQ_KRBit.BitTick`:

```zscript
if (!best) return;
Vector3 to = (best.pos + (0, 0, best.height * 0.5)) - pos;
...
if (l > 1) vel = to / l * min(8.0, 2.0 + l * 0.1);
bNoGravity = true;
```

When a bit is inside the reach, it gets `bNoGravity` and a velocity toward the player's chest. That velocity points upward, because the bit lies on the floor. Nothing ever undoes this:
- when the player leaves the 2 m reach,
- when the player dies,
- or on any tic where `best` is null.

The engine gives no air friction to a non-player, non-FLY actor that is off the floor (`P_XYMovement` returns early). So the bit keeps its last velocity of up to 8 u/tic in a straight line. It climbs until it hits the ceiling, then slides until it hits a wall, and hangs there until its life runs out: 7 s, or 20 s for gold.

- **Scenario:** you run through a burst of bits with smooth locomotion. Running is faster than the bits' 8 u/tic cap, so you get past 2 m before they reach you. The stragglers sail up to the ceiling out of reach. The worst case is a Big Boss gold fountain: 180 gold rides on about 25 actors, roughly 7 gold-bit values each. Every lost actor costs about 35 gold. It also happens if you die while bits are on their way.
- **Confidence:** medium-high. The movement rule is the engine's. The trigger is ordinary VR running.
- **Minimal fix:** on the no-target path, give the bit back to gravity:
  ```zscript
  if (!best) { if (bNoGravity && bankFor == 0) { bNoGravity = false; vel.xy *= 0.5; } return; }
  ```
  Also run that check on the odd tics (the `level.maptime & 1` early return). Otherwise the bit can coast for an extra tic.

---

## 2. Every HP bar runs its full update every tic, seen or not (performance)

`pk3/zscript/rsqthp/bar.zs:162-173` and `175-349`. The handler in `handler.zs:446-456` gives every hurt monster a bar, and the bar lives until the monster dies.

```zscript
override void Tick()
{
    if (!who || who.health <= 0 || !h) { Destroy(); return; }
    ...
    Update();
}
```

`Update()` does all of this on every tic, for every bar:
- `FullOf`: two `FindInventory` calls when LegenDoom's classes exist.
- The sprite-top check, which calls `StaticEventHandler.Find` through `RSQTHP_Voxels.TopOf` whenever `Pitch != 0`.
- `Fx().StackOver(who)`, a loop over every word. It runs whenever `ceilingz > Pos.z`, which is always.
- Distance scaling, render-style checks and `StatusOf`.
- `SyncParts`: one `SetOrigin` for each of up to 8 part actors.

Every 4th tic each bar also makes 5 or more Service calls in `MarkersOf`, up to 3 in `BossMarkOf`, 1 in `TierOf`, and 4 string-to-class `FindInventory` lookups in `MutFrame`. None of this is skipped for a bar that is:
- behind you,
- beyond Distance Limit (`bInvisible`, but still fully computed),
- culled by Nearest 24,
- or hidden by Aimed Only.

- **Scenario:** a slaughter fight with Brutal Doom. Rockets and shotgun spread leave 150 to 300 monsters hurt but alive. Each one costs a full ZScript update every tic, plus a Service sweep every 4th tic. That is the kind of steady frame cost the owner describes as "laggy".
- **Confidence:** medium. The work done is certain. How many ms it costs depends on the load.
- **Minimal fix:** when the bar is hidden (`culled`, `limit`, `aimedOnly` with no aim) or not in front of the camera, do only the `SetOrigin`/`Prev` follow, then return. Run the marker, tier and boss reads only for bars that are shown. Optionally, refresh far bars (more than 1024 units away) every 2nd or 4th tic.

---

## 3. Finding a monster's bar is a linear search through every bar, on every damage event and every frame for each total and word (performance)

- `pk3/zscript/rsqthp/handler.zs:593-601`, `Ensure`:
  ```zscript
  for (int i = bars.Size() - 1; i >= 0; i--)
  { let b = bars[i]; ... if (b.who == a) { ... return b; } }
  ```
  Called from `WorldThingDamaged`, so once per hit.
- `pk3/zscript/rsqthp/damnums/events.zs:1578-1585`, `BarOf`: once per live running total per tic.
- `pk3/zscript/rsqvr/words.zs:630-645`, `BarTopOf`: once per word per tic.

Brutal Doom produces many damage events per tic: pellets, head hitboxes passing `Thing_Damage2`, splash damage. Each event walks the whole `bars` array in interpreted ZScript, and so does every total and word. For example, 60 events times 250 bars is 15k loop iterations on one tic of a BFG or rocket volley. The cost is paid exactly when the fight is heaviest.

- **Confidence:** medium.
- **Minimal fix:** keep a `Map<uint, RSQTHP_Bar>` keyed by the monster, or store the bar on the monster: the handler already has `monBar` in step with `mons`. Look it up there. Delete the entry in the bar's `OnDestroy`.

---

## 4. Words and numbers that sit at a hand trail behind it while you move (AttackPos read in play code without HandSync)

- `pk3/zscript/rsqthp/damnums/events.zs:843-850`, `HandPos`:
  ```zscript
  if (pmo.OverrideAttackPosDir) return (hand == 1) ? pmo.OffhandPos : pmo.AttackPos;
  ```
  This is read in the driver's `Step()`, a play thinker that ticks after the actors.
- The same raw field is used by:
  - `worldwords.zs:289` (`MuzzleAt` fallback) and `:303` (`HandAt`), both re-read every tic for words that follow the hand;
  - `events.zs:1283-1291` (the "+N" gain flying to and resting on the wrist) and `:1321` (the level tag);
  - `handler.zs:573` (the Aimed Only trace).

The engine writes AttackPos and OffhandPos only when a frame renders, anchored to that frame's interpolated eye. In a tic they still hold the previous frame's body position, while the pawn has already moved this tic. So every one of these placements lags the real hand by about one tic of body travel. The glyphs are then interpolated between two stale spots. Every other hand-reading mod in the series goes through the HandSync template for this reason; VisualRewards has no copy.

- **Scenario:** walk or strafe while:
  - a "+25" lands on your wrist,
  - LEVEL UP! stands at the muzzle with no muzzle service,
  - or RSQ Grenade's kind name sits on the grenade in your hand (`hand:` place).

  The word floats a step behind the hand (about 8 to 15 units at walk or run speed) and snaps back when you stop.
- **Confidence:** medium. This is the engine fact from the brief. The visual size of the lag was not measured.
- **Minimal fix:** generate the HandSync copy for this mod (`tools/handsync/gen_handsync.sh`, prefix `RSQVR`). Wrap the raw field in `HandPos` with `RSQVR_HandSync.Fix(pmo, raw, hand)`. Every caller above goes through `HandPos`, except `handler.zs:573`, which should also call `Fix`.

---

## 5. `ChampIconsTick` does all its bookkeeping for every Champions icon on every tic (performance, low)

`pk3/zscript/rsqthp/handler.zs:189-208`:

```zscript
for (int i = champIconsSeen.Size() - 1; i >= 0; i--)
{
    ...
    bool hide = tierIcons && on && ic.master && iconBarWho.Find(ic.master) < iconBarWho.Size();
    ...
    let k = RSQTHP_ChampKind(m.FindInventory("RSQTHP_ChampKind"));
    if (!k) { m.GiveInventory("RSQTHP_ChampKind", 1); ... }
```

`champIconsSeen` holds the floating icon of every champion on the map, whether or not it is hurt. On the owner's skill, Champions makes nearly every monster a champion (the code's own note, killrewards.zs:994-996). For each icon, every tic, this loop does:
- a native `Find` over every bar,
- an inventory walk,
- type recording that only ever needs to happen once.

It also rebuilds `iconBarWho` from all bars every tic. That is a steady cost of a few hundred ZScript iterations a tic on a large map.

- **Confidence:** low-medium.
- **Minimal fix:** record the champion's type once, when the icon first shows a valid frame. Re-evaluate hide/show only every 4th tic, or only when a bar is made, destroyed or changes visibility.

---

## Checked, no bug found

- **Pattern 1 (maptime stamps carried across maps or saves).**
  - All `level.maptime` stamps live in per-level EventHandlers or saved actors.
  - The settings timers guard against a timer left far in the future (`readAt - 8`, `holdAt`), e.g. after a map change or load.
  - `RSQTHP_Voxels`, the one StaticEventHandler, stores no maptime stamps.
- **Pattern 2 (hand speed without removing body travel).** VisualRewards measures no hand speed.
- **Pattern 3 (objects left hanging when ticking stops).** The drivers are statnum-125 thinkers, recreated by `EnsureDriver` and on WorldTick. Glyph pools are freed on unload. The beam director restores the monster in `OnDestroy`.
- **Pattern 4 (per-tic iterators over large radii).** The only `BlockThingsIterator` is in the sv_cheats test hook (`worldwords.zs:372`). The only `ThinkerIterator` is the one-time hub `Retrack`.
- **Pattern 5 (area damage ignoring IsFoe/friendly).** The mod deals no damage.
- **Pattern 6 (actors destroyed and respawned, losing TID/special/args).** No map actor is destroyed or respawned. The beams only toggle `bInvisible` and the render style, and restore both.

---

**Summary:** VisualRewards is mostly sound against the six known bug patterns. Its main gameplay bug is that kill-reward bits pulled by Bits Fly to Me keep `NOGRAVITY` and their last velocity after the player leaves the 2 m reach or dies, so they drift up to the ceiling and are lost. That includes gold from a Big Boss fountain. The likeliest sources of the reported lag are in the HP bars: every bar on every hurt, living monster runs its full update and Service sweeps each tic even when hidden or behind you (finding 2), and a monster's bar is found by a linear search through every bar on every damage event, total and word (finding 3). Words and numbers placed at the hand read AttackPos without HandSync, so they trail a step behind the hand while moving (finding 4). Champions icon bookkeeping is a smaller per-tic cost (finding 5).
