# The color tile game (a turn based map for four players)

Written down 2026-12-30 at the owner's word. **An idea. Nothing is built.** It has no name yet; the owner gives names and sign words.
Beside it: `ITEM_WORLD_DESIGN.md`, `../PARTS.md`.

## The owner's own words (2026-12-30)
- A turn based, four player minigame / map with color tiles and our colored monsters, using geospheres.
- Think of Disgaea's item world: higher combos filled a bonus gauge, which gave better and better items. "how can we DOOM that?"
- Throw an X sided die into the air with the off hand and phasor it to see how many squares we move.
- We have teammates, or Rip.
- Monsters on the map don't have to be hostile in the usual way, or at all.
- Squares can have special qualities, and / or a jumbo DIP switch on the side of the map has effects on everything.
- The floor can be made of tiny vertical platforms, to change shape on the fly like a wave pool or the TNG holodeck.
- With it came pictures: the road with the "< G H >" sign, the neon hall with colored monsters, the warning walls, every color at once
  on a grid floor, moving light (lava, water, slime, neon), and the operator menu with eight switches.

**Later the same night, the owner decided:**
- **The next floor:** book it to the exit portal, or kill all the monsters.
- **The bonus meter** fills by a variety of things, to be modelled on Disgaea.
- **Sometimes a guardian** is on the portal.
- **Sometimes a TARGET! monster:** more of a boss, or a unique challenge, or a friend, or something wacky as Disgaea does.
- **Every few levels a kind of boss room,** maybe some unique rooms like Disgaea's.
- **The look:** Glow In The Dark, a lot of it, with our carpet and the liquid textures; OTEX or another texture set for the tiles themselves.
- **Leaving as a team:** each player who goes through the exit portal makes all the monsters that are left do 2x damage. It doubles each time:
  2x, 4x, 8x.
- **What the players have:** the Phasor rifle and the ShieldSaw. In an item world the player's own gun would be taken, since it is the item; the
  Phasor suits this with its steps of damage and its looks.
- **Out of health is DOWN, not dead.** The game is played with the UBQ series, which has this already: Rip Van Tear can come and get you, you can
  go and get him, or you shoot your marked enemy while down and get up. To be adapted to turns.
- **The special monster's word says what to do with it.** The owner's six words, in place of TARGET! for all of them:
  PROTECT! PROBLEM! CATCH! CARRY! MERCENARY! CHAMELEON!
- **TARGET** keeps the use it has now: the monster you shoot to get up when DOWN.
- **The die is a d6,** made in the Forge, with skins: one dented and bloody, one neon and arcadey. The look is NOT settled.
- He loves the Disgaea side of it, and finds Glow In The Dark perfect for this.
- **Where it is: INSIDE the weapon we forged ourselves.** "why is there a sun and mountains? we're inside a weapon we ourselves forged." No desert,
  no sky, no road.

## The owner's Disgaea pictures (2026-12-30, fifteen of them; screenshots of another game, so not kept in this repo)
What they show:
- **Item World floors:** small stacked islands of blocks, many heights, bridges, gaps and lone blocks, floating in a void or in space. A start square, a glowing
  gate with a gatekeeper, BONUS and its count in a corner.
- **The blocks are made of the item:** in one floor every block is a bookshelf, and cups, bows and rings drift in the space behind.
- **A color has a RULE.** A panel reads "Blue: Damage 20%, Reverse Damage". The symbols on the squares give each color its rule.
- **Another kind of board (Character World, Disgaea 5):** a winding path of single floating squares, a number spun to move, so many moves to reach the goal.
  Squares: ?, healing, damage, something up, something down, shop, warp, return; chests, crates, monsters and events on the way; paths fork.
- LIFT! over a stack of characters; BOSS over a boss; a grid of "if this, then that" tiles that tells a teammate how to fight.

**The playspace, the owner (2026-12-30, after he had tabled the game):**
- An X by X grid of platforms that rise and sink, maybe with some islands round it. Real height in three dimensions. Grapple points.
- A special kind of bit to collect, which also bumps the bonus meter: caches of them, or as a reward for combos.
- Dozens of templates for rooms, built on different floor patterns.
- The floor rises and changes shape by what happens.

## Claude's proposals (NOT yet approved by the owner)

**A turn.** Throw the die, shoot it: the face you hit is the number. The squares you can reach light up; walk there. One action: fire one
magazine, grab something, or flip a switch. All players go at once, then the monsters. Rip fills an empty seat.

**The chain.** Shoot a geosphere: every square of the color under it turns the sphere's color and hurts what stands there. A sphere on one of
those squares goes off too. Monster Grab is Disgaea's lift and throw: put a monster or a sphere on the right square for a longer chain.

**The gauge.** It climbs through the 12 monster colors, green, blue, purple, cyan, brown, yellow, fireblu, gray, red, abyss, black, white.
The prizes are parts, on a shelf in sight the whole time.

**Monsters.**
| Monster | What it does |
|---|---|
| Mancubus | Shoots at whatever color he stands on |
| Cacodemon | Eats spheres: feed him or stop him |
| Pain Elemental | Spits out new spheres |
| Demon | Attacks only if you end your turn beside him |
| Baron | Guards the best prize; leaves you alone until you touch it |

**The DIP switches.** Eight, one flip a round, and monsters can flip them too. For instance low gravity, two colors swapped, the gauge doubled,
everything hostile.

**The floor.** It rolls like a wave between rounds and carries monsters and spheres along. When the floor is won it drops flat to a bare grid
and rises as the next one. The "< G H >" sign picks the route. A boss room every few floors (the owner; how many is open), with the warning walls.

**The meter, after Disgaea (proposal, numbers to be found by playing).** Fills it: hurting monsters, several hits on one monster in a round by
different players, a sphere chain (each further sphere worth more than the last), a monster killed by a color or by a thrown monster, a chain
that turns the whole floor one color, the special monster dealt with. You keep every prize up to the step you reached, by the portal or by the
last kill. So the portal is always the question: go now with what you have, or stay for the next step.

**The special monster: the owner's words, with what each one is (Claude's reading, to be confirmed).**
| Word | The monster |
|---|---|
| PROBLEM! | A boss to kill |
| CATCH! | Runs from you with a prize |
| PROTECT! | You must not hurt it, nor let the others |
| CARRY! | Bring it to the portal |
| MERCENARY! | Joins you if you do what it asks |
| CHAMELEON! | Copies the color you stand on |

**Unique rooms (proposals).** A room of prizes and no monsters; a room where all the monsters are friendly; a floor all of one color; a floor of
nothing but spheres; the lights out, with only the glow to see by.

**The tiles (proposal).** One gray tile picture tinted 12 ways, its edges lit by Glow In The Dark, so a square changes color at once without a new
picture. Liquids are for squares that do something (lava hurts, water slows, slime slides). The carpet is for the ground round the board and the
prize room, not for the board: its own colors would hide the squares' colors. OTEX: read its terms before any of it goes into a download.

**The Phasor and the ShieldSaw (facts from their own pages, then proposals).**
Facts: RS Phasor 1.3 (`D:/DOOMWORK/RS_Phasor_PLAY`) needs RS_Engine. Seven strengths: red, orange, yellow, green, cyan, blue, violet; 105 damage a
second at the first, 420 at the seventh. Another Phasor picked up is a step stronger. The Focus Lens does half as much again; the Prism has three
beams. It has not been tried in a real headset. The ShieldSaw lets no damage through its face, turns fireballs back, and its disc takes up to five ringed monsters.
Proposals:
- The board's colors are the Phasor's seven. Stand on a square of your beam's color and it does double damage.
- A Phasor lying on the board is a step stronger for whoever gets there first.
- An action is two seconds of beam, in place of "one magazine": the Phasor has none. That is 210 damage at the first strength, 840 at the seventh.
- The Prism sets off three spheres at once; the disc rings up to five.
- The monsters' turn is the shield's turn: you hold it up and block for real, for yourself or a teammate. A block lets nothing through, so the
  last player out can live through 8x.
- **A clash to settle:** the die, Monster Grab and the shield all want the off hand. The shield goes away by itself on your turn and comes back by
  itself on the monsters'.
- The gun you came for stands on the shelf with the prizes, and gets better floor by floor.

**DOWN, by turns (proposal, after `SlowMo/zscript/rsqsm/down.zs` and `Companion/zscript/rsqco/rescue.zs`).**
| | Now, in real time | Here, by turns |
|---|---|---|
| How long you have | 9 seconds, then 6, then 3 | 3 rounds, then 2, then 1 |
| Shoot your way up | Kill the marked monster | The same: no walking, but your one action is two seconds of beam at it |
| Buy time | Damage to any monster buys seconds | A good hit on any monster holds the count for that round |
| Being fetched | Rip kneels by you: the clock stands still, you fill up twice as fast, he takes half damage | A teammate or Rip ends a turn on the square beside you: the count stands still, they take half damage on the monsters' turn, and you are up on the next |
| Rip goes down | You go and get him | The same |
| Health on getting up | 100%, 66%, 33% | The same |
| Nobody in time | A Score life, or you die | A Score life, or out until the next floor. Everybody down at once: the run is over |

While you are down hits cannot kill you, now as here; so 8x is a danger to whoever comes for you.
To build: a PLAYER getting a player up (only Rip does it today), Rip with more than one player (Companion's page says single player), and DOWN without its
slow motion, for the turns do that work.
DOWN's marked monster stays TARGET, as in the rest of the series: the special monsters have their own six words, so the two do not clash.

**The world round the board (proposal). Picture: `ArcadeSystems/renders/color_tile_game.png`** (a drawing, by `tools/arcade/color_tile_picture.py`).
The board floats in the bore, seen from inside: rifling turns round you with neon edges, recoil springs run along both sides, cross pins go over your
head, hot light comes in by the ports, the metal glows hotter the farther you look, and the exit portal is the end of the barrel.
- **It is built from the gun's own parts.** The Forge has them as models: the same spring, pins and barrel, as big as a house. Another gun, another
  world; a part you put on that gun is there when you go in.
- **Each floor is farther along the gun,** from the back to the muzzle; the boss room is the chamber.
- **The board travels down the bore between floors.** The way comes from `RSLand` in UZDXREMA's branch `twosuns` (the map stands still, the world
  moves); nothing of that branch's look is used.
- **Each player who leaves makes the metal hotter:** 2x red, 4x orange, 8x white.
- **A long sphere chain fires the gun:** a flash runs down the rifling to the end of the barrel.
- The "< G H >" sign hangs where the bore splits in two.
To build in RS_Engine, for OpenGL and Vulkan both. NOT MEASURED.

**What changes after the pictures (proposals; where they differ from the lines above, these are the newer).**
- **The floor is not a slab.** Stacked islands of squares, three to six steps high, with gaps, bridges and lone blocks. High ground sees and shoots farther. Off the
  edge you are not dead: you are back at the start square, your turn gone.
- **Every color has a rule while its sphere stands:** on this color you do double damage, that one heals, that one turns damage round. Shoot the sphere and the rule
  goes, the squares change color, the chain runs. So first you ask whether you want the rule or the chain.
- **Two kinds of floor.** THE PATH: single squares winding through the gun, moved on by the die, with good and bad squares, chests, a shop and forks ("< G H >").
  THE FIGHT: an island, where the die is not needed and you walk as far as your squares allow. The path leads from fight to fight.
- **The blocks are made of the gun:** walnut and checkering near the stock, blued steel at the receiver, stacked brass at the magazine.
- **Open, not shut in:** the gun is taken apart in the dark, its springs, pins and barrel drifting round the island as big as houses; not the closed tube of the picture.
- Rip told how to fight by a few "if this, then that" tiles: later, not in the first piece.

**The playspace (proposals).**
- **We have the start of it.** Squad Tactics' floor (`Controls/zscript/rsqct/arena.zs`, `room_rip.zs` ArTo and ArTick) is a grid of platforms: a floor is a list, one height a
  platform, and the grid moves to it. It draws mazes, mirrored floors, and one that changes under a fight. Two of its rules are worth keeping: the platform you stand on never
  moves by itself, and nobody is walled in. Run hidden on a flat screen only; one player and three marines.
- **A template is a small drawing in letters and numbers:** a height for each square, and marks for spheres, colors, start, portal, grapple points and bits. So dozens cost little, and the owner
  can draw one himself. Turned four ways and mirrored, each makes eight.
- **First templates:** pyramid; crater; two towers and a bridge; stairs round a tower; checkerboard of high and low; a ring round a hole; canyon; four corners; cross; spiral; fortress with a
  gate; stepping stones; a wall in the middle; a skull; one color to a quarter.
- **The islands do not move.** They hold what is worth a trip: a cache, a stronger Phasor, a DIP switch, a sniper. The way there is a grapple point, a bridge that rises, or being thrown.
- **Grapple points:** RSQ Grapple bites anywhere today. Here it bites only the lit points, and a swing is your move for the turn. A chain can light a new one.
- **The special bits.** RSQ Visual Rewards has bits that fly to you within 2 m; these are one more kind. Each one counts on the meter at once. A longer chain throws more of them. A cache sits
  in the open where it is hard to reach. Go DOWN and you drop half of yours: anyone may pick them up, monsters too (the Cacodemon eats them).
- **What makes the floor change** (a warning always: the squares that will move blink for one round):

| What happens | The floor |
|---|---|
| A long chain | Every square of that color rises a step |
| The special monster is dealt with | A bridge to the farthest island |
| The gatekeeper sees somebody near the portal | A wall goes up round it |
| First player leaves, second, third | The edge falls away, one ring each time |
| Somebody goes DOWN | Their square sinks into a safe hollow, with one way in for a friend |
| Nobody has done anything for three rounds | The wave |
| The last monster dies | Everything drops flat and the caches come to you |

## What there is, and what is hard
- **There is:** the colored monsters, Monster Grab, Rip, the parts, and Squad Tactics' shifting floors (`Controls/zscript/rsqct/arena.zs`
  on main since 2026-12-30; run hidden on a flat screen only).
- **Four players:** everything in the break room is off in multiplayer. So this is a map of its own.
- **The floor:** hundreds of moving pillars in VR are NOT MEASURED. Start with 12 by 12 squares of four pillars each (576), and time it first.

## The first piece to build
One floor: the player and Rip, the die, three colors, the spheres, the gauge and the wave. If shooting the die and setting off a chain is fun
there, the rest is worth building.

## Open questions for the owner
1. The die: for the path between the fights only, or in the fights too?
2. The look of the die.
3. What is the game called?

## The monster carpet
Made the same night: `ArcadeSystems/renders/monster_carpet.png`, by `tools/arcade/monster_carpet.py <out.png>`. The owner: "i love it. great
image. maybe background for readmes later". Not in the break room, and not to go in until the owner says so.
