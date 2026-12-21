# Robot off hand

The rig's robot reloads a gun by hand with the off hand, the way a player does: it moves the off controller to the pouch,
pulls the trigger to take a magazine or a round, turns the magazine until it lines up with the gun's mag rail, steers it to
the mag mouth and pushes it home, or carries each round to the open port until the gun is full.

It knows nothing about a gun's numbers ahead of time. It reads the gun's own measured rig points (rMagRail, rMagTop,
rHeldTop, rHeldAxis, PortNow) and its own hand through the gun's HandPt and HandDir, learns how a 1 cm move of the
controller moves the held item (three nudges), then steers with that.

Works on any set built on the shared gun code (`<P>_Gun` in `src/zscript/<p>/gun.zs`): Golden Souls (RSQGS),
Blood (RSQBL), Bloom (RSQBM).

## Files

- `robot.zs.in`: the robot, an event handler; `__P__` is the set's class prefix.
- `make_robot.py <PREFIX> <out.pk3>`: builds the test pk3. It declares the `qzt_` controller hooks; the rig reads them
  only when a loaded pack declares them.
- `run_robot.py <name> <PREFIX> <set>/tools/lib <pk3>... [--class <player class>] [--only cls,cls]`: one launch. Every
  gun that reloads by hand (direct-feed guns are skipped), right-handed then left-handed: give, empty, press Reload, robot
  reloads, close the action, one shot. Prints PASS or FAIL per gun and exits non-zero on any FAIL.

Never load RSQ Controls in these runs: its first-start questions pause the game.

## Results, 2026-12-16 (rsr_reload 1, rsr_pouch 0, god mode, RSQ Grenade loaded)

Every gun empty to full by hand in both hands, then one shot taken from what was loaded:
Golden Souls Revolver 6, Over and Under 2, AK47 30, Auto Shotgun 8; Blood Sawed Off 2, Tommy Gun 50; Bloom (Caleb)
Sawed Off 2, Tommy Gun 50, Colt 7; Bloom (Marine) Pistol 15, Super Shotgun 2, Chaingun 100, Plasma Rifle 50.
Logs: robot_gs, robot_bl, robot_bm_caleb, robot_bm_marine.

A magazine gun seated on an empty chamber (Auto Slide Release off, the series standard) is then racked: the hand goes to the
charging handle, slide or bolt (rBoltGrab), takes it, pulls it back its full travel and lets go; the gun must chamber.
2026-12-17: Golden Souls AK47 and Auto Shotgun, Blood and Bloom Tommy Guns, Bloom Colt, Pistol, Chaingun and Plasma Rifle:
all rack, chamber and fire, both hands (robot_gs_rack, robot_bl_rack, robot_bm_rack, robot_bm_rack_c).

`netevent rbto` prints both hands' guns (loaded, mag, chambered) for dual-wield checks.

2026-12-21: the turn search covers every direction (12 x 12 turns, 30 degrees apart; it was 7 x 7 from pitch -60 and yaw
-90). Bloom 0.2's Chaingun and Plasma Rifle take their magazine from the top, downward (rail (0, 0, -1)), which the old
search never reached (best 0.12 along the rail, so the magazine never went in). A gun loaded one round at a time with
many rounds (Bloom 0.2's 7-rocket drum, about 170 tics a rocket) needs `--window 1600`. Bloom 0.2 (Marine), both hands:
Shotgun 8, Chaingun 100, Rocket Launcher 7, Plasma Rifle 50 (robot_bm02_m4); Blood 0.2, both hands: Sawed Off 2, Tommy
Gun 50, Flare Gun 1, Incinerator 50, Tesla Cannon 100 (bl02).
