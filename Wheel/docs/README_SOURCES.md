# RSQ Wheel: where each README claim comes from

Commit read: 1a846b85c (2026-11-27). Paths are inside `Wheel/`. `Z` is `zscript/wheel/zscript.zs` and, since that file was split by job on 2026-12-23 (the lines were moved, and
these numbers moved with them), `ZO` is `zscript/wheel/wr_ring_open.zs`, `ZT` `wr_sheet.zs`, `ZC` `wr_cards.zs`, `ZP`
`wr_ring_place.zs`, `ZI` `wr_inspect.zs`, `ZR` `wr_ring_reach.zs`; `W` is
`zscript/wheel/wr_web.zs`, `S` is `zscript/wheel/wr_q_shim.zs`; other files are named in full. Each line number is the
line that does the thing, not the start of its function.

## How to play

| # | Claim (short) | File:line | Function |
|---|---|---|---|
| H1 | Open Wheel is the left stick click; pressing it opens the ring on the Opens On hand | KEYCONF:35, ZO:94, ZO:345 | KEYCONF defaultbind; wr_Rig.NetworkProcess; wr_Rig.pressWheel |
| H1 | Letting go of the key takes nothing; the ring stays up | ZO:349, ZO:353 | wr_Rig.pressWheel |
| H2 | Taking a slot card opens the slot and the ring stays up; BACK returns | ZR:1657, ZC:82(!), ZR:1685(!) | wr_Rig.pressWheel; wr_Rig.navigate; wr_Rig.gatherWeaponCards; wr_Rig.commit |
| H4 | A press while the ring is up closes it; with a slot open it goes back to the slots | ZO:340, ZO:327, ZO:331 | wr_Rig.pressWheel |
| H5 | A second press within the double tap time closes the ring and gives the last picking hand its earlier gun | ZO:338, ZO:341, ZO:432, CVARINFO.txt:133 | wr_Rig.pressWheel; wr_Rig.swapToPrevious |
| H5b | With the ring up, Use and the grenade keys (+use, +user1, rsqgn_quickthrow) are taken and do nothing | ZO:218, ZO:220 | wr_Rig.InputProcess |
| H5c | The stick lights no card | ZR:184 | wr_Rig.WorldTick |
| H5d | The data sheet shows the gun for the pointing hand when either hand picks | ZO:787 | wr_Rig.refreshSheet |
| H5e | No reach in, no pull, no throw back: the touch radius is 0 and tickPhysical is not called | ZR:223, ZR:251 | wr_Rig.WorldTick |
| H6 | Opening stops the world while Time While Open is Frozen (the default); closing starts it again | ZC:915, ZC:916, ZC:918, ZC:927, CVARINFO.txt:102 | wr_Rig.bulletTime |
| H7 | The player is frozen while the ring is up | S:1260, ZO:563, ZO:661 | wr_VR.SuppressVRInput; wr_Rig.openRig; wr_Rig.holdStill |
| H8 | Either hand points: a ray from the hand finds the card; the other hand takes over when it is on a card and the first is not | ZR:160, ZR:144, ZR:146 | wr_Rig.WorldTick |
| H8 | The lit card grows, steps toward the eye and ticks in the pointing hand | ZP:507, ZP:535, ZR:1447 | wr_Rig.layout; wr_Rig.updateHover |
| H9 | Fire of either hand on a lit card takes it into the pointing hand; the press is consumed | ZO:256, ZO:257, ZO:292, ZO:171(!), ZR:2030 | wr_Rig.InputProcess; wr_Rig.NetworkProcess; wr_Rig.commitAs |
| H17 | Off hand alt fire on a card picks it for the off hand and keeps the ring up, always (no switch since 2026-11-27); it goes by the off hand's own beam | ZR:172, ZO:233, ZO:236, W:371, W:372, ZR:2045 | wr_Rig.WorldTick; wr_Rig.InputProcess; wr_Rig.webAlt; wr_Rig.commitAs |
| H18 | Main hand alt fire on a card without the Rig's service is a dull tick | W:341, W:343 | wr_Rig.webAlt |
| H19 | The fist card gives the picking hand its own fist, and gives the fist if the player had none | ZR:1811, ZR:1868, ZC:1781 | wr_Rig.resolvePick; wr_Rig.commitAs; wr_Rig.ensureFistCards |
| H20 | A gun with nothing loaded, in reserve or for alt fire is not taken: dry click, ring closes | ZR:1875, ZR:1879, ZO:411 | wr_Rig.commitAs; wr_Rig.noAmmo |
| H21 | Picking the other hand's gun (or BD22 VR's version of it there: the same card, cardOf) takes a free numbered copy, else swaps the two hands, each in that hand's version; an empty hand hands over its fist (rig 2026-11-27) | ZR:1997, ZR:2000, ZR:2025, ZR:2039 | wr_Rig.commitAs |
| H22 | Fire or alt fire on the data sheet is consumed and sends a page event that does nothing with one page | ZO:269, ZO:271, ZO:272, ZO:32 | wr_Rig.InputProcess; wr_Rig.pageCount |
| H23 | With nothing lit the ring counts down from Folds After, fades and ticks once inside the warning time, then closes | ZO:554, ZR:54, ZR:58, ZR:61, ZR:63, ZP:488 | wr_Rig.openRig; wr_Rig.WorldTick; wr_Rig.layout |
| H24 | Turned more than Ring Follows Past from the ring, the ring swings round | ZP:259, ZP:264, CVARINFO.txt:86 | wr_Rig.layout |
| H25 | A key whose binding is exactly weapnext or weapprev (with " 1": off hand) steps that hand through its guns with ammo, in slot order | W:305, W:309, W:312, W:314, W:445, W:514, ZO:203 | wr_Rig.webCycleKey; wr_Rig.webCycle; wr_Rig.webCycleTick; wr_Rig.InputProcess |
| H25b | Skip Holstered Guns on: a gun with a holster is left out of next / prev, and the cards it reaches wear the gold light; off, no card wears it | W:196, W:208, W:209, CVARINFO.txt:110, MENUDEF.txt:147 | wr_Rig.webInRotation; wr_Rig.webState |
| H26 | Ring closed: a hand pointed at a floor weapon within Inspect Within for the rest time shows its sheet at that hand | ZI:6(!), ZI:42(!), ZI:46(!), ZI:61(!), ZI:101(!), ZI:97 | wr_Rig.tickInspect |
| H27 | Death and level exit close the ring at once | ZT:1243, ZT:1242, ZR:17 | wr_Rig.PlayerDied; wr_Rig.WorldUnloaded; wr_Rig.WorldTick |
| H28 | With fans on, 7 tics on a card, or Use at range, opens the slot's fan | ZC:38, ZR:1392, ZR:1399, ZO:242, ZO:246, ZR:2041 | wr_Rig.gatherWeaponCards; wr_Rig.updateHover; wr_Rig.InputProcess |
| H29 | Fire held on a fan card drags it; moved onto another place the slot order is saved; not moved, it is a pick | ZO:294, ZO:296, ZO:113, ZC:324, ZC:343, ZO:159(!) | wr_Rig.InputProcess; wr_Rig.NetworkProcess; wr_Rig.tickDrag; wr_Rig.dragTo |
| H31 | Wrist card pose: hand 5 to 17 units from the eye, within 35 degrees of the view, pointing more than 55 degrees off it, held for the dwell, ring closed, Wrist Card on | zscript/wheel/wr_q_watch.zs:46, :47, :50, :66, :71, CVARINFO.txt:120 | wr_Watch.watching; wr_Watch.WorldTick |
| H32 | With Two Hands Compare on, the other hand's ray on a different gun's card swaps the sheet for the comparison | ZR:381, ZR:416, CVARINFO.txt:124 | wr_Rig.tickTwoHand |
| H33 | Wrist roll times Wrist Roll Spin is added to every card's bearing | ZP:320, ZP:518, CVARINFO.txt:239 | wr_Rig.layout |
| H34 | Opens On chooses the hand the ring opens on | ZO:444, ZO:345, CVARINFO.txt:267 | wr_Rig.opensOnHand; wr_Rig.pressWheel |
| H35 | With Either Hand off the hand does not switch and the gun goes to the ring's hand | ZO:439, ZR:131, ZR:1689(!) | wr_Rig.eitherHand; wr_Rig.WorldTick; wr_Rig.commit |
| H36 | Time While Open on Slow asks RSQ SlowMo; with no SlowMo service the ring stops the world instead; on Normal nothing is done | ZC:915, ZC:941, ZC:947, ZC:952, ZC:967, ZC:968 | wr_Rig.bulletTime |
| H37 | Open at Level Start opens the ring on the first live tic of a map | ZI:708, ZI:714, CVARINFO.txt:236 | wr_Rig.WorldTick |
| H38 | The four toggle aliases have no key; each opens the ring or closes it | KEYCONF:38, KEYCONF:39, KEYCONF:40, KEYCONF:46, ZO:85, ZO:86, ZO:87, ZO:89, ZO:464 | KEYCONF aliases; wr_Rig.NetworkProcess; wr_Rig.toggle |

## Works with

| # | Claim (short) | File:line | Function |
|---|---|---|---|
| X2 | RSQ SlowMo (RSQSM_Service): rsm_on on open, rsm_off on close, only with Time While Open on Slow; Close Ends Slow Time decides for slow time already running | ZC:941, ZC:947, ZC:952, ZC:957 | wr_Rig.bulletTime |
| X3 | RSQ Tactical Rig (RSQTR_RigService): HOLSTER row | ZT:255(!), ZT:258(!), ZT:259(!) | wr_Rig.seriesRows |
| X3 | Holster web: opens on main hand alt fire, assign and unassign events, Mirror view, draw wins over next / prev | W:355, W:408, W:417, W:682, W:858, W:498 | wr_Rig.webAlt; wr_Rig.webPick; wr_Rig.webOpenFor; wr_Rig.webLayout; wr_Rig.webCycleTick |
| X4 | Gun Bonsai rows from RSQGB_Service, else RSQ_MeleeUpgradeService | zscript/wheel/wr_q_bonsai.zs:50, :53, :60, :62, ZT:271(!), ZT:273(!), ZT:261(!) | WR_Bonsai.Entry; wr_Rig.bonsaiRows; wr_Rig.seriesRows |
| X5 | RSQ Gun Cards: card colour setting, weapon condition, watch card stands the Wheel's down | zscript/wheel/wr_q_gunlook.zs:48, ZC:2052, zscript/wheel/wr_stats.zs:273, :326, ZT:1137(!), ZT:1141(!), zscript/wheel/wr_q_watch.zs:59(!), :60 | wr_GunLook.GunColour; wr_Rig.cardColorFor; wr_Stats.GunCardsCondition; wr_Rig.statRows; wr_Watch.WorldTick |
| X6 | RSQ Laser Sight: with the ring up every hand points from the hand itself (ringRay), never Laser Sight's line, and the ring draws its own beam on every hand | ZI:682, ZR:160, ZR:176, S:1320 | wr_Rig.ringRay; wr_Rig.WorldTick; wr_VRState.WorldTick |
| X7 | RSQ Grenade (RSQGN_Service, class RSQGN_Grenade): fan of kinds, kind set on pick, main hand home | ZC:561, ZC:638, ZC:673, ZR:1856, ZR:1748 | wr_Rig.GrenadeKinds; wr_Rig.expandSlot; wr_Rig.commitAs; wr_Rig.homeHandOf |
| X8 | RSQ ShieldSaw (class SSQ_ShieldSaw): no card, never picked (notOnWheel); icon and prop; it can ask when the Wheel last filled the off hand | ZC:1677, Z:139 | wr_Rig.notOnWheel; wr_Rig.slotWeapons; wr_Rig.ownBases; wr_RigService.GetInt |
| X8 | On the holster assignment screen the ShieldSaw's card is sent only to the ring the Rig allows for it ("rig.lockable" asked for SSQ_ShieldSaw), by the same assign event; Clear sends the unassign event | W:389, W:392, W:408, W:417 | wr_Rig.webPick |
| X9 | RSQ Saber (UBQS_SaberBase, UBQS_ForceHand): no saber card, never picked (notOnWheel); icons, saber prop | ZC:1675, ZC:1680, ZR:1144 | wr_Rig.notOnWheel; wr_Rig.ownBases; wr_Rig.spawnOwnProp |
| X10 | RSQ Whip (RSQWP_WhipWeapon): no card, never picked (notOnWheel); icon | ZC:1676 | wr_Rig.notOnWheel; wr_Rig.ownBases |
| X11 | RSQ Melee (RSQ_Glove, RSQ_GloveOff): gloves on the fist card, the hand's glove first, Melee's icon, glove or fist prop | ZC:1664, ZC:1746, ZC:1747, ZC:1728, ZR:1148 | wr_Rig.isFistWith; wr_Rig.fistFor; wr_Rig.ownIconOf; wr_Rig.spawnOwnProp |
| X12 | RSQ FnF (RSQFF_Held, RSQFF_Torch): the Wheel's icons | ZC:1678, ZC:1679 | wr_Rig.ownBases |
| X13 | RSQ Score (RS_ScoreService): the web's ring numbers in its combo digits | W:681, W:712 | wr_Rig.webOpenFor; wr_Rig.webNumTex |
| X14 | BD22 VR Reloaded: RSQ_BD22OffhandService pairs a gun with its off hand version; one card; off hand gets the version | ZR:1756, ZR:1766, ZC:175, ZR:1822, ZR:1823 | wr_Rig.offSvc; wr_Rig.mainOfCopy; wr_Rig.slotWeapons; wr_Rig.resolvePick |
| X14 | RSQ_Hands is the off hand's fist; RSV_ MODELDEF blocks are read for voxel sizes | ZC:1644, ZR:505, zscript/wheel/wr_q_vox.zs:77 | wr_Rig.isFistClass; wr_Rig.fileAway; wr_VoxSize.ReadAll |
| X15 | Brutal Doom: Melee_Attacks is a fist; its DRYFIRE lump gives the dry click; its head hits count | ZC:1654, ZO:418, zscript/wheel/wr_stattracker.zs:559, :494, :799, ZT:1033(!) | wr_Rig.isFistWith; wr_Rig.dryClick; wr_StatEvents.bdHeadshot; wr_StatTracker.HeadshotsOf; wr_Rig.buildSheetRows |
| X16 | RS_Headshots: HS_Marker spawns count as headshots | zscript/wheel/wr_stattracker.zs:720, :649 | wr_StatEvents.WorldThingSpawned |
| X17 | LegenDoom: rarity from owned token classes, colour on the card, rarity, name and effect rows | zscript/wheel/wr_compat_legendoom.zs:107, :125, :188, ZC:2041, ZT:165, ZT:172, ZT:468(!) | wr_CompatLegenDoom.RarityOf; wr_CompatLegenDoom.EffectsOf; wr_Rig.cardColorFor; wr_Rig.buildSheetRows |
| X18 | LegenDoom x BD22 VR patch (RSLDP_Service): the token prefix for a stand-in gun | zscript/wheel/wr_compat_legendoom.zs:90, :94 | wr_CompatLegenDoom.PrefixOf |
| X19 | A service with GunModeService in its name: FIRE MODE row | zscript/wheel/wr_stats.zs:289, :341, ZT:1147(!), ZT:1148(!) | wr_Stats.FireMode; wr_Rig.statRows |
| X20 | ModelSwapper (RS_WeaponArchetypeService): MODEL row for a gun in a hand | zscript/wheel/wr_compat_modelswapper.zs:73, :84, ZT:997(!), ZT:1001(!) | wr_CompatModelSwapper.msService; wr_CompatModelSwapper.StateOf; wr_Rig.buildSheetRows |
| X21 | RS_Main (RS_TierColorService): tier colour | ZC:2075 | wr_Rig.rsTierLookup |
| X22 | Parked readers: Parked() is true unless wr_unpark_mods; each reader's gate | zscript/wheel/wr_modsupport.zs:12, zscript/wheel/wr_compat_drla.zs:73, zscript/wheel/wr_compat_doomablo.zs:66, zscript/wheel/wr_compat_pandemonia.zs:39, zscript/wheel/wr_compat_pandemonia_anarchy.zs:33, zscript/wheel/wr_compat_pandemonia_insurrection.zs:48, zscript/wheel/wr_compat_guncaster.zs:31, zscript/wheel/wr_compat_metadoom.zs:25, zscript/wheel/wr_compat_borderdoom.zs:91, zscript/wheel/wr_compat_doominfinite.zs:92, zscript/wheel/wr_compat_combinedarms.zs:59, zscript/wheel/wr_compat_finaldoomer.zs:41, zscript/wheel/wr_compat_lithium.zs:58, CVARINFO.txt:860(!) | wr_ModSupport.Parked; each wr_Compat reader's gate |

## Limits

| # | Claim (short) | File:line | Function |
|---|---|---|---|
| L1 | No opening while not alive, or with no cards | ZO:482, ZO:509 | wr_Rig.openRig |
| L2 | The engine's total freeze is set on the player while the ring is up | S:1260, ZO:563 | wr_VR.SuppressVRInput; wr_Rig.openRig |
| L2b | While the ring is up (Hold Still While Open), a snap (a one-tic view turn of vr_snapTurn) or a smooth stick turn (both hands repeat the view's turn the next tic, two tics running) is handed back: the angle goes back and player.resetDoomYaw resyncs QuestZDoom's view (rig 2026-11-27) | ZO:709, ZR:49 | wr_Rig.holdTurn; WorldTick |
| L3 | The buttons read: +attack, +oh_attack, +altattack, +oh_altatk, +use, and weapnext / weapprev by binding text; no grip | ZO:208, ZO:242, ZO:256, ZO:257, ZO:259, W:305 | wr_Rig.InputProcess; wr_Rig.webCycleKey |
| L4 | Weapon Wheel off blocks the open events and the next / prev handling | ZO:73, ZO:94, ZO:89, W:304 | wr_Rig.NetworkProcess; wr_Rig.webCycleKey |
| L5 | One page; the inventory page was removed | ZO:30, ZO:32 | wr_Rig.pageCount |
| L6 | A pickup with no voxel size keeps the flat icon; the series' hand weapons use their own prop | ZR:1094, ZR:1099, ZR:1056 | wr_Rig.spawnCardModels |
| L7 | A shot is counted from an ammo drop; the KILLS row needs a counted shot | zscript/wheel/wr_stattracker.zs:461, :705, ZT:1016(!) | wr_StatEvents.trackFire; wr_StatTracker.BasicsOf; wr_Rig.buildSheetRows |
| L8 | 28 row billboards; a row past the pool is dropped | ZR:2289, ZT:688 | wr_Rig.sheetRow |
| L9 | The font set is fixed to Score | zscript/wheel/wr_q_look.zs:96 | wr_LookState.Refresh |
| L10 | The floor sheet needs the ring closed and the weapon within Inspect Within | ZI:6(!), ZI:61(!) | wr_Rig.tickInspect |
| L11 | Built on the console player; other players' events are dropped | ZO:41, S:42 | wr_Rig.NetworkProcess |
| L12 | The room effects are empty functions | S:1417, S:1422, S:1433 | wr_FX |
