# Reader ARENA: the ring and its bets, the bestiary, the hologram, the hallway fight

1. The money in the ring is sound: a stake is taken once and paid or given back once in every ending traced (win, loss, draw, time up, a fighter gone, leaving, save and load). One wrong promise: the board can show more than the house limit will pay.
2. The hallway fight (RSQAMB) has one real soft lock: the slab behind him never opens again, and he can end up on the wrong side of it (the teleporter gadget, a step back in the first second, a coop respawn). Nothing else found there can hang: every monster that cannot be reached is moved after 12 or 75 s and dropped after 4 minutes.
3. With his patched Corruption Cards every fight in the ring is a 75 second draw: that pack leaves both fighters invulnerable, because its game never starts in the room. The same patch must NOT simply be widened to RSQAMB, as the handoff plans: the wave monsters would be invulnerable too (ARENA-3).
4. The bestiary cannot bloat a save (nothing of it is in one) and is capped at 8 x 960 letters in the config, enough for about 220 to 510 records.
5. Best savings: park about 170 still pieces of the arena, one camera scene a frame instead of two, and stop writing the glow of 219 sectors every tic in the hallway fight.

Counts: CRASH 1, HIGH 1, MEDIUM 4, LOW 5, optimizations 3.

**Read in full:** arena.zs, bestiary.zs, hologram.zs, ambush.zs, shards.zs, toys.zs, handler.zs, run.zs, cast.zs, stats.zs, stagecard.zs, continue.zs; tools/arcade/mkambush.py; the sectors, lines and things of maps/RSQAMB.wad (parsed); the first 100 lines of room_arena.py (all of the ring); Monsters RS_ScoreReadout.zs, RS_Roster.zs.
**In part:** Monsters RS_BDTier.zs 732-1510, RS_Retier.zs (Request, Swap, LadderHealth, the handler); Score awards.zs, gold.zs, handler.zs (census, deaths); Miniboss bossfight.zs, rank.zs, handler.zs (births); Gadgets drops.zs, pad.zs; the glow mod's service.zs; Corruption Cards v6.3b as patched (/home/claude/built, 2026-12-23): main, thinkers, selector, functions; Brutal Doom 22 test6 and Legion of Bones 1.05 from his load order (monster files).
Nothing was run. "ENG" is /home/claude/esrc2/gzdoom. "CC" is the patched Corruption Cards, zscript/corruptioncards.

---

### ARENA-1: In the hallway fight he can be shut out of the chamber for good, and the game cannot go on
- Severity: CRASH (cannot continue)
- Kind: bug
- Where: ambush.zs:654 (slab 7 shuts), 572-582 (Finish opens the gates and slab 8 only), 634-640 (slab 6, the same fault)
- What happens: when all living players are past y -656 the slab between hall and chamber is told to shut, and nothing ever tells it to open again. Whoever is on the hall side after that stays there: slab 6 behind him is shut too, the monsters cannot reach him, and even when the waves time out only the way on opens, on the far side. Ways to get there:
  - **The Teleporter gadget** (sold by the gadget machine, the claw and the bar's register). A pad put down in the hall, then the trigger in the chamber: he stands behind the shut slab. If he has only the one pad out he cannot get back.
  - **A step back.** The slab rises 1.6 a tic. He can walk over it for 14 tics (0.40 s) and jump over it for 37 (1.06 s). It starts 28 units behind him, with a noise that makes one turn round.
  - **Coop.** A player who dies and respawns starts in the hall (all four starts are at y -1428 to -1476). If everybody dies, everybody is locked in.
  - **The closet at the hall's south end** has the same one-way rule: slab 6 shuts once from tic 84 on, when he is at y -1480 or more; whoever then steps back over it within the second is sealed in a 160 deep box.
- Proof: `if (n && inside == n) { doorWant[7] = 0; Count(SETUP); }`. A search for `doorWant[7]` gives two writes only: 1 at 642 and 0 here. `Finish()`: `for (...GATES...) doorWant[g] = 1; ... doorWant[8] = 1;`. Teleport: Gadgets pad.zs `Bring()` only asks for room at the pad. Step and jump: MaxStepHeight 24, JumpZ 8 (ENG player.zs:120), the slab ends at 144; worked out in a small program.
- Fix: decide both slabs every tic, not once. From COUNTDOWN on: if any living player has y < -RIM + 20, `doorWant[7] = 1`, else 0 (Doors() already asks again every 100 tics). The same for slab 6 with y < STARTY + 20. In Finish(), `doorWant[7] = 1` as well. The foes that wander into the hall are already brought back by Stir(). S
- Sure: PROVEN by reading. (How often the step back happens needs a run; the pad and coop do not.)

### ARENA-2: With the patched Corruption Cards no fighter in the ring can be hurt: every fight lasts 75 seconds and is a draw
- Severity: HIGH
- Kind: bug (between the two mods)
- Where: CC main.zscript:779-783 (the patch), 1010-1025 (WorldThingSpawned, not patched); CC thinkers.zscript:156-168, 362-386; arena.zs Ready() 925-965
- What happens: the patch leaves WorldLoaded early on RSQAR maps, so no selector is made and the card game never starts there. But every monster born on the map still gets the pack's monster thinker. Until the game starts it freezes the monster and gives it an item that turns all damage to 0, and takes it away only when the game starts. In the room that never comes. The arena wakes its fighters itself, so they walk out and shoot, and neither loses a point. The ring of fire does nothing either. At 75 s both have all their health: DRAW, stake back, each time. No champion is ever made.
- Proof: patch: `if(Level.MapName.Left(5) ~== "RSQAR") { return; }` before `RunSelector();`. `isStarted = true` is set in one place, `Start()`, reached only from the selector or GenerateCards. WorldThingSpawned tests TITLEMAP, the off switch and hubs only, then `new("CCards_MonsterThinker")`. `SetFrozenStatus(true)` → `FreezeActor` → `user.GiveInventory("CCards_Actor_CardChoiceInvul", 1)`, whose `ModifyDamage` has `if(passive && damage > 0) newdamage = 0;`; it destroys itself only `if(game && game.isStarted)`. Engine: passive modifiers run on every hit (ENG p_interaction.cpp:1229-1232) and a hit brought to 0 returns at once (1244-1247). `End(l == r ? -1 : ...)` at arena.zs:1258.
- Fix: the same test in CC's WorldThingSpawned: `if (Level.MapName.Left(5) ~== "RSQAR") return;`. If the pack is not to be touched again: in Ready() at `sub >= 9`, take `CCards_Actor_CardChoiceInvul` off both by name (`class<Inventory> c = "CCards_Actor_CardChoiceInvul"; if (c) mon[s].TakeInventory(c, 1);`). S
- Sure: PROVEN by reading. (The pack in his upload folder is the older, unpatched one: with that the selector opens in the room, the game starts, and the fights work.)

### ARENA-3: Corruption Cards deals a hand in the hallway fight and counts it as a map
- Severity: MEDIUM
- Kind: bug; already written down as not done (handoff 12-22, section 00)
- Where: CC main.zscript:780
- What happens: "RSQAMB" does not begin with "RSQAR". On arrival he is frozen until he has picked cards, gets a card more for that route map, his win streak and `global.progress` go up by one, and with them the tier steps of the harder modes. Then it all happens again on the map he chose.
- Proof: `Left(5)` of RSQAMB is "RSQAM". `global.progress++` and `RunSelector()` follow; selector.zscript:29-32 freezes the players each tic until started.
- Fix: do not simply add RSQAMB to the early return: the wave monsters would then be invulnerable, as in ARENA-2, and the fight could never be won. Skip the deal and the count, but still start the game with the cards he has: on RSQAMB `deck.Copy(global.collection); publicdeck.Copy(global.collection); Start(); return;`. S to M
- Sure: PROVEN for the deal and the count; the fix wants one run

### ARENA-4: On Doom 1 with no monster pack, up to half of the hallway's enemies are invisible
- Severity: MEDIUM
- Kind: bug
- Where: ambush.zs:335, 360-364 (Muster, the game's own)
- What happens: without RSQ Monsters and XMVE the waves are drawn from 14 kinds of Doom 2. Their classes exist in every game, their pictures do not in Doom 1: Chaingunner, Hell Knight, Revenant, Mancubus, Arachnotron, Pain Elemental and Archvile (7 of 14) come out unseen and unheard, and shoot.
- Proof: `if (nm.Size() == before) for (...OWN...) { if (OWNFROM[i] > w) continue; nm.Push(OWN[i]); ...`: no look at a picture. Everywhere else the mod asks first: arena.zs:821 and toys.zs:347 `ItemPic(...).IsValid()  // (Doom 1 has no pictures of Doom 2's)`. The engine loads all Doom classes for both games (ENG wadsrc/static/zscript.txt:107-108) and draws nothing for a frame with no picture (hw_sprites.cpp:1024).
- Fix: in that loop, `TextureID x = RSQAS_Toy.ItemPic(OWN[i]); if (!x.IsValid()) continue;`. S
- Sure: PROVEN

### ARENA-5: The betting board promises more than the house limit pays
- Severity: MEDIUM (gold)
- Kind: bug
- Where: arena.zs:998 (Pays), 1095 (Pay), 1288 (End)
- What happens: a visit wins 500 at most over the stakes. Won 450 so far, 100 down at 3 TO 1: the board says PAYS 300G, he gets 150. Won 480 at 8 TO 1: PAYS 800G, he gets 120. HOUSE LIMIT is only shown when the 500 are full.
- Proof: board: `String.Format("PAYS %dG", Pay(s))` with `Pay = stake * num / den`. Paid: `if (back > laid) back = min(back, laid + max(0, CAP - winnings));`.
- Fix: show what will be paid: in Pays(), `int laid = stake[0] + stake[1], p = Pay(s); if (p > laid) p = min(p, laid + max(0, CAP - winnings));`. S
- Sure: PROVEN

### ARENA-6: With Brutal Doom as the monster mod, more than half of the Trooper's fights are called off before they begin
- Severity: MEDIUM
- Kind: bug
- Where: arena.zs:901-921 (Bring), 946 (Ready), 1333-1340 (Newborn)
- What happens: Brutal Doom's rifle zombie rolls dice in its first 4 tics and in 55 of 100 cases puts another zombie in its place and removes itself (its Sergeant in 12 of 100). The arena sees a stranger born in the pit and destroys it, then finds its fighter gone: everything is cleared, NEXT FIGHT IN 03, a new pair. If the Trooper is the returning champ he is picked again each time, so this can repeat several times in a row.
- Proof: BD Zombiemen.dec Spawn: `TNT1 A 0 A_Jump(140, "ReplacePistol")` → `A_ChangeFlag("COUNTKILL", 0) ... A_SpawnItemEx("PistolZombie", ...) Stop`; Sergeants.dec `A_Jump(32, "ReplaceSMG")`. `Newborn`: any counting monster inside that is not `mon[0]` or `mon[1]` goes to `stray`. Ready at sub 9: `if (!mon[0] || !mon[1] || ...) { Clear(); phase = OVER; clock = 35 * 3; return; }`.
- When it applies: Brutal Doom is the last to replace ZombieMan (with or without RSQ Monsters on its default set). With Legion of Bones after it, as in his load order, the replacement is a draw of lots, the plain Doom monster is used, and this does not happen.
- Fix: in Newborn, while `phase == SETUP`: if `mon[s]` is gone or has lost its count and the newborn stands within 8 units of `Corner(s, ...)`, take it in: set up as in Enter() and `mon[s] = a; return;`. S
- Sure: LIKELY (states and code read; one run with Brutal Doom alone settles it)

### ARENA-7: An Arachnotron drawn by lots stands stuck in a slanted gate for up to 12 seconds
- Severity: LOW
- Kind: bug
- Where: ambush.zs:516 (`RIM + 126`), 522 (the test)
- What happens: 4 of the 6 gates are at 45 degrees. A body of radius 64 placed 126 out reaches 90.5 toward the back wall, which is 90 away: it stands half a unit in the wall. A direct spawn is tested and tries another gate, so big ones only ever come by the two straight gates (and are dropped after 12 tries if neither is on). A RandomSpawner is no monster itself, so it is not tested: what it spawns (Legion of Bones' Arachnobone, radius 64, in his load order) is stuck until Stir() moves it.
- Proof: gate sectors run 16 to 216 out (mkambush.py SLAB, DEEP); 64 x 1.414 = 90.5. `if (a && a.bIsMonster && !a.TestMobjLocation())`; the engine's RandomSpawner makes the real one a tic later with no test (ENG randomspawner.zs PostBeginPlay).
- Fix: spawn in the middle: `RIM + 116` leaves 100 on both ends. S
- Sure: PROVEN (geometry)

### ARENA-8: After ten failed draws a lopsided pair is offered anyway, and betting on the better one always gains
- Severity: LOW
- Kind: bug
- Where: arena.zs:949, 785-792
- What happens: the lowest price is 6 TO 5. The house keeps its edge only while the better one wins at most 83 of 100. Ready() asks for that, but only ten times; then the pair stands whatever it is. At 90 of 100 a gold laid gives back 1.08, at 95 it is 1.14. It needs a pack whose health is far from Doom's (Suits() picks by Doom's own health, Ready() measures the real one).
- Proof: `if (tries < 10 && (max(p, 1 - p) > FAIR || ...)) { tries++; ... return; }`; `best = 0` is 6/5 for any higher p.
- Fix: after ten tries drop the champ (`champF = -1`) and go on trying, or offer that fight with no bets on the better side. S
- Sure: PROVEN for the arithmetic; how often it comes NEEDS A RUN with his packs

### ARENA-9: Monsters first met in the hallway fight carry "RSQAMB" on their card
- Severity: LOW
- Kind: bug
- Where: bestiary.zs:125, 505
- What happens: the plate under a held card shows the map he first saw it on. For the high tiers and XMVE's, whose first meeting is often the hallway, it shows the lump's inner name, for good.
- Proof: `r.place = Plain(level.MapName);`
- Fix: on RSQAS_Ambush.MAP use the map he chose (the run's Current()). S
- Sure: PROVEN

### ARENA-10: A save loaded in the same moment it was made leaves the sleeping monsters out of the "seen" count
- Severity: LOW
- Kind: bug
- Where: bestiary.zs:259
- What happens: the list of monsters not yet met is rebuilt after a load only when the map's clock has jumped. Save and load from the menu without playing in between: the clock goes on as if nothing happened, the old list points at destroyed monsters and empties itself, and nobody on that map is ever "seen" by sight. Fights and kills still count.
- Proof: `if (t > 1 && t != lastTic && t != lastTic + 1)`; the handler is static and is not reset by a load (teardown 23_SAVEGAMES point 9).
- Fix: `override void WorldLoaded(WorldEvent e) { if (e.IsSaveGame) lastTic = -10; }` (static handlers do get it). S
- Sure: PROVEN

### ARENA-11: Comments that say what the code does not do
- Severity: LOW
- ambush.zs:386 "the small ones first, the rest as they were drawn": nothing sorts by size; the loop only shuffles each one up to 6 places back.
- bestiary.zs:21 "loading one neither takes a kill back nor counts it twice": the first half is true. A monster killed, a save from before loaded, and killed again counts two.
- arena.zs:977 "RETURNING CHAMP" also stands over the red one when there is no champ (a first evening, or after nobody suited him).

---

## Optimizations

### ARENA-O1: About 170 arena pieces that never move are ticked everywhere in the room
- Where: arena.zs: the eyes in the last rows (about 53), the board, VS, coasters, dirt, gate arches, screen frames, and the board's letters (about 100)
- The arena is about 290 actors (80 guests, 53 eyes, 13 orbs, 10 for the two souls, the rest board and screens). All tick at all times in the room, also when he is at the far end and nothing of the ring can be seen.
- Fix: hologram.zs has the tool: `RSQAS_Hologram.Rest(a)` (statnum below 32: drawn, never ticked; ENG dthinker.cpp:147-150). Call it for everything that does not move, right after it is placed. Not for guests, orbs, souls, bars, coins, auras. When he leaves the bar room the guests can be parked too. S
- Saves: about 170 native ticks a tic (60 of 100 of the arena's); about 290 with the guests parked.

### ARENA-O2: Two extra scenes are drawn every frame while he sits at the bar
- Where: arena.zs:611-643; ANIMDEFS.txt (RSQACM1, RSQACM2, 256 x 144)
- Each live screen in view draws the ring once more a frame, one eye's worth (ENG hw_entrypoint.cpp:391-404; teardown 25 §4.6), with some 130 to 200 sprites in it. The screens are 104 apart on one wall, so both are nearly always in view together. On by default, also on the Quest.
- Fix: let one screen at a time wear its camera and the other its still, changing over every few seconds (it changes how it looks: ask him first), or default `rsqas_screens` to off on the Quest. S
- Saves: one of two extra scenes a frame.

### ARENA-O3: With Glow In The Dark on, the hallway fight writes the glow of 219 sectors every tic
- Where: ambush.zs:255-265
- 219 sectors x 4 engine calls plus 2 Shade() = about 1,300 calls a tic, all fight long. 105 of them (chamber and gates) always get the same two colors.
- Fix: work out Shade once a bay (17 different answers, not 438), and ask `s.GetGlowColor(Sector.floor)` first, writing only where it differs. Glow In The Dark itself writes only what it finds changed (its handler.zs:668-671), so nearly all writes fall away. S
- Saves: about 9 of 10 calls. (ROUTE's note on the room's halls is the same pattern.)

(The arena guard that measures every spawn on every map is CROSS-13; the walk of the whole list for hits on monsters already met is CROSS-11. Both agree with my reading.)

---

## Checked and fine
- **Bets, every ending.** Taken once in Close(). Win, loss, draw: End() sets `owed`, then `staked = 0`. A fighter gone during the walk, leaving the room, loading: Leave() gives `staked`, then Collect() gives `owed`; each is set to 0 after. Per-map WorldUnloaded runs before the player travels and is not sent on a load (teardown 15 §4.4), so nothing is paid twice. Rank's extra on gold is taken back (Give). Both sides bet at once loses by the edge, as meant. A bet that goes void at the bell and hands that bet by accident: BAR-3, BAR-2, CROSS-4.
- **A fight that never ends.** Cannot: 75 s, then the better share of health; equal is a draw. An invulnerable, resurrecting, phased or split fighter still ends there.
- **A fighter that dies or vanishes** (telefrag, FOILBUDDHA, swapped by another mod): `mon[s]` reads null, or health is 1 or less; End() and Clear() handle null. The new body is a stray and goes. BUDDHA holds against ordinary, radius and fire damage (ENG p_interaction.cpp:1567-1571).
- **Thing_Hate while the second one is still asleep.** The search loop inside it cannot hang (its iterator starts over and the first test has already found a valid one); the target is set by hand after it, and again each tic.
- **"No infighting" set by a map or skill:** they still hurt each other, because the hated tid is an exception (ENG p_map.cpp:1281-1303).
- **Shots leaving the ring, fighters seeing guests or him, his shots helping his fighter:** the window and the stands' glass are blockeverything and blocksight (rectmap.py:162); blast needs sight. Guests are pictures, not shootable.
- **Kill totals.** Fighters are taken off the count at birth; strays and the sweep use ClearCounters before Destroy. The bestiary does not see fighters (no COUNTKILL). RSQ Score sees no death. Miniboss's meter needs kills.
- **Teleporting or pushed out:** put back in the middle each tic outside radius 342.
- **Bodies and things in the pit:** missiles, monsters and loose items are swept between fights. Blood, casings and gibs of Brutal Doom are not; they are that mod's to limit. NEEDS A RUN to see whether they pile up over a long stay.
- **Every letter and picture the ring asks for** is in graphics/rsqas/arena (checked by a script: 10 letter sets, all words).
- **Lost monsters in the hallway fight:** asleep, in a gate or outside the walls: woken, given a target, moved to a gate's mouth after 12 s; nobody falling for 75 s moves them all; 4 minutes drops them. Friendly ones leave the list. Raised ones and swapped bodies join it. Souls and helpers with no kill value do not hold a wave up.
- **A gate that cannot shut** (something alive in it): the slab waits under it, the gate stays out of use, the others go on. It would take every chosen gate at once to stop a wave.
- **Wave size:** health is capped at 22,000 in all, 40 in a wave, 24 at once; the drawing loop always ends (each costs 20 or more).
- **Dying, leaving, loading there:** a continue goes to the room and the hallway counts as behind him; the level's own exits lead to the chosen map; `map RSQAMB` from the console works and ends in the room; a load lays everything again and keeps slabs, lists and counts. An autosave taken before its first tic lays itself out on that tic.
- **Route and statistics:** its kills and time go into the route's totals, not into the map's own row, and not into the run to beat. It is drawn once a route at most, never before the first map, never on the hidden path, and is kept out of routes, secret lists and the save menu.
- **Miniboss:** no meter and no Rank there. **RSQ Score:** each wave monster pays in full once (census.add).
- **Bestiary:** card indexes, the 234 table and the ribbons stay in range; records of a pack that is not loaded are kept and not shown; past the cap the least met go, 8 at a time, at most 40 rounds. About 120 pieces for an open page.
- **Hologram:** at most 460 walls; the simplifier ends after 12 rounds; walls are parked once risen; a map with no lines does not divide by zero. **shards.zs:** 40 entries, asked 0 to 39.
- **Two people on one place in cast.zs:** only if nobody else is free; a champ nobody suits keeps his place for the rest of that visit. Not visible.
