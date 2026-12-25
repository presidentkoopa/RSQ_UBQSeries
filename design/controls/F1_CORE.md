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
  or off hand's side). **Show**: RSQ Avatar's ghost hand move (holster draw offdraw nade cig mouth recenter saber
  offsaber whip flare keyring watch pulse shield), shown as SHOW ME.

| Tab | Mod | Section | Do | Where | Show |
|---|---|---|---|---|---|
| HANDS | Avatar | HOLSTERS | GUN INTO A HOLSTER: GRIP | LHIP RHIP CHEST LSH RSH MAIN | holster |
| HANDS | Avatar | HOLSTERS | EMPTY HAND IN HOLSTER: DRAW | LHIP RHIP CHEST LSH RSH MAIN | draw |
| HANDS | Avatar | HOLSTERS | MAIN HAND ON BELT: GRENADE | BELT MAIN | nade |
| HANDS | Avatar | HOLSTERS | BOTH HANDS ON CHEST: RESET | BOTH CHEST | recenter |
| HANDS | Melee | FISTS | SWING A FIST: JAB, HOOK, UPPERCUT | MAIN OFF | |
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
| HANDS | FlashFlare | FLARE AND LIGHT | OFF GRIP TWICE: FLASHLIGHT | OFF | |
| HANDS | FlashFlare | FLARE AND LIGHT | OFF GRIP AT HIP: FLARE GUN | OHIP OFF | flare |
| HANDS | FlashFlare | FLARE AND LIGHT | OFF TRIGGER: FIRE A FLARE | OFF | |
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
| RIP | Companion | ORDERS | MAKE HIM WAIT | | |
| RIP | Companion | ORDERS | WHERE HIS ORDERS ARE | | |
| RIP | Companion | ORDERS | SEND HIM SOMEWHERE | | |
| RIP | Companion | ORDERS | PICK HIS TARGET | | |
| RIP | Companion | ORDERS | GIVE HIM A GUN | | |
| RIP | Companion | ORDERS | STOP HIM SHOOTING | | |
| RIP | Companion | ORDERS | MAKE HIM THROW A GRENADE | | |
| RIP | Companion | ORDERS | UPGRADE HIS GUNS | | |
| RIP | Companion | ORDERS | TAKE A DOOR TOGETHER | | |
| RIP | Companion | ORDERS | LEAVE HIM BEHIND | | |
| RIP | Companion | HAND SIGNS | STOP AND WAIT | | |
| RIP | Companion | HAND SIGNS | COME WITH ME | | |
| RIP | Companion | HAND SIGNS | GO OVER THERE | | |
| RIP | Companion | HAND SIGNS | WAIT A SECOND | | |
| RIP | Companion | HAND SIGNS | FIST BUMP | | |
| RIP | Companion | HAND SIGNS | HIGH FIVE | | |
| RIP | Companion | HAND SIGNS | POSE FOR A PHOTO | | |
| RIP | Companion | GOING DOWN | HOW TO REVIVE HIM | | |
| RIP | Companion | GOING DOWN | REVIVE HIM FROM FAR AWAY | | |
| RIP | Companion | GOING DOWN | IF YOU DON'T HELP HIM | | |
| RIP | Companion | GOING DOWN | MARINES HELP EACH OTHER | | |
| RIP | Companion | GOING DOWN | HE REVIVES YOU | | |
| RIP | Companion | GOING DOWN | WHEN YOU ARE BOTH DOWN | | |
| RIP | Companion | HIS SIGNALS | HIS LASER | | |
| RIP | Companion | HIS SIGNALS | TWO BUZZES: BEHIND YOU | | |
| RIP | Companion | HIS SIGNALS | THREE BUZZES: HE IS DOWN | | |
| RIP | Companion | HIS SIGNALS | HE SAYS FALL BACK | | |
| RIP | Companion | HIS SIGNALS | WHERE HE IS LOOKING | | |
| RIP | Companion | HIS SIGNALS | SEE WHAT HE SEES | | |
| RIP | Companion | HIS SIGNALS | THE NUMBER ON HIS GUN | | |
| RIP | Companion | HIS SIGNALS | HE STANDS AT A DOOR | | |
| RIP | Companion | HIS SIGNALS | HE GOES AROUND THE SIDE | | |
| RIP | Companion | HIS SIGNALS | HE GRABS A MONSTER | | |
| RIP | Companion | FIGHT HIM | 1 V 1 | | |
| RIP | Companion | FIGHT HIM | HUNT ME | | |
| RIP | Companion | FIGHT HIM | AGAINST ME | | |
| RIP | Companion | FIGHT HIM | CALL IT OFF | | |
| RIP | Companion | FIGHT HIM | IF HE TURNS ON YOU | | |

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
| ORDERS | RQCIST RQCICM RQCIGO | - - - | STAY COME GO |
| HAND SIGNS | RQCIST | - | - |
| GOING DOWN | PLAYN0/PLAYA1 | - | - |
| HIS SIGNALS | RQCITG | - | - |
| FIGHT HIM | RQCIVS RQCIHU RQCIAG | - - - | DUEL HUNT AGAINST |

## What a RIP row means, in sentences (2026-12-24)

The owner, 13:39, of the first draft: "teaches me fuckin nothing". A row's own name says what you want; these words, on the right of the page, say how.
The name is the row's Do. Upper case, no bar, no tilde.

| Explain | Words |
|---|---|
| MAKE HIM WAIT | WALK UP TO RIP AND PRESS USE. HE STOPS AND WAITS THERE. PRESS USE ON HIM AGAIN AND HE FOLLOWS YOU. |
| WHERE HIS ORDERS ARE | THEY ARE ITEMS YOU CARRY. PICK ONE IN YOUR INVENTORY AND USE IT. WITH RSQ WHEEL: OPEN THE WHEEL, POINT AT THE SHEET IN THE MIDDLE AND PULL THE TRIGGER. NOW THE WHEEL SHOWS ONLY HIS ORDERS. |
| SEND HIM SOMEWHERE | AIM AT A SPOT AND USE THE ORDER GO WHERE I POINT. HE WALKS THERE. IF HE CAN'T GET THERE HE SHAKES HIS HEAD. |
| PICK HIS TARGET | AIM AT A MONSTER AND USE THE ORDER THAT ONE. HE ATTACKS IT UNTIL IT IS DEAD. |
| GIVE HIM A GUN | HOLD THE GUN YOU WANT HIM TO HAVE AND USE THE ORDER USE THIS. OR PICK A GUN UP WITH RSQ DISTANCE GRAB AND HOLD IT OUT TO HIS CHEST. YOU KEEP YOURS AND HE GETS THE SAME ONE. |
| STOP HIM SHOOTING | USE THE ORDER HOLD FIRE. USE IT AGAIN AND HE STARTS SHOOTING AGAIN. |
| MAKE HIM THROW A GRENADE | AIM WHERE YOU WANT IT AND USE THE ORDER FRAG OUT. NEEDS RSQ GRENADE. HE WON'T THROW IT IF IT WOULD HURT YOU. |
| UPGRADE HIS GUNS | PRESS USE ON HIM TWICE, QUICKLY. A SCREEN OPENS WITH HIS GUNS, THEIR LEVELS AND THEIR UPGRADES. NEEDS RSQ GUN BONSAI VR. |
| TAKE A DOOR TOGETHER | STAND STILL IN FRONT OF A SHUT DOOR AND LOOK AT IT. HE STANDS TO ONE SIDE OF IT WITH HIS GUN UP AND NODS WHEN HE IS READY. OPEN IT AND GO IN. HE COMES IN RIGHT BEHIND YOU. |
| LEAVE HIM BEHIND | TELL HIM TO WAIT IN THE BREAK ROOM OF RSQ ARCADE SYSTEMS AND PICK A MAP. HE SITS THAT MAP OUT. COME BACK AND HE IS ON A COUCH, SOMETIMES PASSED OUT. PRESS USE ON HIM TO WAKE HIM. |
| STOP AND WAIT | HEADSET ONLY. WITH AN EMPTY HAND, HOLD THE GRIP AND RAISE YOUR FIST ABOVE YOUR EYES. HE STOPS AND WAITS. |
| COME WITH ME | HEADSET ONLY. WITH AN EMPTY HAND, HOLD THE GRIP AND PULL YOUR FIST IN TO YOUR CHEST. HE FOLLOWS YOU. |
| GO OVER THERE | HEADSET ONLY. WITH AN EMPTY HAND, HOLD THE GRIP AND POINT AT A SPOT WITH YOUR ARM STRAIGHT OUT. HE WALKS THERE. |
| WAIT A SECOND | HEADSET ONLY. PUT YOUR EMPTY HAND ON HIS SHOULDER AND HOLD THE GRIP. HE STANDS STILL UNTIL YOU LET GO. |
| FIST BUMP | HEADSET ONLY, WHEN NOTHING IS ATTACKING. STAND CLOSE, HOLD THE GRIP AND HOLD YOUR FIST OUT TO HIM. HE HOLDS HIS OUT. TOUCH FISTS. |
| HIGH FIVE | AFTER A HARD FIGHT HE HOLDS HIS HAND UP. TOUCH IT WITH YOURS, OR PRESS USE ON HIM ON A FLAT SCREEN. IN THE HEADSET YOU CAN ALSO HOLD AN OPEN HAND UP TO HIM FIRST. |
| POSE FOR A PHOTO | HEADSET ONLY. HOLD BOTH GRIPS AND RAISE BOTH FISTS ABOVE YOUR EYES. HE STRIKES A POSE. |
| HOW TO REVIVE HIM | HE NEVER DIES. WHEN HE IS BADLY HURT HE DROPS TO ONE KNEE. WALK UP TO HIM AND PRESS USE. HE GETS UP WITH FULL HEALTH. |
| REVIVE HIM FROM FAR AWAY | KILL THE MONSTER THAT TOOK HIM DOWN. HE GETS UP RIGHT AWAY, WHEREVER YOU ARE. |
| IF YOU DON'T HELP HIM | YOU HAVE 20 SECONDS THE FIRST TIME, LESS EACH TIME AFTER THAT ON THE SAME MAP. TOO LATE, AND HE IS OUT FOR 20 SECONDS, THEN GETS UP WITH A QUARTER OF HIS HEALTH. |
| MARINES HELP EACH OTHER | WITH A SQUAD OF TWO OR THREE: WHEN ONE GOES DOWN, ANOTHER RUNS TO HIM AND GETS HIM UP. YOU CAN STILL DO IT YOURSELF, AND THEN HE GETS UP WITH FULL HEALTH. |
| HE REVIVES YOU | NEEDS RSQ SLOWMO. WHEN YOU GO DOWN HE RUNS TO YOU AND GETS YOU UP. YOUR COUNTDOWN STOPS WHILE HE IS WORKING ON YOU. |
| WHEN YOU ARE BOTH DOWN | KEEP SHOOTING. KILL THE MONSTER THAT TOOK HIM DOWN AND HE GETS UP AND COMES FOR YOU. |
| HIS LASER | THE THIN LINE FROM HIS GUN ENDS ON THE MONSTER HE WILL SHOOT NEXT. PICK A DIFFERENT ONE SO YOU DON'T BOTH SHOOT THE SAME MONSTER. |
| TWO BUZZES: BEHIND YOU | ONE CONTROLLER BUZZES TWICE. A MONSTER IS COMING FROM THAT SIDE AND YOU ARE NOT LOOKING AT IT. HIS LASER POINTS AT IT. |
| THREE BUZZES: HE IS DOWN | BOTH CONTROLLERS BUZZ THREE TIMES WHEN HE GOES DOWN. FIND HIM AND PRESS USE ON HIM. |
| HE SAYS FALL BACK | WHEN YOU ARE LOSING HE RAISES A HAND AND POINTS HIS LASER BACK THE WAY YOU CAME. GO THAT WAY AND HE COVERS YOU. IF YOU STAY, HE STAYS TOO. |
| WHERE HE IS LOOKING | WHEN HE SUDDENLY TURNS HIS HEAD, HE HAS NOTICED A MONSTER THERE. IN DARK ROOMS THE LAMP ON HIS HELMET LIGHTS UP WHAT HE IS LOOKING AT. |
| SEE WHAT HE SEES | IN THE HEADSET, LOOK AT YOUR FREE WRIST LIKE A WATCH. A SMALL SCREEN SHOWS WHAT HE SEES. ON A FLAT SCREEN IT COMES UP IN A CORNER WHEN HE FIGHTS OUT OF YOUR SIGHT. |
| THE NUMBER ON HIS GUN | THAT IS HOW MANY SHOTS HE HAS LEFT BEFORE HE RELOADS. GREEN IS PLENTY, RED IS NEARLY EMPTY. |
| HE STANDS AT A DOOR | WHEN YOU HAVE BEEN LOST FOR A WHILE HE WALKS TO A DOOR YOU HAVE NOT OPENED AND LOOKS AT IT, THEN AT YOU. IF HE LOOKS AT A PLAIN WALL, THERE IS A SECRET BEHIND IT. |
| HE GOES AROUND THE SIDE | HE NODS AND HIS LASER SHOWS THE WAY ON THE FLOOR. HE IS GOING TO SHOOT THEM FROM THE SIDE. STAY IN FRONT AND KEEP THEM BUSY. OR GO AROUND YOURSELF, AND HE KEEPS THEM BUSY FOR YOU. |
| HE GRABS A MONSTER | SOMETIMES HE TAKES A SMALL MONSTER ROUND THE NECK AND HOLDS IT STILL. IT IS FOR YOU. SHOOT IT. |
| 1 V 1 | USE THE ORDER 1 V 1. YOU GET THREE SECONDS, THEN HE FIGHTS YOU. THE FIRST ONE DOWN LOSES. IF A MONSTER HURTS EITHER OF YOU, THE FIGHT IS OFF. |
| HUNT ME | USE THE ORDER HUNT ME. HE LEAVES, THEN COMES LOOKING FOR YOU, DOWN YOUR TRAIL OR ROUND TO CUT YOU OFF. HE HAS TO SEE OR HEAR YOU, SO HIDE AND KEEP QUIET, OR SHOOT HIM FIRST. |
| AGAINST ME | USE THE ORDER AGAINST ME. HE HUNTS YOU OVER AND OVER UNTIL YOU CALL IT OFF OR LEAVE THE MAP. |
| CALL IT OFF | USE THE SAME ORDER AGAIN AND HE IS ON YOUR SIDE AGAIN. |
| IF HE TURNS ON YOU | LEAVE HIM DOWN TOO MANY TIMES AND HE STARTS HUNTING YOU ON HIS OWN. BEAT HIM, THEN PRESS USE ON HIM TO MAKE UP. YOU CAN TURN THIS OFF IN HIS OPTIONS. |
