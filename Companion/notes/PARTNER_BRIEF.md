# Research prompt: how a partner thinks (2026-12-24 11:30)

The owner, 11:26: "now i do companion ai research with a detiale dprompt from you". He runs it himself. What it says about how he thinks today was read in
`zscript/rsqco/marine.zs` (Think, Pick, Choose, FightMove, the constants) and `trust.zs`. The answer goes in `Companion/notes/PARTNER_REPORT.md`, never the engine survey.

---

RESEARCH TASK: how the best computer-controlled partners in games think, decide and behave, so mine can be the best one ever made.

I need rules and numbers a programmer can build from. No code. No general advice such as "make him feel alive".

WHO HE IS
Rip Van Tear is a second marine who plays classic Doom beside me in PC VR, like a co-op friend in the room. The engine is QuestZDoom 17.3, script mods only: no engine changes. He is also someone I can fight 1 v 1, be hunted by, be against, break up with and make up with. Everything he does is done by code, on my own PC. No online services and no language models.

HOW HE THINKS TODAY (so you know what is missing)
- 35 times a second he runs down a fixed list: am I down, is my friend down, are we duelling, dodge, fight, then each special move in turn, then follow. The first one that wants him gets him. Nothing weighs one choice against another, and nothing plans ahead.
- He picks a target by a score: nearest first, with big bonuses for a monster that is attacking me and for one I threw in the air. He leaves alone the monsters I hurt in the last 5 seconds, or stops at their last point of health, so the kill is mine.
- He picks a gun by distance and by how tough the monster is. He reloads by hand. He never shoots through me and never fires a rocket that could hurt me.
- He sees 1024 units (about 41 metres), reacts in 9 tics (0.26 seconds), turns his aim at most 10 degrees a tic, and forgets a monster he has not seen for 5 seconds.
- In a fight he keeps his gun's best distance, sidesteps, changes direction, and stays within about 320 units (13 metres) of me. Otherwise he stops 80 to 128 units (3 to 5 metres) from me and follows the exact trail I walked. He cannot find his own way through a map.
- He dodges missiles, throws grenades, blocks with a shield, kicks, punches, hands me ammo and health, points out a monster behind me, picks me up when I am down, and bumps fists.
- He has a hidden trust number, 0 to 100, that only changes a little: how far from me he fights and how close he stands to monsters.
- WHAT HE DOES NOT DO: read how dangerous the whole fight is, retreat, use cover, hold a doorway, watch my back on purpose, split a crowd with me, notice how I play and change to suit it, remember anything that happened, or show what he is about to do.

THE LIMITS (every answer must fit these)
- Script runs 35 times a second. One tic is 28.6 milliseconds. Fights can have 100 or more monsters. Checking lines of sight is expensive, so say how often each decision must really be made.
- One map unit is about 4 cm at his size. A Doom marine runs very fast: 8 to 16 units a tic. Give distances in metres AND units, times in seconds AND tics.
- Doom maps have no cover points, no markers and no navigation mesh. He can trace lines, measure floors, ceilings and walls, and knows where both of us have walked.
- HE DOES NOT TALK. No spoken lines, no text. Everything he tells me must come from his body, his head, his hands, his gun, the way he moves, a laser, or a buzz in my controller.
- It is VR. I see him from half a metre to 10 metres away. He must never crowd me, block me or move my view.
- It is a free mod. For any code you find, say the licence. GPL code can be read for ideas and numbers but not copied. Use nothing from Brutal Doom.

ALREADY READ: do not repeat these
Quake III's bot source, the Left 4 Dead "AI Systems" slides from 2009, Valve's Source SDK 2013 companion and follow code, the MBF helper dogs, the GZDoom bots, and Panwar's "The NPC AI of The Last of Us" paper.

The parts are in order of importance. Finish A, B and C completely before you start D. If you run out of room, say which parts were not done.

PART A. THE BEST PARTNERS, AND WHAT EXACTLY MADE THEM GOOD
Find the developers' own words: talks, book chapters, postmortems, interviews. At least:
- Ellie, The Last of Us: Max Dyckhoff's chapter "Ellie: Buddy AI in The Last of Us" (Game AI Pro 2, chapter 35; try gameaipro.com) and his GDC 2014 talk. Also Ellie and the companions in Part II.
- Atreus, God of War 2018 and Ragnarök: the GDC talks and interviews about his combat design.
- Elizabeth, BioShock Infinite. Alyx, Half-Life 2 and its episodes. Trico, The Last Guardian. Pawns, Dragon's Dogma 1 and 2. D-Dog and Quiet, Metal Gear Solid V. The party in Final Fantasy XV. The squad in Republic Commando. Halo's marines and the Arbiter. BT, Titanfall 2.
- The famous bad ones, and exactly why: Sheva in Resident Evil 5, Natalya in GoldenEye, Daikatana's partners, and others players still complain about.
For each give:
1. How he picks what to shoot, when he holds fire, and how much he really kills. Did they lower his damage or accuracy on purpose? To what numbers?
2. Where he stands, how the spot is chosen, and how he stays out of the way.
3. What he does for the player, how often, and what stops it from being annoying: timers, limits, conditions.
4. What cheats they used, and which ones players noticed.
5. The rule the team would not break. What they tried that failed.

PART B. HOW HE SHOULD DECIDE
1. Compare the ways of deciding used in shipped games: scoring every option (utility AI), behaviour trees, planning (F.E.A.R.), and a director above the character. Which suits ONE partner in script with about 25 possible actions, and why? Name the shipped game for each.
2. For utility AI: real published examples of the scores. Which inputs, which curves, how a tie is broken, how flip-flopping is prevented (minimum time in an action, a bonus for the current one).
3. How to put one number on how dangerous the fight is right now, from monster types, distances, how many are aiming at us, our health and our ammo. Any published formula or bot that does it.
4. How often each kind of decision is made: target, gun, position, action. Real numbers.
5. How he can choose where to stand with no cover points in the map: published methods for scoring spots from line traces (doorways, corners, high ground, crossfire, my blind side). How many spots, how many traces, how often.

PART C. FIGHTING AS TWO
1. What good human pairs actually do in co-op shooters: spacing, crossfire, covering a reload, who goes through a door first, who watches behind, falling back together. Studies, coaching guides and military two-man drills, turned into rules with distances and times.
2. How a partner splits a crowd with a human who gives no orders. How he can tell which monsters I have taken from where I look, aim and move.
3. When he should help and when he should leave me alone. How games stop a partner from stealing the fun: kill limits, damage limits, letting the player finish. Real numbers.
4. How he covers my reload, my low health and my retreat. When he should call a retreat himself, and how he shows it without words.
5. Doom itself: which monsters must die first (arch-vile, pain elemental, chaingunner, revenant and so on), making monsters fight each other, dodging patterns, and how expert co-op players divide the work. Find real expert sources. Also any existing Doom partner or bot mods worth studying, with licence.

PART D. LEARNING ME, AND REMEMBERING
1. Games whose AI learns from the player: Killer Instinct's Shadows, Forza's Drivatars, Dragon's Dogma's pawns, Metal Gear Solid V, others. What was stored, how much play it needed, what the player noticed.
2. What a simple script could count about me, with no machine learning: favourite distance, favourite gun, how often I charge, which side I turn to, when I run low, what I always forget. How he should use each one, and how slowly.
3. What memories players love a character to have, and how to show one without words.

PART E. BODY LANGUAGE: A PARTNER WHO DOES NOT SPEAK
1. How games show what a silent character is about to do: head first, then shoulders, then gun; pointing, waving, a glance, a pause. Timings where published. Study Trico, Ico, Half-Life 2 and Alyx, Journey, Star Wars droids, D-Dog.
2. Which hand and body signs people understand without being taught, from real studies, and military hand signals an ordinary person can read.
3. How often he should look at me, for how long, and from how far away in VR. What makes people feel watched, ignored or cared for.
4. What he should do when nothing is happening: how many idle actions, how often, before they feel repeated.

PART F. THE RIVAL: HUNTING ME AND BEING AGAINST ME
1. How the best hunters work: the alien in Alien: Isolation (its two brains), Mr. X in Resident Evil 2, Nemesis, Jack Baker, bots in Counter-Strike. What they know, what they only pretend not to know, how pressure rises and falls. Real numbers.
2. How to make an equal opponent believable: what fooled the judges in the BotPrize contest, reaction times, aim errors, mistakes, tilt, revenge.
3. How the same character can be a loved partner and a real rival. Games that did both, and what players said.

PART G. PERSONALITY AND ATTACHMENT
1. What makes players love, protect and miss a partner. Studies and postmortems, not lists of favourites.
2. How games build a personality from a few numbers: which numbers, their ranges, and how many a player can really tell apart. Examples: Quake III, The Sims, Left 4 Dead, Crusader Kings, Middle-earth: Shadow of Mordor.
3. Trust and friendship systems: what raises and lowers them, how fast, how the player finds out, and what should change at each level.

RULES FOR THE ANSWER
- Every number needs its source: link, and the page, slide, or time in the video.
- Mark every finding as one of: [SOURCE] you read it there, [SECONDHAND] someone else reported it, [GUESS] your own reasoning. Never present a guess as a fact.
- Do not put [SOURCE] on a number you changed or used for a different purpose than the source did.
- If you cannot open something or cannot find a number, say so. Do not fill the gap.
- Where sources disagree, show both.
- Do not invent names, dialogue or lore.

WHAT TO HAND BACK
One Markdown file called PARTNER_REPORT.md, in this order:
1. One page in plain words: the ten findings that matter most.
2. HIS BRAIN, AS YOU WOULD BUILD IT: how he decides, the list of his actions, what goes into each score, how often each decision is made. Mark each number [SOURCE] or [GUESS].
3. The 15 changes that would make the biggest difference to him, ranked. For each: what I would see, what it needs, and how hard it is with the limits above.
4. A table of every distance, time, chance and limit you found, with its game and its source.
5. Parts A to G in full, as tables where possible.
6. The mistakes that make players hate a partner, and which of them he makes today.
7. What you could not find or did not get to.
