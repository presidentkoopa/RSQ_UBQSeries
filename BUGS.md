# Code read, 2026-12-12

A full code read of the series: every mod and the weapon sets, each read by its own reviewer, each finding
re-checked by a fixer against the code before it was changed, every diff read before it was committed. One commit
per mod on branch `bugfix/code-read`. The full reviews (file:line, quoted code, scenario, confidence) are kept in
[design/code_read_2026-12-12/](design/code_read_2026-12-12/).

**Tested how:** the stairs throw on the Linux QuestZDoom 17.3 rig (reproduced, then fixed, then the throw rig's swing
table re-run). Then ONE batched load: Doom 2 + Brutal Doom 22 test6 + every series pk3 (Gun Bonsai VR and the colour
tiers left out: no Gun Bonsai base here; the tiers are art), god mode, a scripted session (fight, fire, swing, weapon
switches, save, load, two map changes): everything compiles, no script error, no VM abort. The same session on plain
Doom 2 with GNRC Reloaded and with WoS Reloaded (each packed from its shipped tree) and the series: clean too. Vanilla+
is not compiled (its build needs its inputs checked out). **Nothing here has been played in a headset.** Rig only, not
headset-confirmed.

## What was wrong, in kinds

Most bugs fell into six patterns, worth knowing for future work (and for UZDXREMA):

1. **`level.maptime` stamps on things that travel.** A stamp kept on an inventory item, a weapon or a static
   handler is compared against the NEXT map's clock, which starts at 0: a feature goes dead (or stays on) for as long
   as the last map lasted. Melee's fists, the Saber's Force, Miniboss's comeback, Monsters' Yellow burn, the WoS and
   Vanilla+ saws, the Coach Gun. Fix: countdowns, or reset on `Travelled()` / `WorldLoaded`.
2. **Reading the raw hand field in play code.** `AttackPos`/`OffhandPos` are written only when a frame renders and
   are anchored to the frame's interpolated eye. Read against this tic's body they move by themselves on stairs,
   lifts, while walking or turning: the ShieldSaw (and every thrower) threw on stairs; Distance Grab clubbed with a
   held barrel on a step; the flashlight trailed. Fix: HandSync (tools/handsync), now in 15 mods.
3. **Work every tic that only needed doing sometimes:** ShieldSaw's rev search, Monsters' retier walk, SlowMo's
   Gather, Visual Rewards' HP bars, Glow In The Dark's liquids, Grenade's Ceiling Fit, Graveyard's lights.
4. **Friendly fire:** area hits that skipped the mod's own foe check (Melee, Distance Grab, ShieldSaw, Saber,
   Tactical Rig, Whip).
5. **Things left behind** when the function that ticked them stopped (Melee's caught missile, the Saber's
   lightning, the Wheel's card, Gun Cards' watch card after a load).
6. **Map actors respawned without their TID/special** (Melee's barrels; now copied).

## Per mod

| Mod | Found | Fixed | Worst one |
|---|---|---|---|
| ONE STANDARD THROW (9 copies) | 1 | 1 | thrown by itself on stairs (rig-confirmed, then rig-fixed) |
| Distance Grab | 7 | 7 | a held barrel clubbed for hundreds on a stair step |
| Melee | 7 + 1 | 8 | a fist dead on the next map; shield/swat missed Optimization's rounds |
| ShieldSaw | 6 + 1 | 7 | rev search every tic (lag); blocks missed Optimization's rounds |
| Saber | 7 | 6 + 1 partial | Push/Pull/Grip/lock-on dead after a map change |
| Tactical Rig | 6 + height | 6 + options | the rig hung from the pawn's fixed 1.45 m eye: 17-30 cm low |
| Flash and Flare | 6 | 5 (1 engine) | the beam trailed the hand a tic, and its lead switched off when you moved fast |
| Grenade | 7 | 7 | Ceiling Fit every tic over up to ~1,100 actors |
| Score | 6 | 6 | crits could stun-lock any boss |
| SlowMo | 5 | 5 | Gather went quadratic in long slow motions |
| Wheel | 8 | 8 | melee and akimbo kills credited wrong |
| Gun Cards | 6 | 6 | the watch card frozen on the wrist after a load |
| Miniboss | 6 | 6 | the comeback boost carried into the next map |
| Visual Rewards | 5 | 5 | kill bits floated to the ceiling and were lost |
| Gun Bonsai VR | 7 | 7 | frozen monsters stayed standing after death |
| Laser Sight | 5 | 4 | grenade arc cost (see open items for the 5th) |
| Controls | 2 | 2 | switching to RSQoopaControls could overwrite your own buttons for good |
| Grapple | 5 | 4 + 1 partial | a pull ending early left you flying at 65-170 units a tic |
| Whip | 3 | 2 | the Wide Swing hit friendlies |
| Graveyard | 4 | 4 | risers in the void |
| Glow In The Dark | 4 | 4 | remote-door switches painted as doors |
| Monsters | 6 | 6 | the World Tier change froze the game; Yellow burn across maps |
| Optimization | 5 | 4 + 1 half | Gore Takeover Off turned off every other row |
| GNRC Reloaded | 6 | 6 | a hand reload destroyed the rounds that didn't fit back |
| WoS Reloaded | 7 + 1 | 8 | the Rotary Cannon spun by itself and blocked reloads |
| Vanilla+ | 6 | 6 | the saw cut by itself after a map change |
| Brutal Wolf VR | 6 | 0 | its source is in RS_BrutalWolf, not here: see open items |

## Open (not fixed, on purpose or out of reach)

- **RSQ Monsters + Optimization: tier rules on monster rounds.** Optimization now hands its round's shot mark to
  Brutal Doom's bullet, but Monsters still applies Blue speed / Purple and FireBlu twins only at the hand-back, 448
  units out. Monsters must treat an `RSQGO_Round` as a shot at spawn, skip its zero damage test, and twin rounds
  by their bullet class (needs a small Gore service, or a fallback). Cross-mod; left for a decision.
- **Laser Sight and HandSync: deliberately not changed.** The engine fires your bullets from the raw hand field,
  and the laser lands where the shot lands; reading it through HandSync would move the dot off the bullet's line.
- **Flash and Flare:** the light pool on the wall steps 35 times a second (QZD moves a light once a tic, unblended:
  an engine fix). The light's real radius is twice its intensity (896-1792 units, not the 448-896 budgeted): kept,
  because that reach is the look; `(range + 1) / 2` in torch.zs is the switch if big rooms need the frames.
- **Saber:** a smooth turn while the head turns against it can still add blade speed (ZScript can't see the stick's
  turn). In a hub, a monster held by the Grip when you leave stays without gravity.
- **Whip:** the Wide Swing can stun-lock a Cyberdemon (pain every 8 tics, no boss check): the README promises
  every monster flinches. Your call.
- **Grapple:** with falling damage on, the downward fling can hurt (it is jp_grapple's own thrust, number for number).
- **Distance Grab:** a grip let go while the console (not a menu) is open is still missed.
- **Gun Cards:** the card's turn and tilt reads still use the raw hand (only the visibility tests were in scope).
- **Wheel:** a melee hit with no button (a motion swing) still has no stamp, so a recent shot can take the kill.
- **BD22 VR Reloaded (its own repo):** run `tools/core/stamp.py` with it beside this repo to give its throw copy the
  stairs fix; its `rsq/fists.zs` needs GNRC's two-handed-swing fix.
- **Brutal Wolf VR (RS_BrutalWolf repo):** True Bullets self-hit fix missing (a gun pointed down hits you, on by
  default); door positions reset by a save load; melee without HandSync; stale maptime mutes; a double tracer; ~100
  class lookups per player every 5 tics. Report: design/code_read_2026-12-12/BrutalWolf_VR.md.
- **Weapon set pk3s:** GNRC_Reloaded_0.9.4.pk3 and WoS_Reloaded_1.0.2.pk3 are new, packed from their fixed trees (PACK_FILES.txt, .md3 in LZMA as the builds do), beside the old ones in pk3/ (nothing replaced); both rig-loaded clean with the series. Vanilla+ is not rebuilt (its build needs its inputs checked out). **RSQ Gun Bonsai VR's pk3 is not rebuilt either:** its fixes are in source, but it could not be compiled here without the Gun Bonsai base.
  The series' own pk3s are rebuilt in `pk3/`.

## What to check in the headset first

1. **Stairs:** ShieldSaw, saber, grenade, flare in hand, walk up and down stairs: nothing leaves your hand. Real
   throws feel the same.
2. **Tactical Rig height:** holsters at your shoulders and hips on a default install. Rig Height and Rig Length on
   the main page. A config with hand-placed holsters keeps its old layout (console note).
3. **Map changes:** punch, Force Push/Pull/Grip, a REVENGE: exit and do it again at once on the next map.
4. **Flashlight:** sweep while walking, strafing, on a Grapple pull: the cone stays on the hand.
5. **ShieldSaw:** rev and grind in a crowd (lag); block imp fireballs while strafing; glance left and right with the
   shield against a monster (no bash); with RSQ Optimization on, block a zombieman's bullets with the shield.
6. **Performance:** a big Brutal Doom fight with Monsters, Miniboss, Visual Rewards, Glow In The Dark and Graveyard.
7. **Controls:** My Own -> RSQoopaControls -> My Own brings your buttons back.
8. **Grapple:** the chain looks as approved; shoot the pulled monster dead mid-pull: you land, you don't sail.
