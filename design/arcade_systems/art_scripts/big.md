# INSERT COIN: an arcade identity, voice and Route backbone for Radiant Silvergun Quest VR

The strongest move is to make your map scanner the cabinet itself: credits, the route tree, stage cards, the boot screen, the attract mode and the records should all be generated from whatever WADs are loaded, because no one in Doom has shipped that yet and it is exactly how Darius, OutRun and Monster Rancher created replay from structure and data rather than from new art.

## TL;DR

- **Identity:** stop thinking "retro filter" and pick a *house voice*. I recommend **"Zone Board"**: Taito-Darius style zone letters, warning cards and a machine-operator tone, wrapped in a boot/service-mode frame that reads your loaded pk3s as if they were ROM chips. Keep your existing Arcade Gold banners as the reward layer inside it.
- **Structure:** turn INSERT COIN into a real credit system (credits = continues, an operator menu instead of options, a memory-card suspend), and make the Route the spine. Use an OutRun-style 5-column triangle with left = easier and right = harder, one of five "goals" as the ending, a course map at game over, and records keyed to the route you took.
- **Tools and tricks:** build readers, not mods. A "cartridge reader" turns a WAD's lump table into a cabinet identity (Monster Rancher's disc trick). A texture-name classifier gives each map a Darius-style motif. Exit-linedef and secret detection create hidden routes. A lump list becomes a boot ROM check. For visuals, favor color cycling via fragment shaders, Pepper's-ghost additive planes, and jointed "Seven Force" constructions over anything needing camera moves.

## The short version: strongest findings and top 5 recommendations

**What the research says (sourced):**

- Arcade branching was a design pillar, not decoration. OutRun's original design document proposed "road branching" from the start (Reassembler's history of the OutRun team).[1] The game has five goals labeled A to E, and its course map is shown after Game Over "with a marker car to illustrate your exact position" (the Sega Master System manual as transcribed by SMS Power; that is the home version, and I did not verify the arcade board does the same).[2] OutRun2 SP's manual states plainly that "The left-hand routes lead to less difficult stages."[3]
- Darius has 28 zones but you play only seven per run (Wikipedia).[4] Darius Gaiden has seven endings (Shmups Wiki).[5] Each zone ends with a warning card naming the boss, and in Darius 1 the fork happens *in the world*: "the boss tunnel splits into a fork and the player must fly into one of the forked paths" (Shmups Wiki).[6][7]
- The hardware often came first and the game second. Taito's staff describe Darius as the answer to what game you would make with three seamless screens (GIGAZINE's summary of a BEEP interview). The OutRun board was built "because Yu Suzuki was unable to make Out Run on existing technology" (Wikipedia's list of Sega boards).[8][9]
- Monster Rancher reads the table of contents and subcode of any CD you insert. It first checks a list of known "special" discs (for example a Dead or Alive disc produces a pixie named Kasumi), then falls back to mapping disc values onto monster tables (LegendCup's reverse-engineering notes; Wikipedia).[10][11][12] That is your map scanner's spiritual ancestor.
- **I found no Doom mod that offers "choose one of several next maps" built from scanned data across arbitrary loaded WADs.** The neighbors are all shufflers or votes: random_m (random level order), MOShuffle (a shuffle whose debug log showed it "loading 956 maps" when a ZDoom Forums user loaded Doom, Compendium and Lexicon together), scroton's ZDoom Pistol Start Options ("warp to random map", which needs level names in an array beforehand, so it "won't work with custom map names"), and Voter for Zandronum (multiplayer vote between two random maps). None of them uses real per-map data to drive a player choice.

**Top 5 recommendations (my judgment):**

1. **Route Spine** (large): a 5-stage triangle with 15 nodes and 5 goals, built per run from scanned data. It ends with a course map and records keyed to the route.
2. **Credit system and Operator Menu** (medium): INSERT COIN, a continue countdown, free play as an operator DIP setting, 1CC flags on records, and a memory-card suspend at route nodes.
3. **The Fork, in-world** (medium): at the exit, three giant shader billboards rise around you in stereo, each showing its next map's card, and you pick one by shooting or grabbing it. No camera moves.
4. **Cartridge Reader and Boot ROM Check** (small to medium): a fake board self-test that actually lists the loaded files and maps, then derives a cabinet name, palette and zone motifs from them.
5. **Zone Board identity** (medium): one house typeface (an original 8×8 font), zone letters, warning cards generated from scan data, and music section jumps used as speech.

---

## Part 1: Putting words to "more arcade-like": what the identity actually is

**What makes a game read as "arcade" (my synthesis, grounded where noted):**

- **One bitmap typeface, used everywhere.** Toshi Omagari's *Arcade Game Typography* (Thames & Hudson) shows 250 pixel typefaces, "picked from the around 4,500 that Omagari included in his research" (Ian Voyce's review). He argues pixel fonts at that size are "things in themselves, not merely lo-res pictures of 'better' things" (as reported from his talk by the Typography Network). He names Atari's 1976 "Quiz Show" font as "the most frequently used typeface in video game history" (Core77, quoting his interview).[13] It's Nice That's coverage notes all the fonts in the book were made "without support from typography professionals", and quotes Omagari: "Monospaced fonts in 8 pixels is a tight constraint." So the identity comes from committing to *one* rigid grid across title, HUD, tally and menus, not from choosing a fashionable font.
- **The machine talks to two audiences.** The player hears from the announcer, the warning cards and the high-score table. The operator gets DIP switches, the test mode and the instruction card (Darius alone lists 11 DIP switch settings on arcade-history.com).[14] Most mods only ever speak to the player. The operator voice is the unused half.
- **Credits are part of the identity.** Yu Suzuki introduces himself in a shmuplations interview as "Yu, whose name you can see on the hi-score screen when you power the game on" (After Burner II).[15] The default high-score table *was* the staff roll.
- **Hardware is part of the identity.** Darius's three-monitor half-mirror cabinet, the Body Sonic seat and the headphone jack (GIGAZINE),[9] and Space Invaders Deluxe's half-silvered mirror over a cardboard star wrap and a plexiglass moon lit by blacklight (Arcade Museum), were all things players remembered as the game.[16]

Below are six distinct directions. Each one is a complete answer to "how does the game speak, look and sound".

### Direction 1: "BLUE SKY SCALER" (Sega AM2 / OutRun / Space Harrier)

- **Palette:** saturated sky cyan to white gradient, road gray, chrome highlights, sunset orange accents.
- **Type:** italic sans with a hard 1-pixel drop shadow; numbers big and leaning forward.
- **Motion:** things *rush toward you and scale up*; stage names fly from the horizon.
- **Sound:** FM bass and slap-guitar chip tracks; a "radio" select at the start, since OutRun's music-select radio screen came from a designer saying "if this is a radio, you should be able to select your own songs!" (Reassembler).[1]
- **Menu:** a radio dial and a road map. **HUD:** speed-style gauge arcs. **Title:** logo over a horizon. **Tally:** postcard from a destination. **In-world text:** roadside signs.
- **In VR:** optimistic, bright, wide open. Best on outdoor and sky-heavy maps, worst in brown techbases.

### Direction 2: "ZONE BOARD" (Taito Darius / Zuntata), *recommended primary*

- **Palette:** deep-sea black and teal, with red-alert bands and amber 8×8 text.
- **Type:** strict monospace caps, with scrolling warning bars top and bottom.
- **Motion:** slow, monumental. Cards slide in like a ship docking; text blinks at a fixed cadence (with a photosensitive-safe "no blink" setting).
- **Sound:** house-band style. Each zone motif has its own song (Darius used five motifs, each with a track: caverns "CAPTAIN NEO", cities "INORGANIC BEAT", mountains "COSMIC AIRWAY", space "CHAOS" and underwater "THE SEA", per Codex Gamicus).[7] Warnings ride on a music section jump.
- **Menu:** a zone map. **HUD:** zone letter plus stage clock. **Title:** cabinet name over a scanned zone tree. **Tally:** "ZONE C CLEAR" with route stats. **In-world text:** giant additive warning planes floating in stereo.
- **In VR:** feels like being inside a naval battle computer. It fits the Route system perfectly, because zones *are* routes.

### Direction 3: "CHAMPION CARDS" (Capcom CPS1/CPS2)

- **Palette:** yellow-to-red gradient type with thick black outlines and portrait panels.
- **Type:** chunky outlined display letters; already close to your Arcade Gold banners.
- **Motion:** slam-ins, VS splits, a plane flying across a world map between stages.
- **Sound:** sampled announcer barks and short stings.
- **Menu:** character-select grid. **HUD:** paired bars and portraits. **Tally:** versus card. **In-world text:** outlined chips.
- **In VR:** loud and familiar, but it is the direction that most risks looking like "another Doom arcade mod".

### Direction 4: "SERVICE MODE" (board self-test, operator hardware)

- **Palette:** green, white and magenta on black; color bars, crosshatch grids.
- **Type:** the plainest 8×8 system font.
- **Motion:** none, then sudden. Checks tick down a list: "ROM 1 ... OK".
- **Sound:** a single beep per line, silence, then the boot jingle.
- **Menu:** a literal test menu with DIP switches. **HUD:** minimal hex-style counters. **Title:** boot sequence. **Tally:** bookkeeping screen (coins in, plays, average play time). **In-world text:** debug-style labels.
- **In VR:** deadpan and uncanny, like opening the back of the cabinet. Great as a frame around another direction, and tiring on its own.

### Direction 5: "TOY BOX" (Treasure / Konami Mega Drive era)

- **Palette:** primaries, candy pinks, jointed gray machine parts.
- **Type:** rounded bold caps; playful Japanese-English.
- **Motion:** everything is built from jointed circles and squares that swing. Treasure built Seven Force "by combining circles and squares to make one large character" because large sprites were hard to move in limited video RAM (GameFAQs trivia). Programmer Suganami said multi-jointed characters "have flavor because their movement is calculated in real-time!" (Time Extension).[17]
- **Sound:** bouncy bass, exaggerated hits.
- **Menu:** jointed contraptions. **Tally:** a robot arm that stamps the grade.
- **In VR:** charming and tactile, a great fit for whip, grapple and grab hands.

### Direction 6: "PHOSPHOR NIGHT" (vector monitors, laserdisc-era Atari/Williams)

- **Palette:** glowing lines on black, with bloom.
- **Type:** stroke-built vector letters.
- **Motion:** wireframes that draw themselves.
- **Sound:** synthesized noise, sparse.
- **Menu and course map:** line art of the actual map geometry. **HUD:** thin rings.
- **In VR:** gorgeous in stereo darkness. (Vector-monitor history is general knowledge here; I did not verify it in this research pass.)

**Recommendation:** use **Zone Board** as the voice, framed by **Service Mode** for boot, operator menu and records, and keep your existing **Arcade Gold** banners as the reward register. This gives you three registers with clear jobs: the machine (service), the mission (zone) and the payout (gold). That is how one consistent voice can hold everything you have already merged: xaser's damage numbers and coldcite's HP bars become "readouts" in the Zone Board palette, not separate mods. The Darius-style direction also matches the Route system and your Radiant Silvergun namesake (a shmup, not a fighter).

**Copyright note:** do not reuse Taito, Sega or Capcom logos, fonts traced pixel-for-pixel, voice samples, or verbatim catchphrases. Darius's warning line is Taito's, so write your own register (for example "ALERT ZONE C: HOSTILE MASS 4,210 HP, CLOSING"). Draw an original 8×8 font; Omagari's point is that anyone can.

---

## Part 2: How the game speaks without a voice actor (inference, built on the sources above)

- **Text cadence is a voice.** Pick one rhythm (for example a 3-frame type-on per character, a fixed blink rate, and lines that always end with a period or "!!") and never break it.
- **Numbers are a voice.** Darius warnings name the boss and the zone letter. Your scanner knows real totals, so let the machine *quote data*: "ZONE D. 212 HOSTILES. 3 HEAVY UNITS."
- **Music sections are a voice.** QuestZDoom can jump to positions inside tracker, SPC and VGM songs. Reserve section markers for: warning, last life, continue countdown, new record. The player learns the song like a language.
- **The operator layer.** Instruction-card text on the flat title screen, a "free play" note, bookkeeping counters. It costs nothing and instantly reads "cabinet".
- **The default high-score table is your credits** (precedent: After Burner II). Seed the ten-entry table with initials of the mod authors and asset games from your credits list, with plausible scores. Players "beat" the people whose work the game is built on, and credit is given in the most arcade way possible.

---

## Part 3: Concrete original ideas (21)

Each idea lists what the player sees and does, its precedent, why it is new, its engine fit, size and risk. None changes monster behavior.

### A. Structure

**1. Credit Economy (INSERT COIN as a system)**

- **Player:** the main menu says INSERT COIN. Pulling the trigger "drops" a credit; the attract loop stops and START appears. Game over shows CONTINUE? with a 10-second seven-segment countdown (you already have the clocks) and a credits counter. Continuing keeps your route position but stamps the run CONTINUED; only no-continue runs earn the 1CC star on the records board.
- **Precedent:** arcade credit and continue conventions; Neo Geo let you continue a game across MVS and AES via the memory card (Giant Bomb, Nintendo Life).[18][19]
- **Why new:** it is structure, not a renamed menu item. Credits become the run's currency for continues.
- **Engine:** scripted menus, a custom game-start path from the mod menu, cvars for credits. Fits.
- **Size / risk:** medium / low.

**2. Operator Menu (DIP switches instead of Options)**

- **Player:** an OPERATOR item opens a "test mode" page with labeled DIP banks: lives per credit, extend thresholds, continue limit, FREE PLAY, rank start, photosensitive mode, comfort settings, and a bookkeeping page (plays, coins, average play time, clears per goal).
- **Precedent:** arcade DIP switches and test menus (Darius: 11 DIP settings, arcade-history.com).[14]
- **Why new:** it gives the whole mod's settings one in-world voice.
- **Engine:** custom menu classes, cvars. Fits.
- **Size / risk:** small / low.

**3. Memory Card Suspend**

- **Player:** at any route node you can "pull your card": the run (node, score, lives, credits, seed) is written to cvars and the game returns to attract mode. On the next session, INSERT CARD resumes at that node. One card slot per profile; loading the card consumes it (no save-scumming).
- **Precedent:** Neo Geo's removable memory card, which SNK's own manual pitched as letting you "resume game play at both the arcade or at home" (Neo Geo manual transcription, Video Game Obsession).[20]
- **Why new:** it fits long routes over thousands of community maps into short VR sessions without a free-save system.
- **Engine:** cvars as storage. Fits. Inventory restoration needs care.
- **Size / risk:** medium / medium.

**4. Seeded Cabinets (Daily Board)**

- **Player:** the title offers TODAY'S BOARD. The date generates a named seed that fixes the route tree drawn from your loaded maps. Records are stored per seed.
- **Precedent:** SLUMP lets you "generate the same megawad again by choosing the same random number 'seed'" (SLUMP docs).[21]
- **Why new:** the seed fixes *route choices over existing community maps*, not generated geometry.
- **Engine:** named RNG seeds, cvars. Fits. Only local unless players share seeds by hand, since there is no online leaderboard.
- **Size / risk:** small / low.

**5. Hidden Routes from Secret Exits**

- **Player:** if the scanner finds a secret-exit linedef in a map, that node shows a "?" lane on the stage card. Taking the secret exit warps you onto a hidden column (a bonus zone, extra goal, or skip).
- **Precedent:** Star Fox's hidden "Out of This Dimension" stage, entered by shooting a giant asteroid and ending in a slot-machine boss (nexzyapp guide), alongside its three visible routes of rising difficulty.[22]
- **Why new:** the hidden lanes are *discovered by the scanner in content you didn't make*.
- **Engine:** reading the LINEDEFS / TEXTMAP lumps. Fits.
- **Size / risk:** medium / medium (detection across formats; ACS-driven exits won't be visible).

### B. Tools that read or transform loaded content

**6. Boot ROM Check**

- **Player:** on launch, the flat screen shows a board self-test. Each loaded file is a "ROM", with its lump count and a checksum computed in ZScript, then "MAP ROMS: 1,284 MAPS ... OK", "MONSTER MASS: 3.1M HP ... OK", then the cabinet logo.
- **Precedent:** board boot and self-test screens (Direction 4).
- **Why new:** it isn't fake; it's your scanner's report dressed as hardware, so every player's boot screen is different.
- **Engine:** raw lump reading, a 2D intro screen. Fits (flat screen).
- **Size / risk:** small / low.

**7. Cartridge Reader ("Pandora WADs")**

- **Player:** the game derives a *cabinet identity* from each loaded WAD's lump table: a generated cabinet name (from map titles), a 4-color accent palette (from the WAD's PLAYPAL or dominant flats), a zone-motif mix and a "house boss". Known famous WADs get hand-authored special identities, exactly like Monster Rancher's special discs.
- **Precedent:** Monster Rancher checks for known special discs first, otherwise maps disc table-of-contents values onto monster tables (LegendCup; Wikipedia).[10][11]
- **Why new:** it is a lens on the content, not a mod of someone else's mod.
- **Engine:** lump reading, palette translations. Fits.
- **Size / risk:** medium / low.

**8. Motif Classifier (Zones from Texture Names)**

- **Player:** every scanned map gets one of five motifs (for example TECH, HELL, STONE, WILD, URBAN), shown as a color and letter on its stage card. It drives fog color, sky tint and the music bank when you enter.
- **How:** count texture and flat name prefixes in SIDEDEFS and SECTORS (e.g. COMP\*, TEK\*, FIRE\*, SKIN\*, GRASS\*, BRICK\*), plus light levels. Classifier rules are yours.
- **Precedent:** Darius's five motifs, each with its own song (Codex Gamicus).[7]
- **Why new:** gives thousands of unrelated maps a consistent world grammar.
- **Engine:** lump reading; live sector color, fog and sky. Fits.
- **Size / risk:** medium / medium (custom textures with odd names fall back to "UNKNOWN", which can be its own motif).

**9. Stage Card Generator**

- **Player:** before each map, a card: zone letter, map title, source WAD, motif, monster count, total HP, minibosses, secrets, your best on this map, and a one-line generated warning in the house voice.
- **Precedent:** Darius's warning card; stage cards generally.
- **Why new:** the card is pure scan data.
- **Engine:** scripted intermission class, flat screen. Fits.
- **Size / risk:** small / low.

**10. Vector Course Map**

- **Player:** the tally and game-over screens draw the *actual map geometry* as glowing line art, with your path (sampled positions) traced over it, and the route tree beside it.
- **Precedent:** OutRun's course map with a marker car (SMS Power manual);[2] vector monitors.
- **Why new:** generated from VERTEXES/LINEDEFS (or TEXTMAP) for any map.
- **Engine:** 2D line drawing in a scripted status screen on the flat screen. *Unverified:* that the 2D line primitives render correctly on QuestZDoom's flat VR screen, so test first. Canvas textures are black in VR, so don't route this through a canvas.
- **Size / risk:** medium / medium.

**11. Procedural Attract Mode**

- **Player:** left idle, the title cycles through stage cards from the loaded set, the top-10 table, the course map of the best run, an operator "HOW TO PLAY" card and a TITLEMAP flyby. Every few loops, the Doom demo lumps from loaded WADs play as "demo play".
- **Precedent:** arcade attract loops; Doom's own DEMO lumps.
- **Why new:** the attract loop advertises *this player's* map library and records.
- **Engine:** TITLEMAP and title screens are on the flat screen in VR, so camera moves there are comfortable. Fits.
- **Size / risk:** medium / low.

**12. Album / Card Binder**

- **Player:** every cleared map mints a card (title, WAD, motif, your time and rank, date) into a binder in the menu. Duplicate clears upgrade a card's border. Completing a WAD's set unlocks its "cabinet art" (the generated identity from idea 7).
- **Precedent:** Monster Rancher 3 lets you regenerate monsters from its encyclopedia (Wikipedia).[23]
- **Why new:** collection over community maps rather than items.
- **Engine:** cvars (watch string length limits; pack compactly). Fits.
- **Size / risk:** medium / low.

**13. Radio from the Pack**

- **Player:** at run start, a radio dial lists four stations: the loaded WADs' own music lumps, your chip-music bank, "zone auto" (motif-based) and silence. In-level, the dial lives on your off-hand as a turnable knob.
- **Precedent:** OutRun's music-select radio (Reassembler).[1]
- **Why new:** it reuses music already in the loaded content.
- **Engine:** music changes from script; motion-controller interaction. Fits.
- **Size / risk:** small / low.

### C. Presentation and voice

**14. The Fork (in-world route choice)**

- **Player:** at the exit, the world dims and slows (you have slow motion). Three tall billboards rise from the floor *around* you (left, ahead, right), each a wall sprite with a shader-animated stage card. You shoot, grab or punch one. Left is always the easiest, right the hardest.
- **Precedent:** OutRun puts the fork on the road; Darius splits the boss tunnel; OutRun2 SP's manual says left-hand routes are easier.[24][6][3]
- **Why new:** VR lets the choice be physical and stereo.
- **Engine:** flat/wall sprites, fragment shaders, actors spawned near the player; no camera movement. Fits.
- **Size / risk:** medium / medium (exit interception across arbitrary maps; see Part 4).

**15. Warning Planes in Stereo**

- **Player:** when a called-in boss or a high-HP zone starts, huge additive text bands (top and bottom) materialize as translucent planes several meters away, at different depths, and scroll.
- **Precedent:** Pepper's ghost: Space Invaders Deluxe's half-silvered mirror makes invaders "float down out of a starry orange-wisp sky" (Arcade Museum); Darius warnings.[16][25]
- **Why new:** real depth layering, which 2D arcade games had to fake.
- **Engine:** flat sprites, additive render style, scrolling textures. Fits. Needs a photosensitive-safe mode.
- **Size / risk:** small / low.

**16. High-Score Table as Credits**

- **Player:** fresh installs show a default top-10 seeded with initials of the merged-mod authors and source games. Beating "XAV" or "CCT" is a small thrill; a long-press shows their credit line.
- **Precedent:** Yu Suzuki's name on the After Burner II hi-score screen (shmuplations); Reassembler notes OutRun's producer Ishii "doesn't receive a credit on the high score table".[1][15]
- **Why new:** credits as play.
- **Engine:** cvars, a menu. Fits.
- **Size / risk:** small / low. Ask authors if they want to be on it.

**17. Two-Register Text (Machine vs. Mission)**

- **Player:** operator text (boot, DIP, bookkeeping) is always plain 8×8 on black. Mission text (warnings, cards) is always Zone Board amber and red. Rewards stay Arcade Gold. Players learn who is talking by the look.
- **Precedent:** inference from the operator/player split in arcade cabinets.
- **Why new:** organizing principle for your merged HUD layers.
- **Engine:** fonts and colors. Fits.
- **Size / risk:** small / low.

### D. Visual tricks (principles, not copies)

**18. Palette-Cycle Shaders ("lights that don't move")**

- **Player:** water, lava, neon trims and computer panels in *any* map get flowing light done as color cycling: a fragment shader maps each texel's brightness onto a rotating ramp.
- **Precedent:** Mark Ferrari animated rain, snow, waves and fog "inside a single flat image with one 256-color palette" (the-pixel.art; his GDC 2016 talk "8 Bit & '8 Bitish' Graphics—Outside the Box"). His quote: "as we all know, the individual light bulbs are not moving."[26][27][28]
- **Why new:** applied automatically to scanned motif textures.
- **Engine:** fragment shaders on textures, via texture replacement keyed by name. Fits. No per-actor uniforms, so animate by time only.
- **Size / risk:** medium / low.

**19. Day-Arc Across a Route**

- **Player:** the route's columns are time slices. Stage 1 is morning fog; stage 5 is night. Sky tint, fog and sector color shift by stage number, applied live to whatever map loads.
- **Precedent:** Ferrari's Seize the Day blended between palettes for a smooth transition through the day (Retronator).[29]
- **Why new:** a unified mood over unrelated maps.
- **Engine:** sector light, color, fog and sky from script. Fits.
- **Size / risk:** small / low.

**20. Jointed Constructions**

- **Player:** the Fork billboards, the shop kiosk sign and the tally "stamp" are built from 8 to 20 simple rigid sprites (circles and bars) whose positions are computed every tic: swinging, unfolding, snapping.
- **Precedent:** Treasure's Seven Force; Suganami's real-time joint calculation.[30][31]
- **Why new:** procedural motion for presentation props, not monsters.
- **Engine:** scripted sprites. Fits.
- **Size / risk:** medium / low.

**21. Heat Gauge Fire**

- **Player:** your Garegga-style rank shows as a PSX-Doom-style fire wall on the title, card and Fork backdrops, taller when rank is high.
- **Precedent:** PSX Doom's fire is a framebuffer of values 0 to 36, fed by a white bottom line and cooled as it rises, with wind possible by skewing the propagation (Fabien Sanglard, "How DOOM fire was done").[32]
- **Engine:** fragment shaders can't keep state between frames, and there are no per-actor uniforms, so approximate with a noise shader and swap between 5 pre-made height variants from script. Fits with that workaround.
- **Size / risk:** small / low.

---

## Part 4: Routes as the backbone: one coherent loop

**1. COIN.** Attract mode is running (idea 11). Inserting a credit sets credits, lives and the run seed (idea 4 if today's board).

**2. BOOT AND READ.** The ROM check (idea 6) runs your scanner: per map, it records monster count, total HP, minibosses (by your tiers), secrets, exit types (normal/secret), motif (idea 8) and source WAD.

**3. BUILD THE TREE.** I recommend OutRun's shape: a triangle with 5 stages and 15 nodes, converging lanes, and 5 goals.[33]

- Sort candidate maps into difficulty bands using **HP density per stage** (total monster HP divided by map size, or a simpler monster count × HP), since raw counts favor slaughter maps.
- Place easier maps in left lanes and harder in right lanes. That is the OutRun2 SP convention; Darius used up/down but its sequels disagree on which direction is harder (Shmups forum and NamuWiki conflict), so pick left/right and never invert it.[34][35][3]
- Avoid repeats with a cvar history; prefer variety of motif and source WAD within a run.
- Darius Gaiden alternative: a binary tree of 7 stages with 7 endings.[36][5] It is deeper and more "zone letters", but grows faster and needs more maps per run.

**4. STAGE CARD.** Each fork shows two or three cards (idea 9) with the real numbers. The player is choosing a risk, not a mystery, which is why the scanner matters: Star Fox's three routes worked because each was openly "Level 1 / 2 / 3" (Infendo, 1CC Log).[37][38]

**5. THE FORK.** In-world billboards (idea 14), or on the flat intermission screen as a fallback.

**6. PLAY.** The map runs with your systems. The day-arc (idea 19) and motif (idea 8) dress it.

**7. EXIT HANDLING.** You already change maps from script. For maps with odd exits, Doomworld user Gez, in scroton's "ZDoom Pistol Start Options" thread, suggested: "Add a map translator that redefine the linetypes 11, 51, 52, 124, etc. into ACS_Execute(0, "your random exit script")". That works only for maps using standard exit specials; maps that exit through custom ACS need detection and a fallback (e.g. "no exit found = node skipped").

**8. GOAL.** Each column end has its own ending. Since the content is unknown, endings should be about *the route*, not story: "GOAL C: THE MIDDLE ROAD — 41,200 HOSTILES CLEARED", and goal E gets a bespoke finale (a called-in boss fight). OutRun's goals were tonally different, some funny; at the Death Valley goal the car "literally falls apart" (ausretrogamer).[39]

**9. COURSE MAP.** Game over or clear shows the triangle with your path lit and where you died (OutRun manual precedent),[2] plus a vector map of the last stage (idea 10).

**10. RECORDS.** Initials go into a board keyed by **route signature** (seed + path letters), so "ABDCE" on today's board is a competition. Flags: 1CC, continues used, goal letter.

**11. BACK TO ATTRACT.** The best run's course map and cards loop in the attract mode, and the next coin starts again.

**What keeps players replaying (sourced patterns):** visible branching plus distinct endings (OutRun's five goals; Darius Gaiden's seven endings), difficulty stated as route rather than menu (Star Fox),[40][41] and seeing only part of the content per run (Darius: seven of 28 zones).[5][4][42] Castlevania III ties endings to which partner you finish with (Castlevania wiki);[43] in your terms, endings could check which "loadout lane" you favored.

**Radiant Silvergun's lesson:** its arcade mode starts on Stage 3 and offers a single choice of Stage 2 or 4, and its stage numbers follow the story's chronology (Hardcore Gaming 101; Shmups Wiki).[44][45] Numbering doesn't have to match play order: your zone letters can be fixed per map (by scan hash) while play order varies, so players learn "Zone Q is that hellish one from Scythe 2".

---

## Part 5: Hardware tricks, what they did, and the principle for VR Doom

| Trick | What it did (sourced where marked) | Principle | Possible VR Doom use |
|---|---|---|---|
| Sega Super Scaler (Hang-On board) | Hardware sprite scaling: 128 sprites per frame, 7,680 scaled per second (Sega Retro). Suzuki "specified the design" of the board (Wikipedia, Hang-On) | Lots of simple flat things at different scales read as depth | Fork billboards and warning planes at several depths; particle "rush" on route transitions (no camera move) |
| Darius three-screen half mirror | Three monitors made seamless via mirrors (Wikipedia; GIGAZINE); the hardware prompted the game[9][4] | Build the game around a display trick | The flat 4 m screen *is* your cabinet: design a full bezel/marquee frame into the 2D title and tally art |
| Space Invaders Deluxe Pepper's ghost | Half-silvered mirror over a cardboard star wrap and a blacklit plexiglass moon (Arcade Museum)[16] | Additive layer over a physical backdrop | Additive text and sprite planes in front of real map geometry, in true stereo |
| SF2 CPS1 line-scroll floor | SCROLL2 used for "per-line floor parallax" (Fabien Sanglard, CPS-1 study)[46] | Per-row offset fakes perspective | Fragment shader on Fork-area floors; keep it peripheral for comfort |
| Mark Ferrari color cycling | Animation by rotating palette entries, no redrawn pixels (GDC 2016)[47][28] | Motion via index to color mapping | Texture shaders on water, lava, neon; motif-wide day-arc |
| Treasure multi-jointed bosses | Seven Force built from circles and squares, movement computed in real time (GameFAQs; Time Extension)[48][17] | Many rigid parts plus math = big lively object | Jointed presentation props (billboards, stamps, kiosk signs) |
| PSX Doom fire | 0–36 value framebuffer, a white source line, cooling upward (Sanglard)[32] | Cheap cellular simulation through a palette ramp | Noise-shader fire tied to rank via texture swaps |
| Doom spectre fuzz | Copies vertically adjacent pixels in a fixed table and darkens with the sixth colormap; omitted on Jaguar, 32X, GBA (Doom Wiki)[49] | A visual signature from a framebuffer hack | A "fuzz" glyph style for operator/glitch text; GZDoom fuzz styles for the cabinet's ghost-glass[50] |
| Monster Rancher disc read | Disc table of contents to seed to monster tables, special discs whitelisted (LegendCup)[51][10] | Content as seed | Cartridge Reader (idea 7) |
| Neo Geo memory card | First removable memory card on a home console; arcade-to-home continue (Giant Bomb; Nintendo Life)[18][19] | Portable progress | Memory Card Suspend (idea 3) |
| Mode 7, R-360, laserdisc, vector monitors | General knowledge, not verified in this pass | Rotation/scale planes; physical motion; pre-recorded footage; line drawing | Mode 7: rotating textured floors in the Fork area (comfort-limited). Motion cabinets: **not** advisable in VR. Laserdisc: demo-lump attract. Vector: idea 10 |

---

## Part 6: Doom's own lineage and arcade VR, briefly

- **Reelism** (Kinsie, released December 21, 2011) is the closest arcade-structure Doom mod. It uses three slot reels per 60-second round, then a boss from a pool of 13 after five rounds (Doom Wiki).[52] Reelism 2's ZScript rewrite added score as currency (PekoeBlaze).[53] It randomizes *rules within a map*; your Route randomizes *which community map* with visible data. Different axis, no overlap.
- **Map-order tools** (random_m, MOShuffle, Pistol Start Options, Vandomizer for things, SLUMP and OBLIGE for generated maps) shuffle or generate; none lets the player choose with scanned data.[54][55][56][57][58][21] Voter (Zandronum) offers a vote between two random maps but needs a script trigger, and is built for multiplayer.[59]
- **Pixel Ripped 1989:** creator Ana Ribeiro says it "was born in VR and made entirely for VR". At shows, people went "nuts when the 2D world characters invaded the 3D world" and even apologized to the virtual teacher (Meta blog interview).[60] The lesson for you: the flat 4 m screen plus the 3D level is a "world within a world" that VR uniquely sells.[61] Things crossing from the flat screen into the level (a stage card's billboard rising in-world as the Fork) will land hard.
- **Not researched in this pass:** Pistol Whip, Rez Infinite, Space Channel 5 VR, New Retro Arcade, Arcade Paradise VR, and the specific Doom TCs on your list (Golden Souls, Hedon, MyHouse.wad and others). Treat any claims about them as unverified.

---

## Caveats

- **Sourced vs. inference:** facts above are tied to named sources. Everything in Part 2, the identity directions' feel in VR, sizes and risks, and the loop design are my judgment.
- **Secondary sources:** several route facts come from wikis and retro blogs rather than developer interviews. Sega Retro was only seen via snippets; the OutRun course-map quote is from the Master System manual, not verified for the arcade board. Sources conflict on which Darius direction is harder.
- **Engine:** I did not test against QuestZDoom. Flagged items: 2D line drawing on the VR flat screen (idea 10), cvar string limits (ideas 3 and 12), exit interception for ACS-driven exits (Part 4), and shader state (idea 21). The flat-screen behavior was verified on standalone Quest by your survey; PCVR may differ.
- **Comfort and safety:** blinking warnings, fire and floor line-scroll need a photosensitive-safe mode and a "reduced motion" DIP switch; never move the camera.
- **Copyright:** make original logos, fonts, voice lines and music. Don't quote Darius or Sega lines verbatim in-game; don't ship ripped boot jingles.
