# Research prompt: the saber duel and more moves (2026-12-24 11:12)

The owner, 11:11: "give me detailed prompt and i will do dedicated research". He runs it himself. It stands on its own: that chat has none of our files.
The answer goes in `Companion/notes/SABER_REPORT.md`, never the engine survey. Where the numbers come from: blade 26 units, `blade.zs`; 4.02 cm a unit,
`MOVEMENT_SOURCES.md`; what a clip holds, `tools/mocap/bvh2moves.py`; his cut 45 tics, landing on tic 23, `tools/mocap/clips.txt`. The Jedi source is read by
the build lane itself (cloned at e0d2d8ed), so the prompt asks only for what is not in the code.

---

RESEARCH TASK: a VR lightsaber duel against a computer-controlled partner, and a wider set of close-combat moves for him.

I need facts and numbers a programmer can build from. No code. No general advice.

WHO HE IS
Rip Van Tear is a computer-controlled marine who plays co-op beside me in classic Doom, in PC VR. The engine is QuestZDoom 17.3, script mods only: no engine changes. He already follows me, shoots, throws grenades, shield bashes, punches, kicks, and fights me 1 v 1 with guns. Now I want a lightsaber duel with him, both of us with a blade out, and more close-combat moves in general.

THE LIMITS (every answer must fit these)
- The game thinks 35 times a second. One tic is 28.6 milliseconds. Give timings in milliseconds AND in tics.
- One map unit is about 4 cm at his size. Both blades are about 26 units, roughly 1 metre.
- The game knows where my real hands are and how they are turned, every tic, so it knows where my blade is and how fast it moves. It cannot stop my real arm. All it can do is sound, sparks, a controller buzz, and what HE does. It must never shake, push or turn my view.
- His body is 15 stiff pieces. Each arm and leg is a two-bone limb the code can aim anywhere. His moves come from real motion capture: for every tic, where the hips, chest, head, wrists and ankles are. The code can bend a filmed move so his blade reaches a point.
- He has ONE saber move now: a one-handed slash 45 tics long (1.3 s) that lands on tic 23 (0.66 s). No guard, no parry, no saber footwork, and our blades pass through each other.
- It is a free mod. Anything that ships inside it must have a licence that allows changing it and passing it on. GPL code can be read for ideas and numbers but not copied. Use nothing from Brutal Doom.

PART A. HOW A GOOD SWORD DUEL IS BUILT
Study Jedi Outcast, Jedi Academy and their mods (Movie Battles II, Open Jedi Project), then Sekiro, For Honor, Blade Symphony, and any other melee game with well documented timing.
My programmer already has the Jedi Academy source code and is reading it. So do NOT describe the code. Find what is not in it: the developers explaining why (for example the long JKHub thread "Ask me anything about the Jedi source code"), what players say makes those duels great or bad, and what the big mods changed about blocking and why.
For each game give:
1. How many attack directions and how many block directions.
2. Wind-up, hit and recovery times, and the parry window.
3. What happens after a block, a perfect parry, a clash and a blade lock.
4. What stops someone from just blocking forever, and from just swinging wildly.

PART B. WHAT CHANGES IN VR
Study Until You Fall (Schell Games' two GDC talks and interviews), Broken Edge (Trebuchet), Vader Immortal's Lightsaber Dojo (ILMxLAB), Blade and Sorcery, Asgard's Wrath, Swordsman VR, Battle Talent, Ironlights, and the research paper "Touché: Data-Driven Interactive Sword Fighting in Virtual Reality" (Dehesa et al., CHI 2020: read the whole paper).
Answer each of these:
1. How long before a hit lands must the attack be shown, for a normal player to block it in VR? Give numbers.
2. How exact must my block be: angle, distance, timing? How do they forgive near misses?
3. My blade meets his, but my real arm keeps going. What does each game do so it does not feel fake?
4. How do they stop fast wrist flicking from winning?
5. How does he block MY swing: does he read it early, guess, or cheat? How early can a swing's direction be known from the hand's movement?
6. How far away does he stand, and how do they stop him standing inside me, or me walking through him?
7. What controller buzz goes with a block, a clash, a parry, a hit, and blades held together? Give length and strength if anyone published them.
8. Is there a blade lock in any VR game that works? How?
9. What makes players sick or tired, and how long is a good duel?

PART C. REAL SWORD FIGHTING AND FILM FIGHTS
1. The smallest set of guards, cuts and parries that covers the whole body. Use sabre fencing, longsword and kendo. Give a table: each cut, where it starts, where it ends, which parry stops it, and which cut follows most naturally from that parry.
2. Footwork: advance, retreat, lunge, circling, with distances and times.
3. Measured times for real cuts and lunges, and measured human reaction times to them, from sports science papers.
4. How stage and film fighters make a fight look dangerous and readable, including how the Star Wars duels were worked out (Nick Gillard and others). Which of those tricks work when you stand inside the fight?
5. One hand or two: which reads better and which suits a duel against someone in VR?

PART D. HOW HE SHOULD THINK
1. How do good duelling opponents choose between attack, wait, feint, parry, step back and counter? Give real rules and real numbers wherever they are published.
2. How do they lose fairly: what mistakes do they make, how often, and how do they show them?
3. How do they adapt to a weak or strong player without it being obvious?
4. How do you make a duel with a FRIEND feel different from a fight with an enemy: respect, showing off, letting you up, wanting a rematch?

PART E. MOTION CAPTURE I CAN USE (the most important part)
We already have the free Carnegie Mellon (CMU) library. It has only three sword clips (02_07, 02_08, 02_09), so do not list CMU sword clips.
Find real, FILMED sword motion: cuts from every direction, parries, guards, lunges, saber footwork, being hit or staggered, blade locks, two people fighting. Look at everything you can find, and check at least these:
- Touché's data, researchdata.bath.ac.uk/754, animation_data.zip: what moves are in it, how many, how many frames a second, which joints, is the sword itself recorded?
- Quaternius Universal Animation Library 1 and 2: filmed, or animated by hand? Which sword moves are free, which are paid?
- The KinemIQ site's free fighting and sword clips: where each one really comes from.
- HDM05, KIT Whole-Body Human Motion Database, AMASS, LAFAN1, Bandai Namco, Mixamo, Rokoko, ActorCore, Truebones, and any university fencing, kendo, longsword or stage combat recordings.
For each give: direct link, exact clip names, what each shows, one-handed or two-handed, file format, frames a second, the exact licence, and a plain YES or NO: may a free mod ship a changed version of it? If the licence is unclear, say UNCLEAR.

PART F. MORE MOVES IN GENERAL
He already has: gun butt, punch, front kick, hook kick, uppercut, shield bash, one saber slash, throw, dive roll, duck, shove, being knocked down and getting up. From CMU we can also add karate forms, front, side and roundhouse kicks, blocks, punch combos and boxing.
1. Which 15 moves would add the most to a fighting partner you see from 1 to 10 metres away in VR? Rank them and say why. Think of: dodges, blocks, reactions to being hit, finishing moves, team moves done with me, and moves for when he is surrounded.
2. Look at how the best computer-controlled partners fight up close (God of War's Atreus, The Last of Us, Gears of War, Halo's marines, Half-Life: Alyx, others). What do people remember about them?
3. Which two-person moves work in VR when one of the two is a real player whose body cannot be moved?
4. For each of the 15, name a free filmed clip, with the same details as Part E, or say NONE FOUND.

RULES FOR THE ANSWER
- Every number needs its source: link, and the page, time in the video, or section.
- Mark every finding as one of: [SOURCE] you read it there, [SECONDHAND] someone else reported it, [GUESS] your own reasoning. Never present a guess as a fact.
- If you cannot open something or cannot find a number, say so. Do not fill the gap.
- Where sources disagree, show both.
- Do not invent names, dialogue or lore.

WHAT TO HAND BACK
One Markdown file called SABER_REPORT.md, in this order:
1. One page in plain words: the ten findings that matter most.
2. THE DUEL, AS YOU WOULD BUILD IT: number of cuts and parries, a timing table in milliseconds and tics, distances, what happens on block, clash, parry and hit, how he decides, how he makes mistakes, how a duel is won. Mark each number [SOURCE] or [GUESS].
3. A shopping list of clips: the smallest set of filmed moves needed for that duel, each with its link and licence, and what is still missing.
4. The 15 moves from Part F, ranked, each with its clip.
5. Parts A to F in full, as tables where possible.
6. What you could not find.
