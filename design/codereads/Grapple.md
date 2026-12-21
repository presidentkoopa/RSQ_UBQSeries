# Grapple: code read

Read at commit `ce4990fd7327ddd8bf6c271abfaea374e68d5136` (branch `structure-lane`), 2026-12-21. Read only: nothing was built, run or changed. Files without a folder are in `Grapple/zscript/rsqgr/`.

## The short version, for the owner

**What it costs today.** Very little while the hook rests. While a claw is out, its chain is the cost: up to **480 separate objects**, made one by one as it flies and thrown away when it comes home. An earlier lane put that at about 300 objects a use and 0.1 ms a tic.

**The way to make it fast:**

1. **Keep the links, do not make new ones.** One set of links made once, hidden when the hook rests, gives the same chain with no making and no throwing away.
2. **Draw them with the engine's light picture object** instead of full actors. Visual Rewards already draws its words and numbers that way on this engine.
3. **Stop reading the air spike's hands.** You switched the spike off on 2026-12-15; both hands are still read for it every tic.

**Your calls:**

| # | Question | What you gain | What changes for you | My advice |
|---|---|---|---|---|
| 1 | Chain links from a kept set, drawn as light pictures? | No burst of new objects at each hook | The chain you approved ("chain_look2 it is. i approve"), link for link | Yes |
| 2 | Fewer links? (an earlier lane's idea: a third as many) | About two thirds of what is left | It would undo your choice of small, close links | No. Do 1 instead |
| 3 | The air spike: take its code out, or keep it for a rebuild? | About 170 lines and a little each tic | Nothing: Melee's Ground Pound does its job now | Out. It stays in the history |

## 1. What it does for the player

A claw on a chain. Hook a wall and you are thrown at it, onto ledges you nearly reach. Hook a monster and you fly in, kick off its chest and hang in slow motion long enough to pick the next one.

## 2. Features

`Grapple/README.md:9-41` has every row for the player.

| # | What | Where | Settings (default) | Your words |
|---|---|---|---|---|
| 1 | The press, with the hand's place and aim sent along | input.zs:14-104 | Hook Hand: main; no key bound | "Let me pick the hand"; "grapple hook can be fired during wheel and that is not good" |
| 2 | The claw flies and bites | core.zs:211-275, core.zs:350-480 | Range 1024 | "the claw flies, like the OG mod"; "firing a second cancels the one in play" |
| 3 | The chain and its ripple | claw.zs:139-207 | none | "chain_look2 it is. i approve" |
| 4 | Wall bite: the fling, and the lip snap | core.zs:530-760, core.zs:1100-1165 | Floor Tops Count on | "Fling, then assist at lip"; "Quick snap" |
| 5 | Monster bite: fly in and kick off | core.zs:875-1095 | none | "no more yank, no more pull monsters to me" |
| 6 | Hang, double jump, time marks, aim assist | core.zs:280-345, core.zs:566-589, core.zs:1214-1275, core.zs:1325-1404 | Aim Assist on; Double Jump Always on | |
| 7 | Air spike | core.zs:765-872 | **off in code** (core.zs:86-90) | "Bring it back" (2026-11-27), then off again (2026-12-15) |
| 8 | The claw's line: the gun's own, trims, the dot | util.zs:95-132, input.zs:107-137 | Firing Line on; dot off | "grapple does not fire forward it fires slightly off to the right?" |

## 3. Every setting

| Setting | Kind | Default | Menu row (range) | Read by | Other mods |
|---|---|---|---|---|---|
| `rsqgr_aim_assist` | nosave bool | true | Aim Assist | core.zs:227 | - |
| `rsqgr_range` | nosave float | 1024 | Range (256 to 2048) | util.zs:30 | - |
| `rsqgr_hand` | user int | 1 | Hook Hand | core.zs:175, util.zs:21 | - |
| `rsqgr_cfgver` | user int | 0 | none | core.zs:171 | - |
| `rsqgr_debug` | nosave int | 0 | Debug Log | util.zs:29 | - |
| `rsqgr_aim_dot` | user bool | false | Aim Dot | input.zs:120 | - |
| `rsqgr_aim_yaw` | user float | 0 | Aim Trim Sideways (-15 to 15) | util.zs:33 | - |
| `rsqgr_aim_pitch` | user float | 0 | Aim Trim Vertical (-15 to 15) | util.zs:34 | - |
| `rsqgr_fireline` | user bool | true | Firing Line | util.zs:110 (+1) | - |
| `rsqgr_bore` | user bool | true | Gun Bore | util.zs:100 | - |
| `rsqgr_dj_always` | nosave bool | true | Double Jump Always | core.zs:1360 | - |
| `rsqgr_ledge_tops` | nosave bool | true | Ledge: Floor Tops Count | core.zs:614 | - |

## 4. What others rely on

**`RSQGR_Service`** (service.zs:54-120): `g2.chain`, `g2.chain.best`, `g2.kicks`, `g2.lastkick`, `g2.mode`, `g2.air`, `g2.doublejump`, `g2.events`, `g2.event.tic`, `g2.last`, `g2.kicked`, `g2.spiked`, `g2.by`, `hook.dealing`, and the text `g2.event`. Asked by Score, Controls, Melee, Monsters, Visual Rewards and Gun Bonsai VR.

**Names others read:** class names that begin with `RSQGR_` (SlowMo's list of things that run at full speed), settings `rsqgr_...` (Controls, Tactical Rig).

**What it asks of others:** SlowMo (`g2.addtime`, `g2.slow`, `g2.fullspeed`), Visual Rewards (words over marked monsters), Melee (`dizzy`), Miniboss (is it guarded), Wheel (is it open), and Brutal Doom VR's muzzle handler `RSQ_Muzzle` for the gun's true line.

## 5. What runs when

| When | What | Where | Mark |
|---|---|---|---|
| Every tic, always | Both hands read and kept, for the spike only | core.zs:1174-1189 | Dead: its one reader is switched off (core.zs:818, core.zs:919) |
| Every tic, always | On the ground? jump pressed? ceiling? | core.zs:1325-1404 | Needed for the double jump |
| Every tic, claw out | Trace of one step, box search for monsters along it | core.zs:350-480 | Fine: this is the hook |
| Every tic, claw out | Up to 480 links placed, new ones made, spare ones destroyed | claw.zs:160-207 | The cost. Keep and hide |
| Every tic, dot on | A trace of the whole range and one particle | input.zs:116-135 | Off by default |
| At a press | A walk over all things of the claw's kind | core.zs:245-249 | Fine |
| At a kick's double jump | Monsters in range searched and sorted | core.zs:1214-1243 | Fine |

**What was measured:** the earlier lane's figures above (`TestRig/proftool/DECISIONS_2026-11-27.md:33`, number 10). The mod as a whole is under 0.3% of game logic time. At first start no key is bound to Fire Hook, so a player who never binds it pays only the two always-rows above.

## 6. Against the engine

**Does it right.** The claw's step is checked with one trace and one box, not with a fast missile's many small steps. The slope, sky and portal cases are handled by the engine's tracer. The ray is the engine's own firing line, so gun, laser and hook agree.

**By hand what the engine does.** Links are actors with an empty Tick (claw.zs:216-243). The engine's `VisualThinker` is made for this: a picture in the world, with no body, no states and no place in the sector lists. Visual Rewards uses it for its letters (`VisualRewards/pk3/zscript/rsqvr/words.zs:46`), and notes one thing to know: it is turned to the middle of your head, not to each eye (`VisualRewards/pk3/zscript/rsqthp/damnums/glyphs.zs:9`). For links this small that should not show; look once.

**Gray voxels:** one `AddShaded` burst at the kick (core.zs:1025-1028). Rare, but the same cause as in the other mods (`TextureLights/zscript/rstl/frames.zs:26-32`).

## 7. Faults found

1. **Hands are read each tic for a move that is switched off** (section 5).
2. **The README and the shipped defaults agree on every row checked.** The 780 in the settings file is a note on the older mod's reach, not a default.

## 8. How to rebuild it

**The shape.** *Press* (one event with everything in it, as now), *claw*, *chain*, *flight* (fling, fly-to, lip), *air* (hang, jumps, marks). The state of a player's hook in one object that exists only from the press to the landing.

| # | Step | Gain | Measured or expected | Look or play |
|---|---|---|---|---|
| 1 | **A kept set of links** (your call 1) | About 300 objects made and destroyed at each use | Counted by an earlier lane | None |
| 2 | **Links as VisualThinkers** | Most of the 0.1 ms a tic while hooked | Expected | Same picture, size and color; look once in the headset |
| 3 | **Spike code out** (your call 3) | Two hand reads a tic, about 170 lines | Counted | None |
| 4 | **The kick burst without tint** | No gray voxels after a kick | Follows from the lighting's finding | Same color |

**Risks**

- The order of a tic matters: the claw steps first, then hangs, then modes, then the air (core.zs:1279-1322). Several faults were fixed by that order; keep it.
- `keepmomentum` and SlowMo's full-speed call must come in the same tic as the shove.

**Start-up weight**

| | |
|---|---|
| Script lines | 3,491 |
| Classes | 26 |
| Pictures, sounds | 14, 2 (under 0.03 MB together) |
| Settings | 12 |

**What a rebuild must not lose:** one claw at a time; no hook while the Wheel is open; only live monsters are bitten, never gore; no lip snap without standing room; a guarded miniboss is not kicked about; swimming, flying and noclip count as landed.

## 9. Not known, and the one test

- Whether 480 VisualThinkers draw as fast as 480 sprites. **The one test:** hook the far wall of a big room with old and new chain, and read the frame time and the tic time.

## 10. Parked for 3.0 on REMA (online play)

Not for now. This mod is ready for it: the press carries the hand's place and aim, and all else is worked out from that (input.zs:47-73).
