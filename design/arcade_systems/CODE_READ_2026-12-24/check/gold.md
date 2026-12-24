# CHECK of GOLD (gun kiosk, gadget machine, knife switch, and the calls between packs)

Nothing was run. Every path was followed again in the source; the shipped gunkiosk, claw (RSQ_ArcadeSystems.pk3) and ElementalSynthesis (RSQ_GunBonsaiVR.pk3) are the same as the source.
Two things the reader did not have: BD22 VR Reloaded 3.0.6.16 lies in the owner's uploaded rotation, so its `zscript/rsld/kiosk.zs` was read (settles GOLD-8); and Gun Bonsai's ElementalSynthesis.zsc, which the kiosk sells and which stops the game (GOLD-X1).
Offline tests: /home/claude/audit/tmp_check_gold/synth.py, refund2.py.

| Finding | Verdict | Severity | Why |
|---|---|---|---|
| GOLD-1 shelf goods taken by Distance Grab | CONFIRMED, wider | HIGH | no guard on either side; a pull from across the room does it too. The free ammo part is true only for guns that give ammo |
| GOLD-2 old route takes over a new game | CONFIRMED (same as ROUTE-3) | HIGH | only the map's name is asked; no NewGame hook in the pack |
| GOLD-3 machine pays back too much | CONFIRMED, figures corrected | MEDIUM | gold.add times Rank; real gain starts above Rank 20 |
| GOLD-4 Pistol Start clears what he bought | CONFIRMED (same as ROUTE-18) | MEDIUM, option off by default | ClearInventory spares only undroppable / unclearable |
| GOLD-5 old gun's list for up to 10 tics | CONFIRMED | LOW (was MEDIUM) | true, but the change must fall inside 10 tics |
| GOLD-6 base element sold from under its followers | PARTLY | MEDIUM | followers are dead only for this gun's own hits; they still work on a burn the other gun made |
| GOLD-7 waiting offer not checked again | CONFIRMED, fix changed | LOW | Pick() never calls Fits(); the reader's fix can lock the gun |
| GOLD-8 claw's legendary may give nothing | CONFIRMED, settled without a run | MEDIUM (was LOW) | BD22 VR answers 0 and makes nothing; it can also overwrite a legendary he has (GOLD-X2) |
| GOLD-9 switch changes Monster Tier for good | CONFIRMED | LOW | server cvar, archived; the only reset needs Rank on |
| GOLD-10 two quick throws, one color | CONFIRMED by reading | LOW | server cvars go by DEM_SINFCHANGED (d_netinfo.cpp:654) |
| GOLD-11 Leaving() before the MapExists test | CONFIRMED (same place as ROUTE-6) | LOW | the hand stays dead at the machine: also true |
| GOLD-12 smashed board resets the price | CONFIRMED | LOW | needs no fix |
| GOLD-13 route service says no on CLEARED | CONFIRMED | LOW | PlayerEntered comes before WorldLoaded; no normal way there |
| GOLD-14 Russian / Portuguese names | CONFIRMED | LOW | 53 pictures, codes 33 to 95; 22 Portuguese names have other letters |
| GOLD-15 triangles and skins | CONFIRMED, one skin missed | MEDIUM (opt) | 111,086 triangles is right; EIGHT 2048 skins, not seven: about 171 MB |
| GOLD-16 a letter an actor | CONFIRMED | LOW (opt) | |
| GOLD-17 slow lookups | CONFIRMED | LOW (opt) | 3.1 a tic and 14 at worst, counted again |
| GOLD-18 work while he is far | CONFIRMED | LOW (opt) | |

Counts: CONFIRMED 17, PARTLY 1, WRONG 0, NEEDS A RUN 0. New: 1 CRASH, 1 MEDIUM.

---

## Details

### GOLD-1: CONFIRMED, HIGH, and it does not need him to stand at the machine
- Guards looked for and not found: Decide() refuses only NOINTERACTION, MISSILE, INVISIBLE, no size, TNT1, an Owner, and what a mod denied by "grab.deny" (never sent). near.zs DgTick, TakeInto, CallTryPickup and TryPickup never ask bSpecial.
- WIDER: the pull from a distance uses the same Decide (cone.zs BestFrom, reach 512 units, palm out). The toys put the thing back on its shelf every tic, but the pull's place is worked out from where it started (flight.zs StepPath: `ArcAt(flyFrom[h], palm, ...)`, then TryMove), so it arrives all the same and Catch() calls TakeInto. RSQAS_ToyBlock does not stop it (bTHRUACTORS). So an ordinary Distance Grab anywhere in the room can lock a shelf tool, a kiosk gun or the bench's gun.
- He loses his own tool: PROVEN on paper. Buy() on that slot sets `v.mo = item[i]` (his own tool); Hand() asks "give" (Gain) and then `v.mo.Destroy()`. For Beacon and Emergency "room" answers 0, so there it needs the save and load (Again() -> Wipe() destroys all of `all`).
- CORRECTION, free ammo: only guns with AmmoGive over 0. In his own rotation nearly every BD22 gun has 0 (DEFAULTWEAPON.dec) and answers AMMO FULL. The Revolver (18), Flamethrower (100) and Incendiary Launcher (6) do give, and the axe gives +1 each time up to 10 (axegrab.zs Claim). Other weapon sets give theirs.
- FIX is right. Engine p_mobj.cpp:3964-3998: a NOINTERACTION actor still runs its states, is taken out of the block map by the engine, and SetOrigin still moves it. A save made before the fix is laid out again by Again(), so it is covered. Nothing changes without Distance Grab.
```
gadgetmachine.zs:92
-		g.bSpecial = false; g.bNoGravity = true; g.bSolid = false; g.vel = (0, 0, 0);
+		g.bSpecial = false; g.bNoGravity = true; g.bSolid = false; g.bNoInteraction = true; g.vel = (0, 0, 0);		// (no hand of RSQ Distance Grab's takes it)
gunkiosk.zs:86
-		g.bSpecial = false; g.bNoGravity = true; g.bDropped = false; g.bSolid = false; g.vel = (0, 0, 0);
+		g.bSpecial = false; g.bNoGravity = true; g.bDropped = false; g.bSolid = false; g.bNoInteraction = true; g.vel = (0, 0, 0);
toys.zs:478
-		if (gun) { gun.bSpecial = false; gun.bNoGravity = true; gun.bDropped = false; gun.vel = (0, 0, 0); }
+		if (gun) { gun.bSpecial = false; gun.bNoGravity = true; gun.bDropped = false; gun.bNoInteraction = true; gun.vel = (0, 0, 0); }
```

### GOLD-2: CONFIRMED, HIGH (ROUTE-3 is the same bug; fix once)
- An ordinary SAVE on that map is taken over as well: Enter(true) with a null `run` loads the card (handler.zs:499-500).
- stagecard.zs:142 reads the card by itself and needs the same question, or the stage card still shows.
- The fix's clearing point checked: NewGame() is called for every new game (g_level.cpp:1450) and ALSO for a death that restarts the map from scratch (g_game.cpp DoReborn -> G_InitNew). That is harmless here: on a route map the CONTINUE screen holds the player PST_DEAD and goes on by ChangeLevel, and in the room Go() sets the mark again.
```
mainmenu.zs:374 class RSQAS_Session
+	bool onRoute;						// this game came through the break room (never saved; a new game clears it)
+	override void NewGame() { onRoute = false; }
+	static void Mark(bool b) { let s = RSQAS_Session(StaticEventHandler.Find("RSQAS_Session")); if (s) s.onRoute = b; }
+	static clearscope bool Is() { let s = RSQAS_Session(StaticEventHandler.Find("RSQAS_Session")); return s && s.onRoute; }
handler.zs:499
+		if (loaded) RSQAS_Session.Mark(run && run.valid);
 		if (loaded && run && run.valid) run.Save();
handler.zs:512
-			if (run.valid && (run.state == RSQAS_Run.PLAYING || ...
+			if (RSQAS_Session.Is() && run.valid && (run.state == RSQAS_Run.PLAYING || ...
handler.zs:632 and :659
-		leaving = true;
+		leaving = true; RSQAS_Session.Mark(true);
stagecard.zs:143
-		if (!run.valid || run.state != ...
+		if (!RSQAS_Session.Is() || !run.valid || run.state != ...
gunkiosk.zs:21 (GOLD-13 with it)
-		return r.valid && r.state == RSQAS_Run.PLAYING && r.Current() ~== level.MapName ? 1 : 0;
+		return RSQAS_Session.Is() && r.valid && (r.state == RSQAS_Run.PLAYING || r.state == RSQAS_Run.CLEARED) && r.Current() ~== level.MapName ? 1 : 0;
```

### GOLD-3: CONFIRMED, MEDIUM
- Buying six Beacons costs 1200 and one is kept. In the bank: Rank 0 -200, Rank 20 +-0, Rank 25 +50, Rank 50 +300, Rank 100 +800, and the Beacon each time. The reader's +500 / +1000 are against the fair 1000 back, not what the bank gains.
- The fix is right. Rank's factor is never under 1, so nothing is underpaid.
```
gadgetmachine.zs:147
-	void PayBack(RSQAS_Vended v, PlayerPawn mo) { let b = Of("RS_ScoreService"); if (b) b.GetInt("gold.add", "gadgets", COST[v.slot], 0, mo); }        // (his gold)
+	void PayBack(RSQAS_Vended v, PlayerPawn mo)                // his gold, exactly: RSQ Score adds Rank's part to all that comes in, and that goes back (arena.zs Give)
+	{
+		let b = Of("RS_ScoreService");
+		if (!b) return;
+		int n = COST[v.slot], had = b.GetInt("gold", "", 0, 0, mo), now = b.GetInt("gold.add", "gadgets", n, 0, mo);
+		if (had >= 0 && now > had + n) b.GetInt("gold.spend", "gadgets", now - had - n, 0, mo);
+	}
```

### GOLD-4: CONFIRMED, MEDIUM while the option is on (ROUTE-18 says LOW; it is lost gold)
- Smallest fix: the machine sells nothing then, and its prices are red. The bar's register and the claw need the same word from him.
```
gadgetmachine.zs:51
-	bool Fits(int i, PlayerPawn mo) { let s = Of("RSQGA_Service"); return s && s.GetInt("room", WARE[i], 0, 0, mo) == 1; }
+	bool Fits(int i, PlayerPawn mo)
+	{
+		let ps = CVar.FindCVar("rsqas_pistolstart");
+		if (ps && ps.GetBool()) return false;                  // (all he carries is taken at the door)
+		let s = Of("RSQGA_Service"); return s && s.GetInt("room", WARE[i], 0, 0, mo) == 1;
+	}
```

### GOLD-5: CONFIRMED, but LOW
- True as written: Show() sets held[s] and leaves was[s], cls and cost[s] alone. The gun must change in the last 10 of the finger's 16 tics, and both guns must have the same upgrade; else reroll.take answers 0 and nothing is taken. Without a headset it is easier (one press, no fill).
- Fix is right; `used[]` stays as it is, so no second sale comes of it.
```
gunkiosk.zs:79
-		held[s] = w;
+		held[s] = w; was[s] = "?"; at[0] = at[1] = -1;       // (a new gun: its own list and price at once, and the finger begins again)
```

### GOLD-6: PARTLY, MEDIUM
- True: Take() never asks what is left; the followers stay and count as an element.
- Not true: "do nothing". DotModifier and Infernal Kiln look for the burn ON THE MONSTER, whoever made it, so they work when his other gun burns. He can also sell the followers, at 200 and 400.
- Fix, with the masteries under their intermediate too (names checked in Fire, Acid, Poison, Lightning.zsc):
```
reroll.zs, before Take
+	// 0 a base element, 1 what stands on it, 2 a mastery or anything else
+	static int Rung(String c)
+	{
+		if (c == "TFLV_Upgrade_IncendiaryShots" || c == "TFLV_Upgrade_CorrosiveShots" || c == "TFLV_Upgrade_PoisonShots" || c == "TFLV_Upgrade_ShockingInscription") return 0;
+		if (c == "TFLV_Upgrade_BurningTerror" || c == "TFLV_Upgrade_ConcentratedAcid" || c == "TFLV_Upgrade_Weakness" || c == "TFLV_Upgrade_Thunderbolt") return 1;
+		return 2;
+	}
+	static bool Needed(TFLV_Upgrade_UpgradeBag bag, TFLV_Upgrade_BaseUpgrade u)
+	{
+		let e = TFLV_Upgrade_ElementalUpgrade(u);
+		if (!e || e.Element() == TFLV_Upgrade_ELEM_NULL) return false;
+		for (int i = 0; i < bag.upgrades.Size(); i++)
+		{
+			let o = TFLV_Upgrade_ElementalUpgrade(bag.upgrades[i]);
+			if (o && o != e && o.Element() == e.Element() && Rung(o.GetClassName()) > Rung(e.GetClassName())) return true;
+		}
+		return false;
+	}
reroll.zs:72
 		let u = bag.upgrades[at];
+		if (Needed(bag, u)) return 0;                   // (sell what stands on it first)
```

### GOLD-7: CONFIRMED, LOW; the reader's first fix is BAD alone
- If Pick() refuses and none of the three fits any more, the gun is stuck: reroll.take refuses while rsqOffer is set, and what he paid is lost. Refuse only while another of the three still fits:
```
reroll.zs:113
 		uint lv = max(1, info.rsqOfferLevel);
+		// (the gun has gone on leveling since: one that no longer fits is refused, unless none of the three does)
+		let reg = TFLV_Upgrade_Registry.GetRegistry();
+		bool any = false, mine = false;
+		for (int i = 0; reg && info.wpn && i < f.Size(); i++) { int k = reg.FindRegistration(f[i]); if (k >= 0 && Fits(info, reg.upgrades[k], lv)) { any = true; if (f[i] == cls) mine = true; } }
+		if (any && !mine) return 0;
```

### GOLD-8: CONFIRMED, MEDIUM. No run needed
- BD22 VR Reloaded 3.0.6.16 zscript/rsld/kiosk.zs: "roll.kiosk" is the old Roll(): it asks nothing about what he carries and names no gun. Give() (263-280): `if (ti < 0 || !Carries(pp, ti)) return 0;`, "not carried: 0, nothing made". The note in PART_4.md (it drops a pickup) is about an older version.
- claw.zs:287 throws the answer away and plays the win sound: 300 gold for nothing. claw.zs's own head says "a legendary on a gun he carries", which the code does not do.
- One fix for this and GOLD-X2, below.

### GOLD-9, 10, 11, 12, 13, 14: CONFIRMED, LOW
- 10, exact: tierswitch.zs:85 `t = clamp(lit + dir, 1, LAMPS); c.SetInt(t);`. `lit` follows the cvar again within 9 tics when nothing is pending, so a slider moved elsewhere is still met.
- 11: moving Leaving() below the MapExists test is right, but ROUTE-6 is the bigger bug on the same lines (the route is wiped): make that fix, and this one comes with it. The dead hand, exact: gadgetmachine.zs:219 `if (v && !v.mo) { if (v.phase == 3) holds[v.by] = false; v.phase = 2; ...`.
- 13: goes with GOLD-2's diff. The net game half is not worth code: the toys and CONTINUE are off there.
- 14: fix is right.

### GOLD-15 to 18: CONFIRMED
- 15: every number counted again. MISSED: the Beacon's skin (beacon.png) is 2048x2048 as well (MODELDEF.companion:353-360) and it stands on the bottom shelf. Eight skins x 21.3 = about 171 MB. The shelf model must cover it too.
- 17: the kept service has to be `transient`, as in stats.zs, or a load leaves it null with "asked" still set.

---

## New findings

### GOLD-X1: A hit with Elemental Beam, Blast or Wave can stop the game
- Severity: CRASH (script abort). Late in a game: the gun needs two mastered elements
- Kind: bug
- Where: GunBonsaiOffhandVR/ca.ancilla.bonsai/upgrades/ElementalSynthesis.zsc:20-30 (elements), 32-35 (GetColour), 79-86 (Beam), ParticleRing in the AoE; reached from reroll.zs Take / Pick and from any level-up
- What happens: the upgrade learns its two elements ONCE, on its first hit, and it asks the MAIN hand's gun, whichever gun fired. Then it reads element 0 and element 1 without asking how many there are. Two ways there:
  1. No kiosk needed: the OFF hand's gun gets Elemental Beam, Blast or Wave, and the main hand's gun has no element, or one. The first hit with the off hand's gun aborts.
  2. The kiosk: he gets Beam in the break room, then sells every upgrade of one of its two elements before he has hit anything with that gun. The first hit aborts.
  If the main gun has two OTHER elements there is no abort, but the upgrade copies the wrong pair for good. The same after an element is sold later: it goes on looking for the sold one and never learns the new one.
- Proof: `let info = TFLV_PerPlayerStats.GetStatsFor(pawn).GetInfoForCurrentWeapon();` with PerPlayerStats.zsc:613-618 (`GetInfoForHand(0)` first). `return colours[elements[i]];` called with 0 and 1 when `vfx_mode() == TFLV_VFX_FULL`; the default is that (CVARINFO:25 `bonsai_vfx_mode = 2`, the enum's third). Engine: codegen.cpp:8129 OP_BOUND_R, vmexec.h:1021 ThrowAbortException(X_ARRAY_OUT_OF_BOUNDS). The off hand's gun does get its own upgrades called (PerPlayerStats.zsc:1605-1609, `creditingInfo = info`). Guards looked for: none in OnDamageDealt, GetColour, Take or Pick. synth.py shows the five cases.
- It overturns the report's summary line 1 ("no script abort") for what the kiosk sells, and "Checked and fine: ElementalSynthesis ... right": Fits() is right, the upgrade itself is not.
- Fix: ask the gun that fired; never read past the end; forget the elements when the gun's upgrades change. A save with a wrong pair keeps it until the gun's next sale. S
```
ElementalSynthesis.zsc:21
-    if (elements.size() > 0) return;
+    if (elements.size() > 1) return;
+    elements.clear();
ElementalSynthesis.zsc:23
-    let info = TFLV_PerPlayerStats.GetStatsFor(pawn).GetInfoForCurrentWeapon();
+    let stats = TFLV_PerPlayerStats.GetStatsFor(pawn);
+    if (!stats) return;
+    let info = stats.creditingInfo ? stats.creditingInfo : stats.GetInfoForCurrentWeapon();   // RSQ PATCH: the gun that fired, either hand
+    if (!info) return;
ElementalSynthesis.zsc:34 (GetColour)
+    if (i >= elements.size()) return "black";
     return colours[elements[i]];
reroll.zs:98 (Take) and :118 (Pick), before `bag.RsqOvercharge(info.stats, info);`
+		for (int i = 0; i < bag.upgrades.Size(); i++) { let es = TFLV_Upgrade_ElementalSynthesis(bag.upgrades[i]); if (es) es.elements.Clear(); }
```
- Sure: PROVEN by reading. Shortest run if wanted: off-hand gun with two masteries and Beam, plain main gun, one shot at a monster.

### GOLD-X2: A legendary won from LUCKY CLAW can wipe a better one off his gun
- Severity: MEDIUM
- Kind: bug
- Where: claw.zs:104, 116-121, 287; BD22 VR Reloaded zscript/rsld/kiosk.zs:263-317, 612-623
- What happens: the ball shows the slot's stand-in gun. BD22 VR puts the effect on the first gun of that slot he carries without a legendary; if each has one, it REPLACES the first gun's, main hand. The claw's are Common to Rare, so an Epic from a Big Boss can be lost to a Common one, with no word before it. The Boss kiosk shows "REPLACES" and lets him choose; the claw does not.
- Proof: `RSLD_Legend.Give(pp, s, r, e, rec, true)` (true: replace); CarriedOfSlot: `if (he == "") return i; if (any < 0) any = i;` ... `return any;`.
- Fix (for GOLD-8 too): roll for guns he carries that are free, give to the free hand, pay back when nothing was given. Requests "guns", "roll.gun" and "yours" are there since "guns.v" 1; an older BD22 VR then has no legendaries in the claw. M
```
claw.zs:104
-		if (lg) { String all6 = lg.GetString("roll.kiosk", "", 3, 4 + luck * 3); if (all6 != "") all6.Split(leg, ";"); }
+		if (lg && lg.GetInt("guns.v") >= 1)            // only on guns he carries that have none yet
+		{
+			Array<String> free6; String l6 = lg.GetString("guns", "free", 0, 0, mo);
+			if (l6 != "") l6.Split(free6, "|");
+			for (int i = 0; i < 3 && free6.Size(); i++)
+			{
+				int j = Random[rsqastoy](0, free6.Size() - 1);
+				String o = lg.GetString("roll.gun", free6[j], 1, 4 + luck * 3);
+				if (o != "") leg.Push(o);
+				free6.Delete(j);
+			}
+		}
claw.zs:287
-		if (k.Left(7) == "legend:") { let l = Legends(); if (l) l.GetInt("give", k.Mid(7), 0, 0, mo); Say("rsqas/claw_win", mo); return; }
+		if (k.Left(7) == "legend:")
+		{
+			let l = Legends(); String o = k.Mid(7); int hand = 0, got = 0;
+			if (l)
+			{
+				Array<String> y; String ys = l.GetString("yours", o, 0, 0, mo); ys.Split(y, "|");
+				if (y.Size() && y[0].ToInt() >= 0) hand = 1;           // the main hand's has one: the off hand's copy takes it
+				got = l.GetInt("give", o, hand, 0, mo);
+			}
+			if (got > 0) { Say("rsqas/claw_win", mo); return; }
+			let b = Bank();                                         // nothing was given: his gold back, exactly (arena.zs Give)
+			if (b) { int had = b.GetInt("gold", "", 0, 0, mo), now = b.GetInt("gold.add", "LUCKY CLAW", PRICE, 0, mo); if (had >= 0 && now > had + PRICE) b.GetInt("gold.spend", "LUCKY CLAW", now - had - PRICE, 0, mo); }
+			else { free++; grabs--; }
+			Say("*usefail", mo); return;
+		}
```
- Left over: a gun given a legendary between the deal and the win can still be replaced; the hand test covers all but both hands full.
- Sure: PROVEN by reading both packs (3.0.6.16).

## Read again and nothing more found
Service names, argument order and "missing" answers against Score, Miniboss, Gadgets, Monsters, Visual Rewards and Glow In The Dark: as the report says. The gadget machine's hatch with both hands, a held thing swept away, and load in mid-fall: right, but for the dead hand in GOLD-11. Whip, Grapple and Companion have no pickup of floor items by hand, and RSQ Saber's Force pull asks bSpecial (ubqs_force.zs:531), so GOLD-1 is Distance Grab's alone.
