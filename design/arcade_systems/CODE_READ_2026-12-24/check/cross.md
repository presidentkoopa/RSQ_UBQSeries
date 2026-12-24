# CHECK of CROSS: hands, saves, tic budget, sync
Read only, nothing launched. Own scripts: /home/claude/audit/tmp_check_cross/lag.py (hand lag on PC) and halls.py (hall sectors in RSQAR00.wad).
Result: 15 CONFIRMED, 4 PARTLY, 0 WRONG, 0 NEEDS A RUN. Two new findings. No CRASH found.
Three proposed fixes would do harm as written (1, 8, 9), one loses counts (11), one would misread Quest (17). Better ones below.

| Finding | Verdict | Severity | Reason |
|---|---|---|---|
| CROSS-1 main grip opens the off hand | PARTLY | MEDIUM (was HIGH) | The key path is right. Nothing paid is lost: a glass is paid when drunk, a gadget let go goes into his pockets. The proposed fix can jam a hand shut |
| CROSS-2 running reads as a slap or punch | PARTLY | HIGH with Run on at 72 or 90 Hz; LOW at the engine's defaults | Speeds in the report are too high: the engine walks him at 6.3 a tic, not 8.3 |
| CROSS-3 bench pad repeats | CONFIRMED | MEDIUM | Both use touch number 1, no guard between |
| CROSS-4 coasters bet for a busy hand | CONFIRMED | MEDIUM | No test of what the hand holds |
| CROSS-5 radio knob taken by a closed hand | CONFIRMED | MEDIUM | `Down` is a state, never an edge |
| CROSS-6 claw stick and buttons | CONFIRMED | MEDIUM | Same |
| CROSS-7 no register of what a hand holds | CONFIRMED | MEDIUM | Four partial lists only. A much smaller fix exists |
| CROSS-8 off grip tips the main hand | PARTLY | MEDIUM, Quest only | Does NOT happen on PC: the engine reads the main hand's angles afresh before it hands them to scripts. The fix would break PC |
| CROSS-9 two run cards, two maps | CONFIRMED | MEDIUM (net) | A typed password does the same. The fix would wipe each player's own route |
| CROSS-10 map geometry in saves | CONFIRMED | MEDIUM | Recounted on doom2.wad: 11,183 numbers a map, 190,117 for 17, 1.05 MB |
| CROSS-11 bestiary walk | CONFIRMED | MEDIUM on Quest, LOW on PC | Loop is as said; the fix needs one more line |
| CROSS-12 always-on parts | PARTLY | MEDIUM on Quest | True, but the halls and not the radio are the heaviest, by several times; two counts are off |
| CROSS-13 arena guard | CONFIRMED | LOW | Most far spawns leave InRing at its first side, so usually 1 sine and 1 cosine |
| CROSS-14 hand closed after a load | CONFIRMED | LOW | Same as ROUTE-21 |
| CROSS-15 loose tile after a load | CONFIRMED | LOW | Null entries keep the array's size, so the fix works |
| CROSS-16 hub mapset | CONFIRMED | LOW | Same as ROUTE-14; more is left behind than the report says |
| CROSS-17 Joy Mode 0 | CONFIRMED | LOW | Proven by the key codes. Must stay PC only |
| CROSS-18 Buzz | CONFIRMED | LOW | Destroy in DoEffect is safe here (HandsFull does it) |
| CROSS-19 radio in net games | CONFIRMED | LOW | scan is 0 in a new handler. It cannot abort: the IWAD always leaves one station |

---
# DETAILS

## CROSS-1: PARTLY, MEDIUM
Followed: gl_openvr.cpp:2041-2044 (443 needs the main grip open), :2091-2094 (436 needs Two Handed Weapons off), defaults hw_vrmodes.cpp:118-119, then handboard.zs:536-555. No guard found. The hand opens.
- What is lost: bar.zs:643 charges in Swallow(), not when the glass is taken. gadgetmachine.zs:283 puts a released gadget in his pockets. A map tile is already off the board. So no gold and no progress: a dropped glass, cue, ball or paddle.
- Not in the report: when the main grip opens again with the off grip still shut, the engine sends 443 DOWN once more. Grips takes that as a new press, so the hand takes whatever is under it.
- **The proposed fix is unsafe.** WF_TWOHANDSTABILIZED is only cleared by a SetState of the weapon layers (p_pspr.cpp:499-515). RSQAS_HandsFull stops those layers (`ps.Tics = 2` every tic, toys.zs:190). With both hands holding something the flag never clears, so the off hand stays shut, so it goes on holding, so the layer stays stopped: jammed until the main hand lets go. With a slow weapon state the release also comes tics late, which spoils a throw.
- Better: no script fix. There is no key that tells the cases apart. Correct the comment at handboard.zs:524-525 and tell him: hold with the off TRIGGER, or turn Two Handed Weapons off.
```
- // engine sends the trigger under another key (447 becomes 446; the other hand's 42 becomes 56, its grip's 443 becomes 436): the hand is shut while any of them is down.
+ // engine sends the trigger under another key (447 becomes 446; the other hand's 42 becomes 56): the hand is shut while any of them is down. The other hand's GRIP (443)
+ // becomes 436 only with vr_two_handed_weapons off. With it on (the default) nothing is sent: a main grip opens an off hand that holds by its grip. Its trigger is safe.
```

## CROSS-2: PARTLY
The mechanism is right: gl_openvr.cpp:1282 places the hand from the interpolated eye, WorldTick runs before the thinkers (p_tick.cpp:168-173), and SetUp follows R_SetupFrame in the same frame (hw_entrypoint.cpp:100, 143).
Speeds are wrong. g_game.cpp:280-293 sets forwardmove from vr_move_speed, default 19: 6.3 a tic. 12.7 with Run. cl_run is off by default (g_game.cpp:224). The report used 8.3 and 16.7.
From lag.py, false speed of a still hand in units a tic (thresholds: bag 1.1, card and stone 1.25, slap 1.5, punch 2.1):

| Headset | Walk, steady | Walk, sudden stop | Run, steady | Run, sudden stop |
|---|---|---|---|---|
| 72 Hz | 1.48 | 1.57 | 2.97 | 3.13 |
| 80 Hz | 0.72 | 1.41 | 1.43 | 2.82 |
| 90 Hz | 1.17 | 1.25 | 2.33 | 2.51 |
| 120 Hz | 0.23 | 0.94 | 0.46 | 1.88 |

So walking cannot punch the board at any rate. Walking at 72 Hz can slap the card or stone. Running at 72 or 90 Hz passes the punch several times a second, and stopping dead at the board at 72, 80 or 90 Hz does too. "At 120 Hz about three quarters" is wrong for steady running: there the jump points backward.
The proposed 0.2 is too small at 72 Hz (up to 0.25 of his speed). Take it off only along his own movement, so that a sideways slap keeps its force. No headset: not touched. Quest: harmless.
```
toys.zs, class RSQAS_ToyHands
+	// PC draws the hand from an eye that lags the body by part of a tic: that much of a hand's speed along his own way is not the hand's
+	static Vector3 Steady(Vector3 g, Vector2 b)
+	{
+		double l = b.Length();
+		if (l < 0.5) return g;
+		Vector2 u = b / l;
+		double a = g.x * u.x + g.y * u.y, take = clamp(a, -0.25 * l, 0.25 * l);
+		return (g.x - u.x * take, g.y - u.y * take, g.z);
+	}
+	Vector2 bodyWas, step1, step2;
 in Read(), before the second loop:
+		step2 = step1; step1 = mo.pos.xy - bodyWas; bodyWas = mo.pos.xy;
+		if (step1.Length() > 40) step1 = (0, 0);
 in Read(), after the "tracking lost" line:
+			if (vr) going[i] = Steady(going[i], step1.Length() > step2.Length() ? step1 : step2);
```
The board (handboard.zs:97) and the card (memcard.zs:125) work `v` out for themselves. Each needs `v = RSQAS_ToyHands.Steady(v, ...)` with the same step, which they can read from `RSQAS_Toys.hands`.

## CROSS-3: CONFIRMED
toys.zs:530 and claw.zs:189 both call Touched(..., 1); `on[2 + i]` is shared. The claw runs right after the bench and writes false. Guards that stop it: claw shut, taken by a guest, or phase not 0. None applies in the usual state. Only these two files call Touched.
```
claw.zs:189
- bool one = h.Touched(i, red, 4.5, 0), life = h.Touched(i, cyan, 4.5, 1);
+ bool one = h.Touched(i, red, 4.5, 13), life = h.Touched(i, cyan, 4.5, 14);
```
Highest index is then 29, under 32.

## CROSS-4, 5, 6, 7: CONFIRMED. One small fix for all of them
Every toy that holds something already says so each tic: `h.Hold(i, "grip", ...)` (or "palm" for a handful of popcorn). Hold() can note it. The note runs out by itself, so nothing has to be cleared and no hand can be left "busy". That is about 12 lines, not 20 places. A toy's own holding branch never reaches the test.
```
toys.zs, class RSQAS_ToyHands
+	int heldT[2];               // this hand holds something, until this tic (Hold says so)
+	bool Full(int i) { return heldT[i] >= level.maptime; }
 in Hold(), first line (before the vr test, so it works without a headset too):
+		if (pose == "grip" || (there && pose == "palm")) heldT[i] = level.maptime + 1;
 in RSQAS_BenchToy.Step, where the gun is held:
-			if (h.grip[hand]) { h.Want(hand); return; }
+			if (h.grip[hand]) { h.Want(hand); h.heldT[hand] = level.maptime + 1; return; }

arena.zs:1460 (CROSS-4; `was` stays set, so nothing is bet when he lets go there)
- if (h.vr ? fresh : on && h.press[i]) Bet(p);
+ if (!h.Full(i) && (h.vr ? fresh : on && h.press[i])) Bet(p);

radio.zs, Feel (CROSS-5)
+	bool downWas[2];
 first lines of Feel:
+		bool down = RSQAS_Grips.Down(i), press = down && !downWas[i];
+		downWas[i] = down;
- if (w && RSQAS_Grips.Down(i))
+ if (w && (held[i] ? down : press))

claw.zs (CROSS-6)
+	bool stuck2[2];
-	bool steers = h.vr && h.grip[i] && off < 11;
+	bool steers = h.vr && h.grip[i] && (stuck2[i] ? off < 11 : h.press[i] && off < 8);
+	stuck2[i] = steers;
-	if (steers) continue;
+	if (steers || h.Full(i)) continue;

clutter.zs:338 (CROSS-7)
- if (!h.good[i] || Busy(i)) return;
+ if (!h.good[i] || Busy(i) || h.Full(i)) return;
pets.zs:101 and :506
- Busy(room, i)
+ (Busy(room, i) || h.Full(i))          (at :506 RSQAS_Pet.Busy(room, i))
```
Same tic: the nuts call Held() at once on the press, so the mat, which steps later, already sees the hand full.

## CROSS-8: PARTLY, Quest only
On PC this is wrong. gl_openvr.cpp:1742-1755 does write the line between the hands into `weaponangles`. But OpenVRMode::SetUp calls getMainHandAngles() (:2531), which reads the controller again (:1326-1334), and only then sets AttackPitch, AttackAngle and AttackRoll (:2533-2537). The glass keeps its true tilt.
On Quest it holds: hw_openxrdevice.cpp:588-592 uses `weaponangles` as the wrapper left them (survey 27, :746 and :1484).
**The proposed fix would harm PC**: the flag is set there too, so the main hand's angles would freeze while they are good. It would also come late on Quest, and bar.zs:647 pours in a single tic. Test the geometry, not the flag:
```
toys.zs, Read(), right after ang[i], pit[i], rol[i] are read (vr):
+			if (vr && i == 0)
+			{
+				Vector3 l = mo.OffhandPos - mo.AttackPos; l.z *= level.pixelstretch;
+				Vector3 w = (cos(ang[0]) * cos(pit[0]), sin(ang[0]) * cos(pit[0]), -sin(pit[0]));
+				bool along = l.Length() > 1 && (l dot w) > 0.998 * l.Length();
+				latched = along && (latched || abs(Actor.DeltaAngle(keepA, ang[0])) + abs(keepP - pit[0]) > 20);
+				if (latched) { ang[0] = keepA; pit[0] = keepP; } else { keepA = ang[0]; keepP = pit[0]; }
+			}
 and the fields: bool latched; double keepA, keepP;
```
Run that settles the look: Quest, glass in the main hand, take a nut with the off grip.

## CROSS-9: CONFIRMED, net only
Followed Enter() and Go(): no `multiplayer` test, and the card is a local `nosave` cvar. handler.zs:525-530 also reads the local rsqas_pass, so a password typed on one machine does the same.
**The proposed fix destroys progress**: RSQAS_Run.Clear() empties each player's own unfinished single player route. Use a second card for net games.
```
CVARINFO.txt
+ nosave noarchive string rsqas_cardnet = "";
run.zs
+	static clearscope String Store() { return multiplayer ? "rsqas_cardnet" : CARD; }          // (not Card(): names here do not know capitals, and CARD is taken)
	in Load(), Save() and Clear():
-		let cv = CVar.FindCVar(CARD);
+		let cv = CVar.FindCVar(Store());
mainmenu.zs, class RSQAS_Session
+	override void NewGame() { if (multiplayer) RSQAS_Run.Clear(); }
handler.zs:526
- if (!loaded && pw && pw.GetString() != "")
+ if (!loaded && !multiplayer && pw && pw.GetString() != "")
```
NewGame is called on every machine before the first map's WorldLoaded (g_level.cpp:1449-1452).

## CROSS-10: CONFIRMED
serializer.cpp:639-664 writes every reached object that is not transient. Nothing else points at the map data. Fresh() nulls all five fields on a load, and Stand() calls GiveAll(), so transient ink is safe too. Old saves load: a field that is now transient is skipped (survey 23 section 4.1). Times are the reader's estimate, not measured.
```
roomart.zs
- RSQAS_MapData dataL, dataR;
+ transient RSQAS_MapData dataL, dataR;
- RSQAS_Hologram holoL, holoR;
+ transient RSQAS_Hologram holoL, holoR;
- RSQAS_HandBoard hands;
+ transient RSQAS_HandBoard hands;
poster.zs
- RSQAS_InkPage inkOf[CELLS];
+ transient RSQAS_InkPage inkOf[CELLS];
```

## CROSS-11: CONFIRMED
"A miss does no harm" is not true if only the walk is capped. Line 238 writes the monster into `notIn` after any failed walk. After a capped one, the kill's own Meet() would stop at line 236 and the bestiary would never count that monster as seen. Walk in full for a kill, and note only what a full walk proved.
```
bestiary.zs:237-238
- for (int i = 0; i < pool.Size() && at < 0; i++) if (pool[i] == a) at = i;
- if (at < 0) { if (a) { notIn[notAt] = a; notAt = (notAt + 1) & 31; } return; }
+ int all1 = pool.Size(), most = a && a.health > 0 ? min(all1, 256) : all1;
+ for (int n = 0; n < most && at < 0; n++) { if (++walkAt >= all1) walkAt = 0; if (pool[walkAt] == a) at = walkAt; }
+ if (at < 0) { if (a && most == all1) { notIn[notAt] = a; notAt = (notAt + 1) & 31; } return; }
 field: int walkAt;
```

## CROSS-12 and table 3: PARTLY. Own count of the heaviest ten
| # | What | Report | My count a tic |
|---|---|---|---|
| 1 | Halls.Light | "32 rings, every hall sector" (rank 2) | 290 sectors (176 + 57 + 57) and 28 rings: 318 brightness sums. While our song plays, 1,272 reads of the song's string, 580 color sums, 1,160 glow writes |
| 2 | Radio.Wave | 130 SetOrigin, about 260 sines (rank 1) | 130 SetOrigin, 393 sines and cosines, 131 string reads, 22 name lookups on average, then 7 more SetOrigin and 2 lookups for plates, needle and knobs |
| 3 | Window cars | 576 pair tests | 576 at 24 cars, and 96 SetOrigin. Right |
| 4 | Lounge | 46 things, up to 13 guests | Right; two of the guests are the dancers' |
| 5 | Bar | 19 glasses SetOrigin | Right; plus 38 distance tests for the two hands |
| 6 | RoomArt.RunWords | about 70 | Goes by the length of the two names. Plausible |
| 7 | Bowling, pins falling | 26 x 45 | See LANES-12 |
| 8 | Gadget machine | 24 SetOrigin | **12** at rest: the buttons. Goods at rest fail the test at gadgetmachine.zs:212 |
| 9 | Hand board, nobody at it | "him on it" only | Runs always: 3 SetOrigin and 2 name lookups with String.Format (Him()), until he leaves |
| 10 | Memory card | about 10 SetOrigin | Right |

The halls cost several times what the wave costs, so they come first. The saving in the report (15,000 to 20,000 instructions) is too low if the halls are included. The 318 sums have at most 32 different answers (8 places down a hall, 4 halls; ROUTE-O1 found the same), so work each out once:
```
halls.zs, Light(), first line after the radio lookup:
+		double sw[32];
+		for (int n = 0; n < 32; n++) sw[n] = Swell(n % 8, n / 8);
-			if (a && k) a.alpha = Swell(k, i / (RIBS + 1));
+			if (a && k) a.alpha = sw[i];
-			double w = Swell(bayOf[i], hall[i]);
+			double w = bayOf[i] < 8 ? sw[hall[i] * 8 + bayOf[i]] : Swell(bayOf[i], hall[i]);
```
318 sums become 32, and the picture does not change at all. Then the distance gates for the radio, as the report says.

## CROSS-13 to 19: CONFIRMED, LOW
- 13: arena.zs:1477-1482 is as quoted.
- 14: WorldLoaded is skipped for map handlers on a load (events.cpp:658-664); `ui` fields are saved. If the trigger closed the hand and he later pulls the trigger, one pull is swallowed. If the grip closed it, EVERY trigger pull of that hand is swallowed until he works the grip once. Fix: `transient bool shut[2]; transient int near[2]; ui transient int eaten[2];`
- 15: fix is right.
- 16: also left behind on a hub return: the bench's gun and the machine's twelve goods. They are other packs' classes without NOSAVEGAME, and toys.zs:607 clears the toys without Wipe(). The dead of the map before stay too. `forgetstate` in the thirteen rooms cures all of it.
- 17: 443, 436, 42 and 56 are never sent in mode 0 (gl_openvr.cpp:1586, 1598). The left trigger sends 446, which closes the MAIN hand of a right-handed player. vr_joy_mode is not read on Quest, but the cvar exists there, so the fix must also ask that the headset is OpenVR's, or leave Quest players who carry a 0 in their settings without hands. Safest: ADD the mode 0 keys only when the mode is 0, and keep the others. Left side 444 446, right side 445 447, whatever hand is main (role 0 is left, :2421).
- 18, 19: fixes are right.

---
# TABLE 1: HANDS. Traced myself, 18 toys
Bench gun, pads, claw stick and buttons, coasters, hockey, pool cue, pool cue ball, bowling, ski ball, bar glass, register, gadget glass and hatch, gun kiosk, tier switch, cigarette, nuts, guest in the chair, mats and popcorn, radio. All rows right but these:
- **Coats**: never taken by the grip. A passing hand sways them (clutter.zs:469).
- **Pictures** (clutter.zs:419-450): missing. Any hand on the frame turns it. It asks the same list as the mats.
- **Bestiary**: also works by plain touch, no press and no question (bestiary.zs:732-739), so a full hand opens and shuts cards.
- **Gun kiosk**: its page pad turns on touch, besides the 16 tics that sell.
- **Pool cue ball**: the hand that has no cue, never the cue's.
- Firing, left-handed play and Distance Grab lines: agreed from code.

# TABLE 2: SAVES. Checked against survey 23 and the serializer
- 228 classes and the 9 saved ones: recounted, right.
- Missing from it: actors of other packs that the toys spawn (bench gun, twelve machine goods, arena fighters) ARE saved. On a load each toy's Wipe() removes them, because the saved pointers come back. Sound.
- Every Lay() read for state that survives a load: bar, bowling, ski, pool, hockey, smoke, chair, switch, kiosk, clutter, nuts, claw, gadget, poker, dancers, orders all reset their hand indexes. No stale index and no doubled list found.
- No saved field of a type the engine refuses. The one `voidptr` (dance.zs:15) is in a static handler, which is never written. The Canvas array is transient.
- A save cannot be made while dead in single player (g_game.cpp:2337), so the CONTINUE screen is never in one.

# TABLE 4: SYNC
Right, with one gap: rsqas_pass (CROSS-9).

---
# NEW FINDINGS

### CROSS-X1: On every route map, with a station picked, the radio goes through every file loaded during the first seconds
- Severity: MEDIUM on Quest, LOW on PC
- Kind: optimization
- Where: radio.zs:58-93 (Look), 297, 315
- What happens: Begin() sets scan to 0 on every route map when rsqas_radio is not empty. Look() then takes 5,000 lumps a tic and makes some 5 to 15 strings for each lump of a music or resource pack. It needs one station's songs, and none at all for OG MAP MUSIC, whose card is "*|...". The whole list with every song's name is then written into each save on that map.
- Proof: `if (inRoom || (onMap && CVar.FindCVar(CARD).GetString() != "")) Begin();` and `int n = Wads.GetNumLumps(), end = min(n, scan + 5000);`. Sing() uses only `st[on]`.
- Fix: S
```
radio.zs, Look(), after `bool skip = ...;`
+				if (!skip && onMap) { Array<String> f; CVar.FindCVar(CARD).GetString().Split(f, "|"); skip = f.Size() != 3 || !(f[0] ~== Named(nm)); }
```
- Saves: tens of thousands of string calls a tic for the first tics of each route map (an estimate: 5,000 lumps at 5 to 15 each)
- Sure: PROVEN (the loop); the time NEEDS A RUN

### CROSS-X2: The register, the gadget machine and the gun kiosk also sell to a hand that is holding something
- Severity: MEDIUM (gold: up to 1,200 for a life at the register)
- Kind: bug
- Where: bar.zs:1336-1354; gadgetmachine.zs:224-247; gunkiosk.zs:237-263
- What happens: the register asks only `grab[i] < 0`, its own glasses. A hand with a beer mat, a nut or a cigarette that passes over the open screen buys at once: that needs no time on it. The other two want 9 and 16 tics of touch first.
- Proof: `if (h.good[i] && here && grab[i] < 0)`, then `Buy(...)` on the first fresh touch once the shop is open 14 tics.
- Fix: S, with Full() from CROSS-7
```
bar.zs:1348 (not at 1336: onGlass must go on being noted, or the letting go would buy)
- bool fresh = h.vr ? on && !onGlass[i] : on && h.press[i];
+ bool fresh = !h.Full(i) && (h.vr ? on && !onGlass[i] : on && h.press[i]);
gadgetmachine.zs, before line 245
+ if (h.Full(i)) used[i] = true;
gunkiosk.zs:241
- bool sells = s >= 0 && ClassAt(s, r) != "";
+ bool sells = s >= 0 && !h.Full(i) && ClassAt(s, r) != "";
```
- Sure: PROVEN

# NOT CHECKED
- The reader's times in milliseconds: nothing was run.
- Partner packs' own grip code, beyond the order in which the engine hands them the keys.
- Diffs above were not compiled.
