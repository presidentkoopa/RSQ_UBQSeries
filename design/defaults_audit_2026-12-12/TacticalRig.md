# RSQ Tactical Rig: defaults audit (brand-new player, zero setup)

Sources: TacticalRig/CVARINFO.txt, MENUDEF.txt, README.md, zscript/rsqtr/rig.zs.
Menu: Options > Radiant Silvergun Options > RSQ Tactical Rig. **No preset rows** (the MENUDEF header says "no presets").
tools/rsmenu/presets.py lists Reach and Icon Size presets for it, but no PRESETS block exists and the script cannot run
(it stops on QuestSaber).

**Identity feature (must stay on):** guns hang on your body, and the grip (or Use for the main hand) holsters and draws at
each holster, with the rings to find them (`rsqtr_on`, `rsqtr_grip`, `rsqtr_use`, `rsqtr_markers` 1).

Key fact: with RSQoopaControls (and QuestZDoom's default) the main grip sends no key, so **Use (A) is the main hand's only
holster button**. Use is not eaten by the rig, so the game also sees the press.

## A. On screen / in the world all the time
- **Torso** you see when you look down: the marine's, green or blue with armour, fading as you look down (`rsqtr_vest` On,
  `rsqtr_vest_fade` On; "Torso"). Under 35 health a **red copy breathes over it** (`rsqtr_vest_low` 35). Lands as: body
  presence, good. The red breathing is a clear low-health cue. **KEEP.**
- **Stored guns** hang on the body (`rsqtr_icons` On). **Cigarettes** stand in the chest pocket (`rsqtr_cig_show`). A
  **grenade** hangs at the buckle (`rsqtr_nade_show`). A **keyring** on the belt (`rsqtr_keyring`). An **ammo pouch** with
  a light (`rsqtr_pouch_show`). These are only seen when you look down, but that adds up to a lot of body clutter.
  **KEEP** (each is a reason to look at your body). The pouch light is the one to watch.
- **Holster rings** appear only with a hand near (`rsqtr_markers` 1 "Holster Rings"), with an **ammo light** in a
  full holster's ring (`rsqtr_ammo_light` On). **KEEP.**
- **First-time tips:** "Holster Weapon" words plus a ghost hand after 2 s of holding a gun (until you holster once).
  "Holsters in the wrong place? Bring both hands to your chest." once at about 10 s. A seated note. **KEEP** (one-time, and useful).

## B. Happens to you by itself
- **Auto height measure:** stand still 2 s on the first play and the rig rescales to you (70-130 %) (`rsqtr_anchor` 1 Your Eyes).
  Unseen and good. **KEEP.**
- **Torso Follows Room** (`rsqtr_body_room` On): turn your real body and hold 45+ degrees for 1.5 s, and the torso eases
  round. Only the rig turns, not the camera. **KEEP.**
- **Cigarette slow motion:** once lit and smoked, **15 s of the world at 25 %** (`rsqtr_cig_slowmo` On, `rsqtr_cig_secs` 15,
  `rsqtr_cig_depth` 25; "Smoke Slows Time"). You move at full speed (`rsqtr_cig_move` On). Lands as: a big, earned
  power moment, but it is only reached through a deliberate ritual. **KEEP.**
- **A smoked butt** on the floor smoulders 10-30 s and **monsters go for it**. It is a hidden lure. **TEACH.**
- **Haptics:** a tick on entering a holster, pulses on holster/draw (`rsqtr_haptics` On). **KEEP.**

## C. Fires from a gesture you might do by accident
- **Use at the hip holsters a gun.** The hips sit 0.70 m under the eyes, 0.18 m out, with a 0.14 m radius (`rsqtr_r0/r1`, Press
  Delay 3 tics). That is about where a relaxed gun hand hangs. Pressing A to open a door with the arm down **holsters the
  gun** (and the door still opens). Lands as: "my gun keeps vanishing". **TEACH** (Use is the main hand's only holster
  input under RSQoopaControls, so it cannot simply go off). If playtests confirm it, SOFTEN `rsqtr_r0_u`/`rsqtr_r1_u`
  to -0.62 or `rsqtr_dwell` to 6.
- **Use at the chest pocket draws a cigarette** (`rsqtr_cig` On, 30 cm under the eyes beside the breastbone). After that, **Use
  belongs to the cigarette**: it opens no door and holsters nothing. A Use press with the cigarette anywhere but the lips **flicks it away, used up**.
  With only 3, and no refill (`rsqtr_cig_count` 3, `rsqtr_cig_refill` Off), a beginner can waste them all at doors.
  Lands as: confusing and punishing. **TEACH**, and SOFTEN: make an unlit cigarette return to the pocket on that Use
  instead of being used up (code). The owner wants them precious, so keep the count.
- **Recenter by Hands** (`rsqtr_recenter_hands` On): both hands at the chest for 0.4 s turns the torso. Harmless. **KEEP.**
- **Throw Guns** (`rsqtr_throw` **Off**): correctly off. **KEEP OFF.**
- **Grenade spot** (`rsqtr_grenades` On): grip or Use at the buckle puts the grenade in the main hand. **TEACH.**

## D. VR comfort risks
- No camera moves, tints or vignettes. Only the rig turns, never the view.
- The cigarette's 15 s at 25 % is the longest time-scaling in my six mods. It is deliberate and the player keeps full
  speed, so the risk is low.
- The red low-health glow is on the body model, not on the screen. **KEEP.**

## E. Difficulty / numbers
- Nothing changes damage or health. Keep Between Levels On is generous. **KEEP.**
- Holster Reach 1.0 (`rsqtr_reach`). **KEEP**, but read it together with the Use-at-hip risk above.
