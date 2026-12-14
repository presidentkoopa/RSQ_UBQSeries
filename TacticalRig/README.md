<p align="center"><img src="../design/readme_art/mods/tacticalrig_title.gif" alt="RSQ Tactical Rig"></p>

# RSQ Tactical Rig

Your guns hang on your body. Six holsters (both hips, both sides of the chest, over each shoulder) each hold the one gun you put there, and each hand holsters and draws for itself: the off hand with its grip, the main hand with its grip or Use (A). With RSQoopaControls (and QuestZDoom's own default) the main hand's grip, the right grip for a right-handed player, is the engine's modifier: QuestZDoom sends no key for it, so no mod can see it, and the main hand holsters and draws with Use (A) at the holster. The off hand's grip always works. The belt carries a grenade spot, your keys on a ring and an ammo pouch, and there are spots for the saber, the whip and the flare when those mods are loaded. You wear a torso the holsters sit on, and a pocket of cigarettes on the left shoulder strap.

<a name="how-to-play"></a>
## How to play

"Grip" is the hand's grip button. The main hand's grip reaches the rig only with QuestZDoom's Secondary Button Mappings off (Options > VR Options, VR Controls); with it on, as RSQoopaControls and the engine have it, that grip is the engine's modifier and sends no key, so the rows that need the main grip say so, and the main hand uses Use instead. "Use" is the Use button. A "place" is any of the rig's spots on the body. Distances are for a standing player of average height, measured from your eyes (Rig Anchor: Your Eyes, the default); Measure Height scales them to you, and Rig Height moves the whole rig up or down.

| Do this | What happens | Needs |
|---|---|---|
| Bring a hand near a holster: a hip, either side of the chest, over a shoulder | A wire ring shows there if a grip by that hand would do something. The nearest such ring is bright, the others faint. With the hand inside, the ring changes color and grows, and that hand ticks once | Holster Rings: On (default) |
| Hold a gun in the main hand inside an empty holster and squeeze its grip, or press Use | The gun goes in and the holster becomes that gun's own (the first time, the ring flashes and the gun's picture shows over it). The hand goes to its fist. One pulse and a holster sound | Grip Holsters: On (default) for the grip, Use Holsters: On (default) for Use; the hand must have been inside 3 tics (Press Delay); main grip: Secondary Button Mappings Off (engine) |
| Put the empty main hand in a full holster and squeeze its grip, or press Use | That gun is drawn into the main hand. One pulse and a draw sound | Grip Holsters: On, Use Holsters: On (defaults); main grip: Secondary Button Mappings Off (engine) |
| Squeeze the off hand's grip in a holster | The off hand does the same for itself: a gun it holds goes in, an empty off hand draws the holster's gun into the off hand. Holster with one hand and draw with the other to move a gun across | Grip Holsters: On (default) |
| Press Use with only the off hand in a place | Nothing: Use (A) is the main hand's alone. The off hand uses its grip | |
| Squeeze a grip with that hand in no place | Nothing from the rig. The rig never eats the grip key, so the game keeps whatever else the grip does | |
| Put a gun that has its own holster into another gun's full holster | At once, your gun goes home to its own holster (a streak of light runs to it) and the gun that was in this holster comes to your hand | Quick Swap: On (default) skips the press delay; main grip: Secondary Button Mappings Off (engine) |
| Put a gun that has no holster into another gun's full holster | At once, that holster's gun comes to your hand. Your gun leaves the hand and stays carried, in no holster | Swap At Holster: To Wheel (default); Quick Swap: On (default); main grip: Secondary Button Mappings Off (engine) |
| Put a gun that has its own holster into a different, empty holster | It goes home to its own holster (the streak of light) and the hand goes to its fist | Main grip: Secondary Button Mappings Off (engine) |
| Put a gun that has no holster into an empty holster that belongs to another gun | It takes that holster over: the holster is now this gun's, the ring flashes and shows its picture, and the other gun has no holster | Main grip: Secondary Button Mappings Off (engine) |
| Squeeze a grip with an empty hand in an empty holster | Refused: a double pulse and Doom's "use failed" sound. Nothing is drawn | Main grip: Secondary Button Mappings Off (engine) |
| Switch away from a gun that has a holster (a key, a wheel, next weapon) so it is in neither hand | After 10 tics it is back in its own holster, if that holster is empty | |
| Take a holstered gun into a hand some other way (a key, a wheel) | After 3 tics the holster shows empty. It is still that gun's | |
| Squeeze a grip just after your hand slipped out of a shoulder holster (within 10 tics) | The press still counts at that shoulder | Main grip: Secondary Button Mappings Off (engine) |
| Bring a hand near a full holster | A small light sits in the ring: green with half a magazine or more, yellow when low or needing a reload, red and pulsing when empty. An arc round it shows how full the gun is | Ammo Light: On (default); the ring must be showing |
| Look at a holster with a gun in it | The gun hangs there: muzzle down at the hips, across the chest, on your back over the shoulders | Show Stored Guns: On (default); a gun the rig has measured |
| Squeeze either hand's grip, or press Use with the main hand, at the grenade spot: a pouch on your belt behind the off hand's hip (seated: beside the waist on the main hand's side) | The hand grenade comes to the hand that pressed. RSQ Grenade's grenade goes to the off hand when the off hand grips, and the main hand keeps its gun. Brutal Doom's grenade, or another game's, always comes to the main hand. RSQ Grenade's grenade also comes to the main hand when the off hand holds a lit flare, the ShieldSaw or the Zippo, or when the main hand's gun is two-handed. Only one grenade is ever out. With none left: refused. A grenade stands upright in the pouch while you have one. With a hand near, the spot's light sits on top of the grenade: green two or more, yellow one, red none (a refused press flashes it) | Grenade Spot: On (default); a hand grenade weapon loaded (Brutal Doom's, or RSQ Grenade's) |
| Squeeze a grip at the grenade spot with the grenade in the main hand | The gun you held before comes back | Grenade Spot: On (default); main grip: Secondary Button Mappings Off (engine) |
| Squeeze either grip (or press Use with the main hand) at the grenade spot with the grenade in the off hand | The grenade goes back, and the off hand gets back what it held. When the off hand throws its last grenade, it also gets back what it held | Grenade Spot: On (default); RSQ Grenade |
| Look down at your belt, to the off hand's side of its front | The keys you carry hang on a steel ring there, up to eight, and sway as you move | Keyring: On (default) |
| Squeeze the main hand's grip, or press Use, at the pocket on your left shoulder strap, under the collarbone at the outside of your chest, 21 cm left of your middle and 33 cm under your eyes (on the right for a left-handed layout) | A cigarette is in the main hand and a Zippo in the off hand. The pocket holds one fewer. With none left: a weak tick | Cigarettes: On (default); main grip: Secondary Button Mappings Off (engine) |
| Squeeze the main grip at the pocket with the cigarette in that hand | It goes back in the pocket and both hands get back what they held | Cigarettes: On (default); main grip: Secondary Button Mappings Off (engine) |
| Press Use with the cigarette at your lips (from the lips to just under the chin), or within a third of a second of leaving there | It goes in your mouth and stays, and the main hand has its gun back. Coming into reach gives a glow at the tip, a tick and a soft sound | Cigarettes: On (default) |
| Press Use with the cigarette in the hand, anywhere else | It is flicked away and used up | Cigarettes: On (default) |
| Press Use at a door, a switch or a holster while a cigarette is out | Nothing: Use is the cigarette's until the ritual ends | Cigarettes: On (default) |
| Press the off hand's fire with the Zippo away from the cigarette's tip | The Zippo flicks open and lit, or shut | Cigarettes: On (default) |
| Press the off hand's fire with the Zippo's flame at the tip of the cigarette in your mouth | It lights. You smoke for 2 seconds, then it flicks out of your mouth and you exhale. RSQ SlowMo is asked for 15 seconds of slow time at 25% speed | Cigarettes: On (default); Smoke Slows Time: On (default) and RSQ SlowMo for the slow time |
| Press Use while smoking | It flicks out now. The slow time starts the same way | Cigarettes: On (default) |
| Squeeze the main grip at your mouth with an unlit cigarette in it | It comes back out into the main hand | Cigarettes: On (default); main grip: Secondary Button Mappings Off (engine) |
| Leave a cigarette unlit in your mouth for 7 seconds | It drops and is used up. No slow time | Unlit Goes Away: On (default) |
| With a cigarette out, press a key bound to next weapon, previous weapon, a slot or switch hands, pick from a wheel, or squeeze a grip in a holster | The ritual ends at once. Unlit, it goes back in the pocket. Lit, it counts as smoked and the slow time starts. Then the switch or the holster press is carried out; next and previous step from the gun you held before the cigarette | Cigarettes: On (default) |
| Flick a smoked butt onto the floor | It smoulders there for 10 to 30 seconds and monsters near it go for it | Cigarettes: On (default) |
| Hold both hands against your chest (about 12 cm in front of and 30 cm under your eyes) for 0.4 seconds, with no grip, Use or fire held | The torso, and every place on it, turns to where your head faces. A soft click and a tick in both hands | Recenter by Hands: On (default) |
| Press Recenter Torso (no key by default) | The same recenter | |
| Turn with the stick, snap or smooth | The torso and its places turn with you, exactly | |
| Look around or nod without turning your body | The places stay where they are. A nod does not slide them forward | Hang From Neck: On (default) for the nod |
| Turn your real body in the room and keep your head more than Body Turn Angle off the torso (default 30 degrees) for Body Turn Delay (default 0.5 seconds; about a quarter second when both controllers turned with your head), with no hand in a place or reaching far to the side, and not looking down. A glance aside never turns it | The torso eases round to your head | Torso Follows Room: On (default), Follow Sooner With Hands: On (default) |
| Stand still for 2 seconds the first time you play | Your eye height is measured and the whole rig is scaled to you (between 70% and 130%) | Standing; height not measured yet |
| Choose Measure Height on the rig's page while standing straight | The same measurement, on demand. A message gives the height, the scale and how high the shoulder holsters now sit | |
| Look down at yourself | You wear a torso. The marine's is green, blue with blue armor. Under 35 health a red copy breathes over it. It is solid looking ahead and fades as you look down past 10 degrees, to Torso Fades To (default 0.2) by 35 degrees. The fade follows your head's real pitch (a drift in the game's pitch is corrected while you aim) | Torso: On (default), Torso Style: Doom Marine (default), Torso Fades: On (default) |
| Stand at a mirror in a map | You see the torso, a helmet, and copies of what your hands hold. The sprite marine is hidden there | Torso: On (default), Helmet: On (default) |
| Hold a gun in the main hand for 2 seconds, before you have ever holstered one by hand | "Holster Weapon" shows on screen, a free holster's ring lights, and for the first 2 seconds a faint ghost hand moves from your hand to it and back. It is gone for good once any gun goes into a holster by hand, or after 20 seconds of showing | Brutal Doom 22 VR Reloaded for the ghost hand's model; without it only the words and the ring |
| Play the first map for about 10 seconds | Once ever: "Holsters in the wrong place? Bring both hands to your chest." | Recenter by Hands: On (default) |
| Put a hand in and out of the same place three times in 6 seconds without pressing | That place's ring shows at full strength for 3 seconds, at most three times a map | |
| Start a map, respawn or load a save | The torso starts facing where your head faces | |
| Go to the next level | Each holster keeps its gun and its owner. A holster shows a gun only while you still own it | Keep Between Levels: On (default) |
| Die | Every ring, stored gun and light is hidden until you live again. A cigarette that was out is gone | |
| Choose Save or Load for one of the four holster profiles | Save writes every place's position and size and makes that profile the one in use. Load reads them back. The rings take the profile's color: blue, orange, purple or yellow | |
| Press Reset All and answer yes | Every setting on both pages goes back to its default, and the profile in use goes back to Standing A: blue rings, every place at its standing default. The four saved profiles are kept | |
| Press Use (A), or squeeze the main grip, at the spot just below the main hand's hip | The saber is drawn into the main hand, or put back. The off hand there is refused | RSQ Saber; the main grip only with Secondary Button Mappings Off (engine) |
| Squeeze the off grip at the spot just below the off hand's hip | The second saber comes out into the off hand, or goes back. The main hand there is refused | RSQ Saber, with its second saber allowed |
| Squeeze a grip, or press Use with the main hand, with a saber in the hand at an empty gun holster | The saber goes to its own spot instead | RSQ Saber; the main grip only with Secondary Button Mappings Off (engine) |
| Press Use (A) with the main hand, or squeeze the whip hand's grip, behind and outside the main hand's saber spot | The whip is drawn, or put away. The other hand there is refused. A whip put at an empty gun holster goes to its own holster | RSQ Whip; Whip Holster: On (default); the main grip only with Secondary Button Mappings Off (engine) |
| Squeeze the off grip behind and outside the off hand's saber spot | An unlit flare comes up into the off hand. With an unlit flare in the hand, it goes back. With no flares: refused | RSQ FnF; Flare Holster: On (default) |
| Squeeze the off grip at any place with a lit flare in the off hand | Refused, everywhere | RSQ FnF |
| Squeeze a grip in the ammo pouch, beside the buckle on the off hand's side | Nothing from the rig. The pouch eases up to 3.5 cm toward the off hand as it comes near | Brutal Doom 22 VR Reloaded; Ammo Pouch: On (default), Pouch Reaches Out: On (default) |
| Squeeze the main grip at the keyring, hold it, and touch the keys to a locked door | The keys are in that hand while the grip is held. The door is used through the game's own lock check: it opens if you have the key | Keys Open Doors: On (default Off); a key carried |
| Hold the off grip at the keyring, bring the keys within 25 cm of a locked door and press the off hand's fire | The door is used the same way. The off hand's weapon does not fire while it holds the keys | Keys Open Doors: On (default Off) |
| Holding the keys in the off hand at a locked door, hold the off hand's alt fire and raise the hand 12 cm | The door is used. With RSQ Melee the door lifts with your hand instead | Keys Open Doors: On (default Off) |
| Press a grip with that hand swinging at 2.2 meters a second or more (the series' one throw: its fastest 2 tics of the last 8), outside every place | The gun in that hand is thrown at 3 times the hand's speed less a little for its weight (at most 30 m/s), along the arm bent a little toward where the hand points, no steeper than 40 degrees, your own movement added, falling at 0.35 of Doom's gravity; a monster you can see within 12 degrees of the throw turns its heading. It lands as a pickup. Its holster is freed, and the hand goes to its fist | Throw Guns: On (default Off); main grip: Secondary Button Mappings Off (engine) |
| Press Use with the main hand swinging that fast, outside every place | The main hand's gun is thrown the same way | Throw Guns: On and Throw With Use: On (both default Off) |
| Hit a monster with a thrown gun within 2 seconds of the throw | It is hurt by the gun's size and speed (1 to 60), flinches, freezes for 3 tics and is shoved. The gun drops off it | Throw Guns: On (default Off); Thrown Guns Hurt: On (default) |
| Put any gun into another gun's full holster | That holster's gun comes to your hand and your gun goes in: the holster is now your gun's, and the other gun has none | Swap At Holster: Take Holster (default To Wheel) |
| Hold the watch check pose with a hand and press Use | That hand's gun moves to the other hand. A gun in the other hand comes back the other way | Move Gun at Watch: On (default Off); no hand in a place |
| Play sitting down | The rig hangs from your seated eyes, not your standing eyes | Seated: On (default Off) |
| Load or save a seated profile (Seated A or B) | The hips and the belt spots that were never moved sit higher and further forward. Once ever: "Seated: your hip and belt spots sit higher and forward." | A seated holster profile |
| Squeeze a grip, or press Use, in a place, carry it and let go | The place moves with your hand and stays where you let go. A message gives its new position. Nothing is holstered or drawn while this is on, and every ring shows | Move Holsters by Hand: On (default Off); main grip: Secondary Button Mappings Off (engine) |
| Turn Move Holsters by Hand on | A mirror stands one meter in front of you: your front and your back side by side, with the torso, every ring, what each place holds and your two hands | Mirror: While Moving (default); Always shows it all the time |
| Bring a hand near a full holster | The gun's rounds show as a small number at the ring's far edge from you, facing you | Ammo Count: On (default Off) |
| Put a gun into another gun's full holster with Quick Swap off | The same swap, after the press delay | Quick Swap: Off (default On) |
| Turn your head and both hands together, or hold your head turned | The torso turns with them at once (Head and Hands Turn), or eases round after the Body Turn Delay once past the Body Turn Angle (Torso Catches Up) | Head and Hands Turn: On or Torso Catches Up: On (both default Off) |
| Squeeze the off grip at the off shoulder holster with RSQ ShieldSaw's saw mounted there | Saw on the shoulder: it comes into the off hand. Saw in the off hand: it goes back to the shoulder. Saw thrown: refused. Use there does nothing for the saw | RSQ ShieldSaw, its saw mounted from RSQ Wheel's holster assignment screen; Shoulder for Shield: On (default) |

## Keys

<!-- GEN:keys -->
Options > Customize Controls > RSQ Tactical Rig

| Key | Default bind | Command |
|---|---|---|
| Recenter Torso | none | `rsqtr_recenter` |
<!-- /GEN:keys -->

## Options

<!-- GEN:options -->
Options > Radiant Silvergun Options > RSQ Tactical Rig

| Option | Default | What it does |
|---|---|---|
| **Holsters** | | |
| Tactical Rig | On | Turns the whole tactical rig on or off. |
| Holster Reach | 1 (0.5 to 2) | Scales how big every holster's reach is. |
| Holster Rings | On | Shows a ring round a holster when your hand comes near it. |
| Grenade Spot | On | A grenade pouch on your belt behind the off hip: grip it for a hand grenade. |
| Ammo Pouch | On | Hand reloads take ammo from the pouch on your belt only; off lets you grab ammo anywhere. |
| Show Stored Guns | On | Shows the guns stored in your holsters on your body. |
| Throw Guns | Off | Grip with your hand swinging fast to throw the gun in it. |
| **Body** | | |
| Seated | Off | You play sitting down: the rig hangs from your seated eye height. |
| Measure Height | (button) | Measures your eye height so the holsters fit your body. |
| Rig Anchor | Your Eyes | What the standing rig hangs from: your eyes (the default), your measured height, or the game's fixed view height (the old way). |
| Rig Height (m) | 0 (-0.3 to 0.3) | Raises or lowers the whole rig, every holster and the torso together. |
| Rig Length | 1 (0.8 to 1.2) | Stretches the rig below the chest: the hips and belt go lower or higher while the shoulders stay. |
| Torso | On | Wear a torso that the holsters sit on. |
| Torso Style | Doom Marine | Which torso you wear. |
| Cigarettes | On | A pocket of cigarettes on your left chest; smoking one can slow time. |
| **Setup** | | |
| Move Holsters by Hand | Off | Move the holsters with your hands: grip one, carry it, let go. |
| Mirror | While Moving | A mirror in front of you, while moving holsters or always. |
| Test and Debug | (page) | Opens the rarer switches, holster profiles, positions, numbers and the debug log. |
| Reset All | (button) | Puts every RSQ Tactical Rig setting on both pages back to its default, the profile in use too (Standing A). |

<details><summary>RSQ Tactical Rig: Test And Debug (127 rows)</summary>

| Option | Default | What it does |
|---|---|---|
| **Holsters** | | |
| Grip Holsters | On | The grip buttons draw and holster guns. |
| Use Holsters | On | The Use button draws and holsters guns too. |
| Quick Swap | On | A gun in your hand at a full holster swaps at once, with no press delay. |
| Swap At Holster | To Wheel | Your gun at another gun's holster: that gun comes to your hand and yours goes into the wheel or takes that holster. |
| Keep Between Levels | On | What each holster holds is kept from level to level. |
| Move Gun at Watch | Off | Use during the watch check moves that hand's gun to the other hand. |
| Hang From Neck | On | The holsters hang from your neck, so a nod does not slide them. |
| Haptics | On | The controllers buzz on holster actions. |
| Messages | Off | The rig's short messages on screen, and its debug lines in the console. |
| **Spots** | | |
| Show Grenade | On | A grenade hangs at the grenade spot while you have one. |
| Whip Holster | On | The whip has its own holster on your main hand's hip. |
| Flare Holster | On | Flares have their own holster on your off hand's hip. |
| Pouch Reaches Out | On | The ammo pouch eases toward your off hand as it comes near. |
| Show Ammo Pouch | On | The ammo pouch is drawn on your belt with a light for the gun's reserve. |
| Holsters Ride Up | On | While slow motion holds the view low, the holsters under your head squeeze up above the floor. |
| Shoulder for Shield | On | The ShieldSaw can be mounted on the off shoulder holster. |
| Keyring | On | The keys you carry hang on a ring on your belt. |
| Keys Open Doors | Off | Grip the keyring to take the keys and touch them to a locked door to open it. |
| **Stored Guns** | | |
| Stored Gun Size | 1 (0.25 to 3) | Size of the guns shown in your holsters. |
| Ammo Light | On | A full holster shows its gun's ammo as green, yellow or red. |
| Ammo Count | Off | A full holster shows its gun's rounds as a small number. |
| Gun Length (m) | 0.25 (0.1 to 0.6) | Length every stored gun is drawn at. |
| Back Gun Length (m) | 0.7 (0.3 to 1.2) | Length of a gun stored over your shoulders on your back. |
| Gun Turn (deg) | 0 (-180 to 180) | Turns every stored gun, for a pack whose models face another way. |
| Flip These Guns | (blank) | Weapon class names shown turned round. |
| **Gun Throwing** | | |
| Throw With Use | Off | Your main hand also throws on a Use press with a fast swing. |
| Thrown Guns Hurt | On | A thrown gun that hits a monster hurts and staggers it. |
| Thrown Gun Damage | 1 (0 to 4) | Damage of a thrown gun's hit, as a multiple. |
| **Body** | | |
| Helmet | On | A helmet on your head with the marine torso, seen only in mirrors. |
| Torso Fades | On | The torso fades as you look down. |
| Torso Fades To | 0.2 (0 to 1) | How see-through the torso gets looking down (solid above 10 degrees, this by 35; 1 never fades). |
| Torso Follows Room | On | The torso follows a real turn you make in the room. |
| Follow Sooner With Hands | On | It follows sooner when both controllers turned with your head. |
| Head and Hands Turn | Off | The torso turns at once when your head and both hands turn together. |
| Torso Catches Up | Off | A head held turned eases the torso round after a delay. |
| Recenter by Hands | On | Both hands held to your chest turn the torso to where your head faces. |
| Recenter Torso | (key) | A key that turns the torso to where your head faces. |
| Mirror Shows | Both | What the mirror shows: your front, your back or both. |
| Body Turn Angle (deg) | 30 (10 to 90) | A head turned further than this takes the body round with it. |
| Body Turn Delay (s) | 0.5 (0 to 3) | How long to wait before the body turns (0 is at once). |
| Ignore Looking Down (deg) | 25 (0 to 80) | Looking further down than this never turns the torso. |
| Mirror Distance (m) | 1 (0.5 to 2.5) | How far from your eyes the mirror stands. |
| **Hands** | | |
| Press Delay (tics) | 3 (0 to 10) | Tics a hand must be in a holster before a press counts. |
| Main Grip Keys | "446" | Key codes that are the main grip. |
| Off Grip Keys | "443 436" | Key codes that are the off grip. |
| Empty Hand Weapon | (blank) | The weapon an empty hand holds (blank is the fist). |
| **Torso Fit** | | |
| Torso Height (m) | -0.05 (-0.45 to 0) | How far below your eyes the torso's collar sits. |
| Torso Forward (m) | -0.05 (-0.2 to 0.15) | How far forward of your eyes the torso sits. |
| Torso Size | 0.8 (0.6 to 1.5) | Size of the torso. |
| Helmet Height (m) | 0 (-0.15 to 0.15) | Raises or lowers the helmet from where it rests. |
| Low Health Glow (%) | 35 (0 to 100) | Health under which the torso breathes red. |
| **Cigarettes** | | |
| Smoke Slows Time | On | Slow motion starts as the cigarette flicks out of your mouth. |
| Slow Mo Time (s) | 15 (5 to 30) | How long the smoke's slow motion runs. |
| Full Speed Smoking | On | You are not slowed in the smoke's slow motion. |
| Score Per Cigarette | 0 (0 to 50000) | Earn a cigarette per this many score points (0 is off). |
| Boss Kill Cigarette | On | Killing a miniboss gives you a cigarette. |
| Refill Each Level | Off | The cigarette pocket refills on each new level. |
| Unlit Goes Away | On | A cigarette left unlit in your mouth too long drops and is used up. |
| Show Cigarettes | On | The cigarettes left stand in the pocket on your chest. |
| Mouth Zone Size | 1 (0.5 to 1.5) | Scales the mouth zone you bring a cigarette to. |
| In Mouth Forward (m) | 0.12 (0.04 to 0.25) | How far in front of your eyes the cigarette in your mouth sits. |
| In Mouth Down (m) | 0.07 (0 to 0.15) | How far under your eyes the cigarette in your mouth sits. |
| Smoke Time (s) | 2 (1 to 5) | How long you smoke once it is lit. |
| Unlit Time (s) | 7 (3 to 20) | How long an unlit cigarette stays in your mouth before it drops. |
| Slow Mo Speed (%) | 25 (10 to 90) | How slow the smoke's slow motion is, as percent speed. |
| Pack Size | 3 (1 to 20) | How many cigarettes the pocket holds. |
| **Holster Profiles** | | |
| Save Standing A (Blue) | (button) | Saves your holster positions as Standing A, shown blue. |
| Save Standing B (Orange) | (button) | Saves your holster positions as Standing B, shown orange. |
| Save Seated A (Purple) | (button) | Saves your holster positions as Seated A, shown purple. |
| Save Seated B (Yellow) | (button) | Saves your holster positions as Seated B, shown yellow. |
| Load Standing A (Blue) | (button) | Loads the holster positions saved as Standing A. |
| Load Standing B (Orange) | (button) | Loads the holster positions saved as Standing B. |
| Load Seated A (Purple) | (button) | Loads the holster positions saved as Seated A. |
| Load Seated B (Yellow) | (button) | Loads the holster positions saved as Seated B. |
| **Left Hip** | | |
| Forward | 0 (-0.5 to 0.5) | Moves the Left Hip holster forward or back. |
| Left | 0.18 (-0.5 to 0.5) | Moves the Left Hip holster sideways. |
| Up | -0.7 (-1.2 to 0.2) | Moves the Left Hip holster up or down. |
| Size | 0.14 (0.05 to 0.3) | Size of the Left Hip holster's reach. |
| **Right Hip** | | |
| Forward | 0 (-0.5 to 0.5) | Moves the Right Hip holster forward or back. |
| Left | -0.18 (-0.5 to 0.5) | Moves the Right Hip holster sideways. |
| Up | -0.7 (-1.2 to 0.2) | Moves the Right Hip holster up or down. |
| Size | 0.14 (0.05 to 0.3) | Size of the Right Hip holster's reach. |
| **Grenade Spot** | | |
| Forward | -0.22 (-0.5 to 0.5) | Moves the Grenade Spot holster forward or back. |
| Toward Off Hand | 0.24 (-0.5 to 0.5) | Moves the Grenade Spot holster toward your off hand's side (negative: the main hand's). |
| Up | -0.6 (-1.2 to 0.2) | Moves the Grenade Spot holster up or down. |
| Size | 0.08 (0.05 to 0.3) | Size of the Grenade Spot holster's reach. |
| **Left Chest** | | |
| Forward | 0.1 (-0.5 to 0.5) | Moves the Left Chest holster forward or back. |
| Left | 0.12 (-0.5 to 0.5) | Moves the Left Chest holster sideways. |
| Up | -0.46 (-1.2 to 0.2) | Moves the Left Chest holster up or down. |
| Size | 0.13 (0.05 to 0.3) | Size of the Left Chest holster's reach. |
| **Right Chest** | | |
| Forward | 0.1 (-0.5 to 0.5) | Moves the Right Chest holster forward or back. |
| Left | -0.12 (-0.5 to 0.5) | Moves the Right Chest holster sideways. |
| Up | -0.46 (-1.2 to 0.2) | Moves the Right Chest holster up or down. |
| Size | 0.13 (0.05 to 0.3) | Size of the Right Chest holster's reach. |
| **Keyring** | | |
| Forward | 0.14 (-0.5 to 0.5) | Moves the Keyring holster forward or back. |
| Toward Off Hand | 0.13 (-0.5 to 0.5) | Moves the Keyring holster sideways. |
| Up | -0.7 (-1.2 to 0.2) | Moves the Keyring holster up or down. |
| Size | 0.12 (0.05 to 0.3) | Size of the Keyring holster's reach. |
| **Left Shoulder** | | |
| Forward | -0.08 (-0.5 to 0.5) | Moves the Left Shoulder holster forward or back. |
| Left | 0.18 (-0.5 to 0.5) | Moves the Left Shoulder holster sideways. |
| Up | -0.1 (-1.2 to 0.2) | Moves the Left Shoulder holster up or down. |
| Size | 0.14 (0.05 to 0.3) | Size of the Left Shoulder holster's reach. |
| **Right Shoulder** | | |
| Forward | -0.08 (-0.5 to 0.5) | Moves the Right Shoulder holster forward or back. |
| Left | -0.18 (-0.5 to 0.5) | Moves the Right Shoulder holster sideways. |
| Up | -0.1 (-1.2 to 0.2) | Moves the Right Shoulder holster up or down. |
| Size | 0.14 (0.05 to 0.3) | Size of the Right Shoulder holster's reach. |
| **Left Saber** | | |
| Forward | 0.02 (-0.5 to 0.5) | Moves the Left Saber holster forward or back. |
| Left | 0.21 (-0.5 to 0.5) | Moves the Left Saber holster sideways. |
| Up | -0.84 (-1.2 to 0.2) | Moves the Left Saber holster up or down. |
| Size | 0.1 (0.05 to 0.3) | Size of the Left Saber holster's reach. |
| **Right Saber** | | |
| Forward | 0.02 (-0.5 to 0.5) | Moves the Right Saber holster forward or back. |
| Left | -0.21 (-0.5 to 0.5) | Moves the Right Saber holster sideways. |
| Up | -0.84 (-1.2 to 0.2) | Moves the Right Saber holster up or down. |
| Size | 0.1 (0.05 to 0.3) | Size of the Right Saber holster's reach. |
| **Whip** | | |
| Forward | -0.06 (-0.5 to 0.5) | Moves the Whip holster forward or back. |
| Toward Main Hand | 0.3 (-0.5 to 0.5) | Moves the Whip holster sideways. |
| Up | -0.84 (-1.2 to 0.2) | Moves the Whip holster up or down. |
| Size | 0.08 (0.05 to 0.3) | Size of the Whip holster's reach. |
| **Flare** | | |
| Forward | -0.12 (-0.5 to 0.5) | Moves the Flare holster forward or back. |
| Toward Off Hand | 0.34 (-0.5 to 0.5) | Moves the Flare holster sideways. |
| Up | -0.88 (-1.2 to 0.2) | Moves the Flare holster up or down. |
| Size | 0.09 (0.05 to 0.3) | Size of the Flare holster's reach. |
| **Ammo Pouch** | | |
| Forward | 0.22 (-0.5 to 0.5) | Moves the Ammo Pouch holster forward or back. |
| Toward Off Hand | 0.18 (-0.5 to 0.5) | Moves the Ammo Pouch holster sideways. |
| Up | -0.64 (-1.2 to 0.2) | Moves the Ammo Pouch holster up or down. |
| Size | 0.11 (0.03 to 0.3) | Size of the Ammo Pouch holster's reach. |
| **Debug** | | |
| Throw Debug Log | Off | Logs each gun throw to the console. |

</details>
<!-- /GEN:options -->

## Works with

| Mod | What changes |
|---|---|
| RSQ Wheel | Its holster web assigns a gun to a holster and clears it. Assigned from the web, a gun in a hand stays in that hand and goes there the next time you holster it; a gun in neither hand goes into the holster at once. The rig tells the Wheel which holster each gun has, whose each holster is, and draws its mirror small on the web's panel |
| RSQ ShieldSaw | Its saw can be mounted on the off shoulder holster, and only there, from RSQ Wheel's holster assignment screen; Clear there un-mounts it. While it is mounted that shoulder holster is the saw's: a gun put there is refused, a gun that had it loses it, and the off hand's grip there draws the saw or puts it back. The mount is kept between levels with the holsters. Shoulder for Shield: Off gives the shoulder back to the guns (no mount). The rig answers where the holster is and the torso's heading by name, so the saw hangs there and turns with the holsters |
| RSQ Saber | The two saber spots exist. The second saber's spot works only while the Saber's own settings allow a second saber. Stored sabers show unless the Saber's own Show setting is off |
| RSQ Whip | The whip holster exists. The whip never goes into a gun holster, and is drawn into the hand the Whip's own setting names. It shows coiled on the hip unless the Whip's own Show setting is off |
| RSQ FnF | The flare holster exists and takes and returns FnF's flares. The rig tells FnF the flares live there, and where to hang its flashlight clip: behind the flare holster. The rig draws rings at the pocket and clip FnF reports. A lit flare is refused at every place |
| RSQ Grenade | The grenade spot hands out its grenade when Brutal Doom's is not there or stands down. The spot's light takes the color of the grenade kind in your hand |
| Brutal Doom | The grenade spot hands out its hand grenades. Its two-gun weapons (Dual...) go into a holster as the single gun |
| Brutal Doom 22 VR Reloaded | The off hand goes to its hands weapon when empty. A gun's off hand version is filed as the gun itself. The ammo pouch is live for its reloads. The axe's holster hands out an axe to a hand that holds none while its axe count lasts, and is freed at 0 axes. A launcher open for loading takes the press at the grenade spot. Its Dual key, with a gun in the off hand only, gives the main hand the same gun |
| RSQ SlowMo | The cigarette's flick asks it for slow time, and tells it whether you keep full speed (Full Speed Smoking). While it holds you DOWN, the places under your head squeeze up above the floor (Holsters Ride Up). Getting up puts one cigarette back in the pocket |
| RSQ Score | Score Per Cigarette (default 0, off) earns a cigarette per that many points. A Gun Toss hit and a Boomerang Gun return are reported to it. It can ask when each hand last drew from a holster |
| RSQ Miniboss | Killing a miniboss gives one cigarette (Boss Kill Cigarette). A Bossfight ready to call takes the watch check and Use press, so the gun does not move |
| RSQ Gun Bonsai VR | Smoker: 2 more seconds of slow time a level, and nothing hurts you during it. Chain Smoker: one more cigarette in the pack a level. Gun Toss: a thrown gun hits 1.5, 2 or 2.5 times as hard and freezes 10 tics longer a level. Boomerang Gun: a thrown gun keeps its holster and, after it hits, flies back into it (level 2: into your main hand) |
| RSQ Gun Cards | Its watch check reader is asked before the rig's own |
| RSQ Melee (doors) | A hand lifting one of its doors counts as busy. The keys in the off hand lift a locked door through it |
| RSQ VisualRewards | With Messages on, the rig's short messages show as its toasts |
| A pack with a service named RSQTR_NadeService | The grenade spot hands out the weapon it names and counts the ammo it names |
| A pack that ships RSQTRFIT or RSQTRLAY lumps | Its guns are measured, so they show on the body and in mirrors |

### What the rig answers when asked by name

Service `RSQTR_RigService`. The hands are known only on the machine wearing the headset.

| Ask | Answer |
|---|---|
| GetInt `rig.region` (hand) | The place that hand is in, or -1 |
| GetInt `rig.busy` (hand, pawn) | 1 while the hand is in a place, the main hand is at the cigarette pocket or holds the cigarette, the off hand's Zippo is out, or the hand lifts an RSQ Melee door; else 0 |
| GetInt `rig.holster` (weapon class, pawn) | The place that gun is in now, or -1. The whip: 11 while it is home |
| GetInt `rig.locked` (weapon class, pawn) | The holster that gun is assigned to, or -1. For "SSQ_ShieldSaw": the shoulder the saw is mounted on, or -1 |
| GetInt `rig.lockable` (place, pawn) | 1 for a gun holster, else 0. Asked with "SSQ_ShieldSaw": 1 only for the off shoulder holster the saw may be mounted on |
| GetInt `rig.profile` (pawn) | The holster profile in use, 1 to 4 |
| GetInt `rig.drawtic` (hand, pawn) | The tic of that hand's last draw from a place this map, or -1 |
| GetInt `pouch.at` (hand, pawn) | 1 the hand is in the ammo pouch, 0 it is not, -1 no pouch |
| GetInt `nade.at` (hand, pawn) | 1 the hand is at the grenade spot, 0 it is not, -1 no grenade spot |
| GetInt `flare.home` (pawn) | 1 the flare holster holds that player's flares, 0 FnF's pocket does |
| GetString `rig.drawn` (hand, pawn) | The weapon class that hand's last draw brought up |
| GetString `rig.regionname` (place) | The place's name: "Left hip", "Right hip", "Grenades", "Left shoulder", "Right shoulder", "Left chest", "Right chest", "Keyring", "Left saber", "Right saber", "Whip", "Flare", "Ammo pouch" |
| GetString `rig.owner` (place, pawn) | The gun that holster is assigned to, or "" |
| GetString `rig.claim` (place, pawn) | "SSQ_ShieldSaw" for the shoulder the ShieldSaw's saw is mounted on, else "" |
| GetString `mirror.web` (panel numbers, show) | Draws the rig's mirror small on a panel and answers where each place sits in it |
| GetIntUI `ghost.demo` (move) | 1 the ghost hand can show that move now: holster, draw, offdraw, nade, cig, mouth, recenter, saber, offsaber, whip, flare, keyring, watch, pulse, shield; else 0 (the rig off, dead, out of VR, the place not there, or no hand model for a move with no ring). The series' How To Play lists a Show Me row only on a 1 |
| GetStringUI `ghost.demo` (move) | The network event that plays it once on your body ("" when it cannot) |
| GetIntUI / GetStringUI `mirror.show` (place, hold) | The same for Show On My Body: the mirror stands for 10 s with that place lit (MOUTH, LSH, RSH, CHEST, BELT, LHIP, RHIP, OFF, MAIN, BOTH). Hold -1: the event holds it until hidden |
| GetInt `mirror.show` (place, hold, pawn) | Puts the mirror up at once on your machine. Hold -1 keeps it up steadily until `mirror.hide`: asking again only changes the lit place, and it is not moved when you turn away (only after you walk 3 m from it for a second). Hold 0 is the old 10 s. 1 taken, 0 not |
| GetInt `mirror.hide` (pawn) / GetStringUI `mirror.hide` | Takes the mirror down (the ui form answers the network event that does it) |
| GetInt `mirror.up` (pawn) | 2 the mirror is held up, 1 a timed show is up, 0 none |
| GetDouble `region.x`, `region.y`, `region.z` (place, pawn) | That place's center in the map, or 1e9 |
| GetDouble `torch.x`, `torch.y`, `torch.z` (pawn) | Where FnF's flashlight clip hangs, or 1e9 |
| `RSQTR_BodyService` GetDouble `body.yaw`, `body.recenter` (pawn) | The torso's heading in degrees (999 if unknown); `body.recenter` recenters it first |
| `RSQTR_GCopyService` GetInt `reader`, `inspect`, `inspect.tics`, `inspect.any` | The rig's own copy of the watch check reader |
| `RSQTR_RSQDownJoin` GetInt `down.revive` (pawn) | Told by RSQ SlowMo on getting up: gives the cigarette |

## Limits

- The rig runs only while you are alive, Tactical Rig is on, and the game has real hand poses (VR). Otherwise everything is hidden and no hand counts as being in a place.
- Hands are read on the headset's own machine only. Other players' rings, stored guns, torso and mirror are not drawn.
- The fist (the empty hand's weapon) is never holstered or thrown. In the off hand, only a gun that was moved there, or Brutal Doom 22 VR's off hand version of a gun, is.
- The flashlight, the flare, the grenade, the cigarette, the Zippo, the whip and the saber never go into a gun holster and are never assigned one. The ShieldSaw's saw can be mounted on the off shoulder holster and on no other.
- A stored gun is drawn on the body only if the rig has measured it: Doom's own guns and the packs in its table. Any other gun holsters and draws the same but shows nothing.
- The main grip is read as key code 446 and the off grip as 443 and 436 (Main Grip Keys, Off Grip Keys). The settings file notes that QuestZDoom sends 446 only with its secondary button mappings off; Use works for the main hand either way.
- The rig has no next or previous weapon handling of its own. It reads those keys only to end the cigarette.
- With Move Holsters by Hand on, nothing is holstered or drawn.
- The keyring is not a holster. Without Keys Open Doors its grip does nothing.
- A draw into the off hand waits while the main hand is still switching, and while the game is steadying a two-handed gun with the off grip.
- Cigarettes do not refill on a new level unless Refill Each Level is on. What was left carries over.
- A thrown gun can hurt for 2 seconds after the throw. It hurts other players only in deathmatch.
- "Grenades: none", "No flares left", a place's "empty" or "nothing here" and "Torso recentered" show only with Messages on (default Off).
- Recenter Torso has no key until you bind one.

## Credits

The full list, with every file and its source, is in **CREDITS.txt**.

- **Ermac** (iAmErmac, DoomVR co-designer; Rusted Legacy, DXR): the idea, from his Virtual Tactical Vest for Doom VR (body
  holsters, and the cigarette as a tribute). The cigarette, its butt and its smoke come from that mod; the Zippo is the
  voxel lighter from his ZBlood-VR. This is new code, written for stock QuestZDoom 17.3.
- **id Software:** the marine torso and helmet (the Doom Eternal Classic Slayer, a rip shared on Sketchfab, prepared and
  recolored in presidentkoopa's RS_VRBody) and the Quake Grunt torso (cut by Vittorio Romeo's original Quake VR mod,
  recolored in RS_VRBody).
- **presidentkoopa:** the holster spheres (his RS_Holsters) and the holster, draw and foley sounds (his RS_CombatFX).
- **Pixabay** ("freesound_community", Pixabay Content License): the Zippo and cigarette sounds.
- **QuestZDoom** (Emawind and Team Beef): the engine, and the off-hand weapon and hand-pose API the rig reads.

---
Written from the code at commit 13e1ae4b9, 2026-11-27.
