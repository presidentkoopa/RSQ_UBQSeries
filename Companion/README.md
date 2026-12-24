<p align="center"><img src="../design/readme_art/mods/companion_title.gif" alt="RSQ Companion"></p>

# RSQ Companion

A second marine who goes through Doom with you in VR, for stock QuestZDoom 17.3. He follows, takes orders, fights by
rules that leave the game yours, goes DOWN and is picked up, and uses the series' own toys. He wears RSQ Avatar's body:
fifteen pieces, arms and legs worked out every tic, moved by motion capture of a real person.

<p align="center"><img src="renders/first_look.png" alt="The companion in the game: Doomguy carrying Doom's shotgun, on Doom II MAP01" width="300"> <img src="renders/aiming.png" alt="He aims the shotgun at a Hell Knight: the butt in his shoulder, his left hand on the pump" width="340"> <img src="renders/down.png" alt="DOWN: on one knee, his head hanging" width="300"></p>

**[Download RSQ_Companion.pk3](https://github.com/presidentkoopa/RSQ_UBQSeries/raw/main/pk3/RSQ_Companion.pk3)**. It needs no other mod. Single player.

**Where it stands (2026-12-24).** Nobody has worn him in a headset or heard him yet. Every feature below carries one of
two marks:

- **RUN**: it ran on the test rig on 2026-12-23 and is in the pack on `main`.
- **CODED**: written since then, on branch `companion-check-2`. It compiles (checked 2026-12-24) and has never run. It is
  not in the download.

<p align="center"><img src="../design/readme_art/mods/companion_divider.png" alt=""></p>

<a name="contents"></a><img src="../design/readme_art/heads/companion/contents.gif" alt="Contents" height="44">

**For players**

1. [What he is](#what-he-is)
2. [What you need](#what-you-need)
3. [Giving him orders](#giving-him-orders)
4. [How he fights](#how-he-fights)
5. [When he goes down](#when-he-goes-down)
6. [His guns](#his-guns)
7. [With the series' toys](#with-the-series-toys)
8. [Between fights](#between-fights)
9. [Options](#options)

**The deep dive**

10. [Every feature and its state](#every-feature-and-its-state)
11. [His rules, exactly](#his-rules-exactly)
12. [Gun levelling in detail](#gun-levelling-in-detail)
13. [Weapon packs](#weapon-packs)
14. [How he is built](#how-he-is-built)
15. [Changes in other mods](#changes-in-other-mods)
16. [Tested and not tested](#tested-and-not-tested)
17. [Not done](#not-done)
18. [Planned](#planned)
19. [Files, building, notes](#files-building-notes)
20. [Credits](#credits)

<p align="center"><img src="../design/readme_art/mods/companion_divider.png" alt=""></p>

# For players

<p align="center"><img src="../design/readme_art/mods/companion_divider.png" alt=""></p>

<a name="what-he-is"></a><img src="../design/readme_art/heads/companion/what-he-is.gif" alt="What he is" height="44">

The co-op player you never had. He is the marine you are not: with RSQ Avatar loaded he wears whichever body you do not
(Doomguy without it), in one of 30 outfits (`renders/outfits_doomguy.png`, `renders/outfits_marine.png`).

- **He follows you across any map** by the way you walked. Only when that fails does he appear beside you, behind you
  where there is room and with no flash, so he is simply there when you turn. **RUN**
- **Doors, lifts, teleporters:** he opens a door that shut behind you, rides a lift after you and walks through a
  teleporter after you. He opens a locked door only when you hold the key. He never throws a switch, never opens a
  one-time door, never sets off a trap. **RUN**
- **He moves like a man.** Standing, walking, running, sidestepping and backing off are motion capture, fitted to his
  body every tic. He has weight: he leans into a start, brakes, sinks at the knees when he lands, and a hit knocks him.
  He climbs a ledge up to 1.2 times his height, jumps where your trail left the floor and dives out of the way of a
  missile. **RUN**
- **He is never in your way.** You walk through him and your shots pass through him. Nothing of yours hurts him. **RUN**
- **He never dies.** He goes DOWN, and you pick him up. **RUN**

<p align="center"><img src="../design/readme_art/mods/companion_divider.png" alt=""></p>

<a name="what-you-need"></a><img src="../design/readme_art/heads/companion/what-you-need.gif" alt="What you need" height="44">

- **QuestZDoom 17.3**, stock. The pack is script only.
- **The pack alone** gives you a marine with Doom's shotgun.
- **A weapon pack that offers him its guns** (today: Vanilla Doom VR 0.99.10, eight guns) gives him one of every gun
  you carry. See [Weapon packs](#weapon-packs).
- **The rest of the series is optional.** He finds each mod by name and uses it when it is there:
  Grapple, ShieldSaw, Grenade, Saber, Whip, Melee, SlowMo, Wheel, Gun Bonsai VR, Visual Rewards.

<p align="center"><img src="../design/readme_art/mods/companion_divider.png" alt=""></p>

<a name="giving-him-orders"></a><img src="../design/readme_art/heads/companion/giving-him-orders.gif" alt="Giving him orders" height="44">

| How | What it does | State |
|---|---|---|
| **Use on him** | He stays, a hand up. Use again and he nods and comes along. When he is down, Use picks him up | RUN |
| **By hand**, empty hand, grip shut | A fist up over your eyes: stay. Draw the hand in to your chest: come along. An arm held out at a place: go there, if he can see a way; if not he shakes his head | RUN (rig controllers) |
| **Order items** you carry | Stay Here, Come Along, Go Where I Point, That One (the monster you point at is his, first and to the finish), Hold Fire / Fire At Will, and Frag Out with RSQ Grenade. On the inventory bar, or bound to a key | RUN |
| **RSQ Wheel, ITEMS ring** | The same items as cards on the Wheel's ITEMS ring | RUN from the console; never taken by hand |
| **RSQ Wheel, the data sheet** | Point at the sheet in the middle of the ring. The main hand's trigger turns the ring to his orders alone; the off hand's to your gadgets alone. The same again, BACK or Open Wheel returns | CODED (changes RSQ Wheel) |
| **Both fists up** | He strikes a pose for a photo | CODED |

<p align="center"><img src="../design/readme_art/mods/companion_divider.png" alt=""></p>

<a name="how-he-fights"></a><img src="../design/readme_art/heads/companion/how-he-fights.gif" alt="How he fights" height="44">

- **Your target first:** what you just hurt, then what is coming at you, then the nearest thing that is awake. He never
  wakes a monster. **RUN**
- **Never through you:** he holds his fire while you stand in his line and steps aside until it is clear. **RUN**
- **Your kills stay yours:** he leaves a monster you hurt in the last five seconds, and any boss, on one point of
  health. **RUN**
- **Not your fight for you:** while you have hurt nothing for five seconds he fires at well under half his rate. **RUN**
- **He moves in a fight:** holds a distance, strafes, changes direction, backs off. He needs a moment to react and his
  head turns at a human rate. **RUN**
- **A laser** from his gun to what he is about to shoot, in his own colour. **RUN**
- **Up close:** a monster that reaches him gets his gun's butt, his left fist, and every third blow his boot, which
  throws it back to where his gun can work. **RUN** (butt and fist before the blade: **CODED**)
- **He shares:** when you are badly hurt he throws you a stimpack (two a map); when the gun in your hands is nearly dry
  he throws you its ammo from his own. **RUN**

<p align="center"><img src="../design/readme_art/mods/companion_divider.png" alt=""></p>

<a name="when-he-goes-down"></a><img src="../design/readme_art/heads/companion/when-he-goes-down.gif" alt="When he goes down" height="44">

Only a monster hurts him. A hit that would kill him puts him down on one knee, and he drags himself toward you with a
hand up. **Kill the monster that did it, or reach him and press Use**, and he is up at once at full health. You have 20
seconds, then 14, then 8 as he goes down again on the same map. If nobody comes he is out for 20 seconds more and gets
up by himself at a quarter of his health. **RUN**

In the headset both controllers knock three times when he goes down, so you know it with your back to him. **CODED**

<p align="center"><img src="../design/readme_art/mods/companion_divider.png" alt=""></p>

<a name="his-guns"></a><img src="../design/readme_art/heads/companion/his-guns.gif" alt="His guns" height="44">

<p align="center"><img src="renders/gunrack.png" alt="His guns from the weapon pack, laid out" width="520"> <img src="renders/reload_pistol_and_super.png" alt="He reloads a pistol and a double shotgun by hand" width="420"></p>

- **One of each gun you carry**, with a weapon pack that offers them. When you pick up a gun he has one too; your ammo
  pickups give him his share. He takes nothing off the floor. **RUN**
- **He picks the gun for the job** by distance, by what it is and by what he has rounds for. **RUN**
- **He fires by the gun's own numbers** (pellets, spread, damage, rate, magazine) and **reloads by hand**: the
  magazine out, a hand to his belt, a fresh one in; shells into a shotgun one at a time. **RUN**
- **Attachments:** every attachment you carry is on his gun too, where it fits, and counts in his shots. **CODED**
- **His guns level**, with RSQ Gun Bonsai VR: each gun of his earns XP for what he hits and levels as yours do. You
  pick its upgrade cards. He has a level of his own, shown over him. **CODED** (changes RSQ Gun Bonsai VR). See
  [Gun levelling in detail](#gun-levelling-in-detail).
- **A health bar** over him, with RSQ Visual Rewards: the bar its monsters have. **CODED** (changes RSQ Visual Rewards)

<p align="center"><img src="../design/readme_art/mods/companion_divider.png" alt=""></p>

<a name="with-the-series-toys"></a><img src="../design/readme_art/heads/companion/with-the-series-toys.gif" alt="With the series' toys" height="44">

| Mod | What he does with it | State |
|---|---|---|
| RSQ Grapple | When your hook takes you where he cannot walk, he throws a claw of his own and comes along its chain | RUN |
| | Now and then he hooks the monster he is fighting, is pulled to it and kicks it | CODED |
| RSQ ShieldSaw | A monster's shot he could not dodge is turned back off the shield on his arm | RUN |
| | He throws the disc; it cuts, sticks or glances and comes back to his hand. Every third blow up close is a shove with the shield | CODED |
| RSQ Grenade | He carries its grenades and throws them at a crowd, or where you point with Frag Out. Never where the blast reaches you. He dives clear of yours | RUN |
| RSQ Saber | While your own saber is out, a monster that reaches him is cut with a saber in his left hand | RUN |
| | A shot coming at him that is not a rocket is batted back at whoever fired it | CODED |
| RSQ Whip | A monster a few steps off gets the chain cracked at it: it staggers and is pushed back | RUN (its damage cut to 64: CODED) |
| RSQ Melee | A monster you uppercut or kick into the air he shoots while it is up there; one you hold in a headlock he leaves alone | RUN |
| | He knocks a light monster into the air and leaves it for you, and that launch counts for your Air Combo | CODED (changes RSQ Melee) |
| RSQ SlowMo | In your slow motion he moves at full speed. When he dives from a rocket and you can see him, time slows for a second and a half | RUN |
| RSQ Gadgets | Nothing yet | planned |

<p align="center"><img src="renders/check/shield_grenade_tandem.jpg" alt="Rig frames: his shield, a grenade thrown, a monster shot in the air" width="700"></p>

<p align="center"><img src="../design/readme_art/mods/companion_divider.png" alt=""></p>

<a name="between-fights"></a><img src="../design/readme_art/heads/companion/between-fights.gif" alt="Between fights" height="44">

- He waves when a map begins and when he sees you again after a while. When you both stand a while he looks about
  and checks his wrist. **RUN**
- **A fist bump:** hold a fist out at him from near by and he holds his own out. Put yours on it. **CODED**
- **Trust**, never shown: a hand up when he is down, the kill he is owed and fist bumps make him bolder, further from
  you and nearer the monsters. Left down, he keeps close. **CODED**
- In the series' break room he does not shoot. (On `main`, not run: the arcade maps were not loaded in the check.)

<p align="center"><img src="../design/readme_art/mods/companion_divider.png" alt=""></p>

<a name="options"></a><img src="../design/readme_art/heads/companion/options.gif" alt="Options" height="44">

Options > Radiant Silvergun Options > RSQ Companion. Every row has a tip in the menu.

| Row | Default | State |
|---|---|---|
| Companion, Body, Outfit | On, The Other One, His Own | RUN |
| He Fights, His Kills Are Yours, His Guns | On, On, Yours | RUN |
| His Laser, He Shares, Tandems, Between Fights, His Dive Slows Time | On | RUN |
| His Hook, His Grenades, His Shield, His Fists, His Blade, His Whip | On | RUN |
| Captured Moves, His Weight, His Footsteps | On | RUN |
| Hand Orders, Command Items | On | RUN |
| Fist Bump, Trust, Controller Pulse | On | CODED |
| His Hook Kick, His Saw Throw, His Uppercut, His Blade Bats Shots, His Shield Bash | On | CODED |
| His Attachments, His Health Bar | On | CODED |
| His Guns Level, His Level Over Him | On | CODED |
| His Levels Count For You | Off | CODED |
| Test and Debug > Console Log | Off | RUN |

**His Kills Are Yours.** On: his hits count as yours for score and gold, and monsters he hurts come for you. Off: they
are his, and monsters turn on him.

<p align="center"><img src="../design/readme_art/mods/companion_divider.png" alt=""></p>

# The deep dive

<p align="center"><img src="../design/readme_art/mods/companion_divider.png" alt=""></p>

<a name="every-feature-and-its-state"></a><img src="../design/readme_art/heads/companion/every-feature-and-its-state.gif" alt="Every feature and its state">

The work order is `notes/WORK_ORDER.md`; what each coded branch needs shown is in `notes/TO_TEST.md`.

| Area | RUN on the rig, on `main` | CODED, compiles, never run, on `companion-check-2` | Not started |
|---|---|---|---|
| Guns and inventory | Any gun from the pack's table, firing by its numbers, inventory, gun choice, reload by hand | Attachments; levelling in Gun Bonsai VR; his own level and LEVEL UP! over him; the health bar | His Gun Bonsai status screen; respec; ammo shown on his gun |
| Fighter | Fight movement, reaction time, tandems, rifle butt, slow-motion dive | He finishes a monster you launched; butt and fist first; no downward saber cut | Personalities |
| Partner | Laser, That One, sharing ammo and a stimpack, the crawl when down | Controller pulse | Barks (they need series sounds) |
| Between fights | Wave, look about | Trust, the photo pose, the fist bump | Break room routines and its games; a salute, sitting, checking his gun (no clips yet) |
| Series toys | Hook after you, shield, grenades, blade, fists and boot, whip | Hook kick, saw throw, bat a shot back, shield bash, uppercut and Air Combo | A Gadgets tool of his |
| Orders | Use, hand orders, six order items, the Wheel's ITEMS ring | The Wheel's data sheet: his ring and the gadget ring | A hand on his shoulder |
| Moves | Captured throw, punch, kick, two cuts, whip crack, wave | Captured flex, offer, uppercut, shove | A high five |

Nineteen feature branches are merged into `companion-check-2`. Four of them change other mods (below).

<p align="center"><img src="../design/readme_art/mods/companion_divider.png" alt=""></p>

<a name="his-rules-exactly"></a><img src="../design/readme_art/heads/companion/his-rules-exactly.gif" alt="His rules, exactly" height="44">

1. **He never wakes a monster.** He picks among what is already awake: what you hurt, what comes at you, the nearest.
2. **Never through you, never a friend.** His line of fire is checked against you every shot; with you in it he holds
   and sidesteps. A rocket is held while its blast would reach you or him.
3. **Your kills stay yours.** A monster you hurt in the last five seconds, and any boss, is left on one point of health.
   On `companion-check-2` this cap is lifted for a monster you launched into the air: he finishes that one.
4. **A hit on a monster you cannot see does nothing**, unless it is coming at you.
5. **Not your fight for you.** While you have hurt nothing for five seconds his time between shots is 2.5 times as long.

Only a hostile monster's damage counts against him. He takes none from you, from a friend or from the world.

<p align="center"><img src="../design/readme_art/mods/companion_divider.png" alt=""></p>

<a name="gun-levelling-in-detail"></a><img src="../design/readme_art/heads/companion/gun-levelling-in-detail.gif" alt="Gun levelling in detail">

CODED, on `companion-check-2`. It changes RSQ Gun Bonsai VR's core. The plan, every file read and what is still thin:
`notes/LEVELLING_PLAN.md`.

- **A record a gun, in your Gun Bonsai.** Each gun of his has its own record beside your two hands' records: the same
  XP for the same damage, the same price of a level, the same cards.
- **The prices are Gun Bonsai VR's own:** 1 XP a point of damage; level N costs 4,000 + 2,000 x (N - 1), scaled to the
  map set; four cards to choose from.
- **You choose his cards.** A level of his waits for you ("The marine's Shotgun") and the info key opens his cards
  after your own hands'.
- **He earns his own XP with His Kills Are Yours on or off.**
- **His own level:** one for every 3 levels his guns gain, the step Gun Bonsai uses for you. With RSQ Visual Rewards,
  "LV n" stands over him and LEVEL UP! shows when a gun of his or he gains one.
- **His Levels Count For You** (off): each of his gun levels also counts toward your own player level.
- **Any weapon pack.** The record needs a weapon object; his is parked where the engine never runs it and no mod
  finds it, so nothing of a pack's weapon code runs on it.

| Upgrade | On his gun | Why |
|---|---|---|
| Weapon Damage, HE Shots, Explosive Death, Submunitions, Aggressive Defence | yes | They act on the hit |
| Fire, poison, acid, lightning and their masteries, Elemental Synthesis | yes | They act on the hit |
| Bouncy, High Velocity, Piercing, Homing, Fragmentation, Decoy Flares | yes | Gun Bonsai changes his missile as it does yours; Decoy Flares draws off what hunts him |
| Rapid Fire | yes | He reads the level and fires 1 + level/2 times as fast |
| Beam | no | It fires a rail from you, along your aim |
| Cleave, Sweep, Shield, Swiftness, Dark Harvest | no | Melee weapons only, and each measures from or rewards you |

**Thin, known:** a blast one of his upgrades sets off (HE Shots, fragments, a chain) is spawned in your name, and its
XP goes to the gun in your hand. The hit itself and burn, poison, acid and shock over time pay his gun.

<p align="center"><img src="../design/readme_art/mods/companion_divider.png" alt=""></p>

<a name="weapon-packs"></a><img src="../design/readme_art/heads/companion/weapon-packs.gif" alt="Weapon packs" height="44">

He must work with whatever weapon pack you load. He depends on no pack's classes: he reads a table, the lump
`RSQCOGUN`, from every pack that has one. Forge2 writes it (its `docs/COMPANION_GUNS.md`). A gun's row gives its pieces
and how they move (slide, hinge, spin, magazine, flash), where his wrists go, how he holds it (shoulder, pistol, low),
its shot (pellets, spread, damage, rate, magazine, reload), its mounts and what each attachment gives.

A new pack needs that lump and nothing from this mod. Without any, he carries Doom's shotgun.

<p align="center"><img src="../design/readme_art/mods/companion_divider.png" alt=""></p>

<a name="how-he-is-built"></a><img src="../design/readme_art/heads/companion/how-he-is-built.gif" alt="How he is built" height="44">

- **Body:** RSQ Avatar's fifteen rigid MD3 pieces and its two-bone limb solver, copied into this pack under his own
  prefix (`tools/wear_avatar.py`), posed in `zscript/rsqco/body.zs`. No drawn frames.
- **Moves:** a table of captured moves, the lump `RQCMOVES`, built from Carnegie Mellon's motion capture by
  `tools/mocap/bvh2moves.py`. Walk, run, sidestep, back off, roll, throw, punch, kick, cuts, whip crack, wave.
- **Outfits:** his own armour painted again part by part: 30 of them.
- **One file a feature:** each is an `extend class RSQCO_Marine` file in `zscript/rsqco/`, with its own switch.
- **Every tic:** he reads your trail, picks a target by his rules, moves, then the features take their turn in a fixed
  order (dodge, fight, pose, idle, bump, grenade, bash, share, uppercut, blade, fists, whip, saw).
- **The series by name:** he asks each mod's service by name (`RSQCO_Series.Ask`), so nothing links and any mod may be
  absent.
- **Engine:** QuestZDoom 17.3 (engine 4.14.3, ZScript 4.14.2), 35 tics a second. Facts taken from the engine's source
  are cited by file and line in the code and the notes.

<p align="center"><img src="../design/readme_art/mods/companion_divider.png" alt=""></p>

<a name="changes-in-other-mods"></a><img src="../design/readme_art/heads/companion/changes-in-other-mods.gif" alt="Changes in other mods">

Any mod can ask him where he is and how he is: `RSQCO_Service` (`zscript/rsqco/series.zs`).

On `main`, no other mod was changed for him. On `companion-check-2`, four were, each by the owner's word:

| Mod | What was added | For |
|---|---|---|
| RSQ Melee | One request, `launch.mark`: a monster he launched counts as launched by you | The Air Combo |
| RSQ Gun Bonsai VR | "A friend's gun": records, claims, level-ups and the requests `friend.claim`, `friend.shot`, `friend.level`, `friend.xp.permille`, `friend.upgrade`, `friend.own` | His guns level |
| RSQ Visual Rewards | One request, `bar`: its health bar for an actor that is no monster | His health bar |
| RSQ Wheel | A trigger on the data sheet turns the ring to one kind of item | His ring and the gadget ring |

<p align="center"><img src="../design/readme_art/mods/companion_divider.png" alt=""></p>

<a name="tested-and-not-tested"></a><img src="../design/readme_art/heads/companion/tested-and-not-tested.gif" alt="Tested and not tested">

**Tested, on the Linux test rig (the Quest's half of the engine), 2026-12-23, eight launches, no script error in the
last:**

- The pack alone: wave, wait, That One, the crawl, the captured moves.
- With the real weapon pack and eight series mods, seventeen staged scenes: fight movement, reaction, whip, jab and
  boot, blade, grenade, shield, the stimpack and ammo thrown.
- Unstaged, the built pack with the real weapon pack and nine mods on MAP07, MAP02 and the break room: 19 shotgun
  shots, 3 kills, 14 dives, 4 shots turned on MAP07; 15 shots, 6 kills on MAP02; no shot in the break room.
- Earlier: following on 24 maps, doors, keys, lifts, teleporters, ledges, the catch-up out of view, DOWN and both
  ways up, the hand orders with the rig's controllers.

<p align="center"><img src="renders/captured_run.png" alt="Twenty-four frames from the rig, side on: he stands ready, breaks into a run leaning forward with the shotgun in both hands, and stops" width="760"></p>

**Never tested:**

- Anything in a headset, and anything heard. The rig is deaf and has no eyes but still frames.
- The PC OpenVR path (the rig is the Quest's path; they differ in how the hands reach script).
- Everything marked CODED. It compiles; none of it has run, and four mods' changes ride on it.
- The order items taken from the Wheel's ring by hand; the That One mark in a picture.
- Unstaged tandems, hook, fists and blade; a long session.

<p align="center"><img src="../design/readme_art/mods/companion_divider.png" alt=""></p>

<a name="not-done"></a><img src="../design/readme_art/heads/companion/not-done.gif" alt="Not done" height="44">

Work stopped here on 2026-12-24 04:25, on the owner's word. This is everything that is not done. The same list with
file names is in `notes/WORK_ORDER.md` ("THE REST" and the rows above it).

**Coded but never run:** everything marked CODED on this page. Nineteen feature branches and four other mods'
changes compile together on `companion-check-2` (2026-12-24, four launches, three compile errors fixed). No feature
of them has run.

**Started and stopped:**

| What | Where it stands |
|---|---|
| The Wheel's data sheet says what a trigger on it does | Not written. The trigger works (CODED); nothing on the sheet tells you |
| He hands you a grenade | Not written. He throws you ammo and a stimpack |
| He calls a target (a monster coming at you that you cannot see), with a controller pulse | Not written. The pulse fires only when he goes down |
| A hand on his shoulder holds him back; a high five | Not written. Only the fist bump is coded. The motion capture's high fives are walk-ins |
| Idle: he checks his gun, salutes, sits | Not written. The motion capture has no clip for a salute or a gun check; its sits are onto stools |
| A Gadgets tool of his (a spring mine, a decoy) | Read, not written. RSQ Gadgets places tools for a player only: it needs one request added |
| A headlock of his own | Skipped on the owner's word; RSQ Melee's headlock is a player's hand |
| Distance Grab | Nothing for him: its grab is a player's palm |

**Levelling, not done:**

- His Gun Bonsai status screen. The screen is built around your two hands; his guns go in as a third source.
- Respec of his guns in the break room.
- Ammo shown on his gun, facing you.
- Beam and the five melee upgrades on his guns (each expects a player).
- A blast one of his upgrades sets off pays the gun in your hand, not his.
- An RSQ FX Lab effect on him at a level-up. Neither FX Lab pack can be asked for an effect today.

**Never started:** barks (they need series sounds); break room routines and its games; personalities; a squad; a
director; his helmet camera on your wrist; multiplayer. He does not lead: he follows and takes orders.

**Art and sound:** the four order pictures and three sounds this lane once made are replaced by the series' own
(CODED, branch `companion-series-art`). The series has no boot-on-floor sound: his boots are RSQ Melee's thud, pitched
up, and nobody has heard them.

**Never checked:** a headset; sound; the PC OpenVR path; the break room's no-shooting rule; his orders taken from the
Wheel's ring by hand.

<p align="center"><img src="../design/readme_art/mods/companion_divider.png" alt=""></p>

<a name="planned"></a><img src="../design/readme_art/heads/companion/planned.gif" alt="Planned" height="44">

After the first test of what is coded (the owner's order):

- **With you or against you:** a 1 v 1 duel on your word, with real damage both ways and a switch; being hunted through
  a map; working against you for a map; teaming up and breaking up, decided by trust.
- **The break room:** his routines there and how he plays each game (`notes/ARCADE_GAMES.md`), pool included.
- **Everything under Not done**, in the order the owner gives.
- **Later:** personalities, barks, a squad, a director.

<p align="center"><img src="../design/readme_art/mods/companion_divider.png" alt=""></p>

<a name="files-building-notes"></a><img src="../design/readme_art/heads/companion/files-building-notes.gif" alt="Files, building, notes" height="44">

- Build: `python3 tools/build_all.py Companion` from the repository's root writes `pk3/RSQ_Companion.pk3`.
- After a menu change: `python3 tools/rsmenu/menutool.py tips Companion`, then `check Companion`.
- `python3 Companion/tools/nameclash.py` finds two members of one name before the engine does.
- `HANDOFF.md`: the one page of where things stand. `notes/WORK_ORDER.md`: the list. `notes/TO_TEST.md`: what each
  branch must show. `notes/LEVELLING_PLAN.md`, `notes/SERIES.md`, `notes/ARCADE_GAMES.md`: the long reads.
- **Art:** nothing is invented. His body is RSQ Avatar's, his tools are each mod's own. On `main` four order pictures
  and three sounds made by this lane early on are still in the pack; on `companion-check-2` they are the series' own.

<p align="center"><img src="../design/readme_art/mods/companion_divider.png" alt=""></p>

<a name="credits"></a><img src="../design/readme_art/heads/companion/credits.gif" alt="Credits" height="44">

[CREDITS.txt](CREDITS.txt). Motion capture: the Carnegie Mellon University Graphics Lab Motion Capture Database.
Moves: ZMovement (Ivory Duke). The body: RSQ Avatar.
