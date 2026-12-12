# RSQ Melee code review (Melee/zscript/rsqml)

Scope: core.zs, gloves.zs, barrelfly.zs, launch.zs, splat.zs, headlock.zs, guard.zs, shove.zs, club.zs, slappers.zs,
twohand.zs, service.zs, sparks.zs, legacy.zs. Skipped as generated or shared templates: throw.zs, handsync.zs, cvkeep.zs,
lookup.zs, rsmenu.zs, gestcopy.zs (GENERATED header).

Netplay: shove.zs:42 says "QZD has none", so consoleplayer and per-machine hand reads in play code are not listed as
desyncs below.

Findings are ordered most severe first.

---

## 1. A fist goes dead on the next map, or after loading an earlier save, if the level ended or the player died soon after a punch (high)

`RSQML_Gloves` is a StaticEventHandler. Its per-hand `RSQ_PunchHand` objects outlive map changes and loads, and they keep
`lastHit` as a `level.maptime` stamp. Nothing resets that stamp.

gloves.zs:662-666 (re-arm)
```
if (!st.armed)
{
    if (now - st.lastHit >= rehit && mps < minSpeed * 0.6) st.armed = true;
    return;
}
```
gloves.zs:710-719: a punch that works a line sets `armed = false` and `lastHit = now`:
```
if (used) { ... st.armed = false; ... st.lastHit = now; }
```
`WorldLoaded`/`WorldUnloaded` (gloves.zs:926-927) clear only the missile and barrel lists. `PlayerEntered` (1627-1635)
clears only `prevValid` and the combo history. `armed` and `lastHit` carry over.

Scenarios:
- The player punches the exit switch (Melee Opens Switches is on by default, and the owner asked for it). The level
  exits on that tic with `armed = false` and `lastHit` at, say, 40000. On the next map `now - lastHit` stays negative
  until maptime passes 40006, so that hand cannot punch, uppercut or kick a barrel for about 19 minutes. The other hand
  still works, which makes the bug confusing.
- The player lands a punch and a monster kills them in the next few tics. Dead players are skipped (gloves.zs:577), so
  the hand never re-arms. Loading an autosave from earlier in the map leaves that hand dead for the time between the
  save and the death.
- Any punch followed by a weapon switch within 6 tics has the same effect, because `Read` is not called for a non-fist
  hand.

Fix: in `RSQML_Gloves.WorldLoaded`, reset every existing hand (`armed = false; swinging = false; approach = 0;
approachTics = 0; path = (0,0,0); lastHit = -1000; prevValid = false;`). Or clamp in `Swing`: `if (st.lastHit > now)
st.lastHit = now - rehit;`.

---

## 2. Other maptime stamps that survive a map change or load (medium; same root cause as 1)

a) **Impact words stop for a whole map.** sparks.zs:275-277 keeps the last word's tic in `RSQML_WordClock.Amount`, an
item in the player's inventory. That inventory travels to the next map.
```
if (clk && level.maptime - clk.Amount < WORD_GAP) return;
```
After a long map (last word at maptime 60000), the next map shows no POW!/COUNTER!/FATALITY! until its maptime passes
60014. Loading an earlier save does the same. Fix: `if (clk && clk.Amount <= level.maptime && level.maptime - clk.Amount <
WORD_GAP) return;`.

b) **Parry with no Guard up, after a load (Gun Bonsai VR with Parry learned).** guard.zs:195
```
bool parry = paLv > 0 && level.maptime - pushTic[pn] <= paWin && level.maptime - upTic[pn] <= paWin;
```
`WorldLoaded` (guard.zs:66) resets `pushTic` but not `upTic`. After loading a save with a lower maptime, `upTic` is in the
future, so the second test is always true. Any two-hand forward push (a one-two or a Clear Out thrust) then gives a full
Parry on the next frontal blow: no damage and the attacker staggered, without the Guard pose. Fix: add `upTic[i] = -1000;`
to `WorldLoaded`.

c) **Stale combo history after a load.** `histTic`, `runTic` and `chainLastTic` (gloves.zs:237-241) are reset only in
`PlayerEntered`, and that is not called for a savegame load. With a future `histTic`, `now - histTic[b+i] <= COMBO_TICS`
(gloves.zs:254) is true, so `punch.kinds` reports phantom earlier punches (Three-Hit/Finisher for Gun Bonsai VR and
Score), and `runCount` can carry a Dempsey run across the load. Fix: clear these arrays in `WorldLoaded` too.

---

## 3. A caught missile (Catch) hangs in mid-air forever if the hand stops being read (medium)

gloves.zs:1192-1218: a caught missile is held, kept at velocity 0 and timed out only inside `CatchTick`. `CatchTick` runs
only from `Read`, after these checks (gloves.zs:579-589, 600, 617-618):
```
if (!fist) { HandOf(pn, h).prevValid = false; continue; }   // weapon switched / off hand starts a Headlock
...
if (!ok) { st.prevValid = false; return; }                     // no pose this tic
if (!had || dt < 1 || dt > MAX_GAP) return;
if (yawStep > SNAP_DEG * dt) return;                           // snap turn
```
Dead players are skipped altogether (577).

Scenario (Gun Bonsai VR with Catch learned): the player catches an imp fireball, then switches to the shotgun, takes the
Headlock with that off hand, or dies. The fireball stays at velocity 0 where the hand was. A stationary missile never runs
its collision move, so it neither explodes nor follows the hand, and it hangs there indefinitely. `caught[i]` stays set,
so that hand cannot catch again. When a fist next comes up, `maptime >= caughtUntil` is already true and the missile goes
off wherever it was left.

Fix: in `WorldTick`, for every player and hand, service `caught[i]` before the fist and `ok` checks. If the player is dead,
the hand holds no fist, or `maptime >= caughtUntil`, release it: explode it as the time-out does, or restore its velocity.

---

## 4. Smooth turning reads as a punch (medium)

gloves.zs:605-621 measures the hand against the body in world axes. The only turning guard drops tics over 15 degrees:
```
Vector3 loc = hp - RSQML_HandSync.Body(pmo);
double yawStep = abs(Actor.DeltaAngle(st.prevYaw, pmo.angle));
...
if (yawStep > SNAP_DEG * dt) return;         // SNAP_DEG = 15
Vector3 d = loc - prev;
st.vel = d * (double(TICRATE) / dt);
```
QuestZDoom turns the whole rig with the player's yaw, so a turn sweeps the controllers around the body. A fist held 0.6 m
out sweeps at 0.6 x (yaw rad/tic) x 35 m/s. That reaches Min Speed 2.0 m/s at about 5.5 degrees a tic (190 degrees a
second) and the 1.5 m/s swat at about 4 degrees a tic, well under the 15-degree cutoff.

Scenario: smooth-turning quickly with a fist out arms a "swing" without moving the arm. A monster beside the player that
the sweeping fist passes through takes a hook (10-20 damage, knock, Wall Splat, Score credit). The swing reader also arms
and whiffs, which breaks a real One-Two chain.

The club reader already handles this: club.zs:141 rotates by `mo.angle - yw`. The shove reader is mostly safe because its
3 m/s threshold sits above its 8-degree SNAP.

Fix: take the turn out before differencing. `prevYaw` is already kept:
`Vector3 prevR = RSQML_ClubSync.Flat(prev, Actor.DeltaAngle(st.prevYaw, pmo.angle)); Vector3 d = loc - prevR;` (and the
same for the `paintPrev` speed in `SendPaint`).

---

## 5. A launched barrel loses its TID and special, so map scripts tied to it never fire (medium)

barrelfly.zs:67-98 replaces the barrel with a `RSQML_FlyingBarrel` and destroys the original:
```
f.cls = b.GetClass(); ...
b.bSHOOTABLE = false; b.bSOLID = false;
b.Destroy();
```
barrelfly.zs:162 brings back a fresh one only to blow it up:
```
let b = Actor.Spawn(cls, pos, NO_REPLACE);
```
The original's `tid`, `special` and `args` are never copied. Its special never runs, because `Destroy()` is not a death.

Scenario: on a UDMF/Hexen-format map where a barrel carries a thing special (opens a door or raises a lift when it dies),
or where ACS waits on `ThingCount(T_NONE, barrelTid) == 0`, the player uppercuts, shoves, whips or throws that barrel. It
explodes, but the door never opens or the script never proceeds, and the map can soft-lock.

Fix: store `tid`, `special` and `args[0..4]` on the flying barrel at launch. In `Boom`, apply them to the respawned barrel
(`b.ChangeTid(tid); b.special = special; b.args[...] = ...`) before `DamageMobj`, so the engine's own death handling runs
the special.

---

## 6. Barrel painting scans 1536 units every tic while any gun is fired (medium, performance)

gloves.zs:286 makes the main hand a painting hand whenever it holds any gun:
```
static bool PaintHand(PlayerPawn pmo, int h, bool fist) { return fist || (h == 0 && RSQML_Shove.GunIn(pmo)) || Carrying(pmo, h); }
```
`SendPaint` (gloves.zs:323-327) sends an aim every tic that fire is held and the hand is under 1.2 m/s, which is normal
aiming. Each such tic, `PaintTick` (375-380) calls `PaintPick`, gloves.zs:347:
```
let it = BlockThingsIterator.CreateFromPos(from.x, from.y, from.z - reach, 2 * reach, reach, false);   // reach = 1536
```
That walks a 3072 x 3072-unit box of blockmap cells (about 576 cells). It runs `IsFoe` plus an `acos` on every thing found
and `CheckSight` on improving candidates.

Scenario: holding the chaingun or plasma rifle trigger on a slaughter map (hundreds of monsters within 1536) runs this
full scan every tic, only so that a later butt shove into a barrel knows where to send it. Usually there is no barrel
nearby at all.

Fix: re-pick at most every 4-8 tics, or only when the aim has moved more than a few degrees. Or skip the pick for the gun
hand unless a barrel is within a few hundred units (one small blockmap query).

---

## 7. The Headlock's bowling ball and toss hurt friendly monsters and other players (low)

headlock.zs:667 (RSQML_Bowl) filters on monster and shootable only:
```
if (!o || o == ball || o == by || !o.bShootable || o.health <= 0 || !o.bIsMonster || hit.Find(o) < hit.Size()) continue;
... o.DamageMobj(ball, by, dmg, 'Melee');   // 10..150
```
headlock.zs:738 (RSQML_Tossed) has the same gap:
```
if (body && body != by && body.bShootable && body.health > 0) body.DamageMobj(mo, by, dmg, 'Melee');
```
Every other Melee area blow uses `RSQML.IsFoe`, which skips `bFriendly` (core.zs:201-206).

Scenario: a combo's third punch sends the held imp at a friendly MBF helper dog or another mod's friendly summon. The
friendly takes up to 150 damage, is staggered, and turns hostile through infighting. Without Distance Grab, a toss into a
coop teammate hurts them too.

Fix: use `RSQML.IsFoe(by, o)` in `RSQML_Bowl.Tick`, and `RSQML.IsFoe(by, body)` before the body damage in
`RSQML_Tossed.DoEffect`.

---

## Summary

Clean areas: the hand readers measure against the body at view height (`HandSync.Body`/`EyePos`), so the stairs and
lift class of bug is handled. Static-handler actor pointers either die with the level or are cleared, and the Headlock
gives borrowed flags back on save/load. The rest of the code is careful about null actors.

Problems found: the main gameplay bug is #1. Static per-hand state stamped with `level.maptime` is never reset, so punching
the exit switch, or dying right after a punch and loading an earlier save, leaves that fist unable to punch for roughly
as long as the previous map or session ran. The same root cause hits impact words (inventory clock), Parry (`upTic`) and
the combo history (#2). A caught missile is never released when the fist goes away (#3). Fast smooth turning reads as a
punch because the glove reader does not remove yaw the way the club reader does (#4). Launched barrels lose their
TID/special, which can soft-lock scripted maps (#5). Barrel painting runs a 1536-unit blockmap scan every tic while any gun
is fired (#6). The bowling-ball and toss impacts ignore friendliness (#7).
