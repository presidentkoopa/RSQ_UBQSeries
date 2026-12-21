# Monsters: code read

Read at commit `ce4990fd7327ddd8bf6c271abfaea374e68d5136` (branch `structure-lane`), 2026-12-21. Read only: nothing was built, run or changed. Files without a folder are in `Monsters/zscript/monsters/`; `rsqlt/` files are in `Monsters/zscript/`. The painted color packs (folder `MonsterRecolour`) have their own report.

## The short version, for the owner

**What it costs today.** 0.3 to 0.5% of the game's logic time in its own handlers. As with Score, part of the cost is not on that bill: every Brutal Doom monster carries an item of this mod, and the engine calls into it every tic, also at Common, where by design it changes nothing.

**The first thing to look at is a likely fault, not speed.** The white flash when you hit a monster is drawn with the engine's stencil style (`rsqlt/handler.zs:418-427`). The lighting mod found that such a sprite leaves its flat fill on for the voxel models drawn after it, and that is what turned your voxels gray. This flash runs **on every kill, and on every hit of a monster that has no tier look, by default**. If you still see barrels blink pale gray in a fight, this is the first suspect.

**The way to make it fast:**

1. **No item doing nothing.** At Common a monster needs a note of what it is, not a visit every tic.
2. **One listener for a birth.** Seven handlers of this mod each hear every object born in the game, and most of them ask first if it is one of ours by reading its name as text.
3. **One list of monsters.** Tier Looks, painted art and the kits each keep their own, and search it from the start at each hit.
4. **Fewer things thrown by Colourful Hell's monsters.** Seven of your approved trims are in. Five more from your list are not.

**Your calls:**

| # | Question | What you gain | What changes for you | My advice |
|---|---|---|---|---|
| 1 | Change how the hit flash is drawn? | No gray voxels in fights, if that is the cause | A flash by brightness and a white tint, or a ready white picture, in place of a flat white shape | Test first: Hit Flash off for one fight. If the voxels stay right, yes |
| 2 | The five open trims (Romero's beam, walking trails of the Abyss, black trooper's stance, the zombie's five searches, things that never end)? | Thousands of births in some attacks | Romero's beam and two trails look a little thinner; the rest nothing | Yes, each with a switch as before |
| 3 | Colourful Hell's monsters as a pack of their own, loaded only when you want them? | Most of 91,199 lines and 65 MB of pictures not read when you play Brutal Doom's monsters | Bosses come from Colourful Hell by default ("we will use the CH stuff for encounters and minibosses"), so you would load it nearly always | No |

## 1. What it does for the player

It decides who you meet. Brutal Doom's, XMVE's or Doom's monsters come as they are, but each can climb a ladder of thirteen colors, and each color fights in its own way: green leaves acid, blue zaps, brown heals its friends, red rages, abyss rises again. Or you meet Colourful Hell's roster, which also provides the Bosses. A monster can change color before your eyes, and it keeps its wounds when it does.

## 2. Features

`Monsters/README.md:22-90` has every row for the player.

| # | What | Where | Settings (default) | Your words |
|---|---|---|---|---|
| 1 | Monster Set: Brutal Doom and XMVE, Doom, Colourful Hell | RS_Roster.zs:309-407 | BD22 XMVE | |
| 2 | Tier kit: health, damage, speed, thirteen powers | RS_BDTier.zs:160-360, RS_BDTier.zs:1155-1317 | on; Monster Tier Common | "the enemy numbers need to come down ... we can't have a slog at high tiers" |
| 3 | Monster Tier changed in play, with a flash first | RS_Retier.zs:1240-1285 | Red at most | |
| 4 | Painted art for each color on Brutal Doom's bodies; else a tint | RS_BDArt.zs:341-467 | on | "Bd22 look is right" |
| 5 | Corpses, limbs and pieces keep their monster's color | RS_BDTier.zs:1143-1296 | on | |
| 6 | Tier Looks: shaders that show state, a hit, a wipe upward | `rsqlt/bus.zs`, `rsqlt/handler.zs` | on; needs the color packs | "what is this awful halo with the border?" (fixed) |
| 7 | Hit flash and squash | `rsqlt/handler.zs:314-458` | on | |
| 8 | Colourful Hell's roster, 17 families, caps and extras | the family folders | caps at Common | "we will use the CH stuff for encounters and minibosses" |
| 9 | 16 EX bosses | `plus/` | with raised caps or a Boss fight | |
| 10 | Rail guns fly as beams you can dodge | `chshared/RS_TravelBeam.zs:244-295` | none | |
| 11 | Champions, LegenDoom and size carried over a change of body | RS_Carry.zs:185-365 | none | |
| 12 | Quakes shake the controllers, never the view | `chshared/RS_ComfortQuake.zs` | none | |
| 13 | Spawn, inspect and raise rows for testing | RS_Diagnostics.zs, RSQ_MonsterRows.zs | Test and Debug | "Build it as proposed" |

Kits, colors and jobs under way are saved. What a Boss fight has marked does not change tier.

## 3. Every setting

| Setting | Kind | Default | Menu row (range) | Read by | Other mods |
|---|---|---|---|---|---|
| `rs_chp_whitespider` | nosave int | 1 | White Arachnotron Boss | RS_PlusEX.zs:94 | - |
| `rs_chp_blacksoul` | nosave int | 1 | Black Lost Soul Boss | RS_PlusEX.zs:105 | - |
| `rs_chp_whitemind` | nosave int | 1 | White Mastermind Boss | RS_PlusEX.zs:113 | - |
| `rsq_monster_set` | nosave int | 1 | Monster Set | RS_Diagnostics.zs:128, RS_Roster.zs:317 | - |
| `rsq_mon_bf_boss` | nosave int | 1 | Boss From | RS_Diagnostics.zs:129 | Miniboss |
| `rsq_mon_bf_thralls` | nosave int | 1 | Thralls From | RS_Diagnostics.zs:130 | Miniboss |
| `rsq_mon_retier_health` | nosave int | 1 | On Tier Change | RS_Retier.zs:1048 | - |
| `rsq_mon_bdtier` | nosave bool | true | Tiers | RS_BDTier.zs:747, RS_Retier.zs:1089 | Controls, Miniboss, Score, VisualRewards |
| `rsq_mon_worldtier` | server int | 1 | Monster Tier | RS_BDTier.zs:752, RS_Retier.zs:1090 | Controls, Miniboss, Score, VisualRewards |
| `rsq_mon_bdtier_debug` | nosave bool | false | Tier Log | RS_BDTier.zs:465 (+2), RS_Carry.zs:51 | - |
| `rsq_mon_art` | nosave bool | true | Painted Color Art | RS_BDArt.zs:163 | - |
| `rsq_mon_art_debug` | nosave bool | false | Painted Art Log | RS_BDArt.zs:43 (+1), RS_BDTier.zs:1138 | - |
| `rsq_mon_plus_debug` | nosave bool | false | Plus Boss Log | RS_PlusEX.zs:151 | - |
| `rs_ch_colorblind` | nosave int | 0 | Tier Icons | RS_BDTier.zs:311, RS_ZombiemanFX.zs:74 (+1), RS_PlusEX.zs:62 | - |
| `rsq_mon_ch_extras` | nosave int | 1 | Extra Colors | RSQ_MonsterRows.zs:25 (+1) | - |
| `rs_roster_enable` | nosave bool | true | Caps On | RS_Roster.zs:357 (+1) | - |
| `rs_roster_zombieman` | nosave int | 1 | Zombieman (1 to 13) | RS_Roster.zs:125 | - |
| `rs_roster_shotgunner` | nosave int | 1 | Shotgunner (1 to 13) | RS_Roster.zs:126 | - |
| `rs_roster_chaingunner` | nosave int | 1 | Chaingunner (1 to 13) | RS_Roster.zs:127 | - |
| `rs_roster_imp` | nosave int | 1 | Imp (1 to 13) | RS_Roster.zs:128 | - |
| `rs_roster_demon` | nosave int | 1 | Demon (1 to 13) | RS_Roster.zs:129 | - |
| `rs_roster_spectre` | nosave int | 1 | Spectre (1 to 13) | RS_Roster.zs:130 | - |
| `rs_roster_cacodemon` | nosave int | 1 | Cacodemon (1 to 13) | RS_Roster.zs:131 | - |
| `rs_roster_lostsoul` | nosave int | 1 | Lost Soul (1 to 13) | RS_Roster.zs:132 | - |
| `rs_roster_painelemental` | nosave int | 1 | Pain Elemental (1 to 13) | RS_Roster.zs:133 | - |
| `rs_roster_hellknight` | nosave int | 1 | Hell Knight (1 to 13) | RS_Roster.zs:134 | - |
| `rs_roster_baron` | nosave int | 1 | Baron of Hell (1 to 13) | RS_Roster.zs:135 | - |
| `rs_roster_revenant` | nosave int | 1 | Revenant (1 to 13) | RS_Roster.zs:136 | - |
| `rs_roster_fatso` | nosave int | 1 | Mancubus (1 to 13) | RS_Roster.zs:137 | - |
| `rs_roster_arachnotron` | nosave int | 1 | Arachnotron (1 to 13) | RS_Roster.zs:138 | - |
| `rs_roster_archvile` | nosave int | 1 | Arch-Vile (1 to 13) | RS_Roster.zs:139 | - |
| `rs_roster_cyberdemon` | nosave int | 1 | Cyberdemon (1 to 13) | RS_Roster.zs:140 | - |
| `rs_roster_mastermind` | nosave int | 1 | Spider Mastermind (1 to 13) | RS_Roster.zs:141 | - |
| `rs_ch_brown` | nosave int | 2 | Brown | RS_Retier.zs:752, RS_Roster.zs:185, RSQ_MonsterRows.zs:30 (+1), 18 more files | - |
| `rs_ch_cyan` | nosave int | 2 | Cyan | RS_Retier.zs:751, RS_Roster.zs:184, RSQ_MonsterRows.zs:30 (+1), 18 more files | - |
| `rs_ch_fireblu` | nosave int | 2 | FireBlu | RS_Retier.zs:753, RS_Roster.zs:186, RSQ_MonsterRows.zs:31 (+1), 18 more files | - |
| `rs_ch_gray` | nosave int | 2 | Gray | RS_Retier.zs:754, RS_Roster.zs:187, RSQ_MonsterRows.zs:31 (+1), 18 more files | - |
| `rs_ch_abyss` | nosave int | 2 | Abyss | RS_Retier.zs:755, RS_Roster.zs:188, RSQ_MonsterRows.zs:30 (+1), 18 more files | - |
| `rs_ch_blackboss` | nosave int | 1 | Black Boss | RS_Retier.zs:764, RS_ScoreReadout.zs:191, RS_Cyberdemon.zs:234, 16 more files | - |
| `rs_ch_whiteboss` | nosave int | 1 | White Boss | RS_Retier.zs:764, RS_ScoreReadout.zs:190, RS_Cyberdemon.zs:265, 16 more files | - |
| `rs_ch_exboss` | nosave int | 2 | EX Bosses | RS_ScoreReadout.zs:201 (+1), RS_Zombieman.zs:169 (+2), RS_Chaingunner.zs:151 (+2), 9 more files | - |
| `rs_ch_abyssmark` | nosave int | 0 | Abyss Shot Markers | RS_ZombiemanFX.zs:299 | - |
| `rs_ch_cyanbounce` | nosave int | 0 | Cyan Monsters Dodge | RS_Archvile.zs:490, RS_Baron.zs:566, RS_Chaingunner.zs:380 (+2), 5 more files | - |
| `rs_ch_intercept` | nosave int | 0 | Lead-Aimed Shots | RS_Cyberdemon.zs:1070, RS_Baron.zs:1106, RS_HellKnight.zs:1044 | - |
| `rs_ch_nerfredboss` | nosave int | 1 | Red Boss Form | RS_Archvile.zs:197 (+1), RS_Baron.zs:171 (+1) | - |
| `rs_ch_yellowrev` | nosave int | 0 | Orange Revenant | RS_Revenant.zs:1580 (+1) | - |
| `rs_ch_rawket` | nosave int | 1 | Normal Rocket Damage | RS_CyberdemonFX.zs:1343 | - |
| `rs_mon_dbg_hostile` | nosave bool | false | Spawn Hostile | RS_Diagnostics.zs:118 | - |
| `rsq_mon_dbg_family` | nosave int | 0 | Family | RS_Diagnostics.zs:71 | - |
| `rsq_mon_trim_penta` | nosave bool | true | Pentagram Fires | RS_CyberdemonFX.zs:2319 | - |
| `rsq_mon_trim_vileeyes` | nosave bool | true | Black Vile Eyes | RS_ArchvileFX.zs:2048 | - |
| `rsq_mon_trim_stracer` | nosave bool | true | Tracer Puffs | RS_CyberdemonFX.zs:2691, RS_LostSoulFX.zs:1456, RS_MastermindFX.zs:2733 | - |
| `rsq_mon_trim_volcano` | nosave bool | true | Volcano Smoke | RS_CyberdemonFX.zs:2022 (+2) | - |
| `rsq_mon_trim_frostwing` | nosave bool | true | Frost Wing Feathers | RS_Baron.zs:415 (+15) | - |
| `rsq_mon_trim_splash` | nosave bool | true | Abyss Walk Splashes | RS_Cyberdemon.zs:659 (+3), RS_Archvile.zs:631 (+3), RS_Zombieman.zs:851 (+1), 6 more files | - |
| `rsq_mon_trim_dirt` | nosave bool | true | Tentacle Dirt Once | RS_Baron.zs:2361 | - |
| `rsqlt_on` | server bool | true | Tier Looks | bus.zs:53, handler.zs:115 (+2) | - |
| `rsqlt_flash` | server bool | true | Hit Flash | handler.zs:318 (+1) | - |
| `rsqlt_t_green` | server bool | true | Green Acid | bus.zs:67, handler.zs:117 | - |
| `rsqlt_t_blue` | server bool | true | Blue Zap | bus.zs:68, handler.zs:118 | - |
| `rsqlt_t_purple` | server bool | true | Purple Veins | bus.zs:69, handler.zs:119 | - |
| `rsqlt_t_cyan` | server bool | true | Cyan Frost | bus.zs:70, handler.zs:120 | - |
| `rsqlt_t_brown` | server bool | true | Brown Heal | bus.zs:71, handler.zs:121 | - |
| `rsqlt_t_yellow` | server bool | true | Yellow Fire | bus.zs:72, handler.zs:122 | - |
| `rsqlt_t_fireblu` | server bool | true | FireBlu Flame | bus.zs:73, handler.zs:123 | - |
| `rsqlt_t_gray` | server bool | true | Gray Stone | bus.zs:74, handler.zs:124 | - |
| `rsqlt_t_red` | server bool | true | Red Rage | bus.zs:75, handler.zs:125 | - |
| `rsqlt_t_abyss` | server bool | true | Abyss Phase | bus.zs:76, handler.zs:126 | - |
| `rsqlt_t_black` | server bool | true | Black Smolder | bus.zs:77, handler.zs:127 | - |
| `rsqlt_t_white` | server bool | true | White Shine | bus.zs:78, handler.zs:128 | - |
| `rsqlt_x_bus` | server bool | true | Per-Monster Looks | bus.zs:53 | - |
| `rsqlt_x_clock` | server bool | true | Own Clock | bus.zs:274 | - |
| `rsqlt_x_state` | server bool | true | State Looks | bus.zs:267 | - |
| `rsqlt_x_flash` | server bool | true | Shader Hit Flash | bus.zs:226 | - |
| `rsqlt_x_wipe` | server bool | true | Tier-up Wipe | bus.zs:359 | - |
| `rsqlt_x_arcade` | server bool | true | Arcade Finish | bus.zs:158 (+1), handler.zs:168 | - |
| `rsqlt_x_arcade_once` | nosave bool | false | none | handler.zs:168 | - |
| `rsqlt_x_debug` | server bool | false | none | **nothing** | - |
| `rsqlt_roomglow` | server bool | true | Room Glow | **nothing** | - |
| `rsqlt_lineup_mon` | user int | 9 | Lineup Monster | lineup.zs:147 | - |
| `rsqlt_lineup_class` | user string | "" | none | lineup.zs:153 | - |

## 4. What others rely on

**`RSQMN_RosterService`** (RS_ScoreReadout.zs): `tier`, `tier.ago`, `tier.from`, `tier.next`, `class.tier`, `class.set`, `set`, `set.class`, `set.class.ex`, `spawn.odds`, `retier`, `ex`, `headshot`. Miniboss picks and raises its Bosses with these; Score names and pays by them; VisualRewards sizes the reward.

**Names in other mods' code:** `RS_FightHold` (Miniboss puts it on its Boss and thralls), `RS_BDShotMark` (Optimization copies it to its rounds), the class names of Colourful Hell's monsters, the console names `rs_retier` and `rs_retier_all`.

**Order:** `RS_CarryFirst` hears a birth before every other mod (order -1100) and `RS_CarryLast` after all (1100). That is how it tells which color came from whom.

**What it asks of others:** Champions, LegenDoom, Universal Entropy and XMVE by class name; SlowMo (`scale`) for its beams.

## 5. What runs when

| When | What | Where | Mark |
|---|---|---|---|
| Every tic, each living Brutal Doom monster | Is its tint still ours, its age, its power | RS_BDTier.zs:283-356 | Only for a colored one |
| Every tic, each such monster and each colored piece | Which painted picture faces you now | RS_BDArt.zs:341-467 | Nothing at Common; else in sight only |
| Every tic, colored ones with a tier shader | Its state written into its roll, for the shader | `rsqlt/bus.zs:352-370` | On change |
| Every 8 tics, **all** monsters | Distance, tier asked by name at times | `rsqlt/bus.zs:374-419` | Colored ones |
| Every birth of anything | Seven listeners: carry first, kit, roster, EX notice, looks, line-up, carry last | RS_Carry.zs:255-291, RS_BDTier.zs:1155-1218, RS_Retier.zs:1410-1449, `rsqlt/bus.zs:172-176`, RS_Carry.zs:339-365 | One |
| Every new class at a birth | Is it a Doom monster we replace | RS_Roster.zs:309-325 | Leaves early. The set could be tested first |
| Every hit | The victim's list place searched; color looked for; flash begun | `rsqlt/handler.zs:314-367` | Keep a pointer on the monster |
| Every hit by a colored monster | Its power | RS_BDTier.zs:1260-1275 | Needed |
| Every frame of a Colourful Hell monster | Its own states, with 1,440 icon calls in them | the family folders | Icon calls answer at once since 11-27 |

**What was measured** (earlier lanes)

- Each birth: the kit handler's Carry 1.1 to 1.3 µs (`TestRig/proftool/README.md:146`).
- Tier icons no longer born when they are off: 400 to 600 births a second at 200 monsters, estimated (`TestRig/proftool/DECISIONS_2026-11-27.md:19`).
- A change of Monster Tier with 112 to 118 monsters made no visible hitch (`design/code_read_2026-12-12/proof/perf/RESULT.md`).

## 6. Against the engine

**Does it right.** The painted art is a clever way around a hard wall. The engine numbers sprite frames up to 65,535 for everything you load, and twelve painted copies of each monster cannot fit. A picture named by its path counts against nothing, so an actor is told directly which picture to show, and each is loaded only when first needed (RS_BDArt.zs:11-22). Brutal Doom's own files are never touched.

**Does by hand what the engine does.** Turning: the engine picks the picture for the side you see. A picture set by hand has one side, so the script must follow your view each tic. There is no way round this in this engine.

**Fights the engine.**

- **Stencil in the hit flash** (`rsqlt/handler.zs:422`). See `TextureLights/zscript/rstl/frames.zs:26-32`.
- **Work each tic by inventory items** on every monster.
- **Class names read as text** to ask "is it ours". `RS_` at the front of a name is tested in seven places.

## 7. Faults found

1. **The hit flash may turn voxels gray** in every fight. It follows from the lighting's finding and this code; I did not see it happen. A hit on a monster drawn by a tier shader does not use it; every kill does.
2. **Five rows of your list of 11-27 are still open:** 60 (Romero EX beam: up to 5,500 tokens and explosions an attack; `plus/RS_PlusBlackCybieEX.zs:352-367`), 61, 62, 63 and 64 (`TestRig/proftool/DECISIONS_2026-11-27.md:83-87`).
3. **Two settings do nothing here:** `rsqlt_x_debug` and `rsqlt_roomglow` (Glow In The Dark reads the second).
4. **A loaded savegame undoes your Tier Looks choices.** All 22 `rsqlt_` settings are still the `server` kind (`Monsters/CVARINFO.txt:142-165`), which a saved game carries and puts back. The rest of the series left that kind on 2026-12-07 for this reason (`Whip/CVARINFO.txt:4-7`). Making them `nosave` ends it; they start once from their defaults. World Tier is the same kind on purpose: a save should bring its own tier back (`Monsters/CVARINFO.txt:45-50`). Leave that one.

## 8. How to rebuild it

**The shape.** Two halves that hardly know each other. *The roster* (Colourful Hell's monsters, 82,000 lines of states) stays as it is, trimmed. *The ladder* (kits, colors, looks, carry) becomes one handler with one record a monster; the record has slots for kit, art and look, and a monster points to its record.

| # | Step | Gain | Measured or expected | Look or play |
|---|---|---|---|---|
| 1 | **Hit flash without stencil** (your call 1) | Voxels right | To be seen | Nearly the same |
| 2 | **A record for each monster; work each tic only for colored ones** | At Common: no call a tic for any monster. At other tiers: one in place of three | Expected | Same |
| 3 | **One birth listener**, with "whose class is this" kept per class | Six calls and several texts a birth, at 1,100 to 1,400 births a second in the big fight | Expected | Same. The first and last listener must stay two, because of their order |
| 4 | **Hit and look by pointer** | A search through all monsters at each hit | Expected; grows with the crowd | Same |
| 5 | **Art in sight only** | An angle and compares for each colored thing each tic | Expected | Same. One tic late at most when you turn |
| 6 | **The open trims** (your call 2) | Thousands of births in single attacks | Your list's numbers | See the call |

**Risks**

- The ladder's rules are many and were tuned with you. Compare health, damage and speed for all families and tiers, old against new, before anything else.
- Saves hold the kit items by class. A move to records breaks saves made before.
- The painted art packs name pictures by path. Do not move them.

**Start-up weight**

| | |
|---|---|
| Script lines | 91,199, of which about 82,000 are Colourful Hell's monsters |
| Classes | 1,688 |
| Pictures | 19,902 (65.8 MB), 9,491 of them sprites that count toward the engine's limit |
| Sounds | 975 (21.0 MB) |
| Handlers | 10 |
| Settings | 81; 23 of the kind the server owns |

**What a rebuild must not lose:** a change of color keeps the share of health, the champion, the legendary, the size and Score's count; no monster ends as a frozen statue; a Boss fight's monsters never change by themselves; pieces keep their color; only our own look is ever painted over.

## 9. Not known, and the one test

- Whether the hit flash is what you see as gray voxels, if you still see any.
- What the items cost at Common in a big fight.

**The one test:** in the headset, a room with voxel barrels. Shoot monsters with Hit Flash on, then off. That decides step 1.

## 10. Parked for 3.0 on REMA (online play)

Not for now. The painted art is chosen for one viewer and cannot be right for two (its own note says so). Looks sent through a monster's roll are part of the shared world. On your engine each player's view needs its own picture.
