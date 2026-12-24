# HEIGHTS: THE ENGINE SQUASHES EVERY MODEL (2026-12-24 08:17, his: "drinks hover over the bar counter")
models.cpp divides a mesh's heights by 1.2. A mesh top at 31 stands at map height 25.8. Two right ways: `Scale 1 1 1.2` in its MODELDEF block (the bar, the lounge's furniture, pool and hockey tables, claw,
vendor, kiosk, bench, bucket, nut bowl), or the script divides by 1.2 (bowling, ski ball, poker, the knife switch). Never neither. Proof: `python3 tools/arcade/roomview/seated.py`.
`room.py view` multiplies by 1.2 itself and so NEVER SHOWS this mistake.

# READ THIS FIRST: HIS OWN PLAN, 2026-12-24 07:24. Where anything below differs, this is right
His layout, saved as he left it: `tools/arcade/floorplan/his_layout_2026-12-24.json` (the plan he drags: `tools/arcade/floorplan/index.html`).
- **The arena** (`room_arena.py`, `arena.zs`): round (996,20), radius 536 (was 336 round (792,20)); twenty rows (were ten), out to 1102, cut off at x 1556 where the road outside begins. It lies under
  the bar AND the lounge. Sky 460. Fighters meet at (996,-215). Seated 120, eyes 130 at most.
- **Glass over the ring**: bar x 584..1124; lounge 1146..1236, 1246..1364, 1374..1470. The betting board hangs west of the bar's, (522,37), facing north.
- **The two TVs** (`arena.zs` Hung, `room_lounge.py` screen()): lounge west wall (1136,310); bowling room north wall (760,540) (he put it at 746: the round corner begins at 710). Foot 80, head 136. None in the bar.
- **Moved**: tombstone (402,204) facing 225; knife switch west wall (-447.6,204); gadget machine x 162; poker (472,166) in a niche cut in the pillar; snake plant (-318,-240); bulldog y 174.
- **Out**: the punching bag (toys.zs, one line brings it back). **Fewer by the pool**: the pool's watcher and the window's stand at the lounge's glass now, one guest in the booths, not two.
- The nut bowl stays on the bar: the plan showed it on the break room's floor by the assistant's mistake.

# THE BAR, THE LOUNGE, THE BOWLING ROOM, THE WINDOW AND THE ARENA
**The new rooms (2026-12-23, his two plans side by side) are at the end of this file; where the older part differs, the end is right.** The bar room's east wall is gone, its north
wall has a door, the ceilings are black at 400. `python3 tools/arcade/roomview/room.py check` proves the map; `top` and `view` draw it.

# The bar and the arena, second layout. Owner, 2026-12-23 01:46, verbatim:
"i love the arena idea but it is super tiny and i don't know why those screens are for, it's not like these fighters are watching themselves? and we place bets with
the bartender? or is there a screen on the wall of the bar? move these displays, widen the arena, make it half octoagon off the bar, large, across from the bar so
the abrtender and customers can watch, with the crowd on the opposing side going up into darkness, i really do love this it just needs more space to breathe."
and 01:31: "it needs to be clsoed off at one end, maybe bigger, or maybe not. as long as you can get a bartender back there and a few weirdos hanging out, im happy."

All in map units, map heights. North is +y. BOTH LANES USE EXACTLY THESE NUMBERS.
## The bar room  (floor 0, ceiling 192, carpet)
- x 448..1136, y 36..248. Mouth to the break room in its west wall (x 448): y 40..150, 128 high. The corner x 448..488, y 150..248 is a solid pillar: the counter's
  closed end runs into it.
- THE COUNTER is turned a quarter: bar.md3 at (620,170), angle 90. The bartender's side is NORTH, customers sit SOUTH of it facing north.
  Counter top z 31, y 158..182, x 488 (closed, in the pillar) .. 740 (round, open: the bartender's way round, x 740..766 kept from the player).
  Bartender's lane y 186..226. Back cupboard y 226..247, back panel to z 118 on the north wall (two lit ovals of bottles at x 544 and 696, a big neon star between).
  From the old layout: old (520+dx,166+dy) is now (620-dy,170+dx); the counter is longer, so along it use the numbers here.
- STOOLS (six, angle 90): x 525,561,597,633,669,705 at y 140. REGISTER (510,172) angle 90, screen facing south. TAPS at x 620 (tower y 174).
  Thirteen GLASSES along the counter's front, y 164, x from 536 to 728 in steps of 16, clear of the betting coasters below.
- BOOTHS (booth.md3, faces +y at angle 0) at (830,72), (910,72), (990,72), angle 180: they face the window; a RSQAS_PropSide in front of each at y 48.
- Lounge end: RSQAS_PropArcade (1060,176) with chairs at (1026,176) facing +x and (1094,176) facing -x; lava lamp (784,230); monstera (1112,226); cactus (1112,60);
  snake plants (508,58... only if clear of the mouth) and (872,234); arc lamp (960,238) leaning south over a couch at (960,214)?? couch faces south: (960,222) angle 180.
- Walkway: y 80..126 from the mouth to the east wall stays clear.
## The window: the bar room's whole south side, x 460..1124, y 20..36, sill z 16, top z 150, as few posts as it can have (glass; shots stopped both ways).
## The arena
- HALF AN OCTAGON: centre (792,20), radius 336, its flat side on the window. Corners (456,20) (554,-218) (792,-316) (1030,-218) (1128,20). Floor z -40 (seen from above a
  little, over the counter and the customers' heads), ceiling high and black. A proper fighting ring's floor: rings of neon tube following the octagon, a star in the middle.
- West side (456,20)-(554,-218): a wall with the RED gate, a tunnel of red light he comes out of. East side: the BLUE gate. Winner stays in the ring for his cheer.
- THE STANDS on the two southern sides, following the octagon, ten rows (28 back, 14 up), first rail bright, last rows black but for eyes: out to radius 620.
  Nothing may reach x < 448 where y > -270, nor x < 130 at all.
- The old pit, its window in the break room's east wall, its two pads there and its posts all go. That wall closes and gets the room's own ribs and lamps back.
## Screens: only where someone would watch them: ON THE BAR'S NORTH WALL over the bottles, for the ones on the stools with their backs to the fight.
- camera 1: x 520..616, camera 2: x 624..720, z 124..180, y 247 facing south. Between fights: the last knockout, static. The old three screens go.
- THE BOARD (his picture: PLACE YOUR BETS) on the north wall east of the bar, x 756..856? if the lava lamp is in its way it moves; z 40..118.
## Bets are laid WITH THE BARTENDER: two glowing coasters on the counter, red (608,162) and blue (632,162), z 31.3, stakes standing on them as piles of coins that grow; a palm on a
coaster adds the same stake the pads did. He comes over when a hand is on one, sweeps the coins up when betting closes, and pays the winnings out in coins on the counter
(they go to the player when touched, or by themselves after a few seconds). No words needed beyond those waiting.
## POOL (owner 01:47: "find us a pool table, lol, and model us a pool cue and balls, try to get us a pool game, ONLY IF YOU THINK YOU CAN PROGRAM A 3d CUE to move by itself as if
it is held by one of our 2d monsters so we can get a game going"). Table centre (880,152), its long way east-west; 47 clear all round (x 793..967, y 82..222): nothing else stands there.
- So: the arc lamp and the couch under it move to x 1014 (lamp (1014,240), couch (1014,222) angle 180); the arcade table to (1084,160), its chairs at (1050,160) and (1118,160).
- pool.md3: origin the bed's middle on the floor, long way x. Playing field x +-33.2, y +-16.6 (cushion noses), bed map z 22.1, rail tops 23.4, outer edge +-39.4 by +-22.8.
  Pockets: corners (+-33.6,+-17.0), sides (0,+-17.9), a ball drops inside 2.1 of one. Balls radius 1.05. A lamp of its own over it (poollamp.md3) hangs at map z 66..76.
- poolcue.md3: the TIP is its origin, the butt 49 behind at -x: actor angle and pitch are the shot's (USEACTORPITCH, CORRECTPIXELSTRETCH); held at 34..44 behind the tip. Frame A.
  poolrack.md3: a rack of cues for the wall at (880,246). Origin on the wall, floor height 0.
- poolball.md3, sixteen skins: RSQAS_PropBall0 (white) .. RSQAS_PropBall15, frame A, origin the ball's middle, USEACTORPITCH USEACTORROLL CORRECTPIXELSTRETCH.
- Classes: RSQAS_PropPool, RSQAS_PropPoolLamp, RSQAS_PropCue, RSQAS_PropCue2 (his: another color), RSQAS_PropCueRack, RSQAS_PropBall0..15 (declare them in pool.zs).

# THE LOUNGE, THE BOWLING ROOM, THE WINDOW (2026-12-23)
Owner 12:42: "this lounge is outstanding. don't be afraid to have fun with rounded corners or more detail, it is a small room packed with detail so hopefully performance stays
good. no combat in there, well, just the duel". 12:52: "maybe we can have a window looking out over a neon highway (don't use that craoppy synthwave sun i've seen it a million
ties) with a window and light spilling in at different iems of the day during the players run". 13:09: "i said use my voxel cars from my Highway 95 repo, check credits".
Walls: tools/arcade/room_lounge.py. Furniture: lounge.zs (its table is the one place to move a thing). Window, road, cars, hanging lamps: window.zs, tools/arcade/highway.py.
## What changed in the bar room (x 452..1136, y 36..248)
- No east wall: open to the lounge from y 36 to 248. No fan can hang at (1130,190) any more; free wall for one: (1098,244), facing south, over the couch.
- The door to the bowling room: north wall, x 985..1060, y 248..264, 112 high. Clear in front of it.
- Couch (1100,232) angle 180 and its arc lamp (1152,236): they stood at (1014,222), where the door is. Snake plant (968,236) as it was. Lava lamp (784,230) as it was.
- Gone from here to the lounge: the table game, the jukebox and its four, the monstera, the cactus.
- Ceilings, here and in the break room: a cornice along the walls (bar 192 and 204, break room 224 and 236), black at 400 from 18 (20) out. The green, the red, the purple and the
  hidden hallway have black walls, floor and ceiling in their last two bays.
## The lounge (x 1136..1560, y 36..430, floor 0, carpet, light 168, sector tag 22)
- Corners: SE round 90; NE an ellipse 110 along the north wall, 56 along the east (a round 120 would run into the window); NW round 34.
- From the wall in: a chair rail 3 deep, 34 high; a step to 6, 3 high; a line of light to 7.5. Cornice 144 and 156. The tube in the wall 98..114, not where a pilaster, the window or
  the fan (x 1352..1420) is. Pilasters: south x 1136, 1236, 1364; east y 129, 361; north x 1434, 1344; west y 330, 248.
- The round floor, middle (1448,250): kerb from radius 103 to 96, 4 high, the ring of light 100..96; inside it the floor is 0 again. Table there; couches (1448,184) 0,
  (1514,250) 90, (1448,316) 180; chairs (1389,216) -60 and (1389,284) -120 (a little wider apart than the plan: else nobody could walk in between).
- Table game (1196,92), chairs 34 each side. Jukebox (1536,96) angle 90. Booths (1330,72) (1410,72) angle 180, tables at y 48. Arc lamp (1530,330) 140, lava lamp (1380,406),
  monstera (1476,408), snake plant (1162,392), cactus (1156,60).
- Ski ball: a recess x 1176..1344, y 430..560, ceiling 128 (122 over its first 4). Alleys' middles x 1200 1240 1280 1320, fronts y 432.
## The bowling room (x 640..1112, y 264..1092, floor 0)
- The lounge end: carpet to y 470 (540 west of x 846). Corners SW and NW round 70, SE round 46. The same rail, step, line, cornice and tube. No tube at the fan (east wall, y 318..382).
- Table (738,400); couches (738,340) 0, (738,462) 180, (674,400) -90; chairs (800,370) 75, (800,432) 105; arc lamp (690,496) 205; lava lamp (800,506); monstera (690,306); by the door
  a small table (862,300) with chairs (896,292) and (830,292); snake plant (1088,288).
- The lanes: x 846..1112, y 470..1092, all black, a line of light at y 470..472, a tube in each side wall that ends in the dark at y 1000. Lanes' middles x 884 936 1020 1072, foul line y 484,
  head pins y 1030, ball return x 978, y 420..478. The pit: y 1064..1092, 24 deep.
## The window: east wall x 1560, y 140..360, z 20..118
- Steel frame, two bars (y 211..215, 285..289), glass x 1563..1567 (rectmap's `glass`: nothing goes through). Tags: 20 the haze outside, 21 the strip against the glass, 23 the rails' tubes.
- The deck: x 1644..2460 at z -74, y -3500..4000. Lanes' middles x 1732 1852 1972 (south) and 2132 2252 2372 (north), median 2044..2060. Ground at -640, haze to x 5200.
- The hour is the run's: before map 1 dawn, 2 morning, 3 afternoon, 4 dusk, 5 night (window.zs, the tables Haze to Strong; highway.py SKY, SUN, FALL).
- **HIS TO DESIGN, not built: what stands round the road.** One place in each: room_lounge.py `beyond()`, window.zs `Beyond()`.
## Lamps that hang out of the dark (window.zs LampX ..; the lights: room_lounge.py PENDANTS)
Break room (-380,-125) (330,-212) (330,95) (-330,80); bar (556,170) (620,170) (684,170); lounge (1196,92) (1448,250) (1260,372) (1370,98); bowling (738,400) (863,330) (1004,404).
