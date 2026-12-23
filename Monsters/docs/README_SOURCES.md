# RSQ Monsters: where each README claim comes from

Commit read: 678a73284 (2026-11-27); updated for the owner's answers F1, F2, F3 and F7 (2026-11-27, line numbers of RS_Retier.zs, RS_Roster.zs and RS_ScoreReadout.zs moved to the new code). Paths are inside `Monsters/` unless they start with another mod's folder.
Short names: `R` zscript/monsters/RS_Retier.zs, `B` zscript/monsters/RS_BDTier.zs, `D` zscript/monsters/RS_BDTierData.zs,
`O` zscript/monsters/RS_Roster.zs, `C` zscript/monsters/RS_Carry.zs, `A` zscript/monsters/RS_BDArt.zs,
`S` zscript/monsters/RS_ScoreReadout.zs, `G` zscript/monsters/RS_Diagnostics.zs, `MR` zscript/monsters/RSQ_MonsterRows.zs,
`P` zscript/monsters/plus/RS_PlusEX.zs, `T` zscript/monsters/chshared/RS_TravelBeam.zs, `ZF`
zscript/monsters/zombieman/RS_ZombiemanFX.zs, `M` MENUDEF.txt, `V` CVARINFO.txt, `VP` CVARINFO.plusex. Each line number
is the line that does the thing.

What was read: every definition lump (MAPINFO, CVARINFO, CVARINFO.plusex, MENUDEF, RSQBIGBS, CREDITS, TRNSLATE,
TRNSLATE.plusex, TEXTCOLO, the SNDINFO.plusex header) and, whole, every system file: rsqmn_lookup.zs, RS_Act.zs,
RSQ_QuakeFeel.zs (deleted since: F3), RS_Roster.zs, RS_Retier.zs, RS_BDTier.zs, RS_BDTierData.zs, RS_Carry.zs, RS_BDArt.zs,
RS_ScoreReadout.zs, RS_Diagnostics.zs, RSQ_MonsterRows.zs, RSQ_MonsterMenu.zs (the shared menu copy), chshared/RS_CHShared.zs,
plus/RS_PlusEX.zs, and the heads of chshared/RS_MonEvents.zs and chshared/RS_TravelBeam.zs (its Fire and speed code).
The 34 family files and the nine Plus body files (about 80,000 lines of Colourful Hell's monsters, ported state by state)
were read by their class tables (every class, its Tag, Health and parent, by script), their spawn dials and gate stubs,
and every line that names a setting, a service or another mod; not every attack state. So the README names each
ColorfulHell monster and its health but does not describe each one's attacks. Not read: MonsterRecolour/, any BDXM file,
tools/, docs/ (owner's rule and the brief).

## Intro

| # | Claim (short) | File:line | Function |
|---|---|---|---|
| I1 | Thirteen colours by strength, 1 Common .. 13 White | R:23, R:39, O:153 | RS_TierLadder.MaxTier; RS_RosterHandler.TierOf |
| I2 | Monster Set: Vanilla 0, BD22 XMVE 1 (default), ColorfulHell 3 | V:23, M:31, O:319, O:333 | RS_RosterHandler.CheckReplacement |
| I3 | Monster Tier is `rsq_mon_worldtier`, menu Common to Red | V:44, M:207, M:226, B:683 | RS_BDTierHandler.WorldTier |
| I4 | 17 families x 13 colours; the EX bosses; Plus bodies | R:38, R:65, P:10, P:22 | RS_TierLadder.ClassFor |

## How to play

| # | Claim (short) | File:line | Function |
|---|---|---|---|
| H1 | BD22 XMVE with Brutal Doom: no replacement; Brutal Doom found by three class names | O:319, O:321, O:256 | RS_RosterHandler.CheckReplacement; BDLoaded |
| H1 | Each monster with a family gets a kit at entry + Monster Tier - 1; at entry nothing changes | B:1120, B:1130, B:1134, B:1142, B:1147, B:88, B:221 | RS_BDTierHandler.WorldThingSpawned; RS_BDKit.Active; Look |
| H2 | Without Brutal Doom: Vanilla (the id class, replacement null) | O:322, O:333, O:336 | RS_RosterHandler.CheckReplacement |
| H3 | Every 8 tics the change is seen; kits move by the difference through RequestKit (flash); ColorfulHell bodies by their rung through Request | B:1305, B:1308, B:1328, B:1346, B:1347 | RS_BDTierHandler.WorldTick |
| H3 | New monsters take the map's tier; the setting read while a map loads is capped at Red too (F1) | B:1142, R:1069, R:1074 | RS_BDTierHandler.WorldThingSpawned; RS_Retier.WorldTier |
| H4 | Wait random 5..25 tics; every 3 tics the coming colour full bright, then its own; a new target restarts the wait | R:982, R:1234, R:1236, R:1237, R:1240, R:1209, R:975, R:1006 | RS_Retier.Request; RS_RetierJob.Tick; FlashTrans; RequestKit |
| H5 | Health: even rise to min(family's tier-10 value, 2.5) at Red; family values Cacodemon 2.08, Lost Soul 2.4, Arachnotron 2.0 | B:143, B:146, B:147, B:149, D:14, D:15, D:21 | RS_BDKit.HPCurve |
| H5 | Damage table 1.11 Green .. 1.83 Red | B:182, D:83 | RS_BDKit.Apply; RS_BDTierData.Dmg |
| H5 | Speed never under x1, family table (x1.0 to x1.5 at Red); pain chance by family table | B:199, B:200, B:208, D:33, D:58 | RS_BDKit.Move |
| H6 | Painted frame by full path `rsrecolour/<colour>/<LUMP>.png`, else the tint; Painted Colour Art row | A:248, A:249, A:459, A:173, V:48, M:230 | RS_BDArt.Art; Tick; On |
| H7 | Pieces of a coloured body get its hue: master, maker, nearest removed or dead body | B:1048, B:963, B:966, B:975, B:1062 | RS_BDTierHandler.Carry; TintFrom |
| H7 | Blood, smoke, fire, sparks, casings, puffs, pickups keep their own look | B:835, B:847, B:863, B:866, B:1053 | KeepsOwnLook; OwnLookName; Carry |
| H8 | Fatality: GoFatality on the player; the last kill's colour; the player's frames from the art only | B:1267, B:1274, B:1279, B:1280, B:982, A:90, A:413 | Fatalities; TintFrom; RS_BDFatalHue; RS_BDArt.Tick |
| H9 | Green: shot mark kind 2, patch 105 tics; a hit leaves a patch, one a second; 5 poison a second within 48 + radius | B:1164, B:607, B:572, B:1205, B:587, B:588, B:582 | Shot; RS_BDShotMark.DoEffect; RS_BDPatch.Put; Tick; WorldThingDamaged |
| H10 | Blue: shot x1.2 speed; zap 8 plasma within 48 + radius, sight from the spot | B:1168, B:1167, B:615, B:616 | Shot; RS_BDShotMark.DoEffect |
| H11 | Purple: one twin 6 degrees off, once per attack tic | B:1172 | Shot; Twin |
| H12 | Cyan: ice-tinted shot; hit gives RS_BDIceSlow (35 tics, x0.5); hop every 20 tics, aim within 6 degrees, 1536 units, 40 in 100; ice x0.2, fire and melee x1.5 | B:1174, B:1207, B:524, B:525, B:314, B:381, B:379, B:382, B:241 | Shot; WorldThingDamaged; RS_BDIceSlow; DoEffect; Hop; ModifyDamage |
| H13 | Brown: every 105 tics, same side within 512: +full/20 health; nearest gets RS_BDShield 70 tics, half damage; tan sparks | B:315, B:400, B:402, B:406, B:415, B:490, B:497 | DoEffect; SupportPulse; RS_BDShield |
| H14 | Yellow: flame patch 70 tics; hits ignite: 2 fire every 10 tics for 70 tics; fire x0.5, ice x1.2 | B:1175, B:572, B:589, B:1208, B:637, B:512, B:242 | Shot; RS_BDPatch; RS_BDFx.Ignite; RS_BDBurn; ModifyDamage |
| H15 | FireBlu: blue twin 4 degrees off; fire x0.25; death blast 64 over 128 | B:1176, B:243, B:1240 | Shot; ModifyDamage; WorldThingDied |
| H16 | Gray: speed 0.8, pain 0, explosions x0.5, rest x0.65, grey shot | B:201, B:209, B:244, B:1177 | Move; ModifyDamage; Shot |
| H17 | Red: rage at half health or in Pain; x1.4 speed, pain 0, missile chance at most 0.125, red particles; ice x1.4; 3..5 bolts of damage 3 | B:91, B:319, B:202, B:209, B:212, B:325, B:246, B:1242, B:536 | RS_BDKit.Rage; DoEffect; Move; ModifyDamage; WorldThingDied; RS_BDBolt |
| H18 | A summon takes the higher of its colour and its master's; a Lost Soul within 128 of a kit Pain Elemental | B:359, B:368, B:371 | SummonerLink |
| H19 | Rising out of a body mid-map: the body's rung | B:1032, B:1145, B:1146 | BodyRung; WorldThingSpawned |
| H20 | Every RS_ monster: NOICEDEATH | R:1350, R:1351 | RS_RetierHandler.WorldThingSpawned |
| H21 | ColorfulHell change swaps the class; wound share; Champions, LegenDoom, UE carried; Score census moved; no kill counted | R:1088, R:1103, R:1105, R:1130, R:1136, R:1140, R:1162, C:87, C:400 | RS_Retier.Swap; ScoreHandOver; RS_Carry.Take; RS_CarryLast.Carried |
| H21 | On Tier Change default 1: full only on an instant change; the flash path is not instant | V:34, R:1027, R:1031, R:1258 | RS_Retier.FullHealth; RS_RetierJob.Tick |
| H22 | Ladder health for a body from a change or a tier above Common; Black and White keep their own (0) | R:1051, R:1055, R:1109, R:1383, D:159, D:162 | RS_Retier.LadderHealth; RS_BDTierData.Envelope |
| H22a | A Spectre stays a Spectre (F2): FireBlu is RS_FireBluSpectre2 (+STEALTH) on the ladder; a body two families share answers to the family that asked for it (the mark from a swap, a raised pick's note, the Abyss gate); Abyss, Black and White Spectre bodies are not stealthy | R:331, zscript/monsters/spectre/RS_Spectre.zs:487, R:704, R:915, R:924, R:1083, R:1111, R:1357, O:391, zscript/monsters/spectre/RS_Spectre.zs:166 | ClassFor; FamilyAsked; FamilyOfBody; MarkFamily; Swap; WorldThingSpawned; RS_AbyssSpectre |
| H23 | A Boss fight's monsters: no change (RSQMB_Thrall, RSQMB_Ward with "miniboss", RSQMB_Called while landing) | R:836, R:842, R:848, R:855, R:945, R:994, B:1323, B:1345 | RS_FightHold.Bound; RS_Retier.Request; RequestKit; RS_BDTierHandler.WorldTick |
| H23 | Boss From default ColorfulHell, Thralls From default As Boss | V:29, V:30, M:244, M:246 | CVARINFO; MENUDEF |
| H24 | "A chill runs down your spine" in each of the 16 EX bodies' first states | zscript/monsters/zombieman/RS_Zombieman.zs:1881, zscript/monsters/chaingunner/RS_Chaingunner.zs:1667, zscript/monsters/shotgunner/RS_Shotgunner.zs:2141, zscript/monsters/imp/RS_Imp.zs:1617, zscript/monsters/cacodemon/RS_Cacodemon.zs:1808, zscript/monsters/lostsoul/RS_LostSoul.zs:1960, zscript/monsters/hellknight/RS_HellKnight.zs:1927, zscript/monsters/revenant/RS_Revenant.zs:2307, zscript/monsters/fatso/RS_Fatso.zs:1724, zscript/monsters/spider/RS_Spider.zs:1932, zscript/monsters/plus/RS_PlusSpectreEX.zs:64, zscript/monsters/plus/RS_PlusBlackArchEX.zs:62, zscript/monsters/plus/RS_PlusWhiteArchEX.zs:98, zscript/monsters/plus/RS_PlusBlackCybieEX.zs:83, zscript/monsters/plus/RS_PlusWhiteCybieEX.zs:86, zscript/monsters/plus/RS_PlusWhiteSpiderEX.zs:75 | the EX classes' Scripted states |
| H25 | Time to die: Steal of Time under 12,500 health or from act 2; armour steal: white blend, all armour, 20 damage, speed 0.25 for 10 s | zscript/monsters/plus/RS_PlusWhiteArchEX.zs:346, zscript/monsters/plus/RS_PlusWhiteArchEX.zs:351, P:141, P:143, P:144, P:145, P:258, P:259, zscript/monsters/RS_Act.zs:18 | StealofTime; RS_PlusEX.WVileArmorSteal; RS_WVileEXSpeedNerf; RSQMN_Act.At |
| H25 | End of Time (16 in 256 from ShouldI): the 300 s count, its lines, clock, quakes; at 10,500 tics invulnerable and TIMESUP (target held, velocity 0); killed: the count halts | zscript/monsters/plus/RS_PlusWhiteArchEX.zs:368, zscript/monsters/plus/RS_PlusWhiteArchEX.zs:385, P:194, P:195, P:221, P:223, P:224, P:233, P:237, P:244, P:218, zscript/monsters/plus/RS_PlusWhiteArchEX.zs:392, zscript/monsters/plus/RS_PlusWhiteArchEX.zs:394 | ENDOFTIME; RS_PlusWVileTimer.Start; Tick; TIMESUP |
| H26 | Travelling beam: the monster's own wind-up, head at nmh_projspeed (80), only the head deals the rail's damage; a real missile | T:96, T:182, T:183, T:184, T:186, T:361, T:591 | RS_TravelBeam.Fire; Tick; RS_TravelBeamTracer |
| H27 | ColorfulHell drops: bundles by rs_ch_*drops; RS_ArmorBundle reads rs_ch_healthdrops; weapon / powerup / armour gates; medikit under extradrops | ZF:164, ZF:236, ZF:397, zscript/monsters/chshared/RS_CHShared.zs:263, zscript/monsters/chshared/RS_CHShared.zs:274, zscript/monsters/chshared/RS_CHShared.zs:285, ZF:580 | RS_HealthBundle; RS_ArmorBundle; RS_DropBaseAmmo; RS_DropBaseWeapon / Powerup / Armor |
| H28 | Spawn rows: 160 units ahead, facing you, dormant unless Spawn Hostile; console line; missing rows grey | G:112, G:115, G:118, G:119, G:120, MR:128, MR:136 | RS_DiagHandler.SpawnRow; OptionMenuItemRSQMNDiagRow |
| H29 | Spawn All: the family's rows 72 units apart | G:147, G:152 | NetworkProcess |
| H30 | Wake: Activate, target you, See state | G:169 | NetworkProcess |
| H31 | Diagnose: class, tag, health, ladder tier | G:172 | NetworkProcess |
| H32 | Remove All: ClearCounters, Destroy | G:166 | NetworkProcess |
| H33 | What Is It: Describe; aim by the view's ray, else AimLineAttack in a 35-degree cone | R:1473, R:1477, R:1556, R:1463, R:1466 | RS_RetierHandler.NetworkProcess; Describe; AimedAt |
| H34 | One Tier Up: one up from where it is going; a kit passes White (EX); a ColorfulHell body stops at 13; a fight's monster refused | R:1486, R:1532, R:1539, R:1540, R:1547, R:1548, R:1485 | StepUp; NetworkProcess |
| H35 | Map One Tier Up: StepUp on every living monster | R:1512, R:1520 | NetworkProcess |
| H36 | God Mode row runs `god` | M:278 | MENUDEF |
| H37 | `rs_retier N`, `rs_retier_all N` | R:1493, R:1495, R:1498, R:1506 | NetworkProcess |
| H38 | `rs_bdtier_dump`, `rs_bdtier_classes`, `rs_carry_dump` | B:1362, B:1388, C:419 | RS_BDTierHandler.NetworkProcess; RS_CarryLast.NetworkProcess |
| H39 | Abyss: Phase and Blinks at tier 11; translucent 35 tics; half passes through while phased; blink every 6..10 s behind / beside (8 tries, teleport fog); rises once 105 tics on if it can | B:92, B:93, B:250, B:264, B:266, B:335, B:430, B:431, B:437, B:1244, B:1249, B:1301 | ModifyDamage; BeginPhase; DoEffect; Blink; WorldThingDied; WorldTick |
| H40 | Black: x0.6 taken, pain 0; at half two of its class beside it, marked helpers; their kit at the map's tier; death 8 bolts and a dark burst | B:245, B:209, B:90, B:343, B:462, B:468, B:1136, B:1142, B:1243 | ModifyDamage; Move; DoEffect; CallHelp; WorldThingSpawned; WorldThingDied |
| H41 | White: blink every 8..12 s; second call at a quarter | B:93, B:335, B:344 | DoEffect |
| H42 | Past White: Tier stays 13, each EX step x1.10 health, x1.05 damage; Rage and Phase both | B:86, B:87, B:161, B:91, B:92 | RS_BDKit.Tier; Ex; Apply |
| H43 | ColorfulHell set: the dials; caps default 1 (Common only), then raised by the Monster Tier; six projectile swaps | O:352, O:356, O:368, O:384, O:385, O:294, O:348, V:73 | CheckReplacement; CHProjectile |
| H44 | The colour switches step a switched-off colour past, upward for a raise; never into Black / White unless asked | R:746, R:771, R:780, R:782, O:385, V:95 | RS_TierLadder.Gated; ExtraOff |
| H45 | A cap above 1: the family's own dial weights up to the cap; 13 = the whole dial | O:195, O:207, O:215, O:357, O:403 | BuildCHFamily; CheckReplacement |
| H46 | Extra Colours writes the five gates; Half leaves FireBlu and Gray on | MR:71, MR:75, MR:76, MR:77, MR:78 | OptionMenuItemRSQMNGroup.Apply |
| H47 | Black Boss off: Black to Red; White Boss off: White to Black (Red with both); in gates, tier changes and set.class | R:778, R:779, zscript/monsters/zombieman/RS_Zombieman.zs:166, zscript/monsters/zombieman/RS_Zombieman.zs:208, S:297 | Gated; RS_BlackZombie / RS_WhiteZombie gates; RS_BossfightPick.SetClass |
| H48 | EX roll: 1 = 24 in 256, 2 = half, 3 = always, else never; menu Never is 4 | P:69, P:74, S:325, M:65, V:105, zscript/monsters/zombieman/RS_Zombieman.zs:169 | RS_PlusEX.RollEX; SetClassEX; the gate stubs |
| H49 | Drops writes seven settings; Custom when none match | MR:84, MR:91, MR:56, MR:45 | Apply; DropValue; Draw; GetSelection |
| H50 | The three Plus boss rows and their bodies; a tier change gives the same pick (no EX roll) | P:92, P:103, P:111, P:123, VP:7, VP:9, VP:12, R:1088 | WhiteSpiderType; BlackSoul; WhiteMind; LadderBody; Swap |
| H51 | Tier Icons: gem frame by tier, shows 30 tics; kits once a second; ColorfulHell bodies from their loops | ZF:123, ZF:128, B:300, B:303, ZF:66, ZF:72, P:59 | RS_ColorTierIconCH; RS_BDKit.DoEffect; RS_Zom.TierIcon; RS_PlusEX.Icon |
| H52 | Painted Colour Art off: every painted frame back to the tint | A:358, A:366 | RS_BDArt.Tick |
| H53 | Tiers off: kits to entry, held rung; World Tier counts 1 (also for ColorfulHell spawns); on again: back plus the steps; no kit for spawns while off | B:1314, B:1326, B:1327, B:747, R:1072, B:1105 | RS_BDTierHandler.WorldTick; EffWorld; RS_Retier.WorldTier; WorldThingSpawned |
| H53 | RSQ Miniboss does not step the tier with Tiers off | Miniboss/zscript/rsqmb/tierup.zs:61, Miniboss/zscript/rsqmb/tierup.zs:62 | RSQMB TuWorld |
| H54 | On Tier Change 0 / 2 | R:1031, B:177 | FullHealth; Apply |
| H55 | Colourful Hell's switches read in the family files (dodge in 8 families, lead shot in 3, red form, orange revenant, rocket type, abyss markers) | zscript/monsters/archvile/RS_Archvile.zs:499, zscript/monsters/hellknight/RS_HellKnight.zs:1065, zscript/monsters/cyberdemon/RS_CyberdemonFX.zs:1344, ZF:801 | the family states |
| H56 | Boss From / Thralls From read by RSQ Miniboss | Miniboss/zscript/rsqmb/fight.zs:409, Miniboss/zscript/rsqmb/fight.zs:413 | RSQMB ApplyFrom |

## The ColorfulHell ladder

| # | Claim (short) | File:line | Function |
|---|---|---|---|
| K1 | Each family's 13 classes | R:65 to R:355 | RS_TierLadder.ClassFor |
| K2 | Names and health: each class's Tag and Health (by script over the class table); Common classes are Doom's (no Health of their own) | e.g. zscript/monsters/zombieman/RS_Zombieman.zs:1040 (RS_GreenZombie), zscript/monsters/zombieman/RS_Zombieman.zs:927 (RS_CommonZombie) | the classes' Default blocks |
| K3 | The Spectre's FireBlu is RS_FireBluSpectre2 (the Demon's body, stealthy); its Abyss is the Demon's RS_AbyssDemon2, kept a Spectre by the family that asked for it (F2) | R:331, R:334, zscript/monsters/spectre/RS_Spectre.zs:487, R:704, R:915, R:924, R:1083, R:1111, R:1290, R:1357, O:391, O:392, zscript/monsters/spectre/RS_Spectre.zs:166, S:142 | ClassFor; FamilyAsked; FamilyOfBody; MarkFamily; Swap; RS_CHFam; RS_RosterHandler.CheckReplacement; RS_AbyssSpectre |
| K4 | Ladder health where higher | R:1055 | LadderHealth |
| K5 | No Tag: RS_BrownZombie2, RS_AbyssBaron2, RS_FireBluCybie2 | zscript/monsters/zombieman/RS_Zombieman.zs:217, zscript/monsters/baron/RS_Baron.zs:630, zscript/monsters/cyberdemon/RS_Cyberdemon.zs:952 | their Default blocks |
| K6 | The 16 EX bodies, their Tag and Health; EX of the gate by name | zscript/monsters/zombieman/RS_Zombieman.zs:1824, zscript/monsters/chaingunner/RS_Chaingunner.zs:1616, zscript/monsters/shotgunner/RS_Shotgunner.zs:2068, zscript/monsters/imp/RS_Imp.zs:1557, zscript/monsters/cacodemon/RS_Cacodemon.zs:1747, zscript/monsters/lostsoul/RS_LostSoul.zs:1893, zscript/monsters/hellknight/RS_HellKnight.zs:1865, zscript/monsters/revenant/RS_Revenant.zs:2232, zscript/monsters/fatso/RS_Fatso.zs:1644, zscript/monsters/spider/RS_Spider.zs:1863, zscript/monsters/plus/RS_PlusSpectreEX.zs:4, zscript/monsters/plus/RS_PlusBlackArchEX.zs:4, zscript/monsters/plus/RS_PlusWhiteArchEX.zs:4, zscript/monsters/plus/RS_PlusBlackCybieEX.zs:4, zscript/monsters/plus/RS_PlusWhiteCybieEX.zs:4, zscript/monsters/plus/RS_PlusWhiteSpiderEX.zs:4, R:681 | the classes; RS_TierLadder.IsEXName |
| K7 | Everlasting White Spidey 20000; Fusion 4000; Big Boss pool lump | zscript/monsters/plus/RS_PlusWhiteMind.zs:13, zscript/monsters/plus/RS_PlusWhiteMind.zs:61, zscript/monsters/plus/RS_PlusWhiteSpiderFusion.zs:10, RSQBIGBS.txt:4, RSQBIGBS.txt:5 | the classes; RSQBIGBS |

## Works with

| # | Claim (short) | File:line | Function |
|---|---|---|---|
| W1 | Miniboss reads rsq_mon_worldtier and rsq_mon_bdtier; thralls world + 1, Boss world + 2; steps the tier on a win / loss; Rank writes it at a new game | Miniboss/zscript/rsqmb/tierup.zs:61, Miniboss/zscript/rsqmb/tierup.zs:63, Miniboss/zscript/rsqmb/fight.zs:427, Miniboss/zscript/rsqmb/rank.zs:493, Miniboss/zscript/rsqmb/rank.zs:494 | RSQMB TuWorld; ApplyFrom; the new-game handler |
| W1 | Miniboss asks set.class, set.class.ex, class.set, class.tier, tier.next, retier | Miniboss/zscript/rsqmb/fight.zs:368, Miniboss/zscript/rsqmb/fight.zs:441, Miniboss/zscript/rsqmb/fight.zs:363, Miniboss/zscript/rsqmb/bigboss.zs:157, Miniboss/zscript/rsqmb/fight.zs:183, Miniboss/zscript/rsqmb/fight.zs:187 | RSQMB fight / bigboss |
| W1 | The Big Boss pool: EX classes and RSQBIGBS lumps | Miniboss/zscript/rsqmb/bigboss.zs:157, Miniboss/zscript/rsqmb/bigboss.zs:162, RSQBIGBS.txt:4 | RSQMB bigboss |
| W1 | Held monsters by Miniboss's tokens and RSQMB_Service; the act chooses a phase | R:839, R:843, R:851, R:859, zscript/monsters/RS_Act.zs:13, zscript/monsters/RS_Act.zs:21 | RS_FightHold; RSQMN_Act |
| W2 | Score asks the roster service; census.take / census.add on a swap; headshot passed on | Score/zscript/rsscore/svc.zs:30, R:1173, R:1174, S:100 | RS_Retier.ScoreHandOver; RS_ScoreReadout.Headshot |
| W3 | VisualRewards asks "tier" | VisualRewards/pk3/zscript/rsqthp/handler.zs:174, VisualRewards/pk3/zscript/rsqthp/handler.zs:176 | RSQTHP TierOf |
| W4 | Grenade asks "tier" for Kill Colour | Grenade/zscript/rsqgn/explosions.zs:808, Grenade/zscript/rsqgn/explosions.zs:809 | RSQGN OnKill |
| W5 | SlowMo: the beam is a missile; particles ask RSQSM_Service "scale" | T:186, T:236, T:238 | Fire; WorldScale |
| W6 | Brutal Doom by class name; 193 rows, 24 exempt, 3 health only; parents and replacees | O:256, D:99, D:103, D:150, B:712, B:724, B:732, B:1135, B:179, B:1267 | BDLoaded; Resolve; Apply; Fatalities |
| W7 | Champions: record moved, revive called; tint taken off | C:110, C:281, B:289, C:486 | RS_Carry.Take; RS_CarryFirst; RS_BDKit.DoEffect; RS_LookKeep |
| W8 | LegenDoom: its item; risen again; share of legendary health; its health cvars | C:402, C:403, C:198, C:211, C:61 | RS_CarryLast.Carried; RS_CarryRec.Tick; LDMult |
| W9 | Universal Entropy: size and Shifter; spawn colour taken off | C:380, C:390, C:357, C:359 | Carried; RS_CarryLast.WorldThingSpawned |
| W10 | Legion of Bones' names never take a colour | B:894, B:914 | OtherModName |
| W11 | nmh_projspeed | T:183, T:184 | Fire |
| W12 | The art pk3s by path and sprites.txt | A:15, A:196, A:248 | ReadLists; Art |
| W14 | One Radiant Silvergun Options entry | M:10, M:18, M:23 | MENUDEF |
| W15 | The service and its requests | S:48, S:53, S:61, S:67, S:70, S:71, S:72, S:73, S:74, S:75, S:82, S:83, S:85, S:86, S:54 | RSQMN_RosterService |

## Limits

| # | Claim (short) | File:line | Function |
|---|---|---|---|
| L1 | The tier tops at Red, also read while a map loads (a setting above 10 reads as Red, F1); the rest only by an asked change or Test and Debug | B:683, R:1074, M:218, R:946, R:1540 | WorldTier; Request; StepUp |
| L2 | Monster Set read at each spawn | O:316, O:317 | CheckReplacement |
| L3 | Kept in a save: server cvar (the code's own rig note); the handler keeps a save's tier | V:40, V:41, B:761 | CVARINFO; RS_BDTierHandler.WorldLoaded |
| L4 | A kit needs a family; otherwise only a body's colour | B:1122, B:1126 | WorldThingSpawned |
| L6 | ColorfulHell rows touch only ColorfulHell bodies | O:344, ZF:164, O:213 | CheckReplacement; the bundles |
| L7 | Caps default 1 | V:73, O:356 | CheckReplacement |
| L8 | The six projectile swaps, any source | O:294, O:313, O:348 | CHProjectile; CheckReplacement |
| L9 | Only ColorfulHell bodies call RS_TravelBeam.Fire | T:23 | (54 call lines, all in zscript/monsters/) |
| L10 | Plus darkening stubbed; Colourful Hell's events dormant | P:49, P:50, zscript/monsters/chshared/RS_MonEvents.zs:13, zscript/monsters/chshared/RS_CHShared.zs:87 | header notes; nothing spawns them |
| L11 | A fight's monster: What Is It works, One Tier Up refuses | R:1473, R:1485 | NetworkProcess |
| L12 | Logs reach the screen | P:149, P:150 | PlusLog |
| L13 | No KEYCONF | (no KEYCONF lump in Monsters/) | |
