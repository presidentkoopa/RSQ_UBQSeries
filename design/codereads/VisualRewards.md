# Visual Rewards: code read

Read at commit `ce4990fd7327ddd8bf6c271abfaea374e68d5136` (branch `structure-lane`), 2026-12-21. Read only: nothing was built, run or changed. Files without a folder are in `VisualRewards/pk3/zscript/`.

## The short version, for the owner

**What it costs today.** 0.3 to 0.5% of the game's logic time, not counting what the engine pays for the bits: one death can throw up to 100 of them, and each is a full object that falls, bounces and can be picked up.

**The first thing to look at is a likely fault.** Every time you hit a monster, its health bar flashes white for one tic. That flash is drawn with the engine's stencil style (`rsqthp/bar.zs:331-342`), the kind the lighting mod found to turn your voxels gray. It happens on **every hit, by default**, which makes it the most frequent use of that style in the whole series. Monsters' own hit flash is the second.

**The way to make it fast without changing what you see:**

1. **Fewer, richer bits.** A bit can already be worth several (the code has a big one). Ten that look like a shower and carry the worth of a hundred cost a tenth.
2. **Bits that truly sleep.** They nap since 12-14, but each still has its own turn every tic to find that it may nap. The Optimization mod has a list the engine never walks; use that.
3. **Health bars as visual effects, not objects.** Each hurt monster has a bar of up to nine separate objects. The damage numbers beside them already use the light kind.

**Your calls:**

| # | Question | What you gain | What changes for you | My advice |
|---|---|---|---|---|
| 1 | Change how the bar flashes white? | No gray voxels on hits, if this is the cause | A ready white bar picture for one tic. It would look the same | Yes, first of all |
| 2 | How many bits may one death throw? Today 100 ("100 bits at most") | Each bit not thrown is an object not moved, for up to 7 seconds | With 30 at most, a Boss's shower is thinner, each bit is worth more, nothing is lost | 40, with bigger bits for the rest |
| 3 | Show at most the 24 nearest health bars (an option now, off)? | Less work and drawing in a crowd | Bars farther than the 24th are not shown | Yes, on |

## 1. What it does for the player

What you do shows. Hit a monster and a small bar appears over it; numbers spray from the wound and add up; HEADSHOT, combos, a slam on the kill. Then it bursts into bits: red, blue, green, gold and steel, which sparkle and fly to you and land on your wrist as "+25". Words rise in the world when it matters: LEVEL UP!, REVIVE!, REVENGE!, 1UP. Bosses arrive on beams of light, with their own music.

## 2. Features

`VisualRewards/README.md:15-47` has every row for the player.

| # | What | Where | Settings (default) | Your words |
|---|---|---|---|---|
| 1 | Health bars with marks for held, stunned, burning, Boss, tier, champion | `rsqthp/handler.zs:464-700`, `rsqthp/bar.zs:165-590` | on; options for aim only, nearest 24, distance, all off | "i cannot see healthbars in darkdoom lite classic or dark" |
| 2 | Damage numbers, total, combo, headshot, overkill | `rsqthp/damnums/events.zs:142-196`, `rsqthp/damnums/events.zs:1047-1640` | on; at most 12 | "they are fuckin huge"; "more like the little jets than the big jets"; "why are all of my damnums having a seizure?" |
| 3 | Gains fly to your wrist | same | on | |
| 4 | Kill bits: health 25, armor 10, ammo 5; gold, steel, battery | `rsqvr/killrewards.zs:260-620` | on; one roll per 10 health, half drop; vanish after 7 s; fly from 2 m | "80% ... held weapons, 20% ... owned but not in hand"; "maybe gold bits can last a little bit longer than other bits" |
| 5 | Bit sparkle and pop | `rsqvr/bitsparkle.zs` | on; at most 48 alive | approved 12-14 |
| 6 | Extra bits in a Boss fight; a Boss's gold | `rsqvr/killrewards.zs:374-411` | on | "Ammo burst when the Boss steps up" |
| 7 | Words in the world, banners, toasts | `rsqvr/words.zs`, `rsqvr/worldwords.zs`, `rsqvr/banners.zs:339-1066` | World | "i want them in world but i want them at the bottom of the hud as well" |
| 8 | Arrival beams | `rsqvr/beams.zs:170-420` | on | |
| 9 | Music and sounds of scenes | `rsqvr/scenes.zs` | on | |
| 10 | Invulnerability bar | `rsqvr/invbar.zs` | on | |
| 11 | Names over LegenDoom drops; THREAT! | `rsqvr/ldword.zs` | on; off | |

Bits and bars are saved with the level. Numbers are not.

## 3. Every setting

| Setting | Kind | Default | Menu row (range) | Read by | Other mods |
|---|---|---|---|---|---|
| `rsqthp_on` | nosave bool | true | HP Bars | KEYCONF.txt:1, handler.zs:260 | - |
| `rsqthp_scheme` | nosave int | 0 | Bar Colors | KEYCONF.txt:1, handler.zs:261 | VisualRewards |
| `rsqthp_scale` | nosave float | 0.3 | Bar Size (0.05 to 1.0) | KEYCONF.txt:1, handler.zs:262, events.zs:1268 | VisualRewards |
| `rsqthp_far` | nosave float | 2.0 | Far Size (1.0 to 3.0) | KEYCONF.txt:1, words.zs:513, handler.zs:263, 1 more files | - |
| `rsqthp_offset` | nosave float | 0.1 | Height (-0.5 to 0.5) | KEYCONF.txt:1, handler.zs:264 | - |
| `rsqthp_bright` | nosave bool | true | Full Bright | KEYCONF.txt:1, handler.zs:265 | - |
| `rsqthp_stealth` | nosave bool | true | Fade With Stealth | KEYCONF.txt:1, handler.zs:266 | - |
| `rsqthp_overheal` | nosave bool | true | Overheal Strip | KEYCONF.txt:1, handler.zs:267 | - |
| `rsqthp_markers` | nosave bool | true | Status Markers | KEYCONF.txt:1, handler.zs:268 | - |
| `rsqthp_tiericons` | nosave bool | true | Tier Icons | KEYCONF.txt:1, handler.zs:269 | - |
| `rsqthp_aimed` | nosave bool | false | Only Where I Aim | KEYCONF.txt:1, handler.zs:270 | - |
| `rsqthp_chunk` | nosave bool | false | Damage Chunk | KEYCONF.txt:1, handler.zs:271 | - |
| `rsqthp_ally` | nosave bool | false | Ally Bars | KEYCONF.txt:1, handler.zs:272 | - |
| `rsqthp_nearest` | nosave bool | false | Nearest 24 Only | KEYCONF.txt:1, handler.zs:273 | - |
| `rsqthp_limit` | nosave bool | false | Distance Limit | KEYCONF.txt:1, handler.zs:274 | - |
| `rsqthp_limitdist` | nosave float | 1536 | Limit Distance (256 to 4096) | KEYCONF.txt:1, handler.zs:275 | - |
| `rsqthp_dmg` | nosave bool | true | Damage Numbers | KEYCONF.txt:1, events.zs:144 (+2) | VisualRewards |
| `rsqthp_dmg_all` | nosave bool | false | Numbers For | KEYCONF.txt:1, events.zs:126 | VisualRewards |
| `rsqthp_dmg_spray` | nosave bool | false | Shotgun Spray | KEYCONF.txt:1, events.zs:160 | VisualRewards |
| `rsqthp_dmg_colour` | user string | "RSQTHP_DamDefault" | Classic Color | KEYCONF.txt:1, events.zs:331 | VisualRewards |
| `rsqthp_dmg_physics` | user int | 0 | Motion Without Pop | KEYCONF.txt:1, events.zs:330 | VisualRewards |
| `rsqthp_dmg_types` | user bool | true | Classic Type Colors | KEYCONF.txt:1, events.zs:332 | VisualRewards |
| `rsqthp_dmg_face` | user int | 0 | Number Font | KEYCONF.txt:1, events.zs:315 | - |
| `rsqthp_dmg_q` | user int | 0 | Text Quality | KEYCONF.txt:1, events.zs:317 | - |
| `rsqthp_dmg_pop` | user bool | true | Pop and Settle | KEYCONF.txt:1, events.zs:318 | - |
| `rsqthp_dmg_size` | user bool | false | Size by Hit | KEYCONF.txt:1, events.zs:319 | - |
| `rsqthp_dmg_grow` | user bool | false | Grow with Distance | KEYCONF.txt:1, events.zs:320 | - |
| `rsqthp_dmg_total` | user bool | true | Running Total | KEYCONF.txt:1, events.zs:321 | - |
| `rsqthp_dmg_slam` | user bool | true | Kill Slam | KEYCONF.txt:1, events.zs:322 | - |
| `rsqthp_dmg_overkill` | user bool | false | Overkill Word | KEYCONF.txt:1, killrewards.zs:247, events.zs:323 | - |
| `rsqthp_dmg_head` | user bool | true | Headshot Word | KEYCONF.txt:1, events.zs:324 | - |
| `rsqthp_dmg_comfort` | user bool | true | Out of Your Face | KEYCONF.txt:1, events.zs:325 | - |
| `rsqthp_dmg_max` | user int | 12 | Most Numbers | KEYCONF.txt:1, events.zs:326 | - |
| `rsqthp_dmg_gains` | user bool | true | Gains on You | KEYCONF.txt:1, events.zs:327 | - |
| `rsqthp_dmg_hitstop` | user bool | true | Freeze in Hit Stop | KEYCONF.txt:1, events.zs:328 | - |
| `rsqthp_dmg_slowmo` | user int | 0 | Numbers in Slow Motion | KEYCONF.txt:1, events.zs:329 | - |
| `rsqthp_dn_combo` | user bool | true | Combo Counter | KEYCONF.txt:1, events.zs:333 | - |
| `rsqthp_dn_flash` | user bool | true | Headshot Flash | KEYCONF.txt:1, events.zs:334 | - |
| `rsqthp_dn_cycle` | user bool | true | Headshot Cycling | KEYCONF.txt:1, events.zs:335 | - |
| `rsqthp_dn_size` | user float | 1.0 | Number Size (0.25 to 3.0) | KEYCONF.txt:1, events.zs:355 | VisualRewards |
| `rsqthp_dn_wordsize` | user float | 1.0 | Word Size (0.25 to 3.0) | KEYCONF.txt:1, worldwords.zs:310, words.zs:498, 1 more files | VisualRewards |
| `rsqthp_dn_shake` | user bool | true | Combo Shake | KEYCONF.txt:1, events.zs:336 | - |
| `rsqthp_dn_clear` | user bool | true | Clear of Walls | KEYCONF.txt:1, events.zs:337 | - |
| `rsqthp_dn_hitcol` | user int | -2 | Hit Colors | KEYCONF.txt:1, events.zs:338 | - |
| `rsqthp_dn_totcol` | user int | -1 | Total Colors | KEYCONF.txt:1, events.zs:339 | - |
| `rsqthp_dn_ramp` | user int | 0 | Combo Colors | KEYCONF.txt:1, events.zs:340 | - |
| `rsqthp_dn_headcol` | user int | 3 | Headshot Color | KEYCONF.txt:1, events.zs:341 | - |
| `rsqthp_lvl` | user bool | true | Player Level Up | KEYCONF.txt:1, events.zs:342 | VisualRewards |
| `rsqthp_lvl_slow` | user bool | false | Level Up Slow Motion (0 to 1) | KEYCONF.txt:1, events.zs:343 | - |
| `rsqthp_lvl_wpn` | user bool | true | Weapon Level Up | KEYCONF.txt:1, events.zs:344 | - |
| `rsqthp_lvl_wpn_toast` | user bool | true | Wrist Toast (0 to 1) | KEYCONF.txt:1, events.zs:345 | - |
| `rsqthp_lvl_bandcol` | user int | 3 | Band Color | KEYCONF.txt:1, events.zs:346 | - |
| `rsqthp_lvl_textcol` | user int | 3 | Text Color (0 to 1) | KEYCONF.txt:1, events.zs:347 | - |
| `rsqthp_lvl_tagcol` | user int | 3 | Weapon Tag Color (0 to 1) | KEYCONF.txt:1, events.zs:348 | - |
| `rsqgb_kr_enabled` | nosave bool | true | Kill Rewards | KEYCONF.txt:1, killrewards.zs:262 (+1) | SlowMo, VisualRewards |
| `rsqgb_kr_mode` | nosave int | 0 | Drop Mode | KEYCONF.txt:1, killrewards.zs:293 | VisualRewards |
| `rsqgb_kr_amount` | nosave int | 1 | Bits per Kill | KEYCONF.txt:1, killrewards.zs:115 | VisualRewards |
| `rsqgb_kr_hp_ratio` | nosave int | 10 | Health per Bit (1 to 100) | KEYCONF.txt:1, killrewards.zs:119 | - |
| `rsqgb_kr_boss` | nosave int | 3 | Boss Fountain | KEYCONF.txt:1, killrewards.zs:291 | VisualRewards |
| `rsqgb_kr_mix` | nosave int | 4 | What Drops | KEYCONF.txt:1, killrewards.zs:127 | VisualRewards |
| `rsqgb_kr_ratio_health` | nosave int | 15 | Mix Health (0 to 100) | KEYCONF.txt:1, killrewards.zs:132 | - |
| `rsqgb_kr_ratio_armor` | nosave int | 20 | Mix Armor (0 to 100) | KEYCONF.txt:1, killrewards.zs:132 | - |
| `rsqgb_kr_ratio_ammo` | nosave int | 65 | Mix Ammo (0 to 100) | KEYCONF.txt:1, killrewards.zs:132 | VisualRewards |
| `rsqgb_kr_chance` | nosave int | 50 | Drop Chance (0 to 100) | KEYCONF.txt:1, killrewards.zs:455 (+1) | VisualRewards |
| `rsqgb_kr_vanish` | nosave int | 0 | Bits Vanish As | KEYCONF.txt:1, killrewards.zs:734 | - |
| `rsqgb_kr_life` | nosave int | 7 | Bits Vanish After | KEYCONF.txt:1, killrewards.zs:837 (+1) | VisualRewards |
| `rsqgb_kr_ammo_give` | nosave int | 0 | Ammo Bits Give | KEYCONF.txt:1, killrewards.zs:1013 | - |
| `rsqgb_kr_ammotype1` | nosave bool | true | Ammo Type 1 Counts | KEYCONF.txt:1, killrewards.zs:1001 | - |
| `rsqgb_kr_ammotype2` | nosave bool | false | Ammo Type 2 Counts | KEYCONF.txt:1, killrewards.zs:1002 | - |
| `rsqvr_kr_sparkle` | nosave bool | true | Bit Sparkle | KEYCONF.txt:1, killrewards.zs:852 | - |
| `rsqvr_kr_other` | nosave bool | true | Ammo for Other Guns | KEYCONF.txt:1, killrewards.zs:577 | - |
| `rsqgb_kr_magnet` | nosave float | 2.0 | Bits Fly to Me (0.0 to 4.0) | KEYCONF.txt:1, killrewards.zs:109 (+2) | VisualRewards |
| `rsqgb_kr_debug` | nosave noarchive bool | false | Debug Log | KEYCONF.txt:1, killrewards.zs:312 (+6) | - |
| `rsqgb_kr_min` | nosave int | 1 | Range Fewest (1 to 25) | KEYCONF.txt:1, killrewards.zs:297 | - |
| `rsqgb_kr_max` | nosave int | 3 | Range Most (1 to 25) | KEYCONF.txt:1, killrewards.zs:297 | - |
| `rsqgb_kr_rnd` | nosave bool | true | Range Random | KEYCONF.txt:1, killrewards.zs:298 | - |
| `rsqvr_fkr` | nosave bool | true | Fight Kill Rewards | KEYCONF.txt:1, killrewards.zs:376 (+1) | - |
| `rsqvr_fkr_range` | nosave int | 256 | Close Kill (0 to 1024) | KEYCONF.txt:1, killrewards.zs:378 | - |
| `rsqvr_fkr_chain` | nosave float | 2.0 | Quick Kill (0.0 to 5.0) | KEYCONF.txt:1, killrewards.zs:379 | - |
| `rsqvr_fkr_health` | nosave int | 2 | Extra Health Bits (0 to 10) | KEYCONF.txt:1, killrewards.zs:386 | - |
| `rsqvr_fkr_armor` | nosave int | 2 | Extra Armor Bits (0 to 10) | KEYCONF.txt:1, killrewards.zs:386 | - |
| `rsqvr_fkr_thrallhp` | nosave bool | true | Thralls Drop Health | KEYCONF.txt:1, killrewards.zs:388 | - |
| `rsqvr_gold` | nosave bool | true | Gold Bits | KEYCONF.txt:1, killrewards.zs:1121 (+1) | - |
| `rsqvr_gold_from` | nosave int | 0 | Gold From | KEYCONF.txt:1, killrewards.zs:1108 | - |
| `rsqvr_gold_share` | nosave int | 25 | Gold Share (0 to 100) | KEYCONF.txt:1, killrewards.zs:1122 | - |
| `rsqvr_gold_value` | nosave int | 5 | Gold per Bit (1 to 50) | KEYCONF.txt:1, killrewards.zs:1106 | - |
| `rsqvr_gold_fountain` | nosave int | 20 | Boss Gold Fountain (0 to 100) | KEYCONF.txt:1, killrewards.zs:1176 (+1) | - |
| `rsqvr_gold_champion` | nosave int | 6 | Champion Gold Fountain (0 to 50) | KEYCONF.txt:1, killrewards.zs:1176 (+1) | - |
| `rsqvr_gold_bigboss` | nosave int | 180 | Big Boss Gold Fountain (0 to 300) | KEYCONF.txt:1, killrewards.zs:1177 (+1) | - |
| `rsqvr_gold_tiered` | nosave bool | true | Tier-Sized Boss Gold | killrewards.zs:1161 | - |
| `rsqvr_gold_boss_base` | nosave int | 40 | none | killrewards.zs:1183 | - |
| `rsqvr_gold_boss_step` | nosave int | 8 | none | killrewards.zs:1183 | - |
| `rsqvr_gold_big_step` | nosave int | 20 | none | killrewards.zs:1182 | - |
| `rsqvr_gold_life` | nosave int | 20 | Gold Bits Vanish After (5 to 60) | KEYCONF.txt:1, killrewards.zs:839 (+1) | - |
| `rsqvr_gold_log` | nosave bool | false | Gold Log | KEYCONF.txt:1, killrewards.zs:1105 | - |
| `rsqvr_steel` | nosave bool | true | Steel Bits | KEYCONF.txt:1, killrewards.zs:1254 | - |
| `rsqvr_steel_share` | nosave int | 15 | Steel Share (0 to 100) | KEYCONF.txt:1, killrewards.zs:1257 | - |
| `rsqvr_steel_value` | nosave int | 1 | Condition per Steel Bit (1 to 10) | KEYCONF.txt:1, killrewards.zs:1241 | - |
| `rsqvr_steel_log` | nosave bool | false | Steel Log | KEYCONF.txt:1, killrewards.zs:1240 | - |
| `rsqvr_cfgver` | user int | 0 | none | killrewards.zs:242 | - |
| `rsqvr_beams` | nosave bool | true | Arrival Beams | KEYCONF.txt:1, beams.zs:177 | - |
| `rsqvr_rewardwords` | user int | 0 | Reward Words | KEYCONF.txt:1, worldwords.zs:99 | - |
| `rsqvr_words` | user bool | true | Monster Words | KEYCONF.txt:1, words.zs:494 | Graveyard |
| `rsqvr_wordfont` | user int | 0 | Word Font | KEYCONF.txt:1, words.zs:511 | VisualRewards |
| `rsqvr_monword_size` | user float | 1.0 | Monster Word Size (0.25 to 2.0) | KEYCONF.txt:1, words.zs:505 | - |
| `rsqvr_scene_debug` | nosave bool | false | none | KEYCONF.txt:1, scenes.zs:275 | - |
| `rsqvr_scene_music` | user bool | true | Scene Music | KEYCONF.txt:1, scenes.zs:85 | - |
| `rsqvr_scene_mode` | user int | 0 | Scene Music Mode | KEYCONF.txt:1, scenes.zs:79 | - |
| `rsqvr_scene_volume` | user float | 1.0 | Scene Music Volume (0.1 to 1.0) | KEYCONF.txt:1, scenes.zs:207 (+1) | - |
| `rsqvr_scene_fade` | user float | 2.0 | Scene Crossfade (0.5 to 5.0) | KEYCONF.txt:1, scenes.zs:75 | - |
| `rsqvr_ldword` | user bool | false | Threat Word | MAPINFO.txt:3, KEYCONF.txt:1, killrewards.zs:254, 2 more files | - |
| `rsqvr_ldword_secs` | user float | 3 | Threat Word (0 to 10) | KEYCONF.txt:1, ldword.zs:75 | - |
| `rsqvr_lddrop` | user bool | true | Drop Words | KEYCONF.txt:1, words.zs:509 | - |
| `rsqvr_pops` | user bool | true | Pops | KEYCONF.txt:1, words.zs:496 | - |
| `rsqvr_banners` | user bool | true | Banners | MAPINFO.txt:3, KEYCONF.txt:1, worldwords.zs:215 (+1), 5 more files | - |
| `rsqvr_banner_size` | user float | 1.0 | Banner Size (0.5 to 2.0) | KEYCONF.txt:1, banners.zs:459 | - |
| `rsqvr_toasts` | user bool | true | Toasts | KEYCONF.txt:1, banners.zs:456 | - |
| `rsqvr_invbar` | user bool | true | Invulnerability Bar | KEYCONF.txt:1, invbar.zs:36 | - |

## 4. What others rely on

**`RSQVR_Service`** (`rsqvr/service.zs:84-130`) is the series' voice. `word`, `word.hold`, `word.clear`, `worldword`, `toast`, `banner`, `banner.lives`, `beam`, `burst.ammo`, `scene.push`, `scene.pop`, `down.*`, `invbar.bottom`, `kr.battery`, `pop`, `loaded`. Asked by Controls, Distance Grab, Flash and Flare, Grapple, Graveyard, Grenade, Gun Bonsai VR, Gun Cards, Melee, Miniboss, Saber, Score, SlowMo, Tactical Rig and a weapon set. Every one of them has its own fallback when this mod is missing.

**`RSQVR_RSQDownJoin`** (`rsqvr/down.zs`): SlowMo's DOWN speaks through it.

**Names to keep:** the bit classes (`RSQ_KRHealthBit` and the others: saves, Distance Grab and SlowMo name them), the `rsqgb_kr_...` settings (named for Gun Bonsai, where bits began).

**What it asks of others:** Miniboss (Boss, thrall, tier, fight on), Monsters (tier), SlowMo (`scale`, `down`), Score (gold, bar place), ShieldSaw, Saber, Grapple, Whip and Melee (is this monster held: five questions for each bar every fourth tic), Gun Bonsai VR, Gun Cards. Champions and LegenDoom by class name.

## 5. What runs when

| When | What | Where | Mark |
|---|---|---|---|
| Every tic, each bar | Alone, behind you or far: every 2nd or 4th tic. Else size, color, parts, place | `rsqthp/bar.zs:165-241`, `rsqthp/bar.zs:300-420` | Good since 12-12; parts are the cost |
| Every 4th tic, each bar | Other mods asked if they hold this monster; its Boss, tier, champion marks | `rsqthp/bar.zs:387-418`, `rsqthp/handler.zs:702-728` | They could tell when it changes |
| Every tic | A sixteenth of all monsters looked at for lost health | `rsqthp/handler.zs:556-581` | Good |
| Every tic, each number | Its flight, place against your aim and face, each letter's place, color and turn | `rsqthp/damnums/events.zs:1220-1551` | Needed; at most 12 shown |
| Every 8th tic, each running total | Up to four lines traced for room | `rsqthp/damnums/events.zs:1554-1575` | Fine |
| Every tic, each bit | Nap or not, life, blink, reach | `rsqvr/killrewards.zs:818-840`, `rsqvr/killrewards.zs:890-938` | A real sleep |
| Every kill | Is it a Boss, a thrall, a champion; bits thrown one by one | `rsqvr/killrewards.zs:260-352` | Fewer bits |
| Every hit | Is it a helper body (by its names as text), where, which gun | `rsqthp/damnums/events.zs:142-196`, `rsqvr/helpers.zs:50-66` | Kept per class (your row 19) |
| Every birth | Is it a monster | `rsqthp/handler.zs:464-472`, `rsqvr/ldword.zs:132-137` | One listener |
| Every frame | Banners, toasts, invulnerability bar | `rsqvr/banners.zs:934-949` | Leaves early |

**What was measured** (earlier lanes)

- Bits 0.83 to 0.56 ms a tic in the big fight (`TestRig/proftool/README.md:187`): the largest single item of this mod.
- Damage numbers 0.31 ms (`TestRig/proftool/README.md:193`), listed as real work.
- Your list, rows 15 to 19: 16 has been partly met by the naps; the others are open.

## 6. Against the engine

**Does it right.** Numbers are visual effects from a kept pool. Bars out of sight do less. The bar's art center is looked up once. Bits have a kept pointer to their settings.

**Does by hand what the engine does.** Napping in script. An object with its own tic code is called each tic whatever it decides. Moved to a list below the thinking ones, it is not called at all (survey 10_TIME §2.7; the Optimization mod shows the way: `Gore/zscript/rsqgo/upkeep.zs:46-112`).

**Fights the engine.** Stencil and shaded styles, in three places: the bar's flash (`rsqthp/bar.zs:341`), a monster arriving on a beam (`rsqvr/beams.zs:292`), the beam's pieces (`rsqvr/beams.zs:370`, `rsqvr/beams.zs:399`). See `TextureLights/zscript/rstl/frames.zs:26-32`.

## 7. Faults found

1. **The bar's white flash may turn voxels gray on every hit.** It follows from the lighting's finding and this code. Not seen by me.
2. **The arrival beams may do so for as long as they last.** Bosses arrive that way.
3. **A line of the poll reads each monster's health only every 16 tics**, so a monster healed or hurt by a script shows its bar up to half a second late. That is by design, not a slip.

## 8. How to rebuild it

**The shape.** Four parts that share one list of monsters: bars, numbers, bits, voice (words, banners, music). The voice stays as it is.

| # | Step | Gain | Measured or expected | Look |
|---|---|---|---|---|
| 1 | **Bar flash and beams without stencil** (your call 1) | Voxels right | To be seen | Same for the bar. The beam needs colored pictures |
| 2 | **Fewer, richer bits** (your call 2) | Up to nine tenths of the bits of a big death | The 0.56 ms is measured; the share is expected | The shower; the sum is the same |
| 3 | **Resting bits on a list the engine does not walk**, woken by a wheel at their blink and when you come near | A call for each resting bit each tic | Expected | Same. Moving floors must carry them: copy Optimization's sweep |
| 4 | **Bar parts as visual effects from a pool** (your row 17 goes further) | Up to nine objects a hurt monster; no births and deaths of parts | Expected | Same. Visual effects can stand upright as bars do: check on slopes of view |
| 5 | **Marks told, not asked** | Up to nine questions for each bar every fourth tic | Expected | Same |
| 6 | **Helper bodies known per class** | Text cut and searched at each hit | Expected | Same |
| 7 | **Nearest 24 on** (your call 3) | In crowds | Expected | Far bars hidden |

**Risks**

- A bit is an inventory item. Fewer bits must give the same sum of health, armor, ammo, gold and steel to the point. Compare sums over a whole map.
- Bits that sleep on such a list are not found by some searches of other mods. Distance Grab and the magnet must still find them.

**Start-up weight**

| | |
|---|---|
| Script lines | 10,782 |
| Classes | 57 |
| Pictures | 1,345 small (1.05 MB): letters, bars, bits |
| Models, sounds | 1 (0.04 MB), 8 (2.88 MB, with music) |
| Settings | 118; 66 are the free kind |

**What a rebuild must not lose:** numbers never in your aim or your face; the size cap near you; a bar that does not swim; bits that wait while you are DOWN and fly to the plate; gold that stays longer; the total after a shotgun blast counted once.

## 9. Not known, and the one test

- Whether bar flash or beam turns voxels gray.
- How many bits lie about in a long fight.

**The one test:** a room with voxel barrels, one tough monster, a fast gun. Look at the barrels while you fire. If they flicker pale, set HP Bars off and fire again. That tells whether step 1 is the cure.

## 10. Parked for 3.0 on REMA (online play)

Not for now. Bits are real objects shared by all, which is right. Numbers, bars and words are made for the viewer at this machine but as things in the shared world; online they must be local.
