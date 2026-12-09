# Handoff, session 2026-12-08

Three player-facing fixes went out for the release, plus credits and the MotoCross README.

## Shipped (RSQ_UBQSeries main)

| Commit | What | Proof |
|---|---|---|
| `62e9b0972` | **Champions here and there.** RSQ_Miniboss shipped Mikk's stock champion settings (skill-based roll: 28% of monsters on Normal up to 100% on Black Metal, all awake), and LegenDoom mode could not turn on with the built-in LegenDoom Lite (no LEGNDLIB lump). Now: the Lite counts as LegenDoom, defaults are LegenDoom Champions on, Dormant on, Override Chance 0; a one-time `rsqmb_champ_defs_v` moves saved inis over; the LDoom delayer waits 3 s for the Lite's pick. Score and VisualRewards accept the Lite in their dormant tests. | Rig, owner's load order, Maps of Chaos MAP01, old values forced: 152 monsters, 2 champions, both Lite legendaries. |
| `21da0dff3` | **Landed gore twitched and bounced in place** (Gore Takeover on). QZD clears every actor's `Prev` each tic with an all-statnum iterator that starts at statnum 32 (`dthinker.cpp` FThinkerIterator), so actors Takeover parks in statnum 26 kept a stale `Prev` and were drawn sliding between it and their real spot every frame. Fix: `ClearInterpolation()` at every park site (`chunks.zs`, `residue.zs`, `fx.zs`) and `RSQGO_Manager.SweepParked` while any SectorEffect moves. | Rig: stale parked pieces 81 of 148 (up to 15.4 units) before, 0 of 135 after; settled-gore shimmer 2,653 to 5,425 changed pixels a frame before, 41 to 120 after, Takeover off 48 to 96. |
| `48954b933`, `31d12f21c`; BD22 VR Reloaded `e79d8c2` | **ShieldSaw flew out on snap turn.** ONE STANDARD THROW measured the hand against the body's yaw of the tic it was read, while the pose could predate the turn: a 45 degree snap read about 13 m/s. `SNAP_DEG` 10 / `SNAP_HOLD` 2 in `tools/core/throw_template.zs`, stamped everywhere; pk3s updated in place (ShieldSaw, Grenade, Saber, DistanceGrab, Melee, TacticalRig, WoS 1.0.1, GNRC 0.9.3, BD22 VR Reloaded 3.0.5.3). | Code read only (owner's call). **Not yet felt in the headset.** |

## Later the same morning

- **ShieldSaw threw itself in a grapple pull** (owner). Same family as the snap turn: QZD writes the hand from the eye as drawn (`gl_openvr.cpp` GetHandTransform, `r_viewpoint.CenterEyePos`, interpolated by the tic fraction) while the sampler takes the body at the tic. Fix: TRAVEL IS NOT A THROW in `tools/core/throw_template.zs` (a deadband along the body's travel, 0.6 of a tic's travel, 1.0 for a late pose), stamped everywhere. Compile-checked on QZD 17.3 (the six series throw pk3s with BD22 + VR Reloaded; WoS and GNRC each with BD22). **Not yet felt in the headset.**

- **Rank: up faster, down slower** (owner: "ten maps of fighting never made it past rank 3; set to 72, down to 0 in a few minutes"). Heavy damage was -2 every 3 s against +8 for a whole perfect map. Now (Miniboss `rank.zs` UP FASTER, DOWN SLOWER): kills 16 a map, calm 4, clean Boss win 4, Boss won +6 / lost -3, a Score life (a Score milestone) +6 / lost -3, heavy damage -0.5 at most once every 10 s, DOWN -1.5 (REVIVE gives it back), dying -3. `RankDefaults` moves an ini still on the old 8 / 4 life values once. Every hook checked wired (kills, deaths, damage, DOWN / REVIVE / REVENGE via SlowMo's RSQDownJoin, Score's rank.life, Boss win / loss); nothing else writes the World Tier. Compile and switch-over checked on QZD 17.3; not played. Idea, not built: Gun Bonsai level-ups raising Rank (needs a play-side hook in RSQ_GunBonsaiVR).

## Still open

- **Headset check of both throw fixes** (snap turn, grapple travel; the ShieldSaw flick most of all; also that a throw made while running or grappling forward still leaves the hand).
- **Credits:** the CHP author is credited as Everlasting Maya (the thread's name today); `Monsters/CREDITS.txt` and the owner's series text say Dewzanity. Confirm and make them one name. The XMVE 1.3.1 credit is ProfessorExistential (ModDB page, owner's screenshot).
- The owner's `rc_` folder names BD22 VR Reloaded `1.2_BD22_VR-Reloaded_3.0.5.3.pk3`; the repo's is `03_...`.

## Rig traps found today (read before testing Takeover or the full series)

1. **RSQ Controls' first-run menu pauses the game forever** on a fresh ini. Pass `+rsqct_layout_asked 1129514440` (or seed it in the ini) on every full-series run.
2. **`+rsqgo_on 0` does not turn Takeover off on a fresh engine copy:** `RSQGO_Manager.OnRegister` sees `rsqgo_cfgver` 0 and sets `rsqgo_on` true after the command line. Seed `rsqgo_cfgver=1` and `rsqgo_on=false` in `[Doom.ConfigOnlyVariables.Mod]` instead.
3. **Takeover's cvars are saved to the engine copy's ini.** A bisect switch passed once stays on for every later run in that copy. Use a fresh copy of `tools/rig/bin` per run.
4. **`ThinkerIterator.Create('Actor')` never visits statnum 26 or 27** (the same engine walk as the bug above). To see parked actors, iterate statnum 26 explicitly.
5. **Maps of Chaos spawns its own monsters even with `-nomonsters`.** For still-camera measurements use plain MAP01, or remove them in the probe.
6. The REMA flat rig's window stays 1024x576 whatever `RES` says.

## MotoCross README (UZDXREMA `motocross`)

`ac8d5b77` gallery (four rig shots, the gantry pyro, the crowd's cast); `8de69792` the hero: `docs/readme/motox/hero.gif`, three frames of BRICK over the skull gate from a low infield camera (shot from a throwaway copy with the HUD off; nothing in `games/motox` changed).

## Rank: map cap removed in code (later 2026-12-08)

Owner: "per level cap still in effect. plz remove map limit like i asked." Turning the Rank Ceiling default off was not
enough, so the cap is gone from the code: `rank.zs` `CeilOn()` now returns false, so the play clamp, the map window, the
new-map lift to a floor and the Boss-step window never run. `rankshow.zs` never shows MAX or "TOP FOR THIS MAP". The
"Rank Ceiling" menu row is removed; the cvar stays in CVARINFO so old inis still load. Code only, no rig run (owner's
standing order); written, not verified.

## Rank: map limit back, with an on/off (later 2026-12-08)

Owner: "bring back map limit ... raise it to 8 ... toggle on off ... we are ranking up like 9 ranks in the first map now".
Rank Ceiling is back and on by default, with its menu row. The first map's ceiling is Green (CEIL_START 3, was Common), rising
evenly to Red (10) on the second-to-last map; play moves Rank in 8 colours under the ceiling (CEIL_WINDOW 8, was 3).
RankDefaults step 3 turns the ceiling on once for inis the no-cap build turned off; after that the menu setting stays.
"8" was read as the window (owner said "just pick something"). Code only, no rig run; written, not verified.

## Tactical Rig: torso on, holster tip as words (later 2026-12-08)

Owner: "tacrig: body ON by default ... Either disable the new game phantom hand showing how to holster weapon, or put
message on screen showing "Holster Weapon" until player does no or x time passes."
- Torso (rsqtr_vest) was already on by default; settings version 11 (rig.zs MigratePlaces) turns it on once for inis that
  saved it off.
- The holster tip (ghost.zs Tick) no longer moves the ghost hand: "Holster Weapon" is printed on screen every second while
  the tip would have shown, with the target ring lit, until a gun is holstered by hand or 20 s of showing, which sets
  rsqtr_tip_holster for good. How To Play's Show Me still uses the hand.
Code only, no rig run; written, not verified.
- Follow-up (owner: "keep system, restore hand for those 2 seconds"): the ghost hand plays for the tip's first 2 s (HAND_TICS 70) alongside the words.
