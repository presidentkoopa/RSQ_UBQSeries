# RSQ Melee: defaults audit (brand-new player, zero setup)

Sources: Melee/CVARINFO.txt, Melee/MENUDEF.txt, Melee/README.md, zscript/rsqml/{gloves,shove,twohand,core}.zs.
Menu: Options > Radiant Silvergun Options > RSQ Melee. **No preset rows**: the MENUDEF has no PRESETS block, and
tools/rsmenu/presets.py has no Melee entry. (presets.py is stale anyway: `--print` stops on QuestSaber's
`ubqs_glow_quality is not in CVARINFO`, and its DistanceGrab entry names `rsqdg_throw_scale`, which does not exist.)

**Identity feature (must stay on):** the fist punch reader. Swing a fist and it lands a jab, hook or uppercut with the
Arcade impact (`rsqml_bdfists` On + `rsqml_impact` 1 Arcade).

Note: a "fist" includes an **empty hand** (README line 10). So an empty off hand is a live punching hand from the first second.

## A. On screen / in the world all the time
- Nothing stays on screen. Everything Melee draws is a short burst after a hit (below).
- **Impact words** POW!/BAM!/WHAM!/SMASH!/COUNTER!/FATALITY! over a monster (`rsqml_impact_words` On, `rsqml_impact` 1 Arcade;
  needs RSQ VisualRewards; at most one every 14 tics). Labels: "Impact Words" (Test page), "Impact Style" (front page).
  Lands as: loud, readable, very arcade. **KEEP.**
- **"F.E.A.R. Effect"** text low in the view for 1.5 s after a shotgun kill in the shove's slow motion (`rsqml_fear_mist` On,
  "Blood Mist"). Lands as: a surprise caption with no context. **TEACH.**
- Doc drift: the README (rows "Hold that hand's trigger...", Limits) still says a **green ring and a buzz** mark the
  painted barrel target. The code removed both on 2026-11-28 (gloves.zs:262). Nothing is drawn. Fix the README, not the default.

## B. Happens to you by itself
- **Shove slow motion:** every landed gun-butt shove asks RSQ SlowMo for **1000 ms at 35 % speed**
  (`rsqml_shove_slowmo` On, `rsqml_shove_slowmo_ms` 1000; "Shove Slow Mo", "Slow Mo Length"). SlowMo counts it as a
  deliberate start, so no cooldown ever applies. With SlowMo's "Slow Me Too" on (its default), your stick movement slows as well.
  Lands as: a cool bullet-time beat, but it comes on every close-range shove, so in a melee brawl it pulses again and again.
  **KEEP** (it is the F.E.A.R. window) **+ TEACH**. If it reads as noisy in play, SOFTEN to 700 ms.
- **Barrel slow motion:** a launched barrel slows the world until it goes off, 3 s at most (`rsqml_barrel_slowmo` On,
  "Barrel Slow Mo"). Lands as: a rare, earned spectacle. **KEEP.**
- **Hit-stop:** a hard blow holds the *monster* for 4-5 tics. The view is not touched (`rsqml_hitstop` On). **KEEP.**
- **Headlock combo:** the third blow on a held monster throws it as a bowling ball (`rsqml_headlock_combo` On). **KEEP.**
- **Sounds you did not mean** (see C): a whoosh on every fist swing out at 2.0 m/s or more, hit or miss
  (gloves.zs:713). A strong swing sound on every 3.0 m/s gun-hand swing, even with nothing in reach (shove.zs:350, played
  before the reach check).
- **Haptics:** hit buzzes, done through A_QuakeEx QF_WAVE on the controller. Not a camera shake. **KEEP.**

## C. Fires from a gesture you might do by accident
- **Empty or fist hand punches/whooshes** at 2.0 m/s (`rsqml_punch_min_speed` 2.0, "Min Speed"). An empty off hand
  reaching fast for a shoulder holster, waving, or swinging to throw can whoosh. Lands as: stray swoosh sounds with no reason
  the player can see. **SOFTEN**: 2.5 m/s. Better: play the whoosh only when a body is within arm's reach (a code change).
- **Gun Butt Shove** (`rsqml_shove` On, `rsqml_shove_mps` 3.0; "Gun Butt Shove"): any 3.0 m/s move of the gun hand that is
  not back toward you or down. A fast aim flick or a quick turn of the arm plays the swing sound, and near a monster it
  pushes the monster away and starts the 1 s slow-mo. Lands as: "why did time just slow?" **TEACH.** Also stop the
  swing sound when nothing is in the 60-unit envelope (code), so a whiffed flick is silent.
- **Butt Strike / Pistol Whip** (`rsqml_butt` 1, `rsqml_pistol_whip` On; BD22 VR Reloaded only, Test page): the same kind
  of trigger on BD22 guns. Only acts on contact. **KEEP.**
- **Palm Swat / Swat Bullets** (`rsqml_swat`, `rsqml_bullets` On): a fist through a missile or a bullet line cancels it.
  It only ever helps the player. **KEEP + TEACH** (it feels great once you know it).
- **Headlock** (`rsqml_headlock` On, reach 0.30 m): the off grip near a monster grabs it. The off grip is also Distance
  Grab's and the Rig's, and that hand-off is already arbitrated. **TEACH.**
- **Melee Opens Switches** (`rsqml_punch_use` On): a punch or shove into a switch or door line works it. It could flip a
  switch by accident, but that is harmless and arcade. **KEEP.**
- **Barrel Launch** (`rsqml_barrel_launch` On): an uppercut or a shove into a barrel sends it at the painted monster.
  The barrel is the player's, and so is its blast. **KEEP** (barrel fun is core arcade).

## D. VR comfort risks
- Shove slow-mo + SlowMo's Slow Me Too slows your locomotion for about 1.3 s of real time on every landed shove (see B).
  It is the only automatic time-scaling in Melee. Mild: head and hands are never slowed.
- Ground Pound (`rsqml_groundpound` **Off**) shakes the **camera** (twohand.zs:171, A_QuakeEx 1,1,2 for 8 tics). Fine
  while it is off, but it turns on when it is learned under Gun Bonsai VR. **SOFTEN** when it is enabled: drop the
  A_QuakeEx and keep the floor ring and the haptics.
- No screen tints, flashes on the view, vignettes or forced moves at the defaults. The Guard flash (Guard is Off) is a
  world sprite in front of the face. Watch it if Guard is turned on.

## E. Difficulty / numbers
- Punch 10 damage at 2 m/s rising to 20 at 7 m/s (`rsqml_punch_damage` 10), x5 with Berserk. That is Brutal Doom's punch.
  **KEEP.**
- Headlock: 3 s hold, mass up to 400 (`rsqml_headlock_secs` 3, `rsqml_headlock_mass` 400). Generous. **KEEP.**
- The shove does no damage. It is crowd control. **KEEP.**
- The off-by-default moves (Guard, Hadouken, Wall Splat, Heavy Hands, Ground Pound, Clear Out, Human Shield) are right for
  a first-time player. They are Gun Bonsai unlocks. **KEEP OFF.**
