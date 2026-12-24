# CHECK OF LANE ARENA (read/arena.md)
Read for this: all of ambush, arena, bestiary, hologram, shards.zs and mkambush.py; the sectors, tags and things of RSQAMB.wad (parsed again); handler.zs 440-777 and run.zs; the parts of toys, bar, stats, continue and stagecard.zs that these call. Partner packs: Gadgets pad, weapon, hand, out, drops.zs; Score handler/awards (deaths, census); Monsters RS_Retier Swap/Request; Grenade kinds.zs (Charm). Corruption Cards as patched (/home/claude/built): main, thinkers, selector, observer, and the parts of functions, tools and general that matter. Brutal Doom 22 test6 and Legion of Bones from his load order. Engine: a_floor, dsectoreffect, p_map, p_mobj, p_interaction, dthinker, events.cpp, morph.zs.
Offline test: tmp_check_arena/slab.py (the slab's state machine under today's rule, the reader's and mine). Nothing was run in the game. **No diff below has been compiled.**

| Finding | Verdict | Severity | Reason |
|---|---|---|---|
| ARENA-1 | CONFIRMED, FIX CORRECTED | CRASH | Two writes to doorWant[7] in all, no way back. A commoner way in was missed (X1). The reader's threshold lets him open the slab by leaning on it |
| ARENA-2 | CONFIRMED | HIGH | IsLegalMonster does not ask for COUNTKILL, so ClearCounters does not save the fighters |
| ARENA-3 | CONFIRMED, **FIX WRONG** | MEDIUM | The proposed Start() stops the game with a script error when he holds the Mutating Card, and can step the tiers twice |
| ARENA-4 | CONFIRMED | MEDIUM | Muster has no look at a picture; 7 of 14 counted |
| ARENA-5 | CONFIRMED | MEDIUM | Pays() and End() use two different sums. The fix needs a test for free bets |
| ARENA-6 | CONFIRMED (was LIKELY), FIX CORRECTED | MEDIUM | BD's states read; not in his present load order |
| ARENA-7 | CONFIRMED | LOW | 90.5 needed, 90 there; at 116 it is 100 |
| ARENA-8 | CONFIRMED | LOW | Sums redone: 0.84 of 100 already gains (1.008), 0.95 gives 1.14 |
| ARENA-9 | CONFIRMED | LOW | bestiary.zs:125 |
| ARENA-10 | CONFIRMED | LOW | Static handlers do get WorldLoaded on a load (ENG events.cpp:660-667) |
| ARENA-11 | CONFIRMED (all three) | LOW | Comments only |
| ARENA-O1 | CONFIRMED | - | Statnum under 32 is not ticked (ENG dthinker.cpp). The figure 170 was not recounted. Park them after their first tic, as the hologram does |
| ARENA-O2 | CONFIRMED | - | One view a live screen a frame (ENG hw_entrypoint.cpp:391-404) |
| ARENA-O3 | CONFIRMED | - | Recounted from the map: 57 + 57 + 99 + 6 = 219 sectors, 1,314 calls a tic. Glow In The Dark writes only when its own value changes (GlowInTheDark handler.zs:618, 621) |
| ARENA-X1 | NEW | **CRASH** | The Emergency Teleporter saves him into the locked hall |
| ARENA-X2 | NEW | LOW | A charmed monster drops off the wave's list for good |
| ARENA-X3 | NEW | LOW | A morphed monster's death counts twice in the bestiary |
| ARENA-X4 | NEW | LOW | A pad thrown into an open gate takes him behind a line players cannot cross |
| ARENA-X5 | NEW | LOW | A solid gadget on a rising slab: that slab never opens again |
| ARENA-X6 | NEW | LOW | A null fighter in Fighting()'s loop would stop the game (no path found that does it) |

---
## ARENA-1: CONFIRMED, CRASH (cannot go on)
Guards looked for and not found: any other write to doorWant[7] (642 and 654 only); a line special or script in the map that opens it (the map has none); Finish() (gates and slab 8 only); anything that moves a player (Stir and Out2 move only `foes`). The map: slab 7 is y -716..-700, slab 6 is -1516..-1500, the starts are at -1428 and -1476. The timing holds: 14 tics to step on, 37 to jump. UDMF, so `blockplayers` works (ENG g_levellocals.h:616).

**What is wrong with the reader's fix** (open when y < -RIM + 20 = -680):
- From inside the chamber he can stand at y -683.97 against the shut slab. So leaning on it opens it, in the middle of the fight, and the hall becomes a hiding place. slab.py shows it.
- A slab with a solid thing on it (a sentry, 46 tall) is pinned under the ceiling with its mover alive, and CreateFloor answers false for ever (ENG a_floor.cpp, "ALREADY MOVING?"). Setting doorWant to 1 does nothing then.
- Stir() would pull every monster over 12 seconds old out of the hall once a second while he stands in it.

**The fix.** Open for whoever is past the slab's middle, shut when all are well inside, in between leave it as it is; stop a stuck mover before opening. No new saved fields, and a save already locked is freed on its first tics. No player is moved.
```
ambush.zs, new, before Doors()
+	// the two slabs behind him shut when everybody is well past them, and open again for whoever is on the wrong side
+	// (a pad, the red remote, a step back, a respawn). From the chamber the shut one lets him to y -684 only, so leaning on it opens nothing
+	void Behind(int d, double past, double back)
+	{
+		int n = 0, by = 0;
+		for (int i = 0; i < MAXPLAYERS; i++)
+		{
+			if (!playeringame[i] || !players[i].mo || players[i].mo.health <= 0) continue;
+			double y = players[i].mo.pos.y;
+			if (y < back) { doorWant[d] = 1; return; }
+			n++;
+			if (y > past) by++;
+		}
+		if (n && by == n) doorWant[d] = 0;
+	}

ambush.zs:290, Doors()
 			doorAt[i] = level.maptime + 100;
+			if (doorWant[i]) level.ExecuteSpecial(275, null, null, false, i < GATES ? TAGGATE + i : i == 6 ? TAGBACK : i == 7 ? TAGFRONT : TAGON);      // Floor_Stop: one that something holds up half way

ambush.zs:556, Stir()
-			else if ((far > RIM + 4 && age > 35 * 12) || (still > 35 * 75 && still % (35 * 20) < 35)) Out2(a);
+			else if ((far > RIM + 4 && age > 35 * 12 && !(doorWant[7] && a.pos.y < -RIM)) || (still > 35 * 75 && still % (35 * 20) < 35)) Out2(a);

ambush.zs:576, Finish()
-		doorWant[8] = 1;
+		doorWant[7] = 1; doorWant[8] = 1;

ambush.zs:632, WorldTick(), after Super.WorldTick();
+		if (t >= 84) Behind(6, STARTY + 20, STARTY - 8);
+		if (act == COUNTDOWN || act == FIGHT) Behind(7, -RIM + 44, -RIM - 8);

ambush.zs:635-640, WorldTick()
-			if (t >= 84 && doorWant[6])                                 // (never on top of someone who has turned back)
-			{
-				bool away = true;
-				for (int i = 0; i < MAXPLAYERS; i++) if (playeringame[i] && players[i].mo && players[i].mo.pos.y < STARTY + 20) away = false;
-				if (away) doorWant[6] = 0;
-			}
```
Floor_Stop is special 275 (ENG actionspecials.h:266, p_lnspec.cpp:3868). The slab waits out its 100 tics before it turns round, so he waits under 3 seconds. slab.py: step back, step back and in again, leaning, and a pad with a sentry on the slab all come out right.
One short run settles it: `map RSQAMB`, throw a pad in the hall, walk into the chamber, pull the trigger.

## ARENA-2: CONFIRMED, HIGH
Tried to break it: the fighters lose COUNTKILL before their spawn is heard, but `IsLegalMonster` (functions.zscript:1203-1246) asks only for bIsMonster, not friendly, not a missile. `GameDisabled()` is a cvar. `isStarted = true` stands once, in Start(). The item destroys itself only on isStarted. The engine applies it to every hit, the ring of fire's too (p_interaction.cpp:1229-1247); Fire() passes DMG_NO_PAIN only. The arena's own waking undoes the freeze (tics -1) but not the item. The pack in his upload folder has no patch: there the fights work.
The reader's one-line fix in WorldThingSpawned is right for the ring. Better: the helper under ARENA-3, which does both maps. If the pack must not be touched, the reader's TakeInventory line works, put right after arena.zs:946.

## ARENA-3: CONFIRMED, MEDIUM. The proposed fix is WRONG, and so is the handoff's plan
**The handoff's plan** (add RSQAMB to the early return) is worse than the reader says. The monsters would be invulnerable, and so would HE: PlayerEntered (main.zscript:1025-1035) gives him `CCards_ChoiceInvulnerability` on every map, and it goes only when the game starts (tools.zscript:548). Its ModifyDamage sets 0 both ways (line 556-560), so he could not hurt anything either.
**The reader's fix** (copy the deck and call Start()) breaks two things:
- **It can stop the game.** Start() runs every DeckOperationCard. CCard_MutatingCard.Operation reads `game.gen.availableCards` with no test (general.zscript:225), and `gen` is null when no hand was generated: a script abort. The pack's own comment in Start() says "Prevent mutation crash". It needs that card in his permanent collection.
- **Tiers.** Start() steps the tiers whenever `progress % n == 0` (main.zscript:454-462). Without `progress++` it reads the same number as the last map and steps again.

**The fix: no card game at all on either map**, and nobody left waiting for it. The invulnerability he carries out of the break room is why the test must be in the item, not only in PlayerEntered (items travel, InterHubAmount 1).
```
functions.zscript, before GameDisabled()
+	// RSQ: the break rooms and the random hallway of RSQ Arcade Systems: no cards, no count, nobody waits for a hand
+	static bool RSQPlace()
+	{
+		return Level.MapName.Left(5) ~== "RSQAR" || Level.MapName ~== "RSQAMB";
+	}

main.zscript:780, WorldLoaded
-		if(Level.MapName.Left(5) ~== "RSQAR")
+		if(CCards_Functions.RSQPlace())

main.zscript:1006, WorldThingSpawned
-		if(!e.Thing || Level.MapName == "TITLEMAP" || ...
+		if(!e.Thing || CCards_Functions.RSQPlace() || Level.MapName == "TITLEMAP" || ...

actors/tools.zscript:548, CCards_ChoiceInvulnerability.Tick
-		if(g && (g.isStarted || CCards_Functions.GameDisabled()))
+		if(g && (g.isStarted || CCards_Functions.GameDisabled() || CCards_Functions.RSQPlace()))

thinkers.zscript:29, CCards_Actor_CardChoiceInvul.Tick (a save made before the fix)
-		if(game && game.isStarted)
+		if(game && (game.isStarted || CCards_Functions.RSQPlace()))
```
Do not put the test inside GameDisabled(): WorldLoaded would then return before `global` is set, and the "setdaily" event (main.zscript:196) reads it with no test. All four go in together, or the hallway cannot be won. Cost: his cards do nothing in the hallway. That is what the handoff asks for; say so to him.

## ARENA-4: CONFIRMED, MEDIUM
Only with Doom 1, no RSQ Monsters and no XMVE. The reader's fix would also drop kinds that a monster mod draws itself; this asks the class that will really stand there:
```
ambush.zs:362
 			if (OWNFROM[i] > w) continue;
+			class<Actor> q = OWN[i];
+			if (q) q = Actor.GetReplacement(q);
+			if (!q) continue;
+			if (!((class<RandomSpawner>)(q))) { TextureID x = RSQAS_Toy.ItemPic(q.GetClassName()); if (!x.IsValid()) continue; }      // (Doom 1 has no pictures of Doom 2's)
```

## ARENA-5: CONFIRMED, MEDIUM
No limit without RSQ Score (`staked` stays 0 there), so the board must not show one then.
```
arena.zs:998, Pays()
 		Rid(tPays);
-		for (int s = 0; s < 2; s++) sheet.Text(stake[s] > 0 && phase == BETS ? String.Format("PAYS %dG", Pay(s)) : ...
+		int laid = stake[0] + stake[1];
+		for (int s = 0; s < 2; s++)
+		{
+			int p = Pay(s);
+			if (p > laid && Gold() >= 0) p = min(p, laid + max(0, CAP - winnings));
+			sheet.Text(stake[s] > 0 && phase == BETS ? String.Format("PAYS %dG", p) : String.Format("PAYS %d TO %d", num[s], den[s]), "Y", BoxX(s), 422, -1, tPays);
+		}
```

## ARENA-6: CONFIRMED, MEDIUM (only with Brutal Doom last to replace ZombieMan)
Zombiemen.dec Spawn: about 3 tics, then `A_Jump(140, "ReplacePistol")` (140 of 256, 55 in 100), a PistolZombie at the same spot, Stop. Newborn takes it for a stray, Step's Rid removes it, Ready at sub 9 finds nobody and clears. In his load order Legion of Bones replaces ZombieMan with a RandomSpawner, so the plain one stands there and none of this happens.
The reader's test "or has lost its count" is always true (Enter clears the count). Test for a missing fighter only, and go back to the step where the tier is given.
```
arena.zs:893, Enter()
+		Ours(s, a);
+		return a;
+	}
+	void Ours(int s, Actor a)
+	{
 		a.ClearCounters();                          // off the map's count
 		... (the five lines as they are)
 		a.angle = Inward(s);
-		return a;
 	}
arena.zs, Newborn(), after the line "if (v ? v.Owner != null : ...) return;"
+		if (phase == SETUP && sub > 0 && !v)                          // Brutal Doom's zombies put another in their place as they are born: that one fights
+			for (int s = 0; s < 2; s++)
+				if (!mon[s] && (a.pos.xy - Corner(s, a.radius).xy).Length() < 8) { Ours(s, a); mon[s] = a; sub = 2; return; }
```
One run with Brutal Doom alone, Trooper as champ, would show it.

## The LOW ones
- **7:** `RIM + 126` to `RIM + 116` at ambush.zs:516. Nothing else uses the number.
- **8:** drop the champ after ten tries, as the reader says. Pick() alone cannot: it judges by Doom's health.
- **9:** in Of(): `String m = level.MapName; if (RSQAS_Ambush.Here()) { let h = RSQAS_Handler(EventHandler.Find("RSQAS_Handler")); if (h && h.run && h.run.valid) m = h.run.Current(); } r.place = Plain(m);`
- **10:** the reader's WorldLoaded line is right. His "fights still count" is not quite: Meet() finds nobody in the pool, so no "seen"; only a kill sets it to 1.

---
## New findings

### ARENA-X1: The Emergency Teleporter saves his life and locks him in the hall, and the game cannot go on
- Severity: CRASH (cannot continue)
- Kind: bug
- Where: Gadgets hand.zs:237-259 (Fetch), 189 (startAt), weapon.zs:219-239; ambush.zs:654
- What happens: he fights in the chamber with the red remote in his pockets (150 gold at the machine; also the claw, the bar's register, and dropped by monsters). A blow that would kill him leaves him at 1 health, and the remote sends him, by itself, to his pad if one stands, else to where he came into the map: the hall, y -1428. Slab 7 is shut. SAVED, and shut in for good. No pad and no odd step is needed, so of all the ways into ARENA-1 this is the likeliest.
- Proof: `startAt[n] = players[n].mo.pos` in PlayerEntered; Fetch: `Vector3 at = startAt[n]; ... gone = RSQGA_PadOut.Move(pmo, at);`; DoEffect: `if (guards && owner.health == 1) ... rescue[...] = true`. Neither file knows the map RSQAMB.
- Fix: ARENA-1's. S
- Sure: PROVEN by reading

### ARENA-X2: A monster charmed in the hallway is off the wave's list for good
- Severity: LOW. Where: ambush.zs:492; Grenade kinds.zs:492-545
- What happens: the Charm grenade makes it friendly for 10 seconds and 5 more a level, then hostile again. Standing() drops a friendly one at once, and only a spawn or a raise puts one on the list. So it fights on uncounted: the red number is one short, a wave (the last too, with its gold) can end while it lives, and it is never woken or fetched.
- Fix: keep it on the list and only leave it out of the number.
```
ambush.zs:490-494
 	int Standing()
 	{
-		for (int i = foes.Size() - 1; i >= 0; i--) if (!foes[i] || foes[i].health <= 0 || foes[i].bFriendly) { foes.Delete(i); bornAt.Delete(i); }
-		return foes.Size();
+		int n = 0;
+		for (int i = foes.Size() - 1; i >= 0; i--)
+		{
+			if (!foes[i] || foes[i].health <= 0) { foes.Delete(i); bornAt.Delete(i); }
+			else if (!foes[i].bFriendly) n++;               // (a charmed one turns back: it stays on the list)
+		}
+		return n;
 	}
ambush.zs:547
-			if (!a) continue;
+			if (!a || a.bFriendly) continue;
```
- Sure: PROVEN by reading

### ARENA-X3: A monster killed while morphed counts two in the bestiary, if its other shape counts as a kill
- Severity: LOW. Where: bestiary.zs:346
- What happens: the engine kills the original first and destroys it (p_interaction.cpp:342-388, 703-706), then reports the morphed body. By then `v.Alternative` and `paid` both read null, so the guard never holds. Nothing in his load order was found that uses the engine's morph (Corruption Cards' polymorph removes and spawns, which is counted once).
- Fix: `Actor paidAs;` beside `paid`; at 349 `paid = v; paidAs = v.Alternative; paidTic = level.maptime;`; at 346 `if (v == paidAs && paidTic == level.maptime) return;`. S
- Sure: PROVEN by reading. (Score's guard names the morph itself, NoteScored(victim.Alternative), and works.)

### ARENA-X4: A teleporter pad thrown into an open gate takes him in behind a line he cannot walk back over
- Severity: LOW (he always has the second pad to throw back out while a gate is open, and all six are at the end)
- Where: mkambush.py:138 (`blockplayers`); ambush.zs, no look at where players are. While he stands there that gate's monsters do not fit, and after 12 tries each is let go: a cheap way through a wave.
- Fix: in Stir(), beside the SoundAlert loop: `if (abs(mo.pos.x) > 110 && mo.pos.xy.Length() > RIM + 4) Out2(mo);`. Neither hall is wider than 106, and in the chamber nobody gets past 700. S
- Sure: PROVEN by reading (that the pad crosses the line: it is a missile, ENG p_map.cpp:936-944)

### ARENA-X5: A sentry left on a rising slab keeps that gate from ever opening again
- Severity: LOW. Where: ambush.zs:291. It takes every gate chosen for a wave to stop the fight.
- Fix: the Floor_Stop line under ARENA-1. Sure: PROVEN by reading, and in slab.py

### ARENA-X6: Fighting() reads both fighters without a look, after it has run their states
- Severity: LOW, hardening only: a null there is a script abort, but no monster was found whose See state removes it within one tic.
- Where: arena.zs:1240-1258. Fix: at 1240 `if (!a || !b) break;`, and before 1258 `if (!mon[0] || !mon[1]) return;` (the next tic's out0/out1 settles it). S

---
## A wave monster's death or loss: in what order, how often
Ambush.zs hears births and raises only, never a death. Each tic runs WorldTick first, then all actors (ENG p_tick.cpp). So the list is looked through once a tic, and a monster that dies in tic t is off it in tic t + 1, once, whatever killed it. "Dies" below is this order, inside one call:
1. damage event (health already off): the bestiary notes who struck;
2. AActor::Die: a morphed one's original first, whole;
3. death event: static handlers (**bestiary**), then the map's own (**Score**, Miniboss, stats, gadget drops);
4. **level.killed_monsters** + 1 if it still has COUNTKILL and is not friendly, then the player's own count;
5. next tic: off the **wave's list**. The route adds level.killed_monsters once, at Onward().

| Case | Wave list | killed_monsters | Bestiary | Score |
|---|---|---|---|---|
| Shot, or a drink's shock | -1 | +1 | +1 | full, once |
| Crushed | -1 | +1 | 0 | 0, unless a player had just sent it flying |
| Killed by another monster | -1 | +1 | 0 | every player, as Infighter |
| Morphed, then killed | original leaves with the kill; its other shape was on the list too if it counts as a kill (2 for one monster) | +1, or +2 if the other shape counts (the total rose with it) | 1, or 2 (X3) | once |
| Morph runs out | the shape leaves, the original never left | 0 | 0 | 0 |
| Raised (archvile, a champion, Monsters' own risers) | -1, then +1 again | +1 each death (total + 1 each raise) | +1 each death | full once, then 25 in 100 |
| Raised after its wave ended | joins the next wave; after the last, nothing waits for it | as above | as above | as above |
| Turned friendly | -1 at once, no death | 0 | 0 | 0 |
| ... killed while charmed | already off | +1, by Grenade itself (Undo) | 0 | goes to Score's own rules for a friend (not traced further) |
| ... charm runs out | never put back (X2) | 0 until killed | +1 when killed | full, once |
| Destroyed by another mod | -1 | 0 | 0 | 0 |
| Its body swapped (retier, polymorph, a draw of lots) | -1 and +1 | 0 | 0; the new body when killed | the place on the census moves over: once |
| Dropped by us (12 misfits, or 4 minutes) | -1 | 0 | 0 | 0 |
| Nightmare respawn | a new monster, +1 | +1 again when killed | +1 again | full again (a new body) |

- **The shock** (bar.zs:119): struck in the player's own tic with the player as source, so it is an ordinary kill. If the monster is already dead, a corpse takes no damage: nothing is counted twice.
- **Crushed:** our own slabs cannot do it. They never crush (CreateFloor's crush is -1): something alive stops the slab, a corpse is ground up, which counts nothing and may not be raised after.
- **Lost twice?** No case takes two off the list for one body, and Join refuses one that is on it. A swap made by an actor is safe: the new body is heard in the same tic. One made inside another mod's WorldTick, on the very last monster, would leave the list empty for one look and end the wave a moment early. RSQ Monsters' normal tier change is not made there.
