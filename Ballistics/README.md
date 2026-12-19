# RSQ Ballistics

What a shot does to the room. Part of the Radiant Silvergun Quest series ("Doom Arcade VR") for stock QuestZDoom 17.3.
It loads alone, with plain Doom guns or any weapon set; the weapon sets keep their own guns, tracers, flying rounds,
brass and muzzle work.

Built 2026-12-19. **Rig only: nothing here has been seen in a headset yet.**

## How to play

| Do this | What happens | Needs |
|---|---|---|
| Shoot a wall, a floor or a ceiling | The hit leaves a hole that stays for the whole map: a dark pit with a chipped pale rim on plaster, brick and wood, a bare bright scar on metal and computer panels. More hits in the same spot make the hole bigger | Bullet Holes: On (default); `RSQ_Ballistics_Holes.pk3` when playing without the series' lighting, the lighting's newest pack when playing with it (see Limits) |
| Fire a rocket, a grenade or plasma at a surface | A patch of soot where it burst | The same |
| Shoot a wall, a floor or a ceiling | A puff of dust hangs in the air and drifts for three to four seconds. A long burst leaves the room hazy | Hanging Dust: On (default) |
| Get shot at and missed | A bullet that passes within about two meters of your head whizzes on the side it passed; within about 80 cm it cracks. Both hands tick | Near Misses: On (default) |
| Kill a monster with a bullet | The body is thrown away from you, further for a harder hit and a lighter monster. A monster with a death animation of its own for that gun (Brutal Doom's shotgun and pistol deaths) is shoved along the floor instead | Body Throw: 1 (default); 0 turns it off |
| Fire along a wall at a shallow angle | The shot skips off at the mirrored angle with half its damage, a line of sparks and a ricochet whine, and can hit something | Ricochets: On (default) |
| Shoot a thin wall, a pillar or a shut door | The round goes through and hits what is behind it with 60% of its damage. A light round goes through about 12 units, a heavier one 24, the heaviest 40 | Shoot Through Cover: On (default) |
| Let monsters shoot at the room | Their shots leave holes and dust too | Monster Holes: On (default, Test and Debug) |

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
| Test and Debug | (page) | Cover Thickness (40), Monster Holes (On), Debug Log (Off). |

## Limits, said plainly

- **Bullet holes beside the lighting need the lighting lane's newest pack.** A texture can carry one shader. Alone,
  the holes are drawn by `shaders/rsqbl/marks.fp`, which `RSQ_Ballistics_Holes.pk3` gives to Doom 2's own walls and
  flats. With the series' lighting loaded (the one pack `RSQ_GlowInTheDark_FIELD_EXPERIMENTAL.pk3`, Texture Lights
  folded into it), this mod paints its marks into the right half of the lighting's canvas `RSTLRML` and the lighting's
  own shader draws them, with its "Bullet Marks" row on. **Never load `RSQ_Ballistics_Holes.pk3` with the lighting.**
  Rig, 2026-12-19: painting into that half works against a stand-in for the lighting pack (`TestRig/ballistics/bpstub`);
  the real pack and this mod have not been run together.
- **Without the lighting: Doom 2's own textures only.** A map's or a texture pack's own walls take no holes.
- **Brutal Doom's own bullet holes sit on top** where it makes one; ours show beside them and stay when its are gone.
- One hole for each 8-unit cube of space; more hits there grow it. A shotgun's tight group at close range is one big hole.
- Monsters with a death animation of their own for a gun are shoved, not thrown; head-shot deaths that swap the monster
  for another actor are not thrown at all.
- Dust takes the room's own light. It is lit by the lighting packs' flashlight and flares only once its sprite carries
  their sprite shader (proved on the rig; not wired).
- Not tested: a headset, frame rate on a real graphics card, save games, netplay, any weapon set but BD22 VR Reloaded.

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

## With the rest of the series

- **Weapon sets:** BD22 VR Reloaded 3.0.6.3 asks `RSQBL_Service` `"owns.impacts"` and stands its own wall impact down
  when it answers 1. It answers 0 today: its chips, dust and material sounds have not moved here yet. GNRC Reloaded and
  WoS Reloaded carry BD22 VR's ballistics script as a ported copy: they get the same switch, and the fix for the wall
  impacts that never fired with True Bullets on, at their next rebuild from BD22 VR 3.0.6.3.
- **RSQ SlowMo** keeps its own near misses for its slow rounds in slow motion. The recordings are the same.
- **RSQ Optimization**'s monster rounds are followed by name.
- By name for any mod: `RSQBL_Service` `"loaded"`, `"owns.impacts"`, `"marks"`.

## Files

`zscript/rsqbl/`: `core.zs` every shot that lands, `marks.zs` the holes, `dust.zs`, `flight.zs` near misses and
projectile landings, `throw.zs`, `bounce.zs` ricochets and cover, `surfaces.zs`, `service.zs`. `tools/gen_holes.py`
writes the Doom 2 material list from the IWAD. `./build.sh` packs both pk3s.

## Credits

Whiz, crack and ricochet recordings: RS_Ballistics (the owner's library). Surface list: the weapon sets' `SURFACES`.
The canvas painting method: RSQ Droplets. The data-picture idea and the canvas marker: the lighting lane (RSQ Texture
Lights' field).
