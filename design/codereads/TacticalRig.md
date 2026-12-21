# Tactical Rig: code read

**Read at:** `RSQ_UBQSeries`, branch `structure-lane`, commit `ce4990fd7327ddd8bf6c271abfaea374e68d5136` (2026-12-21, "work in progress").
Also read: `RSQ_BrutalDoom_Reloaded` `structure-lane` `9e143b0efd2a3955e4c5aa51ad0df299561724a6`; `RSQ_EngineSurvey` `97fdfcde55c7d65228065a3a0d097e7b7acae16c`;
the engine's own source at branch `qzd17.3`, commit `9afc750917bf54870f2d16b7ba0d00f2b77e6fb5` (github.com/emawind84/gzdoom).

Nothing was changed, built or run. Every number is either counted from a file, or quoted with the place it was written down.

**How to read the references.** `rig.zs:2643` means `TacticalRig/zscript/rsqtr/rig.zs`, line 2643. Other short names (`body.zs`, `cig.zs`, ...) are in
the same folder. `CVARINFO`, `MENUDEF`, `MAPINFO`, `README` are in `TacticalRig/`. Another mod's file has its folder in front.
"Engine" is the engine source above. "Survey 22 §7.4" is a report in `QZD_17.3/surveys`. A **tic** is one of the 35 game steps a second.

---

## The short version, for the owner

1. **The Rig costs almost the same standing still as in a fight.** Measured on the Linux rig, 2026-12-03, its main part: 0.66 ms a tic idle, 0.71 in the fight
   (`TestRig/proftool/README.md:186`). It works everything out again every tic, whether or not anything changed. That is the thing to rebuild.
2. **There is a ceiling on what this mod can give back.** Its scripts are 3.4% of play time (`design/CODE_READ_LANE_HANDOFF.md`, section 4). A perfect Rig that
   cost nothing would return about that much and no more. It is worth doing, but it will not change the frame rate by itself. The method is what carries over
   to the other mods. (That 3.4% does not include drawing: see 9.2.)
3. **Three parts do work that nobody uses**, and can go with nothing seen or felt: a complete gun-throw tracker left over from the throwing you removed on 12-14,
   the leftovers of the ShieldSaw's shoulder holster, and a How To Play list rebuilt every tic for a menu that is closed.
4. **All 147 settings must be kept by name** (the handoff's list says 105; the file declares 147), and about a dozen other mods talk to this one by name. Both lists are below.

**Online play is not in scope** (owner 2026-12-21: "rsq ubsq / qzd has no netplay. RSQ UBSQ will do 3.0 on REMA engine which is ours and has netplay. not in scope right now").
What the reading turned up about it is kept in section 10 for 3.0 and is part of no step here.

### Your calls (B and E decided 2026-12-21; A, C and D open)

| | Question | What I would do |
|---|---|---|
| A | The colored glow round the gun picture, when a holster is assigned or refuses a gun, is 24 copies of the picture. One soft glow picture is cheaper but may look a little different. | Keep the 24, but reuse them instead of making new ones each time: same look. Try the single one later, side by side. |
| B | Cigarette smoke and sparks are full game objects. The engine has a lighter kind for flat pictures. Same picture; the fade has to be copied exactly. | **DECIDED, owner 2026-12-21: "anything cheaper is good."** Do it. The fade should still match. |
| C | The torso's and helmet's pictures are 1024 x 1024, one set per color. Half size would load faster and might look softer in a mirror. | Leave them. |
| D | In plain Doom the stored guns are very detailed for something hung on a hip (the super shotgun has 30,197 triangles). Not used with Brutal Doom. | Leave it unless you play plain Doom. |
| E | Players who moved nothing but have an older settings file still have the flare holster at its old place. Move them to your 12-16 place? | **DECIDED, owner 2026-12-21: yes, if never changed.** Only when theirs is still exactly at the old default. |

---

## 1. What it does for the player

You wear your guns. Six holsters sit on your body: both hips, both sides of the chest, one over each shoulder. Reach to one and squeeze the grip: the gun in that hand
goes in, or the gun stored there comes out. Each hand does this for itself. The first gun you put in an empty holster owns that holster from then on, so a
gun is always where you left it, and the guns hang on your body where you can see them.

Around the holsters are places for everything else you carry. A grenade hangs on the front of your belt on the main hand's side, and an ammo pouch hangs opposite it for
Brutal Doom VR's hand reloads. Each saber, the whip and the flares have a place of their own, and your keys hang on a ring. When a hand comes near a place, a soft
wire ball (a gun's place) or diamond (an item's place) fades in, and a small light shows how full that gun is. The controller ticks when a hand enters, pulses when
a gun goes in or out, and buzzes twice when a press is refused.

All of it hangs from your real eyes and neck. It scales to your height, works sitting down, turns with your head, and stays still while you look down at it. You can
wear a torso (the Doom marine or Quake's Grunt) with a helmet that only mirrors show, call up a mirror of yourself, and carry any holster to a new spot by hand.

There is a cigarette ritual too. Take one from the pocket on your chest, put it to your lips, light it with a Zippo in the off hand, and smoke for two seconds. It
flicks away and slow motion starts, with fifteen seconds of an 80s action movie: endless magazines, big hits, hard to kill, a synth, and the lights going down.

---

## 2. The feature list

**What is the same for every feature**, unless its row says otherwise:

- **Off when:** Tactical Rig is Off, you are dead, or the headset is not driving the hands (`rig.zs:2664`). Everything drawn is hidden then (`rig.zs:2670`).
- **Multiplayer** (not in scope): the press sends an event and the change happens when it arrives (`rig.zs:882-954`). Rings, lights, stored guns, torso, mirror and
  buzzes exist only for the player whose machine it is. See section 10.
- **Death:** what is assigned stays. A holster shows a gun only while you own it, so after a pistol start it fills again when you find that gun (`rig.zs:4603-4606`).
- **Load:** assignments and contents come from the save (`rig.zs:226-251`). Everything drawn is thrown away and made again (`rig.zs:4646-4654`, `:2650`).
- **New map:** assignments and contents are carried by `RSQTR_Loadout` (`rig.zs:4593-4642`, `:4797`). The torso starts out facing where your head faces (`rig.zs:4596`).

### 2.1 The six gun holsters

| # | Feature | What the player gets | What starts it | Settings | Where |
|---|---|---|---|---|---|
| 1 | **Store and draw, each hand its own** | The gun in the hand goes in, or the stored gun comes out into the hand that asked. Owner 10-27: "it's impossible to keep track what is where, everything moves around", so a holster holds exactly what you put there. | Grip in the place. Use does the same for the main hand only; owner 2026-11-27: "a is on mainhand". | Grip Holsters On, Use Holsters On, Press Delay 3 tics (0-10), Holster Reach 1.0 (0.5-2.0) | `rig.zs:3484-3686`, `:2782`, `:1026` |
| 2 | **A holster belongs to a gun** | The first gun put in an empty, unowned holster owns it. Put that gun at any other holster and it goes home, with a streak of light from the hand to its home. | Storing by hand, or the Wheel's web | none | `rig.zs:228-235`, `:1096`, `:1312`, `:1603`, `:1474` |
| 3 | **Assign and clear from the Wheel** | The Wheel's web sets or clears a holster. A gun in a hand stays in that hand (owner 2026-11-22). | Events `rsqtr_assign:<gun>`, `rsqtr_unassign:<gun>` | none | `rig.zs:947-948`, `:1504-1553`, `:1581` |
| 4 | **Swap at another gun's holster** | Owner 2026-11-12: "with a weapon in hand, trying to go for a gun in holster, i seem to be refused ... when i really want the gun in hand to return home". The stored gun comes to the hand; yours goes to the Wheel, or takes that holster. | Grip with a gun at a full holster | Swap At Holster: To Wheel (default) / Take Holster | `rig.zs:1159-1170`, `:1227` |
| 5 | **Quick Swap** | A gun in the hand at a full holster acts at once, with no Press Delay | as above | Quick Swap On | `rig.zs:2816-2818` |
| 6 | **Taking over a holster** | Owner 2026-11-27: "unassigning weapons has to be a smoother process", and "Remove the hold": holding an empty hand in a holster no longer frees it. A gun with no holster of its own, put into an **empty** holster that another gun owns, takes it over; the other gun just loses its place. | Storing | none | `rig.zs:1073-1093`, `:2809-2811` |
| 7 | **Refusals you can see** | Red ring, the owning gun's picture above it, two short pulses and Doom's "can't use" sound. A new assignment flashes bright, a freed holster white. One second, then it fades. | The press | Follows Holster Rings (the picture always shows) | `rig.zs:1305-1319`, `:1103-1135`, `:1340-1457` |
| 8 | **Two of the same gun** | Owner 11-02: "storing a weapon for which i have two of ... causes me to instantly equip them both". A Brutal Doom two-gun weapon goes in as one gun and comes out as one, in the hand that drew it. | Store / draw | none | `rig.zs:2332-2353`, `:2500`, `:2525` |
| 9 | **What may never go in** | Saber, whip and ShieldSaw (owner 2026-12-14 13:22: "let's not have the saber or whip or shieldsaw capable of being assigned"). Flare, flashlight, grenade and cigarette (owner 2026-11-09 12:15): each has its own home. A saved holster holding one drops it quietly. | Store / assign / load | none | `rig.zs:1044-1072`, `:1563-1570`, `:4622-4625` |
| 10 | **No gun is ever lost** | A gun that ends in no hand and no holster goes back to its holster after 10 tics. A holster lets go of a gun that settles in a hand after 3. | Every tic | none | `rig.zs:1845-1909` |
| 11 | **The throwing axe's holster refills** | Owner 2026-11-12: "i can't get one out of my holster". While axes are left the holster hands them out; at none, it is unassigned. The axe only: "why are we forgetting guns? this was an axe problem". | Brutal Doom VR's axe count | none | `rig.zs:1171-1223`, `:1239-1272` |
| 12 | **The off hand waits for the engine** | Gripping near the main hand also makes the engine steady the main gun with both hands, and then the off hand can hold nothing. The drawn gun waits, and arrives when the grip is let go. | Engine state | none | `rig.zs:2572-2640` |
| 13 | **Holsters keep their guns between levels** | As in "New map" above | Level change | Keep Between Levels On | `rig.zs:4612-4642` |
| 14 | **Move Gun at Watch** | Pressing Use while looking at your wrist moves that hand's gun to the other hand, or swaps. Stands down while a Miniboss fight is ready to call. | Use in the watch pose | Move Gun at Watch **Off** | `rig.zs:2177-2319`, `gestcopy.zs:116` |
| 15 | **Dual key fix** | Brutal Doom's Dual key with a gun in the off hand only: the main hand takes its twin instead of losing the off gun | The Dual key | none | `dualkey.zs:28-120`, `rig.zs:2653-2654` |

### 2.2 The item places

| # | Feature | What the player gets | What starts it | Settings | Where |
|---|---|---|---|---|---|
| 16 | **Grenade spot** | A grenade hangs there while you have one. The main hand takes it, and putting it back returns the gun you held. **The main hand's alone:** owner 2026-12-14 17:22, "mainhand grabs fgrenade and offhand fgrabs ammo". Place, owner 2026-12-15 02:18: "where ammo pouch lives but on right side of body". Size, owner 16:23: "why is it so hard to grab a flare or flashlight or grenade". Light: green for 2 or more, yellow for 1, red for none, or the grenade kind's color. | Grip or Use there | Grenade Spot On, Show Grenade On | `rig.zs:3502-3522`, `:1654-1719`, `:4424-4475`, `:4174-4217`, `:2735-2740` |
| 17 | **...and the under-barrel launcher** | While Brutal Doom VR's launcher is open for loading, the off hand may take a grenade here for it | Brutal Doom VR asks `nade.at` | none | `rig.zs:771-792`, `:3504-3510`, `hooks.zs:163-173` |
| 18 | **Ammo pouch** | Hand reloads take ammo from here only. A light on the flap shows the reserve for the main hand's gun: green two magazines or more, yellow less, red none. | Brutal Doom VR asks `pouch.at` | Ammo Pouch On, Show Ammo Pouch On | `rig.zs:759-769`, `:4377-4422` |
| 19 | **Pouch reaches out** | It eases up to 3.5 cm toward the off hand as the hand comes near (owner 11-09) | Off hand near | Pouch Reaches Out On | `rig.zs:480-530` |
| 20 | **Saber places** | Each saber hangs on its own hand's side, and only that hand draws it (owner 10-29). A saber put anywhere else goes home (owner 10-27: "they just jump to their dedicated slots"). | Grip | QuestSaber's own Show row `ubqs_show` | `rig.zs:620-695`, `:3578-3627`, `:4239-4256` |
| 21 | **Whip holster** | The coiled whip hangs on the main hand's hip and is drawn and put away there (owner 2026-11-03) | Grip | Whip Holster On; Whip's `rsqwp_show` | `rig.zs:696-757`, `:3688-3702`, `:4349-4375` |
| 22 | **Flare holster** | The same flares as FlashFlare's pocket. A **lit** flare is never put away, and the off hand holding one is refused at every place (owner 11-05). | Grip | Flare Holster On; FlashFlare's `rsqff_show_flare` | `rig.zs:3523-3531`, `:3705-3734`, `:4349` |
| 23 | **Flashlight clip place** | The Rig tells FlashFlare where its flashlight hangs: a hand's width behind the flare (owner 11-11) | FlashFlare asks `torch.x/y/z` | none | `rig.zs:154-175`, `:602-613` |
| 24 | **Keyring** | Up to 8 of your keys hang from a ring on the belt and sway as you move | Carrying a key | Keyring On | `keyring.zs:260-306` |
| 25 | **Keys Open Doors** | Grip the ring, take the keys, touch a locked door with them. Or with the keys in the off hand: trigger near it, or lift with alt-fire. | Grip at the ring | Keys Open Doors **Off** | `keyring.zs:92-232`, `:245-258` |
| 26 | **Two places at once** | Where places overlap, a hand holding a gun gets the gun holster and an empty hand gets the place with something in it. A full gun holster beats the pouch and the grenade (owner 2026-11-23). | Every tic | none | `rig.zs:2702-2752`, `:2880` |
| 27 | **Shoulder grace** | A hand reaching behind your head can leave the cameras' view. The last good place counts for 10 tics. | Lost tracking | none | `rig.zs:2708-2733`, `:2840-2867` |

### 2.3 What you see and feel

| # | Feature | What the player gets | Settings | Where |
|---|---|---|---|---|
| 28 | **Rings** | Wire ball for a gun, wire diamond for an item, fading in from 2.5 times the place's size. At the shoulders only from 1.2 times: owner 2026-12-16 15:16, "i can't bring aim down a rifle without a big blue sphere overtaking my head". Idle color follows the profile (blue, orange, purple, yellow), items magenta, a hand inside green, brighter and larger. | Holster Rings On | `rig.zs:3862-3899`, `:4142-4167`, `:3751-3756` |
| 29 | **Clutter rules** (owner 2026-11-08) | A ring shows only to a hand that could do something there. Only the nearest is at full strength, the others at 0.35. | none | `rig.zs:3838-3855`, `:3911-4069` |
| 30 | **Rings for FlashFlare's own places** | Its pocket and clip get the same diamonds (owner 11-04: "I would expect all of my holsters to have that spherical fading holster zone") | Holster Rings | `rig.zs:4295-4334` |
| 31 | **Stored guns** | The real gun hangs solid at the holster the way it would be worn, always 25 cm long, 70 cm on the back. Only guns measured in `RSQTRFIT.txt`; no flat pictures (owner 10-27). | Show Stored Guns On, Stored Gun Size, Gun Length, Back Gun Length, Gun Turn, Flip These Guns | `rig.zs:4224-4276`, `:4477-4516`, `:4902-5016`, `fit.zs` |
| 32 | **Ammo light and arc** | A small ball in the holster's middle: green half or more, yellow less or needs a reload, red empty and slowly swelling. Round it an arc in 12 steps shows how full, so it is not told by color alone. | Ammo Light On | `rig.zs:4169-4222`, `:3740`, `:3760-3829` |
| 33 | **Ammo count** | The rounds as small digits beside the ring | Ammo Count **Off** | `rig.zs:4533-4591` |
| 34 | **Buzzes** (owner 2026-11-08) | Enter 0.18 for 3 tics; store 0.55 for 5; draw 0.65 for 6; refused: two pulses of 0.3 for 3 with a gap of 4, the only double pulse in the mod | Haptics On | `rig.zs:1116-1135`, `body.zs:1008-1067` |
| 35 | **Help after repeated failure** | After repeated failed tries at a place its ring turns full on. (The words went: owner 11-12, "lets remove GRIP INSIDE THE RING".) | none | `rig.zs:2942-3067`, `:4140` |

### 2.4 Where it all hangs

| # | Feature | What the player gets | Settings | Where |
|---|---|---|---|---|
| 36 | **Anchor** | From the game's fixed view, your real eyes, or your measured height | Rig Anchor: Your Eyes | `body.zs:474-543` |
| 37 | **Measure Height** | Stand and press: the whole rig scales to you. Done once by itself if never measured. | row Measure Height, stored in `rsqtr_eye_m` | `rig.zs:906-931`, `:2910` |
| 38 | **Raise, stretch, seat** | Rig Height moves everything. Rig Length moves only what is more than 0.40 m under the eyes. Seated uses your seated eyes, and seated profiles put the low places on your lap unless you moved them yourself. | Rig Height 0, Rig Length 1.0, Seated Off | `body.zs:440-472`, `:563-581`, `rig.zs:557-563`, `:176-187`, `:409-430` |
| 39 | **Hang From Neck** | A nod does not slide the holsters (owner 11-03) | On | `body.zs:583-595` |
| 40 | **The torso turns with you** | Owner 2026-12-16 13:57: "TURN THE FUCKING HEADSET". It follows your head, and holds still while you look down past 25 degrees or a hand is in a holster. Stick turns and snap turns carry it exactly. | Torso Follows Head On, Ignore Looking Down 25; older ways under it: Torso Follows Room, Follow Sooner With Hands, Head and Hands Turn, Torso Catches Up, Body Turn Angle, Body Turn Delay | `body.zs:159-435`, `:624-984` |
| 41 | **Recenter** | Both hands to the chest for 0.4 s (14 tics), or a key: the torso faces where your head faces. A click and a buzz, no words (owner 2026-12-15). | Recenter by Hands On; key Recenter Torso | `rig.zs:3088-3150`, `KEYCONF` |
| 42 | **Holsters ride up when down** | Owner 11-11: "can't reach holsters when DOWN". While SlowMo's DOWN holds the view low, the places under your head squeeze up. | Holsters Ride Up On | `rig.zs:450-478` |
| 43 | **Move holsters by hand** | Every ring shows; grip one, carry it, let go, and it is saved | Move Holsters by Hand Off | `rig.zs:2791-2807`, `:3422-3457`, `:583` |
| 44 | **Four profiles** | Two standing, two seated, each with its ring color | Save / Load rows | `rig.zs:956-1024` |
| 45 | **Tips, once each** | "Holster Weapon" with a ghost hand after 2 s of holding a gun, until you holster one or it has shown for 20 s; a recenter tip; a seated tip | `rsqtr_tip_*` | `ghost.zs:41-51`, `:95-150`, `rig.zs:2930`, `:3074` |
| 46 | **Show Me / Show On My Body** | How To Play can play 15 moves with a ghost hand, or light a place on your mirror copy | asked by name | `ghost.zs:349-512`, `hooks.zs:97-145` |

### 2.5 The body and the mirror

| # | Feature | What the player gets | Settings | Where |
|---|---|---|---|---|
| 47 | **Torso** | Marine or Quake Grunt; green or blue with your armor; breathes red at low health; fades from solid at 10 degrees of looking down to 0.2 at 35 (owner's note 33: "the torso doesn't go transparent when he looks down") | Torso On, Torso Style, Torso Fades On, Torso Fades To 0.2, Low Health Glow 35, Torso Height / Forward / Size | `vest.zs:139-250` |
| 48 | **Helmet, only in mirrors** | Turns with your head, resting on the torso (owner 10-27). A copy of a mouth cigarette sits on it. | Helmet On, Helmet Height 0 | `vest.zs:85-137`, `:190-217` |
| 49 | **Your guns in map mirrors** | A copy of what each hand holds, seen only in mirrors. Doom's flat marine leaves the mirror while the torso is on. | with Torso | `mirrorbody.zs:110-186` |
| 50 | **The Rig's own mirror** | You from the front, the back or both, 1 m away, with torso, helmet, everything stored, your hands and what they hold. Stays put until you walk off or turn away. | Mirror: While Moving; Mirror Shows: Both; Mirror Distance 1.0 | `mirror.zs:385-550` |

### 2.6 The cigarette (Ermac's)

| # | Feature | What the player gets | Settings | Where |
|---|---|---|---|---|
| 51 | **The ritual** | Main grip at the chest pocket takes one; Use, or letting go, at the lips puts it in the mouth; a Zippo comes to the off hand; its trigger lights it; smoke; it flicks out; the guns come back. A grip at a holster or a weapon switch ends it. | Cigarettes On, Smoke Time 2 s (1-5), Mouth Zone Size, In Mouth Forward / Down | `cig.zs:1-65` (all the rules), `:434-660`, `:896-1008`, `:1021-1177` |
| 52 | **Unlit goes away** | An unlit one in the mouth drops after 7 s and is used up (owner 11-05) | Unlit Goes Away On, Unlit Time 7 (3-20) | `cig.zs:1117-1135` |
| 53 | **Slow motion** | 15 s at 25% speed, and you move at full speed. Owner 2026-12-15: "smoking is supposed to last for 2 seconds then the cig is spat out then bullet time begins". | Smoke Slows Time On, Slow Mo Time 15 (5-30), Slow Mo Speed 25, Full Speed Smoking On | `cig.zs:559-576`, `:1217-1258` |
| 54 | **The 80s moment** | While the slow time runs: no reloads and no ammo used; a quarter of the damage and nothing pushes you; your hits x1.5 (bosses x1.15), harder knock-back, gibs from a killing hit of 35% of its health. | Bottomless Magazine, Hard to Kill, Big Hits: On | `smoke80.zs:41-137`, `:141-157`, `:334-358` |
| 55 | **...its sound and light** | One of four synths, never the last one again; 44 tics after lighting, Glow In The Dark's black and deep red | Smoke Sounds On, Smoke Mayhem On, Lit Through Slow Mo **Off** | `smoke80.zs:189-332` |
| 56 | **Cigarettes are earned** | 3 to start. +1 for a miniboss (owner 11-12: "change to +1 cigarette, cigarettes are massively powerful"), +1 for a strong DOWN revive, optionally by score. What is left carries to the next level. | Pack Size 3 (1-20), Boss Kill Cigarette On, Score Per Cigarette 0, Refill Each Level **Off** | `cig.zs:189-243`, `:384-432`, `:1031-1042`, `hooks.zs:409-430` |
| 57 | **The pocket and the butt** | The ones left stand in the pocket. The smoked butt lies smoking for 10 to 30 s and draws monsters, who hit each other over it (Ermac's). | Show Cigarettes On | `cig.zs:581-645`, `:1491-1607` |
| 58 | **Gun Bonsai VR's upgrades** | More cigarettes, longer smoke, untouchable during it, and others, when that mod is loaded | none | `rig.zs:290-318`, `cig.zs:1241-1258` |

---

## 3. Every setting

Counted from `TacticalRig/CVARINFO.txt`: **147 settings, 117 `user` and 30 `nosave`, no `server`.** Two are read by nothing (7.2). The Reset All row covers every one that has a row, plus
`rsqtr_eye_m` and `rsqtr_profile_active` (`MENUDEF:93`).

**Do not turn a `user` setting into `nosave` to make it cheaper to read.** A bare name costs nothing and `user` settings cannot be read that way (engine `codegen.cpp:6841`), so it is
tempting. But it moves the setting to another part of the settings file, so every player's value starts over once (`CVARINFO:1-3`), and 3.0 will want them shared.

| Setting | Kind | Default | Menu row and range | Read at |
|---|---|---|---|---|
| `rsqtr_on` | user bool | true | Tactical Rig (Test and Debug, :104): Off / On | mirror.zs:431, mirror.zs:486, hooks.zs:312, hooks.zs:321 ...; **others:** Whip/zscript/rsqwp/hip.zs:33, QuestSaber/zscript.txt:6813 |
| `rsqtr_grip` | user bool | true | Grip Holsters (Test and Debug, :120): Off / On | rig.zs:854, rig.zs:900, rig.zs:2679 |
| `rsqtr_use` | user bool | true | Use Holsters (Test and Debug, :122): Off / On | rig.zs:2678 |
| `rsqtr_watch_move` | user bool | false | Move Gun at Watch (Test and Debug, :130): Off / On | rig.zs:2254, rig.zs:2293 |
| `rsqtr_keys_main` | user string | "446" | Main Grip Keys (Test and Debug, :208): text | rig.zs:845 |
| `rsqtr_keys_off` | user string | "443 436" | Off Grip Keys (Test and Debug, :210): text | rig.zs:846 |
| `rsqtr_markers` | user int | 1 | Holster Rings (Test and Debug, :108): Off / On | rig.zs:3866 |
| `rsqtr_icons` | user bool | true | Show Stored Guns (Test and Debug, :112): Off / On | rig.zs:4115 |
| `rsqtr_icon_scale` | user float | 1.0 | Stored Gun Size (Test and Debug, :158): 0.25 to 3.0 | rig.zs:4200, rig.zs:4265, rig.zs:4369, rig.zs:4474 |
| `rsqtr_icon_m` | user float | 0.25 | Gun Length (Test and Debug, :164): 0.10 to 0.60 | rig.zs:4269, rig.zs:4994 |
| `rsqtr_icon_flip` | user string | "" | Flip These Guns (Test and Debug, :170): text | fit.zs:58 |
| `rsqtr_icon_back_m` | user float | 0.70 | Back Gun Length (Test and Debug, :166): 0.30 to 1.20 | rig.zs:4269 |
| `rsqtr_icon_turn` | user float | 0 | Gun Turn (Test and Debug, :168): -180 to 180 | rig.zs:4273 |
| `rsqtr_haptics` | user bool | true | Haptics (Test and Debug, :134): Off / On | body.zs:1038 |
| `rsqtr_messages` | user bool | false | Messages (Test and Debug, :136): Off / On | smoke80.zs:203, smoke80.zs:239, smoke80.zs:261, smoke80.zs:331 ... |
| `rsqtr_reach` | user float | 1.0 | Holster Reach (Test and Debug, :106): 0.5 to 2.0 | rig.zs:388 |
| `rsqtr_yield_shield` | user bool | true | no row | hooks.zs:54, never reached (retired) |
| `rsqtr_eye_m` | user float | 0 | no row | rig.zs:547, rig.zs:553, rig.zs:915, rig.zs:2913 ... |
| `rsqtr_anchor` | user int | 1 | Rig Anchor (Test and Debug, :114): 0 Game View, 1 Your Eyes, 2 Measured Height | rig.zs:921, rig.zs:3279, body.zs:509 |
| `rsqtr_rig_u` | user float | 0.0 | Rig Height (main page, :76): -0.30 to 0.30 | body.zs:570 |
| `rsqtr_rig_stretch` | user float | 1.0 | Rig Length (main page, :78): 0.8 to 1.2 | rig.zs:563, rig.zs:924 |
| `rsqtr_tip_recentre` | nosave bool | false | no row | rig.zs:2933, rig.zs:3079 |
| `rsqtr_tip_holster` | nosave bool | false | no row | ghost.zs:91, ghost.zs:137, ghost.zs:524, ghost.zs:526 |
| `rsqtr_tip_seated` | nosave bool | false | no row | rig.zs:3077 |
| `rsqtr_edit` | user bool | false | Move Holsters by Hand (main page, :86): Off / On | mirror.zs:487, rig.zs:499, rig.zs:2256, rig.zs:2680 ... |
| `rsqtr_mirror` | user int | 1 | Mirror (main page, :88): 0 Off, 1 While Moving, 2 Always | mirror.zs:385, mirror.zs:480, hooks.zs:133, hooks.zs:394 ... |
| `rsqtr_mirror_view` | user int | 2 | Mirror Shows (Test and Debug, :194): 0 Front, 1 Back, 2 Both | mirror.zs:488 |
| `rsqtr_mirror_m` | user float | 1.0 | Mirror Distance (Test and Debug, :202): 0.5 to 2.5 | mirror.zs:502 |
| `rsqtr_dwell` | user int | 3 | Press Delay (Test and Debug, :206): 0 to 10 | rig.zs:2815, rig.zs:2858 |
| `rsqtr_body_turn` | user float | 30.0 | Body Turn Angle (Test and Debug, :196): 10 to 90 | rig.zs:3180, rig.zs:3187, rig.zs:3316, body.zs:215 ... |
| `rsqtr_body_secs` | user float | 0.5 | Body Turn Delay (Test and Debug, :198): 0 to 3 | rig.zs:3180, rig.zs:3187, rig.zs:3316, body.zs:216 ... |
| `rsqtr_body_down` | user float | 25.0 | Ignore Looking Down (Test and Debug, :200): 0 to 80 | body.zs:188 |
| `rsqtr_neck` | user bool | true | Hang From Neck (Test and Debug, :132): Off / On | body.zs:590 |
| `rsqtr_body_hands` | user bool | false | Head and Hands Turn (Test and Debug, :186): Off / On | rig.zs:3204, body.zs:194 |
| `rsqtr_body_catch` | user bool | false | Torso Catches Up (Test and Debug, :188): Off / On | body.zs:214 |
| `rsqtr_body_follow` | user bool | true | Torso Follows Head (Test and Debug, :180): Off / On | body.zs:203 |
| `rsqtr_body_room` | user bool | true | Torso Follows Room (Test and Debug, :182): Off / On | body.zs:343 |
| `rsqtr_body_room_fast` | user bool | true | Follow Sooner With Hands (Test and Debug, :184): Off / On | body.zs:344 |
| `rsqtr_recenter_hands` | user bool | true | Recenter by Hands (Test and Debug, :190): Off / On | rig.zs:2935, rig.zs:3079, rig.zs:3130 |
| `rsqtr_saber_hip` | user bool | false | no row | **nothing** (retired) |
| `rsqtr_seated` | nosave bool | false | Seated (main page, :72): Off / On | rig.zs:2915, body.zs:466 |
| `rsqtr_empty` | user string | "" | Empty Hand Weapon (Test and Debug, :212): text | rig.zs:798 |
| `rsqtr_whip_holster` | user bool | true | Whip Holster (Test and Debug, :142): Off / On | rig.zs:718 |
| `rsqtr_flare_holster` | user bool | true | Flare Holster (Test and Debug, :144): Off / On | rig.zs:721; **others:** FlashFlare/zscript/rsqff/stowed.zs:28 |
| `rsqtr_pouch` | user bool | true | Ammo Pouch (main page, :68): Off / On | rig.zs:763 |
| `rsqtr_pouch_reach` | nosave bool | true | Pouch Reaches Out (Test and Debug, :146): Off / On | rig.zs:499 |
| `rsqtr_pouch_show` | nosave bool | true | Show Ammo Pouch (Test and Debug, :148): Off / On | rig.zs:4395 |
| `rsqtr_profile_active` | user int | 1 | no row | hooks.zs:257, rig.zs:415, rig.zs:432, rig.zs:607 ... |
| `rsqtr_profile1` | nosave string | "" | no row | rig.zs:961 (name built) |
| `rsqtr_profile2` | nosave string | "" | no row | rig.zs:961 (name built) |
| `rsqtr_profile3` | nosave string | "" | no row | rig.zs:961 (name built) |
| `rsqtr_profile4` | nosave string | "" | no row | rig.zs:961 (name built) |
| `rsqtr_cig` | user bool | true | Cigarettes (Test and Debug, :116): Off / On | smoke80.zs:67, smoke80.zs:135, smoke80.zs:139, mirror.zs:242 ...; **others:** Controls/zscript/rsqct/classes.zs:904 |
| `rsqtr_cig_smoke` | user float | 2.0 | Smoke Time (Test and Debug, :250): 1 to 5 | cig.zs:999 |
| `rsqtr_cig_secs` | user float | 15.0 | Slow Mo Time (Test and Debug, :230): 5 to 30 | rig.zs:3234, cig.zs:1257 |
| `rsqtr_cig_slowmo` | user bool | true | Smoke Slows Time (Test and Debug, :228): Off / On | cig.zs:563, cig.zs:1243 |
| `rsqtr_cig_depth` | user int | 25 | Slow Mo Speed (Test and Debug, :254): 10 to 90 | cig.zs:566 |
| `rsqtr_cig_count` | user int | 3 | Pack Size (Test and Debug, :256): 1 to 20 | hooks.zs:424, cig.zs:199, cig.zs:409, cig.zs:1037 |
| `rsqtr_cig_move` | user bool | true | Full Speed Smoking (Test and Debug, :232): Off / On | cig.zs:572 |
| `rsqtr_cig_score` | user int | 0 | Score Per Cigarette (Test and Debug, :234): 0 to 50000 | cig.zs:395 |
| `rsqtr_cig_boss` | user bool | true | Boss Kill Cigarette (Test and Debug, :236): Off / On | cig.zs:429 |
| `rsqtr_cig_refill` | user bool | false | Refill Each Level (Test and Debug, :238): Off / On | cig.zs:206, cig.zs:1038 |
| `rsqtr_cig_unlit` | user bool | true | Unlit Goes Away (Test and Debug, :240): Off / On | cig.zs:1121 |
| `rsqtr_cig_unlit_secs` | user int | 7 | Unlit Time (Test and Debug, :252): 3 to 20 | cig.zs:1122 |
| `rsqtr_cig_show` | nosave bool | true | Show Cigarettes (Test and Debug, :242): Off / On | cig.zs:594 |
| `rsqtr_cig_mouth` | user float | 1.0 | Mouth Zone Size (Test and Debug, :244): 0.5 to 1.5 | cig.zs:363 |
| `rsqtr_cig_mouth_f` | user float | 0.12 | In Mouth Forward (Test and Debug, :246): 0.04 to 0.25 | cig.zs:312 |
| `rsqtr_cig_mouth_d` | user float | 0.07 | In Mouth Down (Test and Debug, :248): 0.00 to 0.15 | cig.zs:313 |
| `rsqtr_cig_ammo` | user bool | true | Bottomless Magazine (Test and Debug, :258): Off / On | smoke80.zs:180 |
| `rsqtr_cig_tough` | user bool | true | Hard to Kill (Test and Debug, :260): Off / On | smoke80.zs:181 |
| `rsqtr_cig_hits` | user bool | true | Big Hits (Test and Debug, :262): Off / On | smoke80.zs:182 |
| `rsqtr_cig_lit` | user bool | false | Lit Through Slow Mo (Test and Debug, :264): Off / On | smoke80.zs:183, rig.zs:3398 |
| `rsqtr_cig_sounds` | user bool | true | Smoke Sounds (Test and Debug, :266): Off / On | smoke80.zs:185 |
| `rsqtr_cig_mayhem` | user bool | true | Smoke Mayhem (Test and Debug, :268): Off / On | smoke80.zs:184 |
| `rsqtr_vest` | user bool | true | Torso (main page, :80): Off / On | rig.zs:3252, mirrorbody.zs:121, vest.zs:143 |
| `rsqtr_vest_style` | user int | 0 | Torso Style (main page, :82): 0 Doom Marine, 1 Quake Grunt | vest.zs:151 |
| `rsqtr_vest_u` | user float | -0.05 | Torso Height (Test and Debug, :216): -0.45 to 0.0 | rig.zs:3292, vest.zs:147 |
| `rsqtr_vest_f` | user float | -0.05 | Torso Forward (Test and Debug, :218): -0.20 to 0.15 | vest.zs:148 |
| `rsqtr_vest_size` | user float | 0.8 | Torso Size (Test and Debug, :220): 0.6 to 1.5 | vest.zs:149, vest.zs:202, vest.zs:210 |
| `rsqtr_vest_low` | user int | 35 | Low Health Glow (Test and Debug, :224): 0 to 100 | vest.zs:189 |
| `rsqtr_vest_fade` | nosave bool | true | Torso Fades (Test and Debug, :176): Off / On | vest.zs:180 |
| `rsqtr_vest_fade_min` | user float | 0.2 | Torso Fades To (Test and Debug, :178): 0.0 to 1.0 | vest.zs:182 |
| `rsqtr_helmet` | nosave bool | true | Helmet (Test and Debug, :174): Off / On | vest.zs:193 |
| `rsqtr_helmet_u` | nosave float | 0.0 | Helmet Height (Test and Debug, :222): -0.15 to 0.15 | vest.zs:203 |
| `rsqtr_cfgver` | user int | 0 | no row | rig.zs:3163 |
| `rsqtr_swap` | user int | 0 | Swap At Holster (Test and Debug, :126): 0 To Wheel, 1 Take Holster | rig.zs:1170 |
| `rsqtr_quickswap` | user bool | true | Quick Swap (Test and Debug, :124): Off / On | rig.zs:2817, rig.zs:2859 |
| `rsqtr_keep` | user bool | true | Keep Between Levels (Test and Debug, :128): Off / On | rig.zs:4618 |
| `rsqtr_ammo_light` | user bool | true | Ammo Light (Test and Debug, :160): Off / On | rig.zs:4184 |
| `rsqtr_grenades` | user bool | true | Grenade Spot (Test and Debug, :110): Off / On | rig.zs:3468 |
| `rsqtr_nade_show` | user bool | true | Show Grenade (Test and Debug, :140): Off / On | rig.zs:4456 |
| `rsqtr_keyring` | user bool | true | Keyring (Test and Debug, :152): Off / On | rig.zs:3469, rig.zs:3917, keyring.zs:10, keyring.zs:265 |
| `rsqtr_key_doors` | user bool | false | Keys Open Doors (Test and Debug, :154): Off / On | rig.zs:3918, keyring.zs:95, keyring.zs:249 |
| `rsqtr_ammo_count` | user bool | false | Ammo Count (Test and Debug, :162): Off / On | rig.zs:4555 |
| `rsqtr_down_lift` | user bool | true | Holsters Ride Up (Test and Debug, :150): Off / On | rig.zs:465 |
### The 13 places: 52 settings

Meters from the eyes, in the body's own directions. All are read by `rig.zs:390-397`, with names built at `:365-375`. Sliders: forward and left -0.5 to 0.5, up -1.2 to 0.2, size 0.05 to 0.30
(the pouch from 0.03) (`MENUDEF:290-416`). "Left" means toward the **off** hand for N = 3, 8, 12, 13 and toward the **main** hand for N = 11 (`rig.zs:399-406`). N = 2 is retired.
The seated places are fixed numbers in the code (`rig.zs:184-186`). **Read by another mod:** the Wheel reads `_u` and `_l` of the six gun holsters (`Wheel/zscript/wheel/wr_web.zs:906`, `:919-920`).

| Place | `rsqtr_rN_` | Kind | Forward `f` | Left `l` | Up `u` | Size `rad` | Seated f / l / u | CVARINFO |
|---|---|---|---|---|---|---|---|---|
| left hip | N=0 | user | 0.00 | 0.18 | -0.70 | 0.14 | 0.27 / 0.12 / -0.67 | :53 |
| right hip | N=1 | user | 0.00 | -0.18 | -0.70 | 0.14 | 0.27 / -0.12 / -0.67 | :54 |
| grenade spot | N=3 | user | 0.22 | -0.18 | -0.64 | 0.16 | 0.35 / -0.05 / -0.52 | :130 |
| left shoulder | N=4 | user | -0.08 | 0.18 | -0.10 | 0.14 | same | :55 |
| right shoulder | N=5 | user | -0.08 | -0.18 | -0.10 | 0.14 | same | :56 |
| left chest | N=6 | user | 0.10 | 0.12 | -0.46 | 0.13 | same | :57 |
| right chest | N=7 | user | 0.10 | -0.12 | -0.46 | 0.13 | same | :58 |
| keyring | N=8 | nosave | 0.14 | 0.13 | -0.70 | 0.12 | 0.45 / 0.00 / -0.55 | :61 |
| left saber spot | N=9 | user | 0.02 | 0.21 | -0.84 | 0.10 | 0.45 / 0.11 / -0.62 | :62 |
| right saber spot | N=10 | user | 0.02 | -0.21 | -0.84 | 0.10 | 0.45 / -0.11 / -0.62 | :63 |
| whip holster | N=11 | nosave | -0.06 | 0.30 | -0.84 | 0.08 | 0.07 / 0.15 / -0.66 | :67 |
| flare holster | N=12 | nosave | 0.033 | 0.411 | -0.632 | 0.15 | 0.07 / 0.15 / -0.66 | :68 |
| ammo pouch | N=13 | nosave | 0.22 | 0.18 | -0.64 | 0.11 | 0.32 / 0.02 / -0.55 | :72 |

---

## 4. What others rely on

### 4.1 Questions it answers (a rebuild must keep every one, word for word)

`RSQTR_RigService` (`hooks.zs:117-404`):

| Request | Answer | Asked by |
|---|---|---|
| `rig.region` | the place the hand is in, -1 none | `DistanceGrab/zscript/rsqdg/near.zs:158`, `Melee/zscript/rsqml/door.zs:809`, `Melee/zscript/rsqml/headlock.zs:114`, `ShieldSaw/zscript/ssq/state.zs:1580`, `FlashFlare/zscript/rsqff/handler.zs:646`, `FlashFlare/zscript/rsqff/torch.zs:1019` |
| `rig.busy` | 1 while the Rig needs that hand | `DistanceGrab/zscript/rsqdg/reach.zs:203` |
| `rig.holster` | which holster holds this gun | `Wheel/zscript/wheel/zscript.zs:1870`, `Whip/zscript/rsqwp/hip.zs:35`, `Controls/zscript/rsqct/classes.zs:1278`. QuestSaber only looks whether the service is there (`QuestSaber/zscript/ubqs_hip.zs:45`) |
| `rig.regionname`, `rig.locked`, `rig.lockable`, `rig.owner`, `rig.claim`, `rig.profile` | names and ownership for the web | Wheel (`Wheel/zscript/wheel/wr_web.zs:161-176`); ShieldSaw asks `rig.locked` (`ShieldSaw/zscript/ssq/state.zs:227`) |
| `rig.clear`, `rig.assign` | empty every holster; set one | Controls' Tutorial clears (`Controls/zscript/rsqct/classes.zs:876`). No asker of `rig.assign` or `rig.lockable` was found today; keep them |
| `rig.drawtic`, `rig.drawn` | when each hand last drew, and what | Score (`Score/zscript/rsscore/physical.zs:501`, `Score/zscript/rsscore/rows.zs:605`), Controls, Wheel (`Wheel/zscript/wheel/wr_web.zs:492`) |
| `region.x/y/z` | where a place is | ShieldSaw (`ShieldSaw/zscript/ssq/state.zs:233`) |
| `torch.x/y/z`, `torch.y.last`, `torch.z.last`, `flare.home` | the flashlight's and the flares' place | `FlashFlare/zscript/rsqff/geo.zs:100`, `:122` |
| `pouch.at`, `nade.at` | is this hand at the pouch / the grenade | Brutal Doom VR, `src/zscript/rsr/vreload.zs:106`, `src/zscript/rsr/rsr_m203.zs:151` |
| `mirror.show/hide/up/at`, `mirror.web`, `ghost.home`, `ghost.demo` | the mirror and the ghost hand | Controls, Wheel (`mirror.web`) |

Others: `RSQTR_BodyService` answers `body.yaw` (`ShieldSaw/zscript/ssq/state.zs:174`, FlashFlare) and `body.recenter` (`body.zs:990-1005`). `RSQTR_RSQDownJoin` answers `down.revive` for SlowMo's DOWN (`hooks.zs:409`).
`RSQTR_GCopyService` (`gestcopy.zs:282`) and `RSQTR_FakeLightAsk` (`fakelight.zs:24`) are generated copies.

### 4.2 Classes others look for by name

- `RSQTR_Rig` (`QuestSaber/zscript.txt:6810`), `RSQTR_HelmetPart` (Miniboss spawns it, `Miniboss/zscript/rsqmb/kiosk.zs:987`, `:1638`), `RSQTR_CigWeapon` and `RSQTR_CigPack` (`GunCards/zscript/rsqgc/items.zs:36-75`), `RSQTR_ZippoWeapon` (Brutal Doom VR, `src/zscript/rsq/flick.zs:103`; the
  two weapon sets do the same), menu page `RSQTR_Options` (every mod's `rsmenu.zs`).
- **`RSQTR_HandSync` and `RSQTR_HandSyncShared`: this mod's copy sends the hand positions for the whole series.** It is first in the list every copy checks (`handsync.zs:54`, `:94-104`). Lose or rename them and another mod's copy takes over.
- Files: other packs ship their own `RSQTRFIT` (gun sizes) and `RSQTRLAY` (held-gun layers), and every one is read (`fit.zs:27`, `mirrorbody.zs:44`).

### 4.3 Events

- **Taken from others:** `rsqtr_assign:<gun>`, `rsqtr_unassign:<gun>` (`Wheel/zscript/wheel/wr_web.zs:400`, `:409`), `rsqtr_calib`, `rsqtr_prof_save`, `rsqtr_prof_load` (menu), `rsqtr_recenter` (key), `rsqtr_holster`, `rsqtr_cigtake`, `rsqtr_ciglock`, `rsqtr_ciglight` (Controls),
  `rsqtr_ghostdemo:`, `rsqtr_mirrorshow:`, `rsqtr_mirrorhide`.
- **Its own that others listen to:** `rsqtr_nade` (`Melee/zscript/rsqml/twohand.zs:195`), `rsqtr_cigslowmo` (`SlowMo/zscript/rsqsm/clock.zs:400`), `RSQ_hs` (every mod with a hand-sync copy).
- **Only to itself:** `rsqtr_grip`, `rsqtr_turnstick`, `rsqtr_holster_off`, `rsqtr_draw`, `rsqtr_draw_off`, `rsqtr_whip`, `rsqtr_watchmove`, the other `rsqtr_cig...` and `rsqtr_zipflick`, `rsqtr_keybtn`, `rsqtr_keydoor`.

### 4.4 What it asks of others, and what happens without them

It loads and plays alone. Everything below is asked by name at run time.

| Asked of | For | Without it |
|---|---|---|
| Brutal Doom VR (`RSQ_BD22OffhandService`, `RSVR_Axes`, `RSQ_Mag_<gun>`, `RSM_LauncherService`, `rsg_rsq_nade`) | which gun an off-hand version belongs to; axes left; real magazines; launcher open | guns by their own names; no axe rule; plain ammo |
| Grenade (`RSQGN_*`, `rsqgn_replace_bd`), a weapon set's `RSQTR_NadeService` | which grenade the spot gives, its kind's color | Brutal Doom's `HandGrenades`, else no spot |
| FlashFlare (`RSQFF_Service`; events `rsqff_take`, `rsqff_back`) | the flares, the pocket's and the clip's places | no flare holster |
| Whip (`RSQWP_*`), QuestSaber (`UBQS_*`; `ubqs_dual_in`, `ubqs_dual_out`) | holsters and hung models | those places are off |
| Melee (`RSQML_DoorService`; `rsqml_door...`) | lifting a locked door with the keys | a raise of 0.12 m opens it (`keyring.zs:45`) |
| SlowMo (`rsm_pulse`, `RSQSM_Service`) | the smoke's slow motion, DOWN | the 80s moment still runs, at full speed |
| Glow In The Dark (`RSQGD_Service`) | Smoke Mayhem | no mayhem |
| Miniboss, Score, Gun Bonsai VR, Gun Cards | bosses, earned cigarettes, upgrades, the watch pose | those extras are missing |
| VR Service (`RSQVR_Service`) | short messages | the engine's own message line |

---

## 5. What runs when

`MAPINFO:3` registers 11 handlers. "Per place" is up to 13, "per gun" is each gun stored. **Mark:** what a rebuild could do instead.

| Part | How often | Over what | What for | Mark |
|---|---|---|---|---|
| `RSQTR_Rig.WorldTick` `rig.zs:2643` | every tic | see the rows below | the holsters | |
| - `ReconcileTick` `:1861` | every tic | every player x 14 places | lost guns, settled guns | **on change**, or 5 times a second |
| - `ShieldTick` `:1558` | every tic | every player x 14 places | drop what may never be holstered | **on assign, store and load** |
| - `TickLoadout` `:4633` | every tic | 8 players x 14 places, two texts each | carry to the next map | **on change** |
| - `AxeTick` `:1248` | every tic | every player | axes left | fine; one kept item pointer |
| - `DualCatch.Apply` `dualkey.zs:96` | every tic | every player, inventory search | Dual key | **only after the key** |
| - `body.Update` `body.zs:159` | every tic | you | which way the torso faces | needed every tic |
| - `Ghost.Avail` `ghost.zs:349` | every tic | 15 moves | which moves How To Play can show | **when the menu asks** |
| - `EmptyHand` `rig.zs:795` | every tic | everything you carry | which weapon is "empty hands" | **when what you carry changes** |
| - the hand loop `:2696-2825` | every tic | 2 hands x per place | which place each hand is in | needed; cheaper points (6.2) |
| - `DrawMarkers` `:4108-4282` | every tic | per place, per gun | rings, lights, arcs, guns, items | **place only what shows** |
| - - `ClutterSig` `:4074` | every tic | two walks over what you carry, one long text | did anything change? | **a counter that change bumps** |
| - - `Icon.Wear` `:4921` | per gun, model put back every 5 tics | per gun | undo Brutal Doom VR's voxel pass | **once** (8, step 5) |
| - - `Icon.Fit` `:4981` | every tic | per gun | size, angles, center | **once per gun and place**; only turning is left |
| `RSQTR_ThrowSampler` `throw.zs:547`, `:485`, `:509` | every tic, every hand event, every drawn frame | every player, both hands | gun throwing, **removed 12-14** | **delete** |
| `RSQTR_HandSync` `handsync.zs:64`, `:72`, `:109` | every tic, every drawn frame, every event | every player | the series' hand positions | keep; it must be per frame |
| `RSQTR_GCopy` `gestcopy.zs:116` | every tic | nothing unless asked | the watch pose | fine |
| `RSQTR_Cig` `cig.zs:434`, `:1021` | every tic | every player: up to two inventory searches | the ritual | **keep the pack's pointer; the rest only with one out or a hand near** |
| - `WorldThingDamaged` `smoke80.zs:335` | every hit a player lands on a monster | inventory search | Big Hits | **test a kept flag first** |
| - `InputProcess` `cig.zs:650` | every key | binds | a quick tap of Use | fine |
| `RSQTR_Keyring` `keyring.zs:260` | every tic | everything you carry | keys on the ring | **when a key is gained or lost**; swaying needs every tic |
| `RSQTR_Torso` `vest.zs:139` | every tic | torso, breath, helmet, mouth cigarette | the body | torso needed; helmet only with a mirror about |
| `RSQTR_MirrorBody` `mirrorbody.zs:117` | every tic | each layer of the held guns | copies only a mirror shows | **only with a mirror about** |
| - `LayerTable.Load` `mirrorbody.zs:40` | **every new map** | 514,642 bytes of text | sizes for those copies | **once a session** |
| `RSQTR_Mirror` `mirror.zs:475` | every tic | nothing unless a mirror is up | the Rig's mirror | fine |
| Hanging objects | the engine ticks each one, hidden or not | rings, lights, arcs, guns ... | | few enough; reuse, do not remake |
| `RSQTR_Buzzer.Tick` `body.zs:1051` | every tic for 40 tics | one new object per pulse | rumble | **one that stays** |
| Rule flash `rig.zs:1376-1457` | 35 tics | 1 picture + 24 glow copies, made and destroyed each time | assigned / refused | **reuse** |
| Smoke, sparks `cig.zs:1518-1595` | every 3rd tic in flight, every 2nd lying | new object each | | lighter kind (choice B) |
| HUD drawing | none | | | right |
| Per pixel | see-through rings, lights, glow; the torso while it fades | your view | | 9.2 |

### What was measured

| What | ms a tic | Where and when | Source |
|---|---|---|---|
| The main handler (`RSQTR_Rig`), fight / idle | 0.71 / 0.66 | Linux rig, 2026-12-03, after the settings keeper | `TestRig/proftool/README.md:186` |
| - of which `DrawMarkers` | 0.3 | same | `:191` |
| - of which `Ghost.Avail` | 0.08 | same | `:191` |
| The same handler, fight | 0.96 | the owner's PC, 2026-11-27 | `:68-69` |
| `MirrorBody` | 0.17 steady; 0.6 to 0.8 averaged over the first seconds of a map, which was its table loading | the owner's PC, 2026-11-27 | `:82` |
| Every mod's reaction to one object being made | 0.0295 | Linux rig, 2026-12-03, 100 monsters | `:142-143` |
| Share of play time | 3.4% | after the structure lane, 2026-12-21, in a fight | `CODE_READ_LANE_HANDOFF.md`, section 4 |

The two machines and the dates cannot be compared with each other. **No breakdown exists for today's code** (9.1).

---

## 6. Against the engine

### 6.1 Does it right (keep these)

| What | Survey |
|---|---|
| Moves hung things with `SetOrigin(pos, true)`, so they glide between tics (`rig.zs:4151`) | 06 §3 |
| Stands down when the headset is not driving the hands (`rig.zs:2664`) | `_BASELINE_FACTS` §1a |
| Sends each press as an event, and acts on it on every machine (`rig.zs:882`) | 22 §6.1 |
| Per-hand rumble through `A_QuakeEx` with no damage and no camera shake (`body.zs:1063`). *Survey 06 §5 calls this impossible; 99 §1a corrects it.* | 99 §1a |
| Hung things do not collide and are not in the collision grid (`rig.zs:4840`) | 13 §3.2 |
| Borrows a gun's own model with `A_ChangeModel` (`rig.zs:4944`) | 12 §2 |
| Mirror-only parts use the engine's mirror flags (`vest.zs:287`) | 16 §12 |
| Measures hands from the eye the PC renderer used (`handsync.zs:77-83`) | 27 §3.6 |
| Services by name, so every mod still loads alone | 15 |

### 6.2 Does by hand what the engine does

| By hand | What the engine offers | Survey and source |
|---|---|---|
| After a load, walks every object in the map to delete saved rings and guns (`rig.zs:4646-4654`) | The flag `+NOSAVEGAME`: they never enter the save. Nothing in this mod uses it. | 23 §4.4; engine `thingdef_data.cpp:416` |
| Holds which gun is where as **text**, and searches for it again each tic (`Content`, `GunFor`, `Dedicated`, `MainOf`: `rig.zs:1774`, `:1819`, `:1064`, `:1970`) | A pointer to the gun. The engine clears it by itself if the gun is destroyed. | 14 §4 |
| `Dedicated` turns four texts into classes on each call (`rig.zs:1064-1072`). `ShieldTick` calls it twice for each filled and assigned gun holster, so **48 such searches a tic** with all six full, to answer a question that never changes for a class | Ask once per class and keep it; `RSQTR_Kinds` already does so for other questions (`rig.zs:4816-4834`) | rulebook, section 1 |
| Re-reads its settings every tic (`rig.zs:383-407`) | A setting can call a script when it changes (`handlerClass`) | 24 §7; engine `d_main.cpp:1718` |
| Works out each gun's three angles and center from nothing every tic (`rig.zs:4981-5015`, `fit.zs:77-94`) | Nothing needed. Turning the body only adds to the first angle (`fit.zs:75-76` gives the order), so all of it is fixed per gun and place, except one turn of the center. | |
| Each of 13 points works out head, neck, scale and units again (`body.zs:574-595`, `rig.zs:565`), once for the hands and again for the drawing (`rig.zs:2726`, `:4111`) | One frame of the body a tic; then a point is a few multiplications | |
| Smoke and sparks as full objects | `VisualThinker`: a flat picture with no collision, and no mod reacts to it being made | 17 §4 |

### 6.3 Fights the engine

| Fight | What is true | Survey and source |
|---|---|---|
| **Holsters are objects in the map**, moved 35 times a second | They draw about one tic behind your body. No script can move an object per frame. A rebuild cannot fix this; it should not be blamed for it either. | 06 §5, a wall |
| **The stored gun's model is put back every 5 tics** (`rig.zs:4923-4929`) | Because Brutal Doom VR's voxel pass takes it off again (`src/zscript/rsq/voxels.zs:209-216`). Two of our own mods are fighting. | 12 §2 |
| **Grips are read as raw key numbers** (`rig.zs:841-866`) | Those numbers move with three engine settings. With the engine's defaults the main grip is a shift key and sends **nothing**, and while it is held the off grip sends nothing either. The README asks for Secondary Button Mappings Off, which cures both. | 21 §9.3; engine `gl_openvr.cpp:1631-1634`, `:1944-1947`, `:2041-2044`, `:2091-2094`, `hw_vrmodes.cpp:118-119` |
| **The off grip also steadies the main gun** within 0.5 m | The engine does this on the same press; the Rig waits it out (feature 12). Handled well. | 27 §7; engine `gl_openvr.cpp:1714-1727` |

---

## 7. Faults found (reported, not fixed)

### Settings and leftovers

1. **The flare holster's new default never reached older configs.** It moved on 2026-12-16 (`CVARINFO:68`) with no settings-version step; the last step is 21 (`rig.zs:3405-3412`). An older config keeps -0.12 / 0.34 / -0.88. That then counts as "moved by hand", so in a seated profile the flare
   does not come to the lap either (`rig.zs:423`). (Choice E.)
2. **Settings that do nothing:** `rsqtr_saber_hip` (read by nothing), `rsqtr_yield_shield` (its one reader is never reached, `hooks.zs:51-54`). `rsqtr_markers` 2 acts as 1 (`rig.zs:3866`). A settings step still looks for `rsqtr_pairs`, which no longer exists (`rig.zs:3174`).
3. **The gun-throw tracker is dead.** `throw.zs` is 973 lines, running every tic, on every hand event and in every drawn frame. Only `MAPINFO:3` names it; other mods' copies of the same code look for it by a built name and pass over it when it is missing. Gun throwing went on 2026-12-14 (`rig.zs:1766`).
   It is safe to remove: its other job, sending hand positions, always stands down for `RSQTR_HandSync`, which this mod carries (`throw.zs:523-529`).
4. **The ShieldSaw's shoulder is dead.** `SawSlot` returns -1 on its first line (`hooks.zs:49-51`), so the mount, its state and its press can never happen (`hooks.zs:52-94`; `rig.zs:3532-3553`, `:1571-1577`), yet the question is still asked every tic (`rig.zs:1571`, `:1871`), and ShieldSaw still asks for it every tic too (`ShieldSaw/zscript/ssq/state.zs:217-231`).
5. **More code with no user:** `RSQTR_ZippoProp` (`cig.zs:1453`), `HasGrenadeWeapon` (`rig.zs:1733`), `NadeInHand` (`rig.zs:4441`), `STEADY_RANGE` (`rig.zs:222`), `ResetEvery` in the shared menu code (`rsmenu.zs`), and `lastPair`, which is written and carried and decides nothing.

### Possible

6. **Stored guns may blink for one tic after every save.** After a save with a picture the engine drops the "headset drives the hands" flag for a tic (survey 27 §4.4), and the Rig then hides everything (`rig.zs:2664-2670`). By reading only.
7. **The keyring and the cigarette do not check that flag** as the Rig does (`keyring.zs:265`, `cig.zs:440`), so in the same tic they use whatever the hand fields hold.

### Words that are out of date

8. `README:202` says Lit Through Slow Mo is On; it is Off (`CVARINFO:105`). `README:228` gives the grenade spot's size as 0.11; it is 0.16. `README:52` says the places stay where they are when you look around; since 12-16 the torso follows your head, and that row is missing.
    The menu's tip for Grenade Spot says "behind the main hip" (`MENUDEF:109`); it has been on the front of the belt since 12-15. `smoke80.zs:3` says all parts are On; one is Off.

---

## 8. How to rebuild it

**The shape in one sentence:** keep what is true, change it when something happens, and each tic only move what can be seen.

### Four pieces instead of eleven

| Piece | Lives | Does |
|---|---|---|
| **Facts** (a Service) | the whole session | For each weapon class, once: dedicated, its main version, its row in the gun table, model, frame, fixed angles and center per place. Both tables, read once. Settings as plain numbers. Answers the questions of 4.1. |
| **State** (level handler, in the save) | the level | For each player: what each holster owns and holds, the last draws, a change counter. Changed only by events, by taking or losing an item, and by a slow check. |
| **Body** (local) | the level | One frame a tic: eyes, neck, heading, scale. Then 13 points. Then which place each hand is in. |
| **Show** (local) | the level | A fixed set of hung objects, made once and reused, that are never saved. Moves only what shows. |

The cigarette, the keyring and the Rig's mirror stay as separate parts that sleep until something wakes them. `RSQTR_HandSync` stays exactly as it is.

### The steps, in order of gain

| # | Step | Gain | Risk |
|---|---|---|---|
| 1 | **Draw only what shows, from one body frame.** Work out the body once, not 26 times a tic. For a place with no hand near: no ring, light or arc work. For a stored gun: keep its size and two of its angles, and each tic set only its spot and heading. | **Expected**, the largest. The drawing part was **measured** at 0.3 of the Rig's 0.71 ms a tic (Linux rig, 12-03). | Medium. The numbers must match: run old and new side by side and compare every place, as was done on 12-03. |
| 2 | **State on change.** Gun pointers instead of names. `ReconcileTick`, `ShieldTick`, `TickLoadout`, `EmptyHand` and `ClutterSig` run when the change counter moves, with a full check a few times a second as a safety net. | **Expected.** The idle cost is **measured** at 0.66 against 0.71 in a fight, so most of the Rig is this kind of work. | **Highest.** Brutal Doom and the weapon sets take and swap guns without telling anyone. Each holster must still check cheaply, each tic, that its gun exists and is yours. Features 8, 10, 11 and 12 are the test list. |
| 3 | **Remove what nobody uses:** the throw tracker, the ShieldSaw's shoulder, `Ghost.Avail` every tic. | `Ghost.Avail` **measured** at 0.08 ms a tic (Linux rig, 12-03). The rest **expected**; never timed alone. | Lowest. **Do this first.** |
| 4 | **Mirror copies only when a mirror is about:** the Rig's mirror is up, or the map has one. | `MirrorBody` **measured** at 0.17 ms a tic (his PC, 11-27). **Expected** to go on maps with no mirror. | A mirror can be a wall (engine `hw_walls.cpp:1346`), a shiny floor or ceiling (`p_lnspec.cpp:3473-3474`), or be made by a script mid-map. Look once at the start, and again now and then. Miss one and your guns are missing from it. |
| 5 | **End the fight over stored guns.** Brutal Doom VR's voxel pass skips the Rig's gun object, and the Rig puts the model on once. | **Expected**, small; per gun | Both repos must change. With an older Brutal Doom VR the 5-tic repair has to stay. |
| 6 | **Tables once a session.** Keep `RSQTRLAY` and `RSQTRFIT` in the Service. | **Measured** as 0.6 to 0.8 ms a tic averaged over the first seconds of each map (his PC, 11-27). **Expected** to happen once instead. | Low |
| 7 | **Stop making and destroying objects.** One rumble object that stays. The rule flash's 25 kept. Smoke by the lighter kind (choice B). | Every mod reacting to one new object was **measured** at 0.0295 ms (Linux rig, 12-03), and a flash makes 25 in one tic. **Expected**: fewer small hitches. | The first refusal must not hitch: make the 25 at map start. Buzzes that overlap must still add up. |
| 8 | **Settings when they change,** by the engine's change hook. | **Expected**, small; the keeper already took most of it | `user` settings live twice, and the hook sees only the local one (survey 24 §7.1). Needs a test compile (9.4). |
| 9 | **Keep local things out of the save:** `+NOSAVEGAME` on every ring, light, stored gun and body part, and drop the map-wide clean-up after a load. | Not frame time. **Expected**: smaller saves and less to do on a load. | Low. Saves made before it still hold the old objects, so the clean-up must run for those. |

**Order of work:** 3, 9, 6, 4 first: small, separate, easy to prove. Then 1. Then 2, alone, with the old mod still in the rotation. Then 5, 7, 8.

### What it adds to the start-up

Counted from the files: 13,928 lines of script. `RSQTRLAY.txt` 514,642 bytes, `RSQTRFIT.txt` 7,129. 54 model blocks in `MODELDEF`, 24 of them for the ammo arc alone (12 lengths in 2 colors, one file per length). Ten pictures of 1024 x 1024 for the torso and helmet (choice C).
Eight detailed guns used only in plain Doom, from 6,445 to 30,197 triangles (choice D); those files are 3.1 MB. The load gains from any of these are not known.

### Things a rebuild must not lose

- All 147 names, their kinds and defaults (section 3), and `rsqtr_cfgver` at 21 with its steps (`rig.zs:3159-3413`): a player coming from an old version still needs them.
- Every request, event and class name in section 4.
- **Old saves.** A save that holds a class which no longer exists does not load at all (survey 23 §1, fact 4). Today's saves hold all six level handlers (`RSQTR_Rig`, `_Cig`, `_Keyring`, `_Torso`, `_Mirror`, `_MirrorBody`), the items
  (`RSQTR_CigWeapon`, `_ZippoWeapon`, `_CigPack`, `_DualCatch`, the three smoke powers) and every hung object (rings, lights, stored guns, torso, helmet and the rest). Where the new shape drops one, an empty class of that name must stay.
  The throw tracker is the exception: it lasts the session, is never saved, and can go completely.
- The feel: the numbers in features 34, 28 and 47 are the owner's.

---

## 9. Not known

| # | What reading could not settle | The one test |
|---|---|---|
| 1 | What each part costs **today**. The breakdowns are from 11-27 and 12-03, before the structure lane's work. | `tools/costrig/prof4.py` on the current Rig alone, hands tracked, once idle and once in the fight. **Do this before step 1**, so there is a "before". |
| 2 | What the Rig costs the **graphics card**: the fading torso, see-through rings, stored guns. No measurement was found. | On his PC, looking down at the belt, the same spot three times: as it is; with Torso Off; with Show Stored Guns and Holster Rings Off. |
| 3 | Whether stored guns blink after a save (7.6) | Record the headset view, look at a hip, quicksave. |
| 4 | Whether the change hook works for `user` settings as the survey reads it | A ten-line test pack with one `user` setting and a hook. |
| 5 | How often a gun changes hands with nobody telling the Rig (this decides how slow step 2's safety check may be) | Log every `T_RECONCILE` line through an evening's play with Messages On. |
| 6 | Whether shiny floors and script-made mirrors are in any map he plays (step 4) | A one-off list over his map packs: mirror lines and `Sector_SetPlaneReflection`. |

**Read in full:** every script of the mod, `CVARINFO`, `MENUDEF`, `MAPINFO`, `KEYCONF`, `GLDEFS`, `SNDINFO`, `TRNSLATE`, and `README`. **Only skimmed:** the end of `MODELDEF`. **Not read:** `language.rstips` (made from the menu tips), `CREDITS`, `docs/`.

---

## 10. Parked for 3.0 on REMA (online play)

Not in scope now, and none of it can happen in single player (survey 22 §7.4). Written down so it is not found twice. By reading only.

1. **Making an object on one machine rolls the shared dice.** The engine rolls `SpawnActor`, one of the four random numbers all machines must agree on, for every object whose class does not set `FloatBobPhase` (engine `p_mobj.cpp:4823`, `:4933`; the
   check at `g_game.cpp:1230-1237`). The Rig makes its rings, lights, stored guns, torso and buzzes on one machine only (`rig.zs:2655`, `:4147`, `:4261`; `body.zs:1037-1040`), and none of its classes set it. The survey does not mention this. Setting
   `FloatBobPhase 0` in each local-only class would stop it. The other mods need the same look.
2. **The saber's side comes from the local machine's handedness** (`body.zs:607-612`) inside code every machine runs (`rig.zs:626-632`).
3. **The flicked cigarette starts from hand and head positions only its owner's machine has** (`cig.zs:1182-1206`), and what lands draws monsters (`cig.zs:1562-1595`).
