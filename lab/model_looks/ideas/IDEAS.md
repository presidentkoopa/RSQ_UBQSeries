# RSQ Model Looks: the Ideas Book

Ideas for making the RSQ series look more like an arcade game: recolours, reskins, glow, brightmaps, lights,
render styles, translations, material and post-process shaders, model swaps, shells, hit flashes, dissolves and tier
colours. There are ideas for every mod on the front page and for each weapon set, plus 14 concept mockups.

**Everything here is a proposal.** Nothing is built and nothing is committed. The mockups are drawn in Python/PIL from
the series' own art: the RSQ_BDXMTiers painted frames, the README armoury cards and screenshots, the marine sprite, and
GNRC Reloaded's own `.kvx` voxels (rendered by a small isometric KVX reader). Every picture says **CONCEPT MOCKUP** on
its bottom bar. None of them is engine output.

**How to read the tables**

- **Effort:** S is about a day of agent work, M is a few days, L is a week or more (mostly asset baking).
- **Quest cost** is the frame-rate cost on standalone Quest. Low: a skin swap, a translation, a few particles, a UI
  quad. Med: extra actors per monster, a dynamic light, or a per-eye full-screen pass. High: many lights, many extra
  actors, or shaders on everything.
- **Feature** is the engine tool the idea uses (see the next section).

---

## What stock QuestZDoom 17.3 (GZDoom 4.14.2) can do, and what needs REMA

The series already uses most of these tools. Counted in `origin/main` ZScript: `A_ChangeModel` 62 times, `SetShade` 38,
`A_AttachLight` 41, `VisualThinker` 87, `PPShader` 7, `STYLE_AddStencil` / `STYLE_Stencil` 7. BD22 VR Reloaded uses
`A_ChangeModel` 19 times and `SurfaceSkin` 5. So most of these ideas use tools the series already relies on.

| Tool | Stock 4.14 | Notes for the series |
|---|---|---|
| **Skin swap** (`A_ChangeModel`, `SurfaceSkin`) | Yes, per actor | This is how stock picks a look for one actor. Wheel cards already get their skins this way (`Wheel/MODELDEF.txt`: "Skins are set per actor at run time"). |
| **Material shader** (GLDEFS `material texture ... { shader ... }`, `timer`) | Yes, per **texture** | Every actor that uses the texture runs it. To give one actor a shader, make a copy of the texture and swap that actor to it. MonsterRecolour's frames are full-path textures that already get per-frame GLDEFS brightmap lines, so each tier can get its own material. Material shaders on QuestZDoom's GLES path on a standalone headset are **not proven in this series yet**: the only shader the series ships is a post-process one. Check that before relying on them. |
| **Post-process** (`HardwareShader PostProcess scene`, `PPShader.SetUniform1f`/`SetEnabled`) | Yes | RSQ SlowMo's `rsqsm_drain` is the working example. It runs once per eye. VR rule from SlowMo (10_TIME §4.5): **colour only. No vignette, no aberration, no warp**, because those break stereo fusion. |
| **Render styles** (Add, Stencil, AddStencil, Shaded, Translucent; `fillcolor`, `SetShade`) | Yes, per actor | Hit flashes, shells and afterimages. |
| **picnum** (an actor draws a texture instead of its sprite frame) | Yes | This is how RSQ Monsters' `RS_BDArt.zs` draws painted art **without new sprite names**. New baked frames (dissolves, shells) should use the same trick, because QuestZDoom 17.3's sprite-frame cap is 65,535 and the owner's order was 1,240 under it on 2026-11-13 (`RS_BDArt.zs`). Single-player only, because picnum is chosen from the console player's view. |
| **Translations** (TRNSLATE, `A_SetTranslation`, `Translation`) | Yes | Clean on sprites and **voxels**, which are paletted (GNRC/WoS pickups, the BD voxel pack). True-colour model skins are mapped through the palette and probably posterise. Test that before using it, and use a skin swap for models instead. |
| **Brightmaps** | Yes | Already used: saber blades, the Rig's cigarette, BD monsters' painted copies. |
| **Dynamic lights** (`A_AttachLight`, GLDEFS) | Yes | Expensive on Quest. Give one to Bosses and epic+ loot only. |
| **Particles / VisualThinkers** (`A_SpawnParticleEx`, `VisualThinker`) | Yes | RSQ Optimization's cheap path. Use them for trails, embers, glints and smoke. |
| **ANIMDEFS** animated textures | Yes | A legendary sweep on a card quad needs no shader: animate the sweep texture. |
| **Inverted-hull shell** for a **model** | Yes, with an extra model | GZDoom has a MODELDEF `DONTCULLBACKFACES` flag, so model back faces are culled by default (check on QuestZDoom). Copy the mesh, flip its winding, scale it up, give it a flat band-colour skin, and draw it from a companion actor or a second model slot. Brutal Doom monsters are **sprites**, so they get the sprite version instead: a stencil copy drawn a hair behind the monster. |
| **IQM animation** (`SetAnimation`) | Yes (4.12+) | The series' models are 386 md3, 35 obj and 1 iqm. Any IQM idea needs re-exports first. |
| **Per-actor shader uniforms** (one shader, a per-monster "t", colour or phase) | **No: REMA** | This is the line between "bake a copy per look" and "one shader, any actor". |
| **Bone posing from script** | **Treat as REMA** | Not something QuestZDoom 17.3 can be counted on for. |
| **New render passes** (a real screen-space outline pass, an x-ray through walls, a depth-aware glow, a per-object grade mask) | **No: REMA** | A stock post-process cannot tell a Boss from a wall. The workaround: keep highlights saturated, so fullbright things survive a grade. |
| **Per-viewer looks** (different picnum or shell per player in netplay) | **No: REMA** | Stock picks from the console player. Fine for the series' single-player focus. |

---

## The 10 best bets (ranked by wow per effort)

| # | Idea | Mockup | Effort | Quest cost | Why it ranks here |
|---|---|---|---|---|---|
| 1 | **Hit flash**: 1 tic of white stencil, 2 tics of squash, 2 tics of tier colour; cyan for crits, white plus a 3-tic freeze on the kill | [03](mockups/03_hit_flash.png) | S | Low | The most arcade feeling for the least code. One `WorldThingDamaged` handler works for every monster of every set, and Brutal Doom's states stay untouched. |
| 2 | **One rarity language** (the "rarity spine"): six bands, Common grey, Uncommon green, Rare blue, Epic purple, Legendary gold, Mythic prismatic, used by every mod | [01](mockups/01_rarity_spine.png) | M | Low | Right now green, gold and cyan each mean several things. One spine makes everything below read instantly. It is mostly colour tables and plumbing. |
| 3 | **Boss / CRITICAL / BOSS WINS / DEFEATED screen grades**: one colour-only post-process with presets | [06](mockups/06_boss_intro_grade.png) | S | Med | The shader pattern already ships (`rsqsm_drain`). Four presets turn Miniboss's beats into a show. |
| 4 | **Miniboss aura shell**: band-colour rim, pulsing Add glow, ground ring, embers, nameplate with gems | [02](mockups/02_miniboss_aura.png) | M | Med | You see the Boss before you see its health bar. One per fight, so the cost stays bounded. |
| 5 | **Legendary shimmer** on Wheel/kiosk cards (ANIMDEFS sweep, no shader) and on the gun (skin copy with a sweep material) | [05](mockups/05_legendary_shimmer.png), [14](mockups/14_wheel_rarity.png) | S (cards) / M (guns) | Low | Loot that feels like loot. The card half needs no shader at all. |
| 6 | **Kill-bit shapes and loot pedestals**: a shape per kind, plus band ring, shaft and glints on pickups | [12](mockups/12_loot_pickups.png) | S | Low | Sprites and flat rings only. Reads at a glance in VR. |
| 7 | **SlowMo afterimages and threat ring** | [11](mockups/11_slowmo_afterimages.png) | S | Med | Makes slow time visible in motion. The ring teaches which round to step out of. Cap it at the 8 nearest monsters. |
| 8 | **A shader per tier**: MonsterRecolour's bake writes a GLDEFS material (brightmap + shader) per colour | [08](mockups/08_tier_shaders.png) | M | Med | Twelve tiers each get a living look (acid, ice, rage, phasing) with no per-actor data, because each colour's frames are already separate textures. Check on GLES first. |
| 9 | **Saber swing ribbon and ShieldSaw heat rim** | [10](mockups/10_saber_shieldsaw.png) | M | Low-Med | Your own swing drawn in light. The heat rim says "keep grinding". |
| 10 | **Dissolve deaths** for Colourful Hell, EX bosses and thralls that beam out | [04](mockups/04_dissolve_deaths.png) | M-L | Low | Baked frames drawn through picnum cost no sprite frames and little runtime. Brutal Doom's own gore stays as it is. |

Close behind: Combo Fever grade ([07](mockups/07_combo_fever_grade.png), S, Med), grenade cook heat and type trails
([13](mockups/13_rig_and_grenade.png), M, Low), holster ghosts ([13](mockups/13_rig_and_grenade.png), M, Low-Med) and
visible weapon wear ([09](mockups/09_weapon_wear.png), M-L, Low).

---

## Cross-series ideas

### 1. The rarity spine (one colour language)
[mockups/01_rarity_spine.png](mockups/01_rarity_spine.png)

Today the series ranks things in five colour systems: the 13 monster tiers, LegenDoom's rarities (green, blue,
purple, orange; kiosk prices 150/250/500/900), Champions (red, dark red, green, dark green, blue, gold...), Score
(gold is money, crits are cyan) and Gun Cards' condition (green down to red). Green, gold and cyan each carry
several meanings.

**Proposal: six bands.** **Common** steel grey, **Uncommon** green, **Rare** blue, **Epic** purple,
**Legendary** gold/orange, **Mythic** prismatic white. LegenDoom's own four colours already fit, so the guns need
no change.

| Band | Monster tiers in it | Guns (LegenDoom) | Loot | Banner word |
|---|---|---|---|---|
| Common | Common | none | stimpack, clip | +N |
| Uncommon | Green, Blue | Common (150) | medikit, shells | NICE! |
| Rare | Purple, Cyan, Brown | Uncommon (250) | armour, cell pack | GREAT! |
| Epic | Yellow, FireBlu, Gray | Rare (500) | megaarmor, rocket box | AWESOME! |
| Legendary | Red, Abyss | Epic (900) | BFG, megasphere | LEGENDARY! |
| Mythic | Black, White bosses, EX | (Big Boss drops) | Boss kiosk | GODLIKE! |

**The rule that keeps it readable: one channel per system.**

- **Body colour** is the tier. It is painted already, so don't touch it.
- **Rim, shell and gems** are the band. The gems are RSQ Monsters' Tier Icons, recoloured.
- **Particles** carry the Champion power.
- **A flash** is an event: white for a hit, cyan for a crit, gold for money or a legendary, red for danger, green
  for healing.
- No two systems share a channel.

Ship the spine as a small shared colour table that each mod copies. Every pk3 has to stand alone, so it cannot be
one lump the others depend on.

### 2. One screen-grade shader for the whole series ("the grade bus")
[mockups/06_boss_intro_grade.png](mockups/06_boss_intro_grade.png),
[mockups/07_combo_fever_grade.png](mockups/07_combo_fever_grade.png)

One post-process with uniforms for colour, saturation, highlight key and strength. Presets:

| Preset | Look | Length |
|---|---|---|
| Boss Incoming | red, desaturated | 3 s |
| CRITICAL! | gold | 4 s |
| BOSS WINS | cold blue | |
| BOSS DEFEATED | white bloom | 20 tics |
| Combo Fever | scales with combo / 20 | |
| Be Quick or Be Dead | red pulse | |
| time smoke | sepia | |
| SlowMo drain | grey | |

Strict priority: Boss beats beat Fever, and Fever beats the drain. **Highlights keep their saturation**, so a
fullbright Boss, a legendary glow or a crit projectile still pops through the grade. That stands in for the per-object
mask, which needs REMA. RSQ Visual Rewards ("the series' stage") is the natural owner. SlowMo keeps its own drain when
Visual Rewards isn't loaded. Colour only (VR rule). Per eye, one texture read.

### 3. The Boss intro as a sequence

What Miniboss already has: arrival crosshairs, 3 s of slow motion and dark, and the Boss landing 1.25x size and
unhurtable for 1.5 s. Add to it:

1. The Boss Incoming grade.
2. An arrival beam in the Boss's band colour (Visual Rewards draws the beams).
3. A shock ring on landing.
4. The nameplate card with band gems.
5. The aura shell switches on as the 1.5 s of invulnerability ends, so the shell also tells you "you can hurt it now".

Glow In The Dark's walls beat in the band colour; they already beat red while the meter waits.

### 4. Legendary everything
Shimmer on the gun model, the card, the holster ghost, the Wheel card, the laser and the True Bullets dots of a
legendary gun, all in its band colour (mockups 05, 13, 14).

### 5. Event-flash vocabulary
Write down the five flash colours above. Then Melee's COUNTER!, Score's crits, Visual Rewards' HEADSHOT and SlowMo's
rounds all speak the same language.

### 6. Monster readability stack

| Layer | What it shows |
|---|---|
| Tier body | already done |
| Band gems over the head | Tier Icons |
| Shell | Bosses, Champions, Headlocked and Force-Gripped monsters |
| Hit flash | every hit |
| Threat ring | an incoming round in SlowMo |
| Dissolve | Colourful Hell and beamed-out deaths |

Cap shells by distance and count.

### 7. A "Looks" master switch in RSQ Optimization
Quest / Balanced / PCVR. Every idea in this book reads it: the cap on shells and afterimages, light counts, grades on
or off, particle density. Optimization is already the series' cost owner.

### 8. Loot pedestal kit
One ring texture, one shaft texture, one glint particle, in band colours. It is used by voxel pickups, the kiosk, the
gold life crate, the Score crate and Boss drops (mockup 12).

---

## Mod by mod

### RSQ Melee
| Idea | What you see, why it's fun | Feature | Effort | Quest |
|---|---|---|---|---|
| Impact star | A comic POW/BAM star sprite on the hit, sized by fist speed, plus the white stencil flash (mockup 03). Hit stop is already there; this makes it *pop*. | Add sprite + stencil flash | S | Low |
| Berserk gloves | Holding Berserk (x5 punches): the boxing gloves turn red-hot with brightmapped knuckles and a faint ember drip. | `A_ChangeModel` skin + brightmap + particles | S | Low |
| Headlock shell | The held monster wears a white shell that turns red on the third blow. Thrown, it leaves 3 afterimages (the SlowMo kit). | Stencil copy, afterimages | S | Low-Med |
| Ground Pound / Clear Out | A floor shock ring decal and dust; Clear Out pushes a translucent palm wave quad out from your hands. | Flat sprite, Add quad, particles | S | Low |
| Hadouken colour | A returned missile turns your colour (blue) with a trail, so you can tell it's yours. | `SetShade` / translation + particles | S | Low |

### RSQ Grapple
| Idea | What you see, why it's fun | Feature | Effort | Quest |
|---|---|---|---|---|
| Chain by target | The chain glows cyan to the world and gold to a monster, matching the aim dot that already does this. | Skin swap on the chain model | S | Low |
| Kick counter | Each extra kick before landing gives a bigger impact ring and a number in band colour (2, 3, 4...). The air spike leaves a crater decal and gives a short Fever pulse. | Flat sprites, grade bus | S | Low |
| Marks = rings | The double jump's five marked monsters get the same numbered rings as ShieldSaw (mockup 10), one look for "targeted". | Flat sprite + tint | S | Low |
| Speed streaks | While you fly to a hooked monster, short streaks rush past along your path in world space. Not screen space: VR rule. | Particles | M | Med |

### RSQ Distance Grab
| Idea | What you see, why it's fun | Feature | Effort | Quest |
|---|---|---|---|---|
| Band-coloured lock | The lock glow and beam take the target's band (a legendary gun locks gold) instead of always green. | `SetShade` on the glow, beam skin | S | Low |
| Catch bloom | A ring burst at the palm in band colour; a legendary catch adds glints. | Add sprite + particles | S | Low |
| Armed barrel | A barrel thrown past Barrel Blast speed (4 m/s) blinks red and trails sparks, so you know it will go off. | Translation flash + particles | S | Low |
| Corpse as object | A carried corpse turns desaturated (Shaded / grey translation), which reads as "a thing, not a monster". | Translation | S | Low |

### RSQ Grenade
| Idea | What you see, why it's fun | Feature | Effort | Quest |
|---|---|---|---|---|
| Cook heat | The grenade body heats with the fuse: a skin per quarter, or one brightmapped skin plus a pulsing Add shell, blinking faster near the end (mockup 13). | Skin swap / Add shell | M | Low |
| Type trails and rings | The thrown arc and blast ring take the type colour the mod already answers to the Rig and the Wheel (mockup 13). Freeze leaves frost decals, Charm floats pink hearts over charmed monsters, Infight puts red anger marks over brawling ones. | Particles, flat sprites | S-M | Low |
| SKEET! | A grenade shot out of the air: a white pop flash, a larger ring and the word SKEET! from Visual Rewards. | Add sprite, VR words | S | Low |
| Barrel fuse colour | The barrel's lit blink goes yellow, then orange, then red as it nears going off. | Translation steps | S | Low |

### RSQ Tactical Rig
| Idea | What you see, why it's fun | Feature | Effort | Quest |
|---|---|---|---|---|
| Holster ghosts | Each assigned holster shows a faint Add ghost of its gun that brightens as a hand comes near; DRAW: name (mockup 13). | Companion model actors, alpha by distance (the Rig measures it already) | M | Low-Med |
| Ghost in band colour | A legendary in a holster has a gold ghost: you know where your best gun is. | Skin swap / `SetShade` | S | Low |
| Torso shows armour | The torso skin follows your armour: none, green, blue, mega. Look down and you know. | `SurfaceSkin` | S | Low |
| Time smoke | The cigarette's ember brightmap exists; add a smoke curl and, when lit, the warm sepia preset on the grade bus. | Particles, grade bus | S | Low |

### RSQ Wheel
| Idea | What you see, why it's fun | Feature | Effort | Quest |
|---|---|---|---|---|
| Band frames | Each card is framed in its gun's band, with an Add glow quad behind it (mockup 14). Cards are already quads with per-actor skins. | `A_ChangeModel` frame skin | S | Low |
| Legendary sweep | A light sweep across legendary cards only. | ANIMDEFS texture on a legendary-only skin | S | Low |
| Spinning models | The card's turning voxel gun spins faster and glows for legendaries. | Existing turn speed + Add glow | S | Low |
| Fly-out | Cards fly out of the hand with short trails when the Wheel opens, and suck back in when it closes. | Scale/alpha tween, particles | S | Low |

### RSQ SlowMo
| Idea | What you see, why it's fun | Feature | Effort | Quest |
|---|---|---|---|---|
| Afterimages | Monsters leave fading cyan copies every 3 tics while time is slowed (mockup 11). Cap: the 8 nearest. | Add/stencil copies (picnum for painted art) | S | Med |
| Threat ring | A round that would hit you within 1 s gets a red ring: step out of that one. | Flat sprite | S | Low |
| Keyed drain | The drain keeps saturation in highlights, so fullbright rounds and legendary glows stay coloured while the room goes grey. | Edit to `rsqsm_drain.fp` | S | Low |
| Crisis Dive / DOWN | A cool blue tint on the Dive; in Be Quick or Be Dead, the marked target wears a red pulsing shell while the world drains harder. | Grade bus, stencil shell | S | Low-Med |

### RSQ Visual Rewards
| Idea | What you see, why it's fun | Feature | Effort | Quest |
|---|---|---|---|---|
| Kill-bit shapes | A shape per kind: cross for health, shield for armour, pill for ammo, coin for gold, bolt for steel, cell for battery. Each gets a trail in its colour (mockup 12). | Sprite frames (picnum-safe), particles | S | Low |
| HP bars in band colour | Bars framed in the monster's band; Boss and Champion bars plated and segmented, gold for legendary. | UI drawing | S | Low |
| Damage numbers on the spine | Cyan CRIT with a star, gold HEADSHOT with a crown, red OVERKILL with a shake, sized by damage. | UI | S | Low |
| Own the grade bus | Banners trigger grade beats: BOSS INCOMING red, LEVEL UP gold for 10 tics, REVIVE white-gold. | PostProcess shader | M | Med |
| Band-coloured beams | Miniboss arrival beams in the Boss's band, with a shock ring on landing. | Skin / translation, flat sprite | S | Low |

### RSQ Gun Cards
| Idea | What you see, why it's fun | Feature | Effort | Quest |
|---|---|---|---|---|
| Visible wear | Weapon Condition on the gun: new, worn (scratches), rusted, critical (glowing cracks, smoke, BACKFIRE!) (mockup 09). | Skin per band via `A_ChangeModel`/`SurfaceSkin`; brightmap on the crit skin | M-L | Low |
| Shared decal surface | A cheaper version: one scratch/rust/crack decal sheet on a second model surface, shared by every gun, instead of 46 skins x 4. | Extra MODELDEF surface | M | Low |
| Card states | The card frame takes the gun's band; it pulses red at low ammo and flashes when a magazine runs dry. | Card quad skin swap | S | Low |
| Hologram watch | A scanline/flicker material on the watch-card texture, which only the card uses, so a per-texture shader is fine. | Material shader (or ANIMDEFS) | S | Low-Med |

### RSQ Gun Bonsai VR
| Idea | What you see, why it's fun | Feature | Effort | Quest |
|---|---|---|---|---|
| Level-up flash on the gun | The gun model flashes bright for 10 tics with a ring of light round the hand. The LEVEL UP banner exists. | Bright skin swap on the weapon model, Add ring | S | Low |
| XP stripe | An emissive stripe on the gun fills with XP, in 5 steps. | `SurfaceSkin` steps | M | Low |
| Level = band | A weapon-set gun with no LegenDoom moves up the spine with its Gun Bonsai level (frame, ghost, laser colour). Drawing only: the upgrades stay ToxicFrog's. | Reads the level, colour table | S | Low |

### RSQ Saber
| Idea | What you see, why it's fun | Feature | Effort | Quest |
|---|---|---|---|---|
| Swing ribbon | Fast cuts leave a fading ribbon of light; slow pushes don't (mockup 10). | Quads or Add particles along the tip path | M | Low-Med |
| Blade follows the game | Blade colour by state: idle, combo, SlowMo, Boss fight, legendary, Force (mockup 10). The blade textures already come in colours (`blade_inner_B`/`_G`). | Skin swap | S | Low |
| Clash star and burn marks | A white star where blades or bolts meet, and short-lived glowing scorch decals where the blade crosses a wall. | Add sprite, decals | S | Low |
| Force looks | Push sends a blue wave quad; Grip gives the lifted monster a purple shell and rising specks. | Add quad, stencil shell, particles | S | Low-Med |

### RSQ ShieldSaw
| Idea | What you see, why it's fun | Feature | Effort | Quest |
|---|---|---|---|---|
| Heat rim | The rim goes cold, then revved, then orange, then white-hot as a grind goes on (mockup 10). | Skin steps or brightmap + Add rim actor | S-M | Low |
| Ringed in band colour, numbered | The rings that already exist take each target's band and its throw order 1-5 (mockup 10). | Flat sprite tint + digit sprite | S | Low |
| Disc trail | The thrown disc trails sparks and a short Add ribbon, and glints when it comes home. | Particles | S | Low |
| Block flash | The shield face flashes the colour of the shot it ate (fireball orange, plasma blue). | Bright skin for 3 tics | S | Low |

### RSQ Whip
| Idea | What you see, why it's fun | Feature | Effort | Quest |
|---|---|---|---|---|
| Crack flash | The thong tip leaves a short ribbon on a fast crack. Ground Crack adds a white spark burst and a running shock-ring decal. | Particles, flat sprite | S | Low |
| Show the arc | Wide Swing draws its 120-degree hit zone as a gold arc for 4 tics. It looks good and teaches the move. | Add quad | S | Low |
| Vampire Killer | An optional flame-whip skin (the Castlevania plan the owner mentioned), purely a look. | Skin swap + brightmap + particles | S | Low |

### RSQ Flash and Flare
| Idea | What you see, why it's fun | Feature | Effort | Quest |
|---|---|---|---|---|
| Sputtering flare | Sparks, smoke and a flicker that dies over the flare's last 10 s. | Particles, GLDEFS flicker light | S | Med |
| Fake light cone | A soft Add cone quad out of the flashlight, fading with distance: cheap "volumetric" light. | Add model quad | S | Low-Med |
| Battery on the torch | An emissive bar on the flashlight body that steps down per 25%. | `SurfaceSkin` steps | S | Low |

### RSQ Glow In The Dark
| Idea | What you see, why it's fun | Feature | Effort | Quest |
|---|---|---|---|---|
| On the grade bus | Wall glow follows the same beats: warmer in Fever, cooler in SlowMo, band colour when a Boss lands. | Existing glow + bus reads | S | Low |
| Boss rooms glow | A room holding a Black or White boss breathes in that boss's colour. | Existing sector glow | S | Low-Med |
| Named stage palettes | Randomize Look presets with arcade names: Synthwave, Toxic, Blood Moon. | Colour tables | S | Low |

### RSQ Miniboss (RSQ Boss)
| Idea | What you see, why it's fun | Feature | Effort | Quest |
|---|---|---|---|---|
| Aura shell | Band-colour rim, pulsing glow, ground ring, embers, nameplate (mockup 02). | Stencil copy actor, Add glow, flat ring, particles, 1 light | M | Med |
| Weak points that glow | The WEAK! points pulse gold on the body; breaking both fires the CRITICAL! gold grade (mockup 06). | Add sprites, grade bus | S | Low-Med |
| Thrall tethers | While thralls live the Boss takes 20% of each blow, so draw a thin line of particles from each thrall to the Boss. Each tether snaps when its thrall dies, and you see why the Boss got softer. | Particles between two actors | S-M | Low-Med |
| Kiosk pedestal | Each offer turns on a pedestal with a light shaft in its rarity colour; legendaries shimmer (mockups 05, 12). | Flat sprites, skin swap | S | Low |
| Champions on the spine | Champions get a rim in their champion colour plus particles of their power (LegenDoom Lite's flickerlights exist). | Stencil copy, particles | S | Low-Med |

### RSQ Monsters (with MonsterRecolour / RSQ_BDXMTiers)
| Idea | What you see, why it's fun | Feature | Effort | Quest |
|---|---|---|---|---|
| A shader per tier | Green acid drips, Blue zap arcs, Purple echo, Cyan frost glints, Brown heal pulse, Yellow flame mask, FireBlu split rim, Gray stone grain, Red veins pulse, Abyss scanline phase, Black smoke, White halo (mockup 08). The bake writes a material block (brightmap + shader) per frame instead of the brightmap line it writes now. | GLDEFS material per texture | M | Med |
| Bigger tier flash | The flash before a tier change (full bright for 5-25 tics) gains a rising ring and a stencil pulse in the new colour. | Flat ring, stencil | S | Low |
| Band gems | Tier Icons become band gems: 1 to 5 pips in band colour (mockup 01). | Sprite tint | S | Low |
| Dissolves | Colourful Hell deaths, EX bosses and thralls leaving on a lost fight dissolve: ember (tier edge), void (Abyss), ascend (White) (mockup 04). | Baked frames drawn via picnum, or a timer material on them | M-L | Low |

### RSQ Graveyard
| Idea | What you see, why it's fun | Feature | Effort | Quest |
|---|---|---|---|---|
| Killer-coloured candle | The candle burns in the tier colour of what killed you. The gold stone (a spent Score life) gets a slow glint sweep. | Light colour, ANIMDEFS sweep | S | Low |
| Undead rising | Legion of Bones risers fade in: a reverse dissolve with green soul wisps. | Baked frames / picnum, particles | M | Low |

### RSQ Score
| Idea | What you see, why it's fun | Feature | Effort | Quest |
|---|---|---|---|---|
| Score number levels up | The HUD score's ramp changes at thresholds: gold, then platinum, then prismatic. | UI font colours | S | Low |
| Life catch moment | When a Score life catches a killing hit: a gold frame burst, the REVIVE grade, and a gold shock ring round you (the blast already exists). | Grade bus, flat ring | S | Low-Med |
| Families in the world | Each bonus family sprays its own colour of sparks at the kill spot, so you see what you earned there, not only on the HUD. | Particles | S | Low |
| Crit flash | Crits already fly cyan; the hit monster flashes cyan too (mockup 03). | Stencil flash | S | Low |

### RSQ Laser Sight
| Idea | What you see, why it's fun | Feature | Effort | Quest |
|---|---|---|---|---|
| Band-coloured beam | The beam and dot take the held gun's band; legendary is gold (mockup 14). The beam is drawn by the mod, so the colour is a parameter. | Existing colour options | S | Low |
| Tier-aware dot | The dot on a monster takes the target's tier colour: you read its tier before you shoot. | Existing target colour path | S | Low |
| Sputter when low | Under 20% of the magazine the beam flickers. | Alpha steps | S | Low |

### RSQ Controls (How To Play)
| Idea | What you see, why it's fun | Feature | Effort | Quest |
|---|---|---|---|---|
| Hologram ghost hands | The ghost-hand demo's hands get a rim-glow and scanline material. Only the ghost uses that skin, so a per-texture shader is fine. | Material shader on the ghost skin | S-M | Low |
| Body zones light up | With How To Play open, the gesture zones (holster rings, wrists, mouth, belt) glow softly on your body. | Add sprites | S | Low |

### RSQ Optimization
| Idea | What you see, why it's fun | Feature | Effort | Quest |
|---|---|---|---|---|
| Looks master switch | Quest / Balanced / PCVR caps for shells, afterimages, lights, grades and particles, read by every mod. | CVar + service | M | Saves cost |
| Tier-coloured gore | The replayed gore takes the victim's tier: Abyss violet ichor, Gray stone dust, White gold sparks. Monsters already keep their colour in fatalities. | Translation on the replayed effect | S-M | Low |
| Distance LOD for looks | Shells and afterimages only within N metres; beyond that, gems only. | Distance check | S | Saves cost |

---

## Weapon sets

### BD22 VR Reloaded (the main set)
| Idea | What you see, why it's fun | Feature | Effort | Quest |
|---|---|---|---|---|
| Legendary shimmer | Each of the 22 legendary-capable guns gets a `_legend` skin copy whose material sweeps light; the pack swaps to it with `A_ChangeModel`, which it already uses (mockup 05). | Skin copy + material | M | Low-Med |
| Drop pedestal | LegenDoom's rarity glow on the dropped gun gains the loot kit's ring and shaft (mockup 12). | Flat sprites | S | Low |
| Legendary rounds | True Bullets dots in the gun's band colour; a legendary fires gold. | Particle colour | S | Low |
| The Silvergun | The series' namesake gets its own chrome look with a prismatic sweep. | Skin + material | S | Low |
| Gauntlet tier | Beside the 18 skin tones, a gauntlet skin that follows your armour or legendary count. | `SurfaceSkin` | S | Low |

### GNRC Reloaded 0.9.3
| Idea | What you see, why it's fun | Feature | Effort | Quest |
|---|---|---|---|---|
| Voxel loot on the spine | The voxel pickups get the band ring, shaft and glints. Voxels are paletted, so a band translation recolours them cleanly (mockup 12, rendered from GNRC's own `.kvx`). | Translation, flat sprites | S | Low |
| Rail charge | The Plasma Rifle's charged rail heats the coils in skin steps and grows a muzzle light; the BFG's 23-tic charge ramps a green emissive. | Skin steps, light | S | Low-Med |
| Level = band | With no LegenDoom in the set, Gun Bonsai level moves a gun up the spine (frame, laser, ghost colour). | Colour table | S | Low |
| Tritium sights | The set already ships `brightmaps/`; add glowing sight dots and mag-window glow to the guns. | Brightmaps | S | Low |

### WoS Reloaded 1.0.1
| Idea | What you see, why it's fun | Feature | Effort | Quest |
|---|---|---|---|---|
| Charge you can feel | The Nova Ball and Hyper Nova already grow a muzzle glow; add a whole-gun emissive pulse, and a gold blip on the grade bus at full charge. | Skin steps, grade bus | S | Low-Med |
| Saturn V locks | Its three lock-on targets get numbered rings in band colour, the same look as ShieldSaw's. | Flat sprites | S | Low |
| Coach Gun blow-apart | The point-blank kill gets the ember dissolve burst (mockup 04, top row). | Particles / baked burst | S | Low |
| Rotary heat | The barrels glow after long bursts, with steam when they cool. | Skin steps, particles | S | Low |

(Brutal Wolf VR is a test build. The same kit applies and it isn't covered separately here.)

---

## Mockups

All 960x540 PNG, in [mockups/](mockups/). Each is labelled CONCEPT MOCKUP.

| # | File | Shows |
|---|---|---|
| 01 | [01_rarity_spine.png](mockups/01_rarity_spine.png) | Today's five colour systems vs one six-band spine: monsters (tier body, band rim and gems), a gun card, a kill bit and a banner word per band. |
| 02 | [02_miniboss_aura.png](mockups/02_miniboss_aura.png) | A Red Baron (RSQ_BDXMTiers art) as a Boss today vs with shell, aura, ground ring, embers and nameplate, plus 4 pulse frames. |
| 03 | [03_hit_flash.png](mockups/03_hit_flash.png) | A Blue imp hit, tic by tic: today vs white stencil, squash, tier flash, crit (cyan) and kill (white + freeze). |
| 04 | [04_dissolve_deaths.png](mockups/04_dissolve_deaths.png) | Three dissolve styles over six steps: ember (Red Cacodemon), void (Abyss imp), ascend (White Baron). |
| 05 | [05_legendary_shimmer.png](mockups/05_legendary_shimmer.png) | Kiosk offers in four LegenDoom rarities, an epic Titan with gold sweep and sparkles, and the 5-frame sweep loop. The rifle and Titan are cut from the GNRC/WoS armoury cards as stand-ins: in the game, the kiosk sells BD22 guns. |
| 06 | [06_boss_intro_grade.png](mockups/06_boss_intro_grade.png) | The series' Laser Sight screenshot with a Black Cyberdemon: normal vs Boss Incoming, plus CRITICAL!, BOSS WINS and DEFEATED grades. |
| 07 | [07_combo_fever_grade.png](mockups/07_combo_fever_grade.png) | The Saber screenshot at combo x1, x5, x10 and x20 (Fever). |
| 08 | [08_tier_shaders.png](mockups/08_tier_shaders.png) | Twelve tier imps, each with its material-shader concept. |
| 09 | [09_weapon_wear.png](mockups/09_weapon_wear.png) | One rifle at condition 100 / 62 / 31 / 7 with skins and the watch card's CND line (damage multipliers from Gun Cards' README). |
| 10 | [10_saber_shieldsaw.png](mockups/10_saber_shieldsaw.png) | Saber swing ribbon and clash on the series' screenshot, blade colours by state, ShieldSaw heat steps, numbered band-coloured rings. |
| 11 | [11_slowmo_afterimages.png](mockups/11_slowmo_afterimages.png) | The BD22 reload screenshot under SlowMo's drain: today vs afterimages, missile streak, tracer dots and the DODGE threat ring. |
| 12 | [12_loot_pickups.png](mockups/12_loot_pickups.png) | GNRC's voxel pickups (rendered from its `.kvx`) as they are vs with band ring, shaft and glints; kill-bit shapes and trails. |
| 13 | [13_rig_and_grenade.png](mockups/13_rig_and_grenade.png) | Tactical Rig holster ghosts on the marine (one hot, DRAW: Riot Shotgun) and grenade cook heat plus type-coloured trails and rings. |
| 14 | [14_wheel_rarity.png](mockups/14_wheel_rarity.png) | The series' Wheel screenshot with cards framed by band, a legendary card sweep, and a band-coloured laser. |

The scripts that drew them are in `/tmp/modellooks/ideas/_tools/` (`lib.py`, `m01.py`..`m14.py`, `kvx.py`, and a copy
of the series' `arcade.py` for the headings). They read only `/tmp/wt_ubq`, the BD22 renders and the
RSQ_BDXMTiers frames pulled with `git show` into `_src/`.

---

## Honesty notes and open questions

- **GLES and material shaders.** On standalone Quest, the series has only shipped a post-process shader. Before the
  tier materials (bet 8) or the gun sweep (bet 5, gun half), put one material on one texture and look at it in the
  headset.
- **Translations on model skins.** On paletted sprites and voxels they are fine. On true-colour model skins expect
  posterising. Use skin copies there.
- **Shell sorting for sprites.** A stencil copy has to sit a hair behind the monster from the viewer, or it tints the
  monster instead of outlining it. The offset is viewer-relative. It is visual-only, but it's still a console-player
  read, so keep it out of play logic.
- **Sprite-frame cap.** Every new baked frame (dissolves, risers) goes through picnum by full path, the way RS_BDArt
  does it, never under a new sprite name.
- **Actor budget.** Shells, afterimages and holster ghosts are extra actors. Cap them, and give RSQ Optimization the
  dial.
- **Per-actor shader data, script bone posing and new render passes** (true outline pass, x-ray, object-masked
  grades) are REMA work, not stock.
- **Mockup stand-ins.** GNRC/WoS guns stand in for BD22 guns on the kiosk. The ShieldSaw disc and the grenade are
  drawn, not taken from their models.
