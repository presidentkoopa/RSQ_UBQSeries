# The player's kit: what each body and tool mod gives, costs and feeds (read from code, 2026-12-19)

Repo: /home/claude/rsq_ubqseries. Paths below are relative to it. Read-only: nothing was changed.
"Common" monster numbers are Brutal Doom v22 spawn health (measured in ShieldSaw/zscript/ssq/disc.zs:563-569): zombie 40,
shotgunner 40, imp 80, chaingunner 80, lost soul 100, demon 200, revenant 250, cacodemon 400, hell knight 500, mancubus 600,
arch-vile 700, arachnotron 750, baron 1200, spider 4000, cyberdemon 5000. RSQ Monsters raises health up to x2.5 at Red.

Gun yardstick (Brutal Doom 22, actors/Weapons/*.dec in 1.00_brutal22test6.pk3): pistol 14 a round (Pistol.dec:258,
FBF_NORANDOM), rifle 20 a round (Rifle.dec:272), shotgun 13 a pellet in two to three volleys (Shotgun.dec:216-219, roughly
120-180 a full blast). Every player blow, kit included, is then scaled by RSQ Miniboss's colour power: x(1 + 0.10 x (World
Tier - 1)), x1.9 at Red (Miniboss/zscript/rsqmb/power.zs:1-40, Inventory.ModifyDamage on the player, so fists, blades, kicks
and thrown things get it too).

---------------------------------------------------------------------------------------------------------------------------

## 0. The one-paragraph picture

The kit is almost entirely FREE to use. Only five things in it are spent: adrenaline (SlowMo's held slow motion, the wrist
burst and the Crisis Dive), grenades, cigarettes, flares, and (when Weapon Condition is on, off by default) gun condition.
Fists, the Saber, the Force, the ShieldSaw, the Whip, the Grapple, Distance Grab, the gun-butt shove and Last Stand (DOWN)
cost nothing but time and positioning. Meanwhile the kit hands out large amounts of slow motion for free (shove, kicks,
whip, perfect block/parry, barrels, heavy hits), and DOWN is a net-positive event for Rank. The kit is a strong earner of
Score style rows (dozens of melee/kit rows, see Score/zscript/rsscore/glossary_data.zs:135-230) and therefore of the Boss
meter, and since 12-19 most of its no-gun damage pays the Gun Bonsai player pool.

---------------------------------------------------------------------------------------------------------------------------

## 1. RSQ SlowMo (adrenaline, Crisis Dive, DOWN / REVIVE / REVENGE)

### 1.1 The adrenaline meter (SlowMo/zscript/rsqsm/clock.zs, SlowMo/CVARINFO.txt:25-31)

| Thing | Number | Where |
|---|---|---|
| Meter range | 0-100, ONE meter for the whole game, shared by all players | clock.zs:70; README Limits |
| Starts | empty on a new game; carried map to map (Keep Adrenaline on) | clock.zs:299-305, RSQSM_AdrToken clock.zs:2803 |
| To start held slow motion / dive / burst | 25 | rsqsm_adr_min, clock.zs:601, 884, 1133 |
| Drain | 100 / (10 s x 35) a tic: a full meter = 10 s of held slow motion | rsqsm_adr_secs; clock.zs:2120 |
| Wrist-cross burst (DEFAULT ON) | 4 s pulse, paid up front: 40 adrenaline | rsqsm_gesture_burst = true (CVARINFO:66); clock.zs:890 |
| Crisis Dive | drains by real time while airborne: ~20 at Air Time 1, ~30 at default 1.5, ~60 at 3; world at 0.1 speed, max 6 s | clock.zs:992, 2119-2123; README Limits |
| Gain: a kill | +12 (any player-credited monster death) | clock.zs:2142, 2154 |
| Gain: near miss (a slowed round within 64 u of your head) | +4 | round.zs:204 |
| Gain: damage taken | +0.5 per HP lost | clock.zs:2148 |
| Gain while the meter is being spent | NOTHING (held slow motion or a dive in the air) | clock.zs:2107-2109 (owner 11-25) |
| Other sources | GBOVR "Adrenal" player card: +4 a level on every kill (5 levels: +20) | GunBonsaiOffhandVR/rsq/zscript/series.zs:50-63 |

Rates: 25 to start = 3 kills (or 50 HP of damage taken). Full = 9 kills. One full meter buys 10 s of held slow motion
or two and a half wrist bursts. Because gains stop while spending, a held session is strictly "bank, then spend".

The GBOVR SlowMo perks (Longer +25% meter a level, Cheaper -20% drain a level, Deeper x0.8/0.6/0.4 depth, Lean Dodge,
Matrix: clock.zs:224-228, 168) are DEAD: SlowMo reads them only while GBOVR answers "loaded" 1 (clock.zs:185), and
GBOVR's Unlocks() is hard-coded false (GunBonsaiOffhandVR/rsq/zscript/core.zs:286). The README "Works with RSQ Gun Bonsai
VR" row still advertises them.

### 1.2 Free slow motion (no adrenaline)
None of these touch the meter. "Deliberate" ones ignore the 25 s Auto Cooldown (clock.zs:687-745).

| Source | Length / speed | Cooldown |
|---|---|---|
| Melee gun-butt shove that lands | 1000 ms at 35% (rsqml shove) | none: deliberate (clock.zs:439); a shove is taken every 12 tics |
| Grapple kick | 1.5 s first kick, -0.3 s each next, none from the 6th; +0.5 s double jump; +0.25/0.5 s per mark | none (g2.slow door) |
| Whip | Wide Swing hit 0.5 s; Ground Crack 1 s | as a mod pulse |
| Saber perfect parry / ShieldSaw perfect block | 500 ms at 35% | deliberate, none |
| Saber training remote | 300 ms a deflect, 1500 ms a Remote Down | deliberate |
| Launched barrel (Melee) | until it goes off, 3 s max | none (start.barrel) |
| Barrel near / multi-kill / chain | 3 s (Blast Time) | no shared cooldown for start.barrel; others auto |
| Heavy hit (>=75% max HP in one tic from a big source) | 3 s | its own; "No Limit" by default; every heavy hit in a Bossfight |
| Grenade blast, over-under 40 mm blast (DEFAULT ON in CVARINFO:105-106; README says Off) | 3 s | auto, 25 s |
| Score big moment / hit stop; Score life spent 5 s / earned 2.5 s | | auto / own |
| REVIVE from DOWN | 3 / 1.5 / 5 s by clock third | own |
| Tactical Rig cigarette | 15 s at 25% (world-time = 60 s) | consumes a cigarette |

Consequence: a player who lands a gun-butt shove every second keeps the world at 35% indefinitely for free, and every
kill made slowed also pays Score's "Stretched Second" row (half the kill's other bonuses). The adrenaline gate on the
key/wrist only limits the cleanest form of slow motion, not slow motion itself.

### 1.3 DOWN, "Be Quick or Be Dead" (SlowMo/zscript/rsqsm/down.zs; on by default, rsqsm_down CVARINFO:130)
Trigger: a monster's killing blow (not a fall, crusher or your own shot) holds you at 1 HP. Happens FIRST, whether or
not you hold Score lives (down.zs:5-12).

| Piece | Number | Where |
|---|---|---|
| Clock (real seconds) | 9 s on the 1st DOWN since the last Score life SPENT, 6 s on the 2nd, 3 s from the 3rd | down.zs:25-28, StartShare |
| World while DOWN | SlowMo's deepest (a 20th of speed); your own shots full speed; you crawl at a third | down.zs:14-15 |
| Target | ONE kill owed: the monster that downed you, or a copy, +50% health, 15% bigger (or a legendary / champion); in a Boss fight a living thrall, else the Boss, not boosted | down.zs:25-40 |
| Buying time | damage to any monster: a whole small/lost soul 0.25 s, a bigger or boss 0.5 s; pours in at most 0.75 s a second | CVARINFO:136-139; down.zs:687-695 |
| Fail | the killing blow lands; a held Score life catches it (Score's revival: mags, 5 s invulnerable, 5 s slow), else death | down.zs:54-56 |

Getting up (REVIVE) pays, every time (down.zs:1382-1460):
- Health: 100% / 66% / 33% of max by the DOWN count since the last life spent (never less than you had), down.zs:1399-1404, 1457.
- Armour: the kill-bits bank (every health/armour bit that flies while you are DOWN banks: 25 HP or 10 AP a bit,
  VisualRewards/pk3/zscript/rsqvr/killrewards.zs:695-710), paid as armour up to 250 (rsqsm_down_bank_armor); the banked
  health is NOT paid since 11-16. Without the bank: 100/66/33 armour by clock third.
- Invulnerable 5 / 3 / 1 s and slow motion 3 / 1.5 / 5 s by clock third (top / middle / bottom).
- Both held guns' magazines filled for free (not from reserve).
- Top third only: +1 cigarette (TacticalRig/zscript/rsqtr/hooks.zs:409-430), +1 grenade (Grenade/zscript/rsqgn/upg.zs:273-299),
  Score's Revival Fire.
- RSQ Miniboss: x1.5 damage for 10 s on REVENGE and on REVIVE (power.zs:10-12, 120-128).
- Score: the "Revenge" award = 1x the kill's base (100 flat without a kill), Score/zscript/rsscore/handler.zs:918.

Rank bookkeeping (Miniboss/zscript/rsqmb/rank.zs:73-76, 354-364, 475): going DOWN -1.5; REVIVE +1.5; the DOWN's first
REVENGE +2.0. Every successful get-up is a kill of the target by your hand (down.zs:1341-1353), so **every successful DOWN
nets +2.0 Rank**, plus x1.5 damage, free mags, up to 250 armour, invulnerability and a slow-mo. Costs: Score's Crit Boost
goes back to the base chance (Score/CVARINFO.txt:197), and the next DOWN starts with a shorter clock and lower get-up HP.

What a Score life is really worth to DOWN: only a life SPENT resets the DOWN count (down.zs:471-488), so a spent life
"refreshes" the 9 s / 100% get-up.

Stale doc: down.zs:16-18 header still says 1 / 0.5 / 2 / 10 s per whole monster; CVARINFO:135-139 and the code
(down.zs:687-695) use 0.25 / 0.25 / 0.5 / 0.5 (rsqsm_down_cfg migrated them).

---------------------------------------------------------------------------------------------------------------------------

## 2. RSQ Melee (fists, headlock, shove, guard, hadouken, ground pound, barrels)

All free. No cooldowns beyond rehit waits. Numbers (Melee/zscript/rsqml/gloves.zs:1507-1620, Melee/CVARINFO.txt:33-65):

| Move | Damage / effect | Notes |
|---|---|---|
| Punch (jab/hook/uppercut) | 10 at 2 m/s to 20 at 7 m/s: dmg = 10 x (1 + power) (gloves.zs:1573) | rehit 6 tics a hand; knock 2-8 u/tic; uppercut lifts (cap 3 m) |
| Berserk / any PowerStrength | x5 (gloves.zs:1584-1586) | 50-100 a punch |
| Headlock combo on the held monster | x1, x1.5, x2.5; 3rd throws it, 10-150 to each body it hits (headlock.zs:294, 726-741) | off-grip within 0.30 m, mass <= 400, 3 s (Human Shield: grip up to 60 s) |
| Headlock throw (let go mid-swing) | series throw; impact damage on what it hits | |
| Gun-butt shove | NO damage; push, pain (not bosses), 1 s slow-mo at 35% | every 12 tics; free slow-mo (see 1.2) |
| Butt strike (BD22 long guns) | no damage, shove + slow-mo | |
| Pistol whip | Brutal Doom's own punch (10/20) | |
| Hadouken (missile met at >=2 m/s) | the missile returns at x1.15 speed, x1.5 damage | free, unlimited |
| Swat bullets | cancels the shot; Return to Shooter sends x1.5 of it back | |
| Heavy Hands (move) | freeze 2 tics (4 at >=4.5 m/s), knock x1.25 | |
| Wall Splat | 10-20 more | |
| Ground Pound (CVAR default ON: rsqml_groundpound = true, CVARINFO:62; README says Off) | 30 to all within 2.5 m; from the air x2 reach and x2 damage (60) | twohand.zs:330-350 |
| Clear Out (CVAR default ON, CVARINFO:65; README says Off) | 15 in a 45-degree wedge, 2.5 m | twohand.zs:400-415 |
| Guard | blocks frontal blows under 35 | needs Boxing Gloves or Slappers Only, both OFF by default |
| Barrel launch (any blow) | the barrel flies to the ring; its blast is 128 (rsqgn barrel) | 8 tics a hand |

Dormant moves: Star Punch, Juggle, Catch, Parry, Absorb/Release, Taunt, Slam, Headlock Uppercut, Rage, Launcher/Meteor are
GBOVR-learned; GB() is null whenever GBOVR answers "loaded" 0 (core.zs:92), which it always does now (GBOVR core.zs:286),
so none of them can ever be had. Uppercut itself is unaffected (UnlockLevel returns 1 without the service, core.zs:126-133).
The README still lists them as playable.

Compared with guns: a full-speed punch (20) is about a pistol round (14) or a rifle round (20), with a 6-tic rehit per
hand: two hands alternating can land ~10 punches a second in theory, 100-200 DPS, ammo-free. At Red with x1.9 power and
x2.5 monster health, an imp (80 x 2.5 = 200 HP) takes ~6 full-speed punches.

GBOVR "Heavy Hands" PLAYER CARD (series.zs:129-139) is a different thing from Melee's "Heavy Hands" move: +10% a level to
any damage of type 'Melee' (fists, Ground Pound, Clear Out, headlock, the Grapple kick, the ShieldSaw bash, the whip). Two
features share one name.

---------------------------------------------------------------------------------------------------------------------------

## 3. RSQ Grapple (Grapple/zscript/rsqgr/core.zs; README)

| Thing | Number |
|---|---|
| Claw | 40 u/tic, range 1024 u (rsqgr_range) |
| Kick on arrival | 30 damage flat, knock back, stun (core.zs:58, 976) |
| Chain | each kick before landing counts up; jump after a kick = double jump (+~1.5 m), marks up to 5 monsters |
| Slow-mo | 1.5 s first kick, -0.3 s a kick after, none from the 6th; +0.5 s double jump; +0.25/0.5 s a mark |
| Cost | nothing: no ammo, no cooldown beyond the claw's 16-tic bite |
| Air spike | switched off (2026-12-15); the same swing is Melee's air Ground Pound |
| Guarded miniboss | the kick does nothing to it |

Damage 30 is about two pistol rounds; at Red it is 57 after power. The value of the grapple is mobility + free slow-mo +
Score's "Kick" (+18 on an imp), "Air", "Skeet", combos. GBOVR "Hang Time" card adds 0.2 s a level to each kick's slow
(series.zs:141-145).

---------------------------------------------------------------------------------------------------------------------------

## 4. RSQ Distance Grab (DistanceGrab/README.md; zscript/rsqdg/throw.zs)

| Thing | Number |
|---|---|
| Reach | 512 u (15 m), 12-degree cone; lock holds to 640 u. GBOVR "Long Arm" +15% a level |
| Pull | any pickup, gun, key, barrel, flare (corpses option, off) flies to the palm in ~0.4-0.7 s |
| Catch | used at once like a walk-over pickup; AMMO / HEALTH / ARMOR FULL refuses it and drops it at your feet |
| Throw (barrels only) | 3 x hand speed x 31/(30+kg), max 30 m/s; 60 kg barrel ~1x hand speed |
| Impact damage | 0.5 x kg x v^2 / 15 (one point per 15 J), nothing under 3 m/s; 20+ staggers. 60 kg at 5 m/s = 50 |
| Barrel blast | 128 over 192 u (Grenade's barrel: Grenade/zscript/rsqgn/barrel.zs:85-90); chains widen to 240/288/336 |
| Carry | slows you: a 60 kg barrel leaves 2/3 speed; a carried barrel stops projectiles (it may blow up in hand) |
| Cost | none |

Economic effect: Distance Grab is an access tool. It makes every health, armour, ammo and gun pickup in sight reachable
without walking, so it raises the effective supply of the map's pickups (and of kill bits within reach). Barrels are a
free, map-supplied 128-damage bomb, and with Melee's Point and Throw they go exactly where you point.

---------------------------------------------------------------------------------------------------------------------------

## 5. RSQ Grenade (Grenade/README.md; zscript/rsqgn/*)

| Thing | Number | Where |
|---|---|---|
| Start | 3 grenades on a new game or after dying | rsqgn_start, CVARINFO:14 |
| Carry | 8, backpack 16; GBOVR "Grenade Belt" +1 a level | weapon.zs:8-15; series.zs:203-209 |
| In the levels | once per map, each item rolls: 5/126 a single, 3/126 a pack of 3; caps 4 singles + 2 packs = 10 max a map | scatter.zs:1-4 |
| REVIVE (top third) | +1 | upg.zs:273-299 |
| Quick Grenade | one throw along your look, 22 tics between presses | README |
| Frag | 85 over 200 u, then 75 over 255 u a tic later (hurts you) | blast.zs:342, 387 |
| Impact | Frag blast on contact | |
| Incendiary | Frag blast + 1 dmg / 7 tics for 4 s over 200 u (~20 a monster) | |
| Freeze | no damage, freeze 3 s (not bosses) | |
| Stun | half the Frag, pain-locked 3 s | |
| Smoke | 12 s cloud, 68 u, breaks targeting | |
| Flash | stagger 3 s, forget target | |
| Charm | allies 15 s (not bosses) | |
| Infight | turn on nearest monster 15 s | |
| Skeet (shoot it in the air) | blast where it is + gold burst; Score "Trap Shot" +36 on an imp | |

Supply estimate: a 50-item map averages ~2 singles and ~1.2 packs (~5.6 grenades); a 100-item map hits the caps (10).
Use is bounded by carry (8). Grenades are the only kit damage that is genuinely metered, and they are cheap.

All nine kinds are owned from the start: GBOVR's grenade tree is dead (upg.zs:18-24: Svc() null, Lv 0).

---------------------------------------------------------------------------------------------------------------------------

## 6. RSQ ShieldSaw (ShieldSaw/zscript/ssq/disc.zs, guard.zs; CVARINFO)

| Thing | Number |
|---|---|
| Block | any shot, bullet or claw through the face: 0 damage; projectiles mirror back; bullets cancelled and returned at the same damage (ssq_hitscan_damage 1.0) |
| Perfect block (move into it ~0.75 m/s) | missile back x1.6 speed, bullet stopped, melee attacker staggered and shoved x2, 0.5 s slow-mo |
| Bash | 10 + 0.15 x impact, clamped 10-40 (guard.zs:900); next bash 10 tics; wall slam +5-40 |
| Grind (revved, held on a body) | 6 a hit, each body once every 4 tics = 52 DPS a body (guard.zs:291-327) |
| Disc throw base | (24 + random 0-20) x (1 + up to 0.6 by throw speed) = 24-70 (disc.zs:557-558) |
| Hit tiers (BD22 mode on by default) | target with max(spawn, current) health <= 250: cut in two, DMG_FORCED gib, disc flies on; <= 1200: sticks 21 tics grinding 9 every 3 tics (~105 DPS); above or a boss: glance at 40% (disc.zs:16-17, 559-625, 645-647) |
| Locks | up to 5 ringed targets per throw, 1200 u |
| Cost | none; the disc must come home (catch within 24 u or it goes away and must be redrawn with the key) |

The disc is the strongest free weapon in the kit against small monsters: one throw can execute up to five monsters of
<=250 current health (any Common to Red imp, zombie, chaingunner, lost soul, demon up to ~Green-Blue) regardless of their
health. Because TierHealth takes current health, the execution band shrinks as the World Tier lifts health (a Red demon is
500, so it embeds instead), which keeps it from scaling forever, but at low and mid tiers it is a free multi-kill.

---------------------------------------------------------------------------------------------------------------------------

## 7. RSQ Saber and the Force (QuestSaber/zscript.txt; CVARINFO)

| Thing | Number |
|---|---|
| Cut | ubqs_damage 30 x clamp(speed/20, 0.5, 2.0) = 15-60 (zscript.txt:2071-2073); same monster again after 8 tics |
| Stab | x1.5, first body only (zscript.txt:2042-2046) |
| Thrown saber | 45 a pass (1.5 x 30), each body every 10 tics, up to 5 locks, 12 s out |
| Block | any missile within 1.5 u of the blade: turned at x1.2 to your aim; bullets cancelled, a 20-damage bolt returned; melee blocked; crossed blades guard 100 degrees |
| Parry | return bolt up to x2 speed, melee pushed x2 |
| Force Push | 8 damage, 448 u, 40 degrees, throws back, returns missiles; shares a 1.5 s wait with Pull |
| Force Pull | 768 u, yanks monsters and PICKUPS to you (pickups are taken) |
| Force Grip | 18 damage a second, mass <= 600, 1024 u; fling: 3x its speed as damage when it stops |
| Force jump | free |
| Cost | none. Two sabers by default, given back within 5 tics whenever you lack one |

A cut is 1-4 pistol rounds, with no ammo, and the blade is also a total defence against missiles and bullets inside its
width. The Saber's DPS ceiling is the 8-tic rehit: 60 x 35/8 = 262 a second on one target at full swing speed, per blade.

TRAINING REMOTE (zscript.txt:6134-6215, 6570-6590): from the options menu, any time a saber is in hand. Each deflected bolt
pays Score 10 x Level; each Remote Down pays 300 x Level x (1 + 0.5 x round) (Level 2 then capped at 3) AND heals 25 HP
(GiveBody(25), zscript.txt:6199), with a 1.5 s slow-mo; there is no cap on rounds. Ten rounds is ~29,000 Score points
plus 250 HP of healing, paid flat into Score through AwardExternal (Score handler.zs:886-955, no cap, no kill needed).
Score's life target is at least 10,000 points (rs_score_interval, Score/CVARINFO.txt:18-21), so the remote is a
repeatable source of Score lives and full healing in any quiet room. This is the largest exploit found in the kit.

---------------------------------------------------------------------------------------------------------------------------

## 8. RSQ Whip (Whip/README.md; zscript/rsqwp/lash.zs)

| Move | Number |
|---|---|
| Wide Swing (70 degrees in 1/5 s at >=2 m/s) | 8 damage to every monster in sight within 2.6 m in a 120-degree fan, push, flinch; 0.5 s slow-mo on a hit |
| Ground Crack (hard flick down) | no damage; everything within 3 m of the spot thrown into the air; 1 s slow-mo; Score "Ground Crack" if killed airborne within 2 s |
| Barrels | the nearest barrel in the fan/shock is launched by Melee |
| Cost | none |

The whip does NOT block or return shots (it skips missiles: hook.zs:46-53), though Score's "Misdirection" row text names it.
Its role is crowd control and setting up "Air"/"Skeet"/"Juggle" style rows; 8 damage is under one pistol round.

---------------------------------------------------------------------------------------------------------------------------

## 9. RSQ Tactical Rig: the cigarette (TacticalRig/zscript/rsqtr/cig.zs, smoke80.zs; CVARINFO:84-107)

| Thing | Number |
|---|---|
| Pocket | 3 (rsqtr_cig_count); new game full; NOT refilled per level (rsqtr_cig_refill off: "cigarettes are precious") |
| Earned | +1 per miniboss (Boss) kill (rsqtr_cig_boss on); +1 on a top-third REVIVE; Score-per-cigarette exists but is 0 (off); GBOVR "Chain Smoker" raises the cap |
| Effect | 15 s of slow motion at 25% (world-time 60 s) that only death or DOWN ends; you move at full speed |
| Bottomless Magazine | no ammo used, no reloads for both hands for those 15 s |
| Hard to Kill | damage taken x0.25 (min 1), no push (smoke80.zs:90, 115) |
| Big Hits | damage dealt x1.5 (x1.15 bosses/minibosses), more gibs (smoke80.zs:121) |

Stacking: x1.5 (smoke) x 1.9 (Red colour power) x 1.5 (Comeback after a DOWN) = x4.3 damage, at a quarter of incoming
damage, with unlimited ammo, for 60 world-seconds. One cigarette is the strongest single resource in the kit. Supply:
3 at the start, then about one per Boss won plus top-third revives.

Other Rig parts (holsters, ammo pouch, grenade spot, keyring) are logistics; the pouch "Hand reloads take ammo from your
belt pouch only" is a handling rule, not an economy change. Throwing a gun: a loose gun's hit pays that gun's own record,
else the player pool (PerPlayerStats.zsc:343-350, 1199-1218).

---------------------------------------------------------------------------------------------------------------------------

## 10. RSQ Gun Cards: Weapon Condition (GunCards/zscript/rsqgc/cnd.zs; CVARINFO:63-71). OFF by default.

| Thing | Number |
|---|---|
| Condition | 0-100 per gun class (off-hand copies separate), saved, carried; new gun 100 |
| Wear | ONLY a blow of more than 20 damage to you: -3 to each gun in your hands. Shooting never wears (cnd.zs:7-8) |
| Repair | VisualRewards steel bits +1 a bit to each held gun; the Boss kiosk repairs every gun to 100 at 1 gold a missing point, min 10 (Miniboss/zscript/rsqmb/kiosk.zs:60-61, 344); GBOVR "Armorer" +2 a level every 20 s (series.zs:87-107) |
| Break | "Lose the Gun at 0" off by default: a 0 gun stays at its worst band |

The curve (cnd.zs:135-180) is NOT monotonic. Workhorse: damage 1.0 -> 0.90 (70s) -> 0.80 (50s) -> 0.60 (30s), then
"the wild flip": 1.20 (20s), 1.50 (10s), 1.80 below 10, fire rate x1.25, with 7% backfire (1-5 HP chip) and 2% misfire
(4-12 HP). Bruiser (shotguns, chainguns) below 10: x1.9 damage, x2.2 pellets +4, x1.25 rate. Precision guns gain little
(x1.10) and lose accuracy (x2.8 spread).

Contradiction: with Lose the Gun off, a fully worn shotgun is the best version of the gun (x1.9 damage, +4 pellets,
faster), so the kiosk REPAIR sinks gold to make a gun weaker, and a player is rewarded for never repairing. The 30-60
band is the only real penalty zone. If Condition is meant as a sink, either the flip must stay worse in net (backfire
much harsher) or "Lose the Gun at 0" should be on so 0 is a cliff.

---------------------------------------------------------------------------------------------------------------------------

## 11. RSQ Flash and Flare (FlashFlare/README.md)

| Thing | Number |
|---|---|
| Flares | start 2 (topped to 2 after dying); boxes of 6, ~1 in 21 items, max 2 boxes a map; carry 24 |
| Flare hit | 4 damage; on a BD walker of <=100 HP and small size it burns 3 Fire every 6 tics for 5 s (~90): a flare kills a Common imp (80) or zombie (40) by itself. Legendaries/champions only under 25% health |
| Flashlight battery | 3 minutes on; recharges as fast while off; +5% a kill inside the beam; GBOVR "Battery" +1% a level every 5 s |

The battery is barely a resource (it refills by itself). Flares are a cheap, slightly overlooked kill tool against small
fodder at low tiers.

---------------------------------------------------------------------------------------------------------------------------

## 12. How the kit feeds the arcade loop

### 12.1 Gun Bonsai XP: who gets paid (GunBonsaiOffhandVR/ca.ancilla.bonsai/PerPlayerStats.zsc)

Costs (WeaponInfo.zsc:204-222, cvarinfo.txt:84-101): a gun's level N costs rsq_gb_level_cost (4000) x N XP; every gun
level pays 1 player XP; a player level costs rsq_gb_player_levels (3). The PLAYER POOL pays 1 player XP for every 4000 pool
XP, flat (AddPoolXP, PerPlayerStats.zsc:1002-1010). XP = damage x 1.0 (bonsai_damage_to_xp_factor), x(log10(spawnHP) - 1)
above 100 HP (PerPlayerStats.zsc:1409-1437). Score-to-XP is 0 (Gun Bonsai default), so Score points pay no XP.

| Kit damage | Paid to | Why |
|---|---|---|
| Punches with Melee Hands / gloves | the glove's own record (levels the glove) | Deliver's FistInflictor; Claim (gloves.zs:1507-1615; core.zs:158-178) |
| Ground Pound, Clear Out, headlock blows with a GLOVE in hand | the glove | RSQML.Blow claims for the glove |
| Ground Pound / Clear Out / headlock throw with GUNS in hand | LIKELY a gun in a hand (the live hand guess) | Blow returns the player when no glove (core.zs:161), no claim bracket, so ResolveCredit falls to ScoreHandFor (PerPlayerStats.zsc:1290-1310). Unverified on rig; the Whip solved the same problem with a credit.push bracket (Whip/zscript/rsqwp/fx.zs:44-64) |
| Grapple kick and everything the hook deals | player pool | IsSuiteHook bracket (PerPlayerStats.zsc:990-1000, 1486) |
| Distance Grab throws and their barrel blasts | player pool | IsSuiteThrow (980-988) |
| Barrels launched by a Melee blow (not via Distance Grab's hand-off) | UNCLEAR: no throw log entry, no claim | barrelfly.zs has no Claim; flag for a rig check |
| Brutal Doom kick / head kick / stomp | player pool | noGunCause (EventHandler) |
| Quick Grenade (grenade in neither hand) | player pool | NoGun's RSQGN_Grenade rule (273-282) |
| Grenade thrown from the hand | the RSQGN_Grenade weapon's record | hand.zs Throw claims |
| Saber cuts and throws | the saber's record | weapon self-claim |
| The Force (push, pull, grip, lightning, flung body) | the Force hand's record (else the saber's) | IsForceCause (PerPlayerStats.zsc:322-341) |
| ShieldSaw disc | the ShieldSaw weapon (disc.zs:100-115 Claim) |
| ShieldSaw bash/grind | inflictor is the player: hand guess (usually the off hand = the shield) |
| Whip | the whip, inside the claim bracket |
| Thrown gun | that gun's record, else the pool |
| Hits no gun claims at all | player pool (since 12-19) |

Imbalance: gun levels get dearer (level N = 4000N) while the pool is a flat 4000 per player XP. A gun at level 5 needs
20,000 XP for its one player XP; the same 20,000 of kick/throw/quick-grenade damage pays FIVE player XP. Late in a run,
no-gun damage is the cheapest road to player levels, and pool XP never levels a gun. Rough rate: 4000 pool XP is ~4000
damage on fodder of 100 HP or less, or ~2500 on 400-HP monsters (the log bonus at 400 HP is log10(400) - 1 = 1.6).

### 12.2 Score rows the kit triggers (Score/zscript/rsscore/glossary_data.zs:17-230)
The kit drives most of Score's style rows. Melee: Shoryuken, Triple Threat, Textbook, Flurry, Dempsey Roll, Glass Jaw,
Liver Shot, Knockdown, Seeing Stars, Wall Splat, Counter, Juggle, Air Combo, Meteor, Seismic, Ground Pound, Bouncer, Out of
My Way, Toss, Bowling, Human Shield, Meat Shield, Piledriver, Cut Loose, Butt Stroke, Red Mist, Field Goal, Swatted,
Return to Sender (+36 Hadouken), Bare Knuckle, Brawler (+30 on an imp). Grapple: Kick (+18). Distance Grab: Thrown,
Heavy Throw, Powder Keg, Air Catch, Clubbed, Body Blow, Full Hands, Throwaway, Aftershock. Grenade: Cooked, Contact,
Barbecue, Blindside, Tagged, Teeth, Trap Shot, Airburst, Civil War, Hold My Beer, Pin Pulled. ShieldSaw: Bank Shot,
Buzzsaw, Cleaver, Hurled, Boomerang, Homecoming, Shield Work, Shield Dash, Shield Wall, Hold the Line, Riposte, Eyes in the
Back. Saber: Run Through, Lunge, Twin Blades, Iaido, Impaled, Pulled In, Slammed, Choked, Unlimited Power, Back Off, Clash
Break, Double Throw, Deflect, Remote Down. Whip: Lashed, Wide Swing, Ground Crack. SlowMo: Stretched Second, Last Grain,
Revenge. Rig: Quick Draw, Hot Swap, Armory. Any melee: Weapon Master, Combo, the 2- to 6-Tool Combos (+12 to +72 on an imp),
and "Giant Slayer": a melee kill of a 400+ HP monster pays +500 on a Baron (x2 from 2000 HP: +4000 on a Cyberdemon).
Giant Slayer and the Tool Combos are the large ones: melee finishing a big monster is the best-paying kill in Score.

### 12.3 Boss meter
The Boss meter fills mostly from Score's per-kill style ("kill.style"), kill chains and GB XP
(Miniboss/zscript/rsqmb/bossfight.zs:5-15). Kit kills are style-heavy, so kit play fills the meter faster than gunplay.
Non-kill awards (training remote) do not fill it.

### 12.4 Rank
A kill is +0.05 whatever made it (rank.zs:56). The kit's Rank effect is through DOWN (net +2.0 a successful DOWN, -1.5 and
then -3.0 on death if it fails) and through avoiding heavy hits (-0.5 when half your health goes in 3 s; the Saber, the
shield, Guard and Hard to Kill all prevent those).

### 12.5 Gold
The kit earns no gold of its own. Kit kills of Bosses, Big Bosses and legendary champions drop the same gold bits as a gun
kill. Kit spends gold only through the kiosk's REPAIR (Weapon Condition, off by default).

---------------------------------------------------------------------------------------------------------------------------

## 13. The resources the player juggles

| Resource | Comes from | Goes to |
|---|---|---|
| Health | kill bits (25 a health bit; 15% of rolls, 50% drop, N = spawn HP/10 bits: an imp averages ~0.6 bits = 15 HP); map pickups (Distance Grab and Force Pull reach them); REVIVE (100/66/33%); training remote +25 a Remote Down; Gun Bonsai Leech etc. | monster damage (x0.25 under a cigarette; 0 through Saber/shield/Guard blocks; DOWN catches the lethal hit) |
| Armour | armour bits (10; 20% of rolls), up to 250; DOWN's bank (up to 250); no-bank REVIVE 100/66/33 | damage |
| Ammo | ammo bits (5 rounds; 65% of rolls, a fifth of them for non-held guns); pickups; REVIVE fills both mags; cigarette = no ammo used for 15 s; Ammo Belt card +20% reserve a level | guns. The whole melee kit uses none |
| Adrenaline | +12 a kill, +4 a near miss, +0.5 a HP lost, Adrenal card +4/level a kill; never while spending | held slow-mo (10/s of 100), burst 40, Crisis Dive ~30 |
| Grenades | start 3, map scatter up to 10, top-third REVIVE +1 | throws; cap 8/16 |
| Cigarettes | start 3, +1 a Boss kill, +1 top-third REVIVE | 15 s of x1.5 dealt, x0.25 taken, no ammo, 25% world |
| Flares | start 2, boxes of 6 (max 2 a map) | light, a burn kill on small fodder |
| Battery | recharges itself while off, +5% beam kill | flashlight |
| Weapon condition (off) | steel bits +1, kiosk 1 gold/point, Armorer card | -3 a big hit (>20) |
| Score points | every style row; Revenge; the training remote's flat awards | lives at >= 10,000 a life |
| Score lives | Score's bar | a failed DOWN; spending one resets the DOWN count |
| Rank | kills, chains, Boss wins, REVIVE +1.5, REVENGE +2.0 | DOWN -1.5, death -3.0, heavy hits -0.5 |
| GB player XP | gun levels (1 each, 4000N a level), the pool (flat 4000 a point: kicks, grapple, throws, quick grenades, unclaimed hits) | player levels (3 XP each) |

---------------------------------------------------------------------------------------------------------------------------

## 14. Broken, unbalanced or contradictory

1. **Training remote farm** (QuestSaber zscript.txt:6189-6201): unlimited rounds, escalating flat Score awards (600,
   1350, 1800, 2250 ... a round) and +25 HP every Remote Down, callable from the options menu anywhere. ~29k points and
   250 HP in ten rounds: about three Score lives on demand. Cap the rounds, pay nothing outside a "training" map, or route
   it through a non-Score row.
2. **DOWN is Rank-positive**: -1.5 +1.5 +2.0 = +2.0 for every successful get-up (rank.zs:73-76, 354-364), plus x1.5
   damage 10 s, free mags, up to 250 armour, invulnerability, and (top third) a cigarette and a grenade. Being killed is
   a reward. Suggest REVIVE pay back at most what DOWN cost, and REVENGE only on the monster that actually downed you.
3. **Free slow motion everywhere**: the shove (1 s every 12 tics, deliberate, no cooldown), grapple kicks, whip, blocks,
   barrels. The adrenaline meter gates only the key/wrist/dive; the shove alone can hold the world at 35% for free and
   feeds "Stretched Second" on every kill.
4. **Wrist cross default is the burst, not the toggle**: rsqsm_gesture_burst = true (CVARINFO:66), so the wrist cross
   costs 40 adrenaline for 4 s; README's first row describes the toggle.
5. **Weapon Condition's wild flip rewards neglect** (cnd.zs:135-180): a gun at 0 is x1.8-1.9 damage and faster; repair
   (gold) makes it weaker. Off by default, but contradictory as a gold sink.
6. **Pool XP vs gun XP**: flat 4000 per player XP vs 4000N per gun level (12.1). No-gun damage becomes the cheapest route
   to player levels as guns level up.
7. **Possibly mis-credited XP**: Ground Pound / Clear Out / headlock blows with guns in hand use the player as the
   inflictor with no claim bracket, so they likely pay the hand-guessed gun; Melee-launched barrels have no throw-log
   entry. Both need a rig check (the Whip's credit.push bracket is the pattern to copy).
8. **Dead GBOVR hooks still advertised**: SlowMo's Longer/Cheaper/Deeper/Lean Dodge/Matrix, Melee's Star Punch, Juggle,
   Catch, Parry, Release, Taunt, Slam, Headlock Uppercut, Rage; Grenade's tree; ShieldSaw's and Saber's upgrade numbers.
   GBOVR "loaded" is hard-wired 0 (GBOVR core.zs:286). README rows still describe them as reachable.
9. **README vs CVARINFO**: Melee Ground Pound and Clear Out are ON in CVARINFO (Melee/CVARINFO.txt:62, 65) but the README
   table says default Off; SlowMo's Grenade Blast and Over-Under Blast are ON (SlowMo/CVARINFO.txt:105-106) but the README
   says Off; down.zs:16-18 header lists the old 1/0.5/2/10 s time-per-monster.
10. **Two "Heavy Hands"**: Melee's freeze-and-knock move and GBOVR's +10%/level Melee-damage card share a name.
11. **ShieldSaw disc execution**: anything at or under 250 current health is gibbed (DMG_FORCED) by a free, reusable,
    5-target throw (disc.zs:586-597). Strong at low/mid tiers; it naturally fades as tier health rises.
12. **Cigarette stacking**: x1.5 dealt, x0.25 taken, bottomless magazines, 60 world-seconds, stacking with colour power
    and Comeback (up to ~x4.3 dealt). Supply (3 + one per Boss + top revives) is the only brake.
13. **Whip text**: Score's "Misdirection" row lists the Whip as a mod that sends shots back; the Whip has no shot return.
14. **One adrenaline meter for all players** (README Limits): in co-op one player's slow-mo spends everyone's meter.
