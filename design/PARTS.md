# Parts for the guns (Forge 2) in the arcade. 2026-12-29

## Built
**The parts bench** (`ArcadeSystems/zscript/rsqas/parts.zs`): a button in the break room, where the gun bench stood; a part drops in over it. Any set Forge 2 made, found by its ForgePartsService. Script check
passed in RS_Engine with Vanilla Doom VR 0.99.4; **not seen in the game**, not checked in QuestZDoom.

**The four lockers** (`lockers.zs`; models `tools/arcade/lockers.py`): 8 by 10 squares each, a tray with what he carries under them; doors by hand or use; kept in the ini, not in saves. Sizes of 147 real parts in
`partsize.txt`; one that is not there goes by its place on a gun. Parts cannot be turned: their packs' models do not follow an actor's pitch. Loads in RS_Engine; **not seen in the game**. Picture, drawn from the
real models outside the game: `arcade_systems/renders/lockers_2026-12-29.png`.

Each locker has a neon of its own: 1 green, 2 violet, 3 teal, 4 orange (HUE in `tools/arcade/lockers.py`).

**Decided, not built** (owner, 2026-12-29): "if four players, they match to the players avatar skin": with several players a locker is a player's own, and its light is the color of the avatar he wears. It
needs the break room to work with several players first: `RSQAS_Toys.WorldTick` stops at `multiplayer`, and so do the route, the memory card, the radio and the stone. Then: the light as a layer of its own on the
locker's model, colored while the game runs, and what is in a locker sent from each player's own ini.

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

## Parts as rewards (talk of 2026-12-30; nothing built)

**The owner:** once we know how to reward parts, we can scan any number of the thousands of WADs made over 30 years and make tens of thousands
of unique parts. The Forge has been doing this already; that is how there are so many.

**Claude's proposals, NOT yet approved:**
- You earn parts from the WAD you are playing, with the WAD's name and author on the part. The same map always holds the same parts.
- Finish a map: one part. A boss or miniboss: a better one. Every secret: the WAD's rarest.
- In the color tile game the prizes on the gauge are parts (`arcade_systems/COLOR_TILE_GAME.md`).
- A part becomes a small record (shape, finish, numbers, sound, the WAD it came from) in place of a class of its own, and the game loads only
  the parts you own or can see. Today two parts of a kind cannot differ. This is engine work.
- Parts made from other people's art or sounds: the scan reads each WAD's text file for what its author allows, before anything goes online.

## Decided by the owner, 2026-12-31

- **The bench is the only place parts come from, in every weapon set**: no set gives any at the start, and no monster drops one. "only the bench gives parts, pulled from somewhere we havent set up yet. But all sets will get parts from the bench."
- Later: "Parts will be unlocked from the as of yet [undesigned] item world. But the bench for now."
- Silencers are on the bench again ("Sure let the bench do that").
- Each gun wears its own parts, each of a pair too.

In RS_Forge2, branch `set-standard`, not run in a game yet: the sets' side of it (`forge2/kit/items.zs`, `parts.zs`). Until a set is built from it, Saturn and Wolf still give ten of each, and the bench finds nothing left for them.

## Decided by the owner, 2027-01-01

- **What a part does to a gun's numbers is switched off in every weapon set until ArcadeEngine is there.** "we should keep all parts but just switch off the stat thing until arcade engine is brought up to speed". Why: "it wouldn't really be vanilla, for example, and it wouldm't be brutal doom. it's one thing if poeple want to opt in to the arcade thing."
- Off: damage, spread, kick, fire rate, rounds, quiet. The gun keeps the numbers of the parts it came with. Still there: sights, scopes, lasers, lights, blades, launchers, the length of a barrel.
- **How ArcadeEngine turns it on:** a Service whose class name contains `PartStatsService`, answering `GetInt("on")` with 1. The sets ask when a part changes, and the bench before it says what a part does. The numbers are still written in every part.
