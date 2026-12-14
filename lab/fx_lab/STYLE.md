# RSQ effects: one pixel style

Owner, 2026-12-14 14:45: "we need a consistent visual style between things like our effects and explosions, we have a nice
pixel vibe going right now". Every effect the series draws (Ground Pound, the revive fire, the life crate beam, the FX Lab,
explosions) follows these rules. The look to match: the PSX Doom fire (Score's revive), Melee's rainbow pixel wave and the
Ground Pound's cracks and rocks.

1. Hard pixels. No anti-aliasing, no soft gradients, no blur. Scale with nearest-neighbor only.
2. Doom-scale pixel size: one art pixel is about one Doom texel at the effect's in-world size (sprite Scale 1.0 or the same
   scale as the monsters around it). Art drawn bigger is downsampled to that size, then palette-quantized.
3. Limited palette ramps (dark to light), 5 to 8 steps each, no colors in between:
   - fire: the PSX Doom fire ramp (Score tools/revivefire, the warm 37-color ramp)
   - dust/stone: the Ground Pound dust and rock ramps (Melee/tools/groundpound)
   - ice, acid, plasma, lightning, gold, blood: 6-step ramps built the same way (dark rim, saturated mid, near-white core)
4. Hot core, cool rim: the brightest step sits in the middle of a flash or flame; the rim is one or two steps darker.
5. Smoke and dust erode: puffs grow, hold, get bitten into crescents and break into dots, stepping down the ramp. No alpha
   fade on pixel art except a final 2-4 tics.
6. Timing: flash first (1-2 tics), peak in the first third, decay at least 1.5x the rise; hold each drawing 2 tics where it fits.
7. Reused CombatFX art (Monsters/sprites/combatfx) is painted and soft: before it ships in an effect it goes through the same
   pixelize step (downsample to Doom scale, quantize to the matching ramp, hard alpha cut) so it sits with the rest.
8. Additive only for light (fire, sparks, plasma, flashes); dust, smoke, rocks and cracks are drawn normal (solid pixels).
