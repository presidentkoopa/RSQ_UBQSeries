# The item world: going inside your gun. One page, 2026-12-24

**NOTHING HERE IS BUILT.** It is the night of 2026-12-24's talk put in order. His own words, with their times, are at the end of
`LOUNGE_IDEAS_2026-12-23.md`; where this page and those words differ, his words win. "Item world" is the working name (Disgaea's);
it has no name of its own yet. The picture: `renders/inside_the_gun/inside_your_shotgun.jpg`.

## What it is
From the break room you put one of your guns on a machine and go inside it. Inside is a floor of squares with monsters on it.
You play it in turns. Each floor has an exit square; reaching it takes you one floor deeper. Deeper floors have tougher monsters.
What you bring out makes that gun better. It is opt-in: the maps stay fast, this is the slow game.

## Decided by him
| | |
|---|---|
| Turns | Turn based. He rolls a real six-sided die (thrown, smacked or shot) and it decides the move. No timer |
| The floor | Colored squares and plain squares. **A square's color is a monster tier** (RSQ Monsters' thirteen colors and their powers) |
| Spheres | Thrown into each other to set squares off in chains. Spheres, not Disgaea's blocks. They come from his own material |
| The exit | One exit square a floor. Getting there goes deeper into the gun |
| Depth | Every floor down, all monsters start with higher base stats |
| Ways to finish | Different ways pay different bonuses or drawbacks (table below) |
| The reward | NOT LegenDoom: that stays with the minibosses. This is something of its own |
| Guns | Designed around the Vanilla set (Forge2's): fist, chainsaw, pistol, shotgun, super shotgun, chaingun, rocket launcher, plasma rifle, BFG. Not a world for each of hundreds of guns |
| Parts | A Vanilla gun may wear parts from any source ("variety is the spice of life"). Forge2's own rule (a set is forged true to its source) stays as it is: the mixing is the player's, in the game |
| Flavor | Doom, not a Disgaea copy. Broad ideas, light RPG. **Never a mobile casino** |
| The screen | A better gun screen than the PICK YOUR WEAPON mockup, kept in the break room (the mockup: `renders/inside_the_gun/pick_your_weapon_mockup.png`; drawn 2026-12-21 by `art_scripts/c5.py`, never built. He asked after it 12-24 06:08) |

## The ways to finish a floor
Four kill states, each with or without the color puzzle: eight endings. (He listed six; "everything but the boss" was the missing one.)

| Kills | Without the puzzle | With the puzzle |
|---|---|---|
| None: rush the exit | 1 | 5 |
| The boss or heavy only | 2 | 6 |
| Everything but the boss | 3 | 7 |
| Everything: the room ends | 4 | 8 |

Also to decide: the boss killed BY the color chain; dying in there; leaving early.

## Offered, not decided
- **Frozen turns.** His turn: the world stands still and he acts with his real hands. Their turn: time runs a few seconds and he can
  only dodge and block. Roll first, then choose where the steps go. A kill gives another action, so a good turn chains.
- **Each Vanilla gun is a move on the grid.** Shotgun: a cone of three squares. Super shotgun: the cone, and it shoves them back a
  square. Chaingun: a line. Rocket: a square and its neighbors. Plasma: several small hits to spread. BFG: everything ahead.
  Chainsaw: holds one monster beside him. Fist: knocks a monster one square over, onto a color. Pistol: one exact shot (the die).
- **Parts, not powers.** (The assistant's idea, never his. 12-24 06:10: "why are you talking about parts so much you are BEYOND confused". Do not lead with it, and do not treat it as the reward.) A part is found in a map (in Doom's own secrets), carried into the gun, fought to the place it fits, and then
  seen on the gun in his hand. A few slots, so he chooses. Two known parts make a named build.
- **One world, the gun is the seed.** Its kind picks one of a few looks, its upgrades pick the squares' rules, its own model hangs huge
  overhead.
- **No-casino rules.** No waiting timers, no daily chores. One money (gold), one found thing. Luck before the choice, never after.
  Hands matter more than stats. A dive is a few floors and a few minutes.
- **Rewards are new things to do, not bigger numbers.** The knife switch stays the player's own choice of harder for more.
- **First build:** one floor of gray boxes: a die, three colors, a few spheres, one kind of monster, to learn in the headset whether
  frozen turns feel good. Before any art.

## What the series already has for it (read from the code and READMEs)
- **Distance Grab:** pulls a thing to the hand from across the room and carries it. Today only a barrel is thrown.
- **Melee:** Point And Throw puts a landing ring where he points and sends the barrel there; the Headlock throws a monster.
- **Gadgets:** a green or red ghost where a tool would stand; sentry, decoy, shield wall, teleporter pads, mines, swarmers, a beacon marine.
- **ShieldSaw:** blocks and sends shots back; thrown, it flies to each monster he ringed.
- **SlowMo and Wheel:** already freeze or slow the world. **Grapple. Nine grenades.**
- **Companion:** takes orders (stay, come, go there, that one, hold fire). The first of a squad; the bar's guests could be the rest.
- **Visual Rewards:** damage numbers, and a word held over any monster (barks, "zzz").
- **Monsters:** Brutal Doom's, XMVE's, Colourful Hell's, Babel; thirteen colors, a power each.
- **Forge2:** 460 attachments already tagged by place (under 92, muzzle 79, side 76, charm 71, top 70, magazine 59, stock 13), each with
  a size and what it does; any fits any Forge2 gun. About 40 of 897 other pieces are gun parts; the rest are props. A gun's barrel is
  fused into its body today: to swap barrels, bodies, stocks and feeds the Vanilla set would be reforged in four groups (chaingun first).
- **Community mods read:** DoomRL Arsenal (mod packs, and set pairs make a named assembly), Pandemonia Insurrection (augments in secrets,
  five to a gun), Lithium (score buys upgrades; downgrades taken on purpose for more score).
- **In tools, not opened yet:** `econmodel`, `mapview`, `pacing`.

## Open
1. Does every monster need a ranged attack at all times? (Pinky, spectre and lost soul only bite in Doom itself; the tier kit is not checked.)
2. What does rushing the exit cost, and what does each of the eight endings pay?
3. Where the spheres come from in his material, and what they look like.
4. What the die decides exactly: steps only, or actions too.
5. The economy: he may redesign it so that going deeper is worth it. Last, once the floor is fun.
6. Finding things in the maps that let him go deeper: this needs the maps read well.
