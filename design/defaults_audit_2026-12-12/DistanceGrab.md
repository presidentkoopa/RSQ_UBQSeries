# RSQ Distance Grab: defaults audit (brand-new player, zero setup)

Sources: DistanceGrab/CVARINFO.txt, MENUDEF.txt, README.md, zscript/rsqdg/door.zs.
Menu: Options > Radiant Silvergun Options > RSQ Distance Grab. **No preset rows in the MENUDEF** (its header says "No presets").
tools/rsmenu/presets.py still lists five DistanceGrab presets (Reach/Aim/Gesture/Pull/Throw), and one of them names
`rsqdg_throw_scale`, which is not in CVARINFO. The script would stop there, so they can never be written.

**Identity feature (must stay on):** palm out, flick the wrist, and the thing flies to your hand. The pickup is used as
it lands (`rsqdg_on` On, `rsqdg_catch_takes` On).

## A. On screen / in the world all the time
- **Beam + dot + faint cone** from any palm turned out, even with no target (`rsqdg_beam`, `rsqdg_dot`, `rsqdg_cone`,
  `rsqdg_laser_idle` all On; `rsqdg_cone_a` 0.45; "Beam" on the front page, the rest on the Test page). Only while the
  palm is out (a quarter roll, not pointing 30 degrees or more below level), so it is not truly "always". Lands as: clear
  and teachable. A one-handed sideways pistol grip lights it. With RSQ LaserSight, both lasers show on one hand
  (`rsqdg_ls_yield` Off). **KEEP + TEACH.**
- **Target glow:** a locked thing glows green and breathes (24-tic cycle, slow on purpose) (`rsqdg_glow` On). **KEEP.**
- **Catch flash:** a green bloom at the palm on a catch (`rsqdg_catch_flash` On). It is small and in the world. **KEEP.**
- **Words:** AMMO FULL / HEALTH FULL / ARMOR FULL when a caught thing cannot be used. **KEEP.**

## B. Happens to you by itself
- **Heavy Slows You** (`rsqdg_burden` On, `rsqdg_burden_kg` 120): carrying a 60 kg barrel leaves you at two thirds of your speed.
  Lands as: "my stick feels broken" until you notice the barrel. **SOFTEN**: Half Speed Mass 240 (barrel at about 80 %).
- **Body Shield** (`rsqdg_body_shield` On, "Body Shield"): a carried barrel stops a fireball, then **goes off in your
  hand** (128 blast at point blank). Lands as: a sudden death from a barrel you were "just carrying". **SOFTEN**: keep the
  shield, but make a barrel hit in the hand harmless to the holder (code), or turn it **OFF BY DEFAULT** until then.
- **Haptics:** a tick on lock, a low hum while locked (`rsqdg_rumble_lock` 0.15), a rumble that builds through the pull,
  a held-back rumble (`rsqdg_haptics`, `rsqdg_rumble` On). The hum runs the whole time something is locked.
  **KEEP** (the hum is quiet).
- **Sounds:** a whoosh on a throw, thuds on a catch or a landing (`rsqdg_sounds` On). **KEEP.**
- **Barrel Lock On** (`rsqdg_lockon` On): with a barrel in hand, or standing within 64 units of one, a free palm turned at
  a monster locks it, and it glows green. Lands as: an unexplained green monster. **TEACH.**

## C. Fires from a gesture you might do by accident
- **Palm out + wrist flick pulls** (`rsqdg_flick_deg` 5 deg/tic, `rsqdg_palm_tol` 30, `rsqdg_palm_pitch` -30,
  `rsqdg_lock_dwell` 0; Test page). A palm-out hand that tips up sharply pulls whatever it locked at once. Lands as: things fly at
  you now and then, which is mostly a happy accident (pickups are used). **KEEP + TEACH.**
- **Palm Flips Switches** (`rsqdg_palm_switch` On): a palm turned out within 7 units of a switch uses it. A lift switch or
  a trap switch could fire by accident. **TEACH.**
- **Doors take hold** by grip, Use, or a palm turned out against the door (`rsqdg_door`, `_grip`, `_use`, `_palm` On; "Lift Doors"): with the hand
  within about 20 cm of a door face, **pressing Use holds the door, and below 40 % open it drops shut on release**. A new player
  who walks up and presses A with a hand resting on the door can see it not open. Lands as: "doors are broken".
  **SOFTEN**: Use Takes Door Off (`rsqdg_door_use` 0), so Use always opens doors the Doom way. Grip and palm still lift them.
- **Swing Hits** (`rsqdg_swing` On, 3 m/s): a carried thing swung into a monster hits it. **KEEP.**
- **Throw on a fast palm roll-back / grip release** (2.2 m/s): the series' one throw. A carry put down while walking briskly
  can be thrown. **KEEP.**

## D. VR comfort risks
- Heavy Slows You changes your locomotion speed without any prompt (see B). Mild.
- The cone "surrounds your view" (CVARINFO's own note) at alpha 0.45 when the palm points forward. Check it in the headset.
  If it fogs the view, SOFTEN `rsqdg_cone_a` to 0.25.
- No camera moves, tints or flashes on the view.

## E. Difficulty / numbers
- Reach 512 units (~15 m), aim 12 degrees (`rsqdg_reach`, `rsqdg_spread`). Generous. **KEEP.**
- Thrown damage is weight x speed (15 J per point, `rsqdg_throw_j`). A barrel at 5 m/s does about 50. Arcade-strong. **KEEP.**
- Corpses Off (`rsqdg_corpses`, the owner's call). Hit-stop Off. **KEEP.**
