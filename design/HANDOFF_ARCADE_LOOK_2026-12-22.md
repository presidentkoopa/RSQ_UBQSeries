# HANDOFF: MAKE IT LOOK LIKE AN ARCADE GAME

Paste this whole file into a new chat that has the web and the repo `presidentkoopa/RSQ_UBQSeries`, branch `arcade-systems`.
Do Part 1, show the owner, then do Part 2. Part 3 is a separate job.

---

## 0. Why this exists

The owner is turning Doom into an arcade VR game on QuestZDoom 17.3. The mod is `ArcadeSystems/`. It has a break room, a stat
wall, a GAME OVER screen, a ranking and a staff roll. They work. They do not look good. His words, 2026-12-22:

> "those look really rough, do you need to do arcade design research?"

> "how to arcade games retain being visually interesting? we have so much pixel art you refuse to touch, or dig into our repos
> for shit or scale or rotate or resize or animate, you dont do any of that it's maddening. have you played an arcade game from
> konami or capcom? does shadow over mystara or fuckin RED EARTH...."

He is right. Look at these before anything else, in `design/arcade_systems/rough_2026-12-22/`:

| Picture | What is wrong with it |
|---|---|
| `stat_wall.png` | A web dashboard. Flat color bars, one letter shape at every size, thin outlines, black emptiness. Everything the same weight. |
| `game_over.png` | Three boxes in a row. The monster is good because it is real art that moves. The rest is a table. |
| `staff_roll.png` | The best of them, and for one reason: real monsters doing things. |
| `break_room.png` | Good light. The boards in it are still plain text on black. |
| `our_art_sample.png` | A sample of what was sitting in the repo, unused, while those were drawn from rectangles. |

**The repo holds 233,093 PNGs. The stat wall's bars, frames and backgrounds use none of them.** That is the failure to fix.

---

## PART 1: THE RESEARCH

### The question

How did Capcom and Konami arcade games keep a screen interesting when nothing was happening on it: a map screen, a tally, a
shop, a continue count, a ranking? Not the history. **What is on the screen, what moves, how big it is, and when.**

### How to do it

- **Look at the screens.** Find screenshots, sprite and screen rips, longplay frames, and look at them. A paragraph in an article
  about a game is not a look at the game. If a screen cannot be seen, say so and leave it out. Never describe one from memory.
- For anything that moves, look at several frames in a row. Write down what changed between them.
- Quote measurements: how much of the screen the main thing fills, how many sizes of letters, how many colors, how many
  things are moving at once, how long each stage lasts.
- Interviews and talks by the artists are worth more than reviews.
- Say which finding came from which picture. Mark a guess as a guess.

### What to study

The two he named come first, and deepest.

1. **Dungeons & Dragons: Shadow over Mystara** (Capcom). The path choices between stages, the shop, treasure and item icons,
   the level-up, name entry, the ending. How does the shop make a list of items feel like a place?
2. **Red Earth / Warzard** (Capcom, CPS-3). Giant bosses, the quest and level-up screens, the equipment it gives you, and its
   **password screen**. Part 3 needs that one: length, alphabet, layout, what it saves.
3. **More Capcom:** Darkstalkers and Vampire Savior (screens and transitions), Street Fighter III 3rd Strike (grade screen, type,
   color), Marvel vs. Capcom 1 and 2 (character select, win screens), Alien vs. Predator, The Punisher, Cadillacs and
   Dinosaurs, Captain Commando (tally and continue), Strider, Forgotten Worlds (shop), Progear or Giga Wing (score).
4. **Konami:** Sunset Riders (wanted posters, bounty tally), TMNT and Turtles in Time (character select, stage cards), X-Men,
   The Simpsons, Vendetta, Bucky O'Hare, Metamorphic Force, Mystic Warriors, Violent Storm, Gradius and Salamander, Xexex, Contra.
5. **For comparison:** Metal Slug X and 3 (mission tally, prisoners, map), Radiant Silvergun (it is this series' own namesake),
   Streets of Rage 2, Gunstar Heroes.

### Questions every screen must answer

1. **What is the hero?** One thing owns the screen. What is it, and how much of the screen does it fill?
2. **What is the background made of?** Is anything ever plain black? What texture, pattern, scene or scroll is behind the words?
3. **What moves while you wait?** List every loop: idle bodies, scrolling layers, palette cycling, sparks, blinking parts.
4. **How do things arrive and leave?** Slide, slam, scale from huge, spin, drop and bounce, shatter, wipe. Over how many frames?
5. **How are the letters made?** Sizes, outline, second outline, shadow, gradient, bevel, slant, texture. Which words get which?
6. **What are the panels made of?** Stone, wood, parchment, chrome, bone? How are the corners and edges drawn?
7. **How is a number made exciting?** What happens at the end of a count?
8. **What overlaps what?** What breaks out of its frame? What casts a shadow on what?
9. **How are few pictures made to look like many?** Flips, recolors, scaling, rotation, layering, offsets in time.
10. **What do they leave out?**

### What to hand back from Part 1

`design/ARCADE_LOOK.md` in the repo:

- **The rules:** ten to fifteen, plain, each one you could check a screen against with yes or no. ("Is the biggest thing at least
  three times the size of the next?" is a rule. "Use visual hierarchy" is not.)
- **The moves:** a table of every trick found. Columns: what it is, the game and screen it was seen on, frames it takes, how to
  do it in this engine (section 2.3), **and which of our own pictures does the job** (section 2.2).
- **A page for each of our screens** (stat wall, GAME OVER, boards over the halls, ranking, stage card, tally): what it does wrong
  against the rules, and the one idea that fixes it.
- Pictures beside the claims. Put links to sources, not other people's art, in the public repo.

Then stop and show him. One message, pictures first, no wall of text.

---

## PART 2: THE BUILD

### 2.1 Order

**One screen, finished, before touching the next.** Start with the stat wall.

1. Make contact sheets of the art you mean to use and look at them. Choose.
2. Make **three stills of the stat wall that differ in idea**, not in color. All from our real art, at the size he will see.
3. He picks. Build it in the game. Film it. Look at the film. Fix it. Then send it.
4. Then GAME OVER, the boards, the ranking, the tally and the stage card.

### 2.2 The art that is already here

Counts are files in the repo. `our_art_sample.png` shows some of each. **Open the folders and look; do not trust this table alone.**

| Where | How many | What was seen in it |
|---|---:|---|
| `MonsterRecolour/rsrecolour/<color>/` | 12,542 in each of 12 colors | Every monster frame painted in its tier: walk, attack, pain, death. Each has a matching shader. |
| `MonsterRecolour/babel/` | 15,732 | The Project Babel monsters painted the same way |
| `Monsters/sprites/monsters` | 18,853 | The monsters themselves |
| `Monsters/sprites/combatfx` | 996 | Fire swirls, embers, sparks, thick smoke |
| `Score/sprites/dakkafire` | 2,032 | Tall sheets of fire, blue and gold |
| `Score/sprites/revivefire`, `rscrit` | 235, 99 | PSX Doom flames, white bursts, red shockwaves, blood splashes |
| `Grenade/sprites/rsqgn` | 1,522 | Mushroom clouds, big fireballs, smoke, rings |
| `Melee/sprites/rsqml` | 516 | Impact stars, comic hit flashes, lightning, cracks, white-hot bursts, rubble |
| `Miniboss/sprites/champions`, `rsqmbaura` | 91, 136 | Hearts, webs, slime, swirling auras, colored rings, sigils |
| `Miniboss/graphics`, `sprites/kiosk` | 185, 646 | Big stone and gold letters, colored kiosk letters |
| `VisualRewards/pk3/graphics`, `sprites` | 1,031, 313 | Metal letters, bars with real borders, coins, medals, shockwaves, light pillars |
| `GunCards/tools/card_art` | 101 | Chiseled metal letters at two sizes, skull, card frames |
| `lab/fx_lab/hits`, `guns`, `experimental` | 611, 237, 1,335 | Lightning, green and blue flame, bursts, electric arcs, gold machine textures |
| `Gore/graphics` | 173 | Splats, sprays, drips |
| `Environment/textures/rsenv` | 1,012 | Skies: storm, fire, night, mountains. Ready-made scrolling backgrounds. |
| `weaponsets/GNRC_Reloaded`, `WoS_Reloaded` | 3,076, 2,630 in `sprites/` | Weapons, hands, muzzle flashes; there are 3D gun models too |
| `Controls/textures/class` | 620 | The training room's boards and frames |
| `SlowMo/graphics/rsqsmp` | 700 | Metal chevrons, reticles, arrows |
| OTEX 1.1 (not in the repo, he has it) | 2,624 wall textures | Stone, steel, brick, wood, machinery, light tubes. Changed copies need new names and a credit. |

Not opened properly yet: `QuestSaber/sprites/ubqs` (10,261) and `GunCards/sprites/ws` (9,584). They came out blank in the sample.
Fonts, with who made each: `design/ARCADE_ASSETS_INVENTORY.md`. Banner rules: `design/BANNERS_AND_HUD.md`.

### 2.3 What this engine can do to a picture

- **Scale** every tic, x and y apart: slam in from huge, squash on landing, stretch, breathe.
- **Rotate**: `+ROLLSPRITE` with `roll`, also on wall sprites.
- **Flip**, `bXFlip` and `bYFlip`: one splat becomes four.
- **Recolor**: translations, or the painted tier copies.
- **Shaders** on any texture by name through GLDEFS: scroll, wave, shine sweeping over metal, palette cycling, dissolve, heat haze.
  See `lab/fx_lab` and the tier packs' `shaders/rsqlt/*.fp`. A shader must name the texture, so build the picture, then bind it.
- **Layer**: many sheets at small depths apart. In a headset that is real depth, better than any arcade parallax.
- **Real 3D**: models by MODELDEF. The avatar, guns and coins can stand in front of a panel.
- **Compose** in TEXTURES: patches flipped, rotated in quarter turns, tinted and stacked, with no new file.
- **Bake**: Python in `tools/arcade/` can build any panel from real art once. `hallart.py` did that for the halls. Those look good
  because they are real textures with light painted in.
- **Animate**: ANIMDEFS, or a new `picnum` each tic. 35 tics a second.

Traps already paid for:

- No canvas textures: black in VR.
- **No RenderStyle Stencil** on a page. It leaks, and the sprites after it come out as white shapes.
- Large flat sprites sort by their corner. Use a real wall for a big backing.
- Model heights are 1/1.2 of sprite heights unless corrected.
- The rig's camera only looks north and has no sound. Copy a south wall to the north to picture it (`sw.sh` did).
- Names are case-insensitive in ZScript: a member and a method of one name clash.
- `ArcadeSystems/build.sh` will not build with a word that is not in `design/arcade_systems/WORDS.txt`.

### 2.4 His rules

- **No invented words.** No slogans, no instructions, no jokes. Unsure? Ask him: "we will write it together".
- **No casino:** no rainbow words, confetti, bouncing letters or things spinning for no reason.
- **Nothing flashes.** Things swell, sweep, slam and burn. They do not strobe.
- **No flames, blood or bodies drawn by code.** Real art only.
- No camera shake, no forced camera moves. Two controllers for everything. American spelling. "Miniboss" and "Big Boss".
- Do not take out something he has seen and liked without asking.
- His renders are a direction, not a spec, and their words are not his.
- Do not copy another game's logo, characters, sprites or lettering. Learn the move, use our art.
- Never start agents without his yes. Commit and push everything, always.
- `main`: a push there was blocked and he has not answered yet. Ask, do not work around it.

### 2.5 Before he sees a screen, it must pass

1. Is any flat, one-color rectangle visible? Then it is not finished.
2. Is any background plain black by accident and not on purpose?
3. Shrunk to a thumbnail, can you still tell what the hero is?
4. Take two pictures one second apart after everything has arrived. Do at least three things differ?
5. Are at least five different pieces of our own art in it?
6. Is something scaled, something rotated, and something overlapping its frame?
7. Put it beside a real Capcom screen. Would it look like it came from the same room?

If a line fails, fix it and look again. Say honestly which ones still fail.

### 2.6 Seeds of ideas, not orders

- **Stat wall:** a scene, not a table. The guns lie on a real bench or hang on a wall, big. The top gun is huge. Kills are the
  bodies of what it killed, piling up. Damage taken is his armor, cracking and bleeding where he was hit.
- **Bars** made of something: shells going into a belt, blood filling glass, a fuse burning, a stone slab cracking.
- **GAME OVER:** the monster fills a third of the picture and stands on something. The panels are iron, stone or bone.
- **Ranking:** real slabs that drop and hit, dust from our smoke, his row in gold.
- **Map choice:** a proper painted map with something standing on it, as Mystara does it.

---

## PART 3: THE PASSWORD

His question: "if two players have the exact same mods can we make a password ssytem so that if i gave you my password you could
load my run or my seed or my loadout?"

**Yes.** Half of it exists. A route is drawn from its seed by the mod's own dice (`handler.zs` `Dice`, `BeginBuild`), so the same
maps and the same seed already give the same fifteen maps on two machines.

| Password for | What is in it | Length (estimate) |
|---|---|---|
| **Seed** | the seed | the 6 digits already on the board |
| **Run** | seed, the way taken, stage, continues, skill, a check on the mods, a check on typing | about 12 letters |
| **Run and loadout** | all that, plus guns, what is in each hand, ammo, health, armor, score, gun levels | about 40; near 60 with every Gun Bonsai VR upgrade |

How:

- **Letters:** A to Z without I and O, and 2 to 9. That is 32, five bits each, and nothing gets misread. Shown in groups of five.
- **Mods check:** a hash of the sorted map names and the sorted gun class names, not file names, because people rename files. If it
  does not match, say so plainly and load nothing. Which words it says is his to write.
- **Guns** are stored as places in the sorted list of guns, so both machines count the same way.
- **Load order:** `MapList` follows load order today. Sort it by name first, or two players with the same mods in another order get
  different routes. This changes what existing seeds give, so do it before anyone shares one.
- **Typing it in a headset:** the same three-letter entry GAME OVER uses, longer. Forward and back change a letter, sideways moves, fire
  takes it. Learn from Red Earth's own screen.
- **Where:** MEMORY CARD on the title is the natural home. He decides.
- **Ranking:** a run begun from a password can be typed by anyone. Default: it does not go on the ranking. He decides.
- **Prove it:** make a password in one fresh install, type it in another, and compare all fifteen maps, both hands, ammo and health.
  Then try it with one mod missing and with one letter wrong.
