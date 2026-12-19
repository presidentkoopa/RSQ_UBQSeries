# CONTENT_FINDINGS: CPU and draw-count costs that grow with combat (2026-12-19)

The scope is the CPU side and draw counts. Lighting shaders and per-pixel GPU work belong to the other lanes.
- Read only. Nothing was changed, built or run.
- Sources read:
  - RSQ_UBQSeries, branch field-experimental (ba60792188).
  - The QZD 17.3 engine source in /home/claude/src/qzd.
  - Copies of brutal22test6, XMVE 1.3.1-BD22, BD22 VR-Reloaded 3.0.6.1 (the owner runs 3.0.6.6) and the BD22 voxel pack. These were copied from E:\DOOMWork and unpacked into /home/claude/opt/*_unpacked.
- Not readable from here: LegenDoom 3.0, Brutal_Difficulties, Enemies_LegionOfBones, SpawnAdjuster, BloomBoost, Subtlelights, LiveReverb, MTOLiquids, OpenWindows and RegenShield. They sit in the rotation folder on D:, which is not shared.
- The owner's own log of this morning (`E:\DOOMWork\qzdoom-17-3-Windows-64bit\questzdoom.log`, copied into this container) gives the real load order:
  - IWAD `doom.wad`;
  - BD22 VR-Reloaded **3.0.6.6**;
  - no BD voxel pack;
  - `2.5-Enemies_SpawnAdjuster_SliderBar10.5.zip` (likely a spawn multiplier: this is what makes Maps of Chaos crowded);
  - RSQ_Ballistics at the end.
- MapsOfChaos_OVERKILL.wad was read (directory only). Its 59 maps are classic-sized: 21-518 sectors, 179-2,699 lines, 96-835 things. So the actor count in a fight comes from the monsters and what they leave behind, not from map size.

Words used below:
- "Spike" means one slow tic every so often. In VR a spike shows as a hitch or judder even when the average frame rate is fine.
- "Picture change" means whether a player could see any difference.
- "Estimate" means read from code and not measured. Every estimate names the setting or debug line that would measure it.

---

## Ranked list

### 1. Texture Lights' "Lamps That Are Things" scan: a spike every 2 seconds that grows as the fight leaves bodies (HIGH, cheap)
- **Cost:**
  - `ThingLamps()` runs every 70 tics (`TextureLights/zscript/rstl/show.zs:189`). It walks every thinking actor (`things.zs:52`).
  - It considers every actor that is not a monster, missile, player or Inventory: separate corpse pieces, flying gibs not yet parked, map decorations, and the series' own helper actors.
  - For each of those it first runs `tlAct.Find(a)`, a linear search over every lamp found so far (`things.zs:58`).
  - Then it calls `ThingLight(name)` for the class, then for each parent class up to 6 levels, and for each one's replacee (`things.zs:60-66`).
  - Each `ThingLight` builds a lower-case copy of the name and runs up to about 22 `IndexOf` tests (`things.zs:19-37`).
  - None of these answers is kept, although they depend on the class alone. So the same few hundred classes are worked out again, hundreds to thousands of times, every 2 seconds.
- **Where it ships:** this Texture Lights code is inside `RSQ_GlowInTheDark_FIELD_EXPERIMENTAL.pk3` (`zscript/rstl/`). It is byte-identical to `TextureLights/zscript/rstl/` on the branch.
- The walk also visits every owned inventory item (kits, Score's items, BD's tokens unless Optimization parked them): a cheap reject each, but one `Next()` and cast each.
- **Scales with combat:** yes. Every kill adds corpse pieces, and BD's corpses are separate non-monster actors: `CurbstompedMarine` and its children, `actors/Gore/Dead.dec:168`, about 140 corpse classes. On a Maps of Chaos map the count only grows. Optimization's parked actors (statnum 26) are not visited, because the all-statnum iterator starts at statnum 32 (`dthinker.cpp:938-941`, `statnums.h:51`). That spares floor blood, meat and bullet holes, but not corpses, decorations or flying gore.
- **Estimate:** 500-2,000 candidate actors late in a crowded MoC map (decorations, BD corpse pieces, flying gore, mod helpers) × 4 to 12 `ThingLight` calls × about 1-2 µs each gives roughly 2-30 ms in one tic, every 2 s. Only a measurement will settle the number.
- **How to measure:** `rstl_debug 1` prints "%.3f ms a tic (worst %.2f)" every 350 tics (`show.zs:203`). That worst figure includes this tic. Compare it early and late in a MoC map. `rstl_skip 32` drops this block, together with PackLightsOff, YieldCheck and SheetTick (`show.zs:187-193`).
- **Fix (picture unchanged):**
  - Keep each class's answer in a `Map<Name, int>`. Most classes answer "no light", so they would then cost one map lookup.
  - Mark found lamps with a set (a Map keyed on the actor) instead of `tlAct.Find`.
  - Optionally spread the walk over 4-8 tics.
  - Every lamp would be found exactly as today: same classes, same 2-second rhythm.
- **Picture change:** none. **Effort:** small (about 30 lines in `things.zs`). Prove it with a comparator: old answer beside new answer for each actor over a fight.

### 2. Painted Colour Art (RSQ Monsters + the 12 BDXMTiers packs): a per-tic driver that grows with every kill, and first-sight texture loads in every map (HIGH, measure first)
**What is "cloned":** no actor classes. Each `RSQ_BDXMTiers_<Colour>.pk3` contains:
- 12,542 re-painted copies of BD22 + XMVE sprite frames as plain PNGs under `rsrecolour/<colour>/`;
- `sprites.txt`;
- one tier-look shader;
- a GLDEFS with 1,963 brightmap lines and 5,950 `material` lines.

The monsters stay BD's and XMVE's own classes. RSQ Monsters gives each one an `RS_BDKit` inventory item and points its `picnum` at the painted copy every tic (`Monsters/zscript/monsters/RS_BDArt.zs:14-19, 342-467`).

**Costs:**
- **a) The art driver (`RS_BDArt.Tick`, statnum 120) runs every tic over every tracked actor. This is the steady cost, and it grows with every kill.**
  - Tracked actors (`RS_BDHue.Put`, `RS_BDArt.zs:71-83`, `RS_BDTier.zs:1215`):
    - every kit monster from its spawn, Common included;
    - every coloured corpse, crawler, limb and gib.
  - A kit monster keeps its `RS_BDKit` after death: `WorldThingDied` never takes it off (`RS_BDTier.zs:1276-1316`). So every body killed this map stays on the list for the rest of the map.
  - For each one, every tic, it does all of this (`RS_BDArt.zs:375-457`), even when nothing changed:
    - a kit or hue cast and `Tier()`;
    - a translation compare and a fatality cast;
    - one or two `SpriteMask` map lookups;
    - `VectorAngle` and `deltaangle`.
  - When the player walks, the angle to most bodies moves more than 0.5°, so the rotation is worked out again too.
  - Separately, each corpse's kit is still an Inventory item, so it costs `Inventory.Tick` plus `DoEffect` every tic (`p_mobj.cpp:4005-4015`; `RS_BDTier.zs:282` returns early on a dead owner).
  - Other costs:
    - `Watch` uses a linear `who.Find`.
    - `Forget` deletes from 12 parallel arrays, so each removal shifts every array.
  - It was never in the rig profiles: `TestRig/proftool/README.md:13` says "The coloured RSQ_BDXMTiers pk3s are not our concern", and the profiled fights ran without them (`README.md:108`, `:132`).
  - **Estimate:** about 1-2 µs per tracked actor per tic. Late in a crowded MoC map with 300-1,500 bodies and coloured pieces that is about 0.5-3 ms a tic, on a 13.9 ms (72 Hz) budget, and it keeps growing until the map ends.
  - This holds while the Monster Tier is above Common. At Common no body has a colour, so each takes the early `continue` (`RS_BDArt.zs:387-393`): a few compares, still walked every tic.
  - This is the one place where "the monsters" really cost more the longer you play. The cause is not the clone packs; it is that every body stays watched.
- **b) First-sight loads, mid-fight, every map (scales with combat).**
  - A painted frame becomes a GL texture only the first time it is drawn.
  - Every map start, the engine's precache frees every image texture it was not told the map needs (`rendering/hwrenderer/hw_precache.cpp:262-267`, `CleanUnused`). The painted frames are Override-type textures made from full paths (`common/textures/texturemanager.cpp:250-262`), so they qualify. They are never on the precache list, because it only lists the sprite frames of the classes' own states (`hw_precache.cpp:141-200`).
  - So in every map, the first fight against a tier colour decodes the PNG, its brightmap PNG and the tier-look material, and uploads them, inside the frame. That happens for every frame × rotation seen for the first time.
  - The frames are small (average 66×66 px, 4,321 px; the largest 40,000 px; 207 MB as RGBA8 for a whole colour).
  - **Estimate:** 0.05-0.15 ms per new frame. Dozens of new frames in one frame when a tier-coloured group first animates gives frames 1-5 ms late on the render thread, in the first seconds of each new fight type, on every map.
- **c) Load time and memory, not frame rate.**
  - Each pack's GLDEFS names 7,913 textures by full path. GLDEFS parsing creates each one at startup (`r_data/gldefs.cpp:1196, 1301`), which reads its PNG header out of the zip.
  - Across 12 packs that is about 95,000 texture objects and about 150,000 lumps (12 × 12,546) added to the directory.
  - This lengthens startup, and every map's precache walk loops over all of them (`hw_precache.cpp:104, 147, 222`). It is not a per-frame cost.

**How to measure:**
- `rsq_mon_art_debug 1` prints, once a second, the tracked, drawn and looked-up counts, the driver's ms per tic (average and worst) and the number of art textures in use (`RS_BDArt.zs:459-466`).
- For an A/B on the same fight: `rsq_mon_art 0` (tint only, picture changes) against `1`.
- Watch for 1-3 frame hitches in the first 5 s after a tier-coloured group wakes, then the same group on the next map.

**Fix candidates:**
- **(i) Driver, identical:**
  - (1) Work out once per tracked actor whether its current frame has rotations at all (the driver already reads rotations 0 and 1 into `rot16`). Most death frames have one rotation. For a body on a single-rotation frame, skip the angle maths: check only sprite, frame, colour, translation and picnum, which are integer compares. Picture: none, because the art cannot depend on the angle.
  - (2) Keep `col` per entry, refreshed only when the kit's rung or the hue changes, instead of the casts and `Tier()` every tic.
  - (3) Use a Map for `Watch`, and swap-remove in `Forget`.
  - (4) On death, park the corpse's `RS_BDKit` the way Optimization's Park Tokens parks BD's counters, and wake it on `WorldThingRevived`.
  - Expected: the per-body cost down by about 3-5×. Effort: small to medium. Prove it with a comparator (old decision beside new, every actor, every tic, through a fight with fatalities, tier changes and arch-vile raises).
- **(ii) Hitch:** warm the painted frames at map start. RS_BDArt would ask for the frames of the families and colours on the map, and something would draw each once during the first second (a hidden sprite draw, so the engine makes the sprite-flavoured GL texture). This needs a rig proof that the right GL texture is created. A 2D draw makes a different one, without `CTF_Expand`. Picture: none if hidden. Effort: medium.
- **(iii) Lighter structure:** a translation in place of painted art changes the picture (the art is hand-painted), so it is not "identical". The packs are already the cheap structure: no class copies, no new sprite names, and art made into textures only when asked for. **Recommendation: keep them.** Fix the driver and the hitch instead.

**Picture change:** none for (i) and (ii). **Effort:** (i) small, (ii) medium.

### 3. LegenDoom 3.0 is still first in the load order (MEDIUM-HIGH in boss and legendary fights; owner's call)
- **Cost:** about 240-260 spawns a second measured in a Miniboss fight, from one new `LDLegendaryMonsterVisualEffectMaker` item every tic per legendary, plus an afterimage (`TestRig/proftool/DECISIONS_2026-11-27.md` #71).
- RSQ Miniboss ships LegenDoom Lite with the maker churn fixed. #71's recommendation (take 3.0 out) is still open.
- Every spawn also runs the whole series' spawn chain: about 30 µs a spawn measured (`proftool/README.md:113, 147`). So 250 spawns a second is about 7.5 ms of script a second, on top of the actors themselves.
- **Scales with combat:** yes, with legendaries alive.
- **Fix:** load order only. **Picture change:** yes, possibly (Lite against 3.0 features). **Effort:** none. Ask the owner.

### 4. Open performance items from 2026-11-27 that hit boss and Miniboss fights (MEDIUM; most change a look)
RSQ Miniboss's "Boss From: ColorfulHell" is the default (`Monsters/README.md`), so Boss fights spawn RSQ Monsters' Colourful Hell classes even with Monster Set BD22 XMVE. Still open in `DECISIONS_2026-11-27.md`:
- **#38** Black vile eyes: about 70 spawns a second per vile.
- **#39** The worst projectile trails.
- **#40** Death bursts: CGBigEx 255 actors, Zap7 352.
- **#41** Tentacle dirt.
- **#43** Walking abyss splashes: 17-28 a second each.
- **#57** Boss trail beads: 100-200 warps a tic.
- **#60** Romero EX beam: up to 5,500 token gives and 5,500 explodes per attack.
- **#61-#64** Forever-thinkers and full-level proximity scans.

Some have identical-look versions:
- #38: particles drawn from the same frames.
- #57: pooled VisualThinkers, the way Gore's fx.zs does it.
- #60: count the tokens in place.
- #64: one BlockThingsIterator in place of five `A_CheckProximity` calls.

**Picture change:** none for #57, #60 and #64; possible for the rest. **Effort:** medium, one at a time.

### 5. Texture Lights' Monster Tier Colors pass: a spike every second over every actor (LOW-MEDIUM, cheap)
- **Cost:** `TierTick()` runs every 35 tics (`frames.zs:179, 216-260`). It:
  - zeroes an array the size of the map's sector count (`frames.zs:219`);
  - walks every thinking actor;
  - for each live monster, asks RSQ Monsters for its tier through a string-keyed service call (`tSvc.GetInt("tier", ...)`, `frames.zs:231`; `RS_ScoreReadout.zs:57-71` runs four string compares before answering);
  - floods three sector steps out from each.
- **Scales with combat:** with live monsters (MoC wakes hundreds) and the actor count.
- **Estimate:** 0.3-1.5 ms once a second. MoC's sector counts are small (at most 518), so the cost is the actor walk and one service call per live monster.
- **Fix (picture unchanged):**
  - Keep a list of live tiered monsters (RS_BDKit already marks them; or catch WorldThingSpawned and WorldThingDied).
  - Read the tier from the kit directly. The service exists for when RSQ Monsters is absent, so keep it as the fallback.
  - Clear only the sectors set last time.
  - Same colours on the same tic.
- **Effort:** small. **Picture change:** none.

### 6. RSQ Optimization: what it already does, and what it still leaves (INFO plus small items)
**What it does today:** a lot, by default (`Gore/README.md`).
- **Gore:** sprays, mist and jets become particles and VisualThinkers.
- **Residue:** floor and ceiling blood never ticks, with caps (512 floor, 128 ceiling), and old spots are painted into the floor.
- **Meat and limbs:** they fly, then park, capped at 192 flying and 160 resting.
- **Bullet impacts** are replayed. Bullet holes are parked models, capped at 512.
- **Map decorations' flares, sparks and smoke** are made only in sight.
- **179 fire, smoke and trail classes** are replayed.
- **Monster bullets** fly as one trace a tic: 0.003 ms a bullet a tic instead of 0.017 ms.
- **BD's hidden counters**, still things, distant-fire sound carriers and head hitboxes are parked.
- **Measured:** a 100-monster fight went from 46-56 fps to 71-75 fps on the rig. The 12-12 code read's Gore Takeover trap and SweepParked walk are fixed in the current source (`manager.zs:30-60, 270-282, 334-335`).

**What it leaves to Brutal Doom, by its own tables** (`Gore/generated/fx_takeover_table.txt`: 1,455 rows, 1,086 left to BD):
- Anything that damages, gives items, runs ACS, is solid or shootable, or is a model:
  - the ricochet sparks `RicochetParticles` / `RicochetParticles2`: MD3 models, 1-6 per bullet hit, so draw calls in both eyes;
  - splash waves;
  - BD's `LensFlareAlt` muzzle and flare light: about 65 spawns a second (`design/GORE_SYSTEM_DESIGN.md:372`).
- Flares that sit on a rocket or explosion.
- 13 hit-blood classes.
- Monster bullets near a player who could block them.

**Two things checked:**
- **(a) BD's monster casings:** `RifleCaseSpawn` per monster shot (`actors/Enemies/Zombiemen.dec:311` and similar). Casings are in its chunk set: 14 casing classes in `generated/takeover_summary.txt`. So this is covered; it is only noted here.
- **(b) Corpses are not touched:** BD corpse pieces (`actors/Gore/Dead.dec:168` and children) go to `NoBlock` and then sit at tics -1 with BD_DestructibleBodies 1 (the default). Each still runs the engine's actor Tick and its inventory's `Tick` and `DoEffect` every tic (`p_mobj.cpp:4005-4015`; `inventory.zs:96`). Late in a crowded MoC map that can mean hundreds to over a thousand bodies. Optimization's "Park Still Things" covers grass, wrecks, torch poles and pickups, not corpses.
  - **Possible fix:** park a corpse once it is at rest on its floor with no velocity, and wake it on damage, sector movement (Optimization already sweeps movers), raise (arch-vile) or a state change. Picture: none if the wakes are complete. Effort: medium-high (arch-vile raise and crushers need rig proof).
  - **Measure first:** the corpse count on a late MoC map, and thinker time with `stat think` if QZD has it (a script probe otherwise).

**Also: draw count from things that pile up in a long fight**
- Up to 512 bullet holes are kept as still model actors (`rsqgo_fx_marks` 512, `Gore/CVARINFO.txt:76`; BD's own keep each about 57 s with no cap).
- Up to 160 resting meat and limbs, plus casings: VR-Reloaded's casings are MD3 models, `MODELDEF.rsqcase`.
- BD's floor-blood models until they are painted: Paint As It Lands hides them once painted.
- Every one in view is processed and drawn **once per eye** each frame. QZD runs the whole scene pass per eye: `hw_entrypoint.cpp:146-186`, `ProcessScene` inside the eye loop.
- **Measure:** count those classes in view in a late fight. A/B `rsqgo_fx_marks 512` against `64` (test only: fewer holes is a picture change).
- **Possible fix with little or no picture change:** paint floor and ceiling bullet holes into Optimization's existing floor-paint tiles once they have been seen, the way Paint As It Lands does for blood (`zscript/rsqgo/paint.zs`). Picture: possible, because the paint is drawn in blocks of 1-3 map units. Effort: medium. Wall holes would need another way.

### 7. Brutal Doom 22's own settings that cap effects (INFO; each changes the picture)
From `brutal22test6/CVARINFO.txt` and `src/Options.acs:252-267, 388`:

| Setting | Default | What it does |
|---|---|---|
| `bd_bloodamount` | 2 | Blood amount |
| `zdoombrutalblood` | 2 | Blood |
| `bd_lowgraphicsmode` | 0 | 1 gives the player `LowGraphicsMode` and sends corpses to `NoColision` |
| `zdoombrutaljanitor` | 0 | Same as `bd_lowgraphicsmode` |
| `bd_voxeldec` | 1 | 0 removes the voxel decorations |
| `bd_disabledecorations` | 0 | Decorations |
| `bd_disablemapenhancements` | 0 | Map enhancements |
| `BD_DestructibleBodies` | 1 | Corpses go `NoBlock`, so they are cheap to hit-test |
| `bd_disablewaterripples2` | 1 | Already off |
| `bd_footstepsounds` | 1 | Footstep sounds |
| `bd_infinitecasings` | 0 | Already off |

- RSQ Optimization says BD's own Blood Level never reaches the blood on this setup and has its own instead (`Gore/README.md` Limits).
- The engine's `sv_corpsequeuesize` and `cl_maxdecals` are QZD's Quest-tuned defaults (`GORE_SYSTEM_DESIGN.md:69-70`).
- None of these settings is picture-neutral, so none is proposed.

### 8. Gun Cards and Laser Sight voxels, Saber's MODELDEF: load time and memory, not combat (LOW)
- Gun Cards ships 9,584 KVX voxels (15.7 MB). Laser Sight ships 7,416 (39.5 MB, `models/rsqls/beam`).
- The engine makes a voxel model of every VOXELDEF entry at startup. Their meshes are built at precache or first draw.
- Saber's MODELDEF has 2,741 model blocks (51,452 lines).
- All of this is startup time and RAM. Each card, beam or blade is one model draw per eye only while shown, so it does not grow with monsters.
- The Gun Cards card draw is 0.25 ms of script a tic (`proftool/README.md:191`), and DECISIONS #8 (bake the fixed words) was proposed. Both are unrelated to combat size.

### 9. Smaller combat-scaling script costs (LOW; each about 0.05-0.3 ms a tic or rarer)
- **Texture Lights shooting a lamp out** (`show.zs:217-245`): every player hitscan, including every True Bullets round's, walks every lamp on the map (`ShotAt`, `rX.Size()` lamps). MoC maps are classic-sized (at most 2,699 lines), so expect a few hundred lamps. With a minigun at 4 rounds a tic that is about 1-2k distance tests a tic: small. Fix if wanted: a coarse grid of lamps. Picture: none. Effort: small.
- **Texture Lights Things Cast Shadows** (`air.zs:28-52`): every 2nd tic, a 900-unit blockmap walk per player. It has a duplicate check that is O(n²) up to `TB_MAX`. It scales with monsters near you, but is capped by `TB_MAX`. Fine as is.
- **RSQ Monsters' Carry on every non-monster spawn:** 1.1-1.3 µs a spawn, measured (`proftool/README.md:150`). It walks the gone and died lists, which are pruned every 3 tics. Fine.
- **RS_BDKit.DoEffect per kit monster per tic:**
  - Cheap, but at Red the rage sparks spawn a particle every 4 tics.
  - At Brown, `SupportPulse` runs a 512-unit blockmap scan every 105 tics per Brown monster, already staggered (`RS_BDTier.zs:278-345, 400-420`).
  - The tier gem spawns one actor per second per monster only when `rs_ch_colorblind` is 1 (default 0, `Monsters/CVARINFO.txt:61`).
- **RS_BDTier WorldTick:** walks every RS_BDKit (and, on a change, every actor) only when the World Tier changes (`RS_BDTier.zs:1358-1420`). Not per tic.
- **Glow In The Dark** (`rsqgd/handler.zs:700-779`):
  - The sector writes are budgeted (`cBudget`) and written only on change.
  - Kills in a liquid queue one flare sector each (`handler.zs:974-985`).
  - Neon room glow writes 1/PASS of the sectors a tic, only on change (`rsqne/roomglow.zs:52-90`).
  - Spawned unowned Inventory (every BD token give) goes through a per-class cache, but the cache is a linear `Array.Find` of names (`rsqgd/things.zs:166-179`). A Map would be O(1). Tiny.
- **Glow In The Dark BuildNear:** walks every sector once a second, a 0.5-1 ms spike on big maps (`handler.zs:681-697`; DECISIONS #23, still open). Spreading it over the second changes which rooms count as near for up to a second. Owner's call.

### 10. Babel set (INFO)
- `RSQ_BabelTiers_*.pk3` (13 packs) is the same picnum-art method for Project Babel's monsters, meant for the WoS, GNRC and Vanilla+ weapon sets. Its README says to load it or the BDXMTiers packs, never both (`MonsterRecolour/babel/README.md`).
- It is **not in this morning's load order**, so it costs nothing in the BD22 setup.
- If loaded: 1,316 lumps a colour, and the Common pack carries Babel's own DECORATE monsters, a few of which have Tick overrides.
- The same fixes as #2 apply.

### 11. Texture Lights' canvas painter: per tic, not per frame; noted for the lighting lane (MEDIUM, other lane)
- `UiTick` paints up to `rstl_fills × 6` = 1,800 fills a tic in Field mode (`paint.zs:37`; `field.zs:580-686`).
- Each fill is one `Canvas.DrawTexture` call with 10 tags: a 6512-unit quad cut down by a scissor (`paint.zs:17-22`).
- The CPU cost is the tag parsing in the VM, roughly 1-3 µs a call. So a tic that uses the whole budget spends about 2-5 ms on the game thread. The GPU then replays every fill into the canvas textures on the next frame.
- It runs once a tic, not once per eye.
- The budget is only spent when a cell's signature changes: new area, lamp shot out, sheets worked out again. Moving lights and events go to the 256-wide header canvas every tic (`field.zs:351-555`).
- **Measure:** `fFills` (`field.zs:685`) counts fills a tic; `rstl_nopaint 1` turns painting off (TEST).
- **Identical fix to look at:** one fill per run of equal colour across rows. That is a different layout, which only the lighting lane can judge.

### 12. Load-time and memory totals (INFO, not frame rate)
Actor classes in this morning's load order, counted from the files:
- 4,029 BD22 DECORATE actors.
- Up to 1,750 in XMVE (a few of its files are never included).
- 837 in BD22 VR-Reloaded.
- 2,023 in RSQ_Optimization, mostly generated cards.
- 1,688 in RSQ_Monsters: Colourful Hell's 17 families × 13 colours, plus Plus, compiled though Monster Set is BD22 XMVE.
- About 1,600 in the other RSQ packs.
- **Total: about 12,000.**

Costs:
- Class lookup by name is a hash in the engine: no per-tic cost.
- RSQ hooks that resolve classes already cache per class: BDTier `Resolve`, Gore `CheckReplacement`, GITD `ItemKindOf`.
- Startup also builds about 95,000 tier-art textures (#2c) and about 17,000 voxel models (#8).

All of this is startup time and RAM, not combat frame time.

### 13. RSQ PlayLog is a ready-made frame-time recorder (INFO)
- With `rsqpl_on 1` (default off, `PlayLog/CVARINFO.txt:2`) it prints:
  - `RSQLOG ... FPS <draws>, longest wait <ms>` once a second;
  - `RSQLOG ... HITCH <ms>`, up to 3 a second (`PlayLog/zscript/rsqpl/log.zs:341-357`);
  - a line per kill and per hurt.
- That costs one console line each, negligible.
- Use it on the headless runs to catch the 2-second spikes (#1), the once-a-second spikes (#5) and the first-sight hitches (#2b). A spike that lands every 70 tics on tic 23 is #1. One on tic 9 of each 35 is #5.

### 14. RSQ_TierLights_FIELD_EXPERIMENTAL: 76,358 GLDEFS material lines; 4,956 of them fail at every startup (INFO for this lane, cost belongs to the lighting lane)
- `GLDEFS.rstltiers` gives every painted frame of all 12 colours (6,363 a colour) a material with its tier's field shader and **seven** texture units (`LTSWITCH`, `fldtex`, `flztex`, `skytex`, `hdrtex`, `rmltex`). It replaces the BDXMTiers' own tier-look material.
- So every tier-coloured monster sprite is drawn with a custom shader and 7 bound textures. That is a GPU and state-change cost that grows with the number of coloured monsters on screen. It is the lighting lane's to weigh.
- In this morning's log, 4,956 of the lines name frames that no loaded pack has: Babel names such as `VILE^5`, and others such as `BOS2E1P1` (`questzdoom.log:9974-24840`, "Material definition refers nonexistent texture").
- That is startup time and log noise only. The fix is for the builder (`tools/field/build_tiers.py`) to write lines only for frames that exist in the BDXMTiers set, or two GLDEFS, one per set. Picture: none. Effort: small.

---

## Inventory: models and voxels in the stack (file counts)

| Pack | MD3 | MD2 | OBJ | IQM | KVX | Model classes (MODELDEF) | Combat-scaling? |
|---|---|---|---|---|---|---|---|
| brutal22test6 | 24 | 3 | - | - | - | 138 (blood spots, pools and footprints in 4 colours, shockwaves, decorations, vehicles, misc) | yes: blood spot and pool models (mostly painted away by Optimization's Paint As It Lands), ricochet-spark and shockwave models |
| BD22 voxel pack (02_) | - | - | - | - | 248 | (VOXELDEF) | not in this morning's log |
| BD22 VR-Reloaded 3.0.6.1 (the owner runs 3.0.6.6, 1,506 lumps) | 147 | - | 1 | - | 1 | 103 (weapons, both hands, casings `MODELDEF.rsqcase` 5 classes, bullets `rsbullet` 2, gun cards 68, BD decorations `bd.txt` 38 and `purist` 28) | casings and bullets: yes |
| XMVE 1.3.1 | - | - | - | - | - | 0 | sprites only |
| RSQ_GunCards | 38 | - | 5 | - | 9,584 | 80 | no (cards) |
| RSQ_LaserSight | 128 | - | - | - | 7,416 | 256 | no (beam, one per hand) |
| RSQ_Saber | 19 | - | - | - | - | 2,741 blocks | no |
| RSQ_Grenade | 39 | - | - | - | - | 3 MODELDEFs | grenades in flight only |
| RSQ_TacticalRig | 18 | - | 18 | 1 | - | 1 MODELDEF | no |
| RSQ_ShieldSaw | 13 | - | 1 | - | - | 1 | no |
| RSQ_Miniboss | - | - | 1 | - | 12 | 2 | boss fights |
| RSQ_FnF_FIELD_EXPERIMENTAL | 10 | - | 2 | - | 1 | 3 | no |
| RSQ_SlowMo | - | - | 12 | - | - | 1 | no |
| RSQ_Wheel | - | - | 5 | - | - | 1 | no |
| RSQ_Optimization | 1 | - | 1 | - | - | 7 MODELDEFs (residue, paint, bullet marks, rounds) | parked, capped (512 bullet holes, 512 floor spots) |
| RSQ_Melee, Whip, Score, DistanceGrab, VisualRewards, Droplets, FXLab_Guns, GITD field, TextureLights | 1-4 each | | | | | 1 each | Score head sensors: one per monster with XMVE Hit Sensors |
| RSQ_BDXMTiers_* (12), RSQ_Monsters, RSQ_FXLab_Hits, Environment | - | - | - | - | - | 0 | sprites and textures only |

---

## What to measure first, in this order (all on the PC, headless runs)
0. `rsqpl_on 1` on every run: RSQ PlayLog's FPS and HITCH lines once a second, which say when the spikes land (#13).
1. `rstl_debug 1`: the Texture Lights worst-tic figure, early against late in a MoC map (#1, #5).
2. `rsq_mon_art_debug 1`: tracked, drawn and looked-up counts, driver ms, and art textures in use. Then A/B `rsq_mon_art 0/1` in the same fight, watching for hitches in the first seconds of a tier-coloured fight (#2).
3. A legendary or Miniboss fight with LegenDoom 3.0 against without it (#3).
4. A live actor census late in a MoC map, by class (corpses against the rest) (#6b).
