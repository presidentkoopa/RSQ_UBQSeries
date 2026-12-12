# RSQ UBQ Series: history before the changelog

Rebuilt from git: the commit messages, their dates and the folders they changed. Newest first, one section per date, grouped by mod (a commit counts for the mod whose folder it changed; tools/, design/ and the rest are Series/tools). From 2026-12-07 on see [CHANGELOG.md](CHANGELOG.md).

Merges, handoffs, design notes, mockups, rig-test logs, pk3 rebuilds and README or art churn are left out unless they changed what a player gets. "Rig only" work (tested on the desktop test rig, not in a headset) is listed like the rest.

**Start:** the first commit is 2026-08-15 (Gun Bonsai Offhand VR); the series repo starts 2026-10-26. See [Start](#start).

## 2026-12-05

Weapon sets: WoS Reloaded 1.0.1, GNRC Reloaded 0.9.3, BD22 VR 3.0.4.2.

- RSQ Distance Grab: knows the WoS Reloaded, GNRC Reloaded and Brutal Wolf VR guns.
- RSQ Wheel: knows the WoS Reloaded, GNRC Reloaded and Brutal Wolf VR guns.
- RSQ VisualRewards: knows the WoS Reloaded, GNRC Reloaded and Brutal Wolf VR guns.
- RSQ Gun Cards: knows the WoS Reloaded, GNRC Reloaded and Brutal Wolf VR guns; the weapon sets' grenades go by their
  own names.
- RSQ Score: rows for the WoS Reloaded, GNRC Reloaded and Brutal Wolf VR guns.
- RSQ Laser Sight: beams for Brutal Wolf VR's guns.
- Weapon sets: WoS Reloaded and GNRC Reloaded 0.9: rebuilt on BD22 VR 2.0.6e with the 0.8 code read's fixes and BD22
  VR's menu rows. 0.9.1: True Bullets dots fixed; Brutal Wolf / GNRC sounds; start with both guns. WoS Reloaded 1.0 /
  GNRC Reloaded 0.9.2: missing gun sounds back; BD22's Dual button works. WoS Reloaded 1.0.1 / GNRC Reloaded 0.9.3: no
  recoil, their own grenade, the gesture for any gun, no hitting yourself. RSQ Brutal Wolf VR (test27) and its test
  room in their own folder for direct links. BD22 VR 2.0.6f is renamed 3.0.4.2.

## 2026-12-03 to 2026-12-04

RSQ Optimization; the ModDB pack (front page: BD VR Reloaded 3.0 + RSQ Arcade 2.0, all pk3s updated)

- Series: settings and handlers looked up once and kept, across 13 mods: the same behaviour, less script time. Front
  page follows the ModDB page: its order, its words and its screenshots.
- RSQ Gun Cards: BD22 VR 2.0.6c's off-hand flamethrower gets its small card.
- RSQ Miniboss (Boss): the approved effect trims, each with its own switch (Test and Debug > Performance), on by
  default. The pink champion's raise walk stops if its champion is gone.
- RSQ Monsters: the approved effect trims, each with its own switch (Test and Debug > Performance), on by default.
- RSQ Optimization: RSQ Gore is now RSQ Optimization (RSQ Gore retired). RSQ FX: bullet impacts, decorations' flares,
  sparks, smoke and torch flames made only in sight; a fight's flame trails, sparks, smoke and debris drawn as cheap
  tracks. Monster Rounds: Brutal Doom's monster bullets fly on one trace a tic, and monster hitscans become rounds you
  can see.

## 2026-11-28

Small fixes.

- RSQ Melee: the green paint ring and its buzz are gone (never asked for; it showed on every rifle shot).
- RSQ ShieldSaw: a shield drawn from a fist and thrown gives the fist back, not RSQ Saber's off blade.

## 2026-11-27

pk3s rebuilt for the 20 series mods changed today.

- Series: in-game How To Play ("HOW TO RIP AND TEAR") in every mod: a tab per loaded mod, Score's tab is its Glossary,
  a Body tab on the Doom marine, Show Me through the Rig's ghost hand. Performance passes 1-4: a fight's script time
  from about 6 ms a tic to about 4. Every README rewritten from the code; the front page rewritten from them.
- RSQ Melee: fists knock shots away with no open palm; the trigger aims a punched or shoved barrel; a slow gun swing
  no longer launches one. Barrels thrown from the hand are Melee's launch (whip and butt strike launch them too).
- RSQ Grapple: the air spike is back; the pull-to-you code is deleted. Rig-check fixes.
- RSQ Distance Grab: rig-check fixes.
- RSQ Grenade: the grenade type is kept across maps; stun and smoke fixes; the mushroom blast shrinks with the mega.
- RSQ Tactical Rig: no gun lost between holster and hand. Clutter pass 4.3 -> 1.9 ms a tic. Freeing a holster by
  holding a hand in it is removed; the Saber on Hip row is removed. Body Turn Angle and Delay drive the torso follow;
  cigarette pocket moved clear of the holsters. Use (A) is the main hand's: it takes the saber and whip at the hip.
- RSQ Wheel: the key opens and closes it, the trigger chooses; nothing in the world while it is up; Skip Holstered
  Guns. One Time While Open row (Normal / Slow / Frozen) in place of three switches; Use takes no card. Reach in, pull
  a card out and throw a gun back are removed. Off-hand alt fire always picks for the off hand; the ring points with
  the hand; its beam is thick enough to see.
- RSQ SlowMo: slow motion running dry plays its end cue; lean fix.
- RSQ VisualRewards: no lost bits with Score loaded; LEVEL UP!, REVIVE!, REVENGE! and 1UP! also as toasts. 80% of ammo
  bits go to the guns in hand, 20% to the others (in the Wheel's green).
- RSQ Gun Cards: kills credited by the hand that made them; a bare off hand shows the Status card. BD22 VR's saw and
  sword get a real watch card; Tilt to Eyes fixed; wrist cards show when you look at them.
- RSQ Saber: one press, one Force Push; no wrist twist for the second blade.
- RSQ ShieldSaw: the owner's controls: one button, main fire paints, a flick throws, off fire revs and unlocks; the
  off hand's trigger locks on. Mounted only on the off shoulder, and in the Wheel. A perfect block sends a missile
  back 1.6x faster and stops a bullet dead.
- RSQ Whip: two moves: the Wide Swing and the Ground Crack. Everything else is gone.
- RSQ FnF: the off-hand weapon is kept across maps; the beam is led to the hand.
- RSQ Glow In The Dark: its on/off switch fixed.
- RSQ Miniboss (Boss): only the Start Fight card calls a fight; a life costs Rank; no thrall drops guns; one weapon
  per kiosk; CRITICAL! is a monster word. Graves Rise rolls 30% a fight.
- RSQ Monsters: Colourful Hell's own drops removed (bits and rewards only); the Void Orb on both Mastermind variants.
  Monster Tier capped at Red while a map loads; the EX bosses' "A chill runs down your spine" shows again.
- RSQ Graveyard: rising is rare and random: Rise Chance 50 -> 15. At most 100 stones; stones kept on load.
- RSQ Score: lives and total carry over; rows for the Grapple's kick and air spike and the Whip's two moves; dead rows
  and combos out. Brutal Doom 22's chainsaw counts as the chainsaw; Direct Hit counts BD22's vanilla Cyberdemon.
- RSQ Laser Sight: rig-check fixes.
- RSQ Controls: RSQ Controls replaces RSQ Accessibility (removed) and RSQoopaControls. One row, "Controls:
  RSQoopaControls / My Own", switches both ways and saves your own controls. RSQoopaControls.cfg no longer ships: the
  menu does it.
- RSQ Optimization: RSQ Gore: Brutal Doom 22 / XMVE gore replayed cheaply, death recipes, XMVE hit sensors; on by
  default, Blood Level Normal.

## 2026-11-25

Pacing and gold.

- RSQ Melee: the gun-butt shove knocks back and staggers, no damage.
- RSQ Grenade: ONE THROW's middle ground: a forearm throw counts; a marked throw needs a push toward the mark, and it
  curves in.
- RSQ Tactical Rig: stored guns hang on their holsters again; mags refilled on a life or revive, with a toast; AMMO
  FULL on the HUD.
- RSQ Wheel: Grenade kinds spread wider and named on hover.
- RSQ SlowMo: no adrenaline while spending it; a reload never stacks on the smoke; button reloads buy no slow motion.
- RSQ VisualRewards: Gold from three sources only; a Big Boss throws 180 gold bits (900 gold, one Epic offer); gold
  bits last 20 s; Legendary Economy off drops none.
- RSQ Gun Cards: the wrist counts RSQ Grenade's grenades.
- RSQ Gun Bonsai VR: Gun Bonsai VR is back to the two-hand patch and its screens.
- RSQ Saber: throws on ONE THROW's middle ground; the wrist twist is off-hand only.
- RSQ ShieldSaw: throws on ONE THROW's middle ground.
- RSQ FnF: throws on ONE THROW's middle ground.
- RSQ Miniboss (Boss): no FINISH! over a staggered thrall; one Boss a map by default. The agreed pacing: Red at the
  end, flatter health, your damage keeps up, one bar after the Boss, kiosk odds by colour. Bosses from the whole
  Colourful Hell roster with mixed escorts and four Boss traits. All 18 Big Bosses as kits from their own code
  (CYBERTRON ends on its Romero head; the WHITE SPIDER OF TERROR's twin and splits fight beside it); a line of light
  from each GUARD summon; DAMAGE UP toast. The colour ceiling reads hub map names (Compendium MegaWAD SuperMix).

## 2026-11-24

The Lash, the kick-off, the Glossary.

- Series: every mod's options page in Brutal Doom 22's style. RSQ PlayLog: real play written to a file, for tuning.
- RSQ Melee: one set of hands: the Melee Hands row is gone.
- RSQ Grapple: you fly to every monster and kick off: no yank and no pull-to-you (Yank Picks, Scorpion Pull, Air Kick
  rows gone); the claw bites only live monsters. Kick all but humans and imps, KICK! over a kill; the kick starts on
  the bite; no hover at the top; a double jump in any jump.
- RSQ Distance Grab: a lit saber's hand reaches.
- RSQ Grenade: throws like a ball.
- RSQ Tactical Rig: the flare holster clear of the off saber spot; the cigarette pocket at a shirt pocket's height.
- RSQ Wheel: the data sheet shows only what matters (ammo with mag size, kills / fired / hit, headshots, condition,
  LegenDoom, Gun Bonsai, holster), in one letter size with clean digits. Counts Brutal Doom's own headshots per gun;
  the sheet shows the choosing hand's gun.
- RSQ VisualRewards: ammo bits fill both hands' guns. THREAT! over risen legendaries off by default.
- RSQ Saber: the off-hand saber stands down while the off hand is on another gun's grip; Brutal Doom's Dual key puts
  the second saber away / brings it out.
- RSQ Whip: the Lash, a redesign: flick to crack, sweep, snag (trip / interrupt / pin), parry.
- RSQ Glow In The Dark: Shuffle Profile, Randomize Look, Reroll Colours, Reroll Every and Randomize Colours on the
  first page.
- RSQ Miniboss (Boss): LegenDoom Lite is a row on the Boss page; Rank follows a World Tier set from outside; a map's
  kills share a fixed 2 Rank points. The weak points explain themselves (SHOOT THE TARGETS!, N LEFT), flash and pop on
  every hit; WEAK! over each, CRITICAL! over the Boss when all are broken.
- RSQ Monsters: Monster Tier by colour name on the first page; "World Tier" gone from the menus.
- RSQ Score: bonuses in three columns under the three bars; the RSQ Score Glossary (Score page, F1 / Read This!):
  every bonus and combo, what earns it.

## 2026-11-23

The Boss rework (pk3s rebuilt)

- RSQ Melee: the arcade impact on every punch, pistol whip and butt strike; the headlock's three-hit combo, the third
  a bowling ball; K.O.! is FATALITY!
- RSQ Grapple: aim Dot and Aim Trim; the claw rides the firing line, and where you look while two-handing a gun. Slow
  motion at the top of the kick-off and the double jump; more kick-offs (Kick Mass 400, Air Kick); no hook while the
  Wheel is open.
- RSQ Distance Grab: doors ease to the hand; Door Reach for big doors; a flick finishes.
- RSQ Grenade: explosions stay under the ceiling, every mod's too, with its option; big explosions outdoors only.
- RSQ Tactical Rig: Chest holsters reach 0.13 m; a full gun holster beats the pouch and grenade spot; the left chest
  gun sits right.
- RSQ Wheel: opens without the lag; off-hand alt fire picks and keeps it open; the grenade fan spread wider.
- RSQ SlowMo: the contextual bar lives under the adrenaline bar and always names its cause; the Boss meter and
  SlowMo's bars sit beside Score.
- RSQ VisualRewards: a map boss pays twice a Boss's gold; Fight Kill Rewards; a thrall's fight kill throws its extra
  health bits.
- RSQ Gun Cards: the off-hand chaingun gets its card.
- RSQ ShieldSaw: a marked release throws, as the saber's does.
- RSQ Miniboss (Boss): the Boss rework: arrival Around You, camping pressured, a telegraphed attack, BREAK! and melee
  finishers (any melee on a staggered monster finishes it, with a short slow-mo). Rank and the director: Rank's Score
  and gold multiplier; a new game starts at Starting Rank; Score lives feed Rank; Bosses step up each life. Tougher
  Boss fights: a Boss's life by time to kill, thralls x1.5 to x2 health by Rank. The Big Boss fix: no thralls, health
  by time to kill, BREAK! x3; GUARD after EXPOSED!; each life forces the monster's own phase; the arrival card and the
  drop-in slam. Mikk-'s mk_champions and Yholl's LegenDoom Lite built in (Lite stands down while LegenDoom is loaded).
  The kiosk fits under ceilings; no TARGET! over the Boss or Big Boss.
- RSQ Score: a new game starts with one Score life; a Finisher row.

## 2026-11-22

The kiosk, gold and one throw feel.

- RSQ Distance Grab: a pulled barrel sits in the hand as one picked up off the floor.
- RSQ Grenade: one throw feel with FnF and ShieldSaw; the grenade kind's name as a small world word on it.
- RSQ Tactical Rig: assigning the gun in your hand to a holster keeps it in your hand.
- RSQ VisualRewards: the scene music holds through the Boss fight and DOWN. Gold only from special kills, and a little
  for skill (Gold From, Skill Gold); a map's boss monster counts as a Boss for gold. The invulnerability bar's icon is
  Doomguy's god-mode face.
- RSQ Gun Bonsai VR: Unlock RSQ Features: one master switch.
- RSQ Saber: the twirl is removed.
- RSQ ShieldSaw: one throw feel with Grenade and FnF.
- RSQ FnF: one throw feel with Grenade and ShieldSaw.
- RSQ Miniboss (Boss): the kiosk offers only guns you already have, with a comparison strip showing the effects'
  numbers. Boss Effects Light / Full.
- RSQ Graveyard: rise Chance (50%) and Random Delay: not every monster rises. A compile error that stopped the game
  starting fixed.

## 2026-11-18

Wheel text fix.

- RSQ Wheel: the same text under any mapset (no more garbled text); always its own font.

## 2026-11-17

Critical Hits, world words.

- RSQ Melee: punch sounds credited to Streets of Rage 2.
- RSQ Grenade: your grenades in BD22 VR Reloaded's under-barrel launchers, each round keeping its kind; the held
  grenade is named for its kind.
- RSQ Tactical Rig: Under-barrel launchers take your grenades.
- RSQ Wheel: Weapons Around the Wheel; a slot's card reads "N WEAPONS".
- RSQ SlowMo: room reverb while DOWN.
- RSQ VisualRewards: World words: REVENGE!, REVIVE!, LEVEL UP! and 1UP as signs in the 3D world; Monster Word Size
  slider.
- RSQ Whip: the lock-on beam never stacks up with the Wheel open.
- RSQ Miniboss (Boss): the original's thrall link, marker and shield ring; thralls cut its damage; no greed; nothing
  changes mid-fight; the ceiling cap. The Start Fight card on the inside of the off wrist.
- RSQ Monsters: every damaging monster railgun is a travelling beam; a Boss fight's monsters never change tier.
- RSQ Score: Critical Hits: Mikk-'s Critical Shots ported, landed by RandomCrits' coloured random crit shot (Cyan by
  default). Gold kept through a death survives a save load; a read-only head-shot question for other mods.
- RSQ Laser Sight: Brutal Doom's own head rule for BD22 / XMVE monsters; with Score loaded the headshot colour is what
  Score pays.

## 2026-11-16

Two releases: the Boss rework and DOWN rule, then the Boss kiosk and gold; weapon sets 0.8.

- Series: the front page redone with README art; every mod README gets the animated title and dividers.
- RSQ Melee: the owner's punch sounds, one per hit; effects at SlowMo's world speed.
- RSQ Grapple: the owner's kick sound; Hook Hand (pick the hand); the vignette follows speed.
- RSQ Distance Grab: the burning barrel goes off when thrown; a full gun gripped up close is left where it is.
- RSQ Grenade: barrels, blasts and sparks run at SlowMo's world speed; back in slot 9 with Brutal Doom 22; drop it at
  your feet; bomblets use the chosen explosion.
- RSQ Tactical Rig: the Boomerang Gun returns to its own holster.
- RSQ Wheel: the data sheet reads Weapon Condition and a set's fire mode.
- RSQ SlowMo: DOWN first with lives held; getting-up health by DOWN count (+100 / +66 / +33 on the REVIVE chip); the
  DOWN screen in Arcade Gold (DOWN!, BE QUICK OR BE DEAD). The series' world effects slow with the world.
- RSQ VisualRewards: Arcade Gold banners: REVIVE, -1UP, BOSS DEFEATED!, BOSS WINS!, +1UP; BOSS INCOMING! with the
  owner's siren; LEVEL UP in Arcade Gold; SOTN headline letters; toasts. The invulnerability bar; Word Font (five
  fonts) for words over monsters; Kill Rewards at most 100 bits a death.
- RSQ Gun Cards: Weapon Condition: big hits wear the held gun, repair at the kiosk; gold on the off-hand watch card; a
  MODE row for the fire mode. No bridge pk3s: the off hand's small card ships in the pack that defines the guns.
- RSQ Gun Bonsai VR: check E fixes.
- RSQ Saber: effects at SlowMo's world speed.
- RSQ Whip: check E fixes; Whip Pulls Monsters on.
- RSQ FnF: effects at SlowMo's world speed; check fixes.
- RSQ Glow In The Dark: check E fixes; "Boss" in its console line.
- RSQ Miniboss (Boss): the Boss kiosk and gold: three priced legendary offers when you stand still near it, REPAIR, in
  SOTN letters. Big Boss bar beside the Boss meter (25% a Boss won); called by a Boss's rules or by itself; thrall
  drops. The fight's tiers from the world tier; the win's life crate; check E fixes (segments on the Boss bar and
  more).
- RSQ Monsters: Monster Assembly: cleaned up, its own menu, the tier flash in the coming colour, Colourful Hell Plus
  R3.0.1's new bosses as EX-tier bosses; check E fixes.
- RSQ Graveyard: check E fixes; Living Stones and Bones Bridge on.
- RSQ Score: Doomguy faces as life pips; a death through the life hold costs one life, not all; the Boss row reads
  "Boss".
- RSQ Laser Sight: check E fixes.
- RSQ Controls: Accessibility review fixes.
- Weapon sets: GNRC Reloaded 0.8: GNRC's own empty click, one shot per pull, Start With Two Pistols, the rifle's
  underbarrel launcher as an option, Vanilla Damage; README for the standalone player. WoS Reloaded 0.8: butt strike
  on the long guns, hold-to-charge Nova Ball / Hyper Nova and the owner's other new mechanics.

## 2026-11-15

Model-drawn gun cards.

- RSQ Wheel: Group by Slot and Keep Out of Walls.
- RSQ SlowMo: DOWN is all or nothing, only once no Score life is left.
- RSQ Gun Cards: every gun's small card drawn by models (pk3 8.5 MB, was 20 MB); no small card on the cigarette or the
  road flare.
- RSQ Miniboss (Boss): tethers a solid chain at any length; the Start Fight card always on the inside of the off
  wrist, grey until the fight can be called, gold then. Miniboss Kills Tier Up Monsters, on by default.
- RSQ Monsters: BD22 the default monster set again; Colourful Hell for minibosses.

## 2026-11-14

Painted monster colours.

- RSQ Monsters: the painted colour art for Brutal Doom 22 + XMVE monsters merged; dying bodies carry the tier colour.

## 2026-11-13

Grapple 2.0; weapon sets 0.1.0.

- RSQ Melee: owns the gun-butt strike, pistol whip and VR punch; the shove stands down only for BD22 VR on Brutal
  Doom.
- RSQ Grapple: Grapple 2.0, rebuilt from nothing: the off hand's instant hook, GET OVER HERE for light monsters, the
  kick-chain off big ones (slow motion per link, double jump), the air spike. The claw at jpalomo's speed; Chain
  Cancelled! on a miss; Aim Assist only on double-jump-marked monsters; dizzy stun.
- RSQ Distance Grab: works in games without Doom's barrels (Selaco VR); the engine laser where there is one.
- RSQ Grenade: the Neon Crescent out of the barrel rotation, set off by the air spike.
- RSQ Tactical Rig: another game's grenade at the grenade spot.
- RSQ SlowMo: the Grapple-Slam trigger. DOWN keeps the view up (Lower View When Down off).
- RSQ Whip: on a Rope, Jump Lets Go; Crack at Gold.
- RSQ Miniboss (Boss): swap health by real full health; switched-off colours out of the roll; a map-wide tier-up cap.
- RSQ Monsters: BD22 / XMVE monsters on the colour ladder; tier tints recolour the body (guns, metal, eyes, blood and
  fire keep their own) and follow corpses and gore. A monster that changes colour keeps its champion, legendary and
  size; every BD / XMVE monster enters at Common. Painted per-part colour art (Imp, troopers, Hell Knight, Baron,
  Revenant, Arch-vile, Mancubus, Arachnotron, Cyberdemon, Spider Mastermind, Demon, Spectre, Lost Soul, Cacodemon,
  Pain Elemental, BD gore); BD22 + XMVE Tiers the default.
- RSQ Laser Sight: Weapon-set guns use BD22's barrel rows; the WoS 1911 gets its own beam.
- Weapon sets: GNRC Reloaded 0.1.0: the ten GNRC weapons rebuilt in ZScript; both sets get the basics (RSQ Grenade's
  frag on slot 0, BD22 VR's punches).

## 2026-11-12

Miniboss bar, DOWN's clock; WoS Reloaded 0.1.0.

- Series: "Bossfight" reads "Miniboss" everywhere the player sees it; Rumble Backup covers every mod.
- RSQ Melee: Barrel Launch: an uppercut or a gun-butt shove sends a barrel to the nearest monster.
- RSQ Distance Grab: no grab with both hands on the grip; the thrown axe comes back; HEALTH FULL / ARMOR FULL.
- RSQ Grenade: Barrel explosions x2 and blast reach x1.5.
- RSQ Tactical Rig: swap at Another Gun's Holster; the axe holster shares one axe pool.
- RSQ Wheel: models for the SMG, flamethrower, grenade launcher, rocket launcher and BFG10k; a bigger data sheet that
  grows with the ring.
- RSQ SlowMo: DOWN owes one kill; the bar is the DEATH IN clock (9, 6, then 3 s); bonus monsters buy 0.25 / 0.5 s; the
  target's crosshair flies in.
- RSQ VisualRewards: Words and HP bars stay under the ceiling; THREAT! over a risen legendary, fading after 3 s; a
  gun's level-up as a small wrist toast; the level card takes the small gun card's place.
- RSQ Gun Cards: cards Alive (the cards breathe); a watch card only while it faces you; the small card moves further;
  Remove HUD Health and Armor.
- RSQ Gun Bonsai VR: the status screen shows a gun's LegenDoom power; Remove HUD Health and Armor.
- RSQ Whip: a heavy crack is always a critical; the stun tool (a crack's flinch is held); Lock-On Controls; hand over
  hand on a snagged whip; on a rope, fire lets go and alt-fire reels.
- RSQ Miniboss (Boss): the inner-wrist START FIGHT? card (needs the full meter); the HUD miniboss bar in SOTN's
  boss-bar style; a 5-second arrival with the LED clock. 3-5 thralls, every one a different full Champion, arriving
  risen and boosted; thralls drop no gun or health bits; no Icon of Sin sound; the rise costs no lives.
- RSQ Monsters: no frozen statues (an iced monster dies its own death); candles no longer wear a piece of the Wicked
  Archvile; the tier-change flash full-bright.
- RSQ Score: Down 10 -> 13.
- RSQ Laser Sight: a gun held on its side keeps its laser.
- Weapon sets: WoS Reloaded 0.1.0: all twelve Weapons of Saturn guns rebuilt in ZScript for VR (contact saw, Saturn V
  lock-on, the 1911 in the FBX pistol hand).

## 2026-11-11

Strength ladder, no HUD over menus.

- Series: no HUD over menus, series-wide; the ShieldSaw gauge removed. Eyes from the standing eye height, never DOWN's
  (fixes shots offset while DOWN).
- RSQ Melee: Boxing gloves at the hands' size; out of weapon slot 1; Start With Melee Hands puts them in the inventory
  only.
- RSQ Grenade: Kill Colour tints on the strength ladder.
- RSQ Tactical Rig: Cigarette slow motion 15 s by default, carried across a level change; FnF's flashlight behind the
  flare holster.
- RSQ Wheel: one fist card for gloves and fists; 3D model cards for the saber, shield, whip and fist; the real pickup
  frame on a card.
- RSQ SlowMo: the green world bar for the revive and the cigarette; a DOWN target that plays dead counts as killed.
- RSQ VisualRewards: Tier gems on the strength ladder; LegenDoom drop words (rarity and power over a drop); LEGENDARY
  over a risen legendary.
- RSQ Gun Cards: Item cards clear of the hand; no big number for countless items.
- RSQ Gun Bonsai VR: the LegenDoom pickup card; the bare fist's picture on the status screen.
- RSQ Saber: stands down under Slappers Only; a remote bolt blocked on the blade pays nothing.
- RSQ ShieldSaw: the plate's block test fixed.
- RSQ FnF: with the Rig's flare holster, the chest pocket is off.
- RSQ Miniboss (Boss): Tier bonus by your Gun Bonsai VR level, on the strength ladder.
- RSQ Monsters: the colour ladder numbered by strength: 1 Common, 2 Green ... 10 Red, 11 Abyss, 12 Black, 13 White.
- RSQ Graveyard: the obituary as words over the stone; a warmer gold candle.
- RSQ Score: Roster rows on the strength ladder; the line centred between Gun Bonsai VR's gauges.
- RSQ Laser Sight: lasers go out during a watch check (no phantom voxels).
- RSQ Controls: two hands on the gun is never a watch check.

## 2026-11-10

Ropes, keys and the training remote.

- Series: icon set B: tier gems and Champion icons by the HP bar, the miniboss bar and Score's rows. Keys pass: Wheel
  one Open Wheel key, ShieldSaw Draw only (lock = hold the trigger), Whip none. The main page README installed.
- RSQ Melee: Slappers Only is fists only; Guard needs the gloves; Clear Out's Force Push ring; Ground Pound's rainbow
  pixel shockwave.
- RSQ Grapple: the controller grips hold the rope, and an empty hand touching it does too; one Fire Hook key with a
  hand option.
- RSQ Distance Grab: a full gun you carry says AMMO FULL and drops.
- RSQ Grenade: Quick Grenade (BD22's toss) and its key fixed; chain mega blasts (every 3rd the mega, every 5th the
  mushroom); Replace Brutal Doom's Barrels on by default; new Kinetic explosion sounds.
- RSQ SlowMo: DOWN is "Be Quick or Be Dead"; the Quick Grenade trigger; Fog Tint Strength.
- RSQ VisualRewards: scene music stops at a map change.
- RSQ Gun Cards: a card for every series weapon (saber lit, flares, flashlight, cigarettes).
- RSQ Gun Bonsai VR: code-read fixes.
- RSQ Saber: the training remote: a saber game (heals 25 a knock-down, wrist panel, 30 s rounds, slows the world on a
  deflect); second saber lit on draw. One throw: uses Grenade's throw reading (2.5 m/s).
- RSQ ShieldSaw: one throw: uses Grenade's throw reading (2.5 m/s); ricochet rings stay with their targets.
- RSQ Whip: grips and touch hold the rope; Whip and Gun ("Indiana Jones"): the whip in one hand, any weapon in the
  other; the whip's Rope perks.
- RSQ Miniboss (Boss): renamed from Bossfight; a failed landing retries quietly; x3 bits and the life crate gone;
  Graves Rise Mode.
- RSQ Monsters: MeatGrinder removed; Tier Icons Above Monsters row.
- RSQ Graveyard: a riser that does not fit finds the nearest free spot; netplay: everyone's stones.
- RSQ Score: Greedy and Severed retired.
- RSQ Laser Sight: ours always wins over QuestZDoom's M8F laser; no keybinds; the range readout drawn in VR at one
  apparent size; Beam Sparkle (off).

## 2026-11-09

DOWN's look, explosions, MeatGrinder.

- RSQ Melee: F.E.A.R. blood mist; 1 s shove slow motion; Brutal Doom's fists punch with the reader.
- RSQ Distance Grab: a thrown barrel is a thrown keg for Score; Palm Gate off only with Grab Keys on.
- RSQ Grenade: new explosions: barrels (six pixel-art sequences), a rocket blast and a mega blast; BD rocket and
  grenade launchers use them; the wall scorch fades; the throw works on PC VR.
- RSQ Tactical Rig: Flare, flashlight, grenade, cigarette, whip, saber and ShieldSaw never take a gun holster; a
  bigger ammo pouch; cigarettes no longer refill each level.
- RSQ Wheel: ring text in RSQ Score's font.
- RSQ SlowMo: DOWN's look: a black-and-white world with a blood-red tint, a slow fall, the Death In entrance; Fog
  Colour row; the red-alert DOWN music. Reload Length and Reload Hands; smoking: your shots fly at full speed too.
- RSQ VisualRewards: arrival beams and their sounds, monster words, scene music; a Kill Rewards crash fixed.
- RSQ ShieldSaw: old saved back tweaks no longer tip the stowed shield.
- RSQ FnF: one flashlight (DarkDoomZ's own is gone); no free flare at a level exit; the battery carries over.
- RSQ Glow In The Dark: DarkDoomZ built in (credited); GITD and DarkDoomZ are one; a Randomize Colours key.
- RSQ Miniboss (Boss): the rework: a staggered beam arrival, shield, thrall windows, tier-ups, lives; Miniboss From /
  Thralls From; the owner's boss track.
- RSQ Monsters: the MeatGrinder set and a Monster Set selector; only RSQ Monsters' menu (Monster Diagnostics folded
  in).
- RSQ Score: 32 monster roster rows; melee audit rows; one head-shot check for every monster, paid only on the killing
  blow's head hit.
- RSQ Laser Sight: the beam stays on between shots.

## 2026-11-08

Rig for new players, RSQ Monsters.

- RSQ Tactical Rig: for new players: rules shown, free a holster by hand, auto height, a ghost-hand tip, a struggle
  hint, seated layout, forgiving shoulder grabs.
- RSQ ShieldSaw: the stowed shield lies flat along the back.
- RSQ FnF: the clipped flashlight is a 12 cm pocket light.
- RSQ Monsters: RSQ Monsters: RS Monsters brought in (Quest edition).

## 2026-11-07

DOWN v3, the holster web.

- RSQ Melee: Barrel Lock-On.
- RSQ Distance Grab: release to throw (auto-release removed); Barrel Lock-On.
- RSQ Tactical Rig: holster assignment from the Wheel; BD22 VR dual wield with assigned holsters.
- RSQ Wheel: the holster web (Marine / Mirror view); big ring numbers.
- RSQ SlowMo: DOWN v3: the plate, tiers, targets and turn markers, bits bank; Panel Size; with Champions loaded,
  targets are real Champions. Barrel cues: Barrel Multi-Kill, Chain Reaction, Barrel Near You, Locked Barrel.
- RSQ ShieldSaw: owns the off-shoulder holster.
- RSQ Graveyard: Graves Rise without a cap.
- RSQ Score: a Score life crate from Bossfights.

## 2026-11-06

The 1.0 list; DOWN / REVIVE.

- RSQ Melee: blows work switches; the uppercut kicks barrels; new hit sparks.
- RSQ Grapple: jpalomo's speed; lets go on arrival.
- RSQ Distance Grab: grabbable flares; throw fixes.
- RSQ Grenade: replaces Brutal Doom's grenade.
- RSQ Tactical Rig: hand rules, holster lock, keyring doors.
- RSQ Wheel: one fist, JFO font, freeze time, one card per BD22 gun.
- RSQ SlowMo: DOWN / REVIVE, the near-death mode (DOWN -> REVENGE -> REVIVE on a clock); Heavy Hit Slowdown; two bars;
  Low Health trigger removed; a cause line.
- RSQ Gun Cards: the small card's spot saved per gun; a looser watch check.
- RSQ Gun Bonsai VR: HUD Colour Cycle (off in Photosensitive and colour-blind modes).
- RSQ ShieldSaw: the saw cycles and draws blood.
- RSQ Whip: more reach; Switches First.
- RSQ FnF: the flare throws like the grenade, can be grabbed, hurts and burns, can be shot out; a flashlight battery
  with an on-model meter; six flashlight colours.
- RSQ Glow In The Dark: Randomize; More Lights credited.
- RSQ Miniboss (Boss): Graves Rise at Bossfights; the original tether at half the cost; Ignore Spawn Restrictions.
- RSQ Graveyard: RSQ Graveyard joins: gold stones for spent Score lives, Living Stones, Bones Bridge.
- RSQ Score: SCORE letters.
- RSQ Laser Sight: Laser: Quest / PC VR; an arc and an enemy-only dot.

## 2026-11-05

Bossfight.

- Series: icons: road flare, flashlight, Force hand, boxing gloves.
- RSQ Distance Grab: the Arc flies as smoothly as the Whip's fetch.
- RSQ Tactical Rig: Torso Follows Room Turns; a lit flare is never holstered; gun throwing off by default; an unlit
  cigarette goes after 7 s; full speed in the cigarette's slow motion; Score earns cigarettes; a miniboss kill refills
  the pocket.
- RSQ Wheel: Picks along Laser Sight's beam; a LegenDoom rarity row; ShieldSaw card icon.
- RSQ SlowMo: one countdown bar for every slow motion (side gauges removed); Slow Motion Length slider.
- RSQ VisualRewards: HP bar icons: legendary gem, ally heart, burning flame, whipped lash, tier pips.
- RSQ Gun Cards: numbers centred; Inspect Gesture without Accessibility.
- RSQ Gun Bonsai VR: one look: "GBOVR Menus and HUD" On/Off; XP bars that breathe.
- RSQ Saber: the saber shows on Gun Bonsai VR's status card.
- RSQ Whip: a holstered whip draws seated in the hand.
- RSQ FnF: a lit flare throws like the grenade; the beam no longer hides monsters and fades over Beam Length; the
  hotspot an option.
- RSQ Miniboss (Boss): Bossfight: called-in fights with a meter (watch check + Use), arrival in view; the meter fills
  from Score, Gun Bonsai or both; a kill gives a Score life; the original Minibosses! art and Effects Density.
- RSQ Score: the reward cue lights the bar, not the view (faster); a spent life plays Dakka's revival fire; Miniboss
  pays a share of the kill.
- RSQ Laser Sight: a straight-flying shot is never shown as a lob.
- RSQ Controls: RSQ Gestures folded into RSQ Accessibility: one fewer pk3.

## 2026-11-04

0.99a / 0.99b / 0.99c: menu pass and bug list.

- Series: Menu pass: every mod one page plus Test and Debug, in the Radiant Silvergun Options order by group; locked
  rows greyed. A learned Gun Bonsai VR upgrade no longer overrides its menu row. Credits ship in the pk3s (JFO, fonts,
  saber model, ShieldSaw).
- RSQ Melee: punch with any fists, not only Melee Hands; Ground Pound and Clear Out work without Gestures.
- RSQ Tactical Rig: Vanilla Doom's guns on the body; every grab zone shows its fading sphere; Move Gun at Watch
  without Gestures.
- RSQ Wheel: a LegenDoom legendary on the data card.
- RSQ VisualRewards: bits fly to you from 2 m; OVERKILL off by default; Brutal Doom's dying bodies drop no bits.
- RSQ Gun Cards: the watch card works without Gestures; the status card with Draw in the World.
- RSQ Gun Bonsai VR: the Force takes half the saber's XP; left-handed screens.
- RSQ Saber: the Force push turns monsters' shots back; Show Sabers hangs them at the hip without the Rig.
- RSQ ShieldSaw: Hit-Stop Tics caps Strike True; respects LegenDoom 3.0's Legendary Monsters: Disabled.
- RSQ Whip: show Whip hangs it at the hip without the Rig; Grab Snag swing assist.
- RSQ Miniboss (Boss): checked with full LegenDoom 3.0.
- RSQ Controls: simple menus for all 20 mods.

## 2026-11-03

Headset pass; RSQ VisualRewards, Glow In The Dark and FnF arrive.

- Series: hands read where the last frame put them (Distance Grab, Melee, ShieldSaw, Gestures, Saber): walking and
  strafing no longer read as swings. Every mod ships its README in its pk3.
- RSQ Melee: the swat and the Hadouken meet bullets.
- RSQ Grapple: the default is jpalomo's original hook (a fling to the claw, a throw of a hooked monster); the rope
  bends round corners; a mantle from a wall-rope hang.
- RSQ Distance Grab: snap Pull; Kill Rewards bits never grabbed; no Gun Bonsai tree.
- RSQ Grenade: shoot thrown grenades; Faster Grenades in Slow Motion; Shot Grenade Reach.
- RSQ Tactical Rig: the cigarette is yours from the start (lit by the Zippo at the tip); the torso turns only with
  stick turns, Recenter Torso; whip and flare holsters; an ammo pouch for hand reloads; the grenade in its holster.
- RSQ Wheel: edge Sweep and the comparison card off; fist, lightsaber and whip icons; the fist always on the ring.
- RSQ SlowMo: Shootdodge and Slow Me Too; your own key from the start; a sent-back shot is no push; the Real-Time
  Countdown bar.
- RSQ VisualRewards: RSQ VisualRewards: HP bars, damage numbers (JFO metal digits, running total, OVERKILL, HEADSHOT,
  kill slam), level-up displays and Kill Rewards in one mod (replaces RSQ_HPBars and Gun Bonsai VR's Kill Rewards).
- RSQ Gun Cards: the new watch card (Weapon / Status / Both, JFO); numbers centred, reserve in gold, RELOAD and a red
  0 when empty.
- RSQ Gun Bonsai VR: the Force and deflecting are earned; XP only to the weapon that did the damage; the Force learns
  from the saber; gauges fill in VR.
- RSQ Saber: Force Lightning; Force Hand (our hand / original); Force Only With the Saber; Hand on the Hilt.
- RSQ ShieldSaw: follows every snap and smooth turn; Shield on the Rig.
- RSQ Whip: an aimed swing anchor (crack swings you from a wall or ceiling); Crack Knocks Enemies Back (off); Hand on
  the Handle; coiled for the Rig's holster.
- RSQ FnF: RSQ FnF: the VR road flare and the flashlight (held in BD22 VR's pump hand); works with the Rig's flare
  holster.
- RSQ Glow In The Dark: RSQ Glow In The Dark: the owner's 1.1 in ZScript; v2 with profiles, living liquids and
  reactions.
- RSQ Miniboss (Boss): counts as a Boss (six switches); LegenDoom Best Health.
- RSQ Score: one tool vocabulary; 229 named combos and 84 bonus rows; the Counterplay family; the bar fills in VR
  (Size Large).

## 2026-11-02

Gun Bonsai VR becomes the progression spine.

- RSQ Melee: the Hadouken works on Brutal Doom; the uppercut lifts (capped at 3 m); hit sparks a head's size; the
  Headlock holds the real monster.
- RSQ Grapple: default: pull to where you shot it; Swing and Momentum an option.
- RSQ Distance Grab: both beams with Laser Sight; a grabbed gun goes to the hand that grabbed it.
- RSQ Grenade: Grenade kinds (Impact, Incendiary, Freeze, Stun, Smoke, Flash, Charm, Infight), cycled on the alt
  trigger; Cook Sense.
- RSQ Tactical Rig: the cigarette ritual; an empty hand is really empty.
- RSQ Wheel: card Look; a calm hover.
- RSQ SlowMo: bullet catch and head-bound glow removed; automatic slow-mo has a cooldown and its own switches; World
  Speed slider; a Triggers page.
- RSQ VisualRewards: HP bars no longer give away a monster about to turn legendary.
- RSQ Gun Cards: the "voxel lasers" fixed.
- RSQ Gun Bonsai VR: Upgrade trees for the series: Fists (Power, Elemental, Combos, Counter, Grappler, Rage), Saber,
  ShieldSaw, Grenade, Grapple, Distance Grab, Gunslinger, SlowMo, Whip and Kill Rewards. HUD gauges: SlowMo's (cyan)
  and the Berserk Meter (red), alive with colour.
- RSQ Saber: the lock mark in the blade colour; the second saber starts put away.
- RSQ ShieldSaw: the stowed shield hangs from the body, not the head.
- RSQ Whip: simulated in the body's frame (snap turns and walking no longer swing it); physics rebuilt on MIT's
  research whip; a fast lasso.

## 2026-11-01

0.9: RSQ Grenade and RSQ Melee.

- Series: READMEs with Test-it checklists; the load order checked.
- RSQ Melee: RSQ Melee: punches, gloves, Slappers Only, the gun-butt shove with slow-mo and the F.E.A.R. Effect, the
  Headlock, Guard, Hadouken, Wall Splat, Heavy Hands.
- RSQ Distance Grab: hand swap removed.
- RSQ Grenade: RSQ Grenade: BD22 VR's ring, spoon and cook plus the teeth pull and a speeding red flash.
- RSQ Tactical Rig: real Zippo and cigarette sounds; Use during the watch check moves a gun (off); the keyring its own
  spot.
- RSQ Gun Cards: works on plain Doom 2.
- RSQ Saber: the second saber is its own off-hand weapon.
- RSQ Whip: real recorded cracks, heavy or light by how hard.
- RSQ Score: hit-stop on big kills; score on the wrist.
- RSQ Controls: Accessibility wired into every mod: Steady Hands, Seated Play, Slower Taps, Rumble Strength. Gestures:
  the gun-butt shove and slow-mo after it.

## 2026-10-31

Teardown picks and QoL rounds.

- RSQ Grapple: brake the swing, slack rope lets go, lasso flick throw, two hands on the rope.
- RSQ Distance Grab: throws let go by themselves; spin, trails and dust; barrels blow on a hard throw; aim assist;
  two-hand lift; body and human shields; throw the Headlock.
- RSQ Tactical Rig: six gun holsters (cross-draw); quick swap; holsters kept between levels; the cigarette the owner's
  way; a grenade spot on the buckle; the keyring; thrown guns hurt.
- RSQ Wheel: cards on the gun, a watch card and side cards; the ring's own art; QoL: shared-ammo names, two-hand pick,
  last-used first, drag to arrange; settings now save.
- RSQ SlowMo: catch a bullet, lean out of its path, smooth walkers, colour drain; five bugs fixed; close-call and 4 s
  burst options.
- RSQ VisualRewards: HP bars: length by toughness, hit flash, frozen and held markers, Aimed Only.
- RSQ Gun Cards: RSQ Gun Cards, split out of the Wheel: the watch card, +N on pickup, RELOAD, grenades, the status
  card, colour by ammo, kills, room light.
- RSQ Saber: swept-arc cuts, double-knock parry, stabs; blade-width blocking; hum by swing speed; hit-stop and parry
  slow-mo options.
- RSQ ShieldSaw: block to plate size; ricochet throws; the shield on your back; turned shots follow your swing; wall
  slam; never sets off Brutal Doom's stealth-kill cutscene.
- RSQ Whip: the whip as a weapon: always out, trigger marks, alt cycles, pull back to yank by mass, the off-hand
  lasso, a flail; a harder crack hurts more.
- RSQ Laser Sight: the dot follows BD VR 2.0's shots; swims on liquids, glints on metal, sits on a monster's body; the
  grenade arc learns the shot.
- RSQ Controls: RSQ Gestures, a shared gesture service; Accessibility QoL: series Reset, Rumble Strength, Seated Play,
  Steady Hands, comfort preset, Rumble Backup, Two-Hand Brace.

## 2026-10-30

RSQ Wheel and RSQ Whip.

- RSQ Distance Grab: the Headlock blocks projectiles.
- RSQ Tactical Rig: holds the off hand while the engine has it.
- RSQ Wheel: RSQ Wheel: REMA's weapon wheel ring on stock QuestZDoom 17.3; one button, either hand picks;
  hold-point-release; cards and voxels.
- RSQ SlowMo: three clock fixes.
- RSQ Gun Bonsai VR: a punch no longer lands through a wall.
- RSQ Saber: 137 settings cut to 26, 142 menu rows to 11 on one page.
- RSQ ShieldSaw: the grind sweeps; two held-prop fixes.
- RSQ Whip: RSQ Whip: the simulated bullwhip, out of Grapple into its own pk3.

## 2026-10-29

Defaults.

- RSQ Distance Grab: walk-up grip grab; off-hand Headlock; per-kind pickup switches.
- RSQ Tactical Rig: Saber holsters on their own hand's side.
- RSQ Saber: the sprite-layer blade by default; the Force on the off-hand fist's alt trigger.
- RSQ Score: Headlock combo.
- RSQ Laser Sight: spread ring off by default.

## 2026-10-28

Radiant Silvergun Options.

- Series: one parent menu, Radiant Silvergun Options, with BD22Q-style pages.
- RSQ Gun Bonsai VR: the Gun Bonsai Offhand VR patch moves into the series' repo with its history.
- RSQ Laser Sight: Credits m8f's Laser Sight as inspiration.

## 2026-10-27

Series 0.9, then 1.0: Score, Grapple, Miniboss, Accessibility and HP Bars join.

- Series: Champions and LegenDoom Lite compatibility; menus in BD VR Weapons' style.
- RSQ Grapple: RSQ Grapple (from jp_grapple): hook from either hand, rope swing and reel, yank, chain rope,
  hand-over-hand climbing, Gun Bonsai hook upgrades.
- RSQ Distance Grab: doors lifted by hand (moved from the Rig); WorldHands' grab ported; stands down when two-handing;
  Brutal Doom's fists count as an empty hand.
- RSQ Tactical Rig: stays on the body and turns with you; fit to the player; Brutal Doom holstering; visible holsters
  with the guns hung as worn; a mirror; an optional torso (the Doom marine by default); seated mode; saber holsters;
  the simple rig (four gun holsters, two saber spots).
- RSQ SlowMo: answers other mods (adrenaline, slow-mo active); two slow-motion bugs and two costs fixed.
- RSQ VisualRewards: RSQ TopHPBars joins.
- RSQ Gun Bonsai VR: Melee and suite upgrade paths (sabers, ShieldSaw, Grapple, Distance Grab, Rig, SlowMo);
  Adrenaline charges SlowMo; XP Source (damage / style / both); its own screens.
- RSQ Saber: Dual sabers like Brutal Doom's dual guns; the training remote as a scored game; blocks Brutal Doom's
  attacks on contact; flick down reloads.
- RSQ ShieldSaw: Lock-on its own button; Draw from the shoulder with Use (option); BD22 monster tiers; Double Block
  Radius; flick down reloads.
- RSQ Miniboss (Boss): RSQ Miniboss: the owner's set piece, rebuilt from Tartlman's Minibosses! v0.1.1.
- RSQ Score: RSQ Score joins: only real kills score; Melee, Physical and arcade (Grapple) bonus families; Champions
  and LegenDoom Lite rows; the combo system; score across the suite.
- RSQ Laser Sight: retired after the headset test, then rebuilt (a beam from each gun's barrel, fading with distance)
  and back in 0.9.
- RSQ Controls: RSQ Accessibility: colour-blind play and handedness for every mod; photosensitive mode, one-handed
  play, gesture ease, comfort vignette, cue and text size.

## 2026-10-26

The series repo starts: Distance Grab, Laser Sight, Tactical Rig, SlowMo.

- RSQ Distance Grab: RSQ Distance Grab: spring carry, weighted throws and impacts, rumble; yields to melee hands and
  the saber; a tuning page.
- RSQ Tactical Rig: RSQ Tactical Rig: body holsters (grip or Use to draw and holster), the door lift, Ermac's
  cigarette (slow-mo pulse, heals under 35), the saber hilt on the hip.
- RSQ SlowMo: RSQ SlowMo: slowed time near players, dodgeable rounds, trails, adrenaline, the reload moment.
- RSQ Saber: polish: one rumble route; turns and head turns are not cuts; joins the series repo with its history.
- RSQ ShieldSaw: polish: one rumble route; holster fixes; joins the series repo with its history.
- RSQ Laser Sight: RSQ Laser Sight: UZDXREMA-style colours; the spread ring and grenade arc learned from each gun;
  range readout.

## 2026-10-24

Saber and ShieldSaw feel.

- RSQ Saber: the Graflex set; a second saber (Vader, Rogue One); haptics fixed; turning your body is not swinging;
  nothing cuts through a wall.
- RSQ ShieldSaw: measures your arm, not your walking; the three trigger speeds re-picked; contacts heard where they
  happen.

## 2026-10-23

ShieldSaw v0.6 and v0.7; UltraBadassQuestSaber imported.

- RSQ Saber: UltraBadassQuestSaber as shipped, then eleven defects fixed; a cut that clears space, a thrust, a release
  that throws; rumble; a parry worth making; twelve HD saber fonts; sounds from the blade.
- RSQ ShieldSaw: v0.6: Use / off-hand inputs, pinned hands, live lock rings. v0.7: the shield on the right side, the
  locks hold, the disc comes back. A Fit page; the bash clears space; a perfect block announces itself; five baked
  sizes.

## 2026-10-22

ShieldSaw v0.2 and v0.3c.

- RSQ ShieldSaw: RS_ShieldSawQ v0.2: the shield saw for stock QuestZDoom 17.3. v0.3c: off trigger / alt-fire input,
  the shoulder zone.

## 2026-10-03

Gun Bonsai credit.

- RSQ Gun Bonsai VR: a weapon that names itself as the inflictor gets the XP; score pays the gun that earned it.

## 2026-10-02

Wheel wave 2.

- RSQ Wheel: a stowed gun stops being offered; a hard throw throws.

## 2026-09-29

Fixes.

- RSQ Gun Bonsai VR: four attribution and lifetime bugs fixed.

## 2026-09-13

The VR weapon wheel.

- RSQ Wheel: RS_WeaponSelectionSystem: the VR weapon wheel (later RSQ Wheel).

## 2026-08-15

The first commit.

- RSQ Gun Bonsai VR: Gun Bonsai Offhand VR: two hands, and XP that follows the gun; Show Info cycles the hands.

## Start

History starts on **2026-08-15**, the first commit of the Gun Bonsai Offhand VR patch (it moved into this repo with its history on 2026-10-28). Other mods brought their own earlier history with them: the VR weapon wheel from 2026-09-13, RS_ShieldSawQ from 2026-10-22, UltraBadassQuestSaber from 2026-10-23. The series repo itself starts on **2026-10-26** ("Hub: start").
