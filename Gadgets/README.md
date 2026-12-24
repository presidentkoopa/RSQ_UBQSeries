# RSQ Gadgets

Eleven things you hold, throw, stick on walls, punch and set off: a sentry gun and its heads, a hologram decoy, a shield, teleporter pads, an emergency teleporter, spring mines, a ball of razor mites, and a beacon that calls a marine. **Every one of them is used up.** Nothing recharges. Each is a weapon in slot 0, so either hand, RSQ Wheel and the holsters hold it like a gun.

Rebuilt 2026-12-24. Run on the 17.3 rig, every gadget once, by the hands. Not worn in a headset yet.

<a name="how-to-play"></a>
## How to play

One rule for all of them:

| Do this | What happens |
|---|---|
| Hold the trigger, let go with a still hand | It is set down. With your hand near a floor or a ledge, right there under it; pointing further off, where the ghost stands (green fits, red does not) |
| Swing and let go | It is thrown, and sets itself up where it lands (all but the emergency teleporter and the beacon) |
| Alt fire | Sets off what is out: see the table below. With none left in the hand and one still out, the trigger does it |
| Close a grip on one that stands | It is in that hand, with the rounds, time or health it has left, to throw or put down again |
| Bring it to the ammo pouch, or close the grip there on any gadget | It goes back on the wheel |
| Use on it | Back on the wheel, without reaching |

| Tool | You carry | What it does | How it is set off, and used up |
|---|---|---|---|
| Sentry Gun | 3 | Lands as a case, opens, stands up, shoots what comes within 1500. 250 health. One magazine: 150 rounds. Low, it glitches; empty, it burns away. Two in three of the monsters it hits turn on it. Your own shots hurt it | **Smack it** (or alt fire): overdrive, twice the rate until it is empty, and it cannot be taken back any more |
| Gun, Missile, Flame and Shock Head | 3 each | Touch one to a standing sentry, or pull the trigger near one: it snaps on with a magazine of its own (150 rounds, 12 missiles, 11 seconds of flame, 14 arcs). The old head comes back with what it had left, or falls away empty. On a bare floor it uses the tripod of a sentry you carry, or brings its own | As the sentry |
| Spring Mine | 8 | Sticks where you press it or throw it: floor, wall, ceiling, **or a monster**, and then the monster is the bomb. Waits for one to come near. Anybody's shot sets it off, and so does another mine | Alt fire: all of yours, one after the other. The last one leaves its remote in your hand |
| Holo Decoy | 3 | Monsters within 1200 that see it go for it, for 60 seconds | Trigger or alt fire: it blows up in their faces |
| Shield | 3 | A wall that stops monsters and their shots, not yours. It holds for 35 seconds or 700 damage; green to red is what is left | **Punch the wall from behind** (or Use on it): it flies at them, throws them back and gives back half the damage it took |
| Teleporter | 3 pads | Throw a pad, and a short pull of the trigger takes you to it, even in the air. Two pads on the floor are a door for you, monsters, rockets and gadgets | One jump and that pad is gone. A door passes eight things that are not you |
| Emergency Teleporter | 1 | The hit that would kill you sends you to your pad, or to where you came in, with 25 health. Where you stood blows up | One use |
| Swarmers | 3 | Throw the ball: eight mites hunt for six seconds. **Point that hand** and they go where you point | They dive in and burst, and the ball burns away |
| Beacon | 1 | Calls one marine who stays with you. A fist up: he holds. An arm out: he goes there. A hand on his shoulder: he follows | One marine. When he dies it is used up |

**Together:**

| This | With this | Gives |
|---|---|---|
| Shock head | A monster standing in water or slime | The arc runs to every monster standing in liquid near it |
| Flame head | A spring mine or a barrel in its fire | It goes up at once, half as big again |
| Any blast of these | A mine near it | The mine goes too: lay a string of them |
| A thrown gadget | Two teleporter pads | It flies into one pad and out of the other |
| Swarmers | A shock head's arc | Mites that fly by it are charged for three seconds: their bites shock and stop what they bite |

What stands when you leave a map stays behind and is lost.

## Options

Options > Radiant Silvergun Options > RSQ Gadgets

| Option | Default | What it does |
|---|---|---|
| Gadgets in Levels | Off | Monsters sometimes leave a gadget, and a few lie next to each map's items |
| Drop Chance | 1.0 (0 to 25) | How often, in a hundred |
| Start With Three of Each | On | Three of each gadget when you start a new game, and never again. The emergency teleporter and the beacon come as one. On an arcade route (RSQ Arcade Systems) you start with none: the machine in the break room sells them |
| Load Gadgets Early | On | Loads the pictures of the gadgets you carry ahead of time, so the game does not hitch the first time you pull one out |
| Who Comes | The Other One | Who the beacon calls |
| His Kills Are Yours | On | The marine's kills score for you |
| Hand Signs | On | A fist up, an arm out, a hand on his shoulder |
| Reset All | (button) | Every setting back to its default |

## Works with

| Mod | What changes |
|---|---|
| Any mod | Spawn a tool by its class name, or ask `RSQGA_Service`: `GetString("list")`, `GetString("name", class)`, `GetInt("give", class, how many, 0, pawn)`, `GetInt("room", class, 0, 0, pawn)` (would one more fit), `GetInt("count", class, 0, 0, pawn)` |
| RSQ VisualRewards | "The pad is blocked" and "Saved" are its toasts |
| RSQ Tactical Rig | Its ammo pouch is where a gadget goes back on the wheel (asked by name: "pouch.at"). Without it, the same place on your belt |
| RSQ Distance Grab | Its grip keys are the grips this mod listens to. A pull from across the room does not take a gadget: reach for it |
| RSQ Glow In The Dark | Its Fake Lights stand in for this mod's lights |
| RSQ Ballistics | The sentry's gun head and the marine fire its True Bullets (asked by name: its service's "truebullet") |

## Limits

- A rocket that bursts on the shield can still reach you with its blast.
- Drop Chance is rolled for every monster and every item, and a map lays out two at most, when Gadgets in Levels is on.
- On the Quest's own bindings the gun hand's grip is also alt fire. A grip with a gadget in reach, or at the pouch, only takes it; a grip anywhere else sets off what is out.

## Marked for re-forging

All eleven gadgets are marked as in need of re-forging, or of replacing with things from the forge kit (owner 2026-12-24: "mark all of these for being in need of re-forging or replacing with stuff from out forge kit"): the sentry gun and its heads, the holo decoy, the shield, the teleporter, the emergency teleporter, the spring mine, the swarmers and the beacon. It is a mark only: the 2026-12-24 rebuild changed what they do and what their skins can wear, on the meshes as they were. Nothing has been re-forged or replaced, and the forge kit has not been looked at.

## Credits

Every original author, tool by tool, is in **CREDITS.txt**: Captain Toenail, David Raven, DeVloek, Gothic, Mor'ladim, Player701, scalliano and those they credit.
