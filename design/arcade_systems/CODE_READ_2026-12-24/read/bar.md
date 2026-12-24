# BAR: bar.zs, smoke.zs, clutter.zs, chatter.zs, order.zs
1. No CRASH found: every array index, null after Destroy, division and loop in the five files was followed and is guarded. No dead end in the bartender's machine.
2. One HIGH: with Random Hallways on (the default, 1 in 5), the hallway fight counts as "the next map" and eats every drink bought in the room.
3. Five MEDIUM: reaching for the free drink at one stool can lay a bet; a bet can go void with its coins still lying there; a glass set beside another on a booth's table jumps into the air by the pool table; the green drink buzzes both hands every 2 seconds; White and Common can take gold and give nothing.
4. Eleven findings are bugs or small faults (1 HIGH, 5 MEDIUM, 5 LOW) and six are optimizations. The thirteen prices, times and effects otherwise do what the table says, and they stack and end properly.
5. Cheapest speed-ups: stop re-placing about 20 still things every tic (each is two walks over the map's lines), and cut the counter's model (41,950 triangles) and the four 2048 skins (about 112 MB with their light maps).

Read in full: bar.zs, smoke.zs, clutter.zs, chatter.zs, order.zs, toys.zs, handler.zs, cast.zs, lounge.zs. In part: arena.zs 680-1484 (bets, fight, counter), ambush.zs 1-130 and its way out, continue.zs, pets.zs (nuts, Busy, cat), bowling.zs and skiball.zs (Mark, Lay), dance.zs (who it takes), gadgetmachine.zs (prices), Score gold.zs and awards.zs (gold, lives), Gadgets drops.zs (service). Nothing was run.

---
### BAR-1: A random hallway on the way to the map uses up every drink he bought
- Severity: HIGH (gold lost)
- Kind: bug
- Where: bar.zs:95-101 (RSQAS_Buzz.DoEffect); ambush.zs:23, 609; handler.zs:105, 663; CVARINFO.txt (`rsqas_ambush = 5`)
- What happens: he buys drinks, walks into a hall, and Go() sends him to RSQAMB instead (one time in 5, from stage 2 on, once a route). The drinks run in the hallway fight. When he goes on to the map he chose, all of them are set to 0. Red (100 gold) is worst: its berserk is given in the hallway and stripped on leaving it.
- Proof: `if (at != level.MapName) { if (onMap) for (...) left[i] = 0; at = level.MapName; onMap = !RSQAS_Handler.IsRoom(at); ...`. IsRoom is `m.Left(5) ~== "RSQAR"`; "RSQAMB" gives "RSQAM", so the hallway is a map, and the map after it is "another map". Powers are destroyed at every map end that is not inside one hub: player.zs PlayerFinishLevel, `if (item is 'Powerup') ... item.Destroy()`.
- Fix: do not count the hallway: `onMap = !RSQAS_Handler.IsRoom(at) && !(at ~== RSQAS_Ambush.MAP);`. The drinks then wait for the chosen map. (Whether they should ALSO work in the hallway is the owner's call; that needs the clearing line to skip the hallway, and Red given again.) S
- Sure: PROVEN

### BAR-2: Reaching for the drink that is on the house can lay a 25 or 50 gold bet
- Severity: MEDIUM
- Kind: bug
- Where: arena.zs:1451-1461; bar.zs:402 (the gift's place) and 1143
- What happens: VR, stool 4 of 6 (x 633, one of the two that are always free), bets open. The bartender slides the free glass to (633, 170), straight behind the blue coaster (632, 162). A hand within 5.0 of a coaster lays a bet by touch alone; no grip is asked and a glass in the hand is not looked at. Hand in over the coaster: 25. Hand and glass back out: a second fresh touch, 50. About 5 seconds later the bell takes it.
- Proof: `bool on = d < (h.vr ? 5.0 : 4.0), fresh = on && !was[...]; ... if (h.vr ? fresh : ...) Bet(p);`. Worked out: a straight reach that starts 24 in front of the glass at z 36 passes 2.9 from the coaster, from z 40 4.1, from z 44 5.2; at the glass itself the hand is 8.4 away, so `was` has been let go again. Setting down or carrying any glass over a coaster does the same.
- Fix: ask the bar first: no bet for a hand with a glass (`grab[i] >= 0`), and none for a hand that is moving fast (`h.going[i].Length() > 1`) or is above z 36. Or slide the gift to y -20 for that stool. S
- Sure: LIKELY (the geometry and code are proven; how he really reaches needs a headset: stand at that stool, take the free drink, watch the coaster)

### BAR-3: A bet goes void without a word if he spends the gold before the bell, and its coins stay on the counter
- Severity: MEDIUM
- Kind: bug
- Where: arena.zs:1111-1126 (Close), 1038-1047 (Stakes); bar.zs:585, 673, 1362
- What happens: 120 gold, 100 on red, then a 25 gold drink. At the bell he has 95: the spend is refused, the stake is dropped. The two piles are still there all fight long, his monster wins, nothing is paid.
- Proof: a stake is not taken when laid; the bar's price and the register look at the whole bank (`Gold(mo)`), only the board shows the bank less the stakes. In Close: `if (...GetInt("gold.spend", ..., laid, ...) < 0) laid = stake[0] = stake[1] = 0;` then `if (laid > 0) { sweep = 45; ...}` is skipped, `phase = WALK`, and Stakes() only touches the piles `if (phase == BETS)`. They go when the next bets open.
- Fix: in Purse() (runs every 12 tics) while phase is BETS: if stake[0]+stake[1] is more than Gold(), clear both, Stakes(), Pays(). Or call Stakes() before `phase = WALK` in Close. S
- Sure: PROVEN

### BAR-4: A glass set down beside another on a booth's table jumps into the air by the pool table
- Severity: MEDIUM
- Kind: bug
- Where: bar.zs:665 (Stand), called from 658
- What happens: he puts a glass on a booth's table within 4 units of one that stands there (a guest's, or his own). It vanishes and stands in the air at z 25 across the aisle, by or over the pool table, until the bartender comes for it 20 seconds later.
- Proof: the step aside is written for the counter only: `{ at.x = gpos[j].x < -3 ? -0.5 : -8; break; }`. Booth tables are at bar x about -122. Worked out: his glass at room (830, 48) is bar (-122, -210); the guest's at (833, 46) is bar (-124, -213), 3.6 away; at.x becomes -0.5, which is room (830, 169.5). For the middle booth it is (910, 169.5), on the pool table (880 +- 40, 152 +- 24).
- Fix: only on the counter: `if (Far(at)) at.y += 4.5 (or -4.5); else at.x = ...`. S
- Sure: PROVEN

### BAR-5: The green drink buzzes both controllers every two seconds for up to two minutes
- Severity: MEDIUM
- Kind: bug
- Where: bar.zs:103
- What happens: Green, health under 100: each `Owner.GiveBody(1, 100)` is a full healing jolt in both hands, 100 ms at about 41 percent strength, up to 60 times.
- Proof: p_mobj.cpp:939-947, P_GiveBody for the console player: `float level = 0.4 + (0.6 * (num / 100.0)); vrmode->Vibrate(100, 0, level); vrmode->Vibrate(100, 1, level); VR_HapticEvent("healstation", ...)`. The amount hardly matters: 0.4 is the floor.
- Fix: set it by hand: `if (Owner.health < 100) { Owner.health++; if (Owner.player) Owner.player.health = Owner.health; }`. S
- Sure: PROVEN in the code; nothing shows if haptics are off (`vr_enable_haptics`)

### BAR-6: White and Common take the gold when they can give nothing, and so does a second glass of the same drink
- Severity: MEDIUM
- Kind: bug
- Where: bar.zs:80-91 (Drink), 670-679 (Swallow)
- What happens: at 150 or more health with 150 or more armor, White takes 150 gold for nothing; Common takes 10 at 110 health. A second glass of a timed drink in the same visit only sets the same number again. With Pistol Start on (off by default) White, Common and Gray's armor are taken away at the hall, paid for. The register does this right: "nothing is taken for what he has no room for".
- Proof: Swallow spends first (`n > 0 && !Spend(mo, n)`), Drink returns nothing. P_GiveBody returns false at the cap; BasicArmorPickup.Use returns false at `armor.Amount >= SaveAmount + armor.BonusCount`. `b.left[t] = Lasts(t)` is not added to. RESETHEALTH / RESETINVENTORY: handler.zs:662, player.zs PlayerFinishLevel.
- Fix: a `static bool Use1(mo, t)` that says whether it would do anything; Swallow refuses (as with too little gold: `*usefail`, glass stays full) before Spend. S
- Sure: PROVEN

### BAR-7: The drunk who lies on the floor is suddenly standing when the player drinks, the fight gets a cheer, or a hand hits him
- Severity: LOW
- Kind: bug
- Where: bar.zs:787-804, 680 (Swallow), 932-940 (Shout), 945-958 (Over), 838 (Struck)
- What happens: the drunk lies there for 8 seconds (`sotPh` 1). The player drinks, or a fight goes on: he is told Act(2 or 3), and when that ends Step() gives him Act(0). He stands behind his stool, then at 8 seconds plays "gets up".
- Proof: none of those four asks for sotPh. Step: `if (mood <= 0) { ... if (doing != w || pup.ended) Act(w, 0); }`.
- Fix: in BarFolk.Act(): `if (doing == 4 && what != 5 && mood > 0) return;`. S
- Sure: PROVEN

### BAR-8: One press can put a peanut and a coaster in the same hand
- Severity: LOW
- Kind: bug
- Where: clutter.zs:308-315 (Busy); pets.zs NutToy (steps earlier in the same tic)
- What happens: the nut bowl is at (733, 167), a coaster at (727, 164). With White's glass off that coaster, or a nut lying near a loose coaster, both are in reach of one palm (nuts 4.8, coasters 3.6). The nut toy takes a nut, then the clutter toy takes the coaster with the same press. Both ride in the hand.
- Proof: Busy asks the bar, the ashtrays, bowling, ski ball and pool, not RSQAS_NutToy.inHand. The nut toy's own Busy does ask the toys before it.
- Fix: keep a RSQAS_NutToy in Lay() as the other five are, and `if (nuts1 && nuts1.inHand[i] >= 0) return true;`. S
- Sure: PROVEN

### BAR-9: The purple drink also makes his own explosions hurt him more
- Severity: LOW
- Kind: bug
- Where: bar.zs:137
- What happens: one time in six, his own rocket's splash on himself does half as much again.
- Proof: for self damage source is the owner, so the active side is asked first, with him as the target: p_interaction.cpp:1225 `source->GetModifiedDamage(mod, damage, false, inflictor, target, flags)`. The branch asks only `left[3]`; the last argument but one (here called `source`) is the one being hit.
- Fix: `else if (left[3] && source != Owner && ...)`. S
- Sure: PROVEN

### BAR-10: The register asks two to eight times what the vending machine in the next room asks for the same gadget, and one gadget is not in its price list
- Severity: LOW (prices are the owner's to say; the missing line is a bug)
- Kind: bug
- Where: bar.zs:1232-1239; gadgetmachine.zs:35-36
- What happens: Mine 100 against 20, Decoy 150/25, Shield 200/30, HeadMissile, HeadFlame, HeadShock 200/30, SentryGun 250/60, Teleporter 300/75, Swarmers 350/75, Emergency 400/150, Beacon 400/200. RSQGA_HeadGun is in the Gadgets list the register draws from but not in WHAT[], so it falls to `return 250` (the machine: 30).
- Fix: one price table for both. S
- Sure: PROVEN

### BAR-11: Small things that look wrong
- Severity: LOW
- Kind: bug
- Where and what:
  - bar.zs:189, 496-505: last night's ring winner is made ODD_BRAG in Person(), but `palOdd` keeps FEED or CAR, so his little friend stands there and is never fed, or a toy car is parked on the counter all evening. Fix: after Person(), `palOdd[r] = pal[r].habit`.
  - order.zs:207: a guest who leaves a machine fades out, but his hat, towel or bandage (`wear`) does not; it hangs in the air until he is wiped. Fix: the same A_SetRenderStyle on f.wear.
  - smoke.zs:140-149: a cigarette let go over the counter or a table falls through it to the floor (only the sector's floor is asked). Fix: on the counter use RSQAS_BarToy.TOP as pets.zs:551 does.
  - bar.zs:20: "change BARX, BARY, BARTURN and nothing else" is not true: arena.zs:689 (coasters, his side), smoke.zs:18-20, clutter.zs:75-86, 211 and 255, order.zs:49 hold the bar's place as plain numbers.
- Sure: PROVEN (S each)

---
## Optimizations
### BAR-12: About 20 things that do not move are put in their places again every tic, wherever he is
- Severity: LOW
- Kind: optimization
- Where: bar.zs:705 (13 to 19 glasses), 1221-1222 (shaker, strainer), 1161 (the rag, also while it is hidden); called from Step whatever the distance
- What happens: with all seated, about 27 SetOrigin a tic (945 a second) from this toy; about 21 of them change nothing. It goes on while he is in the break room.
- Proof: AActor::SetOrigin (p_maputl.cpp:563) unlinks, links again (P_CreateSecNodeList, since these props are not NOSECTOR) and runs P_FindFloorCeiling: two walks over the map's lines each.
- Fix: a glass that stands is only put when `much > 0`, when its alpha alone changes do not, and once after gst or gpos changed (keep the last place put). Shaker and strainer only while `at1` or just after. No SetOrigin on a hidden rag. S. Saves about 735 SetOrigin a second, three quarters of the bar's.
- Sure: PROVEN (the count); the milliseconds NEED A RUN (`stat think` does not cover WorldTick: use the frame time)

### BAR-13: The counter alone is 41,950 triangles; the bar with its stools, booths, register and glasses is 134,600 for each eye
- Severity: LOW
- Kind: optimization
- Where: MODELDEF.bar, models/rsqas
- Counted from the md3 files: bar 41,950; six stools 35,808 (5,968 each, two surfaces, so 12 draws); three booths 20,076; register 6,624; thirteen glasses 30,124 (1,252 to 3,040 each for a thing 7 units high, all see-through, so sorted one by one). Also: ashtray 820 and cigarette 722 for things 4 and 3 units long, 24 shoes 13,600 in 24 draws, two tipped popcorn buckets 2,914 each.
- Fix: decimate: bar to about 12,000, stool 1,500 in one surface, glass 600 to 800, cigarette 60. M (his Blender forge). Saves about 78,000 of 134,600 triangles an eye when the bar is in view, and 6 draws an eye.
- Sure: PROVEN (counts); whether the Quest build needs it NEEDS A RUN

### BAR-14: Four pieces of the bar hold about 112 MB of texture memory
- Severity: LOW
- Kind: optimization
- Where: GLDEFS.neon; bar.jpg, booth.jpg, stool.jpg, register.jpg (2048 x 2048), each with a 1024 glow and a 512 spill
- Proof: the engine uploads RGBA8, never compressed (16_RENDERING_WORLD 5.5): 21.3 + 5.3 + 1.3 = 28 MB each with mipmaps. (arc_off.jpg in the lounge is a second 2048 skin, 21 MB more, only for a lamp that is off.)
- Fix: 1024 skins and 512 glows for booth, stool, register: from 84 to 21 MB, saves 63 MB. S in the forge.
- Sure: PROVEN (sizes)

### BAR-15: The clutter's empty Tick is not "no work"
- Severity: LOW
- Kind: optimization
- Where: clutter.zs:14-15, 53
- What happens: about 106 actors each still cost a script call a tic (DThinker::CallTick finds the override and calls it), and the all-actor walks in p_tick.cpp:151-162. The comment says it does no work at all.
- Fix: for what NEVER moves (19 rings, 7 chalk marks, two tipped buckets, the full one, rack, hooks: 31 things) `ChangeStatNum(Thinker.STAT_INFO)` in PostBeginPlay: lists under 32 are neither ticked nor walked (dthinker.cpp:147). NOT for coasters, shoes, frames, coats or the cube: that same walk clears their interpolation, and without it they would smear. S. Saves 31 script calls a tic.
- Sure: PROVEN by reading

### BAR-16: Every change of picture on a guest builds strings and looks a texture up by name
- Severity: LOW
- Kind: optimization
- Where: bar.zs:221-231, 329 (Painted; also stats.zs RSQAS_Look.Of)
- What happens: for each new frame or each new side he is seen from: GetName, Replace with a Format, a second Format, CheckForTexture. Up to 6 guests here and 13 in the lounge use it, more often when the player walks round them.
- Fix: keep the last few pairs in the guest (`Array<int> bare, painted`; 5 to 20 of them) and look there first. S
- Sure: PROVEN; small

### BAR-17: Seven actors that are never seen
- Severity: LOW
- Kind: optimization
- Where: smoke.zs:59-62
- What happens: Pic() makes a coal, its picture and size are copied onto a second one, and the first is hidden and kept for the visit.
- Fix: take the TextureID from TexMan and spawn RSQAS_SmokeCoal once. S. Saves 7 actors.
- Sure: PROVEN

---
## Checked and fine
**Drinks.** All thirteen prices and times match the table. Time runs only on the map after the room and is cleared when that map ends (except BAR-1). It is a plain item with InterHubAmount 1, so the map-end stripping of powers leaves it (player.zs). A continue, or a fall on the hidden path, goes back to the room, which clears what is left. A save on the map keeps `at`, so a load goes on where it was; `zap` is a normal pointer and is null when its monster is gone. Pistol Start: the item is UNDROPPABLE and UNCLEARABLE, so timed drinks last through ClearInventory. Two at once: Blue with FireBlu gives one shock, Yellow with FireBlu halves fire once, Gray with Black multiply. The shock is dealt in DoEffect, not inside ModifyDamage, so it cannot run round in circles. newdamage left alone means "the same": GetModifiedDamage passes `damage` as the out value. Abyss's 0 is handled (`damage == 0 && olddam > 0` returns 0). Cyan's `tics++` every second tic is exactly half speed and leaves nothing behind. DMG_EXPLOSION is set by the radius attack (p_map.cpp:6597, 6677). Yellow helps only against damage typed 'Fire': the game's own imp fireball has no type, so in plain Doom that is mostly the Archvile.
**Gold.** One drink, one Spend, all or nothing; without Score three drinks and one thing from the register. The bank rides the savegame with `had`, `gifted`, `gone4`, `freeUsed`, so a load neither gives nor takes. The register gives first and then takes, after checking the price. Winnings and stakes come back when he leaves mid-fight or loads (Guard.WorldUnloaded, Wipe, Leave).
**Bartender.** Every job ends. FETCH: somebody took it, NONE and legs home; broken, a new one at his hand; far, out to the booth and back. POUR: pourT always falls (two a tic for the quick one; a full one gets 12 tics; hurried gets 3). The one who drops them smashes and the glass falls due again. SERVE stands it on its table. GIFT happens once. "After you" waits at most 120 tics, then he goes. The change of shift waits for no job, no legs, no fight, no money, and cannot stall the pouring for good.
**Glasses.** Never doubled: Blow() destroys the old one; a grabbed glass is GG_HELD and neither the other hand, a guest nor the bartender can take it. Never lost: broken ones fall due, the gift excepted on purpose. A hand that loses tracking puts it home. A glass in the hand, in the air or in his hand when a game is saved comes back standing (Lay). Falling always ends: gravity, floor, window or wall. SLOTS 19 = 13 + 1 + 5 everywhere, clutter's arrays use the bar's own constant; NPAL 5 = drunk + 2 + 2, and cast.zs ROOM[] holds BAR and BOOTH to 2; `REGS + n` with n = NPAL is behind `n < NPAL`.
**One hand, two toys.** A press is one tic (grip and not wasGrip), so a hand that holds anything cannot take a second thing later; within one tic the order bar, ashtrays, nuts, clutter with their Busy() holds, except BAR-8.
**order.zs.** It draws once a visit, before he can touch anything, and never again. The table game is not broken with two at it; bowling's Mark() refuses the lane the two are on and the next is tried; ski ball has nobody of its own. After a load the same choice is told again to each machine. A guest who cannot stand there frees the machine. Dark1 every 16 tics is cheap.
**Clutter.** Flights end after 12 seconds at the latest; what lands out of reach goes home after 5. Popcorn is capped at 24 to 26 pieces and 24 portions. Gone() takes a handful out of both lists while nothing walks them.
**Chatter.** Six mouths, CHAN_BODY, one sound each; a guest wiped in between is safe (his body is not read). The dice range stays the right way round (crowd is at most 10).
**Save and load.** All props are NOSAVEGAME and come back null, also inside arrays; everything that walks `all`, `sign`, `wet`, `tagBits` checks for null; RSQAS_Loaded lays each toy again. RSQAS_ToyHands' service list is transient and asked again. ToyHands.on[32]: the largest id used is 12.
**Units, hands, headset.** The mouth's height uses the same sum as the engine's hand height ((head + vr_height_adjust) x units / pixelstretch, gl_openvr.cpp 1288 and 791). HmdPosition is filled on both VR paths (hw_vrmodes.cpp:445). Left hand: i is main or off hand, never left or right. No headset: glass, cigarette, coaster, picture all have their own way.
**Net games.** RSQAS_Toys.WorldTick returns when `multiplayer`; consoleplayer and cvar reads in these files are behind that. Buzz uses its own play-side dice.
