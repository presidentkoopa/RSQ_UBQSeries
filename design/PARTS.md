# Parts for the guns (Forge 2) in the arcade. 2026-12-29

## Built
**The parts bench** (`ArcadeSystems/zscript/rsqas/parts.zs`): a button in the break room, where the gun bench stood; a part drops in over it. Any set Forge 2 made, found by its ForgePartsService. Script check
passed in RS_Engine with Vanilla Doom VR 0.99.4; **not seen in the game**, not checked in QuestZDoom.

**The four lockers** (`lockers.zs`; models `tools/arcade/lockers.py`): 8 by 10 squares each, a tray with what he carries under them; doors by hand or use; kept in the ini, not in saves. Sizes of 147 real parts in
`partsize.txt`; one that is not there goes by its place on a gun. Parts cannot be turned: their packs' models do not follow an actor's pitch. Loads in RS_Engine; **not seen in the game**. Picture, drawn from the
real models outside the game: `arcade_systems/renders/lockers_2026-12-29.png`.

## Said by the owner, 2026-12-29
- "maybe we just get the core of the system running and dress it up later"
- No colors on parts, he thinks ("i don'tknow if i want to color parts").
- Bonsockets (Gun Bonsai level slots) "on the core part of the gun, the frame?"; LegenDoom "does rarity tiers already unless we consider tying into that".
- "one or two more stats as well, strange ones? divinity? bonding? maybe some parts are cursed until x y z monsters or minibosses or big bosses are complete. maybe later."
- Weekly kits to collect, "if we wanted".
- Stats he named: damage, rate of fire, accuracy, critical chance, damage cap?, Gun Bonsai slots, pellet count, dps, condition?, penetration?, recoil, magazine, reload time / bonus.
- The wheel, **not now**: "maybe for the rs wheel we will build concentric rings as we collect parts"; it "will need a way to display weapon stats beyond what it does now".
- Any part on a Vanilla gun was decided on 2026-12-24 (arcade_systems/ITEM_WORLD_DESIGN.md), where parts are not the item world's reward.

## Known from the code
- What a part changes now: hurt, spread, kick, more (rounds), tics, blade, quiet, sight, scope, light, laser, fires. Not yet: crit (RSQ Score has it), pellets (the gun has them), piercing for bullets.
- A part is a class: two of a kind cannot differ. `<prefix>_parts_by` 0 gives all of a set's parts at the start (Saturn, Aliens, Stronghold), 1 lets big monsters drop them (Vanilla, Paranoid).
