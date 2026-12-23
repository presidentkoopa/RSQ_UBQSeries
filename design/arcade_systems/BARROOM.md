# THE BAR AND THE ARENA, second layout. Owner, 2026-12-23 01:46, verbatim:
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
