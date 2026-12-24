# F1, core only (owner 2026-12-12 15:32: "Ensure our f1 menu isn't full of bullshit. Right? Core shit only.")

The source of How To Play's HANDS and ARCADE tabs, the BODY tab's MOVES and the pictures beside the moves
(tools/howtoplay/gen_howtoplay.py reads the tables below; never edit Controls/zscript/rsqct/howto_data.zs by hand). The page is now five tabs, the concept's "F1 rebuilt"
(design/TRAINING_CONCEPT.md): **CONTROLS** (your controllers, RSQoopaControls' two panels), **BODY** (the places on your
body, from the Where column), **HANDS** (what you do with your hands), **ARCADE** (the game around it), **TUTORIAL** (the
room, where every one of these is shown and then yours; TRAINING until 2026-12-14). Everything else (edge cases, NEEDS, defaults, timings) stays in
each mod's README and its own options page.

Rules (the generator --check enforces the first three):
- **Do**: six words at most, upper case, a verb or the move first. No option names.
- **Mod**: the series folder whose mod the row needs; the row shows only when that mod is loaded (its probe class).
- **Tab**: HANDS, ARCADE or RIP (2026-12-24, the owner: "design sopme F1 menus listing how to interact with him": RSQ Companion's marine; its rows show only with that mod). Rows keep this order; each mod's rows are a section titled by Section.
- **Where**: places on the BODY tab (MOUTH LSH RSH CHEST BELT LHIP RHIP MAIN OFF BOTH; MSH OSH MHIP OHIP are the main
  or off hand's side). **Show**: Tactical Rig's ghost hand move (holster draw offdraw nade cig mouth recenter saber
  offsaber whip flare keyring watch pulse shield), shown as SHOW ME.

| Tab | Mod | Section | Do | Where | Show |
|---|---|---|---|---|---|
| HANDS | TacticalRig | HOLSTERS | GUN INTO A HOLSTER: GRIP | LHIP RHIP CHEST LSH RSH MAIN | holster |
| HANDS | TacticalRig | HOLSTERS | EMPTY HAND IN HOLSTER: DRAW | LHIP RHIP CHEST LSH RSH MAIN | draw |
| HANDS | TacticalRig | HOLSTERS | MAIN HAND ON BELT: GRENADE | BELT MAIN | nade |
| HANDS | TacticalRig | HOLSTERS | BOTH HANDS ON CHEST: RECENTER | BOTH CHEST | recenter |
| HANDS | Melee | FISTS | SWING A FIST: JAB, HOOK, UPPERCUT | MAIN OFF | |
| HANDS | Melee | FISTS | FIST THROUGH A SHOT: SWAT | MAIN OFF | |
| HANDS | Melee | FISTS | OFF GRIP ON A MONSTER: HEADLOCK | OFF | |
| HANDS | Melee | FISTS | SWING THE GUN: SHOVE | MAIN | |
| HANDS | DistanceGrab | GRAB | PALM OUT, POINT, FLICK: IT COMES | MAIN OFF | |
| HANDS | DistanceGrab | GRAB | GRIP IT UP CLOSE: TAKE IT | MAIN OFF | |
| HANDS | DistanceGrab | GRAB | SWING A BARREL, LET GO: THROW | MAIN OFF | |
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
| HANDS | Wheel | THE WHEEL | GRIP + STICK CLICK: THE WHEEL | MAIN OFF | |
| HANDS | Wheel | THE WHEEL | POINT AT A CARD, TRIGGER: TAKE | MAIN OFF | |
| HANDS | GunCards | YOUR WATCH | LOOK AT YOUR WRIST: YOUR CARD | MAIN OFF | watch |
| ARCADE | Score | SCORE | EVERY KILL SCORES. STYLE PAYS MORE | | |
| ARCADE | Score | SCORE | 1UP CRATES: AN EXTRA LIFE | | |
| ARCADE | SlowMo | SCORE | KILLING HIT? YOU GO DOWN | | |
| ARCADE | Miniboss | BOSS | KILLS FILL THE BOSS METER | | |
| ARCADE | Miniboss | BOSS | INSIDE OFF WRIST, USE: CALL | OFF | pulse |
| ARCADE | Miniboss | BOSS | BREAK WEAK POINTS: CRITICAL! | | |
| ARCADE | Miniboss | BOSS | WIN: TIER UP, 1UP, KIOSK | | |
| ARCADE | Score | BOSS | GOLD BUYS GUNS AT THE KIOSK | | |
| ARCADE | Monsters | MONSTERS | COLOR SAYS HOW TOUGH | | |
| ARCADE | Monsters | MONSTERS | BEAT A BOSS: THEY GET TOUGHER | | |
| ARCADE | GunBonsaiOffhandVR | GUN LEVELS | KILLS LEVEL UP YOUR GUNS | | |
| RIP | Companion | TELL HIM | USE ON HIM: STAY OR COME | | |
| RIP | Companion | TELL HIM | USE TWICE: HIS GUNS AND LEVELS | | |
| RIP | Companion | TELL HIM | WHEEL, MIDDLE SHEET: HIS ORDERS | | |
| RIP | Companion | TELL HIM | THAT ONE: HE KILLS IT | | |
| RIP | Companion | TELL HIM | USE THIS: HE CARRIES ONE TOO | | |
| RIP | Companion | TELL HIM | HOLD FIRE: UNTIL YOU ASK AGAIN | | |
| RIP | Companion | TELL HIM | FRAG OUT: GRENADE WHERE YOU POINT | | |
| RIP | Companion | GRIP SHUT | FIST OVER YOUR EYES: STAY | | |
| RIP | Companion | GRIP SHUT | FIST TO YOUR CHEST: COME | | |
| RIP | Companion | GRIP SHUT | ARM OUT, POINT: GO THERE | | |
| RIP | Companion | GRIP SHUT | HAND ON HIS SHOULDER: WAIT | | |
| RIP | Companion | GRIP SHUT | HOLD YOUR FIST OUT: BUMP | | |
| RIP | Companion | GRIP SHUT | BOTH FISTS UP: HE POSES | | |
| RIP | Companion | DOWN | HE IS DOWN: PRESS USE | | |
| RIP | Companion | DOWN | OR KILL WHAT DROPPED HIM | | |
| RIP | Companion | DOWN | YOU ARE DOWN: HE COMES | | |
| RIP | Companion | DOWN | BOTH DOWN: SHOOT HIS TARGET | | |
| RIP | Companion | READ HIM | HIS HEAD TURNS: LOOK THERE | | |
| RIP | Companion | READ HIM | LASER: WHAT HE SHOOTS NEXT | | |
| RIP | Companion | READ HIM | TWO KNOCKS: ONE BEHIND YOU | | |
| RIP | Companion | READ HIM | THREE KNOCKS: HE IS DOWN | | |
| RIP | Companion | READ HIM | HAND UP, LASER BACK: RETREAT | | |
| RIP | Companion | VERSUS | 1 V 1: BEAT HIM DOWN | | |
| RIP | Companion | VERSUS | HUNT ME: HIDE AND LISTEN | | |
| RIP | Companion | VERSUS | AGAINST ME: ROUND AFTER ROUND | | |
| RIP | Companion | VERSUS | ASK AGAIN: HE STOPS | | |
| RIP | Companion | VERSUS | LEFT DOWN OFTEN: HE TURNS | | |

## The BODY tab's MOVES (2026-12-13)

The first stop of the BODY tab: what your whole body does, each drawn live with the loaded game's own player sprite
(PLAY, so Doom 2, Freedoom and Brutal Doom each show their own marine; no sprite of theirs is copied into the pk3).
**Word**: the controller picture's word for the move (design/readme_art/make_controls_table.py WORD, or a "#" word of
its LEFT / RIGHT rows); the page shows the button it is on, found by the generator in RSQoopaControls (--check fails
when no button has it). Empty: no button (natural crouch, the ini's [CVars]). **Pose**: crouch, jump, kick or dive.
**Mod**: as above (empty: always shown).

| Move | Mod | Do | Pose | Word |
|---|---|---|---|---|
| CROUCH | | REALLY CROUCH: YOU DUCK | crouch | |
| JUMP | | UP TWICE: DOUBLE JUMP | jump | JUMP |
| KICK | | BOOT MONSTERS AND BARRELS AWAY | kick | KICK |
| DIVE | SlowMo | LEAP WITH THE WORLD SLOWED | dive | CRISIS DIVE |

## Section art (2026-12-13)

The picture beside a HANDS or ARCADE move: sprites from the loaded game, drawn live by name (nothing copied into the
pk3), side by side. **Art**: sprite names, one per picture; "A/B" draws A, or B when A is not loaded; none found, no
picture. Since 2026-12-14 (the owner: the Hands pages' Watch, Slow Motion, Grapple, Whip and Saber had no picture, and
Score's two icons did not read) also a graphic's name (a series mod's graphics/ art: QuestSaber's WRISABER, SlowMo's
RSQSMHG hourglass), and **#WORD**, a picture drawn as a word in RSQ Score's arcade font ("_" a space; ten characters at
most): what has no picture of its own. **Tint**: one translation per picture ("-" none): RSQ Monsters' own ladder colours (its TRNSLATE rs_bdtier_*,
there when RSQ Monsters is loaded, which the MONSTERS rows need anyway). **Words**: one word under each picture ("-"
none).

| Section | Art | Tint | Words |
|---|---|---|---|
| HOLSTERS | PISTA0/SHOTA0 SHOTA0/PISTA0 | - - | - - |
| FISTS | PUNGB0/PUNGA0 | - | - |
| GRAB | BAR1A0 | - | - |
| GRENADE | QGN3A0 | - | - |
| SHIELDSAW | CSAWA0 | - | - |
| SABER | WRISABER | - | - |
| WHIP | #CRACK! | - | - |
| GRAPPLE | RSGHA3A7 | - | - |
| SLOW MOTION | RSQSMHG | - | - |
| YOUR WATCH | #12:00 | - | - |
| FLARE AND LIGHT | TLP2A0/CANDA0 | - | - |
| THE WHEEL | SHOTA0 SGN2A0 MGUNA0 LAUNA0 | - - - - | - - - - |
| SCORE | #12500 #COMBO! | - - | - - |
| BOSS | CYBRA1/SPIDA1 | - | - |
| MONSTERS | TROOA1 TROOA1 TROOA1 TROOA1 TROOA1 | - rs_bdtier_green rs_bdtier_blue rs_bdtier_red rs_bdtier_abyss | COMMON GREEN BLUE RED ABYSS |
| GUN LEVELS | PISTA0 SHOTA0 SGN2A0 | - - - | - - - |
| TELL HIM | RQCIST RQCICM RQCIGO | - - - | STAY COME GO |
| GRIP SHUT | RQCIST | - | - |
| DOWN | PLAYN0/PLAYA1 | - | - |
| READ HIM | RQCITG | - | - |
| VERSUS | RQCIVS RQCIHU RQCIAG | - - - | DUEL HUNT AGAINST |
