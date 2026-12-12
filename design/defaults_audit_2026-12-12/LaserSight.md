# RSQ Laser Sight: defaults audit

Sources: LaserSight/CVARINFO.txt, MENUDEF.txt, README.md. Menu: RSQ Laser Sight. Main page: Laser Sight, Main Hand, Off
Hand; Look (Show Beam, Show Dot, Dot Size); Targets (Target Lock, Headshot Reaction); Extras (Grenade Arc, Show Range).
Test and Debug holds the rest. The MENUDEF has no preset rows. The LaserSight block in presets.py still matches real
cvars.

**Identity feature, must stay on:** the dot where your gun will hit (rsqls_on 1, rsqls_pointer 1). On a measured gun
there is also a beam.

## What a brand-new player meets
Every gun in either hand shows a dot. Measured guns (BD22 VR, WoS/GNRC sets) also get a beam: red on the main hand,
green on the off hand. QuestZDoom's own M8F laser is quietly held off and restored later.

### A. On screen / in the world all the time
| Item | Cvar = default (menu) | How it lands | Rec |
|---|---|---|---|
| Dot on surfaces with bloom and a real coloured light | rsqls_pointer 1, rsqls_glow 3 (Dot Glow: Both), rsqls_spot_size 1 | The core. The real light on surfaces is a nice touch | KEEP |
| Beam from the muzzle, fading over 3 m, 35% in daylight | rsqls_beam 1, rsqls_beam_len 3, rsqls_beam_a 0.8, rsqls_beam_daylight 0.35 | Readable, not overbearing | KEEP |
| Both hands lasered | rsqls_main 1, rsqls_off 1 | Two-gun players get two colours. A saber, shield or flare in the off hand shows nothing (melee rule) | KEEP |
| Target lock: the dot swells 12% at 2.2 Hz on hostiles, beam 1.35x brighter | rsqls_lock 1 (Target Lock) | Satisfying, low key | KEEP |
| Grenade arc: after the first launcher shot, the beam bends and 24 dots show the path | rsqls_arc 1, rsqls_arc_beam 1 | Appears mid-game with no warning ("why is my beam bent?") | TEACH |
| Dot swims on liquids, glints on metal | rsqls_surface 1 | Subtle | KEEP |
| Range readout, spread ring, headshot pulse, colour cycle | rsqls_readout 0, rsqls_spread 0, rsqls_head 0, rsqls_cycle 0 | Already off | KEEP off |

### B. Happens to you by itself
| Item | Cvar = default | How it lands | Rec |
|---|---|---|---|
| Laser hides while pointing > 55 deg down, during a weapon switch, during a watch check (Gun Cards) | rsqls_lower_deg 55 | Good: no lasers at your feet | KEEP |
| M8F laser switch held at 0 | rsqls_m8f_was | Invisible and restored | KEEP |

### C. Gestures
None. The mod reads no gesture.

### D. VR comfort
| Item | Cvar = default | How it lands | Rec |
|---|---|---|---|
| Lock pulse 2.2 Hz, 12% | rsqls_lock_rate 2.2 | Fine | KEEP |
| Headshot Pulse Rate slider goes up to 20 Hz (off by default, 4 Hz when on) | rsqls_head_pulse_hz 4, range 0.5-20 | A 15-20 Hz colour strobe sits in the photosensitive band | SOFTEN the menu range: cap at 8 Hz |
| Dot light moves with the hand | rsqls_glow 3 | A moving coloured light on nearby walls. Mild | KEEP |
| Possible duplicate: Grapple's cyan Aim Dot on the same off hand | (Grapple) | Two dots from one hand | See Grapple.md |

### E. Difficulty
| Item | How it lands | Rec |
|---|---|---|
| Pure aim aid, no damage numbers. Target lock tells you a monster is under the dot | Makes the game easier, which suits arcade | KEEP |
