# Rip Van Tear, Pass Two: What Developers, Drills and Hunters Add

The strongest new finding is that the best partners are not built to be the most effective fighters. They are built to be easy to read and to give the player the win. Days Gone lets the player's flank succeed for a set time. Final Fantasy XV pulls a buddy off his own plan to open an escape route for a surrounded player. BioShock Infinite moved Elizabeth out of view in combat because being on screen made her the centre of attention. Rip should copy those three moves.

## TL;DR
- **New rules you can build:** Days Gone (Karlsson, Game AI Pro Online 2021 ch. 12) publishes a full "who is winning" formula with 5 bands, plus a frontline-and-lanes way of placing allies. Both fit Doom without nav meshes, and they give Rip a second danger number next to the pass-one "seconds left to live".
- **Two pass-one conclusions need changing:** "stay close and visible" should become "visible when calm, at the edge of view in combat" (Elizabeth, Alyx). "Never weaken his bullets" is confirmed: Naughty Dog dropped fake ally damage in The Last of Us Part II.
- **Numbers that were not available in pass one:** trade windows of 0.5–5 s (17–175 tics), with 3 s (105 tics) the most common; preferred eye contact of 3.3 s (about 115 tics); Killer Instinct Shadows need 3 matches before they work and keep up to 40; a basic Drivatar takes "about three races" (Dan Greenawalt, Turn 10, in a 2013 GamesBeat interview); Alien: Isolation menace settings from mod data (30 s timer, up to 4 menaces, 45–60 s backstage). Many items in Parts A, D, E and G could not be found. The list is at the end.

## How to read this report
- [SOURCE]: I read it in the document named.
- [SECONDHAND]: a journalist, fan wiki, transcription or forum reported it.
- [GUESS]: my own translation for Rip. It is never a fact.
- Conversions used throughout: 1 m ≈ 25 map units; 1 s = 35 tics; 1 tic = 28.6 ms.
- When I convert a source's number or use it for Rip, the converted or reused value is labelled [GUESS].

---

## Part A: Developers' own words, game by game

### A1. Final Fantasy XV buddies (Miyake et al., Game AI Pro 3, ch. 11, gameaipro.com)

| Question | Finding | Tag / location |
|---|---|---|
| 1. What he shoots | A target-select node picks one enemy from a target list. Its settings are minimum and maximum distance, minimum and maximum angle, and a priority setting. No values are published. | [SOURCE] §11.9, p. 155–156 |
| 1. Seeing | Monster vision is two fan shapes: a wide one, and a narrow one for more precise detection. Anything inside either goes on the target list. | [SOURCE] §11.9, p. 155 |
| 2. Where he stands | Nothing published on positioning. | Not found |
| 3. What he does for the player | A "meta-AI" (director) watches the battle. When the player or a buddy is in danger, it picks the most suitable buddy, for example "the nearest buddy who is not attacking". That buddy must stop his own AI and obey. There are four orders: save a player or buddy in danger; let a surrounded player escape; follow an escaping player; obey team tactics. | [SOURCE] §11.8, p. 154 |
| 3. Looking around | "Parallel thinking": one state machine runs the behaviour while a second, separate one makes the character look at a target that suddenly appears. The character can look around while it keeps attacking. | [SOURCE] §11.5.2, p. 150 |
| 4. Cheats | None stated. | — |
| 5. Unbreakable rule | Body states forbid actions. For example, a character climbing a ladder cannot shoot. The body layer tells the AI about reactions only it knows, such as being knocked back. | [SOURCE] §11.11, p. 156–157 |

What it means for Rip:
- [GUESS] Give Rip two threads. A slow "plan" thread runs every 9 tics (about 0.26 s). A cheap "head" thread runs every tic and turns his head toward any new sound or monster. The head turn tells you what he noticed without any line-of-sight trace.
- [GUESS] Copy the "let the surrounded player escape" order directly. When at least 3 monsters are within about 4 m (100 units) of you and are spread over more than 180° around you, Rip drops his target. He then shoots whichever monster stands on your best way out, meaning the direction of your most recent walked path.
- [GUESS] Copy the body-state veto. While Rip is in a "not allowed to shoot" body state (jumping a gap, crossing in front of you), the gun is lowered and the laser goes off, so you can see he cannot fire.

### A2. Days Gone squads (Karlsson, Game AI Pro Online Edition 2021, ch. 12, gameaipro.com; GDC 2021 talk)

These are enemy squads, but the rules transfer to a single ally almost unchanged. This chapter is the most useful new source for Rip.

| Question | Finding | Tag / location |
|---|---|---|
| 1. When to press or hold | Each AI computes Confidence as a ratio. On top: its own strength, plus every friend's strength scaled by that friend's confidence, plus the strength of enemies its squad has killed. Underneath: every enemy's strength scaled by confidence, plus the strength of friends lost. The ratio is compared with thresholds to give 5 levels: panicked, worried, neutral, confident, heroic. | [SOURCE] §3, §3.1, p. 2–3 |
| 1. Strength | Base strength depends on how one faction rates another. It is multiplied for armour, weapon deadliness, being wounded and being suppressed. A panicked unit's strength is added to the enemy side. | [SOURCE] §3.1, p. 3 |
| 1. Memory of losses | Kills and losses stay with the squad after combat. They fade "on a timescale much longer than a normal combat encounter". | [SOURCE] §3.1, p. 3–4 |
| 1. Reading the player | A player who stays still slowly raises the AI's confidence, faster if hunkered in cover. A player who charges or melees, or who has the AI as their aim-assist target, lowers it. | [SOURCE] §3.3, p. 4 |
| 2. Where they stand | A "Frontline" runs between the friendly centre of gravity and the enemy centre of gravity. In front of the nearest enemy is a fixed-depth "Neutral Area" that no member may enter. | [SOURCE] §5, p. 5–7 |
| 2. Spacing | Frontline width is the larger of two values: the enemy spread plus a margin, or all members standing abreast at a minimum gap. That width is cut into one "Lane" per member, and each member picks a spot inside its own lane. Lanes are handed out so that total movement is smallest. | [SOURCE] §5, §5.1, p. 6–7 |
| 2. Behaviour by band | Worried or lower: retreat. Neutral: hold distance. Confident or higher: press. If anyone is out of position, form up first. | [SOURCE] §6, p. 8 |
| 2. Retreat | Members retreat in waves: half move a short way while half give covering fire. The movers are those closest to the frontline or without cover. | [SOURCE] §6.3, p. 9 |
| 2. Advance | The members farthest back advance first. Flankers always leave the rear open so the enemy can retreat. | [SOURCE] §6.4, p. 9–10 |
| 3. Avoiding jitter | The frontline moves only when its position or direction changes by more than a threshold. Each second it may move only a capped percentage toward the new value, faster when the difference is large. No numbers are published. | [SOURCE] §7.1, §7.3, p. 10–12 |
| 4. Cheats players benefit from | Enemy flankers are ignored "for a set amount of time" so the player's flank works. The goal is stated as "good-looking combat" rather than "most effective behavior". | [SOURCE] §7.2, p. 11 |
| 4. Fast players | If the player is the only enemy and moves faster than a set speed, the AI just keeps firing. It repositions only after the player stops. | [SOURCE] §7.5, p. 14 |
| 5. Unbreakable rule | No mixing of the two sides. Mixing makes it hard for the player to tell who is winning or to read intent. | [SOURCE] §4, p. 5 |

What it means for Rip:
- [GUESS] Lanes for two. The fight direction runs from your position to the centre of the monsters Rip knows about. Rip's lane is beside you, square to that line, 2–4 m (50–100 units) to the side. He never enters your lane, so he can never be in your line of fire or your view.
- [GUESS] Neutral Area. Rip never stands closer to the nearest monster than you do, minus 1 m (25 units). This keeps him level with you or behind you and never out in front.
- [GUESS] Update speed. Recompute the fight direction every 17 tics (about 0.5 s). Move Rip's spot only if the direction has turned more than 30° or the monster centre has moved more than 3 m (75 units). This is the Doom version of Karlsson's threshold.
- [GUESS] Fast player. If you move faster than 10 units a tic, Rip holds his spot and shoots. He re-picks a spot only after you have moved less than 2 units a tic for 18 tics (about 0.5 s). In VR this also keeps him from crossing your path while you dash.
- [GUESS] Falling back together. In the retreat band, Rip moves only while you are firing and fires while you move, in hops of 3–5 m (75–125 units).
- [GUESS] Let the player's flank work. If you go round the side, Rip stays on the front and keeps the monsters facing him for at least 5 s (175 tics).

### A3. Elizabeth, BioShock Infinite (Abercrombie, GDC 2014, "Bringing BioShock Infinite's Elizabeth to Life: An AI Development Postmortem")

I read two press reports of the talk (The Escapist, GamesBeat/VentureBeat) and an interview (Yahoo News). I did not open the talk itself, Shawn Robertson's talk, or the GAME Watch Impress report.

| Question | Finding | Tag |
|---|---|---|
| 1. Combat role | She is a combat partner through item tossing and calling out enemies such as snipers. Players often could not tell where she was pointing, so a theatre-style "spotlight" icon was added on the enemy she called out. | [SECONDHAND] Escapist; GamesBeat |
| 2. Where she stands | "Goal side" pathing, borrowed from football: she stays on screen, between the player and where the player is heading. It is credited to Tim Austin and arrived only in the final year of development. | [SECONDHAND] Escapist; GamesBeat |
| 2. Combat placement | At first they kept her on screen in combat, but she became the centre of attention, which frustrated players. They decided players would not notice her off screen, so combat placement focused on item tossing instead. | [SECONDHAND] Escapist |
| 3. Kindness limits | Abercrombie said Liz could never nag the player, and every behaviour was checked against "Are we annoying the player?". | [SECONDHAND] Yahoo News interview |
| 3. Downtime | "Look at markers" carry an interest level, an interaction time and a distance. Smart terrain lets her sit or lean. Behaviours were exaggerated, or she called out, so the player actually saw them. | [SECONDHAND] Escapist |
| 4. Cheats | She was teleported, while off screen, to a convenient spot for an item toss. She was quietly teleported to the player's side if the player got too far ahead. Abercrombie: players "will only know what they see on the screen". | [SECONDHAND] Escapist; GamesBeat |
| 5. Lessons | The systems were built slowly over about four and a half years. His closing points: be player-facing, and think about theatre (exaggeration, blocking, improvisation, spotlights). | [SECONDHAND] GamesBeat |

What it means for Rip:
- [GUESS] Rip has no voice, so the spotlight becomes his laser. When he marks a dangerous monster, he holds the laser dot on it for 1 s (35 tics) before firing and gives one short controller buzz.
- [GUESS] Rip can only be moved while out of sight. A teleport is allowed only when your view direction is more than 100° away from him, he is more than 12 m (300 units) away, and a single line trace confirms you cannot see the destination. Never teleport him into the 0.5–10 m zone around you.
- [GUESS] Goal side. When you are not fighting, place Rip ahead of you, 20–40° off your path line, 3–6 m (75–150 units) along your most recent walked direction. He is visible without being in your way.

### A4. The Last of Us Part II companions (Anthony Newman, co-director, GameSpot interview, 2019)

- [SECONDHAND] Newman: in "almost all" earlier Naughty Dog games, allies did "fake damage", with bullets "clearly doing way less damage than yours". In Part II, an ally's bullets do "exactly as much damage as yours do".
- [SECONDHAND] Newman: the first game had a stealth mode in which buddies "will just never be seen". The risk of real stealth is that Ellie could "hang way, way back", and then "you feel lonely".
- [SECONDHAND] Naughty Dog also said Part II buddies "stay out of your way", building on buddy stealth from Uncharted 4 (GamingBolt).
- [GUESS] For Rip: keep his damage equal to yours, as pass one concluded. Control his kill share through when he chooses to fire, not by weakening his bullets.

### A5. Halo (Damian Isla, Develop 2008, reported by Gamasutra/Game Developer)

- [SECONDHAND] Isla described the AI as a system to facilitate "a player experience" built from "30 seconds of fun" moments, with 200–300 of them back to back making a game. The three design principles were territory, a limited knowledge model and satisfying enemies.
- [SECONDHAND] "Each AI has an internal model of each target, and that model can be wrong… This allows the AI to be surprised by you."
- [SECONDHAND] Marine durability comes only from a fan wiki (Halopedia): on Heroic in Halo 3, a marine takes about 24 assault-rifle shots. In Halo CE, killing too many friendlies makes them turn on you (Wikipedia).
- I found nothing from Bungie on marine kill limits, accuracy numbers, or the Arbiter as an ally.
- [GUESS] For Rip: keep a "last known position" for you and for each monster, and let it be wrong. If you vanish behind a door, Rip looks where you were, not where you are. This makes the hunt and hide-and-seek modes fair.

### A6. Alyx, Half-Life 2 and Episode One (developer commentary, fan transcription on Combine OverWiki; Wikipedia)

- [SECONDHAND] Erik Wolpaw: "If you don't like Alyx, you're not going to have much fun with Episode One". Being likeable was a crucial design goal.
- [SECONDHAND] Chet Faliszek: in early versions, Alyx was "much more vocal about giving the player hints". This was cut back.
- [SECONDHAND] Steve Kalning: a primary goal was to convey that Alyx and the player are a team.
- [SECONDHAND] Ido Magal: Alyx is deliberately separated from the player for the strider battle, "to make the strider battle a more intimate combat experience".
- [SECONDHAND] Half-Life 2 commentary: characters flag "opportunities for speech" on events such as spotting the player, getting hurt, firing their last round, or meeting overwhelming enemies.
- [SECONDHAND] Wikipedia, citing Valve: Alyx was coded to avoid repetitive lines and routines. Her input was scaled back so players would not feel pressured. In "hero moments" she watches and praises while the player wins alone.
- [GUESS] For Rip: build a hero-moment rule. When you engage the biggest monster in view (Cyberdemon, Spider Mastermind, Baron) and your health is above 50%, Rip switches to support. He shoots only small monsters heading for you and leaves the big one to you. When it dies, he faces you within 1 s (35 tics) and does a short gesture.

### A7. Trico, The Last Guardian (Ueda, via press)

- [SECONDHAND] Ueda told Edge: "This creature isn't like the cute pets that exist in other games, or an ally that's really useful." Disobedience was intended. Trico's eye colour shows its mood, pink for anger or wariness (Kill Screen report).
- [SECONDHAND] Ueda wanted a "good balance between Trico doing his own thing and also listening to the boy" (KeenGamer). Many reviewers, including Polygon, complained that getting Trico to cooperate was the hardest part of the game.
- I found no timings or numbers from Ueda, and no GDC or CEDEC talk text.
- [GUESS] For Rip: some willfulness is good for character but expensive in a shooter. Limit it to calm moments, for example a delay of up to 2 s (70 tics) before following you away from something he is looking at. Never delay him in combat.

### A8. Pawns, Dragon's Dogma 1 and 2

- [SECONDHAND] Itsuno (Game Developer, 2024): pawns sent into other players' worlds return with knowledge of places, puzzles and tactics.
- [SECONDHAND] Players report that pawns unlock "knowledge flags" (such as an enemy's weakness) and make an audible cue when they learn something new (Steam forum). This is player testimony, not developer confirmation.
- [GUESS] For Rip: when he "learns" something, show it once. For example, the first time you use a door to break line of sight and he copies it, he stops, looks at the door, then looks at you for 1 s (35 tics).

### A9. Not researched in this pass (Part A)
Atreus in Ragnarök, D-Dog and Quiet, Republic Commando, BT, Sheva developer comments, Natalya, Daikatana, Game AI Pro 2 ch. 36, Game AI Pro Online 2021 ch. 11 and Game AI Pro 3 ch. 35. See the final list.

---

## Part C: What good human pairs do

### C1. Trade windows: avenging the partner (coaching guides and stats sites)

| Source | Window | Tag |
|---|---|---|
| Riptide (Valorant stats) | A death is "traded" if the killer dies within 3 s; a "fast trade" is within 2 s. Riptide's guide "Valorant Trade Kills Explained" puts the trade-kill rate at about 16% of kills and traded deaths at about 17% of deaths. | [SECONDHAND] riptidestats.com |
| Untraded (CS demo analyser) | Default window 5.0 s. A trade opportunity requires a teammate within 1300 Counter-Strike units of the killer who saw the killer. Only 14% of opportunities were converted. CS units are not Doom units and are not converted here. | [SECONDHAND] app.untraded.gg |
| Boosteria (CS2 guide) | Kill within about 0.5–1.0 s of the teammate's death. | [SECONDHAND] |
| Alviran (Valorant guide) | If you cannot join within about 1 s, you are "nearby but not in trade range". | [SECONDHAND] |
| bo3.gg (CS2) | The window "closes within one to two seconds". Do not trade if three seconds have passed and the enemy moved. | [SECONDHAND] |
| Road2Radiant | "No guide I read gives a distance in meters or seconds"; the stance is close but not stacked. | [SECONDHAND] |

The sources disagree, from 0.5 s to 5 s (17–175 tics). Coaching guides favour 0.5–2 s; stats tools use 3–5 s.

What it means for Rip:
- [GUESS] Trade rule. When a monster damages you, it becomes Rip's top target within 18 tics (about 0.5 s) if he has a line to it, which needs one trace. He keeps it top for up to 105 tics (3 s), then lets the normal score decide.
- [GUESS] Spacing for trading. Two doom-marines cannot be "stacked" by one hitscan blast if they are 2 m (50 units) or more apart sideways. Rip's lane distance of 2–4 m (50–100 units) meets this and keeps him close enough to see the same monster.

### C2. Two-man room entry (Army battle drill and police/CQB training slides)

- [SECONDHAND] Battle Drill 5, "Enter Building/Clear Room" (university ROTC copy). The second man must clear the entry point, clear the immediate threat area, clear his corner, and move to a dominating position on his side of the room. If the room is very small, a man calls "short room" and the next man stays outside. Two- and three-man teams are used when four are not available.
- [SECONDHAND] CQB training slides, "CQB Entry Tactics". Number 1 runs the long wall to about 2/3 of the room's depth. Number 2 goes the opposite direction and sets a point at least 3 ft (0.91 m, about 23 units [GUESS conversion]) inside the room and 3 ft off the wall. Threats are engaged while moving to the point. "Two shooters in a room minimum."
- [SECONDHAND] Modern Milsim podcast: the second man goes through immediately behind the point man, then moves the opposite way along the near wall; his first job is the near corner on his side.

What it means for Rip:
- [GUESS] Door rule. If you go through a doorway first and turn left, Rip enters within 18–35 tics (0.5–1 s), turns right, and stops about 1 m (25 units) in from the door line and 1 m (25 units) off the wall. He faces the half of the room you are not facing.
- [GUESS] "Short room". If wall traces in four directions find the room less than about 4 m (100 units) across, Rip stays outside the door and faces back the way you came. That covers the rear and avoids crowding you.
- [GUESS] Who goes first. You do, unless you stop for more than 3 s (105 tics) within 2 m (50 units) of a closed door. Then Rip may go first, which tells you he is ready, but he must not open the door unless you have opened that door type before.

### C3. Doom expert play: monster priority and infighting (Doomworld forums, community guides)

- [SECONDHAND] Kill hitscanners first if they have a shot at you. Pain Elementals and Arch-viles are high priority and should be killed aggressively as soon as they appear (Doomworld, "tips for classic doom: general").
- [SECONDHAND] Pain Elementals are "the worst enemies to leave infighting" because they kill nothing and only make more Lost Souls. Arch-viles can undo infighting kills by raising the dead. Circle-strafe so that projectiles from far monsters hit near ones (Doomworld, "ANY TIPS for playing SLAUGHTER MAPS").
- [SECONDHAND] Close a door before it finishes opening. Monsters can see you through the crack but cannot reach you, so they often end up infighting (Doomworld).
- [SECONDHAND] Experienced players warn that a fixed priority list "will hard-cap your skill level". Any monster in your face can outrank even an Arch-vile, depending on the geometry (Doomworld, "Examples Of Unusual Monster Prioritization?").
- [SECONDHAND] When using a tough monster for infighting, hurt it and stay in its line of sight as long as you can (meow1917 guide).
- [SECONDHAND] Co-op speedrunning is barely documented. DSDA-Doom has no co-op support; Woof is recommended for co-op demos; speedrun.com had no co-op category and no requests for one in four years.

What it means for Rip:
- [GUESS] Priority bands in Doom terms:
  1. Any monster within 3 m (75 units) of you.
  2. An Arch-vile with a line to you or casting.
  3. Pain Elementals.
  4. Hitscanners with a line to you.
  5. Everything else.
- [GUESS] Never shoot a monster that is infighting another one unless it is in band 1 or 2. Infighting is free damage. Pain Elementals are the exception and are always shot.

### C4–C5. Not found
I found no study with numbers on splitting a crowd with a partner who gives no orders, on inferring a human's target from gaze or aim, or on published kill or damage caps that let the player finish. Days Gone's "let the player's flank succeed for a set time" is the closest developer rule, and its duration is not published.

---

## Part B: A single danger number, and scoring standing spots

- [SOURCE] Days Gone's Confidence is a published "who is winning" ratio. For each AI, sum the strength of its own side, scaled by how confident each friend is, and add the strength of enemies already killed. Divide by the strength of the enemies it knows about, scaled by their confidence, plus friends lost. Five threshold bands follow (Karlsson, Online Edition 2021 ch. 12, Formula 1, p. 3). The threshold values are not published. Days Gone uses Confidence for the squad's decisions to press, hold or retreat (§3, p. 2).
- [GUESS] For Rip, use it as a second number next to pass one's "seconds left to live". Strength of a monster equals its Doom hit points multiplied by its attack rate, multiplied by 1.5 if it has a line to either of you. Our side equals your health plus Rip's health, multiplied by a weapon factor. Kills add to our side and fade over about 60 s (2100 tics). Bands: below 0.5 panicked (fall back together); 0.5–0.8 worried; 0.8–1.25 neutral; 1.25–2 confident (press); above 2 heroic.
- [GUESS] Days Gone's player factors fit too. If you have stood still for more than 3 s (105 tics), Rip's confidence rises slowly. If you charge, it drops. This makes Rip bolder when you play safe and steadier when you play wild.
- Candidate point counts and trace budgets for scoring standing spots: no new published numbers found in this pass.

---

## Part D: AI that learns from the player

| Game | What is stored | How much play | What players see | Tag / source |
|---|---|---|---|---|
| Killer Instinct (Shadows) | Every action is recorded; 400–700 "patterns" per match; matched to the current state by nearest neighbour over more than 40 metrics (Bruce Hayles, Iron Galaxy) | 3 matches for basic competence; up to 40 matches kept per opponent (up to 28,000 patterns) | Mimics the owner's habits and flaws | [SECONDHAND] Tommy Thompson, Game Developer, "The Killer Groove" |
| Killer Instinct (official manual) | Fewer than 3 matches against a given character means the game "imports data from another character" (a "Brain Transplant"). A Shadow "tries not to guess" and must see every outcome of a situation before it can copy it. Long, close matches are recommended. | — | — | [SECONDHAND] Ultra-Combo "Shadow Training Manual V1.0" |
| Forza Drivatar | Telemetry baked into "a small file"; v2 tracks 12 turn types and remembers which cars you use on a track | "About three races to get a basic Drivatar" (Dan Greenawalt); "about three races" (Turn 10 interview) | Opponents race in recognisable styles | [SECONDHAND] GamesBeat interview; Capsule Computers; Thompson, Game Developer |
| Alien: Isolation | Counters for times the alien was driven off with fire, times it searched, times the player hid, and times spent in a deep crouch. Each trick unlocks at a difficulty-dependent count. Four stages: Naive, Threat aware, Getting sneaky, Really sneaky. The unlock counts are not published. | Varies by difficulty; on Nightmare every trick is on | "The illusion that the creature is learning" | [SECONDHAND] OpenCAGE debug docs (via subagent); [SOURCE] Thompson, Game Developer |
| Dragon's Dogma | Knowledge flags per enemy type and area | Not published | An audio cue when learned (player report) | [SECONDHAND] Steam forum |

What it means for Rip:
- [GUESS] Store counts, not recordings. For each situation (door, open room, corridor, big monster), count what you did: went first or waited, used the door trick, fought or fled.
- [GUESS] Act on a habit only after 3 examples, following Killer Instinct and Forza. Keep the latest 40 examples per situation, weighted toward recent ones as Drivatar does.
- [GUESS] Like a KI Shadow, never let Rip copy a reaction he has not seen you do. Until he has, he uses his default.
- [GUESS] Show the learning once, the first time it changes his behaviour: a pause and a look at you for 1 s (35 tics), plus one light controller buzz.

---

## Part E: Signals from a silent partner

- [SOURCE] Binetti et al. 2016, Royal Society Open Science: 498 visitors to the London Science Museum (224 male, 274 female, 56 nationalities) watched a face on screen. Mean preferred mutual gaze was 3295 ± 706 ms, about 3.3 s (about 115 ± 25 tics [GUESS conversion]). The authors note that earlier two-person studies found 2.95 s and 4.66 s, and they found no effect of personality traits on the preferred duration.
- [SECONDHAND] Elizabeth's "look at markers" carry interest, time and distance values, so she looks at things in the world during downtime (Escapist).
- [SOURCE] Final Fantasy XV runs looking as its own parallel thread beside the main behaviour (§11.5.2, p. 150).
- [SECONDHAND] Players could not tell where Elizabeth was pointing in combat, which is why the spotlight was added (GamesBeat). Pointing alone is not reliable at combat speed.
- I found no studies on head-then-shoulders-then-gun timing, on hand signs people understand untaught, on military hand signals ordinary people can read, or on idle repetition counts.

What it means for Rip:
- [GUESS] Look at your face in VR for no more than 3.3 s (115 tics), then look away at a point of interest for at least 2 s (70 tics). Do this only at 1–6 m (25–150 units) and never in combat.
- [GUESS] Order of a warning: head turns toward the threat first (tic 0), body follows at tic 6 (about 0.17 s), then the laser goes on the target at tic 12 (about 0.34 s). This order is my guess; I found no published timing.

---

## Part F: Hunters, rivals, and believable equals

### F1. Alien: Isolation

- [SOURCE] Two systems (Thompson, "Revisiting the AI of Alien: Isolation", Game Developer):
  - A director "always knows" where both the alien and the player are. It periodically sends the alien toward the player's general area and never gives the exact spot.
  - The alien's behaviour tree must find and kill the player "on its own merit". It has 36 branches from the root.
- [SOURCE] Menace gauge: while the alien is near, the gauge rises at different rates depending on whether the player can hear it or see it. At a threshold, the alien goes "backstage" into the vents.
- [SOURCE] Vision: every character has four view cones (normal; focused, narrower and shorter; peripheral, shorter and wider; close, very short and broad). Detection strength builds the longer the player stays in a cone, at a different rate per cone. Smoke reduces vision.
- [SOURCE] Attack conditions: the alien attacks only when vision or touch registers the player "with absolute confidence", or when sensors fire while the player is in a crawlspace or similar hiding spot.
- [SOURCE] Sound: movement has three noise levels (crouched, walking, running). Weapons trigger it much faster. Loud noises pull the alien out of backstage. Sensor readings fade, so the alien eventually forgets.
- [SECONDHAND, mod data via subagent] Menace settings:
  - OpenCAGE debug screenshot (one example state on the MODERATE setup): gauge thresholds 0.12 / 0.25 / 1.00 / 1.00 / 1.00; menace timer 30.0 s (1050 tics [GUESS conversion]); "menaced the player 2 times of 4".
  - Steam modding guide co-credited to Matt Filer, default backstage sweep: role timeout 45–60 s (1575–2100 tics [GUESS conversion]); distance 10–40 (unit not stated); idle 5–10 s (175–350 tics [GUESS conversion]).
  - Thompson: Novice difficulty cuts vision and response to movement sounds "by over a third"; higher difficulty means less backstage time and a smaller patrol area.
  - These values depend on configuration and difficulty and are not developer-published defaults.

### F2. Mr. X, Resident Evil 2 (2019)

- [SECONDHAND] Director Kazunori Kadoi (PC Gamer interview, via VGR and We Got This Covered):
  - If Tyrant loses the player, he walks random routes, "checking each section of the area".
  - A nearby sound, or a glimpse of the player, makes him track aggressively in that direction.
  - If he has not found the player after a certain period, "his senses do start to grow more sensitive".
- [SECONDHAND] Player testing (Steam forum): he does not enter save rooms, and he drops to one knee for about 30 s after taking enough damage. These are community observations.

### F3. BotPrize: what fooled the judges

- [SOURCE] UT^2 2011 paper (Schrum, Karpov and Miikkulainen):
  - The bot always looks at its opponent while moving.
  - Its accuracy drops as its own movement, its target's movement and the distance between them increase, "to make the bot fallible in a human-like manner".
  - An OBSERVE module makes it stand back and watch other players, as humans did.
  - It replays recorded human movement to explore and to get unstuck, because being stuck looks bot-like.
  - Movement filters, for example: no retreating into a wall directly behind, no strafing when extremely close.
- [SOURCE] In 2010, UT^2 scored 27.27% humanness. In that year the human players ranged from 35.5% to 80.0%, so no bot was rated more human than the least human-rated human (same paper, Table I).
- [SECONDHAND] 2012 results:
  - MirrorBot 52.2% and UT^2 51.9% (arXiv 1806.05554). UT Austin's press release rounds both to 52%.
  - UT Austin's press release of 26 September 2012 says human players "received an average humanness rating of only 40 percent"; Wikipedia gives 41.4%, so the sources differ slightly. New Atlas reported that the previous best bot score was 37.5%, in 2011.
  - MirrorBot copied opponents: it crouched, jumped or switched weapons when they did (Ubergizmo).

What it means for Rip (hunter, rival and partner):
- [GUESS] Hunt mode with two brains. A "director" check runs every 35 tics (1 s) and knows where you are. It may send Rip only toward the room you are in, never to your exact position. Rip must then confirm you with his own trace before he fires.
- [GUESS] Menace for Rip. A gauge rises 1 point per tic when he can see you and 0.3 per tic when he is within 15 m (375 units) but out of sight. At 1050 points (equivalent to 30 s of sight) he withdraws for 45–60 s (1575–2100 tics). After 4 withdrawals, the hunt pauses. These are the mod values above, reused for a different purpose.
- [GUESS] Rival aim. Rip's aim error grows with his own speed, your speed and the distance. In duels he always faces you when he can see you, and he sometimes copies your crouch or weapon switch. Like MirrorBot, he does this at most once every 5 s (175 tics), so it feels like taunting rather than mirroring.
- [GUESS] Mr. X's rising sensitivity. If he has not found you for 60 s (2100 tics), his hearing radius grows by 25%, so a hiding player always gets found eventually.
- Not found: Nemesis, Jack Baker, and games that made the same character both a loved partner and a real rival.

---

## Part G: Love, personality numbers and trust

- [SECONDHAND] Wolpaw: if players do not like Alyx, the game fails. Valve treated her likeability as a core design goal, achieved by cutting back hints and avoiding repetition.
- [SECONDHAND] Ellie (Dyckhoff, pass one) and Newman: one stealth break by the buddy "destroys" trust. A buddy who hides too well makes the player feel "lonely".
- [SOURCE] Days Gone's per-faction strength ratings show how a few numbers make a character's attitude: two factions can each rate the other as inferior.
- Not found: The Sims, Left 4 Dead, Crusader Kings and Shadow of Mordor Nemesis personality numbers; studies on how many traits players can tell apart; trust-system rates.

---

## Table: new numbers in this pass

| Value | Unit (and Rip conversion, all [GUESS]) | Game / context | Source and location | Tag |
|---|---|---|---|---|
| 5 confidence levels | bands | Days Gone squads | Karlsson, GAIP Online 2021 ch. 12, §3, p. 2 | [SOURCE] |
| Half move, half cover in retreat | ratio | Days Gone | ibid., §6.3, p. 9 | [SOURCE] |
| 1 lane per member | count | Days Gone | ibid., §5.1, p. 7 | [SOURCE] |
| 4 meta-AI orders | count | FFXV buddies | Miyake et al., GAIP3 ch. 11, §11.8, p. 154 | [SOURCE] |
| 2 fan-shaped vision regions | count | FFXV monsters | ibid., §11.9, p. 155 | [SOURCE] |
| Equal ally and player damage | ratio 1:1 | The Last of Us Part II | Newman, GameSpot interview | [SECONDHAND] |
| About 4.5 years to build Elizabeth's AI | years | BioShock Infinite | Abercrombie GDC 2014, GamesBeat | [SECONDHAND] |
| 200–300 "30-second" encounters per game | count | Halo | Isla, Develop 2008, Game Developer | [SECONDHAND] |
| About 24 assault-rifle shots to kill a marine | Heroic | Halo 3 | Halopedia | [SECONDHAND] |
| Trade window 3 s / fast 2 s | 105 / 70 tics | Valorant stats | Riptide | [SECONDHAND] |
| Trade window 5 s; 1300 CS units; 14% converted | 175 tics | CS demo analysis | Untraded | [SECONDHAND] |
| Trade 0.5–1.0 s | 17–35 tics | CS2 coaching | Boosteria | [SECONDHAND] |
| Join within about 1 s | 35 tics | Valorant coaching | Alviran | [SECONDHAND] |
| #2 at least 3 ft in and 3 ft off wall | 0.91 m ≈ 23 units | CQB two-man entry | "CQB Entry Tactics" slides | [SECONDHAND] |
| #1 to about 2/3 room depth | fraction | CQB | ibid. | [SECONDHAND] |
| Preferred gaze 3.3 s (3295 ± 706 ms) | about 115 ± 25 tics | Human study, 498 people | Binetti et al. 2016, RSOS 3:160086 | [SOURCE] |
| Earlier dyadic gaze 2.95 s and 4.66 s | 103 / 163 tics | Older studies | cited in Binetti et al. 2016 | [SECONDHAND] |
| 400–700 patterns per match; 3 matches basic; 40 max; 28,000 patterns | counts | Killer Instinct | Thompson, Game Developer | [SECONDHAND] |
| Under 3 matches means borrowed data | count | Killer Instinct | Ultra-Combo manual | [SECONDHAND] |
| About 3 races for a Drivatar; 12 turn types | counts | Forza Motorsport 5 | GamesBeat; Capsule Computers; Thompson | [SECONDHAND] |
| 36 root branches; 4 view cones | counts | Alien: Isolation | Thompson, Game Developer | [SOURCE] |
| Menace thresholds 0.12/0.25/1.0; timer 30 s; max 4 menaces | 1050 tics | Alien: Isolation, one MODERATE example | OpenCAGE debug docs | [SECONDHAND] |
| Backstage 45–60 s; idle 5–10 s; distance 10–40 (unit not stated) | 1575–2100 / 175–350 tics | Alien: Isolation default config | Steam modding guide (Filer et al.) | [SECONDHAND] |
| Novice: vision and movement-sound response cut by over 1/3 | fraction | Alien: Isolation | Thompson, Game Developer | [SOURCE] |
| Stun about 30 s | 1050 tics | RE2 Mr. X | Steam players | [SECONDHAND] |
| UT^2 27.27% (2010); humans 35.5–80.0% | % | BotPrize 2010 | Schrum et al. 2011, Table I | [SOURCE] |
| MirrorBot 52.2%, UT^2 51.9%; humans about 40% or 41.4% | % | BotPrize 2012 | arXiv 1806.05554; UT Austin; Wikipedia | [SECONDHAND] |

## Rip's decision rates in this pass (all [GUESS])

| Decision | How often | Why |
|---|---|---|
| Head turn to new sound or monster | every tic, no trace | FFXV parallel look thread |
| Fight direction and lane | every 17 tics (about 0.5 s), move only past a threshold | Days Gone thresholds and rate cap |
| Confidence band | every 35 tics (1 s) | It converges in a few updates (Days Gone §3.2) |
| Trade retarget | on the damage event, then 1 trace | Trade window |
| Hunt director check | every 35 tics | Alien director |
| Learning counters | on event only | Killer Instinct and Drivatar |

## Changes to pass-one conclusions

| Pass-one conclusion | New evidence | Verdict |
|---|---|---|
| Never weaken his bullets | Naughty Dog dropped "fake damage" for equal damage in The Last of Us Part II, although earlier Naughty Dog games used it | Confirmed. Note that most studios used fake damage before. |
| Stay close and visible | Elizabeth on screen in combat became the centre of attention; Alyx was separated on purpose for intimate fights; Newman warns that a buddy hanging back feels lonely | Changed: visible and close when calm, at the edge of view in combat, never absent for long |
| Danger number based on seconds left to live | Days Gone uses a strength ratio with 5 bands | Add it as a second number. It decides press, hold or fall back; seconds-to-live still decides emergencies. |
| Banded utility scoring | Days Gone bands confidence into 5 levels with set behaviours | Supported |
| Long timers on kindness | Alyx's hints cut back; "Liz could never nag" | Supported; still no published timer values |
| 25% bonus for the current action | Days Gone uses movement thresholds and a cap on change per second; no percentage published | Supported in spirit; the number is still unsourced |

## What could not be found or opened

- **Not opened:** GAME Watch Impress (Elizabeth); Abercrombie's and Robertson's GDC talks themselves; the remaining Game AI Pro chapters named in the brief (GAIP2 ch. 36, Online 2021 ch. 11, GAIP3 ch. 35).
- **Part A, not researched:**
  - Atreus in Ragnarök; D-Dog and Quiet; Republic Commando; BT.
  - Developer words on Sheva, Natalya and Daikatana.
  - Ueda talk text; Bungie numbers for marines or the Arbiter as an ally.
- **Part B:** published candidate-point counts and trace budgets for scoring standing spots.
- **Part C:**
  - Studies on splitting a crowd with a silent partner.
  - Gaze or aim target-inference studies.
  - Published kill or damage caps.
  - Expert Doom co-op division-of-labour sources.
  - Other Doom partner or bot mods and their licences.
- **Part D:** MGSV's adapting enemies; what memories players love a character to have.
- **Part E:**
  - Studies on gesture timing and on hand signs understood without teaching.
  - Hand signals readable by civilians.
  - Studies on idle repetition counts.
  - Ico, Journey, Star Wars droids and D-Dog signalling.
- **Part F:**
  - Developer-published menace numbers for Alien: Isolation; the hide-method unlock counts.
  - Nemesis and Jack Baker.
  - Games where one character is both partner and rival.
- **Part G:** Sims, Left 4 Dead, Crusader Kings and Nemesis personality numbers; trust-system rates; studies on loving and missing partners.