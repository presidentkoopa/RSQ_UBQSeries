# F1, core only (owner 2026-12-12 15:32: "Ensure our f1 menu isn't full of bullshit. Right? Core shit only.")

The source of How To Play's HANDS and ARCADE tabs (tools/howtoplay/gen_howtoplay.py reads the table below; never edit
Controls/zscript/rsqct/howto_data.zs by hand). The page is now five tabs, the concept's "F1 rebuilt"
(design/TRAINING_CONCEPT.md): **CONTROLS** (your controllers, RSQoopaControls' two panels), **BODY** (the places on your
body, from the Where column), **HANDS** (what you do with your hands), **ARCADE** (the game around it), **TRAINING** (the
room, where every one of these is shown and then yours). Everything else (edge cases, NEEDS, defaults, timings) stays in
each mod's README and its own options page.

Rules (the generator --check enforces the first three):
- **Do**: six words at most, upper case, a verb or the move first. No option names.
- **Mod**: the series folder whose mod the row needs; the row shows only when that mod is loaded (its probe class).
- **Tab**: HANDS or ARCADE. Rows keep this order; each mod's rows are a section titled by Section.
- **Where**: places on the BODY tab (MOUTH LSH RSH CHEST BELT LHIP RHIP MAIN OFF BOTH; MSH OSH MHIP OHIP are the main
  or off hand's side). **Show**: Tactical Rig's ghost hand move (holster draw offdraw nade cig mouth recenter saber
  offsaber whip flare keyring watch pulse shield), shown as SHOW ME.

| Tab | Mod | Section | Do | Where | Show |
|---|---|---|---|---|---|
| HANDS | TacticalRig | HOLSTERS | GUN INTO A HOLSTER: GRIP | LHIP RHIP CHEST LSH RSH MAIN | holster |
| HANDS | TacticalRig | HOLSTERS | EMPTY HAND IN HOLSTER: DRAW | LHIP RHIP CHEST LSH RSH MAIN | draw |
| HANDS | TacticalRig | HOLSTERS | GRIP THE BELT: A GRENADE | BELT | nade |
| HANDS | TacticalRig | HOLSTERS | BOTH HANDS ON CHEST: RECENTER | BOTH CHEST | recenter |
| HANDS | Melee | FISTS | SWING A FIST: JAB, HOOK, UPPERCUT | MAIN OFF | |
| HANDS | Melee | FISTS | FIST THROUGH A SHOT: SWAT | MAIN OFF | |
| HANDS | Melee | FISTS | OFF GRIP ON A MONSTER: HEADLOCK | OFF | |
| HANDS | Melee | FISTS | SWING THE GUN: SHOVE | MAIN | |
| HANDS | DistanceGrab | GRAB | PALM OUT, POINT, FLICK: IT COMES | MAIN OFF | |
| HANDS | DistanceGrab | GRAB | GRIP IT UP CLOSE: TAKE IT | MAIN OFF | |
| HANDS | DistanceGrab | GRAB | SWING AND LET GO: THROW | MAIN OFF | |
| HANDS | Grenade | GRENADE | PULL THE RING, OR BITE IT | MOUTH OFF | |
| HANDS | Grenade | GRENADE | SWING AND LET GO: THROW | MAIN | |
| HANDS | QuestSaber | SABER | SWING THE BLADE: CUT | MAIN | saber |
| HANDS | QuestSaber | SABER | HOLD FIRE, SWING: THROW IT | MAIN | |
| HANDS | ShieldSaw | SHIELDSAW | RAISE THE SHIELD: BLOCK | OFF | shield |
| HANDS | ShieldSaw | SHIELDSAW | SWING AND LET GO: THROW DISC | OFF | |
| HANDS | Whip | WHIP | SWING WIDE: HIT THEM ALL | MAIN | whip |
| HANDS | Whip | WHIP | CRACK IT DOWN: THEY FLY | MAIN | |
| HANDS | FlashFlare | FLARE AND LIGHT | OFF GRIP AT HIP: A FLARE | OHIP OFF | flare |
| HANDS | FlashFlare | FLARE AND LIGHT | FLICK IT: LIT. SWING: THROWN | OFF | |
| HANDS | FlashFlare | FLARE AND LIGHT | OFF GRIP AT CHEST: FLASHLIGHT | CHEST OFF | |
| HANDS | Grapple | GRAPPLE | FIRE THE HOOK: FLY TO IT | | |
| HANDS | SlowMo | SLOW MOTION | CROSS YOUR WRISTS: SLOW TIME | BOTH | |
| HANDS | Wheel | THE WHEEL | FOREARM ACROSS CHEST: THE WHEEL | MAIN OFF | |
| HANDS | Wheel | THE WHEEL | POINT AT A GUN, PULL: TAKE | MAIN OFF | |
| HANDS | GunCards | YOUR WATCH | LOOK AT YOUR WRIST: YOUR CARD | MAIN OFF | watch |
| ARCADE | Score | SCORE | EVERY KILL SCORES. STYLE PAYS MORE | | |
| ARCADE | Score | SCORE | 1UP CRATES: AN EXTRA LIFE | | |
| ARCADE | SlowMo | SCORE | KILLING HIT? YOU GO DOWN | | |
| ARCADE | Miniboss | BOSS | KILLS FILL THE BOSS METER | | |
| ARCADE | Miniboss | BOSS | INSIDE OFF WRIST, USE: CALL | OFF | pulse |
| ARCADE | Miniboss | BOSS | BREAK WEAK POINTS: CRITICAL! | | |
| ARCADE | Miniboss | BOSS | WIN: TIER UP, 1UP, KIOSK | | |
| ARCADE | Score | BOSS | GOLD BUYS GUNS AT THE KIOSK | | |
| ARCADE | Monsters | MONSTERS | COLOUR SAYS HOW TOUGH | | |
| ARCADE | Monsters | MONSTERS | BEAT A BOSS: THEY GET TOUGHER | | |
| ARCADE | GunBonsaiOffhandVR | GUN LEVELS | KILLS LEVEL UP YOUR GUNS | | |
