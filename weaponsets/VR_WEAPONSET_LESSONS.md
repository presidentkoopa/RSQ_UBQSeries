# Making a VR weapon set: what we learned (Brutal Wolf VR, Dec 2026)

Read this before starting or changing any VR weapon set (BD22 VR Reloaded, WoS Reloaded, GNRC Reloaded, Brutal Wolf VR).
Every item here cost hours once. Don't pay for it twice.

## 0. The owner's charter for every set (2026-12-17)

- **Parent-true where it counts:** every gun fires its parent mod's own sounds and does its parent's own damage.
- **Everything else is ours, for VR:** invent secondary fires where a gun has none, and change how a gun works or
  feels whenever it plays better in VR (alt fire, charge, every hand mechanic we can think of).
- **Order:** the weapon sets first: high-detail cube guns in the hand (Gun Look, Cube by default), low-poly pickups, alt
  and secondary fire, all VR weapon mechanics. Then cube hands for the cube guns (RS Avatar's `VOXEL_HANDS.md`),
  QuestZDoom only.
- **Real-world guns** use real references (our own models) in the parent's art style; a parent's own guns keep their own
  art (its sprites or voxels). Maximum detail; no face budget.

## 1. Rules that stop the owner getting burned

- **True Bullets: the actor version is the only version.** Every dot, puff and spark is an ordinary actor. 2.0.6d's
  VisualThinker dots looked right on the flat test and broke in the headset: phantom bullets off to the sides, lines of
  bullets with a second gun out. It was live for over a day. Any True Bullets speed-up goes behind its own option, off by
  default, and ships only after the owner checks it in the headset.
- **Nothing that changes what you see ships without a headset check.** The rig is flat-screen software GL: it can't show
  stereo or VR render bugs. Rig-proven means "it runs", not "it looks right".
- **One owner per file.** Two sessions edited BD22's True Bullets file the same morning. One fixed it, the other built a
  release ("2.0.6f", the same version name) on the broken copy and pushed it. Before building a release, `git fetch` and
  read what landed since you started. Never reuse a version number another session has used.
- **Never replace a release pk3 or push without the owner saying so.** Hand him the test pk3 first.
- **Copy BD22, don't invent.** Options menu layout, control scheme, dual wield rules, True Bullets look, off-hand
  names: open BD22's files and match them. Every "I'll do my own version" got thrown out.
- **No sprite weapons.** Every gun the player can hold is a 3D model. Check the test room gives every gun and look at
  each one.
- **Sounds:** use the base mod's own sounds per gun, and check every one plays once (no missing, no repeats). Run
  `tools/sounds/check.py`.

## 2. Engine facts (QuestZDoom 17.3) that bit us

- `AttackDir` / `OffhandDir` crash before the first VR frame: guard with `pm.OverrideAttackPosDir`.
- A sprite must appear in some States block or MODELDEF says "Unknown sprite".
- A MODELDEF block with several models draws ALL of them on frames it has no FrameIndex for. One model per block, one
  block per frame, for anything animated by swapping meshes (the quick knife and axe fan).
- ZScript can't name a DECORATE class at compile time. Compare `GetClassName()` to a Name.
- Destroying or hiding an actor in `WorldThingSpawned` is too late for missiles: `A_FireCustomMissile` sets its shooter
  and links it after the event, and it draws for a frame. To stop a projectile, swap it in `CheckReplacement`
  (BD22's extra DecorativeTracer, 2.0.6i).
- Play code must not call `EventHandler.SendNetworkEvent` (netplay desync). Use a static function.
- The base mod's own code can jump your gun's weapon layer to states by name (Brutal Wolf: `GrenadeFlash`,
  `SlideFlash`, `KnifeFlash`, `AxeFlash`, `FlipFlash` via `FindState` + `SetPSprite`). A missing state = null = the gun
  vanishes. Grep the base mod's zscript for `FindState(` and give every gun those states.
- Command-line map: `-warp 99`, not `+map NAME` (the base mod's title map takes over). Put the test room on MAP99.
- Polyobject sliding doors (special 8) are moved by hand with `Polyobj_OR_Move` (special 92).

## 3. Working with the RSQ series

The series finds a VR weapon pack by BD22's names. Match them exactly:
- Empty off hand: class `RSQ_Hands`, layer 2200, closed-fist state `AmmoH`; held part on 2201.
- `RSQ_BD22OffhandService` (`main.of`, `off.of`, `is.off`, `equip`): the Wheel and Tactical Rig swap guns into the off
  hand through it, swapping in the off-hand copy at the right moment.
- `Fist` replaced by the pack's fists (SelectionOrder 3700); RSQ Melee detected so the pack's punch stands down.
- Tactical Rig's ammo pouch: `RSQTR_RigService "pouch.at"` (pouch-only rule when the rig is loaded: if "reloading is
  broken", check this first).
- Layers: LaserSight owns 2140/2141. Keep your gun parts clear of it (Brutal Wolf uses 2150-2152, 30 for the off gun).
- Each series mod also has per-pack ties by class name: Wheel (magazine guns: `setGun`), Gun Cards, Visual Rewards
  (hit colours), Distance Grab (CustomInventory ammo pickups), Score (`Role`: which gun plays as SSG / BFG),
  LaserSight (beam table, `tools/gen_<pack>.py`). A new pack needs a line in each. Run `suite.sh`: every series mod
  alone with the pack, then all together.
- Weapon-set pk3s go in `weaponsets/<Name>/` in the UBQS repo so the owner can link straight to them.

## 4. Dual wield (BD22's rule)

`Versions` puts the right copy in each hand; with one gun, `Carry` moves its loaded state between copies
(stateOnCopy). Picking up a gun you already carry gives the second. Different guns in each hand are allowed. Per-gun
on/off list in the Dual Wield options. Both guns show their own HUD ammo.

## 5. How to work fast

- Build: `bwwork/build.sh`; run: `run.sh <name> <secs> "<console script>" <pk3>` (SHOTS/RES for frames). Load order
  matters; BD22 needs `brutal22test6` + the voxel pack.
- Test every gun every build: `tools/allguns.py` (hand reload), `ejecttest.py` (casings), `actions.py` (bolts).
- Measure with a tiny probe pk3 (an EventHandler printing counts) instead of squinting at frames. Count before and
  after: "11 tracers -> 0" ends the argument.
- Look at every frame sheet before saying something works. Look at the model before importing it (axis: some
  sources are z-up; check the held axis flips).
- Work in parallel: model searches and side fixes in background agents, the main fix in the main session.
- Talk plainly, say what's happening, ask only real questions.

## 6. Open: off-hand poses (next session)

- Many off-hand ammo poses are wrong (the hand holding a magazine / shell / clip).
- The off hand needs a posed, stabilised support grip on every gun (forend, pump, vertical grip, tube), not just the
  main hand. Use the vr-hand-fitting method (Ermac's posed hands, fitted per gun, with the trigger-finger and
  bar-through-fist checks).
- Off-hand poses for riding the slide, pulling the charging handle / bolt, and working the pump.
