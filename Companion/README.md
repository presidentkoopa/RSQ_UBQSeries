<p align="center"><img src="../design/readme_art/mods/companion_title.gif" alt="RSQ Companion"></p>

# RSQ Companion

**Rip Van Tear is the co-op partner Doom never gave you.** A second marine who goes through the whole game at your side, with a brain, a body and a temper of his own.
We think he is the best Doom companion ever made. Here is why.

**He fights like a partner**

- **He weighs every fight.** Easy one, he leaves you the kills. Bad one, he holds nothing back.
- **He never shoots through you.** He stays out of your line of fire and off the middle of your view.
- **He covers you while you reload,** and takes the half of the room you don't.
- **He warns you** about what is coming from behind: his laser, an arrow, and two knocks in the controller on that side.
- **He shares.** A stimpack when you are hurt, ammo when your gun is nearly dry.
- **He holds a monster in a headlock** and turns it to you for the shot.
- **He calls the retreat** when it is lost, and covers you on the way out.

**He is somebody**

- **He moves like a man:** motion capture of real people, with weight in every start, stop and landing.
- **You order him with your own hands.** A fist up: stay. Pull it to your chest: come. Point: go there. Fist bumps and high fives too.
- **He never dies. He goes DOWN,** and you go and get him.
- **He remembers how you treat him.** Leave him lying and he trusts you less. Use his trust up and he turns on you.
- **He learns how you play:** how far off you fight, which way you step, what hurts you most.
- **He knows when you are lost,** and goes to look at the door you missed, or the wall of a secret.
- **Five characters, 30 outfits.** Himself, rookie, veteran, maniac or guardian.

**He can be the enemy**

- **1 v 1:** a duel with him, any time you like.
- **Hunt Me:** he stalks you through the map by sight and sound. He does not know where you are, so hide.

**He can be a squad**

- **Up to three marines.** They go around the side, move while the others shoot, take both sides of a door and pick each other up.

**Only in this series**

- **A lightsaber duel,** blade against blade, with [RSQ Saber](../QuestSaber/README.md). He reads your swings and learns the ones you repeat.
- **His guns level up,** and you pick his upgrade cards, with [Gun Bonsai VR](../GunBonsaiOffhandVR/README.md).
- **He uses the series' toys:** grappling hook, shield and saw, grenades, saber, whip, spring mines and holo decoys.
- **He gets you up when you go DOWN,** and dives from a rocket in slow motion, with [RSQ SlowMo](../SlowMo/README.md).
- **What he sees, live on your wrist.** Look at the back of your hand as at a watch.
- **He has a life between maps.** In the [arcade's](../ArcadeSystems/README.md) lounge he dances, drinks at the bar, pets the animals and flexes in the mirror. Tell him to sit a map out and you may find him passed out on the couch.

**[Download RSQ_Companion.pk3](https://github.com/presidentkoopa/RSQ_UBQSeries/raw/main/pk3/RSQ_Companion.pk3)**. It needs no other mod. Single player.

**Update these with it, if you use them.** Each was changed for him: [RSQ SlowMo](https://github.com/presidentkoopa/RSQ_UBQSeries/raw/main/pk3/RSQ_SlowMo.pk3),
[RSQ Gun Bonsai VR](https://github.com/presidentkoopa/RSQ_UBQSeries/raw/main/pk3/RSQ_GunBonsaiVR.pk3),
[RSQ Visual Rewards](https://github.com/presidentkoopa/RSQ_UBQSeries/raw/main/pk3/RSQ_VisualRewards.pk3),
[RSQ Wheel](https://github.com/presidentkoopa/RSQ_UBQSeries/raw/main/pk3/RSQ_Wheel.pk3),
[RSQ Gadgets](https://github.com/presidentkoopa/RSQ_UBQSeries/raw/main/pk3/RSQ_Gadgets.pk3),
[RSQ Melee](https://github.com/presidentkoopa/RSQ_UBQSeries/raw/main/pk3/RSQ_Melee.pk3),
[RSQ Saber](https://github.com/presidentkoopa/RSQ_UBQSeries/raw/main/pk3/RSQ_Saber.pk3),
[RSQ Score](https://github.com/presidentkoopa/RSQ_UBQSeries/raw/main/pk3/RSQ_Score.pk3),
[RSQ Controls](https://github.com/presidentkoopa/RSQ_UBQSeries/raw/main/pk3/RSQ_Controls.pk3).

For stock QuestZDoom 17.3, played in the headset. How to use all of it is right below, and in the game under **F1**.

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

**In the game, press F1.** With RSQ Controls he has a tab of his own there, RIP. Pick what you want to do on the left and the right side tells you how. Without RSQ Controls, F1 opens the same
list as a page of his own. It is also under Help in his options.

<p align="center"><img src="../design/readme_art/mods/companion_divider.png" alt=""></p>

<a name="what-he-is"></a><img src="../design/readme_art/heads/companion/what-he-is.gif" alt="What he is" height="44">

The co-op player you never had. He is the marine you are not: with RSQ Avatar loaded he wears whichever body you do not
(Doomguy without it), in one of 30 outfits.

- **He follows you across any map** by the way you walked. Only when that fails does he appear beside you, behind you
  where there is room and with no flash, so he is simply there when you turn.
- **Doors, lifts, teleporters:** he opens a door that shut behind you, rides a lift after you and walks through a
  teleporter after you. He opens a locked door only when you hold the key. He never throws a switch, never opens a
  one-time door, never sets off a trap.
- **He moves like a man.** Standing, walking, running, sidestepping and backing off are motion capture, fitted to his
  body every tic. He has weight: he leans into a start, brakes, sinks at the knees when he lands, and a hit knocks him.
  He climbs a ledge up to 1.2 times his height, jumps where your trail left the floor and dives out of the way of a
  missile.
- **He is never in your way.** You walk through him and your shots pass through him. Nothing of yours hurts him.
- **He never dies.** He goes DOWN, and you pick him up.

<p align="center"><img src="../design/readme_art/mods/companion_divider.png" alt=""></p>

<a name="what-you-need"></a><img src="../design/readme_art/heads/companion/what-you-need.gif" alt="What you need" height="44">

- **QuestZDoom 17.3**, stock. The pack is script only.
- **The pack alone** gives you a marine with Doom's shotgun.
- **A weapon pack that offers him its guns** (today: Vanilla Doom VR 0.99.10, eight guns) gives him one of every gun
  you carry. See [Weapon packs](#weapon-packs).
- **The rest of the series is optional.** He finds each mod by name and uses it when it is there:
  Grapple, ShieldSaw, Grenade, Saber, Whip, Melee, SlowMo, Wheel, Gadgets, Gun Bonsai VR, Visual Rewards.

<p align="center"><img src="../design/readme_art/mods/companion_divider.png" alt=""></p>

<a name="giving-him-orders"></a><img src="../design/readme_art/heads/companion/giving-him-orders.gif" alt="Giving him orders" height="44">

| How | What it does |
|---|---|
| **Use on him** | He stays, a hand up. Use again and he nods and comes along. When he is down, Use picks him up |
| **Use on him twice**, quickly | His guns and levels, with RSQ Gun Bonsai VR |
| **By hand**, empty hand, grip shut | A fist up over your eyes: stay. Draw the hand in to your chest: come along. An arm held out at a place: go there, if he can see a way; if not he shakes his head |
| **A hand on his shoulder**, shut | He waits as long as you hold it |
| **Order items** you carry | Stay Here, Come Along, Go Where I Point, That One (the monster you point at is his, first and to the finish), Use This (he carries the gun you hold from then on), Hold Fire / Fire At Will, 1 v 1, Hunt Me, Against Me, and Frag Out with RSQ Grenade. On the inventory bar, or bound to a key |
| **RSQ Wheel** | His own wheel: ten tall cards, him acting out each order. Point at the sheet in the middle and pull the main hand's trigger to go from the weapons to it; the off hand's trigger goes back a wheel. RSQ Wheel > Button Opens can make it the first |
| **Both fists up** | He strikes a pose for a photo. |
| **1 v 1** | An order that starts a duel with him; again, and it is called off |

<p align="center"><img src="../design/readme_art/mods/companion_divider.png" alt=""></p>

<a name="how-he-fights"></a><img src="../design/readme_art/heads/companion/how-he-fights.gif" alt="How he fights" height="44">

- **Your target first:** what you just hurt, then what is coming at you, then the nearest thing that is awake. He never
  wakes a monster.
- **Never through you:** he holds his fire while you stand in his line and steps aside until it is clear.
- **Your kills stay yours:** he leaves a monster you hurt in the last five seconds, and any boss, on one point of
  health. One you threw into the air he finishes.
- **Not your fight for you:** while you have hurt nothing for five seconds he fires at well under half his rate.
- **He moves in a fight:** holds a distance, strafes, changes direction, backs off. He needs a moment to react and his
  head turns at a human rate.
- **A laser** from his gun to what he is about to shoot, in his own colour.
- **He calls a target** that comes for you from behind: his laser, an arrow at the edge of your view, and two knocks in the
  controller on that side.
- **Up close:** a monster that reaches him gets his gun's butt, his left fist, and every third blow his boot, which
  throws it back to where his gun can work. The third blow may be a roundhouse or a side kick, some are a run of three, and he kicks what
  is close behind him. A claw he sees coming he blocks with his free arm, now and then.
- **He shares:** when you are badly hurt he throws you a stimpack (two a map); when the gun in your hands is nearly dry
  he throws you its ammo from his own; with RSQ Grenade he throws you a grenade.

**He thinks for himself.** He weighs how bad the fight is and which monsters are yours. In an easy fight he leaves you the kills; in a hard one he
holds nothing back. He stands beside you, out of your line of fire and off the middle of your view, and moves over when your gun comes round to him. While
you reload he comes close and covers you. At a door he goes in after you and takes the half of the room you do not. The switch is Thinks For Himself.

**You can read him.** His head turns to what he notices before his gun does. After a hard fight he looks you over. When a boss that was yours falls he turns to you.
When a fight is being lost he may call a retreat: two knocks, a hand up, his laser on the way out. Go, and he covers you; stay, and he stays with you.

**1 v 1.** Take the order and he walks off for three seconds, then fights you with his guns as he fights a monster.
Real damage both ways, with a switch in the options. Lose and you go DOWN, and he gets you up. Win and he goes DOWN, and you
pick him up. A monster that hurts either of you ends it, and he is your partner again.

**Who he is.** His Character makes him another man: himself, a rookie (slow, careful, his aim wanders), a veteran (quick and steady), a maniac (goes right in and never
backs off) or a guardian (stays by you and takes what is on you). Whoever he is, he learns how you play: how far off you fight, which way you step, what hurts you most.

**A squad.** Squad Size puts one or two more marines beside him, each in armor of another color. They fight, follow, dodge and go DOWN as he does. Orders to wait and to come go to
all of them; everything else is between you and Rip.

**They fight as a team.** One goes around the side of the monsters while the others keep them busy; with three, one goes around each side. They move one at a time while the rest shoot, reload one at a time, and all shoot the same big monster. In a retreat they take turns running past you and covering you. Stand still in front of a shut door and they take both sides of it, with a nod when they are ready. When one goes DOWN, another gets him up. Go around the monsters yourself and they hold the front for you. Rip alone does what one man can of this, with you as the other. Squad Tactics, in Test and Debug, turns it off.

**His headlock.** Now and then he takes a light monster round the neck, turns it to you and holds it still for your shot.

**Highs and lows.** At the height of a fight he is quicker and takes more, and sometimes the biggest monster for himself. When it is over he throws you a stimpack sooner.

**A duel of sabers.** With an RSQ Saber in your hand the 1 v 1 is with sabers. He puts his gun away, waits out of reach, steps in and
draws his blade back so you can see which way it will come. Hold your blade in its way and it stops there. Swing yours into it and his arm
is thrown wide, open for about a second. He puts his blade across your swings when he reads them right, and learns one you repeat. Now and
then the blades stay together: push him off, or draw yours away. With real damage off, the first to three touches wins.

**Hunt Me, Against Me.** Two orders. Hunt Me: he is gone, and comes down the way you came. Against Me: the same, round after round, until you
call it off or leave the map. He does not know where you are: he has a rough hint of where you were some seconds ago, his eyes and his ears. Stay quiet,
stay low, break his line of sight, and he loses you and has to search. If his trust in you is used up he turns against you by himself; beat him and give him your hand to win him back.

**His helmet lamp.** On the left of his helmet, on in dark rooms and while your own RSQ FnF flashlight is on. It shines where he looks, dims when he looks at
you, and flickers when he is DOWN so you can find him. Lamp Light picks how it lights a room: Automatic, Glow Only, or a Dynamic Light. Automatic lights
walls and monsters with no dynamic light when `RSQ_GlowInTheDark_FIELD_EXPERIMENTAL.pk3` is loaded, and is the glow alone without it.

<p align="center"><img src="../design/readme_art/mods/companion_divider.png" alt=""></p>

<a name="when-he-goes-down"></a><img src="../design/readme_art/heads/companion/when-he-goes-down.gif" alt="When he goes down" height="44">

Only a monster hurts him. A hit that would kill him puts him down on one knee, and he drags himself toward you with a
hand up. **Kill the monster that did it, or reach him and press Use**, and he is up at once at full health. You have 20
seconds, then 14, then 8 as he goes down again on the same map. If nobody comes he is out for 20 seconds more and gets
up by himself at a quarter of his health.

In the headset both controllers knock three times when he goes down, so you know it with your back to him. With RSQ Gadgets
he drops a holo decoy as he falls, if you carry that kind.

**When YOU go down, with RSQ SlowMo.** He drops what he is doing and comes to you. While he is on you DEATH IN stands
still, the bar fills at twice the speed it drains, and he takes half damage. When it is full you are up. If he goes DOWN too, the
clock runs again, he shoots from his knee, and one of you must kill his target or you lose a Score life or die.

<p align="center"><img src="../design/readme_art/mods/companion_divider.png" alt=""></p>

<a name="his-guns"></a><img src="../design/readme_art/heads/companion/his-guns.gif" alt="His guns" height="44">

- **One of each gun you carry**, with a weapon pack that offers them. When you pick up a gun he has one too; your ammo
  pickups give him his share. He takes nothing off the floor.
- **What is left in his gun** stands over it in small figures, green to red.
- **Hold a gun out to him** (RSQ Distance Grab): he has the same one from then on, and yours stays yours.
- **He picks the gun for the job** by distance, by what it is and by what he has rounds for.
- **He fires by the gun's own numbers** (pellets, spread, damage, rate, magazine) and **reloads by hand**: the
  magazine out, a hand to his belt, a fresh one in; shells into a shotgun one at a time.
- **Attachments:** every attachment you carry is on his gun too, where it fits, and counts in his shots.
- **His guns level**, with RSQ Gun Bonsai VR: each gun of his earns XP for what he hits and levels as yours do. You
  pick its upgrade cards. He has a level of his own, shown over him. Use on him twice opens his screen: his guns,
  their levels and upgrades, each of which you can switch off. See [Gun levelling in detail](#gun-levelling-in-detail).
- **A health bar** over him, with RSQ Visual Rewards: the bar its monsters have.

<p align="center"><img src="../design/readme_art/mods/companion_divider.png" alt=""></p>

<a name="with-the-series-toys"></a><img src="../design/readme_art/heads/companion/with-the-series-toys.gif" alt="With the series' toys" height="44">

| Mod | What he does with it |
|---|---|
| RSQ Grapple | When your hook takes you where he cannot walk, he throws a claw of his own and comes along its chain |
| | Now and then he hooks the monster he is fighting, is pulled to it and kicks it |
| RSQ ShieldSaw | A monster's shot he could not dodge is turned back off the shield on his arm |
| | He throws the disc; it cuts, sticks or glances and comes back to his hand. Every third blow up close is a shove with the shield |
| RSQ Grenade | He carries its grenades and throws them at a crowd, or where you point with Frag Out. Never where the blast reaches you. He dives clear of yours |
| RSQ Saber | While your own saber is out, a monster that reaches him is cut with a saber in his left hand |
| | A shot coming at him that is not a rocket is batted back at whoever fired it |
| | In a 1 v 1, with a saber in your hand, he fights you with his own |
| RSQ Whip | A monster a few steps off gets the chain cracked at it: it staggers and is pushed back |
| RSQ Melee | A monster you uppercut or kick into the air he shoots while it is up there; one you hold in a headlock he leaves alone |
| | He knocks a light monster into the air and leaves it for you, and that launch counts for your Air Combo |
| RSQ SlowMo | In your slow motion he moves at full speed. When he dives from a rocket and you can see him, time slows for a second and a half |
| RSQ Gadgets | He sets a spring mine when two or more come at him on foot, and drops a holo decoy as he goes down: kinds you carry |

<p align="center"><img src="../design/readme_art/mods/companion_divider.png" alt=""></p>

<a name="between-fights"></a><img src="../design/readme_art/heads/companion/between-fights.gif" alt="Between fights" height="44">

- He waves when a map begins and when he sees you again after a while. When you both stand a while he looks about,
  checks his wrist, or checks his gun.
- **A fist bump:** hold a fist out at him from near by and he holds his own out. Put yours on it.
- **Trust**, never shown: a hand up when he is down, the kill he is owed and fist bumps make him bolder, further from
  you and nearer the monsters. Left down, he keeps close.
- **A high five:** after a hard fight he comes over with his hand up. Touch it, or press Use on a flat screen. When a map is clear he salutes. When you both stand a long
  while he sits down on the floor.
- **You are lost:** when nothing has happened for a while he goes to a door you have not opened and looks at it, then at you. Now and then it is the wall of a secret.
- **His camera:** look at the back of your free wrist, as at a watch, and a small screen shows what he sees. On a flat screen it comes up in a corner while he
  fights out of your sight.

**In the lounge**, with RSQ Arcade Systems. After half a minute in the Break Room he goes off by himself: he dances at the jukebox, drinks at the bar, leans over the pool
table, works out, flexes at the bathroom mirror, strokes a pet, stares into the lava lamp, sits down on a couch, or comes over to you. What he likes depends on who he is.
Press Use on him and he comes along. **Tell him to wait there and he sits the next map out.** Come back and he is on a couch, sometimes out cold.

<p align="center"><img src="../design/readme_art/mods/companion_divider.png" alt=""></p>

<a name="options"></a><img src="../design/readme_art/heads/companion/options.gif" alt="Options" height="44">

Options > Radiant Silvergun Options > RSQ Companion. Every row has a tip in the menu.

**The front page**

| Section | Rows | Default |
|---|---|---|
| | Companion, Body, Outfit, His Character, Squad Size | On, The Other One, His Own, Himself, Rip |
| Fighting | He Fights, Thinks For Himself, His Guns, Every Toy | On, On, You Give Him, Off |
| Together | He Revives You, Can Turn On You | On |
| Look | His Laser, Helmet Lamp, His Camera | On, In The Dark, On |
| | Guns And Levels | opens his screen |
| | Go To Rip's Rooms | takes you to his seven rooms in RSQ Controls' Tutorial |
| | Help | opens how to use him |

**Test and Debug** holds everything else, 90 rows and more: a switch for each toy and move, and his numbers. Among them: how near he follows, his fighting range, reaction time and
gun damage, his share of the kills, stimpacks and grenades a map, the seconds between his throws, the clock when he is DOWN, his aim at you, the head start in a hunt,
and the lamp's brightness, reach, width, size and place on his helmet. Each number starts where it was before it had a row.

**Kills Are Yours.** On: his hits count as yours for score and gold, and monsters he hurts come for you. Off: they
are his, and monsters turn on him.

<p align="center"><img src="../design/readme_art/mods/companion_divider.png" alt=""></p>

# The deep dive

<p align="center"><img src="../design/readme_art/mods/companion_divider.png" alt=""></p>

<a name="every-feature-and-its-state"></a><img src="../design/readme_art/heads/companion/every-feature-and-its-state.gif" alt="Every feature and its state">

The work order is `notes/WORK_ORDER.md`; every launch and its result is in `notes/TO_TEST.md`.

| Area | In the download, run on the rig | Not started |
|---|---|---|
| Guns and inventory | Any gun from the pack's table, firing by its numbers, inventory, gun choice, reload by hand, attachments, three guns at a time, levelling in Gun Bonsai VR, his own level, his screen, the health bar, his rounds on his gun, a gun held out to him | Resetting his upgrades |
| Fighter | Fight movement, reaction time, tandems, butt, fist and boot, round and side kicks, runs of blows, slow-motion dive, 1 v 1, Hunt Me, Against Me, breaking up and making up, five characters, learning, highs and lows, a squad of up to three |  |
| Partner | Laser, That One, calling a target, sharing ammo, stimpacks and grenades, the crawl when down, controller pulse, he gets you up when you go DOWN, where he stands, covering a reload, the retreat, his helmet lamp, his camera on your wrist, a door not opened and a secret's wall | Barks (they need series sounds) |
| Between fights | Wave, look about, gun check, trust, the photo pose, the fist bump, the high five, the salute, sitting, his life in the lounge, sitting a map out | The break room's games |
| Series toys | Hook after you, hook kick, shield, bash, saw throw, grenades, blade, bat a shot back, whip, uppercut and Air Combo, spring mine, holo decoy, a headlock of his own |  |
| Orders | Use, hand orders, a hand on his shoulder, the order items, his ring on the Wheel, Use This |  |
| Moves | Captured throw, punch, kick, two cuts, whip crack, wave, flex, offer, uppercut, shove, high five, sitting, lying, a yawn, a drink, two dances and more |  |

<p align="center"><img src="../design/readme_art/mods/companion_divider.png" alt=""></p>

<a name="his-rules-exactly"></a><img src="../design/readme_art/heads/companion/his-rules-exactly.gif" alt="His rules, exactly" height="44">

1. **He never wakes a monster.** He picks among what is already awake: what you hurt, what comes at you, the nearest.
2. **Never through you, never a friend.** His line of fire is checked against you every shot; with you in it he holds
   and sidesteps. A rocket is held while its blast would reach you or him.
3. **Your kills stay yours.** A monster you hurt in the last five seconds, and any boss, is left on one point of health.
   Not so for one you gave him with That One, nor one you threw into the air: those he finishes.
4. **A hit on a monster you cannot see does nothing**, unless it is coming at you.
5. **Not your fight for you.** While you have hurt nothing for five seconds his time between shots is 2.5 times as long.

Only a hostile monster's damage counts against him. He takes none from you, from a friend or from the world.

In a 1 v 1 rule 2 is off and your shots hurt him, and nothing else changes. When you are both DOWN he may finish his
target and yours, and he fires over you.

<p align="center"><img src="../design/readme_art/mods/companion_divider.png" alt=""></p>

<a name="gun-levelling-in-detail"></a><img src="../design/readme_art/heads/companion/gun-levelling-in-detail.gif" alt="Gun levelling in detail">

It changes RSQ Gun Bonsai VR's core. The plan, every file read and what is still thin:
`notes/LEVELLING_PLAN.md`.

- **A record a gun, in your Gun Bonsai.** Each gun of his has its own record beside your two hands' records: the same
  XP for the same damage, the same price of a level, the same cards.
- **The prices are Gun Bonsai VR's own:** 1 XP a point of damage; level N costs 4,000 + 2,000 x (N - 1), scaled to the
  map set; four cards to choose from.
- **You choose his cards.** A level of his waits for you, under his name, and the info key opens his cards after your own
  hands'. His screen (Use on him twice) opens them too, and switches an upgrade of his off or on.
- **He earns his own XP with Kills Are Yours on or off.**
- **His own level:** one for every 3 levels his guns gain, the step Gun Bonsai uses for you. With RSQ Visual Rewards,
  "LV n" stands over him and LEVEL UP! shows when a gun of his or he gains one.
- **Levels Count For You** (off): each of his gun levels also counts toward your own player level.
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

**What his upgrades set off pays his gun too:** blasts, fragments, chains, fire and acid, his grenades and his thrown saw. In
the last check not one hit of his paid a gun of yours.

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

These were changed for him, each by the owner's word:

| Mod | What was added | For |
|---|---|---|
| RSQ Melee | One request, `launch.mark`: a monster he launched counts as launched by you | The Air Combo |
| RSQ Gun Bonsai VR | "A friend's gun": records, claims, level-ups and the requests `friend.claim`, `friend.shot`, `friend.level`, `friend.xp.permille`, `friend.upgrade`, `friend.own`, `friend.screen` and more; his screen | His guns level |
| RSQ Visual Rewards | One request, `bar`: its health bar for an actor that is no monster | His health bar |
| RSQ Wheel | A trigger on the data sheet turns the ring to one kind of item, and the sheet says so | His ring and the gadget ring |
| RSQ Saber | `blade.*`: where your blade is and how it moves; `blade.meets`: its own sparks, sound and buzz when his blade meets yours | The duel of sabers |
| RSQ Score | His revive makes the same blast as yours | His revive blast |
| RSQ Gadgets | One request, `friend.set`: a friend may set a gadget of yours | His spring mine and decoy |
| RSQ Controls | The RIP tab on F1, shown only when he is loaded | How to use him |
| RSQ SlowMo | Two requests: `down.help`, a friend gets you up; `down.friend`, a friend puts you DOWN with no kill owed | The rescue and the 1 v 1 |

<p align="center"><img src="../design/readme_art/mods/companion_divider.png" alt=""></p>

<a name="tested-and-not-tested"></a><img src="../design/readme_art/heads/companion/tested-and-not-tested.gif" alt="Tested and not tested">

**Tested, on the Linux test rig (the Quest's half of the engine):**

- 2026-12-24, in a room built for it, with the real weapon pack and the series mods he uses: one full launch passed all 33 of its
  judged scenes and the change of map with no script error; later launches ran what was fixed or added after it, his screen included.
- 2026-12-23, unstaged, with the real weapon pack and nine mods on MAP07, MAP02 and the break room: 19 shotgun shots, 3 kills,
  14 dives, 4 shots turned on MAP07; 15 shots, 6 kills on MAP02; no shot in the break room.
- Earlier: following on 24 maps, doors, keys, lifts, teleporters, ledges, the catch-up out of view, DOWN and both
  ways up, the hand orders with the rig's controllers.
- 2026-12-24, his name, the rescue and the 1 v 1: he gets you up; both of you DOWN and his shot gets you both up; a 1 v 1 won, lost, without
  real damage, and broken by a monster. Not tried: rockets in a 1 v 1, a saved game in the middle of one.
- 2026-12-24, eight launches: he stands beside you in a fight, comes to you when you are swarmed, calls a retreat and backs out with you, covers you while you load, remembers where monsters were; three guns; Hunt Me; breaking up and
  making up; round and side kicks; claws blocked high and low; the duel of sabers; the helmet lamp in all its settings; his options, their tips and his Help; his ring on the Wheel;
  following on MAP05, 11, 15, 20 and 29.
  On MAP20, with its monsters, he fell far behind once and was put back beside you.

**Not covered by the test rig:**

- The RIP tab inside RSQ Controls. Its page is RSQ Controls' own and only the words are new; it was drawn outside the game. His own Help pages have run in the game.
- Playing on a flat screen: every launch on the rig was the headset's side of the engine. The hand signs, the fist bump and the hand on his shoulder need a headset.
- Parrying him in a saber duel (his cuts, yours, both swinging at once and his guard have run), and RSQ Controls' training hall.
- How he feels, and anything heard. The rig is deaf and has no eyes but still frames. That part comes from playing him in the headset.
- The PC OpenVR path (the rig is the Quest's path; they differ in how the hands reach script).
- The sign for the photo pose (both fists up), and how any controller knock feels.
- A long session. With his gun XP set to 50 times normal and every explosive upgrade at once the rig ran out of memory; in ordinary play it held steady.

<p align="center"><img src="../design/readme_art/mods/companion_divider.png" alt=""></p>

<a name="not-done"></a><img src="../design/readme_art/heads/companion/not-done.gif" alt="Not done" height="44">

| What | Where it stands |
|---|---|
| The Arcade's games, the gun bench with his guns | They need RSQ Arcade Systems changed |
| Resetting his upgrades | Needs RSQ Gun Bonsai VR changed |
| Beam and the five melee upgrades on his guns | Each expects a player |
| An RSQ FX Lab effect on him at a level-up | Needs RSQ FX Lab changed |
| Him talking, multiplayer | Never started. Talking needs sounds |
| Distance Grab | Nothing for him: its grab is a player's palm |

<p align="center"><img src="../design/readme_art/mods/companion_divider.png" alt=""></p>

<a name="planned"></a><img src="../design/readme_art/heads/companion/planned.gif" alt="Planned" height="44">

- **The break room:** he plays its games (`notes/ARCADE_GAMES.md`), pool included.
- **Any weapon pack** that carries his table, as they come.

<p align="center"><img src="../design/readme_art/mods/companion_divider.png" alt=""></p>

<a name="files-building-notes"></a><img src="../design/readme_art/heads/companion/files-building-notes.gif" alt="Files, building, notes" height="44">

- Build: `python3 tools/build_all.py Companion` from the repository's root writes `pk3/RSQ_Companion.pk3`.
- After a menu change: `python3 tools/rsmenu/menutool.py tips Companion`, then `check Companion`.
- `python3 Companion/tools/nameclash.py` finds two members of one name before the engine does.
- `HANDOFF.md`: the one page of where things stand. `notes/WORK_ORDER.md`: the list. `notes/TO_TEST.md`: every launch and
  what it showed. `notes/LEVELLING_PLAN.md`, `notes/SERIES.md`, `notes/ARCADE_GAMES.md`: the long reads.
- **Art:** nothing is invented. His body is RSQ Avatar's, his tools are each mod's own, and the
  order pictures and sounds are the series' own.

<p align="center"><img src="../design/readme_art/mods/companion_divider.png" alt=""></p>

<a name="credits"></a><img src="../design/readme_art/heads/companion/credits.gif" alt="Credits" height="44">

[CREDITS.txt](CREDITS.txt). Motion capture: the Carnegie Mellon University Graphics Lab Motion Capture Database.
Moves: ZMovement (Ivory Duke). The body: RSQ Avatar.
