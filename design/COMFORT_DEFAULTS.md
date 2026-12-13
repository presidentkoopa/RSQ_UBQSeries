# Comfortable defaults: what a new player meets (proposal, 2026-12-12)

The owner: "It's a video game. Doom, just in VR, with a bunch of new, potentially overwhelming systems. We need to
understand our default setting for each mod and make them comfortable."

Every mod's defaults were read (CVARINFO, MENUDEF, README, code where unclear) and every on-by-default behaviour sorted
by how it lands on a first-time player. The per-mod reports, with every cvar, default and menu label:
[design/defaults_audit_2026-12-12/](defaults_audit_2026-12-12/). Nothing has changed yet: **this is for the owner to
decide.** Each mod keeps its one identity feature on (listed at the end).

## 1. Must fix (safety and the "nothing touches the camera" rule)

These are not taste. Each needs a code change (no setting exists today):

| What | Where | Proposed fix |
|---|---|---|
| A struck flare's light strobes at ~17 Hz for 0.7 s at the hand: the photosensitive band | Flash and Flare (code literal) | a slower, softer flicker (under 3 Hz) or a single bloom |
| Earning a Score life strobes the whole map grey/white at 1 Hz for 3 s | Glow In The Dark LifeFlash (no cvar) | one grey fade of ~1.5 s |
| The Boss heartbeat pulses every wall at 72 bpm for the whole fight | Glow In The Dark (no cvar) | much shallower beat, and a switch |
| Colourful Hell monsters shake the VR camera (A_Quake up to 20) in Boss fights | RSQ Monsters (vendored set) | no view shake; rumble only (BD22 VR already forces LegenDoom's quakes off for this) |
| Chain barrel blasts shake the camera from the third barrel | RSQ Grenade (on by default) | off by default |
| The Boss landing: ~4.5 s of DarkDoom Black at 5% time | Miniboss rsqmb_bf_dark + GITD DropDark (mode 12 hard-coded) | dim to DarkDoom Lite, not black; rsqmb_bf_dark off by default |
| Screen Blood: a splat locked to your face on every close hit | RSQ Optimization rsqgo_screen (on) | off by default |
| Check in the headset: Saber/ShieldSaw rumble and SlowMo/Miniboss quakes go through A_QuakeEx and rely on QZD sending them to the controllers only | several | confirm the view never shakes; else route to rumble |

## 2. Things that happen to you by themselves

| What | Default now | Proposed |
|---|---|---|
| The first killing hit sends you DOWN (grey world, red fog, map goes red, alarm music, time at 5%) before any Score life | on | keep DOWN (it's SlowMo's), TEACH it in the Training Room; gentler look: rsqsm_down_ddz 0, rsqsm_down_bw_red 0.3 |
| "Slow Me Too": your own movement slows with the world | full | rsqsm_me_ratio 0.5 |
| Slow motion on every Score life earned (ignores the shared cooldown), barrel cues, Heavy Hit (no cooldown) | on | barrel-near cue off, heavy-hit cooldown on, life slow respects the cooldown |
| Whip asks for slow motion on every Wide Swing hit (0.5 s) and Ground Crack (1 s), no Whip switch | on | keep the Crack's; cooldown on the swing's; a Whip on/off row |
| Melee: every landed gun-butt shove gives 1 s of slow motion, no cooldown | on | a cooldown; TEACH |
| The Boss comes uninvited 60 s after the meter fills, from map 1; camping rule at 8 s still | on | no auto-arrival on the first map (or a longer wait); camping 15 s |
| Boss wind-up: a whole-view red fade every 10-20 s | on | its own switch, off by default |
| Gun Bonsai level-up flash: a whole-view tint at 0.8 | on (in Gun Bonsai's own pk3) | off |
| A lit, humming second saber in the off hand from the start, even with a gun (without Tactical Rig) | ubqs_dual_mode 2 | raise it only while the main saber is drawn (code); settings fallback 0 |

## 3. On screen all the time

The top of the view is all HUD out of the box: two Gun Bonsai gauges cycling colour, the Score line with its breathing
label, SlowMo's two bars, the Boss meter, RANK and the Big Boss bar; ammo shows in three places (the wrist card, Gun
Bonsai's row, BD22's status bar).

| What | Proposed |
|---|---|
| Gun Bonsai gauges cycle colour constantly | cycle only while a level-up waits (then it means something) |
| Score's breathing "Score:" label, the shaking combo counter | off |
| Reward bits blink out | fade out |
| Grapple's aim dot draws from the off hand even when Fire Hook isn't bound | only once the key is bound (or off by default) |
| Ammo in three places | one owner decision: which one is the default (the wrist card is the series' own) |

## 4. Gestures and buttons that fire by accident

| What | Proposed |
|---|---|
| **Right stick click fires the Grapple: the same stick you snap turn with** (a hard push clicks it and flings you) | move Fire Hook to modifier + right stick click; Wheel takes the plain click, or the reverse; also being tested on the rig as the owner's "snap turn fires attacks" |
| Double press B randomises the whole world's colours; double press A switches to slot 3 | unbind both doubles |
| Use with a hand on a door holds it instead of opening it | "Use Takes Door" off |
| A carried barrel used as a shield blows up in your hand | harmless to the holder (or opt-in) |
| Letting go of a grenade with a slow hand cooks it in your hand (3 s fuse); your own shots can set off your grenade at 0.75 m | TEACH; fuse 4 s; shooting grenades only in slow motion (rsqgn_shoot_slowmo on) |
| Releasing the trigger mid-swing throws the saber; a brisk forward arm swing throws the ShieldSaw | TEACH (they're the mods' throws) |
| Turned shots "Mirror Swing" pick up walking and snap turns (looks random) | ShieldSaw deflect mode 1 (where you look) |
| Melee's punch whoosh plays on any 2 m/s swing, empty or not; the shove's swing sound plays before checking reach | sound only on a real punch / a shove in reach |
| Tactical Rig: Use with the arm down at the hip holsters the gun; Use at the chest pocket draws a cigarette that then takes over Use | TEACH both |
| Gun Bonsai level-up screen: Back refuses the level and loses its XP | Back closes without choosing (code) |
| Boss kiosk: alt fire on an offer spends a Score life (LUCKY) with no confirm | a confirm (code) |
| ShieldSaw: Start With Shield is on but its draw key is unbound | bind it in RSQoopaControls, or TEACH |

## 5. Difficulty and pacing

| What | Proposed |
|---|---|
| BD22 VR True Bullets fly 80 units a tic: shots miss moving targets at range | sv_rsq_round_speed 240, sv_rsq_tb_spacing 24 (same dot count) |
| Flashlight battery 3 minutes; two flares, no refill | Never Drains (or 6 min); Refill Each Level on |
| Glow In The Dark base darkness: Dismal (light x0.625) | Murky (x0.75) |
| A carried barrel slows the stick hard | Half Speed Mass 240 (barrel at ~80%) |

## 6. Teach in the Training Room (keep as they are)

DOWN and getting up; the Boss meter and calling the fight; colour tiers (Cyan's slow, FireBlu's death blast); monster
rounds can be dodged; the reload gesture (point down and shoot); punching switches, lifting doors; grenade cooking;
Double Jump Always and Force Jump; the saber and shield throws; the grenade arc of the laser; a corpse rising
(Graveyard's Bones Bridge).

## 7. One switch for all of it?

Proposal: a top row in Radiant Silvergun Options, **Experience**, with three choices that set the rows above in one go:

- **Arcade** (the new default): sections 1-5 applied.
- **Full Brutal**: today's defaults (everything on, as the owner plays).
- **Custom**: shown when anything has been changed by hand.

Every mod still loads alone: the row sets each loaded mod's cvars by name; a mod not loaded is skipped.

## Housekeeping found on the way

- No MENUDEF has a PRESETS block any more, and tools/rsmenu/presets.py can't run (it names cvars that no longer exist:
  ubqs_glow_quality, rsqdg_throw_scale, ...). Either retire it or rebuild it around the Experience row.
- Score's position presets: "Large" equals the default; "Top Right" (50/13) is the top centre.
- Melee's README still describes the barrel target ring and buzz removed on 11-28.
- VisualRewards' CVARINFO says the light-green ammo bit is one in three; the code says one in five.
- Optimization's platform default is PC, which is right: the series is built for PCVR (the audit suggested Quest; not
  taken).

## Identity features (stay on whatever is chosen)

Melee's punch reader with Arcade impact · Distance Grab's palm-out flick pull · Tactical Rig's holsters and rings ·
Grenade's pin by hand or teeth and the thrown grenade · Controls' RSQoopaControls offer and How To Play · Wheel's card
ring with time frozen · Saber's real-swing cuts and blocks · ShieldSaw's block, turn and disc throw · Whip's Wide Swing ·
Grapple's hook, fly, kick, chain · Flash and Flare's chest flare · Laser Sight's dot · Score's line, bonus rows and life
bar · SlowMo's wrist cross · Miniboss's earned Boss fight · Visual Rewards' damage numbers and HP bars, reward bits ·
Gun Cards' wrist card · Gun Bonsai's per-hand gauges · Monsters' colour ladder · Optimization's gore takeover · Glow In
The Dark's coloured glow · Graveyard's gravestones · BD22 VR's hands and hand reloads.

## Owner decisions, 2026-12-12 (second round)
- **One standard set of defaults.** No Experience row, no Arcade preset. Players are assumed to be veteran VR players with strong legs who need no comfort options. The §2–5 items stay as they are.
- Right stick DOWN keeps the Brutal Doom kick (a sloppy snap may kick; accepted).
- Already approved and done (commit 04771d3e4): flare strike strobe, camera shakes → rumble, Boss landing dims to Lite instead of black.
