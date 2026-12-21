# Whip: code read

Read at commit `ce4990fd7327ddd8bf6c271abfaea374e68d5136` (branch `structure-lane`), 2026-12-21. Read only: nothing was built, run or changed. Files without a folder are in `Whip/zscript/rsqwp/`.

## The short version, for the owner

**What it costs today.** Next to nothing while it hangs at your hip. In the hand it is one of the dearest single things in the series: an earlier note has **1.02 to 1.08 ms a tic for two whips** (`Whip/HANDOFF.md:361`), so about half a millisecond for the one whip you can hold now. That was measured before the whip was simplified, and not again since.

**Where it goes.** The thong is 25 links, and it is worked out sixteen times each tic, as you asked ("Length = MIT's exactly"). Then up to 25 line traces against walls, then 26 models placed.

**The way to make it fast, with the same whip:**

1. **Do nothing while it hangs still.** After about a second of quiet the whip coils up and only four links hang loose. It still runs all sixteen rounds, all traces and all placing, every tic.
2. **Trace only links that could reach something.** One look round the hand tells whether any wall is near.
3. **Clear out what the toned-down whip left behind.** 69 of its 82 settings are read by nothing, and it keeps a record nobody asks for.

**Your calls:**

| # | Question | What you gain | What changes for you | My advice |
|---|---|---|---|---|
| 1 | Let the coiled, still whip sleep? | Most of its cost while you walk and look around | Nothing you can see: it wakes the tic the hand or body moves | Yes |
| 2 | Sixteen rounds a tic, or eight, with the whip in motion? | About half of the simulation | The crack's path is a little softer; "exactly MIT" is then not exact | Leave it at sixteen unless 1 and 2 above are not enough |
| 3 | Delete the 69 dead settings? | A clean settings list | Nothing | Yes |

## 1. What it does for the player

A real whip that follows your hand. Swing it wide and level and everyone in front of you takes a lash and stumbles. Flick it hard at the floor and the crack throws them in the air. It lives in the hand you chose and coils itself when you leave it alone.

## 2. Features

`Whip/README.md:9-37` has every row for the player.

| # | What | Where | Settings (default) | Your words |
|---|---|---|---|---|
| 1 | The whip as a weapon in slot 1 | whip.zs:292-306, weapon.zs:28-100 | Whip on; in slot 1 on | "whip is a weapon" |
| 2 | The thong: 25 links, coil, wind-up | whip.zs:541-660, whip.zs:683-731, whip.zs:938-1156 | Hand on the Handle on | "we hold it coiled ... shorten the length of it and extend it during the attack"; "Length = MIT's exactly" |
| 3 | Never through walls | whip.zs:733-890, whip.zs:1189-1270 | none | "it sticks into geometry and wiggles like hell" |
| 4 | Wide Swing | lash.zs:179-231 | fixed numbers | "a nearly 120 arc"; "damage + knockback + slomo" |
| 5 | Ground Crack | lash.zs:232-340, whip.zs:1279-1326 | fixed numbers | "if i crack down to the ground the impact sends out a shockwave" |
| 6 | Quiet on snap turns | lash.zs:118-173 | none | "snap turn still fires attacks when snap-turning rapidly" |
| 7 | One whip, in the chosen hand | whip.zs:904-929 | Whip In: main hand | "need option: Whip in: Mainhand / Offhand" |
| 8 | At the hip without the Rig | hip.zs:38-70 | Show Whip on | "Give them a spot without the Rig" |
| 9 | A barrel in the way is handed to Melee | lash.zs:98-103 | none | |

## 3. Every setting

| Setting | Kind | Default | Menu row (range) | Read by | Other mods |
|---|---|---|---|---|---|
| `rsqwp_on` | nosave bool | true | Whip | KEYCONF.txt:9, weapon.zs:37, whip.zs:295 (+1) | - |
| `rsqwp_style` | nosave int | 1 | none | **nothing** | - |
| `rsqwp_whip_mode` | nosave int | 0 | none | **nothing** | - |
| `rsqwp_whip_aim` | nosave int | 1 | none | **nothing** | - |
| `rsqwp_whip_crack` | nosave float | 20 | none | **nothing** | - |
| `rsqwp_whip_assist` | nosave float | 40 | none | **nothing** | - |
| `rsqwp_whip_damage` | nosave int | 12 | none | **nothing** | - |
| `rsqwp_whip_hardcrit` | nosave bool | true | none | **nothing** | - |
| `rsqwp_whip_stunhold` | nosave bool | true | none | **nothing** | - |
| `rsqwp_lockwhip` | nosave bool | true | none | **nothing** | - |
| `rsqwp_whip_wrap` | nosave bool | false | none | **nothing** | - |
| `rsqwp_whip_pull` | nosave bool | false | none | **nothing** | - |
| `rsqwp_whip_stun` | nosave bool | true | none | **nothing** | - |
| `rsqwp_rope_jump` | nosave bool | true | none | **nothing** | - |
| `rsqwp_lock_goldcrack` | nosave bool | true | none | **nothing** | - |
| `rsqwp_rope_fire` | nosave bool | true | none | **nothing** | - |
| `rsqwp_whip_snag` | nosave bool | true | none | **nothing** | - |
| `rsqwp_whip_above` | nosave float | 16 | none | **nothing** | - |
| `rsqwp_swing` | nosave bool | true | none | **nothing** | - |
| `rsqwp_target_reach` | nosave float | 20 | none | **nothing** | - |
| `rsqwp_whip_first` | nosave bool | true | none | **nothing** | - |
| `rsqwp_swing_ohfire` | nosave bool | true | none | **nothing** | - |
| `rsqwp_swing_beamwins` | nosave bool | true | none | **nothing** | - |
| `rsqwp_swing_offfree` | nosave bool | true | none | **nothing** | - |
| `rsqwp_swing_grip` | nosave bool | true | none | **nothing** | - |
| `rsqwp_swing_jump` | nosave bool | true | none | **nothing** | - |
| `rsqwp_swing_jumplift` | nosave float | 10 | none | **nothing** | - |
| `rsqwp_swing_jumppush` | nosave float | 8 | none | **nothing** | - |
| `rsqwp_swing_assist` | nosave bool | true | none | **nothing** | - |
| `rsqwp_swing_assistlift` | nosave float | 8 | none | **nothing** | - |
| `rsqwp_swing_assistspeed` | nosave float | 10 | none | **nothing** | - |
| `rsqwp_whip_lines` | nosave bool | true | none | **nothing** | - |
| `rsqwp_whip_fetch` | nosave bool | true | none | **nothing** | - |
| `rsqwp_whip_leash` | nosave bool | true | none | **nothing** | - |
| `rsqwp_indy` | nosave bool | true | none | **nothing** | - |
| `rsqwp_whip_weapon` | nosave bool | true | Whip in Slot 1 | KEYCONF.txt:9, whip.zs:295 | - |
| `rsqwp_whip_hand` | user int | 0 | Whip In | KEYCONF.txt:9, whip.zs:912 | TacticalRig |
| `rsqwp_hand_handle` | user int | 1 | Hand on the Handle | KEYCONF.txt:9, whip.zs:265 | - |
| `rsqwp_show` | user bool | true | Show Whip | KEYCONF.txt:9, hip.zs:49 | TacticalRig |
| `rsqwp_handtest` | nosave noarchive bool | false | none | whip.zs:1397 | - |
| `rsqwp_whip_light` | nosave float | 400 | none | **nothing** | - |
| `rsqwp_whip_heavy` | nosave float | 1000 | none | **nothing** | - |
| `rsqwp_whip_lasso` | nosave bool | true | none | **nothing** | - |
| `rsqwp_lasso_test` | nosave noarchive int | 0 | none | **nothing** | - |
| `rsqwp_lasso_reach` | nosave float | 0.30 | none | **nothing** | - |
| `rsqwp_keys_main` | user string | "446" | none | **nothing** | - |
| `rsqwp_keys_off` | user string | "443 436" | none | **nothing** | - |
| `rsqwp_whip_hardcrack` | nosave float | 43 | none | **nothing** | - |
| `rsqwp_whip_crackknock` | nosave bool | false | none | **nothing** | - |
| `rsqwp_whip_flail` | nosave bool | true | none | **nothing** | - |
| `rsqwp_whip_fireball` | nosave bool | false | none | **nothing** | - |
| `rsqwp_whip_hitstop` | nosave bool | false | none | **nothing** | - |
| `rsqwp_whip_marklock` | nosave bool | true | none | **nothing** | - |
| `rsqwp_whip_yankgrace` | nosave bool | true | none | **nothing** | - |
| `rsqwp_whip_fireball_knock` | nosave int | 0 | none | **nothing** | - |
| `rsqwp_whip_bend` | nosave float | 1.0 | Stiffness (0.25 to 4.0) | KEYCONF.txt:9, whip.zs:960 | - |
| `rsqwp_whip_bend_damp` | nosave float | 1.0 | Damping (0.0 to 4.0) | KEYCONF.txt:9, whip.zs:962 | - |
| `rsqwp_whip_drag` | nosave float | 1.0 | Air Drag (0.0 to 4.0) | KEYCONF.txt:9, whip.zs:969 | - |
| `rsqwp_whip_smooth` | nosave float | 0.8 | Hand Smoothing (0.0 to 2.0) | KEYCONF.txt:9, whip.zs:338 (+1) | - |
| `rsqwp_reel_climb` | nosave float | 3 | none | **nothing** | - |
| `rsqwp_min_len` | nosave float | 32 | none | **nothing** | - |
| `rsqwp_max_speed` | nosave float | 30 | none | **nothing** | - |
| `rsqwp_pump` | nosave float | 0.25 | none | **nothing** | - |
| `rsqwp_arm_pump` | nosave float | 0.12 | none | **nothing** | - |
| `rsqwp_drag` | nosave float | 0.002 | none | **nothing** | - |
| `rsqwp_rope_friction` | nosave float | 0.025 | none | **nothing** | - |
| `rsqwp_attach` | nosave float | 0.6 | none | **nothing** | - |
| `rsqwp_hop` | nosave float | 6 | none | **nothing** | - |
| `rsqwp_mantle` | nosave bool | true | none | **nothing** | - |
| `rsqwp_carry` | nosave bool | true | none | **nothing** | - |
| `rsqwp_rope_width` | nosave float | 1.0 | Thickness (0.2 to 2.0) | KEYCONF.txt:9, whip.zs:1379 | - |
| `rsqwp_rope_segs` | nosave int | 12 | none | **nothing** | - |
| `rsqwp_climb` | nosave int | 1 | none | **nothing** | - |
| `rsqwp_climb_free_only` | nosave bool | true | none | **nothing** | - |
| `rsqwp_grab_reach` | nosave float | 16 | none | **nothing** | - |
| `rsqwp_climb_cap` | nosave float | 8 | none | **nothing** | - |
| `rsqwp_grab_dg` | nosave bool | true | none | **nothing** | - |
| `rsqwp_touch` | nosave bool | true | none | **nothing** | - |
| `rsqwp_slide_speed` | nosave float | 10 | none | **nothing** | - |
| `rsqwp_slide_gap` | nosave float | 16 | none | **nothing** | - |
| `rsqwp_retract_speed` | nosave float | 64 | none | **nothing** | - |
| `rsqwp_debug` | nosave int | 0 | Debug Log | KEYCONF.txt:9, lash.zs:229 (+2), whip.zs:182 (+13) | - |

## 4. What others rely on

- **`RSQWP_WhipWeapon`** and **`RSQWP_Stowed`**: Tactical Rig's whip holster and Wheel.
- **`RSQWP_Service`** (service.zs:25-33): **nobody asks it anything any more.** Score stopped on 2026-11-27 and says so (`Score/zscript/rsscore/svc.zs:13`).
- **`RSQTHP_MarkerWhip`** (whip.zs:1481-1488): asked by Visual Rewards for each bar; the answer is always 0.
- Score knows the Wide Swing by its damage type, `Whip` (whip.zs:1341), and the Ground Crack by a touch the whip sends (lash.zs:321).

**What it asks of others:** SlowMo (half a second or a second on a hit), Melee (barrels), Score, Tactical Rig (is it drawing the whip), Gun Bonsai VR (its damage).

## 5. What runs when

| When | What | Where | Mark |
|---|---|---|---|
| Every tic, whip in hand | Thong: 16 rounds of up to 25 loose links: move, bend, two passes of length, floors and walls | whip.zs:938-1156 | Only while something moves |
| Every tic, whip in hand | A trace for each link that moved over half a unit; floor and ceiling for all | whip.zs:1189-1270 | Only near walls |
| Every tic, whip in hand | 26 models placed | whip.zs:1376-1408 | Only links that moved |
| Every picture drawn, whip out | Two events, one a hand | whip.zs:401-421 | Once a tic is what the script can use |
| Every tic, always, whip or not | Turns kept; the bag searched for the whip; the hip display searched again | whip.zs:435-479, whip.zs:904-920, hip.zs:38-70 | Only with the whip carried, once |
| Every tic, always | It times itself, two clock reads, more with the whip out | whip.zs:273-286 | Only with the debug view on |
| Every 35 tics | Gives the whip if you have none | whip.zs:295-306 | Fine |
| Every 35 tics | Clears a record nobody reads | service.zs:96-99 | Out |

**What was measured** (earlier notes, not this read): two whips 0.79 to 0.92 ms a tic before the coil was added, 1.02 to 1.08 after (`Whip/HANDOFF.md:361`). Under 0.3% of game logic time in the series' fight test; whether a whip was in hand there is not written down.

**What was already listed for this mod** (`TestRig/proftool/DECISIONS_2026-11-27.md:43-44`): 20, the lock-on mark, is moot: that move is gone. 21, the sound carriers living 90 tics: still so (whip.zs:1450-1452).

## 6. Against the engine

**Does it right:** the links are plain models kept and moved, never respawned; one tracer is kept (whip.zs:1328-1332); hits are looked for only when a move is recognized, never each tic.

**By hand, and must be:** the engine has no rope. The sums are its own.

**Slower than it need be in script:** each link's place is read and written through a long shared list, `wp[o + k]`, dozens of times a round. Copying the 26 places into local values for the tic, and back once, gives the same result.

No tinted sprites: this mod plays no part in the gray voxels.

## 7. Faults found

1. **A sleeping whip is never let sleep** (section 5). After 30 quiet tics it is coiled (whip.zs:620-627) and still pays the full price.
2. **69 settings do nothing**, nearly all marked RETIRED in `Whip/CVARINFO.txt`.
3. **The service, its record and the marker answer nobody** (section 4).
4. **The README and the shipped defaults agree on every row checked.**

## 8. How to rebuild it

**The shape.** *Weapon* (hold, hand, slot), *thong* (coil, simulation, walls, drawing), *moves* (two), *hip*. The thong has three states: away, asleep, awake.

| # | Step | Gain | Measured or expected | Look or play |
|---|---|---|---|---|
| 1 | **Asleep when coiled and quiet** (your call 1): the coil is carried with the hand as one piece; the four loose links are kept as they hang. Wakes when the hand or body moves | Most of the half millisecond, most of the time | Expected; the tic's timer in the mod can show it | None |
| 2 | **Walls by neighborhood**: gather the lines near the whip once a tic, skip the traces if there are none | Up to 25 traces a tic in the open | Expected | None |
| 3 | **Local copies in the simulation** | A good part of what is left | Expected; compare link by link with the old one | None |
| 4 | **One event a tic for both hands** | At 90 pictures a second, 180 events a second become 35 | Counted | None |
| 5 | **Dead things out** (your call 3): 69 settings, the service, its record, the marker | Lines and a search a second | Counted | None |

**Risks**

- The rope's stability was won over many rounds. Keep the numbers; the rig's own probe (`Whip/tools/rigtest/`) can compare old and new.
- The marker class name is asked for by Visual Rewards by a name pattern; take it out there and here together.

**Start-up weight**

| | |
|---|---|
| Script lines | 3,587 |
| Classes | 30 |
| Models, pictures | 5 (0.13 MB), 15 (0.35 MB) |
| Settings | 82, of which 13 are read |

**What a rebuild must not lose:** neither move starts from a snap, stick or head turn, or within 8 tics after one; the thong never hurts by touch; friends are left alone; the whip is not switched to when given; the thong is gone at once when you switch away.

## 9. Not known, and the one test

- What one whip costs today. The mod can tell: with `rsqwp_debug 3` it prints its own time every 70 tics (whip.zs:279-283).
- **The one test:** that line, once coiled and still, once in a swing beside a wall.

## 10. Parked for 3.0 on REMA (online play)

Not for now. The hand's place already travels as events each frame, which is far more than a network wants; step 4 is also the first step there.
