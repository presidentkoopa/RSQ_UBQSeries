# Who owns what (2026-11-01)

One home per mechanic, so a feature is tuned in one place and never built twice. **Read this before adding a
feature**; if it overlaps a row, it goes in that row's mod, or the owner decides first.

The owner's model (11-01, agreed): "GBOVR is upgrades only for the mods it detects. RS Score is points and combos
for only the mods it detects." **RSQ Melee owns fighting with your body; Distance Grab owns objects; Gestures only
reads hands; Gun Bonsai VR only levels things up; Score only scores.** The melee merge happened on 2026-11-01 (the
owner approved RSQ Melee as its own pk3, an exception to his no-new-mods rule). No mod requires another: each only
gains features when another is loaded.

## Hands and melee

| Mechanic | Home |
|---|---|
| Reading the hands (watch check, thrust, pull, punch kind, shove, braced, still) | Gestures (answers only; acts on nothing) |
| Punch damage and hit feel, SuperPunchOut's boxing gloves, Slappers Only, Start With Gloves | RSQ Melee |
| Guard, Heavy Hands, Hadouken, Wall Splat: the moves | RSQ Melee (a Melee row each; since 2026-11-25 Gun Bonsai VR unlocks nothing, so the rows decide with it loaded too) |
| Guard, Heavy Hands, Hadouken, Wall Splat and the other glove upgrades: offering, levels, numbers | Nobody since 2026-11-25 (owner: "i just want GunBonsai OffhandVR, we don't want to add anything to it"): Gun Bonsai VR's trees are gone |
| Gun-butt shove (reads its own swing; stands down for BD22 VR's own), slow-mo after a shove, F.E.A.R. Effect | RSQ Melee |
| Sending a barrel at a monster: a punch (the uppercut), the gun-butt shove, the pistol whip, the butt strike, a throw from the hand; the trigger paints the target | RSQ Melee (owner 11-27: "i feel like melee should have throwing barrels"; one barrel launch for all of them, barrelfly.zs). Picking a barrel up and carrying it is Distance Grab's: it hands the throw to Melee by name (`RSQML_Service` "barrel.throw") when Melee is loaded and keeps its own throw without it. How a barrel goes off is Grenade's (below) |
| Headlock (off hand holds a monster, Human Shield, the headlock throw) | RSQ Melee (the thrown monster flies through Distance Grab's throw when it is loaded) |
| Walk-up grab, carry, throw, distance pull | Distance Grab |
| Doors by hand (grip, Use or a palm takes hold and lifts) | RSQ Melee (owner 2026-12-12: "door lift moves to RSQ Melee -- ONE copy, in Melee"; stripped from Distance Grab, BD22 VR Reloaded, GNRC Reloaded and WoS Reloaded). Distance Grab and the Tactical Rig's keyring ask it by name (`RSQML_DoorService`, the rsqml_door* events) |
| Palm switches (a palm laid on a switch flips it) | RSQ Melee (owner 2026-12-12: "palm switch moves to RSQ Melee too"; it was Distance Grab's) |
| Moving a gun between hands | Tactical Rig (holster with one hand, draw with the other) |
| Saber, ShieldSaw, Whip, Grapple melee | their own mods |
| The Force (Push; Pull of monsters and of pickups, which fly to you and are taken; Grip, which carries and flings a monster; the Force jump) | Saber (its own; Distance Grab's pull and carry are the empty hand's) |

## The companion

| Mechanic | Home |
|---|---|
| A second marine who is always with you: following across any map (your trail, doors and lifts that repeat, locked doors with your key, teleporters, the catch-up), the guard that keeps him from changing the map, and his body (RSQ Avatar's fifteen pieces, posed by solving the limbs) | RSQ Companion (owner 2026-12-23 06:06: "just get him into the fucking series he isn't a fucking gadget"). His body's models, measures and limb maths are RSQ Avatar's: `Companion/tools/wear_avatar.py` copies them and never changes `Avatar/` |

## Portals

| Mechanic | Home |
|---|---|
| A pair of doors shot onto walls, floors and ceilings; the view through them; carrying players, monsters, missiles and hitscans from one to the other | RSQ Portal Gun |

## Gadgets

| Mechanic | Home |
|---|---|
| Taking back a gadget that stands, by a grip within reach; putting one on the wheel at the ammo pouch; hitting one of your own (a sentry, a shield's wall) | RSQ Gadgets (its own things only). The grip keys are Distance Grab's, the pouch is Tactical Rig's, both by name |

## Body and gear

| Mechanic | Home |
|---|---|
| Holsters (guns, sabers, grenade spot), keyring, gun throw, cigarette | Tactical Rig |
| The body you see: torso, arms solved to the hands, the body's own hands, legs, boots, the head in mirrors; which parts are drawn from where you look | Avatar (2026-12-21). RSQ_Avatar.pk3 is the Avatar laid over Tactical Rig (tools/build_all.py, an "over" pack): the rig's rows above stay the rig's, its code is not copied, and the body asks it by name for its heading and the head's honest pitch (`RSQTR_BodyService` "body.yaw", "head.pitch"). While the Avatar's torso is worn the rig's own torso and helmet stand down. Load RSQ_Avatar.pk3 OR RSQ_TacticalRig.pk3, never both |
| The hand grenade on plain Doom (pin by ring or teeth, throw by hand, cook, red fuse, grenades scattered per map); stands down for Brutal Doom VR's own grenade | Grenade (own pk3, owner-approved 11-01) |
| Barrels: how a barrel goes off (the lit blink, five explosions at random, their sounds; its reach, Barrel Blast Radius x1.5 by default); Doom's barrel damage kept; stands down for Brutal Doom's barrels unless Replace Brutal Doom's Barrels | Grenade (owner 11-09: "part of grenade?"; no new mod) |
| Explosions' look, barrels and grenades: the new grenade blast (Original selectable), Explosion Colour (Normal / Room Complement / Kill Colour / Grenade Kind), the explosion light, the room's contexts (wall, low ceiling, open sky, water, liquid floors, chain, crowd gib) | Grenade (owner 11-09; explosions.zs). The look only: the slow motion of a barrel's or grenade's blast stays SlowMo's (Barrel Multi-Kill, Chain Reaction, Barrel Near You, Grenade Blast); Glow In The Dark's glow and Monsters' tiers are read by name |
| Second saber's draw and stow | Tactical Rig holster + Saber (its dual on/off) |
| Weapon picking by wheel | Wheel |
| Ammo / status cards on the wrist | GunCards (watch check from Gestures) |
| The small card in the off hand on another pack's guns: the MODELDEF blocks keyed by those guns' classes, a copy of the card's models, the states naming its sprites, the RSQGCOFF list | Generated by GunCards (tools/gen_modelcard.py), shipped by the pack that defines the guns: BD22 VR Reloaded (2.0.5a on), Grenade. No separate pk3 to load (owner 11-16; the RSQ_GunCards_<pack>.pk3 bridges are gone) |

## Shots

| Mechanic | Home |
|---|---|
| What a shot does to the room: bullet holes that stay (walls, floors, ceilings), hanging dust, ricochets that fly on, shots through thin cover | RSQ Ballistics (owner 2026-12-19: "in the UBQSeries, RSQ Ballistics"; own pk3) |
| Near misses at full speed (a monster's bullet past your head: crack, whiz, a tick in the hands) | RSQ Ballistics. SlowMo keeps its own for its slow rounds in slow motion |
| A kill shot throws the body | RSQ Ballistics (bullets only; a punch's knockdown and the Wall Splat stay RSQ Melee's) |
| The room's answer to a firefight: sparks and a flash on a ricochet or a hit on metal, chunks knocked off a surface that lie on the floor, gun smoke that builds up, dust in your face from a monster's shot near your head | RSQ Ballistics (owner 2026-12-19). The light and the smoke clouds themselves are the lighting's (`RSTL_Service` "light", "smoke"), a lamp going out is the lighting's ("lamp.shot": Ballistics only reports a stray shot); the weapon sets keep their own small impact chips |
| A monster flinching from a heavy bullet hit (pushed along the shot, its own Pain state, once every 50 tics, never a boss) | RSQ Ballistics (bullets only; a punch's stagger stays RSQ Melee's) |
| A beat of slow motion on a trick kill (ricochet, through cover) or three quick kills | Asked by RSQ Ballistics, done by SlowMo (`netevent rsqsm_start:ballistics`, an automatic slow under SlowMo's Other Mods switch) |
| The gun's own side of a shot: muzzle, flash, tracers, brass, recoil | Each weapon set |
| The flying round (True Bullets), for every shot of the player's, his sentry's, his companion's and his gadgets' (owner 2026-12-23: "we have one home for TrueBullet and it lives in ballistics"). The old weapon sets' own flying round stands until they are rebuilt, and RSQ Ballistics stands down for a player's guns while one is on | RSQ Ballistics (`Ballistics/zscript/rsqbl/truebullets.zs`) |
| The wall impact pack (chips, dust by material, the material's sound, the ricochet sound) | RSQ Ballistics since 2026-12-19 04:33 (its Wall Impacts row, default RSQ Ballistics); a weapon set's own pack stands down when RSQ Ballistics answers `RSQBL_Service` "owns.impacts" 1 (owner 2026-12-19: the set gives way). It answers 0 until the pack has moved |

## The world

| Mechanic | Home |
|---|---|
| What falls into a liquid splashes; which floors are liquid (TERRAIN) | RSQ Environment since 2026-12-22: MTO Liquids by MObreck, whole, its look not to be changed (owner). Brutal Doom's own 3D splash models are Brutal Doom's |
| Windows you can climb through | RSQ Environment since 2026-12-22 (it was OpenWindows) |
| The room's echo | RSQ Environment's Room Echo since 2026-12-22 (it was LiveReverb). When it may sound: RSQ SlowMo's Reverb When Down ("echo.hold") |

## Shared services (read by others, own no gameplay)

| Service | Home | Read by |
|---|---|---|
| Time slowing (`rsm_pulse`, `slowmo.active`) | SlowMo | Saber, ShieldSaw, Rig cigarette, Melee (shove slow-mo, F.E.A.R. window), Score, Miniboss, Wheel |
| Scoring, combos, awards (counts what the others do; does no melee itself) | Score | Melee (F.E.A.R. Effect award; the Headlock's "grab.hold" touch), Miniboss |
| Head shots (the head-shot test and its damage, Heads on Demons, Cacos and Spiders) | Score (head.zs) | any mod by name: `RS_ScoreService` "headshot", "head.at" |
| Critical hits (the crit chance as a tracked stat, the crit roll and its damage) | Score (crit.zs, critboost.zs) | `RS_ScoreService` "crit.chance" by name |
| Score lives and the revival (the hold at 1 health, the refill, the revival blast) | Score (handler.zs, revive.zs) | Miniboss (Score sends it "rank.life"; its LUCKY asks "life.spend") |
| The life crate (a Score life as a pickup) | Score (lifecrate.zs) | Miniboss (the win's 1UP crate, tierup.zs) |
| Gold, the bank the Boss kiosk spends (`RS_ScoreService` "gold.add", "gold.spend", "gold") | Score (gold.zs) | Visual Rewards (gold bits deposit), Miniboss (the kiosk spends), Gun Cards (GOLD n) |
| The Glossary (every bonus and combo, what it pays and needs; the How To Play's Score tab) | Score (glossary.zs, tools/gen_glossary.py) | Score's own menu row |
| Upgrade levels and their numbers (`RSQ_MeleeUpgradeService`; since 2026-11-25 "loaded" and every level answer 0; XP credit, "claim", "credit.*", "stagger", "knockdown", "is.melee" and "weapon.level/xp" still answer) | Gun Bonsai VR addon | Melee, Saber, ShieldSaw, Whip, Grenade, Wheel, Gun Cards |
| The last punch, the Guard, which mod takes an off-grip press (`RSQML_Service`) | Melee | Gun Bonsai VR (glove upgrades), Distance Grab |
| Monster markers | VisualRewards (the HP bars) | reads the others |
| Weapon condition (design/WEAPON_CONDITION.md: every gun's condition, big-hit wear, the curve, damage on hit, backfire / misfire; `RSQGC_Service "cnd.*"`) | Gun Cards (cnd.zs) | VisualRewards (steel bits), Miniboss (the kiosk's REPAIR), BD22 VR Reloaded (its spread) |
| Arrival beams (a monster another mod brings in arrives on a beam, hidden until its reveal) and monster words (GUARD!, TARGET!: one-off and held words over a monster in RS Score's font) and pops (`RSQVR_Service` "beam", "word", "word.hold", "word.clear", "pop") | VisualRewards (rsqvr/beams.zs, words.zs) | Miniboss (the Bossfight's arrival, its words and thrall-kill pops) |
| The reward words as signs in the 3D world (REVENGE!, REVIVE!, LEVEL UP!, 1UP; Reward Words: In the World / On the HUD / Both) (`RSQVR_Service` "worldword"); a gun's muzzle by name (`...MuzzleService` "muzzle.at") | VisualRewards (rsqvr/worldwords.zs); the muzzle: LaserSight (`RSQLS_MuzzleService`) | Score (1UP, from the life crate); VisualRewards itself (REVENGE / REVIVE on SlowMo's DOWN joins, LEVEL UP on Gun Bonsai's "bonsai-level-up") |
| The LegenDoom HUD (direction D, owner 11-11): the pickup card and the row under the gun hand's gauge; LEGENDARY over a risen legendary | Gun Bonsai VR (rsq/ui/legendoom.zs: card, row); VisualRewards (rsqvr/ldword.zs: the word) | reads LegenDoom and BD22 VR's LD mode by name |
