# RSQ effects: one pixel style

Owner, 2026-12-14 14:45: "we need a consistent visual style between things like our effects and explosions, we have a nice
pixel vibe going right now". Every effect the series draws (Ground Pound, the revive fire, the life crate beam, the FX Lab,
explosions) follows these rules.

Owner, 2026-12-16 04:39: the PSX era was the wrong reference ("I made this mistake of saying PSX era because I got wrapped
up in the recent throwback crunchy shit in gaming"); Dakka's revive "leans more into the doom style than the psx style".
The look to match is **Doom's own sprites**: Dakka's revive fire (ijon; the base of Score's revive), Grenade's barrel and
grenade blasts, Melee's rainbow pixel wave and the Ground Pound's cracks and rocks. 16-bit arcade explosions (Gunstar
Heroes, Streets of Rage 2, Bloodlines, Metal Slug) sit with them because they are hard-pixel sprites like Doom's.

1. Hard pixels. No anti-aliasing, no soft gradients, no blur. Scale with nearest-neighbor only.
2. Doom-scale pixel size: one art pixel is about one Doom texel at the effect's in-world size (sprite Scale 1.0 or the same
   scale as the monsters around it). Art drawn bigger is downsampled to that size, then palette-quantized.
3. Limited palette ramps (dark to light), 5 to 8 steps each, no colors in between:
   - fire: Doom's own fire colours, the reds, oranges and yellows of PLAYPAL that Doom's fireballs and Dakka's flame
     frames (DFLM) are drawn in
   - dust/stone: the Ground Pound dust and rock ramps (Melee/tools/groundpound)
   - ice, acid, plasma, lightning, gold, blood: 6-step ramps built the same way (dark rim, saturated mid, near-white core)
4. Hot core, cool rim: the brightest step sits in the middle of a flash or flame; the rim is one or two steps darker.
5. Glow is built by stacking, not by blurring: soft light comes from hard-pixel additive sprites overlapping, as
   Dakka's revive stacks its flame puffs. Where the overlap would cost too many sprites, it is baked: the stack is drawn
   offline into one sprite of the same hard pixels (Score's revive clumps).
6. Smoke and dust erode: puffs grow, hold, get bitten into crescents and break into dots, stepping down the ramp. No alpha
   fade on pixel art except a final 2-4 tics.
7. Timing: flash first (1-2 tics), peak in the first third, decay at least 1.5x the rise; hold each drawing 2 tics where it fits.
8. Reused CombatFX art (Monsters/sprites/combatfx) is painted and soft: before it ships in an effect it goes through the same
   pixelize step (downsample to Doom scale, quantize to the matching ramp, hard alpha cut) so it sits with the rest.
9. Additive only for light (fire, sparks, plasma, flashes); dust, smoke, rocks and cracks are drawn normal (solid pixels).

Still on the PSX fire (to move over when the owner says): FX Lab Hits' fires (lab/fx_lab/hits/tools/gen_hits_art.py),
pixelize.py's "fire" ramp (7 steps of the PSX ramp), and RSQ Grenade's Incendiary flames through shaders/rsqgn/psx.fp.
