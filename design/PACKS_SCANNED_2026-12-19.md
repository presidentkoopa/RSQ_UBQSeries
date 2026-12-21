# The owner's map library, read from the files (2026-12-19)

Owner, 07:37-07:38: screenshots of his map folders, "i've highlighted the ones i'd like to be scanned, or measured, or
whatever", and "why do you need to test anything when you can just open the wad and read the map and data". So the
packs were opened and read directly, outside the game, with `tools/packscan/packscan.py` (9 seconds for all of them).

**What was read:** 72 files he highlighted in `__Levels` (`_MegaWADs_`, `_Mapsets_`, `_SingleMaps_`,
`DoomerBoardProjects`) and `__Games/Ashes`: 67 hold maps, 2,440 maps in all. Counted: things placed for Ultra-Violence,
single player. "Own monsters": monsters the pack brings under its own editor numbers (DECORATE, ZScript with MAPINFO
DoomEdNums, DEHACKED things with an ID # and COUNTKILL), which RSQ Miniboss's in-game scan cannot name ahead of play.

**Not read: three files over the 400 MB the bridge copies:** `RAMP2023.pk3` (875 MB),
`Lexicon_MapSet_SuperMix_MAINFILE_beta-build-133.pk3` (643 MB), `dragon-sector-remake-v1.2.pk3` (430 MB).

## What the library says

- **Formats:** 1,207 maps Doom format, 1,065 Hexen format (1,043 of them the Compendium's), 168 UDMF. **11 packs
  hold UDMF maps** (the three Ashes games, Alienated, JAMP 2, RAMP 2022, Assembly Line, Lullaby, Technicolor Antichrist
  Box, UAC VPRB Redux, 3 of the Compendium's). The in-game scan read none of those before 07:40.
- **Size:** the middle pack has 141 monsters on its middle map (Doom II: 111). 15 packs have 200 or more on their
  middle map, 35 have a map of 500 or more, 9 have a map of 1,000 or more (Valiant MAP31: 1,565).
- **Own monsters are rare here:** Ashes Hard Reset 55%, Ashes Afterglow 13%, Assembly Line 3%, the Compendium 2%;
  every other pack 0%. Valiant, Ancient Aliens and the DBPs change the stock monsters in place, which the game's own
  replacement of those classes (Brutal Doom 22, XMVE) overrides anyway.
- **How the maps hang together (the SET the game plays through):** a 32-map run is one set; a game's episodes are one
  set (the TUD packs: 27 to 67 maps); Valiant is five sets of 5 to 7 maps (each episode ends the game); the Compendium
  is 58 sets of up to 34 maps reached from a hub; RAMP 2022 is 111 single maps reached from a hub. **Ten packs loop**
  (the last map's next is the first: Augur Zenith and nine DBPs), which the game's map order did not place at all
  before 07:50: every map of them was "on no chain".
- **By the rule** (one miniboss every N monsters, N = the set's monsters / 30 kept 60 to 250, a map holds 1 to 5; a set
  of one or two maps takes Doom II's pace, one every 124): 131 sets of three maps or more; the middle one gets 28
  minibosses, the fewest 3 (a 3-map set), and five go over 45 because their N sits at the 250 ceiling (TUD D30 67 maps
  67; TUD 2022 A Doom Odyssey 55; Ultimate Doom 2 49; Alien Vendetta 48; No End In Sight 46).

## The table

"Sets (biggest)": the sets of three maps or more and the size of the biggest; "single": maps on no chain.
"Minibosses, biggest set": N, the minibosses the whole set gets, and how many of its maps reach Most Minibosses a Map (5).

| Pack | Maps | Format | Monsters a map (median) | Most on one map | Own monsters | Sets (biggest) | Minibosses, biggest set |
|---|---|---|---|---|---|---|---|
| Ashes2063Enriched2_23.pk3 | 16 | 16 UDMF | 71 | 180 | 0% | 2 of 11 maps | every 60; 18 in the set; 0 maps at the cap |
| Ashes2063EnrichedFDPatch.pk3 | 0 | - | 0 | 0 | 0% | - | - |
| AshesAfterglow1_16.pk3 | 25 | 25 UDMF | 62 | 320 | 13% | 2 of 15 maps + 3 single | every 60; 23 in the set; 1 maps at the cap |
| AshesHardReset_105.pk3 | 16 | 16 UDMF | 45 | 172 | 55% | 15 maps | every 60; 22 in the set; 0 maps at the cap |
| AshesSAMenu.pk3 | 0 | - | 0 | 0 | 0% | - | - |
| DBP_49.zip | 11 | 11 Doom | 135 | 781 | 0% | 11 maps | every 79; 27 in the set; 1 maps at the cap |
| DBP_53.zip | 12 | 12 Doom | 151 | 554 | 0% | 12 maps | every 80; 28 in the set; 2 maps at the cap |
| DBP_54_RC1.3.zip | 10 | 10 Doom | 134 | 308 | 0% | 9 maps + 1 single | every 60; 24 in the set; 2 maps at the cap |
| DBP_58.zip | 10 | 10 Doom | 103 | 471 | 0% | 10 maps | every 60; 21 in the set; 1 maps at the cap |
| DBP_59_full_v1-1.zip | 18 | 18 Doom | 124 | 583 | 0% | 18 maps | every 117; 31 in the set; 1 maps at the cap |
| DBP_61_v1.zip | 14 | 14 Doom | 151 | 732 | 0% | 14 maps | every 112; 29 in the set; 3 maps at the cap |
| dbp10.zip | 6 | 6 Doom | 186 | 418 | 0% | 6 maps | every 60; 19 in the set; 2 maps at the cap |
| dbp11.zip | 10 | 10 Doom | 131 | 209 | 0% | 10 maps | every 60; 20 in the set; 0 maps at the cap |
| dbp12.zip | 10 | 10 Doom | 125 | 392 | 0% | 10 maps | every 60; 25 in the set; 2 maps at the cap |
| dbp13.zip | 10 | 10 Doom | 121 | 232 | 0% | 9 maps + 1 single | every 60; 20 in the set; 0 maps at the cap |
| dbp18_up.zip | 8 | 8 Doom | 191 | 520 | 0% | 8 maps | every 63; 25 in the set; 2 maps at the cap |
| dbp20_dnd.zip | 9 | 9 Doom | 151 | 726 | 0% | 9 maps | every 74; 22 in the set; 2 maps at the cap |
| dbp24_sb.zip | 10 | 10 Doom | 193 | 263 | 0% | 10 maps | every 60; 27 in the set; 0 maps at the cap |
| dbp25_dbd.zip | 12 | 12 Doom | 46 | 107 | 0% | 12 maps | every 60; 13 in the set; 0 maps at the cap |
| dbp26_tcodc.zip | 12 | 12 Doom | 112 | 361 | 0% | 12 maps | every 60; 29 in the set; 1 maps at the cap |
| dbp27.zip | 10 | 10 Doom | 155 | 615 | 0% | 10 maps | every 67; 25 in the set; 1 maps at the cap |
| dbp28.zip | 10 | 10 Doom | 70 | 327 | 0% | 10 maps | every 60; 22 in the set; 1 maps at the cap |
| dbp33.zip | 6 | 6 Doom | 359 | 846 | 0% | 6 maps | every 77; 23 in the set; 3 maps at the cap |
| dbp50.zip | 16 | 16 Doom | 113 | 651 | 0% | 16 maps | every 92; 29 in the set; 1 maps at the cap |
| dbp_09.zip | 9 | 9 Doom | 137 | 313 | 0% | 9 maps | every 60; 21 in the set; 1 maps at the cap |
| dbp_23_v2.zip | 13 | 13 Doom | 140 | 361 | 0% | 13 maps | every 70; 30 in the set; 2 maps at the cap |
| dbp_51.zip | 12 | 12 Doom | 160 | 591 | 0% | 12 maps | every 69; 28 in the set; 1 maps at the cap |
| dbp_56.zip | 9 | 9 Doom | 205 | 508 | 0% | 9 maps | every 72; 27 in the set; 3 maps at the cap |
| dbp_57.zip | 9 | 9 Doom | 230 | 499 | 0% | 9 maps | every 64; 28 in the set; 2 maps at the cap |
| Alienated_9_maps.wad | 10 | 10 UDMF | 153 | 748 | 0% | 10 maps | every 93; 26 in the set; 3 maps at the cap |
| AugurZenith_21Maps.wad | 22 | 22 Doom | 160 | 351 | 0% | 22 maps | every 125; 32 in the set; 0 maps at the cap |
| FracturedWorlds_9maps.wad | 10 | 10 Doom | 419 | 938 | 0% | 2 of 7 maps | every 94; 26 in the set; 4 maps at the cap |
| HellGround_7maps.wad | 7 | 7 Doom | 131 | 353 | 0% | 7 maps | every 60; 20 in the set; 2 maps at the cap |
| Hellcore2.0_12maps.wad | 12 | 12 Doom | 128 | 473 | 0% | 12 maps | every 62; 28 in the set; 1 maps at the cap |
| JAMP2_7maps.wad | 8 | 5 UDMF, 3 Doom | 296 | 706 | 0% | 8 maps | every 77; 25 in the set; 4 maps at the cap |
| Lexicon_MiscData-beta-build-133.pk3 | 0 | - | 0 | 0 | 0% | - | - |
| SIGIL_9Maps.wad | 9 | 9 Doom | 84 | 178 | 0% | 9 maps | every 60; 14 in the set; 0 maps at the cap |
| ThresholdOfPainII_7Maps.wad | 7 | 7 Hexen | 176 | 211 | 0% | 7 maps | every 60; 19 in the set; 0 maps at the cap |
| ThresholdOfPain_12maps.wad | 12 | 12 Hexen | 141 | 574 | 0% | 12 maps | every 67; 28 in the set; 1 maps at the cap |
| UltimateDoom2_-dv3.2.wad | 25 | 25 Doom | 502 | 1178 | 0% | 23 maps + 1 single | every 250; 49 in the set; 1 maps at the cap |
| Akeldama.wad | 32 | 32 Doom | 278 | 784 | 0% | 32 maps | every 250; 44 in the set; 0 maps at the cap |
| AlienVendetta.WAD | 32 | 32 Doom | 247 | 1357 | 0% | 32 maps | every 250; 48 in the set; 1 maps at the cap |
| Amalgoom.wad | 39 | 39 Doom | 189 | 1138 | 0% | 32 maps + 3 single | every 250; 41 in the set; 1 maps at the cap |
| AncientAliens_01_maps.wad | 32 | 32 Doom | 163 | 856 | 0% | 3 of 12 maps | every 110; 28 in the set; 3 maps at the cap |
| Back_to_Saturn_Ch_One_e1a.wad | 27 | 27 Doom | 205 | 538 | 0% | 27 maps | every 195; 35 in the set; 0 maps at the cap |
| Back_to_Saturn_Ch_One_e1b.wad | 0 | - | 0 | 0 | 0% | - | - |
| Back_to_Saturn_Ch_Two_e2a.wad | 30 | 30 Doom | 185 | 1210 | 0% | 29 maps | every 231; 39 in the set; 1 maps at the cap |
| Back_to_Saturn_Ch_Two_e2b.wad | 0 | - | 0 | 0 | 0% | - | - |
| Compendium_MegaWAD_SuperMix_MAINFILE-v1.pk3 | 1047 | 1043 Hexen, 3 UDMF, 1 Doom | 100 | 1081 | 2% | 58 of 34 maps + 8 single | every 207; 37 in the set; 0 maps at the cap |
| RAMP2022-BUILD-737.pk3 | 120 | 85 UDMF, 32 Doom, 3 Hexen | 117 | 1352 | 0% | 3 maps + 111 single | every 60; 6 in the set; 0 maps at the cap |
| TNT_Revilution.wad | 32 | 32 Doom | 181 | 512 | 0% | 32 maps | every 217; 36 in the set; 0 maps at the cap |
| TUD_2002ADoomOdyssey.wad | 37 | 37 Doom | 136 | 343 | 0% | 37 maps | every 179; 40 in the set; 0 maps at the cap |
| TUD_2022ADoomOdyssey.wad | 50 | 50 Doom | 229 | 699 | 0% | 50 maps | every 250; 55 in the set; 0 maps at the cap |
| TUD_Concern.wad | 27 | 27 Doom | 173 | 664 | 0% | 27 maps | every 183; 35 in the set; 0 maps at the cap |
| TUD_D30.Full.wad | 67 | 67 Doom | 111 | 297 | 0% | 67 maps | every 250; 67 in the set; 0 maps at the cap |
| TUD_Damnnation.wad | 36 | 36 Doom | 129 | 311 | 0% | 36 maps | every 160; 37 in the set; 0 maps at the cap |
| TUD_DeathTormentation.wad | 38 | 38 Doom | 131 | 400 | 0% | 38 maps | every 181; 40 in the set; 0 maps at the cap |
| TUD_Deathless.wad | 36 | 36 Doom | 68 | 137 | 0% | 36 maps | every 79; 38 in the set; 0 maps at the cap |
| TUD_DoubleImpact.wad | 9 | 9 Doom | 265 | 587 | 0% | 9 maps | every 95; 30 in the set; 3 maps at the cap |
| TUD_LunarCatastrophe.Wad | 36 | 36 Doom | 134 | 230 | 0% | 36 maps | every 162; 36 in the set; 0 maps at the cap |
| TUD_SINERGY.wad | 36 | 36 Doom | 109 | 390 | 0% | 36 maps | every 165; 40 in the set; 0 maps at the cap |
| TUD_UltimateDoomInNameOnly.wad | 36 | 36 Doom | 195 | 1289 | 0% | 2 of 30 maps | every 250; 44 in the set; 1 maps at the cap |
| Valiant_VaccinatedEdition.wad | 32 | 32 Doom | 202 | 1565 | 0% | 5 of 7 maps | every 114; 21 in the set; 1 maps at the cap |
| AssemblyLine.pk3 | 3 | 3 UDMF | 2 | 129 | 3% | single maps | every 124; 1 on the biggest |
| Lullaby.pk3 | 3 | 3 UDMF | 0 | 918 | 0% | single maps | every 124; 5 on the biggest |
| TechnicolorAntichristBox.pk3 | 1 | 1 UDMF | 634 | 634 | 0% | single maps | every 124; 5 on the biggest |
| UACVPRBRedux.wad | 1 | 1 UDMF | 1054 | 1054 | 0% | single maps | every 124; 5 on the biggest |
| MapsOfChaos_OVERKILL.wad | 59 | 59 Doom | 220 | 549 | 0% | 2 of 32 maps | every 244; 35 in the set; 0 maps at the cap |
| TheWay_id_DoIt_DOOM2.wad | 33 | 33 Doom | 123 | 375 | 0% | 33 maps | every 140; 37 in the set; 0 maps at the cap |
| TUD_NoEndInSight_.wad | 38 | 38 Doom | 185 | 750 | 0% | 37 maps + 1 single | every 250; 46 in the set; 0 maps at the cap |
| TUD_TheWay_id_DoIt_Episode_123.wad | 27 | 27 Doom | 115 | 197 | 0% | 27 maps | every 96; 33 in the set; 0 maps at the cap |
| TUD_TheWay_id_DoIt_Episode4.wad | 9 | 9 Doom | 109 | 301 | 0% | 9 maps | every 60; 22 in the set; 1 maps at the cap |

## What was built from it (RSQ Miniboss, `mapscan.zs`, `mapchain.zs`)

- **UDMF maps are read** (TEXTMAP, in a WAD and in a pk3's `maps/`). Rig against this table: Alienated's ten maps
  match map for map (138, 69, 518, 93, 156, 543, 151, 270, 96, 748); UAC VPRB Redux 1,054.
- **One set at a time:** the scan reads the set the current map belongs to (its chain, a game's episodes together, its
  secret maps), not every map of the file. The Compendium's MM101 is read as its own 32 maps (5,495 monsters, one
  every 183, 38 minibosses) with no wait at the map's start; before, all 1,047 maps were read at the first map and
  averaged together.
- **A set that loops is a set:** Augur Zenith reads as 22 maps (3,788 monsters, one every 126, 32 minibosses).
- **A map on no chain** (a hub's map, a single map) is a set of one and takes Doom II's pace: UAC VPRB Redux holds 5.
- **Learned as you play:** a second into each map the monsters really on it are counted and kept by map. Maps not played
  yet are forecast by the scan x the real / scanned ratio of the maps played (once those hold 300 scanned monsters);
  where the maps played held five times what the scan read (Ashes Hard Reset: MAP01 0 read, 95 there), the others take
  the played maps' average.
- **Hexen format** (Threshold of Pain) and **the game's episodes as one set** (Ultimate Doom In Name Only: 36 maps,
  10,653 monsters, one every 250, 52) read as before; checked against this table.

**Did not load on the rig, for reasons outside the scan:** `TechnicolorAntichristBox.pk3` (a DECORATE error in BD22 VR
Reloaded's `decorate.rsqdual` with it loaded: "Weapon.AmmoGive1 is an unknown actor property") and
`RAMP2022-BUILD-737.pk3` (a script error in its own `animdefs.cc4`). Both were read from the file instead.
