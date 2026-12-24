# CHECK OF LANE BAR (read/bar.md)
Checked by reading every path in bar, smoke, clutter, chatter and order.zs, and what they call in arena, ambush, handler, toys, cast, pets, gadgetmachine, Score and Gadgets, plus the engine source. Offline tests: tmp_check_bar/sim.py (geometry, a thrown glass) and md3.py (triangles). Nothing was run in the game, and no diff below has been compiled.

| Finding | Verdict | Severity | Reason |
|---|---|---|---|
| BAR-1 | PARTLY | MEDIUM (was HIGH) | The hallway does use up and clear the drinks, but they work during its fight; the gold is not simply gone |
| BAR-2 | NEEDS A RUN | MEDIUM | Code and geometry hold; whether his hand passes that low is the only open point. Part of the fix is bad |
| BAR-3 | CONFIRMED | MEDIUM | No guard between the bar's spending and Close() |
| BAR-4 | CONFIRMED | MEDIUM | Stand() never asks whether the place is on the counter |
| BAR-5 | CONFIRMED | MEDIUM | P_GiveBody's vibration has a floor of 0.4 and no lower limit on the amount healed |
| BAR-6 | CONFIRMED | MEDIUM | Spend comes before Drink, and Drink reports nothing. A simpler fix is below |
| BAR-7 | CONFIRMED | LOW | One more way in: taking his glass (bar.zs:614) |
| BAR-8 | CONFIRMED | LOW | clutter Busy() does not ask the nut toy |
| BAR-9 | CONFIRMED | LOW | On the active side `source` is the one being hit |
| BAR-10 | CONFIRMED | LOW | Both price tables compared; HeadGun is missing from WHAT[] |
| BAR-11 | CONFIRMED (all four) | LOW | The first fix needs a null check |
| BAR-12 | CONFIRMED (count) | LOW | The rag part of the fix would make the rag streak |
| BAR-13 | CONFIRMED | LOW | Recounted from the md3 files: 134,582 |
| BAR-14 | CONFIRMED | LOW | Sizes read from the files; RGBA8 is from the teardown (16, 5.5) |
| BAR-15 | CONFIRMED, FIX WRONG AS WRITTEN | LOW | The tipped buckets would swing between angles every tic |
| BAR-16 | CONFIRMED | LOW | Only on a change of picture; small |
| BAR-17 | CONFIRMED | LOW | Seven hidden actors |
| BAR-X1 | NEW | MEDIUM | A regular's own thrown glass is held against the player, and remembered |
| BAR-X2 | NEW | LOW | The register sells medikits and armor to a man who cannot pick them up |
| BAR-X3 | NEW | LOW | A glass can be left hanging in the air by the drunk; taking an empty counts as stealing |

I agree with "no CRASH". I looked for bad indexes (pal, turnT, REGS + n, WHAT/G, the clutter tables), nulls after Destroy, and unbounded loops, and found none.

---
## Details

### BAR-1: PARTLY, MEDIUM
True: "RSQAMB" is not IsRoom, so onMap is true there and line 97 clears everything on the next map. RSQAMB is not in a hub (MAPINFO, no hub cluster), so berserk is stripped on leaving. No guard found.
Overstated: "eats every drink", "gold lost". DoEffect and ModifyDamage run in the hallway as on any map, through 15 seconds of setup, four waves and the pauses. The timed drinks are spent in a real fight. What he loses is Red and Brown for the map he chose, and any time left over. It needs stage 2 or later, 1 in 5, once a route.
Fix: works, and is safe with old saves (one made in the hallway is cleared once more, as today). It has a cost: the drinks then do nothing in the hallway fight. That is the owner's choice.
```
bar.zs:98
-			at = level.MapName; onMap = !RSQAS_Handler.IsRoom(at); zap = null; zapRest = 0;
+			at = level.MapName; onMap = !RSQAS_Handler.IsRoom(at) && !RSQAS_Ambush.Here(); zap = null; zapRest = 0;
```

### BAR-2: NEEDS A RUN, MEDIUM
Stools 2 and 3 (counted from 0) are always free; at stool 3 the glass comes to (633, 170). Closest pass of a straight reach to the coaster: 2.9 from z 36, 4.1 from z 40, 5.2 from z 44 (it lays at under 5.0). Arena.Step asks nothing about the hand.
Shortest run: VR, bets open, stand at that stool, take the free drink, watch the blue coaster.
Fix: "no bet for a fast hand" is bad. `was` is set on the way in, so a quick, meant touch would be swallowed. The z 36 limit cuts into honest touches (they count up to z 37.3). Better: move the glass, and ignore a hand that holds one. At y -20 the reach stays 8.5 or more from the coaster, and 10.8 from the nearest glass of the row.
```
bar.zs:402
-		if (k == GIFT) return (LANE, SeatY(giftSeat), TOP);
+		if (k == GIFT) return (LANE, giftSeat == 3 ? -20 : SeatY(giftSeat), TOP);          // (not straight behind the blue coaster)
arena.zs, before the loop at 1451
+		RSQAS_BarToy br;
+		for (int k = 0; k < room.toys.Size() && !br; k++) br = RSQAS_BarToy(room.toys[k]);
arena.zs, first line inside the inner loop (1454)
+				if (br && br.grab[i] >= 0) { was[p * 2 + i] = true; continue; }          // that hand has a glass
```

### BAR-3: CONFIRMED, MEDIUM
Bet() checks the bank only at the touch. Swallow and Buy look at the whole bank. RS_ScoreGold.Spend is all or nothing (-1). Close() zeroes the stake, sets phase = WALK, and Stakes() then skips the piles. They go at Leave() or the next bets. The board does show 0G.
Fix: both lines are needed, because Purse() runs only every 12 tics. No endless recursion: the second pass has no stake. Without Score g is -1 and nothing changes.
```
arena.zs:1030, after  int g = Gold();
+		if (phase == BETS && g >= 0 && stake[0] + stake[1] > g) { stake[0] = stake[1] = 0; Stakes(); Pays(); return; }          // he has spent it since
arena.zs:1117
-			if (Ask("RS_ScoreService").GetInt("gold.spend", "PLACE YOUR BETS", laid, 0, who) < 0) laid = stake[0] = stake[1] = 0;
+			if (Ask("RS_ScoreService").GetInt("gold.spend", "PLACE YOUR BETS", laid, 0, who) < 0) { laid = stake[0] = stake[1] = 0; Stakes(); }
```

### BAR-4: CONFIRMED, MEDIUM
Recomputed: all three booths send the glass to y 169.5 at x 830, 910 or 990, at z 25. It stays until the bartender comes or he takes it.
Fix: right idea, but a fixed +4.5 or -4.5 can push it off a small table (radius 9.6). Step toward the table's middle.
```
bar.zs:665
-		else for (int j = 0; j < SLOTS; j++) if (j != k && gst[j] == GG_STAND && (gpos[j].xy - at.xy).Length() < 4) { at.x = gpos[j].x < -3 ? -0.5 : -8; break; }
+		else for (int j = 0; j < SLOTS; j++) if (j != k && gst[j] == GG_STAND && (gpos[j].xy - at.xy).Length() < 4)
+		{
+			if (Far(at)) { Vector3 mid = ToBar((Table(at), TABLEY, 0)); at.y = gpos[j].y + (gpos[j].y < mid.y ? 4.5 : -4.5); }
+			else at.x = gpos[j].x < -3 ? -0.5 : -8;
+			break;
+		}
```

### BAR-5: CONFIRMED, MEDIUM
p_mobj.cpp:939-947: level 0.406 for 100 ms on both hands, only for the console player. The only switch is vr_enable_haptics (gl_openvr.cpp ProcessHaptics). Fix is good; health is known to be above 0 at that point.
```
bar.zs:103
-		if (left[1] && t % 70 == 0) Owner.GiveBody(1, 100);
+		if (left[1] && t % 70 == 0 && Owner.health < 100) { Owner.health++; if (Owner.player) Owner.player.health = Owner.health; }          // (GiveBody shakes both hands)
```

### BAR-6: CONFIRMED, MEDIUM
Checked P_GiveBody's cap and BasicArmorPickup.Use's early return. In the room the drink's time does not run, so a second glass of the same timed drink always gives nothing.
Fix: a separate "would it do anything" test must copy the engine's rules (skill armor factor, bonus health). Simpler, and what the register does: give first, take the gold only if something changed. bar.zs is the only caller of Drink. The Pistol Start loss (off by default) is not cured by this.
```
bar.zs:80-90
-	static void Drink(PlayerPawn mo, int t)
+	static bool Drink(PlayerPawn mo, int t)          // false: it could do nothing for him
 	{
-		if (!mo || mo.health <= 0) return;
+		if (!mo || mo.health <= 0) return false;
+		int hp = mo.health, ar = mo.CountInv("BasicArmor");
 		(the three t == 0 / 8 / 12 lines stay)
-		if (Lasts(t) < 1) return;
+		bool did = mo.health != hp || mo.CountInv("BasicArmor") != ar;
+		if (Lasts(t) < 1) return did;
 		(the two lines that find or give b stay)
-		if (b) b.left[clamp(t, 0, 12)] = Lasts(t);
+		if (b && b.left[clamp(t, 0, 12)] < Lasts(t)) { b.left[clamp(t, 0, 12)] = Lasts(t); did = true; }
+		return did;
 	}
bar.zs:672-673
-		int n = Price(mo, k);
-		if (Gold(mo) < 0 ? had >= FREE_DRINKS : (n > 0 && !Spend(mo, n))) { Say("*usefail", mo); return false; }
+		int n = Price(mo, k), g = Gold(mo);
+		if ((g < 0 ? had >= FREE_DRINKS : g < n) || !RSQAS_Buzz.Drink(mo, tier[k])) { Say("*usefail", mo); return false; }
+		if (n > 0) Spend(mo, n);
bar.zs:679
-		RSQAS_Buzz.Drink(mo, tier[k]);
```

### BAR-7 to BAR-11: CONFIRMED, LOW
- 7: only bar.zs uses Act(4), so the guard in Act() harms no other toy. Act(5) at 8 seconds still passes. It also covers line 614 (Act(3) when his glass is taken).
- 8: the bowl's and the coaster's reaches (4.8 and 3.6) overlap, being 7.0 apart. NutToy steps before ClutterToy, so its inHand is already set. Fix good.
- 9: fix good. The passive side already excludes himself.
- 10: "two to eight times" is right (Beacon 2, HeadGun 8.3).
- 11: the first fix must be `if (pal[r]) palOdd[r] = pal[r].habit;`, before the FEED and CAR tests. The hat fault lasts under a second (tic 45 to 70).

### BAR-12: CONFIRMED (count), LOW
SetOrigin does unlink, link and P_FindFloorCeiling for each call. Fix, with one correction: the rag is placed with `moving` true. If it is not moved while hidden, it streaks across the counter for one tic when it shows again. Place it with `moving` false on the first tic it is visible.

### BAR-13, BAR-14, BAR-16, BAR-17: CONFIRMED, LOW
Triangles recounted: bar 41,950, stool 5,968 in two surfaces, booth 6,692, register 6,624, glasses 30,124, shoes 13,600. Texture sizes and the memory sums hold.

### BAR-15: CONFIRMED, LOW, fix wrong as written
RSQAS_Clut has +INTERPOLATEANGLES. Put() sets the angle after Spawn, so PrevAngles is still 0. Only the p_tick.cpp walk clears that, and STAT_INFO takes the actor out of the walk. models.cpp:89 would then draw the tipped buckets (262 and 172 degrees) and the full one swinging from 0 each tic, for the whole visit. Clear it first, in a class of its own for the still things:
```
override void PostBeginPlay() { Super.PostBeginPlay(); ClearInterpolation(); ChangeStatNum(STAT_INFO); }
```

---
## New findings

### BAR-X1: A regular who throws his own glass off the counter hits himself with it, and holds it against the player for good
- Severity: MEDIUM
- Kind: bug
- Where: bar.zs:737-745 (Fall), 953-957 (Over); cast.zs:166-173
- What happens: his side loses in the ring, and half the time he sweeps his glass off the counter. It falls on him. Fall() takes any glass faster than 2.5 for one the player threw: he winces, `like = -1` (he turns his back on the player for the rest of the visit), and THREW is added to what he remembers, kept in the cvar rsqas_cast. Two of them make a newcomer dislike the player on later visits (2 x 2 > 3).
- Proof: Over: `gvel[k] = (-1.6, frandom(-0.8, 0.8), 2.4)`. Fall: `if (v.Length() > 2.5) ... (w.xy - f.at.xy).Length() > 14 ... f.like = -1; RSQAS_Cast.Result(f.id, RSQAS_Cast.THREW)`. Simulated with the real numbers over 21 sideways speeds: at stools 1, 4 and 5 it hits him 21 of 21 times, at stool 0 18 of 21, on the sixth tic at z 30.6. Nothing in Fall knows who let the glass go. Booth guests are not hit; their glass reaches the window first.
- Fix: ask for sideways speed. The regular's is 1.79 at most, and a hand that only sets down is under 2.2. A glass the player merely drops beside somebody stops counting as thrown too. S
```
bar.zs:737
-		if (v.Length() > 2.5) for (int n = 0; n <= NPAL; n++)           // and one thrown at somebody
+		if (v.xy.Length() > 2.0) for (int n = 0; n <= NPAL; n++)           // and one thrown at somebody (not one swept off the counter: that goes 1.8 at most)
```
- Sure: PROVEN by reading and simulation

### BAR-X2: The register takes gold for a medikit or armor he cannot pick up
- Severity: LOW
- Kind: bug
- Where: bar.zs:1278-1282, 1362
- What happens: at full health he buys the Medikit (100), or with 200 armor the BlueArmor (300). It is thrown on the floor, the gold is gone, and he cannot take it. It is lost if he leaves without needing it.
- Proof: HandOver returns `a != null` for these three; health and armor are never asked. The comment at 1362 ("nothing is taken for what he has no room for"), which BAR-6 cites as right, is true only of gadgets and ammo.
- Fix: refuse before the Spawn when health or armor is already at what the item gives. S
- Sure: PROVEN

### BAR-X3: Take the drunk's empty glass while he lifts another, and the other hangs in the air
- Severity: LOW
- Kind: bug
- Where: bar.zs:614, 862-863, 888
- What happens: the drunk also drinks glasses left near him (LeftBy). If the player takes the drunk's OWN glass in that second and a half, palT is set to 0 but the lifted glass stays GG_LIFT with due 0. It hangs there until the player takes it or the room is loaded; the bartender never fetches it. The same line counts an EMPTY glass as stolen (STOLE), though he only tidied it away.
- Proof: line 614 clears palT whichever glass the drunk holds. NextDue looks only at GG_STAND and GG_GONE.
- Fix: in 614, `if (palCup[best - REGS] == best) palT[best - REGS] = 0;`, and Result(STOLE), Act and Voice only if `full[best]`. S
- Sure: PROVEN by reading; the window is short
