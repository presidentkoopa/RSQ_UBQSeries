# GBOVR gameplay: what Gun Bonsai does, what we fixed, what to build (2026-12-18)

Owner 19:31: "lets bugfix and gameplay tweak existing ones based on what we know about our RSQ series and our
BDXMVE / ColorfulHell / CHplus / BABEL monsters ... map clear bonuses ... respec ... starting player levels ... max health
... the concept of bandoliers is good but [it's] bugged with bd so we need our own idea that works."

Sources: a code read of Gun Bonsai 0.10.6 (ToxicFrog, MIT, tag `gun-bonsai-0.10.6`; every upstream change since), Brutal
Doom brutal22test6's actors, and the descriptions (only) in SoM's addon thread (forum.zdoom.org t=78910). None of SoM's
files was downloaded or read; every idea here is built on Gun Bonsai's own hooks and our code.

**Note:** the 11-25 rule ("i just want GunBonsai OffhandVR, we don't want to add anything to it") removed the trees and
the old Unlock RSQ Features switch. The owner reopened additions on 12-18. Everything new below gets one master row,
**GBOVR Extras** (On by default for the series), so Off is Gun Bonsai with two hands and our fixes, nothing more.

---

## 1. How Gun Bonsai works today

- **XP**: damage dealt is XP (x `bonsai_damage_to_xp_factor`). A monster over 100 hp pays a log bonus (about 1.8x for an
  Arch-vile, 2.6x for a Cyberdemon). Overkill pays nothing.
- **Gun levels**: level n costs `base cost x n` (linear; ours: `rsq_gb_level_cost` 4000). Melee and "wimpy" guns cost
  half, explosive and BFG guns 1.5x.
- **Player levels**: one every N gun levels (`rsq_gb_player_levels` 3; Gun Bonsai's 7).
- **Offers**: each level, N upgrades (default 4) drawn uniformly at random from every upgrade the gun is suitable for
  (`Registry.PickN`). No weighting, no rarity, nothing remembers what you passed on.
- **Upgrade levels**: each pick of an upgrade you already have adds a level. Some have caps (Rapid Fire 10, Homing 12,
  Indestructable 4, Intuition 2, Juggler 1).
- **Elements**: four (fire, poison, acid, lightning). At most two per gun, and one at a time "in progress": basic ->
  intermediate (basic at level 2) -> one of two masteries (intermediate at level 2, the other mastery not taken).
  Elemental Synthesis (beam, wave and the like) once a gun has two elements and neither is still in progress.
- **Toggling and tuning** (the STATUS screen): every upgrade can be switched off or tuned down to any level up to its
  cap. Gun Bonsai's reason is compatibility: an upgrade that misbehaves with a mod (Juggler, Bandoliers), or one you
  don't want right now (Homing on a rocket you want to aim). **Nothing is given back for switching one off**, and a
  switched-off element still fills one of the two element slots.

### Why would anyone turn an ability off? Ideas that make it a choice

1. **Overcharge (trade-off, our pick)**: switching an upgrade off on a gun banks its levels as *charge* for the gun's
   other upgrades: each banked level gives +1 effective level to every other active upgrade, up to +3. A gun with HE
   Shots off and three other upgrades on hits harder elsewhere. Tuning down banks the difference the same way.
2. **Loadouts**: two saved sets per gun (A/B), swapped from the STATUS screen or the Wheel: a crowd setup (Submunitions,
   Fragmentation) and a boss setup (Thunderbolt, HE).
3. **Free the element slot**: an element switched off for a whole map stops counting toward the two-element cap, so a
   third element can be started; switching the old one back on later pauses the newest. (Lets a gun chase a set.)
4. **Respec refunds** (section 4): the honest version: take an upgrade back off and get its levels to spend again.

## 2. Fixed today (pushed, untested in game)

| What | Where |
|---|---|
| BD22's head hitboxes were monsters to Gun Bonsai: head shots paid XP for the hitbox's damage, not the monster's (rig: 119 for the hitbox vs 166 for the Baron's real 80), every upgrade fired on an invisible head (HE one-shot), head-shot kills were nobody's | EventHandler.zsc, PerPlayerStats.zsc (NoteHelperHit / TakeHelperHit), util.zsc IsBDHelper |
| HE Shots, Explosive Death, Submunitions: DamageType "Extreme" -> PainType (upstream's own BD fix, 2025-06) | Explosive / ExplosiveDeath / Submunitions.zsc |
| Leveling a tuned-down upgrade lost the level (upstream 0.10.7) | UpgradeBag.zsc |
| Lightning: VM abort on a removed shocked monster; Revivification with no upgrade; VFX +NOINTERACTION (upstream) | Lightning.zsc |
| Decoy Flares' range test backwards (redirected only the far seekers) | DecoyFlares.zsc |
| ECM, Decoy Flares, Aggressive Defence walked every actor in the level each tic / hit | the three .zsc |
| Aggressive Defence shot down BD22's flying gore and allies' shots | AggressiveDefence.zsc |
| Spreads, Cleave, Sweep, chain lightning, Thunderbolt hit head hitboxes | util.zsc MonstersInRadius |
| Ammo Leech: VM abort when a replacement spawns nothing | Leech.zsc |
| Backing out of a level-up cost the level's XP: now it waits (owner 19:13) | EventHandler.zsc DeferLevelUp, rsq/ui/menus.zs |

## 3. Still open from the code read

- **Rapid Fire + LegenDoom: can't drop the weapon** (SoM's report). Our Rapid Fire is already our own copy; whether it
  still blocks a drop depends on how LegenDoom / BD22 VR's RSLD layer drops a gun. **Test**: a legendary gun, Rapid
  Fire 4+ (`netevent bonsai-debug,w-up,::RapidFire 4`), try the drop. If it fails, skip SpeedUp while the gun is in a
  state outside Ready/Fire (resolve its Ready and Fire labels and test `InStateSequence`).
- ~~BD22's dying bodies die twice.~~ **Fixed 12-18 20:34** (util.zsc IsDyingBody, PerPlayerStats.OnKill; rig: a DyingImp
  set off Explosive Death before, nothing after). Damage XP on them stays.
- **Homing Shots and Revivification** pick targets with the engine's own search, which can choose a head hitbox or a
  dying body. Check with a homing rocket at a Baron.
- **Bandoliers breaks BD22** (and SoM says so): it multiplies *every* Ammo item, and BD22 uses Ammo items as
  magazines (`Clip1`, `BDPistolAmmo`, `DoublePlasmaAmmo`), stamina (`UsedStamina`) and vehicle state (`TankReady`,
  `VehicleSpeed`): bigger magazines, broken stamina, vehicles. Unregister it in our BONSAIRC and replace it (5.4).
- **Offers are uniform.** Nothing weights them; a gun can be offered Juggler at every level. See 5.6.
- **Upstream since 0.10.6, MIT, ours to backport**: a configurable XP curve (stainedofmind's work, merged by ToxicFrog
  with credit), `bonsai_forced_upgrades` (always offer named upgrades), respec interval (periodic reroll), and a
  `bonus_levels` API. Each is a small port.

## 4. The owner's yes list

### 4.1 Map Clear Bonus (owner: "cool idea") -- BUILT 12-18 (rsq/zscript/mapclear.zs)
Built as: the gun that earned the most XP on the map gets the level at once (no token yet); kills 90%, secrets 100%, items
off by default; once a map. Still to do from below: the growing cost, the token, a STAGE CLEAR banner and RSQ Score's tally.

Clearing a map pays a free weapon level, arcade STAGE CLEAR style.
- Goals per map: kills %, secrets %, items % (each On/Off and a threshold), plus ALL CLEAR on top.
- Points toward the next free level; the cost grows (1, 2, 3 ...) so it stays a bonus.
- The reward is a **level token**: used on the gun in hand from the STATUS screen (a "+1 LEVEL" card), so the player
  picks the gun. Granted through Gun Bonsai's own path (`info.AddXP` to the next level), so the level-up screen runs
  as usual.
- Series tie-in: RSQ Score shows the STAGE CLEAR tally; Visual Rewards gets a STAGE CLEAR banner and the level-up
  band on the gun (FX Lab Guns' white band already exists). Our monster sets (XMVE, ColorfulHell / CH+, Babel) add
  -COUNTKILL helpers and resurrectors: the kill % uses the map's own counted kills, so they don't skew it.

### 4.2 Respec (owner: "good idea") -- BUILT 12-19 (rsq/zscript/growth.zs)
Built as GBOVR menu SafeCommands (the engine's Yes / No), not STATUS screen rows yet.

- **Respec this gun**: its upgrades come off and its levels come back as unspent levels (the level-up screen runs
  once per level). Player XP it earned stays (no free player levels: only the gun's own levels are refunded).
- **Respec player**: same for player upgrades.
- A STATUS screen row with a confirm (the `denied` buzz on No, `confirm` on Yes), not a console command.
- Gun Bonsai's `bonsai-debug,reset` shows the state that must be cleared (WeaponInfo upgrades, OnDeactivate first).

### 4.3 Starting player levels (owner: yes) -- BUILT 12-19
- A row, 0-10, given on a new game only (`WorldLoaded` on map 1 with no saved stats), through the player level-up
  path so each one is chosen. Pairs with 4.1 for a "start strong" arcade mode.

### 4.4 Max Health (owner: yes, reconcile with BD22) -- BUILT 12-19 (RSQGB_Upgrade_MaxHealth; BD22 VR Reloaded
3.0.6.1 never writes the pawn's stamina: its "stamina" is BD's UsedStamina sprint item)
- BD22's Medikit2 / Stimpack2 / HealthPlus are plain `Health` items with no MaxAmount: they heal to the player's max
  health, which includes `stamina`. So the upgrade raises **`stamina`** (+10 per level, cap +50): BD's pickups heal to
  the new max with no patch. The LifeSphere (soul sphere) gives `SoulSphereHealth`, its own 200 cap: leave it.
- Check against BD22 VR Reloaded's own health systems before building (that repo owns the marine).

## 5. Our own ideas (to decide)

### 5.1 Bandoliers, our way: **Ammo Belt** (and the owner's magazine idea) -- Ammo Belt BUILT 12-19 (reserves only; in BD22 the reserve is AmmoType1, the magazine AmmoType2: the test is a backpack amount above 0). Big Mag not built.
Owner 12-19 00:44: "raising the magazine is a cool idea, im sure there's a different way to do it." Bandoliers grows a
magazine by raising its Ammo item's MaxAmount, and BD22 reads that as the magazine size only where its reload code
asks MaxAmount; elsewhere its weapons hard-code the size. To look at: how BD22 VR Reloaded's guns fill a magazine
(their reload states and its magazine counter), so a **Big Mag** upgrade can change the size where the gun itself
decides it, per weapon class, instead of every Ammo item's cap.

Raises *reserve* ammo only. A reserve pool is an Ammo class that some weapon uses as its AmmoType2 *and* that has a
pickup (BackpackAmount > 0); magazines (AmmoType1 with a reserve beside it), counters (no pickup, no weapon) and
vehicle ammo are left alone. Re-applied on every new ammo type picked up (Gun Bonsai's only ran on activate). BD22
VR's magazine counter is the reference for which is which.

### 5.2 Dual-wield synergies (the series' two hands)
Gun Bonsai VR already knows each hand's gun. A synergy is a bonus when the two hands' upgrades combine:
- **Crossfire**: both hands hit the same monster within 0.5 s: +25% to the second hit, and each hand's elements apply
  from either hand's shots (fire + poison = a mixed burn).
- **Element pair**: one element on each hand (fire / lightning) unlocks that pair's Elemental Synthesis without both
  being on one gun.
- **Hammer and anvil**: a melee hand (saber, ShieldSaw, glove) plus a gun hand: a melee hit marks the monster; the
  gun's next shot on it crits.
- **Twin set**: the same gun class in both hands shares one upgrade bag's levels at 50% each (akimbo pistols).
- Shown on the STATUS screen between the two cards, and on FX Lab Guns as a shared glint on both guns.

### 5.3 Shader tie-ins (FX Lab Guns, Monster Recolour / tiers)
- The gun's level shows on the model: a faint vein per 5 levels, the element's look already rides on top.
- A monster carrying our DoTs reads them in its recolour (burning, poisoned, acid, shocked tints) instead of Gun
  Bonsai's particle spray, which is cheaper on the Quest (one shader uniform vs. a particle every tic per burning monster: the DoT draws its VFX on each 1-tic frame).
- A synergy hit (5.2) pulses both guns.

### 5.4 Questions the owner raised, to check before designing
- **The saber's high jump only when equipped**: could become a player upgrade (Leg Day: +jump everywhere, more with a
  melee weapon in hand). Check QuestSaber's code first for how the jump is given.
- **Throwables lock on to different numbers of things**: a player upgrade could set one shared lock count for Grenade,
  ShieldSaw and FnF (their lock-on rows). Read each mod's lock-on before proposing a number.

### 5.5 New upgrades from the thread's list, judged for us
- **Powerup Boost** (longer powerups): fits; BD22's powerups are stock-based. Additive powerups only get the boost on
  the first pickup (a GZDoom limit).
- **Calmer Submunitions** (a fixed fuse, a count option): wanted for the Quest: Submunitions at high level is the
  heaviest upgrade we ship (3+level grenades per kill, each bouncing for level x 5 s).
- **Ammo Reserves**: skip, 5.1 covers it.
- **XP curve / Elemental level requirement / Always offer Damage**: settings rows, small (the first is upstream's).

### 5.6 Offers that feel arcade
- **Weighted offers**: an upgrade passed on three times drops out of the next two offers; an upgrade you own is twice as
  likely (builds deepen).
- **Rarity**: a 10% chance an offer card is GOLD (+2 levels). The card already has a frame to light up.

## 6. Legendaries in two hands -- DECIDED: SPLIT (owner 2026-12-19 01:03: "split") -- BUILT: BD22 VR Reloaded 3.0.6.2 + RSQ Miniboss (12-19, rig-tested; headset pending)

"if i currently have a legendary rifle and i buy another one from a kiosk, it can go to the offhand / dual equivalent,
right? or ... just have it overwrite ... we need to have a plan on how to handle a third legendary. im leaning towards not
splitting them, but we lose so much possibility that way."

**Today** (BD22 VR Reloaded 3.0.6.1, zscript/rsld/l1_legend.zs, kiosk.zs): one legendary per gun TYPE. Its off-hand copy
(RSQ_Off_<Gun>) and its Purist / Dual copies share the record (RSLD_Data.BaseGun). The kiosk sells only to a gun with no
legendary ("guns" "free"; "give" leaves a second one lying, 2), so a second legendary Rifle is never offered.
LegenDoom's own LD<Slot> tokens are a mirror of the hand(s) (main first). The effects themselves are BD22 VR's own and
already ask per hand (RSLD_Legend.Hand(p, hand)).

**Recommended: split by hand, the buying hand chooses.**
- Records keyed by gun AND hand: the off-hand copy gets its own record. Dual copies stay with the main hand's.
- The kiosk already works by hand (point a hand, pull that trigger): **the hand that buys gets it**. A Rifle with a
  legendary in the main hand can still be sold one for the off hand.
- **The third**: buying with a hand whose gun already has one REPLACES that hand's (the compare card already shows
  "yours" for the offer: it reads that hand). No inventory of spares, no menu: the hand is the slot.
- Gun Bonsai VR already keeps a WeaponInfo (and its LegenDoom data) per hand's gun; the gauge row already draws per hand.
- Costs: LegenDoom's own pickup / info screens mirror one power per slot (main hand first; our card and gauge row show
  both); Miniboss's kiosk offers a gun while either hand's copy is free; BD22 VR Reloaded's record (RSLD_GunBind) and
  "free" / "give" / "yours" take a hand. Work is in the BD22 VR Reloaded repo (lane L1) and RSQ Miniboss's kiosk.

**Not splitting** (the owner's lean): the second buy overwrites the gun's one legendary (give with replace true), the
compare card says REPLACES. Smallest change: the kiosk stops filtering to free guns. Loses: two powers on one gun type.

## 8. Overcharge, the series player pool, player XP -- DECIDED (owner 2026-12-19 01:57) -- BUILT 12-19 02:08+ (helmet free, Big Boss +2; first cards Adrenal, Battery, Armorer)

Movement stays as it is (owner 01:48: "we are keeping movement as-is"); GBOVR is open again for these.

**On/off: OVERCHARGE** (section 1, idea 1). Switching an upgrade off on the STATUS screen banks its levels as charge:
each banked level is +1 effective level on every other active upgrade of that gun (that hand's), up to +3; tuning one
down banks the difference. Player upgrades the same way. STATUS shows it ("+2 OVERCHARGE"). Open: does switching off a
gun's legendary (now per hand, BD22 VR Reloaded 3.0.6.2) bank charge too (proposed +2)?

**Player levels: ONE SERIES-AWARE POOL, NOT TREES.** (12-19 02:55: all of section 8 is behind Expanded Gun Bonsai, off by default. Built: Adrenal, Battery, Armorer, Steady Eye, Prospector, Heavy Hands, Hang Time, Grenade Belt, Long Arm, Ammo Belt. Quick Draw not built: a draw's speed is each weapon's own raise states.) New player upgrade cards, each offered only when its mod answers
its service (IsSuitableForPlayer asks it). GBOVR owns the level; the mod reads it through RSQGB_Service (a new request,
e.g. GetInt "perk", "<Class>", objectArg the pawn) or GBOVR pushes it through the mod's own hook. No tree screens, no
per-mod pages (the November trees were removed 11-25; this must not grow back into them). First batch, proposed:
Adrenal (SlowMo adrenaline.add on kills), Steady Eye (+1% base crit a level, Score), Heavy Hands (Melee punch power),
Hang Time (Grapple g2.addtime), Bandolier Belt (one more grenade, Grenade: our BD-safe Bandoliers), Long Arm (Distance
Grab reach), Armorer (Gun Cards cnd.repair each map), Lucky (Score gold a kill), Battery (Flash and Flare
battery.add), Quick Draw (Tactical Rig draw time). Each needs its mod's number checked before it is built.

**Player XP: four sources.**
1. Gun levels, as now (one player level every 3).
2. **Kills made without a gun**: punches, grapple kicks, barrel throws, grenades (**quick grenade counts**: owner),
   saber, whip. Today they feed nothing (no gun to level).
3. **A won Boss fight** (RSQ Miniboss): one player level; the Big Boss's to be decided.
4. **The kiosk's player level offer** (owner: "a fourth option into Kiosk ... our tactical rig marine helmet as the
   visual ... selecting it gives us a player level instead of a legendary"). Taking it is the kiosk's one purchase
   ("one weapon per kiosk"); it shows Tactical Rig's helmet (MODELDEF rsqtr_helmet, the Doom Eternal Classic Slayer
   helmet from RS_VRBody), with a stand-in when Tactical Rig is not loaded. A Boss kiosk holds 3 offers (NOFF 5): the
   helmet is a 4th. A Big Boss kiosk holds 5: a 6th place, or one of its offers. Price: to decide (gold, like the rest).

**Capstones: LATER.** Owner: "positive and negative choices with interesting 'penalty bonuses'": every Nth player level,
pick between two perks that each carry a cost (a boon with a drawback). Not designed yet.

**Build order proposed:** (a) player XP from no-gun kills and quick grenades, and the Boss win; (b) the kiosk helmet;
(c) Overcharge; (d) the pool, a few cards at a time, each rig-tested against its mod.

## 9. Per-gun cards: alt-fires you level and switch on and off -- PLANNED (owner 2026-12-19 06:27 and 06:29; not built)

Owner: "we scale them up to 5 or 3 sometimes like gold rush. and maybe another time we come up with 3 - 5 per gun ...
a few fun alt-fires and the player can level them up on and off. this could be a parallel system to BD's LegenDoom
integration, since RSQ is modular, not inherently BrutalDoom designed, and has multiple weaponsets"; "we can look at
LegenDoom and ask what might be fun to alter into a specific weapon thing. like, the shotvolver gets homing lasers".

- **What it is:** 3 to 5 cards for each gun, each an alt-fire or a change to how that gun fires, 3 or 5 levels each
  (as the player cards are), offered on that gun's level-ups and switched on and off on STATUS.
- **Why it fits what is built:** Gun Bonsai already offers upgrades by weapon class (`IsSuitableForWeapon`), a card can
  be switched off, and Overcharge (section 8) already pays the gun's other cards for a switched-off one. No new screens.
- **Why it is the parallel to LegenDoom:** a legendary needs BD22 VR Reloaded and LegenDoom. With VanillaPlus, WoS
  Reloaded or GNRC Reloaded loaded, a gun has no second layer and RSQ Miniboss's kiosk has nothing to sell. Per-gun
  cards work with any weapon set (keyed by the set's own classes, a table a set).
- **The idea pool:** LegenDoom's 182 effects (RSQ_BrutalDoom_Reloaded `rsld/tables.zs`; design/econ/legendoom.md
  Appendix A), each recast as ONE gun's own card where it is fun there: the Shotvolver's homing lasers (Seeker), and so on.
- **The kiosk on a set without LegenDoom:** it could sell a level of one of the gun's cards in place of a legendary.
- **Sizing:** as the player cards (design/ECONOMY.md 5): one level is worth about one kiosk purchase on that gun.
- To decide when the owner comes back to it: which guns first, and whether a gun's card and a legendary stack.

## 7. GBOVR with the rest of the series (ON HOLD: owner 2026-12-19 01:03, "unwilling to proceed further on GBOVR without
first scoping an arcade movement system": design/HANDOFF_ARCADE_MOVEMENT.md)

### 7.0 (header kept) (owner 2026-12-19: "we have shieldsaw and saber and grenades ... RSQ Monsters has
a challenging set, and the colored Tiers are lethal")

Facts checked 12-19: XP already follows the tiers (RSQ Monsters raises StartHealth, so damage XP and Gun Bonsai's
spawn-health bonus rise with the colour, to x2.5 health at Red). The series' melee weapons level as MELEE (bonsairc.rsq).
GBOVR already has Style XP from RSQ Score (rsq/zscript/stylexp.zs). Every mod below exposes a service or token by name.

### 7.1 Signature upgrades for the series' own weapons (Gun Bonsai upgrades, IsSuitableForWeapon by class)
- **QuestSaber**: *Riposte* (a shot your blade deflects homes on its shooter, +damage a level); *Long Throw* (the
  thrown saber rings one more monster a level).
- **ShieldSaw**: *Ricochet* (the thrown shield chains to one more marked monster a level); *Bulwark* (a block refunds
  health); *Grinder* (the held saw's grind damage).
- **Whip**: *Long Lash* (swing arc and reach); *Shockwave* (the crack's knock-up radius).
- **Melee fists**: *Iron Fist*, *Headlock Throw* damage.
- **Grenade** (held items, not Gun Bonsai weapons): player upgrade *Demolitions* (cook window, blast radius, an extra
  pin-pull type).

### 7.2 Player abilities from the series' movement and tools
- *Bullet Time* (SlowMo: longer, cheaper; Crisis Dive hang time). *Hookshot* (Grapple: kick damage, faster re-hook).
- *Strong Arm* (DistanceGrab: barrel throw damage and range). *Long Legs* (the saber's equipped-only high jump as a
  player-wide upgrade, more with melee in hand; check QuestSaber's jump first).
- *Lock-On* (one shared lock count for the saber throw, ShieldSaw ring and FnF; read each mod's lock first).

### 7.3 Answering the colour tiers (they are lethal)
- Tier powers to counter: Green acid patches, Brown heal / shield aura, Red rage and death bolts, plus each colour's
  damage x1.11..1.83. Defensive player upgrades aimed at them: *Hazmat* (acid patch damage, check its damage type against
  Gun Bonsai's HazardSuit), *Disruptor* (a hit stops a Brown's heal pulse for 3 s), *Executioner* (+damage to a raging Red).
- *Tier Hunter*: XP x(1 + 0.1 a colour above Common) on top of what the health already pays, so climbing the ladder is
  how you level fastest (the arcade answer to "lethal").
- Miniboss: *Exploit* (+damage to a WEAK! point, longer CRITICAL!); the kiosk's legendary on a gun with Gun Bonsai levels.

### 7.4 Two hands (section 5.2 kept): Crossfire, Hammer and Anvil (saber / ShieldSaw / fist hand + gun hand), Twin Set.
