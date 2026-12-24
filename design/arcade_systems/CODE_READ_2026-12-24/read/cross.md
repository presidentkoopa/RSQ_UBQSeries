# CROSS: hands, saves, tic budget, sync, across all of zscript/rsqas/*.zs
1. No CRASH found in these four subjects. Two HIGH, both in the hands: an off hand holding by its GRIP drops what it holds when the main grip is squeezed; and on PC walking or running alone can read as a slap or a punch (stone, card, board).
2. There is no register of what each hand holds. Four toys keep a private, partial list; the rest rely on "a closed hand makes no new press". That covers taking by a press. It does not cover touch buttons, bets, slaps, the radio knobs or the claw stick.
3. Saves are mostly sound: nearly every actor is +NOSAVEGAME and RSQAS_Loaded lays the room again. The waste is the read maps' geometry, written into every save made in the room and thrown away on load. A few small leftovers.
4. An ordinary map costs little a tic, except the bestiary (one bad case with more than 32 already-met monsters being hit) and the arena guard, which looks at every spawn. In the room the heaviest known steady items are the radio's wave, the halls' glow and the window's cars.
5. Two players: every toy is off (`multiplayer`), but the route itself is steered by each machine's own rsqas_card. Different cards mean different maps: a desync.

Severity count: CRASH 0, HIGH 2, MEDIUM 9, LOW 8. (13 bugs, 6 optimizations.)

**Read in full:** all 57 files of zscript/rsqas: ambience, ambush, arena, bar, beats, bestiary, bowling, cast, chatter, cheer, claw, clutter, continue, dance, dark, fallen, fallmap, fan, gadgetmachine, gameover, gunkiosk, halls, handboard, handler, hockey, hologram, inkfont, lounge, mainmenu, memcard, order, pass, pets, poker, pool, poster, radio, rollmenu, roomart, routemap, rsmenu, run, secret, shards, skiball, slots, smoke, staffroll, stagecard, stats, stone, stuck, tally, tierswitch, title, toys, window (.zs). Also CVARINFO.txt, MAPINFO.txt, zscript.txt.
**In part:** teardown apply/10, surveys 23, 25, 27; engine gl_openvr.cpp, hw_vrmodes.cpp, events.cpp, d_event.cpp, menu.cpp, g_level.cpp, p_saveg.cpp, serializer.cpp, dthinker.cpp, p_tick.cpp, r_utility.cpp; partner packs Avatar, DistanceGrab, Melee, Gadgets (their grip code only).
**Nothing was run.** Every time in milliseconds below is an estimate and is marked so; the counts are from the code.

---
# FINDINGS

### CROSS-1: Squeezing the main grip makes the off hand let go of whatever it holds by its grip
- Severity: HIGH (a paid drink smashes, a ball is let go in mid swing)
- Kind: bug
- Where: handboard.zs:524-551 (RSQAS_Grips.Key and InputProcess); felt by every held thing: bar.zs:650, smoke.zs:135, clutter.zs:396, pets.zs:538, bowling.zs:886, skiball.zs:363, hockey.zs:344, pool.zs:922/951, gadgetmachine.zs:281, stuck.zs:226, slots, handboard tile
- What happens: engine defaults. The off hand holds a glass by its GRIP. He squeezes the main grip (the shift key) for any reason. The engine sends the off grip's key UP (443), and nothing in its place. The arcade takes that for an open hand: the glass falls. While the main grip is squeezed the off grip cannot take anything either. Holding by the off TRIGGER is not affected (42 becomes 56, both known).
- Proof: gl_openvr.cpp:2041-2044 sends KEY_PAD_RTHUMB only while `!dominantGripPushed`; :2091-2094 sends KEY_PAD_DPAD_UP only while `dominantGripPushed && !vr_two_handed_weapons`. Both cvars default to true (hw_vrmodes.cpp:118-119). In the mod: `else if (was & (1 << k)) eaten[h] &= ~(1 << k); ... SendNetworkEvent("rsqas_grip", h, eaten[h] != 0)`. The comment at handboard.zs:524-525 ("its grip's 443 becomes 436") is true only with Two Handed Weapons off. The Quest wrapper does the same (survey 27 section 7.2).
- Fix: the script gets no key that tells the two cases apart. Partial cure, S: when 443 goes up for a hand that holds something, look at `player.WeaponState & WF_TWOHANDSTABILIZED`; the engine's latch follows the raw grip (gl_openvr.cpp:1717-1727), so while it is still set the grip is still closed: keep `shut` until it clears. That covers grips closed with the hands under 0.5 m apart. For the rest: tell him that turning Two Handed Weapons off cures it (436 then arrives), or that the off trigger holds safely. Correct the comment.
- Sure: PROVEN from code. A run that shows it: glass in the off hand by the grip, squeeze the main grip.

### CROSS-2: On PC, walking or running can count as a slap or a punch by a hand that is held still
- Severity: HIGH (a smashed board throws the route away; the stone spends gold)
- Kind: bug
- Where: toys.zs:57, 67-71; handboard.zs:95-97, 104-114, 213; memcard.zs:225-229. Thresholds: handboard.zs:26-27 (slap 1.5, punch 2.1), memcard.zs:40 and secret.zs:19 (1.25: card, stone, question ball), slots.zs FAST 1.5, toys.zs:326 (bag 1.1), bar.zs:211 (guest 2.4), pets.zs (rough 3.0), gadgetmachine.zs:243
- What happens: hand speed is taken from `hand - mo.pos`. On PC the hand is placed from the eye as drawn, which lags the body by part of a tic: `(1 - f) * v`, f being how far the last frame before the tic was between two tics. f changes from tic to tic, so a still hand seems to move. At 90 Hz that is up to 0.389 v of jump, and up to 0.19 v after the halving: about 1.6 a tic at walking speed (8.3) and 3.2 at running speed (16.7). Stopping against a wall gives the same single jump. So running up to the board can pass PUNCH, which clears the route (handboard.zs:182 `RSQAS_Run.Clear()`); running past the stone can buy a continue. At 120 Hz the figures are about three quarters of these.
- Also, on both backends: smooth stick turning under 6 degrees a tic is not filtered (`> 6`). A hand 20 units from the head moves 1.7 a tic at 5 degrees.
- Proof: gl_openvr.cpp:1282 `mat->translate(r_viewpoint.CenterEyePos.X, ...)`; r_utility.cpp:581 and 1236 (that position is interpolated between tics); p_tick.cpp (WorldTick runs before the tic's thinkers, so `mo.pos` is the end of the last tic). Quest uses mo->X()/Y() (hw_openxrdevice.cpp:593-596), so there only the turning part applies. Smash needs the hand off a poster, within 3 + speed of the sheet and going into it (handboard.zs:106).
- Fix: one helper used by toys, memcard and handboard: take `0.2 * (his speed over the last two tics)` plus `20 * turn in radians` off the hand's speed before comparing. S
- Sure: LIKELY. The arithmetic follows from the code; how often it really fires needs a headset on PC: hold the hands still, run at the board and past the stone, print `going`.

### CROSS-3: A hand resting on the bench's east pad changes the gun 35 times a second
- Severity: MEDIUM
- Kind: bug
- Where: toys.zs:530; claw.zs:189
- What happens: VR, hand on the pad that turns the bench back one gun. Each tic counts as a new touch: Take(-1), the gun model destroyed and spawned again, the sound again.
- Proof: both use touch number 1. toys.zs:530 `h.Touched(i, (BNX + 34, ...), 5, 1)`; claw.zs:189 `life = h.Touched(i, cyan, 4.5, 1)`. `on[]` is shared (toys.zs:92-96). The claw steps after the bench, every tic while idle, wherever he stands; its cyan button is far from the bench, so it writes `on[2+i] = false`, and next tic the bench sees a fresh touch. Not while the claw is out of order, in use, or taken by a guest.
- Fix: give the claw numbers 13 and 14. Used today: 1 to 10 the bench, 12 the ranking cabinet, 0 and 1 the claw. S
- Sure: PROVEN

### CROSS-4: The bet coasters take a bet from a hand that is busy with something else
- Severity: MEDIUM (25 to 100 gold)
- Kind: bug
- Where: arena.zs:1451-1461; coasters at arena.zs:689
- What happens: any palm within 5.0 of a coaster while bets are open lays 25, then 50, then 100. A glass, cigarette, nut or beer mat carried or set down there bets. The free glass at stool 4 stands at (633, 170), straight behind the blue coaster at (632, 162). (The bar reader has the same case as BAR-2, with the reach worked out.)
- Proof: `bool on = d < (h.vr ? 5.0 : 4.0), fresh = on && !was[...]; if (h.vr ? fresh : ...) Bet(p);` Nothing asks what the hand holds.
- Fix: skip hand i while it holds something (CROSS-7), and until it has been out for a moment after letting go. S
- Sure: PROVEN for a carried thing; LIKELY for the reach

### CROSS-5: The radio's knobs turn in a hand that is closed on something else
- Severity: MEDIUM (the volume and station are kept settings)
- Kind: bug
- Where: radio.zs:220-233
- What happens: a hand closed on a glass, cue or ball that passes within 125 dial dots of a knob and 5 of the face takes the knob. No press is needed there. The drawn hand jumps to the knob as well (radio.zs:225).
- Proof: `if (w) RSQAS_Grips.Ready(i, true); if (w && RSQAS_Grips.Down(i)) { ... if (!held[i]) { held[i] = w; ...`. `Down` is the state, not the edge. Every other thing that is taken asks for the edge (`h.press[i]`).
- Fix: keep last tic's Down per hand and take only on the change. S
- Sure: PROVEN

### CROSS-6: The claw's stick and its two paying buttons do not care what the hand holds
- Severity: MEDIUM (red 300 gold; cyan a life)
- Kind: bug
- Where: claw.zs:167-192
- What happens: any closed hand within 11 of the knob steers, whatever it is closed on. A hand carrying something that brushes red or cyan pays.
- Proof: `bool steers = h.vr && h.grip[i] && off < 11;` (no edge) and `if (one) { Pay(h.mo); break; } if (life) { BetLife(h.mo); break; }`. The only protection is that a steering hand presses nothing.
- Fix: take the stick on `h.press[i]` within 8, keep it until the grip opens; skip busy hands for the buttons. S
- Sure: PROVEN

### CROSS-7: No register of what a hand holds, so one press can take two things and every touch point has to guess
- Severity: MEDIUM (the root of 4, 5 and 6)
- Kind: bug
- Where: the four private lists: clutter.zs:308-315 (bar, smoke, bowling, ski, pool), pets.zs:81-92 (bar, pool, nuts, smoke), smoke.zs:106-110 (bar), bar.zs:1336 (its own glasses). No list: all others (table 1).
- What happens: a beer mat or popcorn lying within reach of the nut bowl: one press takes the nut and the mat, both follow the hand. clutter's list does not know the nuts, and the nuts' list does not know clutter. The mats' home (721, 176) is about 15 from the bowl, so this comes only after he has moved one. The nuts' list also misses bowling and ski balls; none knows the hockey paddle, the bench gun, the claw stick, a gadget, the lever, the chair arm, a slot, a map tile or a knob.
- Proof: the quoted lists; toy order at toys.zs:611-612.
- Fix: on RSQAS_ToyHands an `Object owner[2]`, set where a toy takes and cleared where it lets go, with `bool Free(int i, Object me)`. Every take and every paying touch asks it; the four lists go. The board, the radio and the card read the hands themselves and would ask `RSQAS_Toys.hands`. M (about 20 places, one line each)
- Sure: PROVEN

### CROSS-8: Closing the off grip near the main hand tips whatever the main hand holds
- Severity: MEDIUM (a glass can be poured out or drunk)
- Kind: bug
- Where: toys.zs:63 (angles as read); used by bar.zs:634-648 (glass), toys.zs:548 (bench gun), bowling and ski swings, slots.zs reach; the same read in handboard.zs:216, memcard.zs:229, radio.zs:326
- What happens: off grip pressed with the hands under 0.5 m apart: the engine latches two-hand aiming, and the main hand's yaw and pitch become the line between the hands until the off grip opens. With a glass in the main hand and a nut taken by the off grip the glass turns to point at the nut. Its tilt decides both drinking (`level1 < 0.88` near the mouth) and pouring (`level1 < -0.1`).
- Proof: gl_openvr.cpp:1717-1727 (latch) and :1742-1755 (angles replaced), on by default (hw_vrmodes.cpp:119). `WF_TWOHANDSTABILIZED` appears nowhere in zscript/rsqas.
- Fix: in Read(), while `mo.player.WeaponState & WF_TWOHANDSTABILIZED` and the off hand is on a toy, keep the main hand's last yaw and pitch from before the latch. The flag comes one psprite state late (p_pspr.cpp:512-515), so keep two tics of them. S
- Sure: PROVEN by the engine; how it looks NEEDS A RUN (glass in the main hand, take a nut by the off grip)

### CROSS-9: Two players whose run cards differ are sent to different maps
- Severity: MEDIUM (net games only)
- Kind: bug
- Where: run.zs:56-122; handler.zs:500 (Enter), 633-637 and 660-665 (Go); gunkiosk.zs:17-22
- What happens: rsqas_card is a `nosave` cvar: local to each machine. Enter() and Go() read it in play code and set `level.NextMap` and call `level.ChangeLevel(m)`. With one player in the middle of a route and the other on none, each machine builds other offers and loads another map. BeginBuild's and the hallway's dice are also drawn on one machine and not on the other.
- Proof: CVARINFO.txt `nosave string rsqas_card = "";` (no `server`); handler.zs:500 `run = RSQAS_Run.Load();`; no `multiplayer` test on that path. Two empty cards are safe: both then draw the same route from the synced dice and stay alike.
- Fix: in a net game do not read the card at the first room: start with RSQAS_Run.Clear() on every machine, or send the host's card by a net event. S
- Sure: PROVEN from code

### CROSS-10: Every save made in the room carries up to 17 maps' geometry that is thrown away on load
- Severity: MEDIUM
- Kind: optimization
- Where: roomart.zs:326-329 (dataL, dataR, holoL, holoR, hands), 367; routemap.zs:30 and 123 (data[15]); poster.zs (inkOf); thrown away at roomart.zs:282
- What happens: RSQAS_MapData keeps vertexes, nine numbers a line, sides, sectors and things. The save writes all objects it can reach, as text.
- Numbers (lumps counted by script, my byte sizes a number): Doom 2 averages 11,200 numbers a map, so 17 maps are about 190,000 numbers and 1.0 MB of text before compression. MapsOfChaos_OVERKILL 254,000 and 1.4 MB; TUD_NoEndInSight 737,000 and 4.0 MB. The posters' ink adds up to 51,300 more numbers. My estimate of time, not measured: some 20 to 100 ms on PC and several times that on Quest, on each save and again on load.
- Proof: serializer.cpp:640-662 writes every reached object that is not transient; RSQAS_Loaded calls `r.Fresh()`, which sets all of these to null.
- Fix: mark `hands`, `dataL`, `dataR`, `holoL`, `holoR` in RSQAS_RoomArt and `inkOf` in RSQAS_PosterInk `transient`. The mod already does this for arrays (poster.zs:81). Also `dataL = dataR = null` after the holograms are built. S
- Saves: all of the numbers above; the autosave on entering is not affected, since it runs before the maps are read
- Sure: PROVEN (sizes by count, times NEEDS A RUN: save in the room and compare file size and hitch)

### CROSS-11: On a big map, each hit on a monster already met can walk the whole list of those not yet met
- Severity: MEDIUM
- Kind: optimization
- Where: bestiary.zs:231-245, called from 319-326 and 350
- What happens: the ring `notIn` remembers the last 32 monsters found not to be in the pool. With more than 32 met monsters being hit in turn (a slaughter map, splash damage) the ring keeps missing, and each hit compares the whole pool.
- Numbers: 60 hits in a tic against 3,000 unmet monsters are 180,000 comparisons, roughly 1 million script instructions. Estimate, not measured: some ms on PC, tens on Quest, whose interpreter has no JIT (survey 25 section 1).
- Fix: cap the walk in Meet() at 256 entries a call, going on from where the last one stopped. A miss does no harm: the sight check (24 a tic) still meets the monster, and a kill sets `seen` by itself (bestiary.zs:353). S
- Saves: the worst case falls from pool size to 256 a hit
- Sure: PROVEN (the loop); the cost NEEDS A RUN on a slaughter map

### CROSS-12: The room's always-on parts keep working at full rate when he is nowhere near them
- Severity: LOW
- Kind: optimization
- Where: radio.zs:321 (Wave), 330-336; halls.zs:82-106; roomart.zs:285-297; lounge.zs:190-; bar Step; stone.zs:211-212
- Numbers a tic: Wave 130 SetOrigin and about 260 sines, plus 44 String.Format with a texture lookup every second tic, plus 2 more for the knobs every tic; halls 32 rings and the glow of every hall sector, each with up to 4 string reads for the beat; RunWords about 70 SetOrigin; the bar's 19 glasses.
- Fix, cheapest first: radio: return after the hands when he is more than about 500 from the dial or it is behind him, and set the meter's 11 pictures up once as TextureIDs. Halls: every second tic (the swell is slow), skipped south of the room's middle. RunWords: only while he is north of the bar's door. Stone: read the bank every 7th tic. S each
- Saves: my estimate is about 15,000 to 20,000 script instructions and 200 SetOrigin a tic when he is in the lounge or at the bar
- Sure: PROVEN (counts); the time NEEDS A RUN (`stat vm`, `stat think`)

### CROSS-13: The arena guard measures every thing that is spawned on every map
- Severity: LOW
- Kind: optimization
- Where: arena.zs:1477-1482, 1331
- What happens: each puff, shot and drop on an ordinary map with y under 20 and z under 290 runs InRing (up to four sines and cosines) before anything asks whether there is an arena.
- Fix: a `bool on` on the guard, set by the arena toy when it is laid; test it first. S
- Saves: some 40 to 60 instructions a spawn; a super shotgun blast is 20 spawns
- Sure: PROVEN

### CROSS-14: With a saved game loaded in the room, a hand that was closed stays closed until its key is pressed again
- Severity: LOW
- Kind: bug
- Where: handboard.zs:517-522
- What happens: saved while a hand was closed on a toy, loaded with it open. `shut` and the ui field `eaten` come back set, and no key-up will come. The claw's stick steers and the radio's knobs turn by themselves near that hand (5 and 6 ask only for a closed hand), and his next trigger pull in that hand is swallowed.
- Proof: a map handler's fields are saved, ui ones too (survey 23 sections 4 and 6); WorldLoaded is not called for a map handler on a load (events.cpp:658-664), so the reset at :522 does not run. RSQAS_Loaded does not touch RSQAS_Grips.
- Fix: make `shut`, `near` and `eaten` transient. S
- Sure: PROVEN from code

### CROSS-15: A map tile held in the hand while saving leaves a thinker that never ends
- Severity: LOW
- Kind: bug
- Where: handboard.zs:447-491, 360-364; roomart.zs:282
- What happens: RSQAS_LooseTile is a Thinker and is saved; its pieces are +NOSAVEGAME and come back null. The board that owned it is dropped on load, so `held` stays true: it ticks with nothing until he leaves the room. One that was already falling ends itself after 80 tics.
- Fix: in Tick(), `if (g.Size() && !g[0]) { Destroy(); return; }`. S
- Sure: PROVEN

### CROSS-16: In a mapset whose cluster is a hub, the second visit to the same room is laid out wrong
- Severity: LOW (hub mapsets only)
- Kind: bug
- Where: handler.zs:524 (Darken), 695; fallen.zs:114
- What happens: going back into the same RSQARnn inside one hub restores the engine's snapshot and calls WorldLoaded on top of it. Darken() adds its sheets a second time over the saved ones (RSQAS_Dark is not +NOSAVEGAME). `maptime` goes on from where it was, so what waits for `maptime == 2` never happens: waking before the stone after a continue, and the fallen in the third hall.
- Proof: g_level.cpp:1268-1295 (snapshot when the hub stays the same), :1479 (restored), :1527 (WorldLoaded called, savegamerestore false); handler.zs:524 `if (!loaded) Darken();`.
- Fix: `forgetstate` on the thirteen rooms in MAPINFO.txt. The engine then keeps no snapshot (g_level.cpp:1284). S
- Sure: PROVEN from code; NEEDS A RUN with a hub mapset to see it

### CROSS-17: The off hand can take nothing when Joy Mode is 0
- Severity: LOW (not the default)
- Kind: bug
- Where: handboard.zs:526-533
- What happens: with vr_joy_mode 0 the PC path sends the grips and triggers under other keys (gl_openvr.cpp:1597 and round it): the left trigger comes as 446, which is in the MAIN hand's list, and the off hand's own keys never come.
- Fix: read vr_joy_mode in Key() and use that mode's list. S
- Sure: LIKELY (code read; default is 1, hw_vrmodes.cpp:100)

### CROSS-18: The drinks' item goes on ticking after every drink has worn off
- Severity: LOW
- Kind: optimization
- Where: bar.zs:91-123
- Numbers: one string compare and 13 counters a tic for the rest of the route. While drink 4 lasts (90 s), a BlockThingsIterator of radius 200 every second tic.
- Fix: count what is left in the loop; at 0 on a map, Destroy(). S
- Saves: about 100 instructions a tic, on every map after a drink
- Sure: PROVEN

### CROSS-19: In a net game the radio reads every lump of the load for nothing
- Severity: LOW (net games only)
- Kind: optimization
- Where: radio.zs:286-297, 315
- What happens: WorldLoaded returns for multiplayer before `scan = -1`. scan is 0 in a new handler, so WorldTick runs Look() until it has been through all files, on every map.
- Fix: set `scan = -1` before the multiplayer return. S
- Saves: one whole scan a map
- Sure: PROVEN

---
# TABLE 1: HANDS
Reader: RSQAS_ToyHands.Read (toys.zs:51-77), once a tic from RSQAS_Toys.WorldTick. Grips: RSQAS_Grips (handboard.zs:515-556); a key is taken from the other packs only while something said Ready within two tics. "Edge": taken on a new press. "Asks": does it look at what the hand already holds.

| Toy (step order) | How a hand works it | Edge | Asks | Lets go |
|---|---|---|---|---|
| Bag | touch, speed 1.1 | no | no | - |
| Bench gun | grip | yes | no | grip opens |
| Bench pads, names | touch | no | no | - |
| Ranking cabinet | touch | no | no | - |
| Claw stick | closed hand under 11 | **no** | no | opens or leaves |
| Claw red, cyan | touch, pays | no | only "not steering" | - |
| Bestiary | point and press, to 72 | yes | no | - |
| Arena coasters | touch, bets | no | no | - |
| Hockey paddle | grip | yes | no | grip opens |
| Pool cue, cue ball | grip | yes | its own two | grip opens |
| Bowling ball | grip | yes | no | grip opens |
| Ski ball | grip | yes | no | grip opens |
| Ski button | touch | no | not in a hand with a ski ball | - |
| Bar glass | grip | yes | no (runs before smoke, nuts, clutter) | grip opens |
| Bar register | touch, buys | no | only its own glasses | - |
| Guests | speed 2.4 | no | no | - |
| Lounge lamp cord | grip | yes | no | at once |
| Lounge leaves, lava, jukebox | touch | no | no | - |
| Question ball, stone | speed 1.25; the stone spends | no | no | - |
| Poker buttons | touch | no | no | - |
| Gadget glass | touch, 9 tics buys | no | only its own gadget | - |
| Gadget in the hatch | grip | yes | only its own | grip opens |
| Gun kiosk | touch, 16 tics sells | no | no | - |
| Tier switch | grip | yes | no | grip opens |
| Cigarette | grip | yes | bar | grip opens |
| Nuts | grip | yes | bar, pool, nuts, smoke | grip opens |
| Cat, pinky, caco | stroke, speed 3.0 | no | bar, pool, nuts, smoke (not the hand that is the cue's bridge) | - |
| Guest in the chair | grip | yes | no | grip opens, or 100 away |
| Mats, popcorn, shoes, coats | grip | yes | bar, smoke, bowling, ski, pool | grip opens |
| Route board (own reader, handboard.zs:216) | touch 3 tics, slap 1.5, punch 2.1, grip | grip yes | no | grip opens |
| Memory card (own reader, memcard.zs:229) | slap 1.25 | no | no | - |
| Slot board | touch, hold, slap 1.5, grip | grip yes | no | grip opens |
| Radio (own reader, radio.zs:326) | knobs: closed hand; rows: touch | **no** | no | opens or leaves |

**The pairs asked about**
- Mat beside the nut bowl: one press can take both once a mat lies near the bowl (CROSS-7).
- Glass beside the bet coin: the glass is taken by a press, the bet is laid by the touch (CROSS-4).
- Cigarette and cue: safe. A hand closed on the cue makes no new press.
- Bowling ball and popcorn: safe, by the edge and by clutter's list.
- Cat and cue: the cue's hand is known. The bridge hand is not, but the cat leaves the rail when he plays.
- Cigarette and glass: safe. The bar runs first and smoke asks it.

**Guns and other packs**
- Firing while a toy is held: the trigger is taken from the game while the hand says Want. With RSQ_HandHold present (not in Avatar on main) the gun is hidden and its ready flags are cleared too (toys.zs:107-128, 149-172); without it the gun stays in view.
- Distance Grab, Gadgets, Wheel, Avatar: the arcade publishes nothing that says "this hand is busy", so none can know. Keys go to handlers last to first (events.cpp:955-963). A pack loaded after the arcade sees the press first: Distance Grab and Melee take it, Avatar and Gadgets pass it on and act on it too.
- Left-handed: main and off follow the chosen hand in both the pose and the keys. Fine.
- OpenVR and OpenXR: PC places the hand from the interpolated eye in x, y and z, Quest from the body in x and y (CROSS-2). Grip rules are the same.
- Vertical: Read() lays the palm 1.5 along the hand without dividing the height by level.pixelstretch. That is at most 0.25 of a unit: not felt. The board and the radio do the same with 7 units (handboard.zs:100, radio.zs:214): at most 1.2 with the hand straight up or down, near nothing with it pointed at the wall. Each toy's own offsets were not checked one by one here.

---
# TABLE 2: SAVES AND LIFETIMES
Counted by script: 228 actor or thinker classes; all but 9 carry +NOSAVEGAME.

| Class | Saved | What a load brings back |
|---|---|---|
| RSQAS_Glyph (signs, cursor), ContGlyph | yes | the letters; Enter(true) writes the signs again |
| RSQAS_Dark | yes | the sheets; not laid twice on a load, twice on a hub return (CROSS-16) |
| RSQAS_Dead | yes | bodies; Fallen.Again clears and lays them again |
| RSQAS_LooseTile | yes | CROSS-15 |
| RSQAS_Buzz, HandsFull, BarArmor, BarStone | yes, and they travel | their timers. HandsFull ends itself 35 tics after the last hold |
| CardGlyph and all below it (props, holograms, posters, toys), ToyBlock, Bag, PetBody, HoldMark, lights | no | null in every pointer; each toy's Again wipes and lays |
| Map handlers (19): Handler, StageCard, Continue, Tally, RoomArt, MemCardRoom, Grips, Halls, Stats, Fallen, Radio, Toys, ArenaGuard, Cast, Ambush, PosterInk, RoomDark, Title, HearsNow | yes, all fields that are not transient, ui ones too | WorldLoaded is NOT called on them. RSQAS_Loaded does the work for Handler, RoomArt, MemCard, Halls, Fallen, Radio, Toys, Ambush. Nobody does it for Grips (CROSS-14). Stats, Continue and Tally go on with their saved fields |
| Objects held by those (toys, boards, MapData, InkPage, Hologram, Plan, Page) | yes | mostly rebuilt; MapData and ink are waste (CROSS-10) |
| Static handlers (5): Session, ContinueOver, Loaded, Bestiary, Hears | no, and not reset by a load or a new game | Bestiary clears its pool when maptime jumps (bestiary.zs:259) and keeps its record on purpose. Hears looks again when the song or its handle changes. Session keeps only "the start has been shown" |
| ui: Canvas, uGen, uAt, uWhite, uXf (poster.zs:81-84) | no (transient) | the posters are painted again. Right: a saved Canvas would refuse to load (survey 23 section 4) |

Kept outside saves in nosave cvars: rsqas_card, rank, best, stats, slot, radio, radiovol, fallen, name, pass, punch, beast0-7, ambience, screens, cast. A loaded game writes its own run back over the card (handler.zs:499), on purpose.
Map change: a new map makes new map handlers, so nothing of a room lives on but the cvars and what he carries.

---
# TABLE 3: TIC BUDGET
Assumption for any time given: none was measured. Survey 25: on Quest every script instruction is interpreted.

**An ordinary map, in the middle of a fight**
| Who | Work a tic |
|---|---|
| Bestiary.WorldTick | up to 24 pool entries, at most 4 CheckSight; every 12 s, if changed, up to 320 records into 8 cvars. On hits: CROSS-11 |
| Stats (route maps only) | about 40 plain tests, one FindPSprite a hand, his missiles in flight |
| ArenaGuard | each spawn (CROSS-13) |
| RoomArt | a few tests every 6th tic, 41 handler lookups in the first 250 tics, then one test |
| Hears | one string compare |
| Buzz | 13 counters after a drink (CROSS-18) |
| Ambush | nothing unless in its map |
| Handler, StageCard, Continue, Tally, MemCard, Halls, Fallen, Radio (after 175 tics), Toys, RoomDark | one or two tests and out |
| Title.UiTick, PosterInk.UiTick | one static lookup; one test |
| Grips.InputProcess | nothing unless a hand was near something; then one FindCVar and one Split for each key |
RenderOverlay: Title only, two tests. RenderUnderlay: none.

**The room, ranked (steady state)**
| # | What | Work a tic | Gate today | Cheapest cut |
|---|---|---|---|---|
| 1 | Radio.Wave | 130 SetOrigin, about 260 sines, 22 lookups with String.Format | none | distance; TextureIDs kept (CROSS-12) |
| 2 | Halls.Light | 32 rings, every hall sector's two glows | none | every 2nd tic, distance |
| 3 | Window cars | 24 x 24 = 576 pair tests at a busy hour | Sees() | keep the cars sorted by lane |
| 4 | Lounge | 46 things, up to 13 guests | 110 for the hands only | skip the guests out of his sight |
| 5 | Bowling lanes | up to 26 steps x 45 pin pairs, only while pins fall | 700 | none needed |
| 6 | Bar | 19 glasses SetOrigin, 6 folk with a picture lookup | hands only | leave a standing glass alone |
| 7 | RoomArt.RunWords | about 70 SetOrigin | none | distance |
| 8 | Gadget machine | 24 SetOrigin | none | only what moves |
| 9 | Arena | the fight, the screens, one FindCVar a tic | half its parts AtBar | read the cvar every 35 tics |
| 10 | Stone | service lookup, handler lookup, one GetInt | none | every 7th tic |
| 11 | Hand board, him on it | 2 lookups with String.Format | none | only when the frame changes |
| 12 | Memory card | 1 lookup with String.Format, about 10 SetOrigin | none | distance |
| 13 | Ambience | one FindCVar a tic (Song) | none | every 8th tic |
Gated already: pool 640, bowling and ski 700, cheer 700, dance 680, stuck 620, caco 900, cat and pinky 640, hockey half rate, chatter 430, poker near only.

By where he stands: at the lanes 1, 2, 7, 11, 12 are all in use and right to run. At the bar 1, 2, 7 and 8 are waste. In the lounge 1, 2, 6, 7, 8 and 12 are waste.

**Actors that could sleep.** Hologram pieces, cards and the route map are already taken off the thinking list (hologram.zs:332 Rest). The toys' furniture and wall signs never are, though they never move. Each costs one short native tick (p_mobj.cpp:3964, the NOINTERACTION path). Rest() in RSQAS_Toy for props that are laid and left is one line a toy; the gain is small.

---
# TABLE 4: SYNC AND SCOPE
| What | Where | Two players |
|---|---|---|
| players[consoleplayer] in play code | toys.zs:629, radio.zs:243-322, memcard.zs, handboard.zs, slots.zs, stone.zs, fallen.zs:122, handler.zs:695, bar.zs:1298, claw.zs:41, gadgetmachine.zs:152, smoke.zs:95 | all behind `multiplayer` (or in a toy, which is). Safe |
| consoleplayer in Bestiary | bestiary.zs:242, 339, 351 | only the local record; `met` is kept for every player. Safe |
| Grips.NetworkProcess | handboard.zs:554 | `shut` differs by machine; only toys read it. Safe while toys are off |
| rsqas_card in play | run.zs, handler.zs, stagecard.zs, gunkiosk.zs, cast.zs | CROSS-9 |
| rsqas_seed, pistolstart, ambush | `server` cvars | safe |
| rsqas_radio, radiovol, screens, ambience, cast, fallen, stats | local cvars | read only in single player paths |
| vr_control_scheme, vr_vunits_per_meter, vr_height_adjust | gunkiosk.zs:51, bar.zs:586, smoke.zs:100 | machine settings; toys only |
| Dice | every Random and frandom names its own stream (rsqastoy, rsqasfx, rsqasamb, rsqasroad, rsqascast, rsqasseed, rsqasambush, rsqashall, rsqasfallen, rsqasrip, rsqasradio, rsqasbuzz, rsqastl) | none in ui code. rsqasseed and rsqasambush are drawn according to the card: CROSS-9. rsqasbuzz decides damage, in an item only the bar gives |
| MSTime | dance.zs | only the dancers' beat, single player |
| ui writing play | none found; ui speaks to play by net events (rsqas_grip, rsqas_new) | safe |
What two players see in the room: the lanes, the boards, the holograms. No toys, no card, no route board.

---
# CHECKED AND FINE
- Two of a hand's keys changing over in one frame (447 to 446, 42 to 56): both events land in the same tic, the hand stays shut.
- A trigger let go while a menu is open: menu.cpp's M_Responder ends in `CallResponder(ev) || !keyup`, so a key-up goes on to the game and reaches Grips.
- `on[32]` in Touched: the highest number in use is 12, so index 25. No overflow.
- Yaw and pitch of the raw hands are put right (+90, minus) in all four readers.
- `Ready(i, false)` does nothing on purpose: one toy's "no" does not cancel another's "yes".
- The word "transient" on fixed arrays is accepted (poster.zs:81-82).
- Arena bets are given back when he leaves (arena.zs:1483 Leave).
- A fresh RSQAS_ToyHands takes its first two samples alike, so a new room starts with no false speed (toys.zs:68).
- Hologram.Simplify: 12 tries at most; its Maps are cleared each round. The poster ink stops at 900 cuts a page and 240 a tic.
- Password: bad letters, wrong length and other maps are refused before the card is touched (pass.zs:44-72).
- Game over: ranking insert and pop keep both lists the same length for the two it shows (name, score).
- The staff roll and its menu twin end by themselves; a missing STAFFROLL.txt gives null and is handled.

# NOT FOLLOWED TO THE END
- Pool, bowling and ski stop stepping beyond their radius; whether a looping roll sound can be left playing then is for their own readers.
- What Avatar's branch avatar-armlayer does with RSQ_HandHold: not read in depth.
