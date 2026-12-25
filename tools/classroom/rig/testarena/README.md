# SQUAD TACTICS played by itself, on Windows, hidden (test only, never ships)

The owner cleared scripted headless runs on his PC for this lane, 2026-12-25. Nothing is seen or heard: the engine runs on a desktop of its own, `+vr_mode 0`, no sound.

- `zscript.txt` is the driver: it WALKS you to the hologram and onto the platforms, orders Rip by his own `Order()`, and logs `DRIVE ...`, `DRIVE PASS`, `DRIVE FAIL`, `DRIVE END`.
- Start it with a copy of `tools/qzd_hidden_run.ps1` whose stop pattern also has `DRIVE t\d+ END` (so the run ends by itself), on a COPY of his `qzdoom-17-3-Windows-64bit` folder with `doom2.wad` in it: his saves and settings are not touched.
- Load order: VisualRewards, GlowInTheDark_FIELD_EXPERIMENTAL, Score, DistanceGrab, Grenade, Grapple, SlowMo, a weapon set, Saber, Wheel, FnF, Miniboss, Controls, Companion, Whip, Gadgets, GunBonsaiVR, this pack zipped.
- CHECK FIRST (the owner, 2026-12-25: "learn to check for what you need first please"): that every pack, the engine and doom2.wad are there, before the run and not from its log. The weapon set in his WEAPONTEST is replaced by the forge lane during the day: take the newest by name, never a version number.
- Settings, each as `+name value`: `rsqta_from` 0 the lesson, 1 the skip button's way; `rsqta_step` the first step played; `rsqta_kinds` which floors (a bit each); `rsqta_film` 1 seen from above. Also `rsqct_layout_asked 490588885`, `rsqct_train_asked 1`, `rsqct_hud_asked 1`, `rsqct_offer_gen 2`, `rsqct_training_debug 1`, `rsqco_debug 1`.
- `i_timescale 4` as a console command in the level runs it four times as fast. On the command line it does nothing. `level.MakeScreenShot()` wrote no file here; the console's `screenshot` does.

WHAT COST A RUN: the player must LOOK at the monsters. With his back to them the squad goes nowhere (`bnBehind`), and steps 312 and 313 pass by their clock.
It cannot say anything of a headset, or of how it feels.
