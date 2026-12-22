# Ballistics lane: handoff (written 2026-12-19 by the lighting lane)

For a new lane working for presidentkoopa on the RSQ UBQSeries ("Doom Arcade VR") for QuestZDoom 17.3.
Read this, then `RSQ_EngineSurvey/QZD_17.3/README.md`, then `WHO_OWNS_WHAT.md` in the series repo.

## 1. The job, in the owner's words

> "find genius solutions to (in their case) ballistics. i want f.e.a.r. / trepang2 / selaco levels of firefights.
> real john-woo-teahouse-hospital shit. mostly just research and feasability."

So: **mostly research and feasibility, not a build order.** What the owner should get back from you:

1. An inventory of what the series already does with bullets (section 3 is the start of it; finish it).
2. A ranked list of what would move a firefight toward those games, each with: what the player sees, the trick
   that makes it possible on this engine, what it costs, what you proved on the rig, what you could not prove.
3. One recommended first build, small enough to see in a headset the same day.

He is not technical and says so. Answer in plain words, show pictures, say what you tested and what you did not.

## 2. Rules that bind you (all the owner's, most of them verbatim)

- "we are not permitted to do engine work on QZD, so that is the challenge." Mods only: ZScript, shaders, lumps,
  assets. The engine is QuestZDoom 17.3 = GZDoom 4.14.3, ZScript 4.14.2.
- `RSQ_EngineSurvey/CLAUDE.md`: "Never start subagents, parallel agents or background workers without asking the
  owner first. Before any agent, say in plain words how many, what each does, and roughly how much usage it will
  take. Wait for a clear yes."
- Commit and push only when he asks. Nothing on his PC is yours to write unless he grants it.
- "don't load rsq controls you'll never figure out how to click past that." (Leave RSQ_Controls.pk3 out of rig runs.)
- "you know we aren't british, right": American spelling in everything a player reads.
- New features default ON: "why the fuck do you send me experimental with optins i have to go fuckin find." His saved
  settings keep old values, so a changed default needs a one-time settings migration (see the lighting lane's
  `rstl_cfgver` in `TextureLights/zscript/rstl/core.zs`).
- "keep in mind im not technically competent so we shoudnl;t alkways instant-do what i say, ok? i need you to be
  creative here". He wants your judgment, not obedience.
- **Dynamic lights** (owner 2026-12-19 01:17): "no dynamic lights, or rather, if it makes sense to use them, sure,
  in case we want to have someone else try our mod. but geenrally we aren't using dynamic lights anymore outside of
  what a map author used in decoration." So: nothing you build may depend on one. Light comes from the lighting
  lane's field (section 7: ask for a hook). A dynamic light is allowed only as an optional extra for a player who
  runs your mod without the lighting packs, and the engine has them off by default anyway (`gl_lights`).
- One home per mechanic (`WHO_OWNS_WHAT.md`). He has a no-new-mods rule with approved exceptions. **Where ballistics
  lives is his decision, and your first question to him** (section 9).
- In the lighting lane he said "fuck quest. pcvr all the way" (2026-12-18). The survey's cost numbers are written
  for a Quest. Ask whether PCVR-only holds for your lane too before you budget anything.

## 3. What already exists. Do not build it twice.

Verify each of these by reading the code; this list is from READMEs and a code review, not from running them.

| What | Where | Notes |
|---|---|---|
| True Bullets: player hitscans become flying rounds; tracers; wall chips; impact dust, impact light and sound; a per-texture hit table (tech, screen, light, lava rows) | BD22 VR Reloaded, `src/zscript/rsq/ballistics.zs` (582 lines), `bullet.zs`, `shotfx.zs`, `hit.zs`. **That mod's source is not in the series repo.** | Reviewed, not run, in `design/bd22_read/PART_3.md`. Open findings there: B3.10 (a haptic buzz spawns a puff and sparks at the hand), B3.11 (per-pellet actors, lights and sounds are outside the caps; a shotgun on a computer wall lights nine lights). Tracer cap 24, debris cap 64. |
| Shots start at the real muzzle of the held gun | BD22 VR Reloaded `muzzle.zs` (re-fires main-hand hitscans with `LAF_ABSPOSITION`); VisualRewards' muzzle service `"muzzle.at"` | B3.9: wrong origin out of VR or for another player in a net game. |
| Casings (sprites and voxel models), muzzle flash, recoil | BD22 VR Reloaded `casings.zs`, `casemodels.zs`, `flash.zs`, `recoil.zs` | |
| Brutal Doom's bullet impacts replayed without actors (sparks, smoke, flares, bullet holes; liquid, grass and sand splashes); 512 bullet holes kept | RSQ Optimization (repo folder `Gore/`, `zscript/.../fx*.zs`, `emit.zs`) | Has the series' machinery for "visual effects that are not actors". Reuse it. |
| Monster Rounds: monster bullets fly on one trace a tic, monster hitscans become rounds you can dodge | RSQ Optimization `rounds.zs` | The Matrix-lobby half of the job is already in play. |
| Slow motion as a service (`rsm_pulse`, `slowmo.active`) | RSQ SlowMo | Read by Saber, Melee, Score, Miniboss, Wheel. |
| F.E.A.R. Effect, gun-butt shove, Headlock / Human Shield | RSQ Melee | Trepang2's human shield is already here. |
| Head shots, crits, combos | RSQ Score | |
| Blood as drops and marks with no actors | RSQ Droplets | |
| Explosions' look and light, barrels, grenades | Grenade and the explosions row of `WHO_OWNS_WHAT.md` | |
| **A shot already lights the room, with shadows, and no dynamic light** | The lighting lane, `TextureLights/zscript/rstl/events.zs` (`MuzzleTick`: 3 tics of warm light at the muzzle) | See section 7: ask this lane for hooks instead of adding lights. |

## 4. What those games actually do (so "feels like F.E.A.R." becomes a checklist)

Sources at the end. My reading of them, in order of how much each one buys:

1. **The room keeps score.** Every shot leaves something: chips, holes, dust hanging in the air, sparks, broken
   props, paper. Wikipedia's account of F.E.A.R. names three ingredients together: slow motion, a semi-destructible
   environment and a very detailed particle system. Selaco's own pitch is that every bullet reacts with the material
   it hits and an office ends up as rubble and smoke.
2. **Slow motion is a place, not a filter.** In F.E.A.R. it slows the world about five times while speeding the
   player up (PC Gamer). In Trepang2 bullets leave visible lines in the air and blasts send out shockwaves (PC Gamer),
   and focus is earned by killing rather than by waiting (TV Tropes). In Max Payne the particle system emitted by
   time, not by frame, so trails stayed continuous in slow motion instead of clumping (PCGamesN).
3. **You are outnumbered but not outgunned** (Game Developer). Guns are loud and enemies visibly react to being
   hit and to being shot at.
4. **The reference picture is a film.** Giant Bomb reports Monolith wanted fights to feel like "the tea house
   shoot-out from Hard Boiled": plaster dust, shattered fixtures, bodies thrown by hits, light through smoke.
5. **Enemies use the room too.** Trepang2's soldiers suppress, hide behind a shield carrier and throw flares into
   dark corners (TV Tropes). We now have real darkness and real flares; that last one is suddenly possible here.

Selaco matters most because it is the same engine family. Press says it runs on GZDoom with destructible
environments and smart AI; one write-up says its destruction uses predefined volumes plus a particle emitter and
that its lighting needed renderer changes. **Treat every "how Selaco did it" claim as unverified until you find the
developers saying it**, and remember they could change their engine and we cannot.

## 5. What this engine gives you, and where it stops (from the teardown)

Read `surveys/17_PARTICLES_FX.md`, `15_EVENTS.md` §5.4, `01_MELEE.md` §3, `10_TIME.md`, `18_SOUND_MUSIC.md`,
`22_NETPLAY_SYNC.md`, `26_PHYSICS.md`. The facts that shape everything:

**You get:**
- Every hitscan passes through `WorldHitscanPreFired` (can cancel it) and `WorldHitscanFired` (start, puff position,
  the puff). Rails have their own pair. `WorldHitscanFired` is skipped on a clean miss and on `LAF_NOINTERACT`.
  In the PreFired hook the start point is empty: work out the muzzle yourself. (15 §5.4)
- `LineTrace` with no side effects, and `LineTracer` with a script callback that can skip what it hits: this is
  the door to penetration and ricochet. (01 §3)
- Particles: cheap, textured, can take a material shader (`SPF_ALLOWSHADERS`). Pool default 4000, hard wall 65535.
  They do not collide, are not saved, and cannot be read back. (17 §0, §1, §3)
- `VisualThinker`: a scripted sprite with its own `Tick`, no engine cap, saved with the game. It can test the
  floor height itself, so it can bounce and settle. It cannot lie flat on a floor or wall. (17 §4)
- Damage events for things, lines and sectors; destructible geometry exists in the engine (`WorldLineDamaged`,
  `WorldSectorDamaged`), but stock maps are not set up for it. (15)
- Time: a global freeze, per-actor exemption, and a per-actor skip-tics counter the survey calls "the good one".
  A global time scale from script is a wall; smooth motion for slowed actors is a quality wall with a workaround.
  SlowMo already lives inside these limits; read it before designing anything about time. (10)
- Reverb by zone exists but only if the player turns `snd_efx` on. (18 row 18)

**You do not get:**
- Wall decals are capped by the player's `cl_maxdecals`, **20 by default**. No floor or ceiling decals, none on
  two-sided middle textures (glass, grates). A flat-sprite actor is the substitute. (17 §0 rows 12-15)
- No beam, ribbon or line primitive. Stretched particles do not exist; a VisualThinker with Scale and Roll is the
  streak. (17 walls)
- Every particle and VisualThinker is its own draw call, once per eye, no batching. Fewer and bigger beats many
  and small. (17 §1 fact 1)
- This fork ships with screen shake, pain tint and weapon light multiplied by zero, and dynamic lights off. A mod
  must look right with those at default. (17 §1 fact 6)
- Hand and head poses are local to each machine. Anything that decides a hit must not read them in a way that
  two machines would disagree on. (22)

## 6. Where I would dig (ideas, ranked by what I think they buy)

None of these is proven. Each has a first test that would kill it or keep it.

1. **Damage painted into the walls by the shader, not decals.** The lighting lane's whole trick is that walls and
   floors read small data pictures (canvases painted by ZScript) inside their own material shader. Bullet holes,
   scorch and chipped plaster can be the same thing: a picture of recent impacts that every surface reads. That
   escapes the 20-decal cap, works on floors and ceilings, costs no actors, and survives as long as you keep the
   data. *First test:* a 16-unit cell holding four impacts (offset, size, kind in three bytes each) drawn as dark
   pits with a bright rim on E1M1's walls. *Risks:* texture slots (section 7), resolution, and the cost of reading
   several impacts per pixel.
2. **Shoot out the lights.** We know where every lamp is (texture lamps and decoration lamps) because the lighting
   reads them from a table. A shot that lands on a lamp could kill that lamp: sparks, a flicker, and the room
   really gets darker, with no dynamic lights involved. Nothing in the reference games is cheaper for us or more
   "tea house". *Needs a hook from the lighting lane* ("lamp near this point", "put this lamp out").
3. **Dust and smoke that take light.** The series' sprite shader already lights sprites from the same light data.
   If impact dust and gun smoke are VisualThinkers or shader-allowed particles using that shader, they are lit by
   muzzle flashes, flares and the flashlight beam for free. Smoke hanging in a corridor with a beam through it is
   the F.E.A.R. picture. *First test:* six big soft puffs in a dark room, flashlight on.
4. **Near misses you feel.** Monster rounds are already dodgeable. Add what happens when one passes your head: a
   crack and whizz placed in 3D, a haptic tick on the near hand, a flinch of the HUD. Local-only, cheap, and VR is
   the one place a near miss is physical. *First test:* distance from each live round to the head each tic.
5. **Slow motion that shows the bullets.** In slow motion only: rounds get a streak and a faint wake ring; casings
   and debris hang. Emit by distance traveled, not per tic, so trails stay continuous (the Max Payne lesson).
   *First test:* how many live streaks before the frame drops, two eyes.
6. **Materials from the map, not from a list.** The lighting lane found doors and lifts by what the map says they
   are rather than by texture names, so every texture pack works. `hit.zs` has a texture table already; see how
   far "bright texture = light, liquid flat = splash, sky = nothing, thin wall = can be shot through" gets you
   before any names are needed. The lighting data already marks thin walls and shut doors per 16-unit cell.
7. **Penetration and ricochet** through `LineTracer`: thin walls, doors, monsters in a row; a spark and a second
   trace at shallow angles on hard surfaces. *Risk:* netplay and damage ownership; keep the deciding trace in play
   code with no local poses.
8. **Enemies react to fire, not only to hits.** A handler that makes monsters near an impact flinch or break off
   for a moment. This is behavior, so it is the riskiest for balance and for other mods. Feasibility only.
9. **Things worth breaking without a mapper's help.** Decorations (lamps, barrels, tech props), glass on two-sided
   lines by swapping the texture and throwing shards, computer walls that go dark and spark (idea 1 can draw the
   damage). Predefined destruction volumes need authored maps; we have stock maps.
10. **The report of the gun fits the room.** The lighting data knows ceiling heights and which cells form a room.
    A tail sample chosen by room size needs no reverb setting from the player.

## 7. What the lighting lane learned the hard way (take it, it was expensive)

- **Look for where data can live, not for an effect to spawn.** Actors and lights were the wall. Pictures that
  shaders read were the door.
- **A material may bind only 8 custom textures, and the world's shaders use all 8.** New data has to share a
  picture with old data. Found yesterday: three of those pictures are now 512 wide with a second picture in the
  right half. Four more right halves are still free (`RSTLFLD`, `RSTLFLZ`, `RSTLSKY`, `RSTLRML`). Ask before you
  take one.
- **A canvas is painted only as far as the game's window is wide.** A 1280-wide canvas lost everything past x 800
  in an 800-wide window, whatever fill method was used. Nothing wider than 512.
- Canvas alpha is not usable for data; flags go in a channel's top bit.
- Two packs must carry byte-identical copies of the merged wall and floor shaders. If you add to the world's
  shader, you add it through `TextureLights/tools/field/build_field.py`, not by shipping another shader: a texture
  can have only one material shader.
- ZScript traps met: names are case-insensitive (a local `g` collides with a constant `G`); no mixing types in a
  nested ternary passed to `SetStateLabel`; ui-scope fields cannot be read from play code.
- **The rig cannot see fast things.** It is a software-rendered Linux build; frames are seconds apart. A 9-tic
  lightning flash was never caught. Every effect you build needs a "hold" switch that freezes it at its peak for a
  picture (the lighting lane's `rstl_skytest` is the pattern). Build that first, not last.
- The rig also cannot tell you about a headset, frame rate on his GPU, saves or netplay. Say so every time.
- Stack nothing on top of something unseen. Three weather features were built before any was seen working; one
  of them (wet ground) turned out to be invisible.

**Hooks the lighting lane can give you** (ask; they do not exist as a service yet): a light at a point for N tics
with a color and reach (exists inside as `AddGlow`), "is there a lamp near this point" and "put that lamp out",
the thin-wall and door marks per cell, room size at a point, and a per-room smoke number the surfaces' haze reads.

## 8. The rig

Lighting lane's scripts are in its own workspace and not in the repo; the series' `TestRig/` folder is the shared
one (maps, probes). The pattern that worked: one script that loads a named list of packs, warps to a map, places
the player at x, y, angle, pitch, runs a console string, and dumps frames; then compare two runs that differ by
one setting. Colors cycle between runs in Glow In The Dark, so compare shapes, not hues.

## 9. Ask the owner before you build anything

1. Where does this live: inside BD22 VR Reloaded (where `ballistics.zs` is), inside RSQ Optimization (where the
   cheap effects machinery is), or a new mod? The first is one gun set only.
2. Which gun sets must it serve: BD22 VR Reloaded only, or plain Doom guns and the other weapon sets too?
3. PCVR only for this lane?
4. Is changing how monsters behave under fire on the table, or looks and feel only?
5. May the lighting lane's packs be a requirement for some effects (lit smoke, shooting out lamps), with a plain
   fallback when they are not loaded? The series rule is that no mod requires another.

## 10. A first week

1. Read section 3's code for real. Write down what each piece does per shot, per pellet, per tic, and its caps.
2. On the rig, with a hold switch: one pistol shot and one shotgun blast at a wall, a floor, a computer panel and a
   liquid, as they are today. That picture is the baseline every idea is judged against.
3. Prove or kill ideas 1, 3 and 4 with the smallest test each. Report with pictures.
4. Recommend one build. Stop there and wait for him.

## Sources

- F.E.A.R. overview and design goals: Wikipedia, "F.E.A.R. (video game)"
- The Hard Boiled tea house intent: https://giantbomb.com/wiki/Games/F_E_A_R_First_Encounter_Assault_Recon
- F.E.A.R. slow motion numbers: https://www.pcgamer.com/great-moments-in-pc-gaming-slow-motion-in-fear
- "Outnumbered, not outgunned": https://gamedeveloper.com/design/10-years-later-f-e-a-r-is-still-the-ultimate-shooter-experience
- Max Payne's time-based particle emission: https://www.pcgamesn.com/prey/the-gun
- Trepang2 slow motion, trace lines, shockwaves: https://www.pcgamer.com/this-intense-bullet-time-filled-fps-is-a-glorious-tribute-to-fear-and-the-spirit-of-2000s-era-gaming
- Trepang2 human shield and grenade throw: https://www.thesixthaxis.com/?p=447505
- Trepang2 focus and enemy behavior: https://tvtropes.org/pmwiki/pmwiki.php/VideoGame/Trepang2
- Selaco's own description (via its store text): https://www.gamingonlinux.com/articles/20236/
- Selaco destruction and lighting write-up (unverified, treat with care): https://foro3d.com/en/2026/mayo/selaco-y-gzdoom-como-un-motor-clasico-compite-con-la-iluminacion-moder.html
- VisualThinker reference: https://zdoom.org/wiki/Classes:VisualThinker
