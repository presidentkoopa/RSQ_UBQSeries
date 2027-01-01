# RSQ UBQ Series changelog

Newest first. BD22 VR Reloaded keeps its own: [CHANGELOG.md](https://github.com/presidentkoopa/RSQ_BD_VR_Reloaded/blob/main/CHANGELOG.md).
Before 2026-12-07: [CHANGELOG_HISTORY.md](CHANGELOG_HISTORY.md) (rebuilt from git, 2026-08-15 on); one mod at a time: [changelogs/](changelogs/).

## 2027-01-01 The tutorial work that lay only on his PC is in, with Rip's rooms and the walls (branch `fix/rip-course`; scripts compile on QuestZDoom 17.3; NOT PLAYED)

- **Every wall board in plain words**, as written on his PC on 2026-12-31, drawn again. ORDERS, TEAMWORK's grenade and the photo keep the later wording: pick, then point, then trigger.
- **YOUR BODY** no longer asks for grip and trigger. **YOUR COMPANION** no longer asks you to point or bump fists: watch, press A to stay, press A to follow, help him up.
- **YOUR COMPANION has its way out:** stand on the pad on your right and hold A. SKIP stands over it.
- **Pad A is the main-hand grip for Rip's hand signs**, with the shorter reaches from his PC. New: the press that tells him to stay or come is not read as a hand sign as well.

## 2026-12-31 The training map's walls: words only, and boards you can read (branch `fix/rip-course`; drawn from the map file, NOT PLAYED)

- **The pictures are gone from every wall but YOUR COMPANION's**, the room where you meet Rip. The lobby, GADGETS, ORDERS, HIS GUNS, TEAMWORK, YOUR BACKUP and WHO HE IS had them.
- **Nothing cuts off a controls board any more.** In the lobby both lost their left and right ends in the walls beside them. In GRENADES a crate and the low wall stood in it, in SMOKE BREAK the couch; in HANDS, HEADLOCK, REACH, FLASHLIGHT AND FLARE and SLOW a model or some bullets hung before it.
- **Instruction boards too:** a ring post hid the last line in HANDS and HEADLOCK, pillars stood before VERSUS', and models hung over THE WHIP's and HIS TOYS'.

## 2026-12-31 Rip's rooms in the training hall can be finished (branch `fix/rip-course`; scripts compile on QuestZDoom 17.3; NOT PLAYED)

- **You can put a hand on Rip's shoulder.** With nothing to fight he stays put when you walk up to him, on every map. He used to step back a good metre off, before an arm could reach. An open hand is enough; in a fight the grip must be shut.
- **His rooms have what they ask for.** A step brings its monsters when it begins, and steps that could not be done kept the rest away. The room asked for orders by names that are not on the Wheel any more (now SIC EM, BOOM BROTHERS, DUEL), and for both grips at once, where the main one cannot be read. For the photo one grip is enough now.
- **A pistol and a shotgun in all eight rooms.** ORDERS, HIS TOYS and WHO HE IS gave you none: there they are on the Wheel. ORDERS' monster and the gun on HIS GUNS' floor are there as you walk in.
- **After you pick an order that needs a target, Rip says to point and pull the trigger.**
- **Nobody is stuck:** a step that waits for you is passed after a minute, in YOUR COMPANION too, which has no skip button.
- HIS GUNS' two monsters: the step counts the one you kill, also when Rip was faster with his.
- **His wall boards say the same.** The orders by their names on the Wheel, with point and trigger where it is needed, and how to open the Wheel. Hand signs ask for the off hand: the main grip cannot be read on QuestZDoom 17.3 with RSQoopaControls.

## 2026-12-30 RSQ Optimization: a deeper pass for Aliens Eradication (compiles on QuestZDoom 17.3 and RS_Engine, and with Brutal Doom 22; not timed)

- **Skip Unheard Signals.** Every alien sets off a hidden blast each few steps to call marines and turrets. Where nothing could hear it, it is left out; everywhere else it is the game's own.
- **Light Blood And Sparks** now also draws the harmless drops of a big acid splash and the smallest bits of meat. The acid that burns is untouched.
- Only with Aliens Eradication. In every other game nothing is different.

## 2026-12-28 RSQ Ballistics: True Bullets look like DakkaDoom's (scripts checked; not seen in a headset yet)

- **A trail of glowing gold dots** races out behind every True Bullet, yours, your sentry's and your companion's. Shots of 20 damage or more get DakkaDoom's red one, twice the size.
- **Sparks that bounce and a puff on every hit**, a different spray for floors, ceilings and walls. All of it with DakkaDoom's own pictures and numbers.
- **True Bullets fly 256 units a tic**, DakkaDoom's speed; it was 80. They arrive sooner.
- RSQ Ballistics > Bullet Look: Tracer is the streak they had before.

## 2026-12-28 RSQ Ballistics: bullets from a moving car (run on RS_Engine's vehicle branch with a pretend headset; not run again on QuestZDoom 17.3)

- **A True Bullet carries the car's speed along the way you shoot.** Ahead it leaves the car as fast as from a man who stands. It still goes where the gun points, and a shot to the side or behind is as it was.
- Only in a vehicle of RS_Engine. On foot, and on an engine without vehicles, nothing is different.

## 2026-12-28 RSQ Wheel: a real wheel (runs on QuestZDoom 17.3 with Vanilla Doom VR 0.4 and Gadgets; not seen in a headset yet)

- **A solid wheel of wedges, the data card in its middle.** The one you point at slides out and lights up. The card has two pages: alt fire on it turns the page (holster, shots fired, head shots, Gun Bonsai's list).
- **Rip's wheel and the gadget wheel are the same wheel** in green and blue. All your gadgets at once, sorted by kind, as pictures of their real models; inventory items stand there too. No MORE card.
- **It goes inside a weapon set:** `Wheel/tools/wheel_into_set.py`, with pictures from the set's own guns and the set's own colors. Do not load RSQ_Wheel.pk3 beside such a set.
- RSQ Wheel > Wheel Look: Cards is the old ring.

## 2026-12-25 RIP's wing: SQUAD TACTICS, a room whose floor builds itself (run on the rig, not worn)

- **You walk in on an empty floor, and it rises into what the lesson needs.** 285 platforms: walls, crates, pillars, a dais, a chamber with a doorway.
- **Seven steps:** he goes around, you go around, three marines take both sides, everybody on a Baron, a marine down, a doorway taken together, and a real fight of two waves. The floor changes again between them.
- **HIS GUNS, VERSUS and WHO HE IS say what is new:** respec, Beam, his fists' XP, cutting you off in a hunt, air hockey, pool and the gun bench.
- **RIP no longer gets stuck on some corners** when he goes around the side. On any map, not only here.

## 2026-12-25 RSQ Avatar and the training hall's mirror (run on the rig, not worn)

- **Arms are a person's length again.** They grew up to 40% as you reached, never shrank, and were saved that way. A saved long arm goes back by itself.
- **A mirror shows the guns you hold and your own hands**, for weapon sets with the avatar inside.
- **The line at the foot of the mirror in YOUR BODY is gone**, and so is the streaky shine over the glass.

## 2026-12-24 RSQ Portal Gun: new (run on the rig, not worn, its sounds not listened to)

- **Two doors you shoot onto walls, floors and ceilings.** Trigger: the lab's, teal. Alt fire: Hell's, ember. Reload: both shut. Walk in one, come out of the other; monsters, rockets and bullets too.
- **The view through a portal has depth**, for each eye by itself.
- **The gun is our own**, forged: half lab, half Hell, a globe's ring that shows what your last portal sees, a thing in a tank, an ember in a cage, and three keycards that swing on a chain.
- On key 7, in your hands from the start. Its page: Radiant Silvergun Options > RSQ Portal Gun.

## 2026-12-24 RSQ Gadgets: three more to work with the other hand (not run, not worn)

- **Clamp mine:** close your other hand on it and pull: the arms open, and it jumps at them from three metres. On a monster its arms now shut.
- **Laser mine:** close your other hand on it and push: the battery goes home. Twice as far, half as long.
- **Burner:** close your other hand on it and twist: a wide ring of fire for half the time. Twist again to put it back.

## 2026-12-24 RSQ Gadgets: no more Beacon (not run, not worn)

- **The Beacon and its marine are gone.** RSQ Companion is the partner. The Beacon's three menu rows, its place in the starting kit, its drops and its shelf in RSQ Arcade Systems' gadget machine went with it.
- **RSQ Companion** tells whether RSQ Gadgets is loaded by another setting (it looked for one of the Beacon's).
- **A standing sentry and a held gadget** no longer search the game's whole list of sprites every tic.

## 2026-12-24 RSQ Avatar: a crash fixed; the arcade letters (run on the rig, not worn)

- **RSQ Avatar: the game could fall over** when the first gun went into a holster, or Holstered Guns was switched High / Low Poly, while the whip or the flare showed on your body.
- **New arcade letters**, DoDonPachi (Patrick H. Lauke), in the Tutorial's signs and the staff roll, with bands of light climbing through them.
- **RIP has a wing of his own in the Tutorial, behind the first gate**: ORDERS, HIS GUNS, TEAMWORK, HIS TOYS, YOUR BACKUP, VERSUS, WHO HE IS. Each room also has a board of what he does by himself. In there he is himself: 1 v 1, hunts, a squad and his gadgets work.
- **RSQ Wheel is three wheels: weapons, your companion, gadgets.** Point at the data sheet: the main hand's trigger goes to the next, the off hand's to the one before. His cards are Rip himself, acting out each order. RSQ Wheel > Button Opens picks the one that comes up first. The middle card says what each order does.
- **Rip no longer flies off for a moment**, his shots with him: two of his filmed moves changing back and forth threw his body far away and he missed everything. On every map.
- **RSQ Companion > Go To Rip's Rooms** takes you straight to them.
- **The big letters are solid and turn round one after another**, as DoDonPachi's PLAYER-1. Radiant Silvergun Options > Arcade Letters: Both, Climbing Light, Spinning.
- **The lobby says DOOM ARCADE VR** in the title screen's letters, glowing.

## 2026-12-24 RSQ Controls: the Tutorial rebuilt; RSQ Whip as in RSQ Castlevania; RSQ Companion on stage (run on the rig, not worn)

- **A lobby with five gates.** After YOUR BODY and YOUR COMPANION you pick a wing: GUNS, HANDS, POWERS, GEAR, THE FIGHT. The gates are real portals: you see the wing through them and walk in.
- **It looks like the break room**, and what stands in it is the series' own: the models and pictures of the mods, each in the room that teaches it.
- **New rooms:** YOUR BODY (a mirror), YOUR COMPANION (a round stage: his filmed moves, then your orders by hand), THE WHIP, GADGETS.
- **Glass in GUNS** breaks when you shoot it or punch it.
- **A SKIP button in every room.** Every lesson was checked against the mods as they are now: several asked for moves that are gone or have changed, and some of those would have kept you in.
- **The flashlight's quick key** is on the chart: the off hand's grip twice. The Tactical Rig is out of the help: RSQ Avatar has it inside.
- **RSQ Whip:** crack something overhead and swing from it, the Flame Whip, and it strikes everything that can be shot.

## 2026-12-24 RSQ Arcade Systems: the owner's sounds on every arcade menu; the staff roll (compiled, not worn)

- **The arcade's menus play the owner's move1, move2 and select.** They were Doom's own beeps. The episode, difficulty and load screens are the engine's and keep Doom's.
- **Staff roll:** Ermac has one row, ShieldSaw, HUD, VR models and infinite community contributions.

## 2026-12-24 RSQ Arcade Systems: real sounds only, the map outlines, no more Corruption Cards question (one run with Corruption Cards, not worn)

- **No generated audio.** Every sound of the room is a cut of a real recording now. The crane's tune and the far off cabinets were made up: gone.
- **The passwords have the owner's three sounds** (select, move1, move2).
- **The boards draw a map he was in the middle of**, and wait for a big megawad to be read.
- **"Keep current cards and continue playing?" is off**: Corruption Cards asked it each time the break room was left, and its answers led to the credits. It is its own setting (Allow continuous play).

## 2026-12-24 Arcade Systems: many mapsets at once; music mods and Corruption Cards in the break room (three runs on the rig, not worn)

- **Load any mapsets together.** QuestZDoom keeps only the last MAP01 it is given, so mapsets hid each other. `tools/arcade/own_names.py` makes a pack that gives every map in your library a name of its own, once; the arcade then shows the maps of whatever is loaded, in any order. Your mapsets are not changed. Run with Compendium, RAMP 2022, Valiant, Unfamiliar and both Threshold of Pain: 1,244 maps.
- **Two mapsets that repaint the same wall, or bring their own colors,** still share them: the last one loaded wins.
- **SynthDoom, Yamaha Overdrive and Cosmic Horror** keep quiet on the title, in the break room, the training room and the ambush, and play again on the next map.
- **New: `RSQ_CorruptionCards_Patch.pk3`**, for Corruption Cards v6.3b, loaded after it: no cards are dealt in the break room.

## 2026-12-24 Arcade Systems, Avatar: the menu, the maps, the break room (run once on the rig, not worn)

- **TRAINING ROOM and PASSWORD** start at once. The difficulty is asked after the password, not before it.
- **Hell's meteor sky** moves behind the title: RSQ Environment's own, inside this pack.
- **Break room:** the monsters stand on the floor, the poker machine's buttons are on it.
- **RSQ Avatar: Reset Avatar**, on the key that was Recenter Torso. After an alt-tab: stand up, look straight ahead, press it.

## 2026-12-24 RSQ Arcade Systems: all nineteen gadgets, 750 to 2000 gold (not run, not worn)

- **The gadget machine sells every gadget.** Knock on the glass and the shelves turn to the rest.
- **Prices are 750 to 2000 gold**, and the bar's register asks the same. The crane has the new ones in it too.
- Its first pack did not start (a name in `Price`). Mended the same hour.

## 2026-12-24 RSQ Arcade Systems: Doom 1, TNT, Plutonia, Heretic and Hexen (the room seen in the engine on Doom 1, 2, Heretic and Hexen; not worn)

- **The break room on Doom 1**: the red "!" marks were Doom 2's tech lamps. A game without them has a lamp of our own, out of the Forge. Guests Doom 1 has no pictures of were drawn with somebody else's picture: one it has sits there now.
- **Heretic and Hexen**: their own monsters are the guests, and the boards count their own monsters, items and keys. On a Hexen route map a portal is the way out (not played).
- **Each game keeps its own route.** A route begun in Doom 2 no longer waits in Doom 1 for maps that are not there.
- `zscript/rsqas/games.zs` is the one place that knows which game it is.

## 2026-12-24 RSQ Avatar: Melee and ShieldSaw are in the pack (loaded with the set, not worn)

- **RSQ_Avatar.pk3 has RSQ Melee and RSQ ShieldSaw in it.** Take RSQ_Melee.pk3 and RSQ_ShieldSaw.pk3 out: the game stops at a second copy. RSQ Gun Cards is retired.

## 2026-12-24 RSQ Ballistics: the bullet holes are in it (loaded with the set, not worn)

- **RSQ_Ballistics_Holes.pk3 is gone, merged into RSQ_Ballistics.pk3.** Delete the old file. Load Ballistics before the lighting, as name order does: whichever loads last owns the walls.

## 2026-12-24 The pk3 folder checked against its sources

- Rebuilt: **RSQ_Melee**, **RSQ_ShieldSaw** (their pages inside), **RSQ_FXLab_Hits** (menu piece), **RSQ_Environment_FIELD_EXPERIMENTAL** (today's Environment), **RSQ_FnF_FIELD_EXPERIMENTAL** (same content). Every other pack is what its source on main builds. The whole set loads clean together, scripts only.
- **RSQ_TextureLights.pk3 is left as it was**: its folder is the combined lighting's source now and does not start by itself. Do not put `build_all.py`'s build of it in here.

## 2026-12-24 RSQ Arcade Systems: two bathrooms (compiled, not run, not worn)

- **Two bathrooms**, one teal and one violet, with neon along the walls, the mirrors and the stalls, behind the break room's back wall: stalls whose doors swing, toilets that flush, taps that run under your hands, soap, real mirrors, WASH YOUR HANDS in neon over the way out.
- **A hell knight with towels.** Wet hands get one. Unwashed ones get a growl.

## 2026-12-24 RSQ_Avatar_For_Sets.pk3: for whoever packs a weapon set (run on the rig, not worn)

The Avatar with Melee and ShieldSaw baked in, in one file. It goes inside a weapon set. Do not load it yourself: use RSQ_Avatar.pk3, RSQ_Melee.pk3 and RSQ_ShieldSaw.pk3.

## 2026-12-24 RSQ Avatar, Melee and ShieldSaw: outfits, hands, a kick (run on the rig, not worn)

**RSQ Avatar.** Everything it does: [Avatar/README.md](Avatar/README.md).

- **36 outfits**, RSQ Companion's and six that move, on your arms, hands and gun hands. The pictures are a file of their own: **RSQ_Avatar_Skins.pk3**.
- **Hands:** they point, pinch, make a fist, stop at walls and lie on your own chest. The finger, thumbs up, finger gun.
- **Brutal Doom's kick** with your own leg: standing, in the air, sliding.
- **Your arms show it:** berserk veins, a level-up flash, a glitch near death, fire, lightning and acid, gold when invulnerable.
- **Your body** breathes, flinches and leans. Listen, look far, hold a wound, wipe off blood, nod to your Companion.
- **Real holsters on the body**, and a gun stays in the holster you put it in.
- An arm no longer jumps across your view while a menu is open. The options page is down to 14 settings.

**RSQ Melee.**

- **The head** takes 1.8 times the damage. **A counter** does 3 times and freezes the monster. Bosses are never frozen.
- **Taken out:** the Guard, knocking shots away, the Hadouken and the Human Shield. The ShieldSaw stops shots.
- No Ground Pound with a hand at a holster, and no Clear Out when you draw two guns fast. A punch never ends the level.
- An empty hand of RSQ Avatar or a weapon set punches.

**RSQ ShieldSaw.**

- **The thrown saw no longer sticks** to the first monster it grinds: it goes on to the next ring and is home in about two seconds.
- A stutter no longer lets a bullet through. The left trigger rings targets under either of its names. A weapon set's empty hand comes back when the saw goes away.
## 2026-12-24 RSQ Gadgets, FnF, Saber, Whip: re-forged, in your own hands (run on the rig, not worn)

**Update all four together.**

- **Every gadget is a new mesh, held by RSQ Avatar's own hand**, gauntlet or glove.
- **Three sentries**: the cannon, the heavy gatling, the light one. Built in sections. Their rounds are on their side; low they glitch, empty they are red.
- **Four mines**: wall charge (pull its ring), clamp (holds a monster: throw him), laser (45 seconds), hazard ball (rolls after them).
- **New**: a car bomb you drive with both hands on its remote, a burner, a motion scanner.
- **The other hand works**: rings, cages, a second pad off the pair, the remote.
- **FnF**: new flashlight and flare gun. **Saber**: new hilt. **Whip**: new handle; the chain and the star are as they were.

## 2026-12-24 RSQ Gadgets and RSQ Grenade: the decoy is you, and the blasts are Grenade's (run on the rig, not worn)

**Update both together.**

- **The decoy is your own hologram** in RSQ Avatar's body, the Slayer or Doomguy as you picked there. It turns its head, moves both hands, ducks and walks as you do.
- **Every Gadgets explosion is RSQ Grenade's**: mines, the decoy, sentry rockets, the red remote. A mine cooked in the hand goes off as an incendiary.
## 2026-12-24 RSQ Arcade Systems: the hallways turn, and a keyboard for passwords (hallways run on the rig, not worn)

- **The hallways turn.** A grated walk over nukage or lava, neon frames rolling round it, each at its own pace. The walk stays still and you cannot fall off. Your steps throw rings of light.
- **A keyboard for passwords that you point at**: PASSWORD on the title, the difficulty, then aim either controller at a key and pull the trigger (compiled only). On a flat screen: a mouse or a real keyboard.
- **README** put in order, with new pictures.

## 2026-12-24 RSQ Companion and RSQ SlowMo: Rip Van Tear, he gets you up, 1 v 1 (run on the rig, not worn)

**Update both together.**

- **His name is Rip Van Tear.** It is on his screen and his guns' cards, and his orders say "Rip:".
- **You go DOWN and he comes for you.** While he is on you DEATH IN stands still and the bar fills twice as fast as it drains; he takes half damage.
  If he goes DOWN too he shoots from his knee, and one of you must kill his target.
- **1 v 1.** A new order. He walks off, then fights you. Real damage both ways, or none (options). Lose and you go DOWN, and he gets you up.
## 2026-12-24 RSQ Arcade Systems: passwords to chase a score with, and the staff roll (run on the rig, not worn)

- **Smack the PASSWORD board** beside the memory card: eighteen letters with your route, your name and your score. SCREENSHOT under it saves a picture.
- **A friend's password** starts you on his route from its first map, with his name and score there to beat. Both need the same maps. Eleven letter passwords no longer work.
- **Your three letters** are asked for the first time you go to ARCADE ROUTE, and remembered.
- The PASSWORD page stopped the game at the last letter. Fixed. A keyboard can type into it.
- Staff roll: thanks to the community at its head and foot, Team Beef and Emawind first, Ermac on a row of his own, TefMeister added.

## 2026-12-24 RSQ Arcade Systems: the whole mod run from start to finish, and what that found (run on the rig, not worn)

- Air hockey, pool and the kiosk can be reached: their own tables kept you too far off.
- The ranking and the staff roll come up in front of you.
- The sky, the storm and the burning city outside the lounge are clear.
- THANKS FOR PLAYING! hangs in the middle of the turquoise hall, whole.

## 2026-12-24 RSQ Companion and Gun Bonsai VR: his status screen (run on the rig, not worn)

**Update both together.** Use on him twice, or Show His Guns And Levels in his options: every gun of his, its level and its upgrades, in Gun Bonsai's own screen.
Switch an upgrade off or on, tune it, or pick the card of a gun that is ready to level up.

## 2026-12-24 RSQ Companion: everything coded since the first day, and the five mods it needed (run on the rig, not worn)

**Update these six together:** RSQ Companion, Melee, Gun Bonsai VR, Visual Rewards, Wheel, Gadgets.

- **Hand signs:** your LEFT hand's stay, come and go did nothing with the real Vanilla Doom VR. They work now. A hand on his shoulder holds him still.
- **Fights:** hook and kick, an uppercut that leaves the shot to you, a thrown saw, a blade that bats shots back, a shield bash.
- **Help:** he throws you a grenade when you have none, calls a monster behind you, leaves a spring mine, and drops a holo decoy when he goes down.
- **Levels:** his guns level in Gun Bonsai VR on his own XP; you pick his cards. His level and a health bar stand over him. Your attachments are on his gun.
- **Wheel:** the trigger on the data sheet opens his orders, the off trigger your gadgets.
- **With you:** a fist bump, a pose, three knocks in both controllers when he goes down, a gun check when it is quiet, and trust that grows.
- **Gun Bonsai VR, your own guns too:** acid from your off-hand gun paid the gun in your main hand. It pays the gun that fired it.
## 2026-12-24 RSQ Arcade Systems: the board check (your render, and your words, 08:35 and 08:36; loads clean, not run at the title)

- **The start is now:** static, three dots, the board check, the splash, the title. The music begins on the board check.
- **It really reads.** Every map loaded is opened, and its plan, its monsters, their health, the big ones and its secret exits go onto the page as it is read. Your five packs give the same numbers as your render.
- **Color** is what a map is built of, the way your render chose it: TECH, HELL, WORKS, WILD, KEEP.
- About six seconds for up to two hundred maps, longer with more. A press skips it. The CHECK SUM page it replaces is gone.

## 2026-12-24 RSQ Arcade Systems and RSQ Environment: the window changes, THANKS FOR PLAYING! (your words, 08:33 and 08:37; loads clean, not run in a map)

- **Each board has its own world outside the lounge.** Second board: rain and thunder. Third: a blackout, with only the cars' lights and the stars. Fourth: the city is on fire, a quarter more with every map; everyone drives away from it and only police and fire trucks go in. Then it starts over.
- **All of the weather is RSQ Environment's own:** its rain and splashes, lightning, thunder, ash, embers and moving skies. Another mod can now ask Environment for weather in a room of its choosing (`GetInt("scene", ...)`).
- **THANKS FOR PLAYING!** floats halfway down the turquoise hallway in the title's letters, glowing white.

## 2026-12-24 RSQ Arcade Systems and RSQ Miniboss: longer routes (your words, 07:24 to 08:25; loads clean, not run in a map)

- **A run no longer stops at five maps.** Beat the board and a new one is up when you are back in the room. Gold, guns, continues and score stay with you.
- **The hallway behind you turns turquoise** when a board is done. Walk into it to end the run: totals, ranking, staff roll. Or pick a map and go on.
- **Monsters' color goes by how far you are,** not by how well you fight: Common to Blue, Purple to Brown, Yellow to Gray, then Red and Abyss. The knife switch still moves it. Off a route, RSQ Miniboss ranks as before.
- **The ranking** goes by maps beaten, then highest color, then score. Your old lines are kept.
- **Passwords** are eleven letters now. The old ones no longer work.
- **The dark at the end of a hallway** holds on to you: stepping back no longer gets you out of it.

## 2026-12-24 RSQ Arcade Systems: your floor plan, built (your words, 07:02 and 07:24; loads clean, not run in a map)

- **The ring** is more than half again as wide and has twenty rows of stands. It lies under the bar and the lounge, with glass over it in both.
- **The TVs** are in the lounge and the bowling room. The betting board hangs beside the bar's window.
- **Fewer guests** round the pool table. The punching bag is out. The knife switch, the gadget machine, the poker machine and the tombstone stand where you put them.
- **The tombstone breathes:** pale stone, gold letters that swell to white, a shaft of light standing on it.
- **QUIT** on the title. The episode and skill lists have the title's look, however long a pack makes them.
- **Everything sits where it should:** drinks, coasters, ashtrays, the register, the pool balls, the puck, the claw's prizes and the guests' seats. The engine draws models shorter than they are made, and half the room had not allowed for it.
- **The question ball** comes in right in front of you, hops, then floats to its place under a shaft of light. Left alone, it calls again.
- **Into the dark:** at the end of a hallway everything goes black round you for a moment before you go on.
- **Fixed:** New Route in the break room, a letter key on the title, a missing map, the slab in the hallway fight and Gun Bonsai's Elemental upgrades no longer stop the game or lock you in. The route is saved to
  disk as you go. Passwords work right after starting. Gadgets cannot be pulled out of the machine for free. Running, turning or closing a menu no longer counts as a punch.

## 2026-12-24 RSQ Gadgets: rebuilt, and every one of them is used up (your words, 04:50 to 06:00; run on the rig, not worn)

- **Nothing recharges.** A sentry is one magazine, a pad is one jump, a ball is one throw, a beacon is one marine. Spent, the mesh itself burns away (FX Lab's fire).
- **Hands:** set a thing down right under your hand; a grip takes it back with what is left in it; the ammo pouch puts it back on the wheel.
- **Mines stick** to floors, walls, ceilings and monsters. Alt fire sets them all off.
- **Smack a sentry** and it goes into overdrive until it is empty. **Punch the shield** and the wall flies at them. **Blow up the decoy** in the crowd. **Point** and the swarm goes there.
- Three of each once, at a new game. Monsters and maps leave none.

## 2026-12-23 RSQ Arcade Systems: life in the lounge (your words, 14:27 to 15:04; loads clean, not run in a map)

- **The animals:** a lost soul that naps on the pool light and can be petted; a pinky asleep by the couch; a cacodemon at the window watching the cars; a tiny spider that steals peanuts off the bar.
- **The guests:** a high-five on a strike, a slump on a gutter ball; two dancing at the jukebox on the beat of the song; a mancubus stuck in a chair too small for him.
- **Small things:** coasters, wet rings, popcorn, crooked pictures of our own rooms, bowling shoes on a rack, chalk dust, coats on hooks. Most can be picked up.
- **The bowling walls** are neon: a ball and plain pins that breathe. The lanes and the alleys are OTEX's wood.

## 2026-12-23 RSQ Arcade Systems: the lounge, bowling, ski ball, poker, the window (your words, 12:06 to 12:52; loads clean together, not run in a map)

- **The bar opens into a lounge**, with rounded corners, hanging lamps and a window on a highway: your Highway 95 voxel cars, sky, haze and street lamps. The hour goes on with the route, and its light falls on the floor. What stands past the road is left empty.
- **Bowling**, four lanes, ten frames, real pins and a real hook, two of the evening's monsters on a lane. **Ski ball**, four alleys, nine balls.
- **The poker machine:** five card draw with the monsters on the cards.
- **The gun kiosk:** both guns he holds, turning; one upgrade sold for a pick of three others, 100 gold, doubling for that gun on that route. **The gadget machine** in the old drinks machine's place. **The switch** by the red hall: monsters one color up for nothing, down for 150.
- Ashtrays with a cigarette he can smoke, wall fans, low talk among the guests, shaken and garnished drinks, now and then a machine out of order or somebody already at it.
- Ceilings and the far ends of the halls go to black, by RSQ Glow In The Dark when it is loaded.
- RSQ Gun Bonsai VR: no free Respec on a route (its own row, on). RSQ Gadgets: no starting three of each on a route. RSQ Miniboss: answers the switch. RSQ Glow In The Dark: a map can ask for a black ceiling.

## 2026-12-23 RSQ Arcade Systems: random hallways, eight save slots, the poster wall (your words, 12:50, 12:58 and 13:38; loads clean, not run)

- **Random hallways.** About one time in five (its own row in the options), a hallway leads somewhere else first. The first of them: WARNING, a red hall, then a round chamber with cover, ledges and six gates; 15 seconds, four waves sized to the map you chose, gadgets, health and ammo dropped in; then on to your map with 150 gold and more. RSQ Miniboss keeps its Bosses out of it: use both new packs.
- **Memory card:** slap it and eight slots open beside it. Slap an empty one to save, hold a hand on a full one to write over it, pull one out to load it. Real saves, no menu.
- **The route map** is a wall of fifteen posters, each made on the spot from the map itself. The bestiary's binder moved to the south end of that wall.

## 2026-12-23 RSQ Arcade Systems: the start (your words, 13:14 to 13:28; loads clean, not run)

- Switched on: a second and a half of static, scrambled pieces of our own game and letters all over, with the noise to go with it; black, three dots one after another; then the music starts and the check sum page comes up (its numbers are true sums of the maps you have loaded, its first date is now); black, our splash, the main menu. A press skips it. Once a session.
- A page of your own after the check sum: put a picture at `graphics/rsqas/title/RQPAGE.png` in any pack loaded after this one. No picture, no page.

## 2026-12-23 RSQ Arcade Systems: pool, shot for shot; RSQ Grenade, RSQ Miniboss: the last white-maker effects (your words, 12:01 and 12:05; the shots run on the rig)

- **The whole stick counts now**, not only its way along the cloth. Raise the butt and strike the ball on one side: it curves. Strike down hard: it hops, over another ball or off the table. A ball off the table rolls across the floor, is a foul, and is put back; the eight off the table loses.
- **A slow frame no longer spoils a shot.** A hand that stood still for a frame and then leapt was read as a shot several times too hard, or as none.
- Run with a hand moved every tic: straight, soft, one-handed, follow, draw, side off a cushion either way, slip off the edge, three pots in the corner (one with shaking hands): all as they should be.
- Grenade's one-tic white body flash and Miniboss's creep trails no longer turn the sprites and models after them white.

## 2026-12-23 RSQ Monsters and Visual Rewards: the effects that turned things white (your word, 12:01; loads clean, not run in a map)

- The same engine fault as the break room's white boxes: a solid flat-colour effect makes the solid sprites and models drawn after it plain white or gray. All 47 such effects of RSQ Monsters, its hit flash, and Visual Rewards' monster silhouette are now drawn a hair see-through, which does not set it off. Their colour, and how long each lasts, are kept.
- For the next one who writes an effect here: `RenderStyle "Stencil"` is still what you write; `Monsters/zscript/monsters/RS_Solid.zs` puts it right as it enters the map, and its FadeOut / FadeIn are used in place of the engine's.

## 2026-12-23 RSQ Arcade Systems: your hands stay on what they hold; white boxes gone (your words, 09:25 to 11:48; run six times on the rig, not headset tested)

- **Hands.** On the hockey paddle, the claw's stick, the pool cue (both hands), the cue ball, the radio's knobs and a glass, the hand you see closes round the thing and stays on it, and the gun in that hand is put away until you let go. It needs the newest avatar (Vanilla Doom VR Body Test 2); without it the machines work and the hands are as before.
- **The trigger takes hold too.** QuestZDoom does not tell any mod about the gun hand's grip in its default buttons, so that hand could not take hold of anything. On a thing it can take, the trigger grabs and does not fire.
- **Every machine read your hands turned 90 degrees to the right**, up and down swapped. Fixed: hockey, claw, pool, bar, bets, radio, route map, memory card.
- **White boxes** over the map board, the betting board and the radio: an engine fault set off by the fighters' black outlines. Gone.
- **Nobody stands in the green and red tunnels.** The dead lie in the purple and the rainbow one only.

## 2026-12-23 RSQ Arcade Systems: a new game starts the first time; the title keeps its own music (your words, 09:02; loads clean, not run in a map)

- A new game begun from the title had the main menu put back over it, which paused it: Corruption Cards never dealt until you started a second one. The menu now stays away.
- The title's song is put back at once if SynthDoom or any other mod starts its own there.
- RSQ Corruption Cards (your patched pack, sent to you, not in this repo): it no longer deals in the break room or counts it toward your streak.

## 2026-12-23 The XMVE tier lights pack says what it is for (your yes, 12:14)

- `RSQ_TierLights_FIELD_EXPERIMENTAL.pk3` is now **`RSQ_TierLights_BDXM_FIELD_EXPERIMENTAL.pk3`**. Same pack, byte for byte; only the name changed. It lights the Brutal Doom and XMVE tier monsters and goes with the `RSQ_BDXMTiers_` packs.
- `RSQ_TierLights_Babel_FIELD_EXPERIMENTAL.pk3` is unchanged and goes with the `RSQ_BabelTiers_` packs.
- Your launcher list needs the one line changed to the new name. The copy under the old name in your folders is the same pack and can be deleted.

## 2026-12-23 The first real fight in your full load order (launch 19 of your 20; rig only)

- Run without Corruption Cards, whose mode chooser had frozen the player and covered the view in every earlier full-order check. This time the player fired for the whole fight.
- Clean: 40 monsters, the fight, the Saber and the Whip drawn and swung, the Wheel's tool cards and its ring, 22 menus, a save, the next map, a save. No script abort.
- Seen in the pictures (`design/rigcheck_2026-12-23/`): the fight with the lighting on; your Castlevania whip in the full order; the saber's blade and hilt; the ShieldSaw card putting the shield on your arm; a flare from the Flare card; the ring open.
- Gore Light Simple against Full, same frozen scene: I can see no difference in the gore on the floor.
- Not seen: gore under Darkness (the setting did not darken the room on the rig), Grenade's Blast Quality (my barrel never blew), the Saber's trails on either setting (too short-lived for the rig's frame rate), the flashlight card.
- Load time, measured clean: 20 seconds from launch to map on the rig. All the lists together are 3.2 of those; the lighting's lists at most about 1.3. Splitting the light lists would save about a second at best, so they stay as they are.

## 2026-12-23 The lighting: Gore Light, Simple or Full (your yes of 12-22 23:27; loads and runs on the rig, the look not seen)

- New row on the lighting's menu, above Soft Room Light: **Gore Light: Simple / Full.** It ships on Simple.
- **Simple:** blood, gibs and bodies in pieces keep the room's light, take the lamps' light as the floor under them has it, and are lit by your flashlight, flares, shots and blasts. Darkness, dust and smoke work on them in full, so gore does not glow in a darkened room. That was the trick you asked for.
- **What Simple leaves out:** a pool's glow and the soft room light on a piece, the sky's light through a door or window, and the lamps' fall-off with height (a piece in the air is lit like the floor below it).
- **Full:** gore is lit like every other sprite, as today.
- It covers 2,871 of the 22,348 lit sprites: the gore folders of Brutal Doom 22 and XMVE. RSQ Droplets' blood is not in the lighting and stays as it is.
- Why: a fight stacks gore in layers, and every pixel of every layer paid for the whole light. Simple drops roughly half of that work on a gore pixel. Not timed, not seen.
- Launched once at 07:45 in your full load order: it loads, the gore shader compiles and Brutal Doom's blood is drawn through it, two maps and two saves with no abort. Simple against Full was NOT seen: Corruption Cards' mode chooser covered the view in that launch.

## 2026-12-23 RSQ Wheel: your tools on the items ring, and less baggage (your cards; loads and runs on the rig, the cards are given, only the ShieldSaw's was seen working)

- **Flashlight, Flare Gun and ShieldSaw are cards on the items ring.** Take a card and the tool comes into your off hand, exactly as its own grip or button does; take it again and it goes away (the ShieldSaw is also called home while it flies). The Flare Gun card's number is your flares. New row: Tools on the Items Ring, on.
- Nothing in RSQ FnF or RSQ ShieldSaw changed, and each still has its own grip and key. Taking them off the body is the Avatar session's (a note is in `design/`).
- **Support for mods you have no sets for is out:** DoomRL Arsenal, Doomablo, Pandemonia with Anarchy and Insurrection, Guncaster, MetaDoom, BorderDoom, Combined Arms, Doom Infinite, Final Doomer, Lithium, and the Model Swapper's page. It had been switched off since November 9. LegenDoom's rarity and effects rows stay. Their weapons are still ordinary weapons to the Wheel.
- With it went 14 hidden settings and about 5,400 lines of the Wheel's script. It is all in the repo's history for the day you make sets.
- This is a large cut in the ring's code. It loads and its menus open in your full load order; the ring itself was not opened in that launch.

## 2026-12-23 RSQ Saber: trails two ways, for you to compare (your card; loads and runs on the rig, the trails not seen)

- New row on Test and Debug: **Trails: Specks / Glows.** Specks (the default) draws a swing's trail and a bolt's trail with the engine's own particles wearing the same glow picture, so no object is made for each blob. Glows is the old way.
- Known differences on Specks: in slow motion a speck fades with the world (a glow kept real time), and it shrinks by a fixed step. How alike they look is for your eye.

## 2026-12-23 RSQ Arcade Systems: hidden routes, continues, the tombstone, the demo (your words, 06:48 to 08:29; loads clean, not run in a map)

- **Hidden routes.** Leave a map with every secret found, or by its secret exit, and a recolored megasphere with a "?" floats in the break room. Smack it: "Found all Secrets!" or "Secret exit found!", a wall sinks, and a rainbow hall leads to up to three secret maps out of everything loaded. It is a detour; the route waits. The dead lie in the two halls, none in your room.
- **Continues.** A new game has 1 life and 1 continue. Using one puts you back in the break room with 2 lives, in RSQ Score's life boxes. With none left it is GAME OVER.
- **The tombstone.** Captain J's straight stone from RSQ Graveyard, in voxels. "-1000G" over it; smack it and it turns gold, says "+1 CONTINUE!", and your marine rises out from under it in a column of light. The price doubles each time on a route. A small gold stone stands beside it for each continue you hold.
- **CREDITS on the title** is now the real count of your continues.
- **The demo.** The title left alone for 30 seconds shows the ranking, then the staff roll, then the menu. Any press ends it.
- **The memory card** is always happy.

## 2026-12-23 RSQ Whip is your Castlevania whip, the holy chain (your word, 05:00; rig-run, not headset tested)

- The whip in your hand is RSQ Castlevania's whip at its top level, taken from your repo and not redrawn: the glowing chain, the morning star, the handle with its lit jewels, the wrist strap that swings. The Series' own hand holds it. Its pictures are at the size of Castlevania's light pack, the one you wore.
- **Hold the trigger** and the chain runs out; let go and it coils back. The chain is the weapon: crack it and whatever the tip is at takes the blow, harder the faster the tip went. Castlevania's numbers, all of them: a full crack 256, a perfect one 384 with the world held for a moment, the chain 2.7 m long.
- **The moving chain cuts** what it runs into, 64 to 256 by its speed, with the chain's own hit sounds from your copy of the Castlevania game.
- **Twirl it** and it is a shield. In the Series it stops monsters' shots (your words: "if you swing slow it deflects but if you swing faster it will return to sender"): spun slowly a shot is knocked aside, spun fast it goes back at whoever fired it. The line between slow and fast is my number, set from two rig runs.
- Five new rows on RSQ Whip's page, all on: Real Whip, Speed a Crack Needs, Twirl It as a Shield, Perfect Crack Holds the World, Hum and Kick in the Hand. Real Whip off gives moves read from your hand instead: the Wide Swing, the Ground Crack, and Castlevania's Forward Lash.
- It still strikes monsters only, and a barrel is still RSQ Melee's to launch.
- **Heavier to draw:** about 423,000 triangles (handle 247,004, 25 chain pieces of 4,032, the star 75,136) against about 600 before. Not timed.
- **Not changed:** the whip at your hip is still the old leather coil.
- On the rig: a hard lash took 256 off a Baron; fireballs at a fast spin were sent back, at a slow spin knocked aside; coiled and still the whip sleeps (0.04 ms a tic against 0.3 to 0.4 awake on that machine). Not run: the perfect crack, Real Whip off. Nobody has held it.

## 2026-12-23 The rewrite, mod by mod (work order items 3 to 17 and your card answers; written 12-22 23:38 to 12-23 03:00; run once on the rig in your full load order, not headset tested, nothing timed)

What you can see or switch comes first in each mod. "Nothing to see" means the mod does less work and should play exactly as before. No score, price or damage number was changed.

**New switches, all ON as you ordered (each has a tooltip):**
- RSQ SlowMo: Wakes Only In View. RSQ Monsters: Painted Art Only In View. RSQ Visual Rewards: Resting Bits Sleep, Reuse Bar Parts. RSQ Gun Cards: Whole-Word Labels. RSQ Ballistics: True Bullets (Off, Simple, True; ships True).
- RSQ Grenade: Blast Quality, the first row of its menu (Cheap, Fancy; ships Fancy, your pick).

**RSQ Miniboss (item 3).** Nothing to see.
- With no fight on, the fight, camping and teleport parts are not run at all.
- LegenDoom legendaries are watched in one pass instead of one watcher per monster.
- A champion's shot learns its shooter's powers in one look instead of up to seven.
- The kiosk skips its hand and card work while it is shut. Its lights and turning guns keep moving.
- Champions' settings are read when they change, not every monster.

**RSQ Score (item 4).** Nothing to see.
- One record of a blow and one of a kill, shared by every part of Score.
- Tool and tag names are worked out once and kept.
- 67 of the 161 bonuses are skipped at once when the kind of kill cannot be theirs. The other 94 are asked as before, in the same order.
- The head-shot check, its late bonus and the crit roll stay separate (your answer).

**RSQ Monsters (item 5).**
- Painted Art Only In View: a colored monster behind you and more than 256 units away keeps the picture it has until you turn.
- One listener for a monster's birth instead of four. Monsters with no color cost less each tic.
- The kit stays on every monster (your answer).

**RSQ Visual Rewards (item 5).**
- Resting Bits Sleep: a bit lying still is parked and visited at most every 4 tics. It can still be touched, grabbed and flown to you. Worst case it reaches you 4 tics later.
- Reuse Bar Parts: a bar's parts are kept and handed to the next bar instead of made new.

**RSQ SlowMo (item 6).**
- The hitch twice a second is gone: the walk over everything in the level is spread over 17 tics. The one full look when a slow motion starts stays.
- Wakes Only In View: a slowed shot's trail is made only in front of you or close by.
- A sound's pitch is checked half as often. A sound that starts in slow motion may play at normal pitch for up to a quarter second.
- Eight listeners became three.

**RSQ Gun Cards (item 7).**
- Whole-Word Labels: MAG, AMMO, RELOAD, RESERVE, LAUNCHER, GOLD, MODE, GRENADES and KILLS are each one baked piece instead of a letter a layer. A letter can sit up to 0.23 mm off where it was on the wrist. Every old voxel is byte for byte as it was.
- While the wrist card is up, its numbers are compared as numbers; the text is written only when something changed.

**The mods tell instead of being asked (your answer 8).** Nothing to see.
- The Saber and the ShieldSaw tell Score about blocks, perfect blocks, pulls and grips. The Saber, the ShieldSaw, the Whip and Gun Bonsai VR's stun tell Visual Rewards about marks on bars.
- The Grapple and the Wheel tell Melee when they are busy.
- Each mod still works alone: with the other one missing or older, it asks as before.

**RSQ Laser Sight (item 8).**
- The arc and the spread ring are out, with their seven settings and menu rows and their art (your answers). A save made with them on still loads.
- The off-hand gun list is read once a gun, not every tic.

**RSQ Gun Bonsai VR (item 9).** Nothing to see.
- Only the 11 upgrades that do something each tic are called each tic; the other 55 are left alone.
- A stunned monster that is also frozen keeps its star.
- Letter widths on the gauges, dying-body names and a burst's parent shot are each worked out once and kept.

**RSQ Optimization (item 10).** Nothing to see.
- One answer per kind of thing at its birth, for both the gore takeover and the bullet look, from one listener instead of two.
- The gore pieces stay as separate scripts (your second answer: leave it), so old saves keep loading.

**RSQ Wheel (item 11).** Nothing to see.
- The ring's one 11,534-line script is seven files by job. Moved, not rewritten.
- Gun stats are found by the gun in hand instead of five searches a hit.
- Settings read with the ring closed are found once.

**RSQ ShieldSaw (item 12).** Nothing to see.
- With the shield put away and no disc flying, the mod is asleep. Drawing it in the middle of incoming fire picks up the shots already in the air.

**RSQ Grenade (item 13).**
- Blast Quality. Fancy is the look you know. Cheap draws the fire bloom, embers and slime, lava, blood and water debris as specks, and counts the rocket blast's light toward the 8. On Cheap a speck is a square, wears a plain tint and does not bounce.
- One ceiling measure a blast instead of one a layer. One listener for births instead of three.

**RSQ Whip (item 14).** Replaced the same morning by your Castlevania whip (entry above). Kept from this item: the whip checks only walls near it, and both hands travel in one message (90 a second, as you chose).

**RSQ Flash and Flare (item 15).**
- Show Cone and Beam Hotspot are on by default (your card). A setup that had them off is turned on once.
- A flare at rest that nobody can see makes no flame, sparks or smoke. Its light stays.
- The beam and the flares are handed to the lighting as an object, not as text. The battery's token is found once.

**RSQ Saber (item 16).**
- 1,920 hilt and glow pictures that nothing asks for are out of the pack (3,360 down to 1,440). Written blind: if a hilt is missing on any draw, ignition, holster or on the hip, tell me which.
- A holstered saber rests. Its first swing after a draw starts clean.
- The script is in its five parts (saber, blade, thrown, force, remote). Moved, not rewritten.

**The small ones (item 17).**
- RSQ PlayLog: its switch goes back to Off once.
- RSQ Grapple: the chain's links are drawn a cheaper way. Written blind: look at the chain from above and below.
- RSQ Graveyard: the stones read their settings once a second between them, not each stone.
- RSQ Environment: the next sky is loaded a little before it is needed, so the change should not hitch.
- RSQ Droplets: one question to Babel a kind of thing, kept.

**RSQ Ballistics: True Bullets has one home.** Off, Simple, True. It flies every shot of yours, your sentry's and your marine's. It stands down while a weapon set flies its own. Your own True Bullets no longer stop at your own shield's wall.

**One throw reader.** One copy watches your hands for throws and tells the others (Grenade, Flash and Flare, ShieldSaw, Saber, Distance Grab, Melee). Each mod still works alone. The weapon sets and BD22 VR Reloaded keep their own.

**RSQ Gadgets** is parked on your word. It starts you with three of each.

## 2026-12-23 Last night's rewrite runs (17 engine launches of your 20; rig only)

- Everything written after 23:38 on 12-22 (the work order's items 3 to 17, True Bullets' one home in RSQ Ballistics, the one throw reader, the small card answers) was built and run for the first time: your real load order on Maps of Chaos, 40 monsters, every menu, a save, the next map, a save. No script abort.
- It took fixing ten slips that stopped packs from loading and one crash in RSQ Score in the first fight (a kept list was read before its first row was counted).
- RSQ Ballistics' new setting is `rsqbl_true_bullets` (True Bullets: Off, Simple, True).
- Checked the same way with RSQ Avatar loaded in place of RSQ Tactical Rig (your rule of 06:33) and with the other session's RSQ Environment, RSQ Gun Bonsai VR and RSQ Glow In The Dark.
- This shows nothing breaks. It does not show that each change does what it was written for, and nothing was timed.
- Each mod's own changes are listed mod by mod in the next entry; the working detail is in `design/REBUILD_LOG.md`.

## 2026-12-22 Tier lights: one file for each tier set (your word, 23:27; a list split, nothing run)

- `RSQ_TierLights_FIELD_EXPERIMENTAL.pk3` (the one you load) now lists only the BDXM tiers' monster pictures. The 4,956 "nonexistent texture" lines at every start are gone: they were the Babel tiers' pictures.
- New: `RSQ_TierLights_Babel_FIELD_EXPERIMENTAL.pk3`, the same for the Babel tier packs. Load the one that goes with your tier packs, not both.
- No line was changed, only sorted into the two files; the shader is the same file in both. Nothing changes in play.

## 2026-12-22 Subtlelights and Bloom Boost are inside RSQ Environment (your word, 22:49; one rig batch on your real load order, not headset tested)

- **Subtlelights** (`3.02-Environmental_Subtlelights.pk3`): its light file is in RSQ Environment whole and unchanged. The same smaller, softer lights on Doom's own shots, torches, lamps and pickups. No switch, as it had none.
- **Bloom Boost** (`3.01-Environmental_BloomBoost.pk3`): rebuilt. The same two screen passes and the same sums, so the same glow at the same slider values. The old mod found eight settings by name and re-sent six numbers to the shaders every tic; now the sliders feed the shaders themselves and no script runs.
- **What you might gain:** with its three sliders at their defaults Bloom Boost changes nothing in the picture, but the old mod still ran both full-screen passes on each eye every frame. The built-in one runs them only while a slider is off its default.
- New rows: Bloom Boost and Engine Bloom on RSQ Environment's page; Bloom Boost Gamma, Contrast, Brightness and Engine Bloom Amount on Test and Debug. They start at Bloom Boost's own defaults: **if you had moved the old sliders, set them again.**
- Both old pk3s may stay in the load order or come out. While the old Bloom Boost is loaded the built-in one stands down. A game saved with the old Bloom Boost loaded loads only while that pk3 is still there (as with LiveReverb): finish those saves, then take it out.
- In both packs: `RSQ_Environment_FIELD_EXPERIMENTAL.pk3` (the one you load) and `RSQ_Environment.pk3`. The FIELD pack also has the kept list of open-sky sectors from earlier tonight, which until now was only in the plain pack.
- Neither old pk3 names its author: still to be credited.
- **RSQ Miniboss** (your card, "Remove the two hidden"): the clean-up for saves made before November 17 is out; in a save that old, monsters the greed rule enraged stay fast. The old wrist quad STAYS: it is what draws the Start Fight card when your off hand holds no weapon, so it is not a leftover.
- Not tried: the glow itself (the rig cannot show it to me; the passes were switched on there and the game ran on), the headset.

## 2026-12-22 RSQ Gun Bonsai VR is ONE pack now: Gun Bonsai 0.10.6 is inside it (your word, 22:29; rig-run on your doom2.wad, not headset tested)

- `RSQ_GunBonsaiVR.pk3` now holds Gun Bonsai 0.10.6 itself (your own `4.01-GunBonsai-0.10.6.pk3`, byte for byte) with the VR patch laid over it. **Take `4.01-GunBonsai-0.10.6.pk3` out of your load order and load only `RSQ_GunBonsaiVR.pk3`.** With both loaded the game stops (every class would be there twice).
- Nothing of either was changed to do it: the same scripts, menus, settings and names. A save made with the two separate packs loads on the one pack.
- ToxicFrog's licence and his README, changelog and notes are in the pack (`COPYING.GunBonsai.md`, `README.GunBonsai.md`, ...).
- Also by your word: NO GRAY VOXELS (you looked, 22:29). The twelve "redraw the tinted effect" calls in the reports are dropped; those effects stay exactly as they are.

## 2026-12-22 RSQ Melee: the Boxing Gloves leftover is out (your answer, 21:35; rig-run on your doom2.wad, not headset tested)

- The separate "Boxing Gloves" switch had been out of the game since 12-15 (no menu row, the code held it off), but its setting `rsqml_boxing` and its path were still in the pack. Both are gone. Slappers Only wears the gloves as before. Nothing changes in play.
- Also today, by your answer: Gun Bonsai VR's effects list stays (asked properly this time: "Keep it").

## 2026-12-22 RSQ Avatar and RSQ Tactical Rig: put back exactly as they were (my mistake of 17:59)

- This evening's "fewer draws" push (719e4c1c8) also joined the surfaces of the eight plain-Doom gun models in Avatar and in Tactical Rig and rebuilt both packs. Avatar is another session's work in progress and Tactical Rig is not to be touched. The sixteen models and both packs are back, byte for byte, at what they were before that push. The pictures were the same either way; nothing else of that push is undone (ShieldSaw, Saber, Flash and Flare).

## 2026-12-22 The small ones (order item 17): Graveyard and Environment (rig-run on your doom2.wad, not headset tested)

- **RSQ Graveyard.** Every stone looked up a test switch by name every tic, and it is never on. It reads its kept copy now.
- **RSQ Environment.** The day's light looked at every sector of the map every 8th tic to pass over the closed ones. It keeps a list of the open-sky sectors now, made again when a sector opens or closes. On a big map that tic costs what its open sky costs. The same sectors get the same light. (Only the two changed scripts went into the shipped pack; the source folder also holds sky-shader files that belong to the experimental pack, and those stayed out.)
- **RSQ Droplets: tried and NOT shipped.** With Brutal Doom's blood, every drop's flight is traced and thrown away unless it meets a wall (about 8 traces a hit on the rig). I wrote a test that skips the flights when no wall is in reach, with a proof copy: it never made a wrong skip, but it almost never found room to skip either: on two outdoor Doom 2 maps 20 and 1 of 289 places had no wall near. It would cost more than it saves. Taken back out. The real gain there is your call 1 (one spray a monster a tic, not one a pellet).
- Not built, next to nothing: PlayLog's switch scope, Droplets' Babel question, the stones' settings once a second. Grapple's links as lighter objects need a look in the headset: a question for you later.

## 2026-12-22 RSQ Saber: the four unused picture sets are out (your yes in the order, item 16; rig-run on your doom2.wad, not headset tested)

- Sets S (the old solid tube) and L, M, N (hilts with a stub of blade) were never drawn: the code has only ever asked for K (hilt) and G (glow) since 10-01. Out in one step: 6,720 picture files, 800 of 1,370 model blocks, three stub models. The pack went from 11.0 MB and about 10,500 files to 7.8 MB and 3,814; the game has 800 fewer model blocks to read at every start.
- Nothing to see: what the saber draws is unchanged.
- Kept on purpose: the 320 names of those sets stay registered (names only, no files). Taking them out would renumber every sprite after them, in this mod and every mod loaded after it, and could make an old save draw wrong pictures.
- Not done here: Tactical Rig's generated pose list still has 640 dead lines for those sets. It is made by a tool that needs your Brutal Doom packs and a game dump; it is harmless until that tool is run again.

## 2026-12-22 RSQ Visual Rewards: "Only What I Fight", an option, off (your word, 20:07; rig-run, NOT seen working)

- New row on the Health Bars page, under "Only Where I Aim": **Only What I Fight**. On, a bar is drawn only over a monster you aim at, one you hit or that hit you in the last 5 seconds, and over Bosses, champions and marked monsters (crown, chain link, gem) and a DOWN target. Every other hurt monster's bar is hidden until you fight it.
- Nothing new is drawn: the same bars (ColdCite's), the same icons, the same words (KICK, BOOM and the rest stay). Off, the game is as before.
- "Nearest 24 Only" still works on top of it as the cap.
- The rig batch shows it loads, runs, saves and loads an old save. It does NOT show the rule working: the rig's camera did not frame the bars. Switch it on in the headset to see it.

## 2026-12-22 RSQ ShieldSaw: the shield-on-your-body part is out (your answer, 19:58; rig-run on your doom2.wad, not headset tested)

- The mounted shield (back, neck, shoulder) could not be switched on since 11-27, yet every tic it reset a flag, placed a hidden shield at your waist and read five settings. That code is gone, with its last 12 settings: `ssq_show`, `ssq_back_yaw`, `ssq_back_pitch`, `ssq_back_roll`, `ssq_mount_scale`, `ssq_back_fwd`, `ssq_back_up`, `ssq_back_reach`, `ssq_neck_fwd`, `ssq_neck_up`, `ssq_neck_reach`, `ssq_body_hands`. None had a menu row. (The other 14 of the report's 26 were already gone.) Nothing to see: a shield that is away is nowhere, as before.
- Left alone on purpose: the body direction is still kept every tic (the shield in your hand needs it, and stopping it while away would change where "forward" is when you draw); `ssq_lock_input` (it is the ring-painting input, not part of the body).
- Old saves load.

## 2026-12-22 RSQ Whip sleeps while coiled and still (your answer, 19:52); Optimization: trigger lines near the bullet (rig-run on your doom2.wad, not headset tested)

- **RSQ Whip.** Once the whip is back in its coil, the tip has stopped and the handle has not moved, it no longer re-works its rope, sweeps for walls and re-places its 26 parts every tic. It wakes the tic your hand moves about 4 mm, or the moment a wind-up or swing begins. A hand that walks or turns is never asleep. On the rig, held still: asleep 62 to 70 of every 70 tics. The whip's Debug 3 line now counts it ("asleep N whip-tics").
- **RSQ Optimization.** On a map with more than 32 shot-triggered lines, a monster bullet tests only the lines of the blocks it passes, not every such line of the map. The same test, the same answer; a short list is still walked.
- Not built, they give next to nothing: Optimization's "one answer per class at spawn" (about 0.03 ms a tic), the Wheel's settings on change, shot records and mirror (0.01 to 0.02 ms a tic).

## 2026-12-22 RSQ Score: critical hits judged on your side (your answer, 19:41)

- You chose "Yes, on your side". Monsters no longer carry two crit items each; a monster carries one only from a stun to the end of that stun's cooldown. A crit's doubling is applied before a monster's own protection, not after: on protected monsters the crit damage may differ, on plain monsters it is the same.
- The same code that passed its rig batch earlier tonight. Not headset tested. Old saves load; the old items take themselves off.

## 2026-12-22 RSQ SlowMo: "Out Of Sight: Things Step" is on by default (your answer, 19:36)

- You chose "On by default". This is the same pack that passed its rig batch earlier tonight; only the default changed. Not headset tested. The row is in Slow Motion Options, Test and Debug.

## 2026-12-22 Put back: nothing that changes play or look is on unless you switch it on (your word, 19:29 and 19:30)

- **RSQ Score: critical hits are judged on the monster again**, exactly as before tonight. The player's-side version stays in git (commit 00c23e88c) until you answer that call.
- **RSQ Visual Rewards: 100 bits a death is the default again.** New row on the Kill Rewards page: "Most Bits a Death", 100 or 40. "Nearest 24 Only" is off by default again.
- **RSQ SlowMo: "Out Of Sight: Things Step" is off by default.** Off is the old way, tic for tic.
- Still in: Gun Bonsai VR's list of effect classes that are not looked up for gun credit (nothing to see, no number changed).
- One rig run on the full order: loads, a fight, a slow motion, a Baron's death at cap 100, the three menus, a save, the next map. No script error.

## 2026-12-22 Score, Gun Bonsai VR, Visual Rewards: three of your yeses of 18:55 (one rig batch, not headset tested)

- **RSQ Score: critical hits are judged on your side.** Every monster carried two items for crits from its birth, and the engine calls each one every tic. Now your own tracker judges each blow you deal, and a monster carries one item only from a stun to the end of that stun's cooldown. In the rig fight: 52 items on 26 monsters before, none at rest now. What changes: a crit's doubling is applied before a monster's own protection, not after; for a monster without protection, the same number. Old saves load; the old items take themselves off.
- **RSQ Gun Bonsai VR: effects go without an owner.** 46 named classes that can never hurt anything (casings, smoke, particles, shockwaves, trails, and base Brutal Doom's brass, case spawner, muzzle flash, far-fire sound and show tracer) are no longer looked up in the recent-shot list. The list is made by a tool from BD22 VR Reloaded's source (`GunBonsaiOffhandVR/tools/fxlist`); a class is named only if nothing in it, in what it inherits or in what it spawns can deal damage. Puffs are not on it: a puff carries a hitscan's credit.
- **RSQ Visual Rewards: one death throws at most 40 bits** (was 100). The rest ride as worth, each such bit drawn bigger; the total reward is the same. Seen on the rig: two Barons, 40 bit actors each.
- **RSQ Visual Rewards: Nearest 24 Only is on by default.** YOUR SAVED SETTING WINS over a new default: switch it on yourself once (Health Bars options, "Nearest 24 Only").
- Not shown by this batch: that a crit's numbers match the old ones blow for blow (a rig fight does not repeat exactly, old pack against old pack either), and Gun Bonsai's XP with Brutal Doom's own effects (Brutal Doom is not on the rig).

## 2026-12-22 RSQ SlowMo: out of your sight, things step instead of glide (your yes of 18:55; rig-proven, not headset tested)

- While time is slow, SlowMo visited every slowed thing every tic to hand it less speed, less gravity and longer frames, seen or not. Now a thing no player can see (behind you, or behind a wall) gets its own full values back and sits tics out by the engine's own counter: at a fifth of the speed it acts one tic in five. The engine does nothing for it on the tics it sits.
- What you look at is untouched. Within 192 units a thing always glides. Turn your head and a thing glides that same tic; a thing that comes round a corner glides within 4 tics. Missiles and charging things always glide. Hurt monsters always glide (Visual Rewards reads a hit-stop on their bars from the same counter).
- New row: Slow Motion Options, Test and Debug, "Out Of Sight: Things Step", On. Off is exactly the old way.
- A test copy watched a slowed fight with two half turns in the full load order: no thing sat a tic while a player could see it, no missile, charger or hurt monster sat, and after the slow motion every thing had its own speed and gravity back.
- Not tried: DOWN (a twentieth of the speed), two players, a big map's crowd. Steps 2 to 5 and 7 of the report give nothing or too little: see design/REBUILD_LOG.md.

## 2026-12-22 RSQ Gun Bonsai VR: "whose shot was that" asked once a hit (rig-proven, not headset tested)

- Every hit worked out which gun earned it three times over (damage, XP, kill), asking Distance Grab and Grapple by name each time; every shotgun pellet is a hit. Now the first answer serves all three.
- The same XP to the same gun: a test copy compared the kept answer with a fresh one on every hit of a fight with five guns: none differed.
- One thing does change, in the debug dump only (`netevent bonsai-debug,hands`): the resolver's "claimed" count is about half what it was, because a hit is counted once.

## 2026-12-22 RSQ Gun Cards: its settings are found once (rig-run, not headset tested)

- Its 24 settings were looked up by name every tic. Each is found once now and only read after that. Nothing to see.
- The wrist card drawn by models (your word of 11-15) is the real gain in this mod and is not built yet: it is shown to you first.

## 2026-12-22 RSQ Score: the HUD only draws (rig-proven, not headset tested)

- Every frame the Score HUD found its fonts and colors by name, looked for your tracker in your whole inventory, and made each bonus row's "+N" as text, twice. Now all of that is kept and made again only when the number behind it changes.
- The same words and pictures at the same places: a test copy compared every kept value with a fresh one on every frame of two fights (about 2,100 frames, 2,200 rows drawn, 5,700 letters): none differed.
- One spawn listener for the level in place of three. The crit listener keeps its own: it rolls dice, and moving it would change the order of the rolls.
- Not written yet: the one blow record, tools and tags as numbers, bonuses by kind of kill. See design/REBUILD_LOG.md, 12-22 evening.

## 2026-12-22 RSQ Miniboss: less work outside a fight, nothing to see (rig-run, not headset tested)

- **The director's "how many are after you"** looked at every thing within 1,536 units, all map long. Now it walks one kept list of the map's monsters. The same count; so does the "Too Busy" check before a Boss.
- **The meter** is no longer looked for in your whole inventory several times a tic.
- **Champions asked every second whether LegenDoom's library file is loaded**, which can walk the whole load order. Asked once a session now.
- The watcher on each monster in a map's first 3 seconds finds the legendary token's class once, not every tic. The wrist card's two angles are worked out only while the card can show.
- No economy number, setting or name changed. Not written yet: see design/REBUILD_LOG.md, 12-22 evening.

## 2026-12-22 RSQ Melee and RSQ Distance Grab: less work a tic, nothing to see or feel (rig-run, not headset tested)

- **Melee, doors:** the lines round each hand were searched every tic for a door. Now one wider look says "no door near", and nothing is searched until the hand has moved 48 units or a second has gone. Next to a door it works as before.
- **Melee:** Brutal Doom's two grenade tokens are no longer looked for in your whole inventory every tic. One spawn listener in place of four.
- **Distance Grab:** missiles are written down only while you carry something (the body shield); the moment a carry begins, the shots already in the air are found once. The burden token is no longer looked for every tic.
- No number, setting or name changed. Not written, each for your word: see design/REBUILD_LOG.md, 12-22 evening.

## 2026-12-22 RSQ ShieldSaw, RSQ Saber, RSQ FnF, stored guns: fewer draws, the same picture (rig-proven, not headset tested)

- The engine draws every surface of a model with a call of its own, once an eye. Surfaces that always wear the same skin are now one.
- **ShieldSaw in the hand: 23 draws an eye became 3** (the saw was 17 surfaces in one skin, the shield 5). **A saber: 11 became 7.** FnF's beam cone: 2 became 1.
- The stored guns of plain Doom (RSQ Avatar, RSQ Tactical Rig): 50 surfaces became 8. With Brutal Doom those guns are Brutal Doom VR's and are not touched.
- Nothing to see: the same triangles in the same order with the same skins. The ShieldSaw's pictures, three poses, old pack against new: every pixel the same. The saber's 10,957 skin lines: each surface wears what it wore.
- The tool is `tools/joinsurf.py` (`--list <mod>` shows what a mod's models cost; `--check` fails if something could still be joined).

## 2026-12-22 RSQ Avatar: two marines (rig-run, not headset tested)

- **Marine** in the menu: the Doom Slayer, or classic Doomguy (lillwasa's) in black gloves. It changes while you play.
- Blue armour, wounds, Shine, the holsters and the mirror work on both. The Slayer is as he was.
- With Brutal Doom the hands on the guns are still the Slayer's, whichever you are.

## 2026-12-22 RSQ Miniboss: the Boss bar redrawn for less (rig-run, not headset tested)

- Meant to look the same as before, at about a fifth of the time a frame (0.386 to 0.073 ms on the rig).
- Not looked at yet: more than five thralls, a Big Boss, a lost life. If a thrall's bar looks wrong at its end, say so.

## 2026-12-22 RSQ Avatar and RSQ Tactical Rig: what you wear keeps up with you (rig-run as a PC headset does it, not headset tested)

- Walking and running, the body, arms and holsters no longer trail a step behind you. That is what made the arms look short and the hands come off.
- On a PC headset the arms no longer shake: your own walking was counted twice.
- An arm never lets go of its hand, and it learns how long your arms are.
- The Doom Marine's bent wrist stays closed, in his own suit's ribbed cloth.
- The same in Little Mac's, Simon's, Jones's and B.J.'s packs.

## 2026-12-22 RSQ Arcade Systems: a new mod (rig-run, not headset tested)

- Five maps picked from whatever you have loaded, the easier one on the left and the harder one on the right after each. Maps played the
  normal way are not touched.
- The break room: both maps as holograms, the green, red and purple hallways, the route map on the wall, the memory card you slap to save.
- The radio: every music mod you have loaded is on it. Touch one or turn the knob, and it plays there and on the maps after.
- A title screen, a card at the start of each map, CONTINUE? in a ring of fire, GAME OVER, a ranking and the staff roll.

## 2026-12-22 RSQ Glow In The Dark: the lighting's scripts rebuilt (rig-run, not headset tested)

- Same picture, half the script time. The painter is told what changed instead of looking at everything 35 times a second; monsters'
  tint, the rooms' pulses, the sun through the windows and new ground are each worked out once, when something changed.
- Fixed: the light's memory grew for as long as a map was played, and with it every save.
- The old way of drawing lamp light is gone, and with it three rows: Surfaces Read The Light, and Light On Walls and Lit Stretches At
  Once, which did nothing without it. Lamp Brightness and Light On Floors now take effect at once, not on the next map.
- Load RSQ_GlowInTheDark, RSQ_TierLights and RSQ_Environment of the same day together. Old saves load.

## 2026-12-22 RSQ Environment takes in MTO Liquids, OpenWindows and LiveReverb; new bullet holes (rig-run, not headset tested)

- MTO Liquids by MObreck is in RSQ Environment whole: its own sprites, sounds, colors, floors and timing. New row: Liquid Splashes.
- Open Windows: the same windows open, and the row works in the middle of a map, both ways. A window that also stops monsters goes on
  stopping them. Openings under 40 units high stay shut.
- Room Echo: the room is measured by looking, not by firing eight invisible missiles twice a second; walls of stone, wood and metal
  sound different. RSQ SlowMo's Reverb When Down still keeps it for when you are DOWN. It needs Sound Engine Reverb on.
- The three old pk3s are not needed any more. A game saved with LiveReverb loads only while its pk3 is still there: finish those first.
- Bullet holes: no pale outline, never cut off straight, each at its own angle, size, width and shade, lit on the lower lip. With and
  without the lighting pack.
## 2026-12-22 RSQ Optimization: no game is left out (rig-run, not headset tested)

- Doom 64: Unseen Evil: 90% less game logic. Its burning sky was black in VR (the engine drops what the game draws into it); it burns now. New switch: Light Fire Sky.
- DN3DooM: 55% less at rest, 43% less in and after a fight. Its gibs, blood pools, items and head boxes rest.
- What you and the monsters carry no longer ticks. New switch: Sleep Carried Things.
- A gib or blood drop that rests only a moment is left alone: putting it to sleep cost more than it saved (Doom 64 Retribution's fights).
- "No use in ..." below was wrong for Unseen Evil and DN3DooM. Checked with one batched run a game, not tic by tic as the entry below.

## 2026-12-22 RSQ Optimization: 21 more games (rig-run, not headset tested)

- New: MeatGrinder, Paranoid, Duke Nukem 3D v6, DN3DooM, Shadow Warrior, Doom 64 Retribution, Unseen Evil, Brutal Doom 64, Hocus Doom, Pirate Doom 2,
  Combined Arms and Gaiden, DOOM Infinite, Doomablo, DoomRL Arsenal, Final Doomer, GMOTA, TTech, MetaDoom, ProDoomer, Blade of Agony.
- Most to gain (game logic): Paranoid 45% less at rest, 71% after a fight. Final Doomer 47% and 52%. TTech 37% and 40%. Combined Arms Gaiden 34% and 45%.
  MetaDoom 63% less after a fight, and the freeze when a whole map is gibbed at once goes from 61 to 17 ms a tic. Shadow Warrior 59%, ProDoomer 51% after a fight.
- No use in DN3DooM, DOOM Infinite, Doomablo, Unseen Evil and Doom 64 Retribution. MetaDoom's first seconds of a fight cost up to 1 ms more.
- Fixed: a blur sphere lying still stopped pulsing. Brutal Doom 21 and 64 got Brutal Doom 22's gore drawn over their own; they look like themselves now.
- Checked tic by tic against each game without it; every pickup taken; save, load and the next map. Not tested: the headset, Quest, netplay.

## 2026-12-22 RSQ Optimization: pickups sleep, and LegenDoom (rig-run, not headset tested)

- Pickups lying on the ground stop costing anything until they are taken (Park Still Things), in all the games not built on Brutal Doom.
  Wardusted now gains at rest too (12%), Ashes 2063 a third, Hard Reset 13%. Taking everything on a map gives exactly the same.
- LegenDoom 3.0 is known now. It costs little to begin with: 9 to 13% less.
- Not tested: the headset, Quest, netplay.

## 2026-12-22 The Wall Mirror, on all five bodies (rig-run, not headset tested)

- **Wall Mirror** (Your Body page, or bind the key): face a plain wall and pick it, and that wall is a real mirror, with depth, until you pick it
  again. Your whole 3D body is in it, with the guns in your hands and your hands on them. Any map. The old Mirror row is now called Floating Copy.
- What it showed, fixed: Simon and Little Mac had no irises in their eyes; their shoulders and Jones's were torn open; a scrap of collar floated by
  Jones's neck; B.J.'s wrist was a ball too big for his glove; the stand-in hand hung beside the arm's end on every body.
- A mirror draws the room twice while you look at it: take it down when you are done, on a Quest above all.

## 2026-12-22 The five bodies: both hands on a gun, trigger fingers, damage, shine (rig-run, not headset tested)

All five: the Doom Slayer, B.J. Blazkowicz, Indiana Jones, Simon Belmont, Little Mac. New rows on their Your Body page.

- **Both hands on a gun.** Hold the other hand's grip near the gun and the engine aims it with both hands, but it also stopped drawing that hand and its
  whole arm. The arm stays now, on all five. Little Mac's left glove no longer vanishes when the gloves are close.
- **B.J.'s left hand holds the front of each gun**, 30 of them: under the forend or tube, round a front handle, round the gun hand on a pistol. It
  rides the kick and the trench gun's pump. It also closes on each magazine, drum and tank as he reloads.
- **B.J.'s trigger finger pulls.** The Panzerfaust and Nebelwerfer are held from underneath.
- **B.J.'s fingers move** from hold to hold instead of jumping (Moving Fingers, on), a trial of Forge 2's one hand. The other bodies wait for a verdict from the
  headset.
- **Show Damage** (on): blood, cuts and dirt as your health drops, bruises on Little Mac; gone again as it rises.
- **Shine** (on): sweat, leather, metal and wet blood catch the light as you move. Off, no shader runs: try that if a Quest stutters.
- **The Slayer's arms in Brutal Doom** are drawn with his hands, every frame. Needs BD22 VR Reloaded 3.0.6.17 with the new RSQ_Avatar_BD22.
- Not tested: a headset, a Quest's speed, netplay. With a gun in each hand in Brutal Doom the arms are as they were.

## 2026-12-22 RSQ Optimization: light blood, resting idle monsters, sprites at their true size (rig-run, not headset tested)

- **Light Blood And Sparks** (new row, On): blood splashes and harmless acid you can see are light sprites, a close match. A fight all in
  front of you, which gained nothing before: Golden Souls 1 31% less game logic, Golden Souls 2 20% less. Aliens: no real change there.
- **Rest Idle Monsters** (new row, On): a monster that has noticed nobody, is far away and out of sight looks for you about four times a
  second. Aliens Eradication, whole map: 51% less at rest (was 38%), 48% less in a fight (was 34%).
- Every light sprite of the mod, Brutal Doom's sparks and blood drops too, was drawn smaller than the original (a small spark by
  29%). They have their true size now.
- Hard Reset still gains almost nothing, Wardusted only after a fight. Not tested: the headset, Quest, netplay.

## 2026-12-22 RSQ Optimization: the rebuild lane's changes are in main (rig-run, not headset tested)

- Owner: "yes, merge them". Its settings are kept across engines, and its chunk, death, paint and leftover changes, are now in the same
  pack as the work on the nine games. Rig-run together on six of them and Brutal Doom 22: no script error.

## 2026-12-22 RSQ Optimization: effects nobody sees are not made (rig-run, not headset tested)

Owner: "why didn't we change our parameters?" The rule that everything must be made exactly as the game makes it, seen or
not, is gone for the nine games not built on Brutal Doom.

- **Skip Unseen Effects** (new row, On): smoke, sparks, blood drops, rain and splashes no player could see are not made; rain
  makers, steam jets and beacons rest until you are near. Aliens Eradication, which gained nothing before: at rest 38 to
  51% less game logic, 35 to 39% less over a whole map's fight. The same fights in Castlevania and both Golden Souls: about 60%
  less.
- **Light Gun Smoke** (new row, On): Wardusted's shot smoke is 7 light sprites instead of 19 objects a shot; a little simpler
  up close. After a fight 46 to 51% less; at rest it still costs up to 0.1 ms more than without the mod.
- A fight that is all in front of you gains nothing from this. The numbers: Gore/docs/BUILD_AND_TOOLS.md.
- Not tested: the headset, Quest, netplay.

## 2026-12-22 The five bodies, continued: Jones, and B.J.'s hands (rig-run, not headset tested)

- Jones is on the standard: holsters for all his guns, his arms drawn with his guns every frame, and his arm goes where his other hand goes (the
  front of the gun, the magazine). His weapons' own checks pass.
- B.J.'s hand is closed on each of 21 guns, finger on the trigger; a gun in each hand is held by both hands. His magazines come from the
  pouch on his belt (Rig Pouch Only switches that off).
- The arm layer works for a gun that turns about a fixed point when it kicks.
- All five load with the whole series at once, no script error.
- The same day, for Simon: every light Castlevania pack until now had shrunk his skin to 512 x 256. It is full size in the new one.

## 2026-12-22 RSQ Tactical Rig beside Simon, B.J., Jones or Little Mac (rig-run, not headset tested)

- The game would not start with RSQ_TacticalRig.pk3 and one of those packs loaded together (since this morning's standard: 24
  of their holster settings still had the Rig's names). Fixed.
- With one of those bodies on, the Rig takes its own torso and helmet off and its holsters hang on that body. With the body
  switched off, or no such pack loaded, the Rig's torso is there as before.

## 2026-12-22 One standard for the five bodies (rig-run, not headset tested)

- RSQ Avatar is now the one source of the body and holsters for Little Mac, Simon Belmont, Jones and B.J. too.
  `Avatar/tools/port.py` writes their copies and says when one is out of date. Avatar/docs/STANDARD.md.
- Options: Holsters, Cigarettes and Keyring are on the front page. The Net Games row is gone (QuestZDoom has no netplay).
- With Holsters and Cigarettes off, nothing of the holsters runs but the body's heading.
- Every hand is closed at the wrist and every sleeve has a wrist in it.
- The arms can be drawn with what the hand holds, every frame, instead of 35 times a second (`Avatar/tools/armlayer.py`): on
  Simon first. No seam at the wrist or elbow, and no trailing when you swing or run.
- Simon, Little Mac and B.J.: the shading that came with their models as separate pictures is worked into their skins
  (`Avatar/tools/relief.py`). No cost in the game.
- Arms are never shorter than a person's for your eye height and stretch past full reach, so a sleeve no longer falls short
  of a hand held out.
- A gun with a true length in RSQTRFIT is never hung bigger than it is.

## 2026-12-22 RSQ Optimization: nine more games, and Brutal Doom 22 again (rig-run, not headset tested)

- **Castlevania: Simon's Destiny, Venturous, Wardusted, Golden Souls 1 and 2, Aliens Eradication, Ashes 2063, Afterglow and
  Hard Reset.** Most of what these games keep working on stands still. Trees, grass, wrecks, gibs and casings now sleep
  until something touches them, and torches and lanterns are shown their frames in groups. At rest the game logic takes
  about half the time in Castlevania, Venturous and both Golden Souls, a third less in Afterglow, a fifth less in 2063.
  Aliens Eradication and Hard Reset gain nothing that can be measured (repeated runs fall on both sides of zero);
  Wardusted gains after a fight (15 to 27%) and costs about 0.1 ms before and in it. Numbers: Gore/docs/BUILD_AND_TOOLS.md.
- **The old build made all of these a little slower**: it did Brutal Doom's bookkeeping without Brutal Doom. Gone.
- **Brutal Doom 22:** fresh blood no longer looks for your boots every tic from across the map, lamps are not asked again
  whether you see them while you stand still, and blinking lights are no longer checked as if they were lifts. After a
  fight on MAP15 the tic is 13 to 20% cheaper; at rest and in the fight it is the same within the noise.
- Switches: Park Still Things, Sleep Through Rests, Park Head Boxes (their tips now say so).
- Checked tic by tic, every object's picture and place, with the switches off and on: the same, but for the order of
  dice rolls and one-tic starts (the table is in BUILD_AND_TOOLS.md). Not tested: the headset, Quest, netplay.

## 2026-12-21 RSQ Avatar for BD22 VR Reloaded (add-on, rig-run, not headset tested)

- New `pk3/RSQ_Avatar_BD22.pk3`: BD22 VR Reloaded's guns in the Avatar's own hands. It carries the suit's hand in each
  of BD22's 138 hand frames under BD22's own model names, the suit's skin under BD22's hand skin's name, and a script
  that tells the Avatar where each hand's wrist is tic by tic. BD22 VR Reloaded is not changed. Avatar/bd22/README.md.
- `Avatar/tools/bd22_solve.py` reads BD22's hand frames back as data (palm placement and fifteen finger turns a frame;
  worst point 3.3 mm off); `tools/bake.py` writes the suit's hand in each; `tools/bd22_pack.py` builds and checks the pk3.
- RSQ Avatar: a new hook, `RSQAV_WristSource`, for a set whose hands move from tic to tic (Avatar/docs/FOR_WEAPON_SETS.md).
  With no such set loaded nothing changes. `pk3/RSQ_Avatar.pk3` rebuilt.
- Rig: 27 BD22 weapon classes cycled (both hands found for each), twelve looked at, the other hand brought to the rifle,
  left-handed play, two pistols, the pistol fired, the Avatar alone. No headset.
- The held hand's open wrist is closed with a lid (`tools/bake.py`): it showed the dark inside of the hand over the forearm.

## 2026-12-21 RSQ Avatar: the hand a gun draws

- **New: `models/rsqav/held_hand.md3`.** The engine draws a held weapon over everything in the world, so a hand that is
  a piece of the body can never show a finger in front of a gun. A weapon set now draws the suit's own gauntlet as one
  more model of each gun, and the body brings the forearm to its wrist and keeps its own hand piece for mirrors.
  Avatar/docs/FOR_WEAPON_SETS.md is rewritten around this; its first version told sets to do the opposite.
- **The hands sit at Forge2's seat on the controller** (they were 7 cm back and 4 down from it, by eye). Palm Forward
  and Palm Up now start at 0 and only tune.
- **A gun's grip is fitted to the suit's longer fingers** when it is baked; the five standing poses are as they were.
- Rig: empty hands, and a test gun in each hand drawing the held hand. Not tested: the headset, Quest, netplay, any
  real weapon set.
- The copies of the Avatar in RSQ_Castlevania, SuperPunchOut and RSQ_Jones are not updated by this; each has its own
  port script, which will say so the next time it is run.

## 2026-12-21 RSQ Avatar: a whole body (owner: "we will use this as our new TacticalRig ... let's call this RSQ_Avatar")

- **New pk3, RSQ_Avatar.pk3.** A torso, arms from your shoulders to your hands, the suit's own gauntlet hands, legs that
  bend and step, and a head in mirrors, worked out every tic from the headset and the two controllers. Stock QuestZDoom
  17.3, script and lumps only.
- **It has RSQ Tactical Rig built in**, worn on this body. Load it instead of RSQ_TacticalRig.pk3, never beside it.
  RSQ_TacticalRig.pk3 is still built and still works alone; one line was added to it (the body service answers the
  head's pitch).
- Its own hands, bent by the FBX hand's pose data (open, relax, grip, fist, point). Blue armour and a low-health pulse
  as the Rig's torso has them. Parts that cannot be in view are not drawn (70 to 110 microseconds a tic on the test
  machine).
- Front page: its card, title and section, with renders. The status board was not redrawn: the script that draws it
  no longer finds the three weapon-set pk3s in pk3/, and I left that picture as it was.
- Known fault: a weapon's held model is drawn over the body's hand (Avatar/README.md says what the cure is).
- Not tested: the headset, Quest, netplay. Rig only.

## 2026-12-21 RSQ Optimization: ZBloody Hell, part 2 (owner's answers)

- **ZBloody Hell's invisible blood pools are gone.** Each floor puddle left one of the engine's Hexen BloodPools, which
  ZBloody Hell cannot show and which never went away (1,100 to 1,500 after one big fight). They are no longer kept.
- **Sleeping blood on lifts and doors**: every sleeper is now listed by its floor, and a lift, door or 3D floor that
  moves wakes what lies on it, so it behaves exactly as before; blood on any floor can sleep now (before, nothing slept
  on a floor that had a tag or a switch beside it).
- Rig, ZBloody Hell's own map E1B2 with all 67 monsters killed: after the fight 3.4 to 4.4 ms a tic alone, 0.7 to
  1.0 ms with it; 10,000 actors stay alone, 8,200 with it. The test room fight: 1.3 to 1.8 ms after, 0.37 to 0.40.
  Long fights (100 monsters, 2,400 tics), saving and loading, changing maps, Bloom's MAP01/MAP02, Brutal Doom 22,
  Brutal Wolfenstein II and RSQ Optimization alone: no script errors.
- **Flying blood measured, not replaced** (owner asked for it): as the mods' own actors it costs less than the same
  drop drawn by a light visual effect would (the engine gives those no gravity, so script must), so a replay would make
  fights slower. Numbers in Gore/docs/BUILD_AND_TOOLS.md.
- Marked for later: Sleep Through Rests' menu tip (it names only Brutal Doom's rests).
- Not tested: the headset, Quest, netplay.

## 2026-12-21 RSQ Optimization: ZBloody Hell and Bloom (owner: "run RSQ Optimize over Bloom and Blood")

Neither is built on Brutal Doom, so Brutal Doom's cards do not fit them; what costs in ZBloody Hell is the blood that
stays after a fight (about 7,000 actors ticking for a minute or more, among them the engine's invisible Hexen
BloodPool, which never goes away). With either mod loaded, its resting puddles, splats, gibs, casings and debris now
sleep in their long frames instead of ticking: their own actors, frames, fades and sounds, each next frame on the very
tic it would have come. Bloom already fades its own blood quickly, so little changes there. Nothing else is taken over.

- ZBloody Hell, 40 cultists killed on the rig: the tic after the fight 1.2 to 1.5 ms alone, 0.4 to 0.5 ms with it;
  during the fight 1.3 to 1.4 ms, 1.1 to 1.3 ms. The same number of actors stay (6,400 to 7,000); 6,300 to 6,900 sleep.
- Bloom, the same fight: about 200 gibs and casings sleep; 0.18 to 0.20 ms becomes 0.14 to 0.17 ms; the fight the same.
- Switch: Sleep Through Rests (Off: their own, ticking). Brutal Doom 22, Brutal Wolfenstein II and RSQ Optimization
  alone loaded and fought as before on the rig. Not tested: the headset, Quest, netplay, Blood's and Bloom's own maps
  (only a test room).
- Tools: `Gore/tools/gen_parent_blood.py` (the lists, from each mod's own DECORATE), `Gore/tools/bloodproof/` (rig kit).

## 2026-12-21: resized for more than one miniboss a map (RSQ Miniboss, RSQ Score)

Worked out over Doom II and 22 of the owner's packs, then whole maps played out by script on the rig in his load order
(design/ECONOMY.md 12 has the numbers). Not in the headset.

- **Minibosses spread over the map.** All of a map's fights came in its first sixth; each later one waits for its own part
  of the monsters left now. MAP19 made to hold five: 3, 7, 10, 12, 14% of the kills before; 3, 13, 28, 43, 56% now.
- **A fight's own monsters no longer earn the map another miniboss** (the map's count is taken a second in).
- **A map's minibosses share one fight's worth of Rank**, won or lost. On a five-miniboss map they were 72% of a clean
  map's Rank; 34% now, as on a one-miniboss map.
- **One life crate a map from minibosses** (new row: Life Crates a Map, 1; 0 is every win). A Big Boss always leaves one.
- **A fight's points no longer fill the 1UP bar** (new row in RSQ Score: Boss Fight Points Fill the Bar, off). MAP01 gave
  five lives with one fight; it gives one now, the crate.
- **Gun level costs are sized by the whole run** (RSQ Gun Bonsai VR's Scale Costs to the Map Set; owner 08:41: "I like
  the sound of that"), not by how big its maps are: a short pack's levels cost less, a long one's more, so every run ends
  on 86 to 128% of Doom II's gun levels (49 to 160% before).
- **RSQ Gun Bonsai VR: a new game's first gun level had the last map set's price**; it follows the set you loaded now.
- Tools: `tools/econmodel/econmodel.py` (what a run of any pack pays), rig probe `run` (plays a map out).

## 2026-12-20 RSQ Ballistics: BrutalWolf Reloaded's rounds
- RSQ Ballistics now knows BrutalWolf Reloaded's True Bullets round (RSQBW_Round) as a player's round, like BD22 VR's and GNRC's.
  BrutalWolf Reloaded test34 stands its own shot impacts down for RSQ Ballistics; before this its rounds' hits were nobody's.
  Rig (BrutalWolf Reloaded repo, tools/rig/soundfix/logs/tb_new_bl.txt): impacts with True Bullets on and off, none doubled.

## 2026-12-19: the scanner against the owner's own library (owner 07:37-07:38)

Owner: "i've highlighted the ones i'd like to be scanned" and "why do you need to test anything when you can just open
the wad and read the map and data". 72 of his files were opened and read outside the game (2,440 maps;
[design/PACKS_SCANNED_2026-12-19.md](design/PACKS_SCANNED_2026-12-19.md) has every pack). What that showed, and what
changed in RSQ Miniboss's scan. Rig: compiled and booted in the owner's load order on eight of the packs; the counts
match the files.

- **UDMF maps are read now.** 11 of his packs hold them (the Ashes games, Alienated, JAMP 2, RAMP 2022, four single
  maps); the scan read none of them before. Alienated's ten maps match the file map for map.
- **The scan sizes one set at a time:** the run of maps the game plays through from the map you are on (a game's
  episodes together, its secret maps), not every map of the file. The Compendium's 1,047 maps were read whole at the
  first map and its megawads averaged into one; each megawad is its own set now, and its hub and RAMP's maps are
  single maps.
- **A pack whose last map leads back to its first is one set.** Ten of his packs do (Augur Zenith, nine DBPs); the
  game's map order placed none of their maps, so the Rank ceiling fell back to "MAPxx of 30" and the scan would have
  taken every map alone.
- **A single map, or a hub's map, takes Doom II's pace:** one miniboss every 124 monsters (it has no climb to Red to
  keep pace with). UAC VPRB Redux (1,054 monsters) holds 5.
- **Learned as you play:** the monsters really on each map played are kept, and the maps ahead are forecast from them.
  That is what covers a pack's own monsters, which cannot be named ahead of play (Ashes Hard Reset: 55% its own).
- **The live / scanned ratio waits for 300 scanned monsters:** Doom II's MAP01 alone read x0.96 one run and x1.05 the
  next with XMVE's mix and moved every level cost by that.
- **Not read:** RAMP2023, the Lexicon main file and Dragon Sector are over the 400 MB the bridge copies.
- **`tools/packscan/packscan.py`:** the reader, for any wad, pk3 or zip.

## 2026-12-19: gun levels shorten miniboss fights; more packs through the scanner (owner 07:12)

Rig: both pk3s compiled and booted in the owner's load order. Not in the headset; no fight fought by hand.

- **RSQ Miniboss, Gun Levels Shorten Fights** (on; needs Fights Respect Your Upgrades and RSQ Gun Bonsai VR): a
  miniboss's and a Big Boss's life is sized from your measured damage, so every Gun Bonsai upgrade made it that much
  tougher. Gun Bonsai VR now reports what its upgrades multiply your damage by, measured over about your last minute
  of fire, and that is taken out of the measure like the legendary color bonus already is. Rig: five levels of Weapon
  Damage (x2 a shot) read x2.00 over 90 shots, and with it a 20 second life lasts 10.0 seconds (x1.75 and 11.4
  seconds while 30 of the 90 shots were from before the upgrade). **Not measured:** the share from upgrades that deal their own damage (poison, fire, lightning, blasts):
  the rig's scripted blows did not land on its test monster, with or without this change.
- **A miniboss win stays at 1 gun level** (owner: "Keep 1 gun level").
- **Two minibosses on one map, on the rig (MAP09):** both came, each dropped its kiosk, a third was refused.
- **The scanner on the owner's doom.wad, TNT.WAD and PLUTONIA.WAD:** Ultimate Doom (36 maps, 90 monsters a map,
  scale x0.66) one miniboss every 116 monsters, 37 in the pack; TNT (153 a map, x1.18) every 167, 36; Plutonia (96 a
  map, x1.42) every 106, 38. A 9-map pack (The Way id Did It, episode 4; 145 a map): every 60, and 1 2 1 4 2 2 2 5 3
  by map, 22 in the pack.
- **Weapon Condition is not a bug** (owner: "condition is designed that way because im tired of traditional weapon
  condition"): a worn gun hitting harder is the design. design/ECONOMY.md 7.6 is struck.

## 2026-12-19: minibosses by the map pack (owner 06:53-06:57)

Owner: "i'm willing to offer a second or third chance to fight a miniboss per map ... remember not all mappacks have 32
maps ... some mappacks have several hundred per map ... so it needs to be dynamic". Rig: compiled and booted in the
owner's load order; the counts below were read there. No fight was fought; not in the headset.

- **RSQ Miniboss, Minibosses by the Map Pack** (on; needs Map Set Scan): a map holds one miniboss for every N of its
  monsters. N is the pack's monsters divided by Minibosses a Map Pack (30), kept between Fewest Monsters a Miniboss
  (60) and Most Monsters a Miniboss (250). A map holds at least 1 and at most Most Minibosses a Map (5). Off: Per Map
  Cap (1) on every map, as before. Why: monster color climbs to Red over the pack's length whatever that is, while a
  kiosk, a gun level and a gold fountain come a fight, so one a map gave a 9-map pack 9 of them against Doom II's 30.
- **Rig:** Doom II, one every 130 monsters: 2 on MAP09, MAP10 and MAP19, 1 elsewhere, 35 in the pack. Maps of Chaos
  Overkill (229 a map), one every 250: 2 on three maps, 35 in the pack. The Way id Did It: 37. By the rule, not run:
  9 maps of 120 give 2 a map; 32 maps of 600 give 2 to 3.
- **A map with more than one says so** a second after it starts: "This map holds 2 minibosses."
- **A pack that cannot be read ahead** (UDMF maps, custom monsters): every map is taken to be like the one being played.
- **Meter Follows Map Size** now fills for each of the map's minibosses in turn, and slows down to x0.1 (was x0.25).
- **The pack scale** (RSQ Miniboss's scan, Gun Bonsai VR's level costs) runs x0.25 to x10 (was x0.5 to x4), so a pack
  of 600 monsters a map is read as that and not as 470.
- **Kiosk prices do not follow the pack.** Gold comes a fight (the fountain), not a monster, so more fights bring
  their own gold.

## 2026-12-19: raised monsters pay a quarter, LUCKY says it re-rolls, the Rank ceiling follows map size (owner 06:38)

Rig: the three pk3s compiled and booted in the owner's load order; the numbers marked rig were read there. Not in the
headset.

- **RSQ Score, Risen Monster Pay** (25%): a monster you already killed pays a quarter of its base when it is raised
  and killed again (an Arch-vile's raise, an Abyss monster's second life). It paid in full every time, so an Arch-vile
  left alive was a Score tap. A monster that only arrived late (a script's, a Pain Elemental's Lost Soul) still pays
  Raised Monster Pay the first time (100). Rig, one Imp killed, raised, killed: 75 points, then 15.
- **Gun Bonsai VR, Risen Monster XP %** (25): the same for gun XP, which is damage dealt and so paid a raised body in
  full again. Rig, the same Imp: 60 XP, then 15, then 15.
- **Kill bits are unchanged** (the owner: Brutal Doom's Black Metal and Realism difficulties need them): a raised
  monster drops them in full.
- **Not covered:** a Brutal Doom death that leaves a separate body in place of the monster (a few of its raise states
  spawn a fresh monster). That one is a new monster to Score and Gun Bonsai VR and pays as a late arrival.
- **RSQ Miniboss, LUCKY:** the kiosk's card now says what it does: "1 LIFE: +1 RARITY, NEW EFFECT" (or the gold
  price with the kiosk card at level 2). LUCKY always replaced the effect shown with a new one of the next rarity;
  nothing said so.
- **RSQ Miniboss, Ceiling Follows Map Size** (on; needs Map Set Scan): the Rank ceiling climbs by the monster health
  of the maps behind you, not by the count of maps. First map Blue and second-to-last Red as before. Rig, Doom II with
  Brutal Doom 22 + XMVE: its early maps are small, so the ceiling rises later. By maps: Purple from MAP03, Cyan MAP07,
  Brown MAP11, Yellow MAP15, FireBlu MAP19, Gray MAP23, Red MAP27. By size: Purple from MAP07, Cyan MAP10, Brown
  MAP14, Yellow MAP17, FireBlu MAP21, Gray MAP25, Red MAP28. A map the scan cannot read counts as the set's average;
  a set it cannot read at all keeps the count by maps.

## 2026-12-19: game balance is the default; fights, the meter, the ladder, the shove, gun prices (owner 06:22-06:30)

Owner: "this monster and economy shit is game balance". Rig: every changed pk3 compiled and booted in the owner's load
order; the numbers below marked rig were read there. Not in the headset; no fight was fought on the rig.

- **The economy is no longer behind Gun Bonsai VR's switch.** RSQ Score's Lives per Map bar, RSQ Visual Rewards'
  Tier-Sized Boss Gold, and Gun Bonsai VR's Level Cost Step and Scale Costs to the Map Set are on for everyone, each with
  its own row to turn it off. **Expanded Gun Bonsai is on by default** (the setting was renamed so a saved Off does not
  hold) and now gates Gun Bonsai VR's own extras only: the series cards, Overcharge, player XP without a gun, the
  kiosk's helmet and the levels for a won fight.
- **RSQ Miniboss, Fights Respect Your Upgrades** (on): a miniboss's and a Big Boss's life was sized from your damage
  measured after every bonus, so nothing you earned made a fight shorter. What you earned is now taken out of the
  measure: your guns' legendary color bonus, your power past Red, and crit chance above where it starts. Rig, a Red
  World Tier with an Epic on the gun in hand: earned x1.54 outside a fight, x1.91 against a Black miniboss, so a 20
  second life lasts 10.5 seconds of fire. Still inside the measure: a legendary's effect itself and Gun Bonsai's gun
  upgrades (their size cannot be read from outside).
- **RSQ Miniboss, Power Past Red** (on): in a fight whose miniboss stands above Red, your +10% a color and your
  legendary's color bonus count on to its color. Rig, Red with an Epic, a Black miniboss: x1.24 more (x2.35 in all).
- **RSQ Miniboss, Meter Follows Map Size** (on; one miniboss a map as before): the meter's fill x 117 / the map's
  monsters, x0.25 to x2. Rig: MAP01 (27 monsters) x2.00, MAP08 (148) x0.79.
- **RSQ Miniboss, Price by Gun** (on): an offer's price x0.6 on a gun under 100 damage a second, x1.5 on one of 350 and
  over. Rig: a Common on the Sniper 90 gold, a Rare on the Pistol 300, a Common on the Rifle 150.
- **RSQ Monsters, the ladder in order of difficulty:** Gray no longer takes 0.65 of everything (it was twice Common's
  time to kill, where Red is 1.3 times); it still halves explosions and never flinches. FireBlu takes half from fire,
  not a quarter. Purple's extra shot and FireBlu's twin shots are unchanged: they are those colors.
- **RSQ Score, the tier rows in ladder order:** 0.05 a color, Green 0.10 to Red 0.50, Abyss 0.55 (Cyan was under Purple,
  Yellow under Brown, Abyss under Red, so climbing a color could cut every kill's row).
- **RSQ SlowMo, Shove Cost** (10): a gun butt shove's slow motion takes adrenaline. Rig: with an empty meter the shove's
  slow motion did not start; with 30 in it, it did. The shove itself is unchanged.
- **RSQ Miniboss, Slow Rank** (on; owner 06:35: "slow it"): every move of Rank from play x0.2, up and down alike (more
  on a set under 9 maps, whose ceiling climbs faster). A cleared map gave 35 to 55 Rank against a ceiling that rises 8
  at most, so Rank sat on the ceiling from a map's first minutes and the World Tier followed the map number. Rig: all
  27 monsters of MAP01 killed one at a time took Rank from 20.00 to 27.19, one color (before, the same clear was about
  +36). A miniboss win is 1.2 of those points (2 unhurt): it does not decide the tier.
- **Kept as it is, by the owner:** kill bits (Brutal Doom's Black Metal and Realism need them); one miniboss a map.

## 2026-12-19: the map set scanner (owner 05:59: "where is our pk3/wad scanner so we can adjust this dynamically")

- **RSQ Miniboss reads the maps you loaded before you play them** (Map Set Scan, on; `zscript/rsqmb/mapscan.zs`). For
  every map of the set it reads the THINGS lump (a WAD's, or a pk3's `maps/*.wad`; Doom and Hexen format) and counts the
  18 stock Doom monsters on the skill being played. Each is given the health this load order spawns it with: its
  replacement's own, or, where the replacement is a spawner, the assumed set's table (Brutal Doom 22 + XMVE's expected
  mix, Brutal Doom 22, or Doom). The set's monster health a map against Doom II's (same table) is `rsqmb_set_scale`.
- **A second into each map it counts what is really there** and keeps the ratio as a running "live / scanned" figure.
- **RSQ Gun Bonsai VR, Scale Costs to the Map Set** (on; Expanded Gun Bonsai only): every level cost x the scale.
- **Print Map Set Scan** (Miniboss's page, or `netevent rsqmb_scan`): the table.
- Measured on the rig, the owner's load order, Ultra-Violence:

  | Set | Maps read | Monsters a map | Health a map | Scale | MAP01 live / scanned | Level cost 1 / 5 / 10 |
  |---|---|---|---|---|---|---|
  | Doom II | 32 | 117 | 22,335 | x1.00 | (MAP08) x1.00: 52,702 against 52,483 | 4,000 / 12,000 / 22,000 |
  | Maps of Chaos OVERKILL (its MAPxx) | 32 | 229 | 48,636 | x2.18 | x1.13: 26,042 against 23,001 | 8,710 / 26,131 / 47,907 |
  | The Way id Did, Doom II | 33 | 127 | 25,423 | x1.14 | x0.99: 1,760 against 1,785 | 4,553 / 13,659 / 25,041 |

  The scan's counts for Doom II match a count of doom2.wad made outside the game, map for map. Not run: the Ultimate
  Doom sets (no doom.wad on the rig), a UDMF map (not parsed; left out and named in the report), a set with its own
  monster numbers (counted as none).
- **Also measured:** with Expanded off, MAP08's 1UP bar is 30,000 (the figure in the entry below was arithmetic).

## 2026-12-19: the series economy, from design/ECONOMY.md (owner 05:05: every recommended pick, all four bug groups)

Rig: every changed pk3 compiled and booted to MAP01 and MAP08 in the owner's load order (QuestZDoom 17.3, BD22 VR Reloaded
3.0.6.6). Nothing here has been checked in the headset.

**Bug fixes (default play):**
- **RSQ Miniboss, the kiosk's rarity odds climb with the World Tier** (ECONOMY.md 7.1). The kiosk passed the fight's 0-4
  type bucket where BD22 VR Reloaded expects the World Tier, so a Red map rolled Common 47 / Uncommon 30 / Rare 23. Now
  5 / 25 / 71 at Red; a Rare among three offers went from 54% to 98% (4,500 offers a tier on the rig). Unchanged at the
  first color (60 / 30 / 10).
- **BD22 VR Reloaded 3.0.6.6**: its own seven legendary effects can be bought at the kiosk (7.2), and the Machinegun has
  its own legendary record (7.3). Its changelog has the detail.
- **RSQ Saber, Remote Paid Rounds** (7.4; new row, default 2): only the first 2 rounds of the training remote cleared on
  a map pay RSQ Score and heal; past them it is practice. Ten rounds were about 29,000 points and 250 health in any quiet
  room. Rig: rounds 1 and 2 paid 620 and 1,380 points and 25 health each; rounds 3 and 4 paid nothing.
- **RSQ Miniboss, getting up from DOWN evens out in Rank** (7.5): REVENGE's +2.0 is 0. Every get-up is a REVENGE since
  DOWN became "one kill owed", so every DOWN you survived was -1.5 +1.5 +2.0 = +2 Rank. The Comeback damage is unchanged.
- **RSQ Score**: gold's Rank multiplier keeps its fraction in place of rounding every 5-gold bit (7.13: Rank 10 gave
  +20%, not +10%); the DMG readout shows the off hand's number after a slash when it differs (7.14); Fewest Monsters
  defaults to 1, was 140, and a saved 140 is moved once (7.15: a small map of big monsters asked several times the points
  it holds). New Map Keeps (7.12): the default IS Everything, the owner's own setting since 12-14; the comment, the
  fallback and two README rows that still said Plus Rewards are corrected, the value is unchanged.
- **Text only** (7.7-7.11, 7.17-7.19): Miniboss README and tooltips (the first map's ceiling is Blue, Ignore Spawn
  Restrictions is on by default, the Boss row pays 3 x the Boss's own points, REPAIR before you buy); Score's
  Misdirection row no longer names the Whip; the Melee, SlowMo, Saber and Grenade READMEs mark the moves and rows that
  needed RSQ Gun Bonsai VR's removed unlocks as not available; Monsters README defaults; BD_XMVE_TIERING.md and KIOSK.md
  are marked out of date. ECONOMY.md 7.20 (three effects never roll) is struck: they are out by the owner's own orders.

**Expanded Gun Bonsai only** (rsq_gb_expanded, off by default; with it off none of this happens):
- **Card sizes** (5.1, "Full purchase"): Steady Eye +4% crit and +4 to the cap a level (was +1%); Hard Hitter (was Heavy
  Hands, the name of a Melee move) +25% melee a level (was +10%); Adrenal +6 a kill and the wrist burst 5 cheaper a level
  (was +4); Grenade Belt +2 a level and a grenade a Boss win (was +1); Ammo Belt is no longer offered.
- **Regular Customer, the kiosk card** (was Prospector, +10% gold; three levels, owner 05:50): 1 one more gun on offer,
  2 LUCKY for 300 gold in place of a Score life, 3 a second purchase at twice the price. Rig, level 3: LUCKY took 300
  gold and no life, the second purchase cost double, a third was refused.
- **A Boss's gold is sized by the World Tier** (6.3; RSQ Visual Rewards, Tier-Sized Boss Gold): a fountain of 200 gold at
  the first color to 560 at Red (a Big Boss 900 to 1,800), before Rank's multiplier, and none of its other bits are gold.
  It was 170 to 6,900 by the Boss type's health (a Big Boss 1,900 to 13,000).
- **Boss wins** (section 8; owner 05:50: "BigBoss, level both guns 1x each and the player 2x once, no change to
  minibosses"): a Boss gives 1 level on the gun that earned the most XP this map, in place of a player level. A Big Boss
  gives 1 level on the gun in each hand and its 2 player levels as before. About 1.8 player levels a map, not 2.3.
- **Gun level cost** (6.2): 4000 + 2000 for each level the gun has (Level Cost Step), in place of 4000 x the level: 4,000
  / 12,000 / 22,000 at levels 1 / 5 / 10 (was 4,000 / 20,000 / 40,000). The no-gun pool is priced the same way (it was a
  flat 4000 a player XP whatever the guns cost). Map Clear does not ask for secrets.
- **The 1UP bar pays one life a full map** (6.1; RSQ Score, Lives per Map): the map's points x (1.4 + the World Tier's
  row) x Rank's multiplier, rounded to 5000. Rig, MAP08
  at the first color: 144 monsters, 55,986 points, a bar of 80,000.

**Found on the rig and fixed in default play** (ECONOMY.md 7.21; owner 05:50: "Yes, fix default play"): in a Brutal Doom
22 + XMVE load order RSQ Score's count of the map at its start missed nearly every monster (MAP08: 5 of 144; their
spawners take more than a tic), so the reward bar was its least size, 10000, on every map: a full MAP08 paid about 17
Score lives. Score now counts again one second in. MAP08 at the first color: 144 monsters, 55,986 points, a bar of
30,000 (80,000 with Expanded Gun Bonsai's sizing). This changes every map's bar in that load order.

## 2026-12-19: RSQ Ballistics, the room answers the fight (owner 04:11: "i authorize all seven of these")

- **Debris is a third the size, wears the wall it came off, and stays all map** (owner 06:50-06:51). A chunk's skin is
  the hit surface's own texture (`A_ChangeModel`). Landed chunks are PARKED (statnum 26, RSQ Optimization's trick: never
  ticked again) and kept in a ring of 200 x Effects Amount, oldest out, no timer. None made beyond 1800 units of every player.
- **The lobby map** (TestRig/ballistics/make_lobby.py; owner 16:08): every surface RSQ Ballistics treats differently in
  one hall, with 36 monsters. All 13 surfaces shot and read right on the rig. Fixed from it: shot-out lamps read as
  concrete (now metal); chunks landing are heard two a tic at most. Rig timing: plain Doom 2, 15 seconds of chaingun into
  the crowd, the same 28.5 ms a tic with RSQ Ballistics off, at High and at Lobby Fight.
- **GNRC Reloaded's wall impact stands down for RSQ Ballistics** (its own repo, RSQ_GNRC_Reloaded; no new pk3 yet).
- **Shoot Out Lamps** (owner 07:33-07:34): RS_Ballistics' 23 shot-out lamp textures, broken further by a generator. A
  fixture that is hit wears its wrecked picture for good and its room loses its share of light (65% of what it has above
  96, split over the room's fixtures). The map's own state: saved, the same on every machine. Rig: alone, and with the
  lighting pack (the glowing wall of lamps went dark).
- **The rest of RSQ Optimization's tricks** (owner 07:05: "we should take what you did not take"): when the chunk ring
  is full the oldest chunk is PAINTED where it lay (a fourth mark look, specks; kind 3 with the height offset's lowest
  bit); our particles are counted against a share of the engine's pool (30% PC, 12% Quest); a Frame Guard thins
  pictures when frames run slow (Auto: on for Quest); PC or Quest is RSQ Optimization's own Platform switch.
- **From a code read of RSQ Optimization** (owner 06:56): a chunk's flight is one trace and arithmetic (no engine
  missile physics), pictures pass a per-machine gate (none within 16 units of your eye, thinned with distance), and
  everything that is an actor uses its own RNG so the gate can never make two machines disagree. 0.013 ms of script a shot.
- **Bursts by material** from RS_Ballistics' sprite library (burst.zs): chips, splinters, clods, glinting glass shards, a
  bulb that pops with embers and soot, metal streaks and pops, a pipe that vents steam, a machine that keeps shorting.
  Every piece has its own picture, size, turn, spin, tint and life; arcs are turned, mirrored and tinted.
- **Monster Bullets Fly stands down for RSQ Optimization and RSQ SlowMo**, which already do it (one home a mechanic).
- **Gun Smoke is removed** (owner 05:56: "without volumetrics it isn't worth it"): no haze of our own, and nothing is
  asked of the lighting's smoke any more. Hanging Dust (the puff at a hit) stays.
- **Seven new rows on RSQ Ballistics' page, all on by default.** Sparks and Flashes, Stray Shots Break Lamps, Gun Smoke,
  Rubble, Monsters Flinch, Incoming Fire, Slow Motion Beat. What each does: [Ballistics/README.md](Ballistics/README.md).
- **The light and the smoke are the lighting pack's** when it is loaded (`RSTL_Service` "light", "smoke", "lamp.shot",
  never one ask a pellet). Alone, a three-tic dynamic light and a haze of our own. Bullet marks go into its canvas.
- **Rubble is 3D**: the 66 debris models of the owner's RS_Ballistics repo (owner 04:20), by material, 60 at once at most.
- **From RS_Ballistics too** (owner 04:26: "use as much as makes sense"): 149 sounds (chunks patter when they land, a
  hit's own sound with no weapon set loaded, more whizzes, cracks and ricochets), spark sprays, an electric arc on machines.
- **Effects Amount** (Low / Normal / High / Lobby Fight, default High) scales every limit. A spot hit six times crumbles.
  Resting chunks are solid draws and are not simulated; a spark spray is one picture. 0.016 ms of script a shot on the rig.
- **Bullet holes are pictures now** (owner 04:41): RS_Ballistics' 48 wall-damage brushes in one atlas, picked by what
  the surface is made of. Without the lighting pack only; the lighting lane has the atlas's layout in its note.
- **Monster Bullets Fly** (owner 04:41): a plain Doom monster's hitscan is called off and flies as a visible round with
  the same damage. Brutal Doom's monsters already do and are untouched. It makes hitscan monsters dodgeable.
- **Wall Impacts: RSQ Ballistics** (owner 04:33): `owns.impacts` is 1, a weapon set's own impact pack stands down.
- **Monsters Flinch changes one thing a monster does**: a heavy hit sends it to its own Pain state. Never a boss.
- **Slow Motion Beat only asks RSQ SlowMo** through its named door; nothing changed in SlowMo.
- Rig (Doom 2 alone; with the real lighting pack; with Brutal Doom 22, BD22 VR Reloaded 3.0.6.3 and SlowMo): no script
  aborts. Not tested: a headset, GPU frame rate, saves, net play, a trick kill's slow motion, the flinch's look on Brutal Doom.

## 2026-12-19: Expanded Gun Bonsai (opt in), seven more series cards, Ammo Belt; American spelling (owner 02:55-02:56)

- **Expanded Gun Bonsai**, a new row on Gun Bonsai VR's page, **off by default** (owner: "i do not want my mods' behavior
  changed unless the player chooses to opt into this expanded GB system"). Everything from tonight now needs it: player XP
  without a gun, Overcharge, Boss-win player levels and the kiosk's helmet (RSQ Miniboss), and every series card. The other
  mods ask Gun Bonsai VR for their card's level by name ("perk") and get 0 unless the player opted in. Rig, off: no card
  offered, every card level 0, a kick's XP to the gun as before, no Overcharge, no helmet, Boss wins give 0; on: all of it.
  Turning it off mid-game takes Overcharge and the raised ammo caps back off.
- **New player upgrades** (each 5 levels, each only with its mod loaded):
  - **Steady Eye** (RSQ Score): +1 in 100 crit chance a level. Rig: 15% -> 17% at level 2.
  - **Prospector** (RSQ Score): +10% a level on gold banked. Rig: 100 -> 120.
  - **Heavy Hands** (RSQ Melee): Melee damage +10% a level. Rig: 20 -> 24.
  - **Hang Time** (RSQ Grapple + SlowMo): each grapple kick's slow motion +0.2 s a level.
  - **Grenade Belt** (RSQ Grenade): +1 grenade carried a level. Rig: 8 -> 10.
  - **Long Arm** (RSQ Distance Grab): reach +15% a level. Rig: 512 -> 666.
  - **Ammo Belt**: every reserve ammo cap +20% a level, a backpack's too; magazines never. Rig: Clip1 100 -> 140, with a
    backpack 200 -> 280; RifleAmmo (the magazine) 31 stays 31; switched off, back to 200.
- **American spelling in game**: Armourer is now **Armorer**; every menu label, option value, tooltip, on-screen word, death
  message and log line across the series (200 lines in 64 files: color, armor, gray, center, meters, canceled, defense ...),
  and Gun Bonsai's own text where it said armour / colour / Defence (15 of its entries, overridden in Gun Bonsai VR). Names
  the code matches on (service requests, Champions' color names, menu value lists) are unchanged. The weapon sets' few
  lines (GNRC / WoS: "Undead Gray", one death message) are in their sources for their next suite build.

## 2026-12-19: RSQ Gun Cards, Weapon Condition checked (owner 02:41: "needs to be checked to see if it is code-sound")

- **Fixed: every casing gun was rolled for backfire and misfire twice a shot.** Brutal Doom's casing spawners (PistolCaseSpawn,
  ShotCaseSpawn, SSGCaseSpawner ...) fly from the hand a tic after the shot with the trigger down, so they counted as a
  second shot (and filled the list meant for real projectiles). Rig: 4 pistol shots rolled 8 times before, 4 now.
- **Checked on the rig, sound:** damage on hit follows the band (a 20 hit: 20 at 100, 12 at 35, 36 at 5 -- the wild flip --,
  20 with Condition off); a big hit (30) wears the gun in hand 3 (25 -> 22), a small one (10) nothing; a backfire takes 2
  and shows its toast, never lethal; repairs (steel bits, the kiosk, Gun Bonsai VR's Armorer) raise it.
- Not taught anywhere yet (no Tutorial booth, no How To Play page); off by default.

## 2026-12-19: Gun Bonsai VR: player levels from the arcade, Overcharge, the first series cards; the quit sound (owner 02:08)

- **Player XP without a gun.** Kicks, quick grenades, and any hit no gun claims now pay the player pool (every 4000 = 1
  player XP, a gun level's price), as throws and the grapple already did. A quick grenade's XP used to sit on the grenade's
  own record, whose levels could never be chosen (rig: 3 zombiemen, 60 XP to the grenade, nothing to you; now 60 to the
  pool). Gun shots are unchanged (rig: a bullet 25 to the pistol, a kick 25 to the pool). Row: Player XP Without a Gun.
- **Boss wins give player levels** (RSQ Miniboss): +1 a Boss, +2 a Big Boss, to every player, on the BOSS DEFEATED! /
  BIG BOSS DEFEATED! banner as a new **+N PLAYER LEVEL(S)** chip (RSQ Visual Rewards). Rows: Player Levels > Boss Win, Big
  Boss Win. The Big Boss's legendaries are unchanged.
- **The kiosk's helmet** (RSQ Miniboss): a Boss kiosk offers RSQ Tactical Rig's helmet after its guns, turning on the counter
  (Doom's armor helmet without Tactical Rig). Free; taking it is the kiosk's one purchase (the guns grey out, the kiosk
  leaves) and gives +1 player level: LEVEL UP! with +1 PLAYER LEVEL on the big screen, CHOOSE IT: THE INFO KEY low. Its own
  card says what it is. Rig: offered, taken, +3 player XP, guns refused after, kiosk gone, model gone. (The card itself is
  not seen on the rig: it needs real hand rays.)
- **Overcharge**: on STATUS, an upgrade switched off or tuned down banks its levels; every other upgrade on that gun that is
  on and at full level works at +1 a banked level, up to 3 (row Overcharge, 0 off). Rows show the level and a cyan +N; the
  panel says +N OVERCHARGE. Offers and elemental unlocks still read the real levels. Rig: Explosive Death (2) off ->
  Submunitions 1 -> 3, Rapid Fire 9 -> 10 (its top); tuned down one -> +1 to the others, nothing to itself.
- **The series' first player upgrades**, each offered only with its mod: **Adrenal** (RSQ SlowMo: +4 adrenaline a kill a
  level), **Battery** (RSQ Flash and Flare: +1% a level every 5 s, the light on or off), **Armorer** (RSQ Gun Cards with
  Weapon Condition: +2 condition a level every 20 s). Rig: 12 -> 20 adrenaline a kill at level 2; condition 50 -> 54 at
  level 2; none offered without its mod.
- **Quit**: picking Quit Game and Yes play the arcade pack's denied sound, whole (the engine's quit noise is replaced).

## 2026-12-19: RSQ Ballistics, a new mod (rig only)

Owner: "in the UBQSeries, RSQ Ballistics"; "just build my badass ballistics set". `pk3/RSQ_Ballistics.pk3`, and
`pk3/RSQ_Ballistics_Holes.pk3` for the bullet holes. [Ballistics/README.md](Ballistics/README.md) has the rig results
and the limits. Nothing here has been seen in a headset.

- **Bullet holes that stay** on walls, floors and ceilings, drawn by the surface itself from a data picture: pits on
  plaster, bright scars on metal and computer panels, soot from rockets and plasma. **They do not show while the
  lighting packs are loaded** (a texture carries one shader): load `RSQ_Ballistics_Holes.pk3` only without RSQ Texture
  Lights' field and RSQ Glow In The Dark, until the lighting's shader reads the same picture.
- **Hanging dust**, **near misses** (a crack or a whiz on the side a monster's bullet passed, a tick in both hands),
  **body throw** on a bullet kill, **ricochets** that fly on, **shots through thin cover**. All on by default, each
  with a row under Options > Radiant Silvergun Options > RSQ Ballistics.
- **BD22 VR Reloaded 3.0.6.3** (its own changelog): the wall impacts that never fired with True Bullets on are fixed,
  and its impact stands down when RSQ Ballistics says it makes its own (it does not yet).
- `WHO_OWNS_WHAT.md` has a new Shots section. The research behind it, the next steps and the asks for the lighting
  lane: [design/HANDOFF_BALLISTICS.md](design/HANDOFF_BALLISTICS.md). Rig probes: `TestRig/ballistics/`.

## 2026-12-19: Legendaries split by hand: RSQ Miniboss's kiosk (with BD22 VR Reloaded 3.0.6.2)

- Each hand's copy of a gun now has its own legendary (BD22 VR Reloaded 3.0.6.2). **The kiosk sells to the hand that
  pulls the trigger.** If that hand's gun already has one, it is **replaced**: the card's bottom line says
  "TRIGGER: REPLACES MAIN HAND'S" (or OFF HAND'S), and its compare column is headed MAIN HAND / OFF HAND, for the hand
  pointing at the offer. A gun is offered while either hand's copy is free. With an older BD22 VR the kiosk refuses as
  before. Rig (`TestRig/gbovr/lsprobe`, your order): main, off, then a third on the main hand replaced only the main.
  The hand pointing at the card is not rig-tested (it needs the headset).

## 2026-12-19: RSQ Optimization, the 8 "Bad hex number: Al" warnings gone

- BD22 writes `BloodColor "Alien"`, which the engine can't read: it warns and falls back to black. The generated gore
  classes copied it 8 times. Rig: "Alien" and "00 00 00" give the same colour and the same blood translation, so the
  generator (`Gore/tools/chunk_gen.py`) now writes `"00 00 00"`: the same blood, no warning. Regenerated: only those 8
  lines changed. Compile, BD22 + Optimization: 15 warnings before, 7 now (the 7 are BD22's own, in its limbs.dec and
  aaliens.dec, with or without our mods).

## 2026-12-19: Gun Bonsai VR fixes: menu sounds in your order, Homing Shots, Bandoliers (owner 01:21)

- **The difficulty select and its "are you sure?" now sound** (owner: "bd22 main menu has one more yes or no choice
  before game start, that we missed"). With Brutal_Difficulties (7 skills) the difficulty select is an option menu, and
  the menu sounds only knew list menus, so everything from the difficulty on was silent. Rig (`TestRig/gbovr/menuwalk`,
  your order): main menu, game mode, episode, difficulty, "are you sure?" Yes: insertcoin at each; No: denied.
- **Backing out of a level-up is a soft blip** (the select sound), not the denied buzz: backing out costs nothing now.
- **Homing Shots no longer chase dying bodies.** BD22 / XMVE's falling bodies (DyingImp and the rest) are now
  "seekers skip me" (+CANTSEEK). Rig (`hrprobe`): a homing rocket past a DyingImp hit the corpse in 10 tics before; now
  it flies on to a live monster.
- **Bandoliers is off when Brutal Doom is loaded** (it grows every Ammo item, and BD keeps its own counters in Ammo
  items). Rig: not in Gun Bonsai's registry in your order. Our own Ammo Belt is the planned replacement (design doc 5.1).
- **Revivification checked, no change:** a BD22 Imp killed normally was raised as your minion.

## 2026-12-19: Gun Bonsai VR, Respec, Starting Player Levels, Max Health (owner 00:44)

- **Respec** (GBOVR's menu, asks first): the main-hand gun, the off-hand gun, or the player. Upgrades come off and the
  levels come back to choose again. A gun's respec makes no player level (the player XP its levels paid is owed and
  taken back), and LegenDoom effects are not given twice. Rig: Rifle level 3 respecced and re-chosen; the player stayed
  level 1 with nothing owed.
- **Starting Player Levels** (0-10, default 0): player levels waiting at the start of a new game. Rig: 3 -> 9 player XP
  waiting and the message.
- **Max Health** (a new player upgrade, 5 levels): +10 max health a level, through the player's stamina, which Brutal
  Doom 22's medikits heal up to. Rig: 3 levels -> max 130; two BD22 medikits from 90 hp: 100 without, 130 with.

## 2026-12-18: Gun Bonsai VR, Map Clear Bonus and one kill per monster (owner 20:34)

- **Map Clear Bonus** (new, On): clear a map's kills (90%) and secrets (100%) and the gun that earned the most XP on it
  gets a free level, STAGE CLEAR, with the "win" sound and a Visual Rewards chip. Once a map, never on a revisit. The
  goals (kills, secrets, items; 0 = not asked) are on More Settings. Rig: BD22 MAP01, every monster killed: the rifle
  went 0 -> 4000/4000 ("ready to level up"); with the secrets asked and none found, nothing.
- **One monster, one kill**: BD22's and XMVE's dying bodies no longer run the kill upgrades a second time (rig: a
  DyingImp set off Explosive Death before, nothing now).
- The BD helper rule asks for the hitbox's build too (radius 24 or less, never autoaimed): RSQ Monsters' -COUNTKILL
  extras of 1000+ hp (the Mastermind colours, the Orb of Chaos) can never be taken for one. Rig: everything above also
  passes with RSQ Monsters (ColorfulHell) loaded, and the map clear with Project Babel.
- Rig check of the head hitbox fix: a BD22 Baron hit in the head for 40 lost 80; the gun was paid for the hitbox
  (119 XP) before, for the Baron's 80 (166 XP) now.

## 2026-12-18: Gun Bonsai VR, bug fixes from a code read of Gun Bonsai 0.10.6 (owner 19:31)

- **Head shots in Brutal Doom 22 pay the right gun the right XP, and a head-shot kill is yours.** BD22's invisible head
  hitbox was taken for a monster: inflated XP, every upgrade fired on it (HE Shots one-shotting a Baron), and the real
  damage it passes to the monster counted for nobody.
- HE Shots, Explosive Death and Submunitions: the explosion is a PainType, not a DamageType (Gun Bonsai's later fix).
- Leveling an upgrade you tuned down raises its cap (Gun Bonsai 0.10.7); the level was lost before.
- Lightning: two crashes fixed (a removed shocked monster; Revivification without its upgrade); lighter VFX.
- Ammo Leech: a crash fixed (a drop replaced by nothing). Aggressive Defence shoots down only hostile monsters' shots, not
  BD22's flying gore or allies' shots.
- Decoy Flares works (its range test was backwards). ECM, Decoy Flares and Aggressive Defence no longer walk every actor
  in the level each tic or hit. Spreads and arcs skip head hitboxes.

## 2026-12-18: Gun Bonsai VR, backing out of a level-up is free (owner 19:13)

- **Menu back on a level-up screen puts the level off** instead of refusing it: no XP is lost, the level waits, and the
  info key opens the screen again. Gun Bonsai's own rule took the whole level's XP. The screen closing any other way
  (the menu key, a load) puts it off too.

## 2026-12-18: Gun Bonsai VR, all six arcade menu sounds (owner 19:05)

- **confirm** turns an upgrade on or off on the STATUS screen (it was win's sound); **win** stays for picking a
  level-up's upgrade.
- **countdown** plays when a level-up screen opens.
- **denied** (its double buzz, cut from 2 s to 0.4 s and turned down) plays when you refuse a level, and when you
  answer No to the difficulty's "are you sure?".
- **select** comes in three pitches, picked at random, so moving through a list doesn't repeat one blip.
- **insertcoin** is unchanged: each pick on the way into a game.

## 2026-12-18: Visual Rewards, the Boss fight and DOWN music no longer restart your song (owner 18:46)

- **Scene Music Mode: Over My Music** (`rsqvr_scene_mode`, the new default). A Boss fight's or DOWN's track plays over
  the music, which goes silent but keeps playing; when the scene ends the same song fades back in where it has got to.
  SynthDoom's song (or any music mod's) is no longer started over from the top. QuestZDoom cannot pause music, so the
  song runs on under the track rather than waiting.
- **In Place of My Music** is the old way (the track is the music; your song comes back from its start), kept as the
  other choice in case the track is its sounds not listened to over the music.
- `rsqvr_scene_debug 1` logs the track's length, whether it is playing, and the song under it.

## 2026-12-18: Gun Bonsai VR, arcade menu sounds (owner 16:35)

- **Gun Bonsai VR's screens have their own sounds**: moving between rows and cards (and tuning a value) plays the arcade
  "selecting" blip, picking or toggling an upgrade plays the arcade "decision". They were the game's own menu beeps.
- **The Doom main menu's select** plays on each pick on the way into a game, and in no other menu (owner 16:40, 18:27):
  the main menu, Brutal Doom's game mode select, the episode select, the difficulty select, and the difficulty's
  "are you sure?" message (Normal and up). The engine's own `menu/choose` is left alone.

## 2026-12-17: RSQ Texture Lights, light through windows that shows (experimental; owner 10:44-11:03)

- **The light lands on the room's floor**, not on the window's sill: a map's window usually has a sill or step sector just
  inside, lower or higher than the room. Every floor height inside a window now gets its light.
- **Bright enough to see**: the sky's spill is five times stronger than before (on MapsOfChaos E1M1 it showed only at
  Window Brightness 2).
- **No blinking**: when the weather's light moves, a window's light is worked out again while the old one stays shown,
  at most every 10 seconds unless the time or the kind of day changes.
- **Go to a Window goes to windows**: openings with a sill and a lintel first, then doorways; the open side of a room or
  a courtyard is skipped.

## 2026-12-17: RSQ Global Style (experimental; owner 02:16-02:32)

- RSQ FX Lab Guns: the Low Ammo glitch reads BD22 VR's own magazine counter on the nine guns that keep one (owner 08:10: the chaingun glitched always, the belt-fed MG42 never; the Machinegun read its grenades).
- **One Global Style for Glow In The Dark, Environment and Texture Lights.** A Global Style row and Save My Style at the
  top of each of the three pages: Standard (the defaults), Arcade (sunny days with light through the windows, neon at dusk, black rooms
  and lit lamps at night, new glow colors every morning), Neon, Blackout, Daylight and My Style. It reads Custom once a
  setting is changed. The Glow In The Dark profile is in no Global Style, so Shuffle and Randomize never break one.
  One table, `tools/rsmenu/gen_rslook.py`, stamped into each mod.
- **RSQ Glow In The Dark: Night Indoors** (`rsqgd_nightin`: Off, Dim, Dark) lets the weather's night and storms reach
  the rooms indoors, and **Reroll Colors: Each Dawn** gives new colors each map and each dawn.
- **RSQ Environment: Time of Day After Dark and Daytime**, and "day.time" for the other mods. Cycle is now **Next Each
  Map** (owner 03:01-03:06): the time of day holds all map and the next map has the next one; Day Length is gone.
- Menu tips and READMEs of the three in American spelling.

## 2026-12-17: Day and night outside, and light through windows (experimental; owner 01:10-01:13)

- **RSQ Environment tells the series what the sky is doing** (`RSEnv_Service`: "sky.light", "sky.color", "sun.yaw",
  "sun.pitch", "sun.color", "sun.strength", "spill.strength", "sky.key", "flash"). Its skies are now the default for
  every place, so the outside's light and colour are always known.
- **RSQ Glow In The Dark: Daylight From the Weather** (`rsqgd_daylight`, on). DarkDoomZ multiplies the rooms under open
  sky by the weather's daylight (night, dusk, storms), rewriting only those rooms when it moves; rooms indoors keep
  their darkness. It stays the only writer of light levels. Sky Tint follows the weather's sky colour. Without Glow In
  The Dark, Environment darkens those rooms itself.
- **RSQ Texture Lights: Light Through Windows** (`rstl_windows`, on; Window Brightness and Go to a Window on Test and
  Debug). Every opening from a roofed room onto open sky lights the floor inside: the sky's spill, traced so walls
  shadow it, and the sun's patch in the window's shape (a trace toward the sun that gets out). Painted into the same
  sheets as the lamps; painted again when the sky changes or a door moves. `TextureLights/zscript/rstl/windows.zs`.
- `TestRig/maps/make_rig02.py`: a dark room with a window and a doorway onto a courtyard, for the rig.
- Delivered as RSQ_Environment_EXPERIMENTAL, RSQ_GlowInTheDark_EXPERIMENTAL and RSQ_TextureLights_EXPERIMENTAL; the
  pk3s in pk3/ for Glow In The Dark and Texture Lights are not rebuilt.

## 2026-12-17: RSQ Environment: the weather is a place, a kind of day and a time (owner 00:11-00:40)

- **Places, not precipitation.** Weather: Auto (default), Phobos, Deimos, Mars, Earth, Hell. Auto reads the map
  (Doom's episodes, Doom II's skies, a custom sky's name, else the open floors). Phobos: regolith wisps and a meteor
  shower; a strike is felt, its sounds not listened to. Deimos: red meteors and the sky tearing onto Hell. Mars: dust wisps and sheets,
  dust devils that wander over you, dry lightning, CO2 frost, a blue dusk. Earth: rain, hail, snow, thunderstorms. Hell:
  ash, burning flakes, rising embers, fire whirls, blood rain, crimson lightning and hellfire (a summoning circle, then a
  fireball straight down on it).
- **Kinds and times of day.** Kind of Day (Random, Nice, Overcast, Snow, Storm, Dread) and Time of Day (Map's Own,
  Random, Cycle) with a Random Day button. Fourteen animated skies recoloured from Eradrop's Animated SkyBox pack
  (`tools/gen_weather_skies.py`). Open-sky rooms take the hour's light COLOUR (never the light level or fog density:
  Glow In The Dark's); snow settles on open floors. Originals are kept in a saved handler (`RSEnv_DayKeeper`), so a
  save keeps its day and the map gets its own back.
- **Fronts and the fight.** The storm moves in fronts inside the day's range; RSQ Miniboss's director and Boss meter pull
  it up, a Bossfight is its peak, and it breaks when a hot fight ends. Intensity Unbelievable: strikes hit the monsters
  outside (your kills), fire whirls burn them, a Bossfight's sky is Hell's. RSQ SlowMo hangs the rain in the air.
- **Art** (`tools/gen_weather_art.py`, `gen_meteor_art.py`): every effect is one particle carrying a whole drawing,
  eroding instead of fading; the meteor set is kitbashed from the owner's RPG Maker VX Ace and PMD rips. Weather Size
  slider (Test and Debug) for tuning in the headset.
- Built for PCVR (owner: "fuck quest"). `Environment/zscript/rsenv/weather.zs`, `day.zs`.
## 2026-12-17: RSQ Optimization: all of Brutal Wolfenstein II's gore (owner 02:28)

- **Its own sets for the rest of the gore,** read from its pk3 by `tools/gen_parent_bw.py` (never edited): meat, limbs
  and casings (`chunk_cards_bw.zs`, 391 classes, its purple blood liquid `isoverpblood` after Brutal Doom's), floor
  and ceiling blood, drips and boot smears (`residue_cards_bw.zs`, 90 cards with its purple mutant blood), death
  groups and wall blood (`death_cards_bw.zs`, 55 recipes, 14 wall cards), from its own takeover table
  (`generated/takeover_table_bw.txt`). Residue and deaths build its set in place of Brutal Doom's; the manager sends
  the classes it changed to these sets instead of leaving them to it (134 of the 210 now ours).
- gen_gore.py: death groups are read from its GoreGroups.dec too (the rule asked for Brutal Doom's pack by label).
- Left to it: 35 smoke, fire, torch and spark classes it changed (none among the busiest classes on its first map) and
  classes that run its ACS or give inventory.
- Rig: eight of its soldiers blown up by barrels 630 actors at peak alone, 195 with RSQ Optimization; the scripted
  fight 388 -> 114; BW3E1M1 with every monster woken 319 -> 192. Brutal Doom 22: unchanged (peak 45). RSQ
  Optimization alone: loads with the same 8 old warnings.

## 2026-12-17: RSQ Optimization works on Brutal Wolfenstein II (owner 01:15, 01:33)

- **Brutal Wolfenstein II v0.2** (ZioMcCall) reuses Brutal Doom 22's class names, many with older recipes, and our
  takeover goes by name: until now its blood was replayed as Brutal Doom 22's. Its pk3 is only read, never edited.
- **Its own phase 1 set:** `tools/gen_parent_bw.py` runs gen_gore's categoriser and cards.py on its DECORATE: 138
  cards, 342 tracks, `zscript/rsqgo/cards_bw.zs` (RSQGO_W_<class>), 32 frames of its own in `graphics/rsqgw` (54
  shared with Brutal Doom's set). Appended after RSQ FX's cards (data.zs Build moves its frame and child numbers).
- **What it keeps:** `tools/parent_skip.py` compares every name we take over: 639 are the same in both and stay on
  Brutal Doom's cards; 210 (its limbs, death groups, smoke, decorations, lost-soul trail) are left to it
  (`zscript/rsqgo/parents.zs`). Known by BW3DDoomImp, a class only it defines; without it nothing changes.
- Rig, scripted fight on rig01: Brutal Wolfenstein alone 388 actors at peak, 0.45 ms of thinkers mid fight; with
  RSQ Optimization 114 and 0.14 ms. Brutal Doom 22 with the new build: the same as before (peak 43-46).

## 2026-12-17: RSQ FX Lab: Guns: Low Ammo starts at two thirds (owner 01:05)

- The low-ammo glitch on the gun and its small card starts at two thirds of the magazine (was a quarter), still five
  steps, the last round always the worst: a 30-round magazine starts at 20 and is at its wildest from 3. `MagStep` in
  `lab/fx_lab/experimental/fxguns/zscript/rsqfxg_handler.zs`; the menu tip and README say so.

## 2026-12-17: RSQ Droplets: Stiegi's wall blood, and Brutal Doom (owner 00:40)

- **Nice Blood On The Walls HQ merged** (Stiegi, Environmental_NiceWallBlood 3.05). Its splats are cut into wall shapes
  (`tools/gen_stamps.py`: 10 splats at two sizes, three drip strands). A heavy hit throws a big one onto the wall behind
  the victim (one trace, 128 units); a big drop that lands on a wall splashes. They are painted like every mark, so they
  stay, where the engine keeps 20 wall decals at most.
- **With Other Blood** (`rsdr_others`, default Walls and Trails). Under Brutal Doom 22 a hurt monster also sheds RSQ
  Droplets' drops, marks-only: blood that stays on the walls, runs, trails and the swing spray. Brutal Doom's sprays, floor
  spots, pools, footprints, ceiling spots and drips stay its own (and RSQ Optimization's): nothing is drawn twice. Rig, with
  Optimization: 177 hits, 101 wall splats behind, 0.029 ms a hit, four tile actors.
- **Fixed: drops flew the wrong way.** The engine faces its blood along the shot; RSQ Droplets read it as facing the
  shooter, so its main drops came back at the player since the first build. They now leave by the far side of the
  body: a wall fight went from 322 marks to 524, and the walls behind the monsters get the blood.
- **Fixed: run strands.** The three lengths of a strand were not stored together, so a run could start with a piece of
  another strand.

## 2026-12-17: RSQ Glow In The Dark and RSQ Texture Lights work together (owner 00:00)

- **GITD: Texture Lights Mode** (`rsqgd_tl_mode`, Glow Types, default Off). Lamps Light The Rooms: the floor and ceiling
  bands are off, so the lamps Texture Lights finds light the rooms; the darkness, liquids, switches and exits stay.
  Lamp Colors: each room's bands (and its Neon Walls edges) take the color of its own lamps, or a dimmer mix of a
  neighbour's; a room no lamp lights has no band; a lamp shot out is followed within a second. Does nothing without
  Texture Lights. `lab/fx_lab/experimental/gitd_experimental/zscript/rsqgd/handler.zs`.
- **Texture Lights: `RSTL_Service`** answers a room's lamp color, whether the lamps are found, and a number that moves
  when they change. With GITD's Liquids Glow on, liquid floors are left to GITD (no double glow): MAP21 hands over 70,
  and takes them back when Liquids Glow is switched off. `TextureLights/zscript/rstl/service.zs`.
- The GITD page's generated Options table caught up with its menu's current wording.

## 2026-12-16: RSQ Optimization paints the blood it used to remove (owner 18:24)

- **Paint Old Blood** (`rsqgo_paint`, on). A Brutal Doom floor spot that is about to be removed (the ring is full, or
  the engine's corpse queue took it) is painted onto the floor first, in its own skin, size and colour, with the
  canvas tiles RSQ Droplets uses. Flood probe, about 400 spots on a budget of 160: 95 spots were lost before, none
  now (98 painted), for 6 tile actors. `Gore/zscript/rsqgo/paint.zs`; Painted Floors (`rsqgo_paint_tiles`, 12) in
  Test and Debug. No paint on slopes, 3D floors or ceilings.
- Tiles and sheets (Optimization, Droplets, Texture Lights) have a render radius, so one is drawn whenever any sector
  it reaches is in view, not only the sector its middle is in.

## 2026-12-16: RSQ Texture Lights: lamps that glow in the dark, and light painted onto the room (owner 18:20)

- **Lamps glow in the dark.** `tools/gen_lights.py` now writes a brightmap for each of the 112 lamp textures: the
  lamp's own pixels are drawn at full brightness whatever the room's light is. Free at run time.
- **Painted light replaces the glow sprites.** Floors and walls are cut into 512-unit sheets; each sheet a lamp reaches
  gets a 32 x 32 picture of the light on it, with a line traced from the lamp to every floor texel so walls, pillars
  and door frames cast shadows. Painted into a canvas the way RSQ Droplets paints blood, and shown by ONE additive
  model a sheet (24 at once), whatever the number of lamps. `zscript/rstl/sheets.zs`, `paint.zs`.
- Options: Light On Floors and Light On Walls (were Light Pools and Glows); Lit Stretches At Once (was Glows At Once);
  Paint Speed is new. Doom II MAP01 on the rig: 0.19 ms a tic while the light is worked out, 0.04 after.
- Not built yet (owner: later): things standing near a lamp getting brighter.
- `tools/build_all.py`: the Droplets and Texture Lights packs no longer carry their `build.sh`.

## 2026-12-16: RSQ Environment without Cosmo Ambience (owner 18:11)

- **Cosmo Ambience is out of `RSQ_Environment.pk3`.** Its random horror sounds (the "dark beds": 40 files, one every
  10 to 60 seconds, in the ears wherever you stood) are gone, with the Dark Beds slider and `rsenv_amb_dark`.
- **The corpse scream is out too**: Ambient Decorations' loop on hanging bodies, twitching corpses and heads on sticks.
  The rest of Ambient Decorations stays (torches, barrels, lamps, columns, the evil eye).
- The pk3 is 4.6 MB (was 5.6). Environment now rebuilds four mods, not five; the front page and its own page say so.

## 2026-12-16: RSQ Droplets and RSQ Texture Lights

- **New: `RSQ_Droplets.pk3`** ([Droplets/](Droplets/README.md)). Droplets 1.3.1 (Josh771) rebuilt for QuestZDoom 17.3: a
  drop's arc is traced once when it is shed, the drop is one engine particle, and its mark is painted into a canvas
  texture shown by one flat model per stretch of floor, wall or ceiling. On the rig's scripted fight: 25 actors at peak
  where Droplets had 460, and all 1,500 marks kept. Adds wall runs, ceiling drips, pools, boot prints, blood trails and
  swing spray. Takes only blood no other mod has taken.
- **Canvas textures in VR.** The canvas pass draws through last frame's HUD matrix while a headset is on (the survey's
  open question), but a clip rectangle is a scissor in the canvas's own texels: scissored fills are exact.
  `Droplets/zscript/rsdr/paint.zs` says how.
- **New: `RSQ_TextureLights.pk3`** ([TextureLights/](TextureLights/README.md)). Texture Lights (Marisa Kirisame) rebuilt:
  the lamp table is read from Doom II's own textures (`tools/gen_lights.py`), lamps are found by arithmetic a slice a
  tic (0.4 to 1.4 ms where the original spent 82 to 355 ms in the load), and they show as glows and floor pools with
  dynamic lights off. A pool of 16 real lights when they are on. Lamps can be shot out.
- Both are in `tools/build_all.py`, `tools/rsmenu/gen_rsmenu.sh`, the tip tool's looks and the front page.

## 2026-12-16: Project Babel tier packs

- **New: `RSQ_BabelTiers_<Colour>.pk3` (twelve packs).** Project Babel's monsters (Monsters Only 2.0) painted in the
  twelve tier colours with each tier's look, for play with WoS Reloaded, GNRC Reloaded and Vanilla+. Load them in
  place of the Brutal Doom / XMVE tier packs, never with them. Built by `tools/build_babel_art.py`.
- **FX Lab Guns: WoS Reloaded and GNRC Reloaded guns** wear the looks, both hands (their classes use the row of the
  BD22 gun they are drawn from; `tools/gen_alias.py`). WoS's own 1911 has its own row and skins (owner 05:15). Not Vanilla+.
- **FX Lab Guns: Railgun, Sniper, Devastator, Incendiary Launcher** (and WoS's Nova Rifle, which is the Railgun) now
  have rows: BD22 VR Reloaded skins them per surface, which the generator skipped. Scope glass is left alone
  (`tools/add_surface_guns.py`, `Keep[]`).
- **RSQ Grenade: one grenade per press on Brutal Doom's Toss Grenade key.** BD22's weapons still threw their own
  HandGrenade on that key while GrenadeAmmo was left, beside ours. Nothing of BD22's toss runs now: no animation, no
  sounds, no grenade (owner 06:17: "BD22 GRENADE STANDS DOWN IN FAVOR OF RSQ GRENADE"). BD22's grenade ammo and
  pickups become RSQ grenades, one for one (06:18).
- **RSQ Gun Bonsai VR defaults:** XP per Level 4000 (was 2000); new "Gun Levels per Player Level", 3 (Gun Bonsai's own is 7).
- **RSQ Monsters:** Arcade Finish is on by default.
- **RSQ Monsters:** a tier pack may carry its own table of death-only frames (`rsrecolour/deadframes.txt`); painted
  frames named with a backslash (the Arch-vile's) are found.

## 2026-12-15: the Tutorial, played through

The Tutorial (the training hall, map `RSQCLASS` in RSQ Controls) was played start to finish in the headset and fixed
room by room. Twenty rooms now. If you tried the series before today, this is the update to take: copy every RSQ pk3.

**The Tutorial**

- Offered on a new game: keep your own controls, RSQ Controls right-handed, or RSQ Controls left-handed. The boards and
  How To Play read for the hand you picked.
- Your kit is reset as you walk into each room, so one room's leftovers never break the next.
- HOLSTERS comes before THE WHEEL. Its mirror shows the step you are on (holster, off-hand draw, recenter) and leaves
  when you are done. The mirror shows what is in your hands, the ShieldSaw included.
- New room: FLASHLIGHT AND FLARE, after GRENADES (was FIRE AND LIGHT, which only taught grenades). HOLSTERS no longer
  asks for a grenade; GRENADES is the first place you touch one.
- THE DOOR: the button is a normal size, at chest height. A hand on it presses it (or A beside it); nothing else does.
- HEADLOCK: no boxing gloves; the Guard is bare fists. The one by the wall comes back if you kill it.
- HOLSTERS hands you the shotgun. GUNS puts the pistol in your hand with 4 rounds in it as you walk in.
- REACH: the key stands on a pedestal and comes through the bars; your main hand stays.
- GRAPPLE (was OFF THE FLOOR): kick, double jump to a second hook, a Ground Pound while in the air (both fists
  swung down hard), then the wall and the ledge.
- SHIELDSAW: a perfect block is a step.
- DOWN: a chaingunner puts you down in about a second, and the target you shoot to get up is a plain monster.
- MONSTER TIERS: waves clear again under Brutal Doom.
- THE BOSS: the squad stands still inside the room and will not attack; the Boss has two lives, your damage and crit
  are at their top, and a second board explains thralls and lives once the fight is called. Walking after a thrall
  no longer resets the room.
- SMOKE BREAK: the board says what a smoke gives you over plain slow motion. Lighting the cigarette raises a pedestal
  with a key on it; the way out is a locked door that opens for that key.
- A teacher you kill comes straight back.
- The Boss meter does not fill in the Tutorial: only THE BOSS room fills it, so no fight starts anywhere else. Its
  fights do not count against one Boss a map, and the meter does not leave the Tutorial with you.
- Leaving the Tutorial starts you as a new game does: one life, weapons at level 0, Rank not set. Until now the score,
  lives, weapon levels and Rank you built up in the hall came with you.
- DOWN: the target you shoot to get up is never boosted. THE BOSS has no mirror. Legion of Bones is kept out of the
  Tutorial: its rooms hold Brutal Doom's own monsters even with it loaded (the first guard looked for the wrong class
  names and stopped nothing).
- The rooms are darker, so each glows in its teacher's color with RSQ Glow In The Dark loaded.
- A room whose mod is not loaded opens by itself and says NOT LOADED.

**Fixes you get outside the Tutorial**

- RSQ Tactical Rig: holstering works under Brutal Doom (the main hand let go of what it had just holstered). The
  grenade spot's grab zone is as big as the ammo pouch's. The cigarette is spat as slow time begins.
- RSQ Controls: you can jump with natural crouch on at any head height.
- RSQ SlowMo: the Crisis Dive works with your head low.
- RSQ Grapple: a kick-off and a chain's double jump slow with the world. The air spike is off: the same swing is RSQ Melee's Ground
  Pound in the air.
- RSQ Distance Grab: an empty main hand reaches under the Tactical Rig.
- RSQ Melee: a Ground Pound made while you are in the air ends the slow motion, sends you straight down fast and
  lands at twice the reach, damage and effects. It works after a Grapple kick. A carried barrel's landing ring goes where you look. A palm on a known button or switch picture
  (Doom's, OTEX's, EDAY VANILLA's lift panels and switches) presses it, or the nearest thing it works: Button
  Pictures Press.
- RSQ Miniboss: SHIELDED is a timed shell (closed 3 s every 12 s, nothing to break). Two thralls come back each life,
  as boosted legendary Champions. New: Boss Thrall Health (Double or Normal), a safe zone around the kiosk, and the
  kiosk leaves after one purchase.
- Gun Bonsai VR: no crash when a weapon is taken out of your hand.
- RSQ Score: the Revival Fire is bigger and chunkier: more and larger flames, five shapes (spiral, star, vortex,
  crossfire, pulse), square embers thrown up from your feet, and a finale of two rings of tall flames.
- The monster tier packs: the tier shader no longer takes a pixel to be square. A headset's eye picture need not be, and
  then strips of a monster read the wrong look (the hit flash's white and cyan on a monster nobody hit). The picture's
  shape is now read from the projection, the same for every pixel. Checked by simulation (`Monsters/tools/tierlooks/sim`)
  and on the rig; not yet seen in a headset.
- RSQ Melee: the boxing gloves are gone; the Guard works with bare fists.
- RSQ Miniboss: a thrall that comes back on a Boss's next life is hidden until it has been made a Champion, then
  beams in already boosted (it stood there plain for a moment and changed in front of you). A Boss win that brings no
  kiosk says why in the console.
- RSQ FX Lab Guns and RSQ Gun Cards: a gun with no legendary is no longer taken for a Common one (a plain pistol was
  painted green, its shots trailed green, its card shone). A legendary's tracer starts at the hand that fired, not at
  your eye.
- RSQ FX Lab Guns: a gun wearing a look no longer shows its magazine in the frames BD22 VR Reloaded takes it out (the
  pistol and every magazine gun, reloading or empty). The look is put on frame by frame now.
- The Tutorial: MONSTER TIERS no longer stands an unkillable RifleZombie among its waves; the room holds only the
  monsters you are there to kill.
- RSQ FX Lab Guns: the slow-motion air ripples are gone (the rings along a shot's path). Smoke, glow and tracers stay.
- RSQ FX Lab Guns: Low Ammo starts at a quarter of a magazine (was half) and is the lab's Glitch and Dissolve together:
  the gun tears, throws magenta and cyan blocks and burns away in holes, five steps, worst at the last round. An
  empty gun is matte red; the white glint sweeping over it is gone.
- Radiant Silvergun Options opens on the row you were last on, not on Go to Tutorial every time.
- RSQ Glow In The Dark: Darkness Mode's default is DarkDoom Lite (an install still on the old default, Compress, moves
  to it once).
- RSQ Visual Rewards: monster health bars are drawn full bright in a dark room, so they show under DarkDoom Lite,
  Classic and Black; Full Bright is on by default.
- RSQ Grenade: thrown twice as hard; a lit grenade no longer spits sparks in your face.
- RSQ Tactical Rig and Flash and Flare: bigger grab zones for the grenade spot, the flare and the flashlight.
- RSQ Visual Rewards: the Boss fight's music and the DOWN's music are heard. They were played as a sound over the
  silenced level music and never came out; now each is played as the music itself, and the level's music comes back
  from its start after.
- RSQ Glow In The Dark: the cigarette's black plunge and deep red are back, and a Boss landing dims the map without
  going black.

**Also today, in their own READMEs:** FX Lab Guns and Hits, Glow In The Dark's Neon look and tooltips, the monster tier
packs (FX Lab Enemies is now inside them: delete `RSQ_FXLab_Enemies.pk3`), Grenade's Quick Grenade row, the tooltip
panel on every front page.

Tested on the Linux rig with Brutal Doom 22 and BD22 VR Reloaded loaded. Not yet felt in a headset: the timed shell,
the kiosk changes, Button Pictures Press, the smoke's red in this Glow build.

## 2026-12-14: the Tutorial

The Training Room is now the **Tutorial**, reworked from the owner's first play. Code only so far, not yet run.

- Nothing in a booth starts until you say so: its name and what to do stand over three big buttons, YES, NO and
  REPEAT. Shoot, punch or touch one, or press Use on it. A REPEAT and a SKIP button stand by every drill, and a passed
  booth asks AGAIN?.
- Every booth gives you what it needs as it starts; nothing asks you to pick up a gun you already hold, and the words
  over a gun go when you take it.
- The mirror warns you first (a countdown where it will stand) and shows your hands, not green spheres. It shows the
  ghost hand's move in the HOLSTERS, TRENCH and WATCH booths.
- MONSTER TIERS (was THE COLOUR RUN) explains the tiers and ranks you up for real, with your damage and crit at each
  color, read from the game.
- A way back in: Options > Radiant Silvergun Options > Tutorial, and F1's TUTORIAL tab.
- Floors and wall textures line up with each room. F1: pictures for the Saber, Whip, Grapple, Slow Motion and Watch
  moves; Score's icons are now its score and a COMBO!. US spelling in the Tutorial and F1.

## 2026-12-12: the code read

Every mod and the weapon sets read end to end; about 140 bugs fixed, one commit per mod. The whole list, the reasons and
what is still open: [BUGS.md](BUGS.md). The ones you will notice:

- Nothing thrown leaves your hand on stairs any more (the ShieldSaw, the saber, grenades, flares, Distance Grab).
- RSQ Tactical Rig hangs from your real eyes: holsters at your shoulders and hips on a default install (it sat 17-30
  cm low). New on its main page: Rig Anchor, Rig Height and Rig Length. A hand-placed layout keeps the old anchor.
- After a map change: fists punch, the Force pushes and pulls, the comeback boost and the Yellow burn stop, saws
  don't cut by themselves.
- The flashlight stays on your hand while you walk, strafe and grapple.
- With RSQ Optimization on, the shield and the swat stop monster bullets again.
- Less lag: the ShieldSaw's rev, RSQ Monsters' tier changes, SlowMo's long slows, HP bars, liquids, Grenade's
  ceiling fit, Graveyard's candles, the Grapple's stacked chains.
- Friendly monsters are safe from your swings, throws and blasts.
- RSQ Controls: switching to RSQoopaControls can no longer overwrite your own buttons.
- GNRC and WoS Reloaded: a hand reload near a full reserve no longer destroys rounds; the WoS Rotary Cannon no longer
  spins by itself.
- History: the changelog before 12-07, rebuilt from git, is in [CHANGELOG_HISTORY.md](CHANGELOG_HISTORY.md).

## 2026-12-07

Released with BD22 VR Reloaded 3.0.5.3.

- ONE STANDARD THROW for everything you throw: grenades, flares, the ShieldSaw disc, the saber, Distance Grab
  objects, barrels, the headlock, Tactical Rig guns, BD22's axe and grenade. The same swing does the same thing
  everywhere: your hand's speed x3 (less for heavy things), up to 30 m/s; under 2.2 m/s nothing is thrown; walking
  or turning never throws. The saber keeps its own fast throw. The per-mod throw sliders are gone.
- Settings survive loading a save, in every mod.
- 118 smaller fixes across 20 mods: every open item from the 11-27 code reads re-checked against the code.
- RSQ Optimization on by default; enemy tracers no longer hang in the air or stick in walls.
- RSQ Score: DMG: and CRIT: above the face. DMG: is your gun's total damage multiplier (tier colour, Comeback, its
  legendary); CRIT: is your crit chance. It starts at 15%, +1% a tier colour above Common (24% at Red; Crit per
  Color in its options). Crit Boost: kill chains and head shots raise it up to 40%;
  a heavy hit, going DOWN or losing a Score life drops it back. A Score life every 10,000 points.
- RSQ Miniboss (Boss): the kiosk, Rank that follows your WAD's own map order, your damage +10% a tier colour.
  Getting up from DOWN gives back the Rank going DOWN cost; a Revenge adds 2 more.
- RSQ Gun Bonsai VR: 2,000 XP a gun level (XP per Level in its options); sabers, gloves, whip and ShieldSaw count
  as melee (half the XP a level); a faster gauge while a level-up waits.
- RSQ Grapple: every bite flings you like the original jp_grapple; a quick snap onto a ledge when the fling brings you
  to its lip.
- RSQ Gun Cards: a crash (division by zero) fixed.
- RSQ Distance Grab: a pulled thing waits 1/3 s at your palm; off also stops door opening; only grip grabs doors.
- RSQ Melee: Boxing Gloves go on at once; either fist for Ground Pound and Clear Out; Shove Speed 3.0; a hand
  carrying something no longer punches it.
- RSQ Saber: draw from the hip without Tactical Rig; turning a saber row off takes that item away.
- RSQ SlowMo: thrown flares slow too; switches for the saber's Force Speed and Score's new-life slow.
- RSQ Graveyard: at most 2,000 tombstones across all maps.
- Dead options and code removed across the series.
- RSQ VisualRewards: toasts sit higher, clear of DMG: / CRIT:.
- RSQ Controls: F1 How To Play's BOSS tab opens on a guide: tiers, your damage, minibosses, big bosses, gold, the kiosk.

BD22 VR Reloaded 3.0.5.3, released with it:

- Crash fixed: Brutal Doom's burning zombie (XMVE troopers killed by fire) looped forever and took the game down.
- The axe and grenade use the series' standard throw.
- LegenDoom built in: every gun carries its own legendary. A Boss kiosk offers three different guns you carry, each
  with its own legendary; buy one and the kiosk closes. It never gives a weapon.
- All 180 LegenDoom effects checked on BD22 VR's guns: 30 fixed, 18 reworked for VR. Plasmatic works on the Grenade
  Launcher and Devastator; Choked no longer crashes the Assault Shotgun or shotgun Revolver; the bullet effects work
  on rockets, plasma, the BFG, fists and the chainsaw; the flame guns, the VR axe and Dragonslayer take their effects.
- New effects: Harvesting (kills charge shards that launch on your next hit) and Flipping (toss a coin with your off
  hand, shoot it to ricochet for double damage).
- Legendary guns hit harder as the tier colour climbs: +3% a colour, x rarity (Common +27% to Epic +54% at Red).
- Quartermaster no longer drops; Energetic only on the BFG 9000; projectile effects never roll on the RailGun.
- Enemy brass no longer comes out of your gun; your brass is right with RSQ Optimization loaded.
- Settings survive loading a save.

### 2026-12-12 (later)
- RSQ Melee: snap turns no longer fire punches, shoves or butt strikes (rig: 0 false hits at 90/72/8 Hz; deliberate swings unchanged).
- Flash and Flare: a struck flare swells and settles instead of strobing; slower low-battery flicker.
- RSQ Monsters, Miniboss, Gore: camera-shaking quakes now rumble the controllers instead (the quake shove and damage stay).
- RSQ Grenade: chain-barrel camera kick off by default (option kept).
- Miniboss + Glow In The Dark: the Boss landing dims to DarkDoom Lite instead of going black.
- RSQ Optimization: its own casings and effects are cheap now (casings sleep through BD's long rests; most smoke/flare/puff effects are flown by the engine with no script tick), plus four new takeovers, each with an On/Off row: Park Tokens, Park Unseen Emitters, Park Still Things, Sleep Through Rests. Rig: a 100-170 monster BD fight ticks 0.25-0.35 ms less (MAP01 2.24 -> 2.00 ms, MAP15 2.24 -> 1.89 ms). BD22 itself untouched.
- Door lift lives in RSQ Melee now (one copy; "Lift Doors" on Melee's front page). Removed from Distance Grab, BD22 VR Reloaded, GNRC and WoS; Distance Grab keeps its palm switch. A hand holding a gun no longer takes a door. Old rsqdg_door*/rsq_door* settings start from defaults.
- Door lift: any hand lifts a door again (gun, fist or empty), as in the old Distance Grab. The palm switch moved to RSQ Melee too ("Palm Flips Switches"). GNRC 0.9.4 and WoS 1.0.2 rebuilt without their door code.
- Snap-turn fix everywhere hand movement makes an action: the shared throw (9 mods), the shared gestures (Melee, Gun Cards, Miniboss, Tactical Rig), Saber swings and Force push (also caught 30-degree snaps it missed), Whip, Distance Grab throws, Melee guard, WoS minigun spin.
- RSQ Optimization: three more switchable takeovers: Rounds Near You (BD bullets only where a ShieldSaw, Melee, saber or Grab could stop them), Park Head Boxes, Lost Soul Trails.
- BD22 VR Reloaded: its own punch, butt strike and pistol whip are gone (RSQ Melee's); axe, sword, chainsaw and reload gesture get the snap-turn fix; bullet-hit dots are engine particles now.
- Barrels, redone (owner): hold a barrel and a ring shows where that hand aims (red on a monster, amber on the floor), with BOOM! over the target; that hand's trigger throws it there. Any blow (jab, hook, uppercut, shove, butt strike, pistol whip, whip, BD22 VR axe) launches a floor barrel at what you look at. Rows: Point And Throw Barrels, Any Blow Launches Barrels, Landing Ring, Target Word.
- Snap-turn fix, round 2: Distance Grab carried barrels (turn haul, grip changes, the catch), the Wheel's turn-back, RSQ Melee club, the shared throw (a both-hands frame-turn check), GNRC/WoS free fists and melee (also in their build scripts). Gray Cybie's quake shove really moves you now (QuestZDoom was wiping it).
- Defaults are now the owner's own settings (his config, 144 values across 18 series mods and BD22 VR): e.g. Tactical Rig vest higher and smaller (0 / 0.8), Laser Sight dot on enemies only with a small spot, SlowMo drain + reload + gesture burst, Score hit-stop. Left out: his measured height, rank/tier state, debug and one-time flags, Glow In The Dark's rolled look, hand tone and grapple hand. Kept today's Distance Grab pull arc.
