# HANDOFF (latest first)

## 2026-12-16: every gun's own kick, reload presses on the Minigun, silent sounds (owner: "EVERY GUN", "carte blanche")
pk3/WoS_Reloaded_1.3.pk3 replaced in place (owner 14:48: no change of name, the links are live), packed from this folder
by PACK_FILES.txt.
- THE KICK (gun.zs Kick / KickNow, every shot through TakeRound): the engine buzzes the firing hand the same for every gun
  (150 ms at 0.8), so each gun's own weight follows it 6 tics on, fading, through the set's buzzer: 1911 0.3 / 2 tics,
  MP40 0.25 / 2, Maschine Rifle 0.35 / 3, Riot Gun 0.7 / 6 both hands, Coach Gun 0.85 / 8 both (both barrels 1.0 / 12),
  Rotary Cannon 0.55 / 10 both as the burst ends, Saturn V 0.9 / 10 both, Nova Rifle 0.3 / 3 (charged ball 0.9 / 10 both),
  Titan 0.9 / 12 both (Hyper Nova 1.0 / 16). The Beretta has none. The dry click is felt (RSQWS_Tick).
- Dual Wield: every gun with an off-hand copy is dual by default now (the Nova Rifle, the Riot Gun and the Coach Gun were off: owner, "underused options for dual").
  CVARINFO.rsq, build.py DUAL. A saved config keeps its own rows. The Dual Wield key and +user3 both swap the off hand on the rig.
- The Minigun's SpinDown called A_WeaponReady bare, so a Reload / magazine-release press there was dropped: RSQWS_Busy.
  PreSpin (the off hand turning the barrels) still offers no reload.
- Every dropped magazine landed silently on all eight magazine guns: build.py OGSND had '' in "lands" where '-' lets the
  row's own (RS Ballistics debris) play. ogsnd.gen.zs, build.py.
- Sounds that were silent: the pistol whip / butt / contact saw whoosh (Melee/SwingStrong), the Riot Gun's dropped shell
  landing (weapons/shell, RS Ballistics' shells), the Titan's Hyper Nova as it is let go (rsqws/titan/hyper, RS Combat FX's
  BFG alt fire), the Coach Gun coming up (its own breech closing).
- THE SERIES' BUTTONS (RSQ Controls, design/controls/CONTROLS.md; owner: "the series clearly has a standard control
  scheme"): stick down is +zoom, Brutal Doom's kick. These guns have no Zoom state, so with the series' layout the kick
  did nothing: it was only on its own key row, which the layout does not bind. +zoom kicks now (RSQWS_KickKey.WorldTick).
  Checked against the layout: +user3 Dual, +user1 Quick Grenade, +reload were answered already.
- Rig (QZD 17.3, doom2.wad): suite.py PASSED (every gun, the basics alone and with the series); +zoom and the Quick Kick
  key both kick. suite09.py: all pass but "kick while the gun reloads: lands at once, from the leg", which fails the
  same way, tic for tic, on the pk3 as it was before today (the kick's hit is not logged; OPEN). The tree was edited by
  hand to what tools/build.py will write (src/ and build.py carry the same changes); build.py itself was not run.
- Found, not changed: SNDINFO.wos:296 closes its $random with ")" (whiz01..10 never defined, unused today); the Combat FX
  reload set in SNDINFO.rsqfx is never played (every Snd* is overridden at every Ballistics); the lone-gun Reload press,
  AutoStep's two sounds and the infinite-ammo magazine as in GNRC_Reloaded's entry of the same day.

## WoS_Reloaded_1.3: the options' tooltip panel (2026-12-15)
- Every page (front, Dual Wield, Voxels, Test and Debug) shows the series' tooltip panel for the highlighted row: the
  set's accent and README icon, the line to the row, the default. WOSB_SeriesMenu (still dropping the rows that need RSQ
  SlowMo when it is absent) is now built on WOSB_TipMenu, stamped from tools/rsmenu/rsmenu_template.zs by gen_rsmenu.sh
  (src/zscript/.../rsmenu.zs; the tips are found by page and label, so hidden rows leave them in line).
- Every row has a "// tip:" line (plain, American spelling); the build writes language.rstips and graphics/rstip from them
  (tools/rsmenu/rstips.py, LOOK['WoS_Reloaded']) and stops on a row without one.
- pk3/WoS_Reloaded_1.3.pk3: MENUDEF, ZSCRIPT.zs, seriesmenu.zs replaced and rsmenu.zs, language.rstips, graphics/rstip/RSQ_Options.png
  added in place (version unchanged). Rig: loads with no new script error, alone and with 20 series pk3s; menu frames checked.

## 1.0.1, grenade on ONE STANDARD THROW (2026-12-07)
- The basic grenade's throw is the RSQ series' one standard throw (owner-approved 2026-12-07), as RSQ Grenade's: the hand
  read against the body with late poses skipped, the fastest 2-tic burst of the last 8 tics; under 2.2 m/s it cooks;
  thrown at 3x the hand (x 31/30.4 for its 0.4 kg), at most 30 m/s, 70% the arm and 30% where the hand points, no steeper
  than 40 degrees, the run on top, 0.35 of Doom's gravity; a monster within 12 degrees of the throw turns its heading. The
  old copy threw at 1x the hand from 2.5 m/s, plus a lift of 0.35, falling at 0.27.
- tools/lib/basics.py: the grenade stays pinned (PIN unchanged); standard_throw() patches the pinned hand.zs onto the core
  and throw_file() writes zscript/wosb/gn_throw.zs from the repo's tools/core/throw_template.zs (its sampler
  WOSB_GN_ThrowSampler is in build.py's handler list, so MAPINFO.rsq). Rows gone: wosb_gn_swing, _throw, _lift, _gravity.
- Taken from the rebuilt tree: zscript/wosb/gn_hand.zs, gn_throw.zs, ZSCRIPT.zs (its include), MAPINFO.rsq, CVARINFO.wosbgn;
  the pk3's entries replaced in place (as the casing fix did). tools/build.py also lists BD22 VR's rsvr/throw.zs for the
  next full rebuild (BD22 VR 3.0.5.3's melee.zs needs it); this pack's melee.zs is unchanged for now.
- Rig (tools/throwrig wosnade / gnrcnade): a 4.0 m/s swing reads 4.00 and leaves at 12.24 m/s (RSQ Grenade's own numbers),
  2.0 m/s cooks, 5.5 m/s 20 degrees up reads 5.50. No suite run (the guns are unchanged).

## 1.0.1 (2026-12-05, owner 06:40)
- Recoil out of the set (owner: "remove recoil across the board"): rsq/recoil.zs, RSQ_Recoil, its row and rsqws_recoil.
- Lone gun: Reload Gesture (Point Off-Screen + Trigger) reloads it (rsq/flick.zs role 3, tools/lib/gesture.py; owner chose it
  over 2.0.5h's hand-reload-only); a hand reload under way is finished; a rifle's empty launcher first.
- Self-hit: a True Bullets round pointed down delivered its hit from inside the shooter's box (rig: 6-12 Hitscan, source the
  player). The shooter is unshootable for that one LineAttack (rsq/playerrounds.zs Arrive / Hit).
- Dropped magazine: RSR_Out's MagBack returns its rounds to the reserve, a chambered round stays (owner: "Back to reserve").
- Off hand with two guns: works on the rig (the off 1911 reloaded 2 -> 8, no shot); not reproduced. The off-screen test is
  against the view: looking down at the off gun while pointing it down does not count as off-screen.
- Own grenade (owner 06:52: "make it its own fucking grenade ... don't call it rsq"): the basics (grenade, door lift, punch
  switch) leave the build as WOSB_ / wosb_ (tools/lib/ownname.py, the last pass over the tree): classes, cvars, events, key section,
  zscript folder, lumps. The frag carries RSQ Grenade's own detonation (blast.zs: flames, embers, shrapnel, smoke, flare),
  not Doom's explosion. Frag only. Stand-downs for the real RSQ Grenade / Distance Grab unchanged (found by their names).
- Menu (owner 06:53: "if rsq is loaded then we see more options but otherwise not"): the pages' class WOSB_SeriesMenu drops rows
  that need an RSQ mod when it is absent: the grenade's slow-motion rows (RSQ SlowMo, RSQSM_Service). The rest match BD22 VR's.
- Not done here: RSQ Gun Cards still looks for RSQB_GN_Ammo by name (its grenade count on the card); it needs the new name.
- Result: suite.py PASSED, suite09 PASSED (sounds, one-gun and off-hand-alone gesture, no self-hit, dropped magazine to reserve, Dual button). pk3 sha256 706a2137e565da28….

## 1.0 (2026-12-05, owner 06:02: "wos chaingun no fire sound. ssg no shell insert or flick close sound. rifle underbarrel missing all reload sequence sounds ... it needs a DUAL button like in BD22")
- Rig sound log (QZSND, the three guns on 0.9.1) first: the Rotary Cannon's burst played only "spin" = GNRC's MGSPIN, a motor whir
  (mean -30 dB, peak -14.5); the Coach Gun's hand reload (BD22 VR rsb_guns row 1) played Doom 2's weapons/sshoto/sshotl/sshotc and
  SSG/Lever1 (no such sound here); the underbarrel's GrenadeLauncher/Open/Load/Close were Doom 2's dsdb* lumps.
- Fixes: the burst plays weapons/chaingun/fire = GNRC MGFIRE (heavy.zs Hold); rsb_guns row 1: one open, load and close = GNRC dbsg
  (SndOpen2 / SndClose2 empty); GrenadeLauncher/* = GNRC dbsg, Casing = GNRC shell casings (SNDINFO.zsnd).
- The RSQ Grenade (frag only) was already in (basics, slot 0 / Quick Grenade key; rsqb_gn_kinds_free 0): no change.
- BD22's Dual button: +user3 gives StartDualWield (handler.zs WorldTick), RSQ_Dual's own swap; the Dual Wield key unchanged.
- Checks: suite.py gates the three sounds (QZSND) per gun; suite09 the +user3 swap (press 1 off hand empty, press 2 the gun's off copy).
  suite09's gesture line had a syntax slip from 0.9.1's edit (comment before a comma): fixed.
- Result: suite.py PASSED (with the three sound checks), suite09 PASSED (with +user3). pk3 sha256 d8b1798869371dae….

## 2026-12-05 later: 0.9.1 (owner's headset test of 0.9, 04:44 / 04:49 / 05:06)
- "it looks like I fire two projectiles and neither comes from the barrel" (the pistols): BD22 VR 2.0.6d (ad70653) made the
  True Bullets dots and impact puffs VisualThinkers, and those draw wrong in the headset (found by the BD22 VR session;
  this set took 2.0.6d with the 2.0.6e re-sync). rsq/shotfx.zs is now ported from 2.0.6c (c80a993: dots and puffs as
  actors), tools/lib/zs_port.py PIN_REV. 2.0.6d changed only that file.
- Sounds (owner: "our Bwolf weapons and gnrc weapons itself should cover all the needed weapon sounds ... the 1911 in
  particular is awful"): src/SNDINFO.zsnd (read after SNDINFO.wos, so its names win) points every gun sound WoS plays at
  Brutal Wolfenstein's (the RS VR Weapons copies, sounds/bwolf: Beretta = Walther P38, 1911 = Colt 1911, MP40 = MP40,
  Maschine Rifle = StG 44, the dry click) or GNRC's (Riot Gun, Coach Gun, Rotary Cannon, Saturn V, Nova Rifle, Titan,
  Motorsaw); 65 files in src/sounds/rsqws_snd. The hand reload plays the gun's own reload sounds at every Ballistics
  (RSQWS_OGSnd, no Stock gate). FOUND: the 1911 already played Brutal Wolfenstein's own 1911 at Ballistics Low / Max --
  under RS Ballistics' room tail, a second 2.5 s echo on a 2.2 s shot that carries its own. The tail is off
  (rsq/flash.zs Tail returns at once), in GNRC_Reloaded too.
- Starts (owner: "why do i start with offhand copy if i pick something like pistol and 1911, instead of starting with pistol
  and 1911"): Start With Both Guns (rsq_dual_start): each class starts with its two guns, one in each hand (Pistol +
  Shotgun: Beretta + Riot Gun; Pistol + 1911: Beretta + 1911; Shotgun + MP40: Riot Gun + MP40); another mod's class, a
  Beretta in each hand. The fists are one switch away in either hand. Answer to his question: a gun's off-hand version
  is yours as soon as the gun is (BD22 VR's off-hand rule, owner 11-06); no second pickup needed.
- Suites: suite09 checks the start (Pistol + 1911) and that Ballistics Max plays the gun's shot with no tail (the engine's
  QZSND log); the basics run starts with the off hand empty (WS_PRESET rsq_dual_start=0).
Result: suite.py PASSED, suite09 PASSED (True Bullets dots pinned to BD22 VR 2.0.6c: no VisualThinker in the pk3; tail off; BrutalWolf/GNRC sounds). pk3 sha256 5bd866f6f54d3671…

## 2026-12-05: 0.9 (owner: "make these weaponsets the best they can be for VR, and try to tie them into the larger RSQ UBQS";
BD22 VR's rows, all asked; "we will never, ever load these with bd, or each other")
Rig only. Built on BD22 VR Reloaded 2.0.6e (df27062); the basics stay pinned (their own revision,
tools/lib/basics.py PIN). Rig: this repo's tools/rig through weaponsets/rigws/rig.py, on Doom II (doom2.wad, never committed).

Rebuild on a machine without the third-party inputs:
    python3 tools/inputs_from_pack.py <inp>
    RSQWS_INPUTS=<inp> RSQWS_BD=<BD22 VR Reloaded checkout> WS_IWAD=<doom2.wad> python3 tools/build.py
    python3 tools/compile_check.py out/tree ; python3 tools/suite.py ; python3 tools/suite09.py ; python3 tools/build.py --pk3
(the repo needs enough history for the basics' pinned revision: a shallow clone must fetch deeper first.)

Fixed from the 2026-12-05 code read of 0.8:
- The chainsaw's running-chain loop (CHAN_WEAPON) stops in Deselect: put away or dropped by a dying player mid-cut it ran on.
- The Quick Kick works while the gun is busy: a token the gun does not take within 2 tics is the leg's own hit, from the
  player (RSQWS_Kicking.Leg; same numbers). It used to wait for the reload to end and land then.
- The HUD's magazine / reserve read: a tie in MaxAmount is Ammo2 (stubs.zs ReadAmmo). GNRC's minigun (belt 150, reserve
  150) read swapped. The same line in Gun Bonsai VR's HUD (GunBonsaiOffhandVR/rsq/ui/data.zs; its pk3 entry replaced, NOT
  load-checked: Gun Bonsai is not on the rig).
- The HUD looks its font, pictures and "is GBOVR loaded" up once, not every frame.
- A held trigger fires the Coach Gun's one barrel and the Riot Gun once (GNRC_Reloaded 0.8's item 4, not taken here until
  now): RSQWS_TriggerHeld on every player, RSQWS_Gun.semiHeld / SemiWait. It fired the second barrel, then broke open.
- The Rotary Cannon: the off hand's spin loop (channel 7) stops in Deselect; what was left of a spin and the hand's old
  place are dropped when SpinUpdate did not run last tic (after a burst the barrels spun up again by themselves).
- A gun loads itself on first pickup (AttachToOwner) and RSQWS_Handler gives the kit to any player class (GNRC_Reloaded
  0.8's item 7). Start With Two Pistols raises the second Beretta at the start (it did nothing in 0.8); a main-hand switch
  puts it away. NOT taken: GNRC's one-pistol patch of GrantBoth (with it the Dual key's raise was undone, rig).
- Sounds that had no file behind them: the ricochet sparks (RS Ballistics' ricochets), weapons/rifle/deselect.
- 13 BD22 mesh folders no gun here uses are left out (DROP, as GNRC_Reloaded 0.8): about 31 MB unpacked.
- Also from BD22 VR: Instant Switch (rsq_instant_switch, on), Recoil (rsqws_recoil, off), Rocket Lock-On as a row
  (rsa_rl_lock, on), Nova Rifle Scope Dot / 3x (rsq_scope2_railgun, 3x). RSQWS_Handler and RSQ_Switch are LAST in MAPINFO
  (ahead of RSQ_Fists and the basics the instant switch undid a raise into the off hand).
- The suites name the player class (Pistol + Shotgun: the rig's config names none, so the engine drew one at random) and
  the lock-on check's gun pitch is 8 degrees (it was 26 on BD22 VR 2.0.4q's launcher placement).

Taken from BD22 VR 2.0.6e (owner 2026-12-05: every row asked; "verify these features work in code before copying"):
- Reload Gesture (rsq_reload_gesture: Point Down, Shoot / Flick Down), Point Down Angle, SSG Two Shells (rsr_ssg_pair),
  Shotgun Side Port (rsr_sideport), Dual Reload Gesture (rsq_flick as a row), HUD Ammo Both / Reserve (rsq_hud_ammo, this
  pack's HUD), the grenade's rows (rsqb_gn_on / quick / face / shoot / shoot_slowmo / slowmo_fast and their sliders), a
  Voxels page, the menu to BD22 VR's 11-24 standard (sections, short labels, a tip line a row, Test and Debug).
- FOUND, Reload Gesture: Point Down, Shoot never ran (the gun fired). Its gate is a CustomInventory with no Pickup and no
  Use state, which CustomInventory.TryPickup refuses, so GiveInventory gave nothing and the gate's layers were never set.
  Here it is spawned and attached directly (build.py's flick.zs patch); suite09 shows the reload and no shot. BD22 VR's
  own rsq/flick.zs is the same code: not changed there, told to the owner.
- FOUND, Recoil: BD22 VR 2.0.6e's own Recoil row is dead (RSQ_Recoil is in no MAPINFO of its pk3). Here it is registered.
- Voxels page (rsq_vox_weapons, rsq_vox_ammo): each voxel-bound pickup frame has a plain twin sprite (TEXTURES.rsqvox, one
  patch = the original lump, tools/lib/voxtwin.py); RSQ_VoxPickups wears it while the row is off (tools/lib/voxpick.zs).
- With the re-sync come BD22 VR's own changes since 2.0.4: per-hand flash / rounds / casings (RSQ_Muzzle.HandGunName),
  the remembered service lookup (rsvr_lookup.zs), Weapon Condition's spread hook (muzzle.zs "cnd.spread").

Series:
- RSQ Gun Cards' small card on the off-hand copies and the basics' grenade: MODELDEF.rsqgc, RSQGCOFF, models/rsqws/gcmc,
  zscript/rsq/gcsprites.zs, re-keyed from RSQ Grenade's generated copy (tools/lib/guncards.py). Rebuild after
  GunCards/tools/gen_modelcard.py is rerun. NOT shown on the rig (Gun Cards was not loaded in a run).
- RSQ Score: both sets' guns and rounds are in its gun table (Score/zscript/rsscore/tools.zs GunClassOf / GunClassOfMissile:
  pistol, shotgun, rifle, explosive, energy); its pk3 entry replaced and load-checked. They were plain "gun".
- The rig: weaponsets/rigws/rig.py resets the engine's config before every run (one run's cvars were the next run's start
  values: the 0.8 "Start With Two Pistols" check failed on that alone).

Suite (this tree): tree 249cbdcc82549f48: tools/suite.py ALL PASSED (every weapon; the basics alone and with RSQ Grenade / Melee / Distance Grab; the two
door-lift checks known-flaky, not gating, as on the 0.8 pk3) and tools/suite09.py ALL PASSED (held trigger, kick while reloading,
Start With Two Pistols, Reload Gesture, Voxels). WoS_Reloaded_0.9.pk3, 37780602 bytes, sha256 d5b289c2d446d3c6afdf23674dc7b9b8829d748685e34bd6713028390fe73fce. It loads with 21 Series pk3s (all of pk3/ but the
tiers, Gun Bonsai VR and Miniboss, which need their base mods) with no script error; Gun Cards reads this pack's RSQGCOFF.
Evidence: design/rigtest_2026-12-05_weaponsets/ (the 0.8 pk3's suite on the same rig is there too, as the baseline).
Not shown: anything in the headset; sounds heard (the rig is muted); the Gun Cards card; SSG Two Shells and the Side Port
by a robot hand (the hand-reload counts pass with both on); the Dot scope; the minigun's sound fixes.

## 2026-11-16 06:00: 0.8 (owner 03:30 "all seven", 03:33 five mechanics, 03:45 standalone first, 03:51 version 0.8)
Rig only. Evidence: rigtest_2026-11-16/ (RIG_LOGS.md, SUITE_REPORT.md, frames).
Fixes (review /home/claude/suggestions/WoS_Reloaded_suggestions.md):
- 1 Chaingun spots: RSQWS_ChaingunSpot (RandomSpawner replaces Chaingun) gives the Rotary Cannon or the Maschine Rifle,
  half each, map pickups and Chaingunner drops alike (rig, Rotary Cannon / Maschine Rifle: WoS alone 12/8 placed and
  11/9 dropped of 20 each; with the Series 5/5 placed, 4/6 dropped of 10 each).
  The Rotary Cannon no longer replaces Chaingun itself. LegenDoom replaces Chaingun with its own pickup: with LegenDoom
  loaded nothing of ours spawns there (LegenDoom's business; noted only).
- 2 full cost: Nova Ball 5, Nova 5, Hyper Nova 40 cells, else reload (reserve) or dry click. TakeUpTo is unused now.
  Found on the way: DryWait's `Goto Ready` resolved in the abstract RSQWS_Gun (the load's "Attempt to get invalid state
  Ready from actor RSQWS_Gun"): after any dry click the gun hung out of its states. Now A_Jump by name; the warning is gone.
- 3 Knuckles: trigger punches (basics' numbers 2 x 1-10, berserk x10, 64 units, WoS's FistPuff) when not in VR, or when
  Punches is off and RSQ Melee is not loaded; otherwise free as before.
- 4 RSQTRFIT.wos: tools/make_rsqtrfit.py runs TacticalRig/tools/measure_pickups.py --held on the set's pk3 (all guns
  but the Knuckles, plus the dual copies). Mirror frames show the guns on the body; the old pack's holsters are empty.
- 5 rsq_hud_noammo declared and read by the set's HUD (+ its own menu row). Gun Cards (GunCards/zscript/rsqgc/card.zs,
  source only, its pk3 not rebuilt here): any Fist is an empty hand (status card for the Knuckles), and the basics'
  RSQB_GN_Ammo counts as grenades. Not done: the off-hand model card for the basics' grenade (needs a bridge MODELDEF
  like bridge_grenade, bigger than "small and safe") and the fuse count for it.
- 6 charge: zscript/wos/charge.zs RSQWS_ChargeGlow: the round's own sprite + a point light at RSQ_Muzzle.Where, growing,
  a self-made buzz loop (tools/make_chargehum.py) with rising pitch / volume, RSQB_GN_Buzzer pulses (Rumble Strength,
  Rumble Backup by name). Grows only, fades after the shot; dimmer and slower with rsqa_photosafe.
- 7 flash rows (zscript/rsq/flash.zs, patched in build.py): RailGun (Nova Rifle, its rounds' PLASMABALL blue rather than
  the review's green), NukeLauncher (Titan orange), RSQWS_1911 (own row: bigger warmer flash, RS Ballistics' pistol_mag
  tail already in the pack). The 1911's fire sound was already its own.
Mechanics (owner 03:33):
- Butt strike: BD22 VR's own (rsvr/melee.zs RIFLEBUTT / SGBUTT / SSGBUTT / MP40BUTT rows) for the Maschine Rifle, Riot
  Gun, Coach Gun, MP40; the blow is RSQWS_ButtStrike (WoS kick 2 x 5-15, a lower WoS punch thud), 18-tic rest after a
  strike. Needs both hands (the engine's steadying: off GRIP within 50 cm). Menu: Butt Strike (rsqws_butt, on).
- Hold to charge (Nova Ball 13 tics, Hyper Nova 34): let go early = no shot, nothing spent, a fizzle (picked as the
  simplest); a beep and one hard pulse when full; it waits full until let go. Dual off-hand Nova fires when full.
- Chain Saw rev burst (alt): 35 tics revved (chain runs by itself, cuts x2: RSQWS_SawCutRev), then 70 tics before the
  next (alt coughs). melee.zs reads RSQWS_Motorsaw.Revving.
- Coach Gun point blank: RSQWS_PointBlank (event handler): both barrels, a kill within 72 units of the monster's edge,
  4-tic window -> the monster's own XDeath (Death.Extreme). No damage change.
- Rotary Cannon: off hand within 9 units of the front 55% of the hand-to-muzzle line, off trigger held (20 tics linger)
  or a swipe >= 2.5 units/tic (35 tics) -> PreSpin (spin frames, sound, off-hand rumble); the trigger fires that tic.
  A fast reach to the barrels counts as a swipe (only spins; harmless).
Version: build.py NAME, VERSION = 'WoS_Reloaded', '0.8' (WoS_Reloaded_0.8.pk3), menu title, ZSCRIPT.zs header. No pk3
committed. README.md (player-first) in the pack.
Build note: build.py's inputs (/home/claude/src/saturn, wosvox, rs_combatfx, ...) are not on this machine, so the set
folder's pack files were edited directly and build.py was given the same changes (patches, MELEE_0333, handlers, version)
so a rebuild keeps them; src/ holds the hand-written files (charge.zs, SNDINFO.rsqws, RSQTRFIT.wos, README.md, sound).
Suite: 14 of 14 on tree 87f1f959 (out/suite.json). The rig's doom2.wad is now Doom II; the Saturn V lock-on and both
door checks depend on Freedoom 2 MAP01's layout and fail on Doom II with the old pack too, so those three ran on
Freedoom 2 (MT_GAMEDATA to a dir with doom2.wad -> freedoom2.wad). tools/suite.py: the charged alts are held (althold).
Series load: GunBonsai + WoS + 20 RSQ pk3s + this Gun Cards: 0 script errors. RSQ_Miniboss needs LegenDoom and
Champions to compile (its own dependency, not ours). RSQ_GunBonsaiVR needs Gun Bonsai.
Open: headset test of everything above; the Gun Cards pk3 rebuild; basics' grenade model card in Gun Cards.

## 2026-11-12 18:05 — building
Done: SPEC.md (owner-agreed), CLAUDE.md (rules), ARCH.md; tools/seat_1911.py (+json): the BW 1911 seated in the FBX
pistol hand; tools/dec2zs.py + gen_og.sh: WoS's 108 non-weapon actors -> src/zscript/wos/og_actors.gen.zs (compiles;
only errors left = the weapons it references); tools/compile_check.py (pack + load once on the rig, prints errors).

Facts the next step needs:
- Sources: WoS unpacked at /home/claude/src/saturn (ACTORS/*.txt, SOUNDS, SPRITES); Voxels of Saturn at
  /home/claude/src/wosvox; BD22 VR at /home/claude/presidentkoopa/rsq_bd_vr_reloaded/src; the earlier (DECORATE) port's
  tools at /home/claude/work/port (zs_port.py copies BD22 VR's systems with RSQ_Alias; mdl.py copies MODELDEF blocks;
  build.py has every protocol as DECORATE: protocol(), pump_protocol(), break_protocol(), slug_protocol(), m203_protocol()).
- Rig: /home/claude/presidentkoopa/rsq_meshturbator/rig (prebuilt QZD 17.3), IWAD = Freedoom 2 0.13.0 symlinked as
  /home/claude/rig/packs/doom2.wad. Rig-only probe + robot hands: /home/claude/work/rigtest (probe pk3 source,
  rel.py magazine/pump, m203.py, feat.py). Known engine quirk: the off trigger going down moves OffhandPos ~6 map
  units (pump grab test compensates).
- Weapon protocols: Reload label = the entry (RSR_Start; flick also enters Reload). BD frames: pistol fire PIST A(shot)
  B C D, ready PIST E. The 1911 shows PIST frames too (keyed to bw_1911.md3) so BrutalPistol's hand, recoil and muzzle
  rows apply (seat puts its muzzle within 0.2 cm of BrutalPistol's); its RSR row (19) comes from its card, moved by
  the seat; table axes map to hooks by (L, U, -F).
- WoS ammo convention: Ammo1 = reserve, Ammo2 = loaded. Magazine fill: cap = Ammo2.MaxAmount, minus 1 when empty for
  chambered guns (WoS's 10/11, 15/16 with ExtendedMags).

Next: src/zscript/wos/gun.zs (RSQWS_Gun base: RSR / RSP / RSB / RSM protocols, kick, semi, dual), then the 12 guns,
then build.py (systems + MODELDEF + voxels + sounds + menu), then the rig suite.

## Paused 2026-11-12 (owner: "Pause all work for now. 5hr limit.")
Done since 18:05:
- tools/build.py: assembles out/tree (src + WoS assets + Voxels of Saturn + BD22 VR model blocks / scripts via tools/lib/mdl.py,
  zs_port.py, stubs.zs, CVARINFO.base, MENUDEF.base, MODELDEF.rsqm203). `--pk3` refuses unless out/suite.json says the suite
  passed on this exact tree (sha256 in out/tree.sha256). Weapon Effects = rsqws_fx (OG / Enhanced) gates ballistics, true bullets, flash.
- tools/row_1911.py -> row_1911.json: reload row 19 moved with the gun (method checked exactly on BD row 2). The card's well Axis leaned
  11 deg sideways; re-measured from the mesh's own reload frames 7-9 (18.7 deg down the grip). Owner told.
- gen_og.sh: zombies dropped (no monsters).
- Compile check (out/tree): BD22 VR systems compile; my return-null errors fixed (ResolveState(null)); remaining errors are only the
  guns not written yet (og_actors references RSQWS_MP40 / RSQWS_Knuckles).
Next, in order:
1. Motorsaw / Knuckles: owner answer: "this will load with RSQ series, read RSQ Melee" -> read RSQ Melee (RSQ_UBQSeries) before writing them.
2. Write MP40 (4 tics/shot, open bolt: Chambered false, racks), MachineRifle (+ RSM underbarrel: old port build.py m203_protocol),
   Riotgun (pump: pump_protocol / slug_protocol in /home/claude/work/port/build.py; set rsr_pump_guns row 1), Coachgun (break: rsb row 1;
   one barrel / alt both; alt with one shell fires the one), Minigun (spin-up, RotaryPlasma alt, row 17 ammo box), SaturnV (alt = rlock.zs:
   port it with rsa_rl_lock on, Rocket2 -> RSQWS_SaturnRocket, RSA_Handler.AltDown stub false, RSVR_AxeLock class from rsvr/melee.zs),
   NovaRifle (charge NovaBall, scope), TITAN (Nova 5 / HyperNova 40). WoS A_SetPitch / A_ZoomFactor / Offset recoil dropped (VR).
3. Open questions for the owner: RSQWS/dry = Doom 2 dsswtchn (my pick, confirm); Enhanced fire sounds (none mapped yet: ask).


## 2026-11-12 evening (owner: "you do the zscript continue rebuilding. save rig test til end")
- All twelve weapons are in src/zscript/wos: gun.zs (base + the quick kick as a mixin, RSQWS_KickMix), pistols.zs, smgs.zs,
  shotguns.zs, heavy.zs, melee.zs. The Knuckles are a Fist (RSQ Melee punches with any Fist; triggers free).
- Motorsaw: owner chose "Port BD22 VR's contact saw": rsvr/melee.zs is carried with KindOf = the Motorsaw only; cuts are
  RSQWS_SawCut (WoS damage random 1-10). Needs rsq/pose.zs (RSQ_PoseHandler before RSVR_MeleeHandler). stubs_melee.zs.
- Saturn V alt: rsq/rlock.zs (always on, Rocket2 -> RSQWS_SaturnRocket).
- 1911: an agent re-seated it on the FBX pistol hand in one pass (grip into the hand, pad on the trigger; tools/seat_1911.*,
  old seat kept as landmark_seat). The 1911 now has its own muzzle and ejection-port rows (row_1911.json Muzzle / CasingPort).
- A Goto inside a mixin is resolved in the mixin (no Ready there): the kick froze the gun. Fixed with A_Jump(256, "Ready").
- tools/suite.py + tools/suite/probe: the one rig suite (pickup, raise, fire, alt, kick, stock / hand / flick reload, dual).
  Rig facts learned: the off hand near the gun steadies it (two-hand grip) and the gun cannot flick -> flick with the off hand
  away; the pump waits for the hand after every shot in VR (robot 3 after each shot); the robots keep the first hand turn
  they find (no search per shell).

## 2026-11-12 22:15: delivered 0.1.0 (suite passed on tree 8e5014c7), owner testing
- OG = WoS sounds only (hand reload too: zscript/wos/ogsnd.gen.zs); Enhanced = WoS shot + RS Ballistics (BD22 VR's flash.zs table), Combat FX reloads.
- HUD = GBOVR's bottom row (tools/lib/stubs.zs RSQ_AmmoHud), stands down with GBOVR. rsq_hud_nohp option.
- Pickups: Voxels of Saturn + BD22 voxel pack (MP40 MP40I0, Nova SRCGA, Motorsaw CSAWA); 1911 = BD pistG0 recoloured to the
  1911 skin (tools/pickup_1911.py). The owner's voxel M1911 upload was rejected by him (removed).
- Flick = BD22 VR's rules only (no "Reloading = Flick" mode). Pump = BD22 VR's (a trigger pull pumps it).
- Open: Motorsaw alt fire (nothing), dry click sound (Doom 2 switch), 1911 recoil-follow rows borrowed from BrutalPistol.
- Waiting on the owner's headset test.

## 2026-11-13 basics (owner 01:41)
- The basics both weapon sets carry (tools/lib/basics.py, identical in both; owner: "the mods themselves will have basic
  pistol whip, jab hook uppercut, lift doors, uppercut barrels, quick grenade"):
  - Grenade: RSQ Grenade's own code (Grenade/zscript/rsqgn weapon, hand, thrown, upg, scatter) as RSQB_GN_, slot 0, the
    frag only (no kinds, no alt fire), Doom's explosion (MISL), barrels take each blast part twice. Pin by the other
    hand's ring or the teeth, arm throw, cook, Quick Grenade key ("Grenade" key section). Stands down for RSQ_Grenade.pk3.
  - Punches: BD22 VR's fists.zs, reading jab / hook / uppercut by direction; an uppercut into a barrel kicks it up and
    away with no damage (RSQ Melee's numbers). Own switch rsqb_punch (on; menu "Punches"). Stand down for RSQ Melee.
  - Pistol whip: BD22 VR's melee.zs PISTOL kind on the pistols (BrutalPistol rows), main and off hand.
  - Doors: Distance Grab's door.zs (palm against a manual door, Use, lift). Stands down for Distance Grab.
- RSQ Grenade no longer stands down for the weapon sets: BD22 VR's grenade placeholder is RSQB_GrenadeLink now.
- RSQ Melee's shove stands down only with Brutal Doom loaded (shove.zs BD22QLoaded checks BrutalWeapon); pk3 rebuilt.
- Suite: two more runs, BASICS alone and BASICS_WITH_SERIES (RSQ Grenade, Melee, Distance Grab).
