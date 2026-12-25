# RSQ Ballistics

What a shot does to the room. Part of the Radiant Silvergun Quest series ("Doom Arcade VR") for stock QuestZDoom 17.3.
It loads alone, with plain Doom guns or any weapon set; the weapon sets keep their own guns, tracers, flying rounds,
brass and muzzle work.

Built 2026-12-19. Played in the headset by its owner, and measured on the test rig.

## How to play

| Do this | What happens | Needs |
|---|---|---|
| Shoot a wall, a floor or a ceiling | The hit leaves a hole that stays for the whole map: a dark pit with broken edges, lit from above, on plaster, brick and wood, no two turned or shaped alike, a bare bright scar on metal and computer panels. More hits in the same spot make the hole bigger | Bullet Holes: On (default); needs nothing else without the series' lighting; the lighting's newest pack when playing with it (see Limits) |
| Fire a rocket, a grenade or plasma at a surface | A patch of soot where it burst | The same |
| Shoot a wall, a floor or a ceiling | A puff of dust hangs in the air and drifts for three to four seconds. A long burst leaves the room hazy | Hanging Dust: On (default) |
| Get shot at and missed | A bullet that passes within about two meters of your head whizzes on the side it passed; within about 80 cm it cracks. Both hands tick | Near Misses: On (default) |
| Kill a monster with a bullet | The body is thrown away from you, further for a harder hit and a lighter monster. A monster with a death animation of its own for that gun (Brutal Doom's shotgun and pistol deaths) is shoved along the floor instead | Body Throw: 1 (default); 0 turns it off |
| Fire along a wall at a shallow angle | The shot skips off at the mirrored angle with half its damage, a line of sparks and a ricochet whine, and can hit something | Ricochets: On (default) |
| Shoot a thin wall, a pillar or a shut door | The round goes through and hits what is behind it with 60% of its damage. A light round goes through about 12 units, a heavier one 24, the heaviest 40 | Shoot Through Cover: On (default) |
| Let monsters shoot at the room | Their shots leave holes and dust too | Monster Holes: On (default, Test and Debug) |
| Skip a shot off a wall, or hit metal or a machine | Sparks fly and a flash of light lands on what is near | Sparks and Flashes: On. The light is the lighting pack's when it is loaded; alone, a small dynamic light for three tics |
| Shoot a light fixture (Doom 2's LITE, TEKLITE, TLITE and GRNLITE textures; 23 of them) | It pops, goes dark and stays broken: punched holes, cracked glass, soot. Its room loses that fixture's share of light. A long strip takes up to four hits, a ceiling light two. Anyone's shot counts, a monster's too | Shoot Out Lamps: On. With the lighting pack a stray shot also puts out the lighting's own lamp there |
| Shoot a wall, a floor or a ceiling | A 3D chunk of the surface (concrete, brick, wood, metal, circuit board, glass, marble, tile, dirt) flies off, bounces, lies on the floor for about twelve seconds and fades. A heavy round can knock off a big piece | Rubble: On. No more than 60 at once |
| Hit a monster hard | It staggers along the shot's line, toward the side it was hit on, and its attack is broken off. Once every second and a half at most; never a boss | Monsters Flinch: On |
| Get shot at by a monster that hits the wall near your head | Dust and grit burst off the wall at you and your hands tick | Incoming Fire: On |
| Keep hitting one spot | Every sixth hit on the same spot it comes apart: a big piece drops with a heavy burst of dust | Rubble: On |
| Shoot a computer panel or a screen | It shorts out: an electric arc and its buzz | Sparks and Flashes: On |
| Play with no RSQ weapon set loaded | Each hit plays the sound of what it hit (concrete, wood, metal, pipe, machine, glass) | A weapon set's own impact sounds take over when one is loaded |
| Fire a gun, or let your sentry or your marine fire | The shot is a True Bullet: a round you can see fly, that lands a moment later with the same damage, the same hole and dust, and the kill is yours | True Bullets: True (default), Simple or Off. RSQ Ballistics is the one home for True Bullets; a weapon set that still has its own keeps doing your guns itself. Another mod asks for a round through the service's "truebullet" |
| Get shot at by a plain Doom zombie, shotgun guy, chaingunner or spider | Its shot is a visible round that takes a moment to arrive: you can see it, step out of it, and hear it crack past. Same damage as before | Monster Bullets Fly: On. This makes those monsters easier. Brutal Doom's monsters already fire real bullets and are not changed |
| Kill with a ricochet or through cover, or kill three monsters in under a second | A beat of slow motion | Slow Motion Beat: On, and RSQ SlowMo (its Other Mods switch and its own cooldown) |

## Options

Options > Radiant Silvergun Options > RSQ Ballistics

| Option | Default | What it does |
|---|---|---|
| RSQ Ballistics | On | Turns all of it on or off. |
| Bullet Holes | On | Every hit leaves a hole, a scar or a scorch that stays for the whole map. |
| Hanging Dust | On | A hit leaves a puff of dust that hangs and drifts. |
| Near Misses | On | A monster's bullet that passes your head cracks or whizzes, and your hands tick. |
| Body Throw | 1 | How hard a kill shot throws the body, 0 to 2. 0 is off. |
| Ricochets | On | A shallow shot skips off and can hit something. |
| Shoot Through Cover | On | A round goes through thin cover and hits what is behind it for less. |
| Sparks and Flashes | On | A ricochet, a hit on metal or a lamp going out throws sparks and a flash of light. |
| Shoot Out Lamps | On | A shot that lands on a light fixture puts it out: it goes dark and broken, and its room loses some light. |
| Rubble | On | A hit knocks a chunk off the surface. It bounces, lies on the floor for a while and goes. |
| Monsters Flinch | On | A heavy hit staggers a monster and breaks off its attack. Never a boss. |
| Incoming Fire | On | A monster's shot that lands near your head throws dust and grit at you, and your hands tick. |
| Slow Motion Beat | On | A kill by a ricochet or through cover, or three quick kills, gives a beat of slow motion. Needs RSQ SlowMo. |
| Effects Amount | High | How much rubble, dust and sparks there may be at once: Low, Normal, High, Lobby Fight. Lower it if a big fight drops frames. |
| True Bullets | True | Your shots, and your sentry's, companion's and gadgets', fly as real rounds. True: each round checks its path as it flies. Simple: looks the same for less work, but what it hits is decided when it is fired. Off: instant hits. A weapon set with its own True Bullets on keeps doing your guns itself. |
| Monster Bullets Fly | On | A monster's instant-hit shot flies as a visible round you can step out of. |
| Wall Impacts | RSQ Ballistics | Who makes a bullet's hit on a wall: RSQ Ballistics for every gun, or a loaded RSQ weapon set with its own pack. |
| Test and Debug | (page) | Cover Thickness (40), Monster Holes (On), Debug Log (Off). |

## Limits, said plainly

- **Bullet holes beside the lighting need the lighting lane's newest pack.** A texture can carry one shader. Alone,
  the holes are drawn by `shaders/rsqbl/marks.fp`, which this pack gives to Doom 2's own walls and
  flats. With the series' lighting loaded (the one pack `RSQ_GlowInTheDark_FIELD_EXPERIMENTAL.pk3`, Texture Lights
  folded into it), this mod paints its marks into the right half of the lighting's canvas `RSTLRML` and the lighting's
  own shader draws them, with its "Bullet Marks" row on. **Load RSQ_Ballistics before the lighting** (name order does): whichever loads last owns the wall, and it has to be the lighting.
  Rig, 2026-12-19: painting into that half works against a stand-in for the lighting pack (`TestRig/ballistics/bpstub`);
  the real pack and this mod have not been run together.
- **Without the lighting: Doom 2's own textures only.** A map's or a texture pack's own walls take no holes.
- **Brutal Doom's own bullet holes sit on top** where it makes one; ours show beside them and stay when its are gone.
- One hole for each 8-unit cube of space; more hits there grow it. A shotgun's tight group at close range is one big hole.
- Monsters with a death animation of their own for a gun are shoved, not thrown; head-shot deaths that swap the monster
  for another actor are not thrown at all.
- Dust takes the room's own light. It is lit by the lighting packs' flashlight and flares only once its sprite carries
  their sprite shader (proved on the rig; not wired).
- Not covered by the test rig: frame rate on a real graphics card, save games, netplay, any weapon set but BD22 VR Reloaded.

## What the rig showed (2026-12-19)

Real QuestZDoom 17.3 on the series' Linux rig, Brutal Doom 22 + BD22 VR Reloaded + RSQ Optimization unless said.

| Feature | Result |
|---|---|
| Bullet holes | Eight shotgun blasts along a wall left eight holes that stayed, pits on plaster and scars on the computer panel. On plain Doom 2 a test held 99 marks at once across a wall, a floor, a ceiling and a panel |
| Hanging dust | A puff per hit that grows, drifts and thins. It is faint against a wall of its own color |
| Near misses | A monster bullet aimed 40 units beside the head whizzed (measured 40 to 41), one aimed 22 units beside it cracked (22 to 24), one aimed at the body made neither |
| Body throw | A rifle kill threw the body 170 units. A pistol kill shoved it 52. A shotgun kill went 19 in one run and, in an earlier tuning, 373: Brutal Doom picks its own shotgun death, and some of them fly |
| Ricochet | A pistol shot at 6 degrees to a wall skipped off and took 7 health from a zombie down the wall |
| Through cover | A pistol shot went through a 10-unit wall and took 8 health from the zombie behind it |
| Sparks and flashes | A ricochet and a hit on the computer panel each made one flash. With the lighting pack the log says the lighting took it; alone, a dynamic light of our own. No picture shows the flash itself |
| Lamps | On a wall of lamps (ball03) with the real lighting pack, a monster's 49 stray shots put out 3 lamps (the log; the pictures do not show the difference) |
| Rubble | 3D chunks seen flying and lying on the floor, alone and with the lighting. 36 alive after the burst (the limit is 60) |
| Flinch | A Doom imp hit for 30 on its left went to its Pain state and was carried 54 units along the shot and 15 to its left. Brutal Doom's pinky (200 health): the flinch fired on a real shotgun blast for 52, but it kept charging, so what it looks like there is NOT known |
| Incoming fire | A monster's shot landing 81 units from the head made the burst and the hand tick (the log; not seen) |
| Slow motion beat | Three kills in one tic: RSQ SlowMo answered with a pulse named "ballistics" at 35% speed. A trick kill (by ricochet or through cover) was NOT run |
| Hole pictures | Without the lighting pack, on Doom 2's own walls: punched holes with pale chipped rims on plaster, a crater with cracks for a heavy hit, a bright cut on the computer panel, a dark splintered patch on wood. Seen close up (design/ballistics/hole_pictures.png). With the lighting pack the holes are still the plain pits: its shader draws them, and it has not been given the pictures yet |
| Monster bullets fly | A plain Doom shotgun guy fired 9 rounds at the player: health went 100 to 22, one cracked past the head, one burst on the wall beside it. A round in flight was NOT caught in a picture |
| Wall impacts | Brutal Doom + BD22 VR 3.0.6.3, a rifle burst: with Wall Impacts on RSQ Ballistics the set made 0 impact sounds and ours 11; on Weapon Set, the set 10 and ours 0 |

## With the rest of the series

- **Weapon sets:** BD22 VR Reloaded 3.0.6.3 asks `RSQBL_Service` `"owns.impacts"` and stands its own wall impact down
  when it answers 1. It answers 0 today: its chips, dust and material sounds have not moved here yet. GNRC Reloaded and
  WoS Reloaded carry BD22 VR's ballistics script as a ported copy: they get the same switch, and the fix for the wall
  impacts that never fired with True Bullets on, at their next rebuild from BD22 VR 3.0.6.3.
- **RSQ SlowMo** keeps its own near misses for its slow rounds in slow motion. The recordings are the same.
- **RSQ Optimization**'s monster rounds are followed by name.
- By name for any mod: `RSQBL_Service` `"loaded"`, `"owns.impacts"`, `"marks"`.

## How it is kept cheap

- **A chunk is a solid 3D model**, drawn with the solid things, not sorted with the see-through ones. It turns see-through only for its last second, to fade.
- **A chunk that has landed is parked**, the way RSQ Optimization parks Brutal Doom's meat and limbs: the engine never runs it again. It stays for the whole map; past the limit the oldest goes.
- **No chunk is made far from every player** (1800 units).
- **A burst is a handful of single pictures the engine flies by itself**, at most 4 bursts a tic at Normal.
- **A spray of sparks is one picture**, with two to six single sparks that fall. It was up to eighteen.
- **Everything has a limit a tic and a limit alive**, scaled by Effects Amount. At High: 300 chunks, 135 dust puffs, 2 lights a tic.
- **Lights are asked of the lighting pack at most twice a tic**, never once a pellet.
- **Measured on the rig's two cloud CPU cores:** 300 shots in one tic cost 6.7 ms with RSQ Ballistics and 1.8 ms without, so about 0.016 ms a shot, 0.15 ms for a nine-pellet blast. That is script cost only. What the GPU pays in a headset is NOT measured.

## The rubble's models, sounds and sprites

The 66 chunk models are the owner's own, from his `RS_Ballistics` repo (`models/debris`, made by its `tools/gen_chunks.py`).
`tools/gen_debris.py <path to RS_Ballistics>` copies them and writes `MODELDEF.rsqbl` and `zscript/rsqbl/debristab.zs`.
`tools/gen_damage.py <path to RS_Ballistics>` packs its 48 wall-damage pictures into `textures/rsqbl/RSQBLATL.png` and
writes the four mark shaders (stone, wood, metal, glass) from `shaders/rsqbl/marks.fp.in`; `tools/gen_holes.py <doom2.wad>`
gives each Doom 2 texture the shader of what it is made of. The monster round is its `models/bullet/btracer.obj`.
`tools/gen_lamps.py <path to RS_Ballistics>` takes its 23 shot-out lamp textures (`textures/*_OUT.png`), breaks each one
further (holes, branching cracks, missing shards, soot, from a fixed seed) and writes them as `textures/rsqbl/RBLOnn.png`
with `zscript/rsqbl/lamptab.zs`. `tools/gen_assets.py <path to RS_Ballistics>` copies its sounds (149: whiz, crack, ricochet, sparks, glass, six material
impacts, eight debris landings) and sprites (seven spark sprays, the electric arc) and writes `SNDINFO.txt`. Left there:
casings, bullets, rockets, gun tails, blasts and flames (the weapon sets'), its dust flipbook (dark blots on the rig),
and its shot-out lamp textures (`textures/LITE*_OUT.png`: the lighting lane's to take). Each material has one flat color. They take the room's own light, not the lighting pack's torch (asked of that lane).

## Files

`zscript/rsqbl/`: `core.zs` every shot that lands, `marks.zs` the holes, `dust.zs`, `flight.zs` near misses and
projectile landings, `throw.zs`, `bounce.zs` ricochets and cover, `surfaces.zs`, `service.zs`. `tools/gen_holes.py`
writes the Doom 2 material list from the IWAD. `./build.sh` packs both pk3s.

## Credits

Whiz, crack and ricochet recordings: RS_Ballistics (the owner's library). Surface list: the weapon sets' `SURFACES`.
The canvas painting method: RSQ Droplets. The data-picture idea and the canvas marker: the lighting lane (RSQ Texture
Lights' field).
