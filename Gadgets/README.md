# RSQ Gadgets

Things you hold, throw and put down: a sentry gun and its heads, a hologram decoy, a shield, a teleporter, spring mines, a ball of razor mites, and a beacon that calls a marine. Each is a weapon in slot 0, so either hand, RSQ Wheel and the holsters hold it like a gun. Nothing in this mod is given to you: monsters and maps leave them.

<a name="how-to-play"></a>
## How to play

| Do this | What happens |
|---|---|
| Hold the trigger | A ghost of it stands on the floor where your hand points: green where it fits, red where it does not |
| Let go | It is there |
| Use on it | It goes back into your pockets, with the health or time it has left |
| Swing and let go (any tool but the two remotes) | It is thrown, and sets itself up where it comes to rest. A sentry's case opens there; a shield's wall faces the way you threw it |
| Trigger while a decoy or a pad is out | The decoy goes off or on; the pad takes you to it |
| Alt fire while it is out | It comes back to your pockets from anywhere |

| Tool | What it does |
|---|---|
| Sentry Gun | Lands as a case, opens, stands up and shoots what comes within 1500. With RSQ Ballistics, its gun head's shots are True Bullets: rounds you can see fly, with holes and dust (the switch is RSQ Ballistics' True Bullets). Without it they hit at once. 250 health. Kills are yours. Two in three of the monsters it hits turn on it, not on you. Your own shots hit it and hurt it. With RSQ VisualRewards a number over it counts its kills, and it keeps the count when you take it back |
| Missile, Flame, Shock and Gun Head | Touch one to a standing sentry, or pull the trigger near one, and it changes heads; the old head comes back to you. Put on a bare floor, a head uses the tripod of a sentry you carry, or brings its own |
| Holo Decoy | Monsters within 1200 that see it go for it. 60 seconds in all; off does not count |
| Shield | A wall for 35 seconds, green to red. It stops monsters and their shots. Yours go through. Thrown, its wall faces the way you threw it |
| Teleporter | You carry two pads. Put one down or throw it; a short pull of the trigger takes you to it, even while it is still in the air. A long pull or a swing puts the second pad out. Two pads on the floor are a door: you, a monster or a rocket that comes onto one comes out of the other. It will not land you on a friend |
| Emergency Teleporter | The hit that would kill you sends you to your pad, or to where you came into the map, with 25 health. One use |
| Spring Mine | Waits for a monster, jumps up and blows. A friend takes a tenth of it |
| Swarmers | Eight mites hunt for six seconds, then the ball flies back. Catch it, or it drops at your feet. Ten seconds to recharge |
| Beacon | Calls one marine who stays with you. With RSQ Ballistics his rifle fires True Bullets, as the sentry's gun head does. Your own shots hit him and hurt him |

**Together:**

| This | With this | Gives |
|---|---|---|
| Shock head | A monster standing in water or slime | The arc runs to every monster standing in liquid near it |
| Flame head | A spring mine or a barrel in its fire | It goes up at once, half as big again |
| A mine, a decoy, the swarm ball, a sentry's case, a shield, thrown | Two teleporter pads | It flies into one pad and out of the other |
| Swarmers | A shock head's arc | Mites that fly by it are charged for three seconds: their bites shock and stop what they bite |

A sentry, a mine or a shield left behind when you leave a map is gone. The decoy, the pad and the ball come with you.

## Options

Options > Radiant Silvergun Options > RSQ Gadgets

| Option | Default | What it does |
|---|---|---|
| Gadgets in Levels | On | Monsters sometimes leave a gadget, and a few lie next to each map's items |
| Drop Chance | 1.0 (0 to 25) | How often, in a hundred |
| Start With Three of Each | On | Three of each gadget in your pockets on every map. The teleporter, the emergency teleporter, the swarmers and the beacon come as one. On an arcade route (RSQ Arcade Systems) you start with none: the machine in the break room sells them |
| Load Gadgets Early | On | Loads the pictures of the gadgets you carry ahead of time, so the game does not hitch the first time you pull one out |
| Who Comes | The Other One | Who the beacon calls |
| His Kills Are Yours | On | The marine's kills score for you |
| Kills to Recharge | 15 (1 to 50) | After he dies, this many monsters must die before the beacon works again |
| Hand Signs | On | A fist up, an arm out, a hand on his shoulder |
| Reset All | (button) | Every setting back to its default |

## Works with

| Mod | What changes |
|---|---|
| Any mod | Spawn a tool by its class name, or ask `RSQGA_Service`: `GetString("list")`, `GetString("name", class)`, `GetInt("give", class, how many, 0, pawn)`, `GetInt("room", class, 0, 0, pawn)` (would one more fit), `GetInt("count", class, 0, 0, pawn)` |
| RSQ VisualRewards | "The pad is blocked" and "Saved" are its toasts |
| RSQ Glow In The Dark | Its Fake Lights stand in for this mod's lights |
| RSQ Ballistics | The sentry's gun head and the marine fire its True Bullets (asked by name: its service's "truebullet") |

## Limits

- A rocket that bursts on the shield can still reach you with its blast.
- Drop Chance is rolled for every monster and every item, and a map lays out two at most.

## Marked for re-forging

All eleven gadgets are marked as in need of re-forging, or of replacing with things from the forge kit (owner 2026-12-24: "mark all of these for being in need of re-forging or replacing with stuff from out forge kit"): the sentry gun and its heads, the holo decoy, the shield, the teleporter, the emergency teleporter, the spring mine, the swarmers and the beacon. It is a mark only: nothing has been re-forged or replaced, and the forge kit has not been looked at yet.

## Credits

Every original author, tool by tool, is in **CREDITS.txt**: Captain Toenail, David Raven, DeVloek, Gothic, Mor'ladim, Player701, scalliano and those they credit.
