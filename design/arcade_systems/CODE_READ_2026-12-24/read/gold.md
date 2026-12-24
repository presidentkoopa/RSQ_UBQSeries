# GOLD: the gun kiosk, the gadget machine, the knife switch, and every place where Arcade Systems talks to another pack

**Summary**
1. No script abort was found in the three machines or in the calls between the packs. Every request name, argument order and "missing" answer was matched against the other side; no name prefix collision exists today.
2. Two HIGH findings. RSQ Distance Grab takes the display goods for free (and can destroy the real tool afterwards). An unfinished route left on the card takes over an ordinary game on the same map (Respec refused, gifts withheld, exits to the break room).
3. The gadget machine pays back through Score's `gold.add`, which multiplies by Rank: buying what does not fit earns up to +1000 gold a visit at Rank 100 (+500 at Rank 50).
4. The kiosk keeps the old gun's lines and price for up to 10 tics after the gun in the hand changes, never checks an offer again when it is picked, and sells a base element from under the upgrades that need it.
5. The big cost is the gadget machine: about 111,000 triangles an eye, and seven 2048x2048 skins (about 149 MB as RGBA with mipmaps) for things drawn 7.5 units wide. Lookups are small: about 3 a tic, 14 in the worst tic.

Count: CRASH 0, HIGH 2, MEDIUM 4, LOW 8, optimization 4.

**Read in full:** ArcadeSystems gunkiosk.zs, gadgetmachine.zs, tierswitch.zs, run.zs, stone.zs, dark.zs. GunBonsaiOffhandVR rsq/zscript/reroll.zs, service.zs, ca.ancilla.bonsai WeaponInfo, UpgradeBag, Registry, BaseUpgrade, ElementalUpgrade, UpgradeGiver, WeaponUpgradeGiver, PerPlayerStatsProxy. Miniboss service.zs. Gadgets drops.zs. Score awards.zs, gold.zs, lookup.zs, lifecrate.zs.
**Read in the parts that touch these** (not every line): toys.zs, claw.zs, bar.zs, arena.zs, pool.zs, ambush.zs, handler.zs, handboard.zs, memcard.zs, bestiary.zs, stats.zs, poster page code; growth.zs, core.zs, PerPlayerStats, EventHandler; rank.zs, tierup.zs, kiosk.zs; Gadgets hand.zs, weapon.zs, companion.zs; Monsters RS_ScoreReadout.zs; VisualRewards service.zs, beams.zs; Avatar handler.zs (the foot); DistanceGrab policy, near, cone, flight; Glow In The Dark service and deep.zs; engine service.zs, inventory.zs, weapons.zs, inventory_util.zs, g_level.cpp, events.cpp, serializer.cpp, d_netinfo.cpp.
The shipped packs in pk3/ hold the same gunkiosk, gadgetmachine, tierswitch, toys, reroll, service (Gun Bonsai, Miniboss), drops, hand, gold, rank, policy and near files as the source (compared file by file).
Nothing was run. RSLD_KioskService (BD22 VR Reloaded) is not in this repo, so its side could not be read.

---

### GOLD-1: With RSQ Distance Grab loaded, a squeeze of the grip near the shelves takes a gadget for nothing, and the guns on show give free ammo
- Severity: HIGH
- Kind: bug (exploit, and it can cost him a tool he owns)
- Where: ArcadeSystems/zscript/rsqas/gadgetmachine.zs:86-95 (Stock), gunkiosk.zs:84-86 (Show), toys.zs:477-478 (the bench's gun); DistanceGrab/zscript/rsqdg/policy.zs:274 and Decide, near.zs FindNearDist and NetworkProcess
- What happens:
  1. The things on show are real `Weapon` actors with only `bSpecial` cleared. That stops walking over them, not a grab.
  2. He stands at the machine and closes the off hand's grip (key 443; the main hand's grip is not told to scripts by default). Distance Grab's walk-up grab finds the nearest `Weapon` within 0.30 m = 10.2 units of its cylinder. The cylinder's radius is 20 (the engine's default), so the palm may be about 30 units away: the glass (11 units in front of the goods) does not matter.
  3. The first one of a kind: the item itself goes into his pockets, free. `item[i]` and `all` still point at it. If he then buys from that slot, `v.mo` is his own tool and `Hand()` destroys it (gadgetmachine.zs:143). If he saves in the room and loads, `Wipe()` destroys it as well (toys.zs:286).
  4. One he already has: it counts as ammo, the shelf actor is destroyed, and the slot stays empty for the visit (`back[i]` is 0, so nothing restocks).
  5. A bought one swept up from the hatch the same way is put back by gadgetmachine.zs:219 ("something swept it away: it is paid for"), so he gets it again and again until his pockets are full.
  6. The bench's gun is spawned again within 20 tics after it is gone (toys.zs:525), so gripping it repeatedly is endless ammo for that gun. (Its own `Want` covers only 11 units; the grab reaches about 30.)
- Proof:
  - `Rule('Weapon', true, 'Weapons', "a weapon", 2.0);` and Decide's own note: "OWNERSHIP, not SPECIAL, decides whether an Inventory is on the floor". Decide refuses NOINTERACTION, MISSILE, INVISIBLE, TNT1; none applies.
  - near.zs: `double hz = max(0.0, dxy.Length() - a.Radius);` ... `took = fl.TakeInto(h, inv, pmo, p, true)`, which calls `inv.CallTryPickup(pmo)`.
  - Engine: Inventory `GoAway()` answers false in single player, so `CreateCopy` returns self (wadsrc/static/zscript/actors/inventory/inventory.zs:422, 1061); a second one goes through `Weapon.HandlePickup` and `PickupForAmmo` (weapons.zs).
  - Arcade Systems never sends "grab.deny" (no such word in its scripts). RSQ Tactical Rig already meets this for its mirror guns: mirror.zs:300 sets `bNOINTERACTION = true`.
- Fix: in Stock(), Show() and the bench's Take(), set `g.bNoInteraction = true` beside `bSpecial = false`. Every place that moves them uses SetOrigin, so nothing else changes. Effort S.
- Sure: LIKELY (the whole path was read on both sides). A run settles it: Distance Grab loaded, off-hand grip at the shelves.

### GOLD-2: An unfinished route takes over an ordinary game when it reaches the same map
- Severity: HIGH
- Kind: bug
- Where: gunkiosk.zs:17-22 (RSQAS_RouteService.On), handler.zs Enter() (the `if (!inRoom)` part); used by Gadgets/zscript/rsqga/hand.zs:196-204 and GunBonsaiOffhandVR/rsq/zscript/reroll.zs:18-30
- What happens: he quits the game (or goes to the title) in the middle of a route map. The card, a `nosave` cvar in the config, stays at state PLAYING with that map. Later he starts a normal New Game of the same map pack. When it reaches that map (often MAP01: the route's first map is the easiest) the map is treated as the route's: its exits lead to the break room, Respec is refused, the starting gadgets are not given, and a death brings the CONTINUE screen.
- Proof: On(): `return r.valid && r.state == RSQAS_Run.PLAYING && r.Current() ~== level.MapName ? 1 : 0;`. Enter(): `if (run.valid && (run.state == PLAYING || run.state == CLEARED) && run.Current() ~== level.MapName) { ... level.NextMap = j; level.NextSecretMap = j;`. `RSQAS_Run.Clear()` is called only by GAME OVER (continue.zs:537), the smashed board (handboard.zs:182), a password (handler.zs:530), a map that is gone (handler.zs:655) and "rsqas_new" (handler.zs:734). No New Game hook exists in the pack. The handoff says "A mapset played straight must be untouched."
- Fix: a not-saved mark on a static handler: set by Go(), GoHidden(), the ambush's Onward() and by loading a save whose run is on; cleared in NewGame(). Enter() and On() ask it as well as the card. The card itself stays, so the room can still offer the unfinished map. Effort S/M. (The handler is another reader's file; found here through the service.)
- Sure: PROVEN by reading.

### GOLD-3: The gadget machine pays back more than was paid
- Severity: MEDIUM
- Kind: bug (exploit)
- Where: gadgetmachine.zs:147 (PayBack), :127 (Buy), :158-162 (Leaving); Score/zscript/rsscore/gold.zs:46
- What happens: Buy() asks only whether one more fits his pockets now; it does not count what already lies in the hatch. Without a Beacon he can buy six (200 each, 1200 gold) and leave them lying. As he goes one fits and five are paid back through "gold.add", which multiplies by Rank (x1 at Rank 0 to x2 at Rank 100).
  Worked out from the code: five Beacons back are 1000 gold at Rank 0, 1250 at Rank 25, 1500 at Rank 50, 2000 at Rank 100. That is +500 or +1000 gold a visit, in about 40 seconds. The false gold also raises "gold.earned" and "gold.map".
- Proof: `b.GetInt("gold.add", "gadgets", COST[v.slot], 0, mo);` against `double exact = amount * RS_ScoreHandler.RankMult();`. The arena knows of it and gives the surplus back (arena.zs:799-806, "RSQ Score adds Rank's part to all gold that comes in").
- Fix: PayBack as the arena's Give(): read the bank, add, spend what is over. And let Buy() count the same slot's things in `sold` against the room: simplest is to refuse a second one of a tool while one lies there and "room" would not hold both. Effort S.
- Sure: PROVEN.

### GOLD-4: With Pistol Start on, everything bought in the break room is taken away at the door, and the gold with it
- Severity: MEDIUM (the option is off by default)
- Kind: bug
- Where: handler.zs:627-637 (GoHidden), 645-666 (Go); gadgetmachine.zs:149; also what the bar's register, the claw and the bench give him to carry
- What happens: Go() first lets the gadget machine hand over what lies in the hatch, then changes level with `CHANGELEVEL_RESETINVENTORY | CHANGELEVEL_RESETHEALTH`. The engine clears the inventory. The gold stays spent, because Score's tracker is +UNDROPPABLE and is not cleared.
- Proof: `RSQAS_GadgetToy.Leaving();` then `if (ps && ps.GetBool()) fl |= CHANGELEVEL_RESETINVENTORY | CHANGELEVEL_RESETHEALTH;`. Engine: player.zs PlayerFinishLevel calls `me.ClearInventory()`, which spares only bUndroppable and bUnclearable items (inventory_util.zs:316); RSQGA_Tool sets neither. Nothing in the pack but handler.zs reads `rsqas_pistolstart`.
  The kiosk is not hit in the same way: Gun Bonsai's records are on an undroppable item, and the default binding mode (1) keeps one record a gun class.
- Fix: his decision. Either the gadget machine and the register do not sell while Pistol Start is on (No(), or an OUT OF ORDER sign), or Go() clears the guns itself and leaves RSQGA_ things. Effort S.
- Sure: PROVEN.

### GOLD-5: The kiosk can sell from the wrong gun, at the other gun's price, when the gun in his hand changes
- Severity: MEDIUM
- Kind: bug
- Where: gunkiosk.zs:77-82 (Show), 232-233 (Step), 252-263 (the filling line), 181-195 (Choose)
- What happens: Show() sets `held[s]` to the new gun at once, but the lines, their classes and `cost[s]` are written by Tell(), which runs only every 11 tics unless `was[s]` is "?". So for up to 10 tics the board still belongs to the old gun.
  - If the finger's line fills in that time, Choose() takes the OLD line's upgrade off the NEW gun when it has the same one, at the OLD price: a gun whose next sale is 800 goes for 100, or the other way round.
  - The fill (16 tics) goes on through the change, because `n` is only half and row. After Tell() redraws, what is sold is a line of the new gun that he may have pointed at for only a few tics.
- Proof: `if (w != held[s]) Show(s, w); if (was[s] == "?" || level.maptime % 11 == s * 5) Tell(s, mo);`; Show() does not touch `was[s]`; Choose() uses `ClassAt(s, r)`, `cost[s]` and `held[s]` together.
- Fix: in Show() add `was[s] = "?";`, and in Step(), when the gun has changed, `at[0] = at[1] = -1;` so the fill starts again. Effort S (two lines).
- Sure: PROVEN by reading; how often it happens needs a headset.

### GOLD-6: The kiosk sells a base element and leaves the upgrades that need it on the gun, dead
- Severity: MEDIUM
- Kind: bug
- Where: GunBonsaiOffhandVR/rsq/zscript/reroll.zs:63-103 (Take)
- What happens: a gun has Fire (IncendiaryShots) with Burning Terror and Conflagration on it. He sells Fire. The other two stay in the list at their levels but do nothing: they only change a burn that the gun no longer makes. The dead followers still count as an element, so with one other element on the gun the limit of two is full and Gun Bonsai never offers Fire again; with no other element it can still come back by luck.
- Proof: DotModifier: `let dot_item = TFLV_Upgrade_Dot(target.FindInventory(DotType())); if (!dot_item) return;`. BurningTerror's DotType is "TFLV_Upgrade_FireDot". ElementalUpgrade.IsSuitableForWeapon needs `GetElementCount(info.upgrades) < 2`, and CountElementLevels counts the followers. Take() tests only whether the NEW upgrades fit, never whether what is left still stands.
- Fix: in Take(), refuse (return 0) when another upgrade in the bag needs this one: for the four base elements, any other ElementalUpgrade of the same Element() in the bag; the same for an intermediate under its mastery. The kiosk already answers a 0 with the "no" sound and takes no gold. Effort S/M.
- Sure: PROVEN.

### GOLD-7: An offer that waited can put a third element, or one too many levels, on a gun
- Severity: LOW
- Kind: bug
- Where: reroll.zs:105-121 (Pick)
- What happens: the three offers wait as long as he likes, over maps and saves, and the gun goes on leveling. He sells one, leaves with "Poison, Acid, Shock" waiting, takes Poison and later another element by level-ups, comes back and picks Acid: three elements, which Gun Bonsai never allows. In the same way RapidFire (cap 10) or HomingShots (cap 12) can pass its cap.
- Proof: Pick() checks only that the class is in `rsqOffer`; `Fits()` is called in Take() alone.
- Fix: in Pick(), ask `Fits(info, <the registry's upgrade>, lv)` again; if it no longer fits, answer 0. To keep what he paid for, draw a new three when none of the three fits any more. Effort S/M.
- Sure: PROVEN.

### GOLD-8: LUCKY CLAW may give nothing for a legendary prize
- Severity: LOW until it is settled (MEDIUM if true)
- Kind: bug
- Where: claw.zs:104, 116-121 (Fill), 287 (Give); compare Miniboss/zscript/rsqmb/kiosk.zs Owned(), GunMissing() and :1805
- What happens: the claw asks "roll.kiosk" for legendaries and hands the won one over with "give", without looking at the answer; it plays the win sound either way. The Boss kiosk's own notes say that "give" only puts the legendary on a gun he carries, and it filters its offers by "yours" and refuses a sale when the gun is missing. The claw does neither, so a prize for a gun he does not have may be 300 gold for a sound.
- Proof: `if (l) l.GetInt("give", k.Mid(7), 0, 0, mo); Say("rsqas/claw_win", mo); return;` and Miniboss kiosk.zs: "NO WEAPON IS EVER GIVEN (owner 08:47): a purchase only puts the legendary on a gun he carries (BD22 VR "give")". An older reading of BD22 (design/bd22_read/PART_4.md B4.4) says "give" drops a pickup, which would be fine.
- Fix: drop offers whose "yours" answers 0 for owning the gun when "guns.v" is 1 or more; and if "give" answers 0, pay 300 back (the exact way, GOLD-3). Effort S.
- Sure: NEEDS A RUN with BD22 VR Reloaded, or a look at its kiosk.zs: win a legendary for a gun not carried.

### GOLD-9: Without RSQ Miniboss's Rank, the knife switch changes his Monster Tier for good
- Severity: LOW
- Kind: bug
- Where: tierswitch.zs:28-33, 85
- What happens: with RSQ Monsters alone, or with Rank switched off, the switch writes `rsq_mon_worldtier`, a `server` cvar that is kept in the config. Two throws up in each of four rooms and every later game of any map set starts eight colors harder. With Rank on, Miniboss puts it back at a new game.
- Proof: `c.SetInt(t)`; Monsters/CVARINFO.txt:50 `server int rsq_mon_worldtier = 1;`; the only NewGame() that resets it is Miniboss rank.zs:716, and it begins `if (!RSQMB_Handler.RankOn()) return;`.
- Fix: keep the tier as it stood at the route's start and put it back when the route ends or is thrown away. Or his word that it is meant to stay. Effort S/M.
- Sure: PROVEN.

### GOLD-10: Without Miniboss, two quick throws of the switch can cost 300 gold for one color
- Severity: LOW
- Kind: bug
- Where: tierswitch.zs:85
- What happens: the new value is worked out from the cvar, but a write to a server cvar lands some tics later (Miniboss's rig note: 12 tics once). A second throw before that reads the old value: he pays 150 again and the tier goes to where it was already going.
- Proof: `t = clamp(c.GetInt() + dir, 1, LAMPS); c.SetInt(t);`; engine d_netinfo.cpp:654 sends the change as DEM_SINFCHANGED instead of setting it; Miniboss rank.zs RANK_PEND_MAX exists for this. With Miniboss, RankStep handles it.
- Fix: `t = clamp(lit + dir, 1, LAMPS)`; `lit` is already what was last done here. Effort S.
- Sure: LIKELY (the hand has to go up, back and up again inside the delay).

### GOLD-11: If the chosen map is no longer loaded, the room gives its leaving presents and he stays in it
- Severity: LOW
- Kind: bug
- Where: handler.zs:643-659 (Go), stone.zs:57-70, gadgetmachine.zs:149-165
- What happens: Go() calls both Leaving() before it checks `LevelInfo.MapExists(m)`. When the map is gone the route is dropped and a new one is built in the same room. The lives of the boxes on the floor were already given, and the boxes still lie there to be picked up again. A gadget held in the hand was taken out of `sold` without clearing `holds[]`, so that hand is dead at the machine for the rest of the visit.
- Fix: move the two Leaving() calls below the MapExists test. Also clear `holds[v.by]` at gadgetmachine.zs:219 and in Leaving(). Effort S.
- Sure: PROVEN; rare.

### GOLD-12: Punching the route board to pieces puts the kiosk's price back to 100
- Severity: LOW
- Kind: bug (small exploit)
- Where: gunkiosk.zs:47 (Route() is the route's seed), reroll.zs:100, handboard.zs:182-186
- What happens: the count of sales is kept by route seed. Smashing the board draws a new seed, so every gun is at 100 again. It costs him the route, so it only pays at stage 1: sell, pick, smash, sell again at 100. The other way round, with a fixed Seed in the options a new route has the same number, so the doubled price of the last route goes on if the gun's record is still there.
- Fix: none needed if he sees the lost route as the price. Otherwise count by "maps won on this route" as well, or keep the count when the board is smashed at row 0. Effort S.
- Sure: PROVEN.

### GOLD-13: The route service can answer "no" on a route map that is started again, and differs between machines in a net game
- Severity: LOW
- Kind: bug
- Where: gunkiosk.zs:12-22; the comment "It reads the card itself, so it is right before any handler has woken up on the map"
- What happens: leaving a route map writes CLEARED on the card. If the same map is then loaded again without the room (a `restart` or `map` command), PlayerEntered comes before WorldLoaded, so Gadgets' Equip() asks while the card still says CLEARED, gets 0, and gives three of each tool. In a net game each machine reads its own `nosave` card in play code, so the gift would differ: a desync. (The series' notes say QuestZDoom 17.3 has no netplay, and the room's toys are off in a net game.)
- Proof: engine g_level.cpp:1507 (PlayerEntered) and :1525-1527 (WorldLoaded); handler.zs WorldUnloaded `run.state = RSQAS_Run.CLEARED;`; Gadgets hand.zs PlayerEntered calls Equip(n).
- Fix: On() accepts CLEARED as well when the map name matches (Enter() already does), and answers 0 when `multiplayer`. Effort S. Do it together with GOLD-2.
- Sure: PROVEN by reading; the normal death and CONTINUE do not come through here.

### GOLD-14: In Russian the kiosk's upgrade names are blank; in Portuguese letters are missing
- Severity: LOW
- Kind: bug
- Where: page Text() in ArcadeSystems (letters are looked up byte by byte as RQCW<code>.png), called from gunkiosk.zs:127, 176
- What happens: Gun Bonsai answers names in the game's language. Only codes 33 to 95 have a picture, so a Russian name draws nothing and he sees only levels; "Caça-Aço" loses its accented letters. The width is also worked out from bytes, so what is left is drawn smaller.
- Proof: LANGUAGE.ru-upgrades: `TFLV_Upgrade_AggressiveDefence_Name = "Агрессивная оборона"`; 53 pictures RQCW033 to RQCW095.
- Fix: when a name holds a byte over 127, show the class's own short name instead ("TFLV_Upgrade_" cut off). Effort S.
- Sure: PROVEN.

---

## Optimization

### GOLD-15: The gadget machine is about 111,000 triangles and 149 MB of skins
- Severity: MEDIUM
- Kind: optimization
- Where: gadgetmachine.zs:55-69, 86-95; Gadgets/models/rsqga; ArcadeSystems/models/rsqas/gadget*.md3
- Numbers (counted from the MD3 files), each eye:
  | part | triangles |
  |---|---|
  | cabinet, glass, sign | 12,538 |
  | 12 coils x 566 | 6,792 |
  | 12 buttons x 240 | 2,880 |
  | 12 tools (4,118 to 11,878 each) | 88,876 |
  | **all** | **111,086** |

  The tools are drawn at 0.24 to 0.5 of their floor size, at most 7.5 units wide. Seven of their skins are 2048x2048 (case, disc, shield, sentry, sentry_flame, sentry_missile, sentry_shock): 21.3 MB each as RGBA with mipmaps, about 149 MB together, needed as soon as the shelves are seen, even if he carries none. The kiosk is 8,812 triangles, the switch 11,240 with its throw, lamps and halo. The three machines' own pictures are about 40 MB.
- Fix: a small shelf model and a 256x256 skin for each tool (an RSQAS_Ware actor with its own MODELDEF, about 600 triangles), used on the shelf, in the fall and in the hatch. It also ends GOLD-1 for the machine, since the ware is then no Weapon. As a first step, hide the wares, coils and buttons when he is more than about 400 units away. Effort M.
- Saves: about 80,000 triangles an eye while the machine is in view, and up to about 145 MB of texture memory for a player who carries none of the tools. Most of all on Quest.
- Sure: the counts are PROVEN; the frame time NEEDS A RUN.

### GOLD-16: Every letter on the kiosk is an actor and a draw call of its own, however far he is
- Severity: LOW
- Kind: optimization
- Where: gunkiosk.zs:106-171, page Text()
- Numbers: Gun Bonsai's English names have 11.8 letters on average (20 at most, 50 names). Seven lines with levels and bars are about 96 actors a half, with the gun's name and the price about 110; two full halves about 220. Each is one draw call an eye (survey 25: nothing in the scene is batched). Any change (page, gun, gold passing the price) destroys and spawns the whole half with a String.Format and a texture lookup for each letter.
- Fix: do not build the list, and take it away, while he is more than about 250 units off (he cannot read letters 1.6 units high from there); keep the name. The later, larger step is one canvas texture a half. Effort S for the first.
- Saves: up to about 200 draw calls an eye for most of the time he is in the room.
- Sure: PROVEN by counting; frame time NEEDS A RUN.

### GOLD-17: Arcade Systems looks services up the slow way; the other packs keep theirs
- Severity: LOW
- Kind: optimization
- Where: stone.zs:211 (every tic), gadgetmachine.zs:51 and 100 (every 9 tics, up to 13 lookups at once), gunkiosk.zs:109 (4 every 11 tics), tierswitch.zs:27 and 66 (2 every 9), claw.zs:135 (1 every 9)
- Numbers: about 3.1 `ServiceIterator.Find` a tic in the room, wherever he stands, and 14 in the tic where maptime % 9 is 4. Each makes an iterator and lower-cases the name of every service (about 110 with the full set). Score/zscript/rsscore/lookup.zs measured about 0.01 ms each on the Windows rig: 0.03 ms a tic on average, 0.14 ms in the worst tic. The Quest was not measured.
- Fix: the series' own template (tools/lookup/gen_lookup.sh, one copy a pack; Score, Miniboss, Gadgets and others have it) and `RSQAS_Lookup.Find` in place of `ServiceIterator.Find`. And ask Fits() only when he is near the machine. Effort S.
- Sure: PROVEN (counts); the time is the series' own measurement.

### GOLD-18: The machines move and test everything every tic while he is at the other end of the room
- Severity: LOW
- Kind: optimization
- Where: gadgetmachine.zs:200-215, gunkiosk.zs:228-235 and 49-54
- Numbers: 12 `SetOrigin` a tic for buttons that do not move, 12 angle writes for goods that do not turn, and 2 `SetOrigin` with 2 `CVar.GetCVar("vr_control_scheme")` for the turning guns. The 12 goods are full Weapon actors in the block map.
- Fix: move a button only while `keyIn[i]` is over 0 or has just ended; leave goods alone unless `rattle` or `back` says so; turn the guns only when he is within about 400 units; read the control scheme once a Tell(). Effort S.
- Saves: about 26 script and engine calls a tic; small on PC.
- Sure: PROVEN.

---

## Checked and fine
- **Name lookups.** Find() matches a part of the class name, any case (engine service.zs:129-160). Every Service class in the repo was listed: none contains RSQGB_Service, RS_ScoreService, RSQMB_Service, RSQGA_Service, RSQVR_Service, RSQGD_Service, RSQMN_RosterService or RSQAS_RouteService but the one that is meant. (SSQ_ScoreService does not contain "rs_scoreservice".) Two services answering is only possible for RSQ_HandHold and ForgeBenchService, and both callers walk all of them.
- **Scopes.** All calls from the toys are play code to play GetInt / GetString. RouteService answers the same in play, ui and data.
- **Packs absent.** Of() gives null and every use tests it. Without Score: the kiosk shows and sells nothing, the machine gives three a visit (paidIn is saved and not reset by Lay), the switch is free. Without Gadgets: empty shelves. Without Gun Bonsai: the guns alone. Without Monsters and Miniboss: no switch.
- **Old versions.** Old Gun Bonsai: "reroll.offer" answers "", "reroll.take" 0 or -1, so no gold is taken. Old Miniboss: "rank.tier" answers -1, Ranker() is null and the World Tier is moved instead, which its Rank then follows. Old Gadgets: "room" answers 0, everything is red and refused. Old Score without gold: -1 reads as 0, all red.
- **"room" against "give".** Compared for every tool: "room" never says yes where Give() would refuse.
- **Gold taken with nothing given.** The machine spends before the coil turns, and what he does not take is given or paid back as he leaves (not while Pistol Start is on: GOLD-4). The kiosk takes the upgrade off first, then spends; the bank was read in the same call, so the spend cannot fail. The switch spends only after "rank.step" answers 1 or more. The register spends only after HandOver() is true.
- **Two machines, one bank.** Everything runs one after another in one WorldTick, and each sale reads the live bank.
- **Both hands on one gun's lines, or the one axe held in both hands (one record).** The second "reroll.take" is refused, because `rsqOffer` is set. A second pick answers 0.
- **Price doubling.** 100 << min(sold, 14) cannot overflow. The count is on Gun Bonsai's record, which is on an undroppable item and in saves. A gun dropped or destroyed between offer and pick keeps its offer in the default binding mode (one record a class).
- **Illegal offers at the moment of sale.** Fits() was followed for the elements, their followers, ElementalSynthesis, RapidFire and HomingShots: right for several levels, and it puts the bag back as it was. The sold upgrade itself is never offered back.
- **Refusing Respec.** Both Respecs go through Refused(); it needs rsq_gb_route_respec on and the service's 1. Right in the room, on the ambush map (its name begins RSQA), and on hidden path maps (Current() follows them). The one wrong case is GOLD-2.
- **Give Respec back a sold upgrade.** With the route rule off, RespecGun clears `rsqOffer` and gives the level back with the others. Nothing is lost.
- **Names with ":" or "|".** Clean() turns them into "/", so the kiosk's Split is safe; short lines are skipped by the size tests.
- **Null after a save.** `held`, `gun`, `item`, `sold` and the arrays are rebuilt by Again() (Wipe, then Lay). Services kept in fields: stats.zs and ToyHands mark both the service and "asked" transient; bestiary.zs does not, but it is a static handler and is never saved (serializer.cpp:1274 would null it).
- **The coil's looping sound.** Stopped at spin 0; when the actor is destroyed the engine stops looping sounds (s_sound.cpp RelinkSound).
- **The switch.** Twice each way is counted in saved fields and not reset by Lay(). At the top or bottom nothing is charged. The rank ceiling does not hold it (RankSet with fromPlay false). Its grip height uses pixelstretch the right way round. A Rank below the next map's floor is lifted there, but that floor is at most Green.
- **Left-handed play.** Mid() swaps the halves by vr_control_scheme >= 10, and the hands follow the engine's main and off hand.
- **No headset.** One press sells one line; there is no filling line by design. The switch throws by looking above or below the hinge.
- **RSQ_HandHold.** No pack on main answers it (it is on Avatar's not-tested branch and in his Body Test pack), so h.Hold() does nothing and the gun stays drawn in the hand at all three machines. The handoff says so; not a new fault. Guarded: with no service it returns at once.
- **Gun Bonsai's tome-powered guns (Heretic).** The kiosk asks for the plain gun while the record is bound to the powered one, so the list is empty while the tome runs. Nothing is charged.
- **Miniboss and the ambush.** BfOn() is false and Rank does not rise on RSQAMB; "census.add" once a monster (Join keeps `foes`, Score refuses a body already paid). A set piece cannot start there.
- **Monsters.** "set.class" (type, 3, tier), "tier", "retier" (1.0 = at once) and "class.tier" are called with the arguments in the documented places; an empty class name falls back.
- **VisualRewards "beam".** "v1", color, size, actor: right order. The stone and the dropped goods are hidden while the beam reveals them and shown again. With beams switched off it answers 0 and the stone still turns gold.
- **Glow In The Dark "dark.sector".** An answer other than 1 falls back to Own(). The main source folder has no deep.zs, but the shipped RSQ_GlowInTheDark.pk3 and the experimental source do.
- **"rank" and "lives" on the save slots.** -1 without the pack, which the slot board expects.
- **The bar's prices.** Every gadget is in the list but the Gun Head, which falls to the default 250 while the other heads are 200. It looks like a forgotten row (bar.zs Worth()); he may want 200.
